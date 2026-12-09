/**
* @file MPDClientBase.cpp
*
* @brief Source file of MPDClientBase class.
* @author Cypax
**/
#include <QStringList>
#include <QSettings>

#include "MPDClientBase.h"

namespace
{
  /** Pause between two connection attempts while MPD is not reachable */
  const int MPD_RECONNECT_DELAY_MS   = 3000;
  /** Most requests kept in the buffer, e.g. while MPD is not reachable */
  const int MPD_MAX_PENDING_REQUESTS = 100;
}

MPDClientBase::MPDClientBase(QString iniFileName, QObject *parent) :  QThread(parent)
{
    m_RequestList.clear();
    m_debugLevel        = 0;
    m_pSocket           = NULL;
    m_bDoExitThread     = false;
    m_bWaitForResponse  = false;
    m_ReceiveBuffer     = "";
    m_ObjectName        = "";
    m_bIgnoreTimeout    = false;
    qRegisterMetaType<QAbstractSocket::SocketError>("QAbstractSocket::SocketError");

    QSettings settings(iniFileName, QSettings::IniFormat);

    int dbgLevel = settings.value("MPD-Client/DebugLevel", 0).toInt();
    int port  = settings.value("MPD-Client/Port", 6600).toInt();
    QString host = settings.value("MPD-Client/Host", "localhost").toString();
    QString clientName = settings.value("MPD-Client/ClientName", "MPD Client").toString();

    m_MPDImagePath = settings.value("MP3-settings/ImagePath", "/var/lib/mpd/music/").toString();

    this->initialize(dbgLevel, port, host, clientName);
}

MPDClientBase::~MPDClientBase()
{
    this->stopThread();
}

/**
 * @brief Tries to stop the thread within 3 seconds in steps of 300ms.
 */
void MPDClientBase::stopThread()
{
    this->quit();
    if(1 < m_debugLevel) qDebug() << m_ObjectName << "Waiting for TCP thread to stop";
    int threadExitRetryCount = 0;
    while(this->isRunning())
    {
        m_bDoExitThread = true;
        threadExitRetryCount++;
        if (threadExitRetryCount > 10)
        {
            break;
        }
        this->msleep(300);
    }

    if (threadExitRetryCount > 10)
    {
        if(0 < m_debugLevel) qDebug() << m_ObjectName << "FAIL - TCP thread did not stop and IS STILL RUNNING!";
    }
    else
    {
        if(1 < m_debugLevel) qDebug() << m_ObjectName << "TCP thread has stopped";
    }
}

void MPDClientBase::initialize(int debugLevel, int port, QString host, QString clientName)
{
    m_debugLevel      = debugLevel;
    m_Port            = port;
    m_Host            = host;
    m_ObjectName      = clientName;

    emit portChanged(m_Port);
    emit hostnameChanged(m_Host);

    this->start();
}

void MPDClientBase::run()
{
    if(1 < m_debugLevel) qDebug() << m_ObjectName << "Starting TCP thread";
    QTcpSocket m_Socket;
    m_pSocket = &m_Socket;

    bool bConnectResult;

    // connect with TCP socket signals
    bConnectResult = connect(m_pSocket, SIGNAL(connected()), this, SLOT(connected()), Qt::DirectConnection);
    if((0 < m_debugLevel) && (false == bConnectResult)) qDebug() << m_ObjectName << "FAIL: Could not connect slot \"connected\"";
    bConnectResult = connect(m_pSocket, SIGNAL(disconnected()), this, SLOT(disconnected()), Qt::DirectConnection);
    if((0 < m_debugLevel) && (false == bConnectResult)) qDebug() << m_ObjectName << "FAIL: Could not connect slot \"disconnected\"";
    bConnectResult = connect(m_pSocket, SIGNAL(errorOccurred(QAbstractSocket::SocketError)), this, SLOT(error(QAbstractSocket::SocketError)), Qt::DirectConnection);
    if((0 < m_debugLevel) && (false == bConnectResult)) qDebug() << m_ObjectName << "FAIL: Could not connect slot \"error\"";
    bConnectResult = connect(m_pSocket, SIGNAL(readyRead()), this, SLOT(dataReceived()), Qt::DirectConnection);
    if((0 < m_debugLevel) && (false == bConnectResult)) qDebug() << m_ObjectName << "FAIL: Could not connect slot \"dataReceived\"";


    if(1 < m_debugLevel) qDebug() << m_ObjectName << "Connecting with MPD service";
    m_pSocket->connectToHost(m_Host, m_Port);

    if (true == m_pSocket->waitForConnected(100))
    {
        m_pSocket->waitForReadyRead(MPD_MAX_REPLY_DELAY); // await MPD welcome message
    }

    while (false == m_bDoExitThread)
    {
        if (QAbstractSocket::UnconnectedState == m_pSocket->state())
        {
            // no connection (MPD not running, connection refused or lost):
            // a request sent before is answered never, it is sent again
            // after the next connect
            {
                QMutexLocker locker(&m_DataMutex);
                m_bWaitForResponse = false;
                m_ReceiveBuffer.clear();
            }

            // wait before the next attempt; without the pause this loop runs
            // at full speed as long as MPD is not reachable
            for (int waited = 0; (waited < MPD_RECONNECT_DELAY_MS) && (false == m_bDoExitThread); waited += 100)
            {
                this->msleep(100);
            }
            if (false == m_bDoExitThread)
            {
                m_pSocket->connectToHost(m_Host, m_Port);
            }
        }
        else if (false == m_pSocket->waitForConnected(100))
        {
            // still looking up the host or connecting
        }
        else
        {
            // not sure why we need this, but without waitForReadyRead the application is crashing
            // to avoid timeout errors due to this workaround, we temporarily disconnect from error signals
            m_bIgnoreTimeout = true;
            m_pSocket->waitForReadyRead(10);
            m_bIgnoreTimeout = false;

            // send first (the oldest) item of request buffer if there is no unanswered request
            // and the buffer is not empty
            QMutexLocker locker(&m_DataMutex);
            if (false == m_bWaitForResponse)
            {
                if (!m_RequestList.isEmpty())
                {
                    m_bWaitForResponse = this->send(m_RequestList.first());
                }
            }

        }
    }

    if(1 < m_debugLevel) qDebug() << m_ObjectName << "Disconnecting from MPD service ..";
    m_Socket.disconnectFromHost();
    int disconnectRetryCount = 0;
    // wait until the socket has disconnected
    while (m_pSocket->state() != QAbstractSocket::UnconnectedState && !m_pSocket->waitForDisconnected(1000))
    {
        disconnectRetryCount++;
        if(2 < m_debugLevel) qDebug() << m_ObjectName << ".";
        this->msleep(100);
        if (disconnectRetryCount > 5)
        {
            break;
        }
    }

    if (disconnectRetryCount > 5)
    {
        if(0 < m_debugLevel) qDebug() << m_ObjectName << " FAILED disconnectiong";
    }
    else
    {
        if(1 < m_debugLevel) qDebug() << m_ObjectName << " DONE";
    }

    m_Socket.close();

    if(1 < m_debugLevel) qDebug() << m_ObjectName << "TCP connection closed";
}


void MPDClientBase::error(QAbstractSocket::SocketError socketError)
{
    if(0 < m_debugLevel)
    {
        switch (socketError)
        {
            case  0: { qDebug() << m_ObjectName << "Connection error: ConnectionRefusedError\n"; break; }
            case  1: { qDebug() << m_ObjectName << "Connection error: RemoteHostClosedError\n"; break; }
            case  2: { qDebug() << m_ObjectName << "Connection error: HostNotFoundError\n"; break; }
            case  3: { qDebug() << m_ObjectName << "Connection error: SocketAccessError\n"; break; }
            case  4: { qDebug() << m_ObjectName << "Connection error: SocketResourceError\n"; break; }
            case  5: { if(false == m_bIgnoreTimeout) { qDebug() << m_ObjectName << "Connection error: SocketTimeoutError\n"; } break; }
            case  6: { qDebug() << m_ObjectName << "Connection error: DatagramTooLargeError\n"; break; }
            case  7: { qDebug() << m_ObjectName << "Connection error: NetworkError\n"; break; }
            case  8: { qDebug() << m_ObjectName << "Connection error: AddressInUseError\n"; break; }
            case  9: { qDebug() << m_ObjectName << "Connection error: SocketAddressNotAvailableError\n"; break; }
            case 10: { qDebug() << m_ObjectName << "Connection error: UnsupportedSocketOperationError\n"; break; }
            case 11: { qDebug() << m_ObjectName << "Connection error: ProxyAuthenticationRequiredError\n"; break; }
            case 12: { qDebug() << m_ObjectName << "Connection error: SslHandshakeFailedError\n"; break; }
            case 13: { qDebug() << m_ObjectName << "Connection error: UnfinishedSocketOperationError\n"; break; }
            case 14: { qDebug() << m_ObjectName << "Connection error: ProxyConnectionRefusedError\n"; break; }
            case 15: { qDebug() << m_ObjectName << "Connection error: ProxyConnectionClosedError\n"; break; }
            case 16: { qDebug() << m_ObjectName << "Connection error: ProxyConnectionTimeoutError\n"; break; }
            case 17: { qDebug() << m_ObjectName << "Connection error: ProxyNotFoundError\n"; break; }
            case 18: { qDebug() << m_ObjectName << "Connection error: ProxyProtocolError\n"; break; }
            default: { qDebug() << m_ObjectName << "Connection error: UnknownSocketError\n"; break; }
        }
    }
}


void MPDClientBase::connected()
{
    if(1 < m_debugLevel) qDebug() << m_ObjectName << "Connected with MPD server.";
    emit connectedToMPD();
}

void MPDClientBase::disconnected()
{
    if(1 < m_debugLevel) qDebug() << m_ObjectName << "Disconnected from MPD server.";
    emit disconnectedFromMPD();
}

/**
 * @brief This function appends received data to a buffer until a MPD confirmation string
 * ("OK" or "ACK") has been received.
 * Then the MPD response wil be evaluated in evaluateOkMessage() or evaluateAckMessage().
 */
void MPDClientBase::dataReceived()
{
    QMutexLocker locker(&m_DataMutex);
    QByteArray newData = m_pSocket->readAll();

    // abort if nothing has been received
    if (newData.isEmpty()) return;

    m_ReceiveBuffer.append(newData);

    // MPD confirmation string is expected to be in the last line
    QString mpdCompletionString = m_ReceiveBuffer.trimmed().split(MPD_LIST_DELIMITER).last();

    if (m_RequestList.isEmpty())
    {
        // m_RequestList is empty which means we did receive something unrequested

        if (mpdCompletionString.left(7) == "OK MPD ")
        {
            // connection OK
            if(2 < m_debugLevel) qDebug() << m_ObjectName << "Connection with MDP, protocol version" << mpdCompletionString.remove("OK MPD ").trimmed();
            m_ReceiveBuffer.clear();
        }
        else
        {
            if(1 < m_debugLevel) qDebug() << m_ObjectName << "<< Received UNREQUESTED response" << newData.trimmed() << "(" << newData.size() << " bytes)";
            m_ReceiveBuffer.clear();
            m_bWaitForResponse = false;
        }
    }
    else
    {
        if (mpdCompletionString.left(7) == "OK MPD ")
        {
            // connection OK, but still waiting for response on request from request list
            m_ReceiveBuffer.clear();
        }
        else if (mpdCompletionString.left(2) == "OK")
        {
            // response complete and OK
            if(2 < m_debugLevel) qDebug() << m_ObjectName << "<< Received OK response to " << m_RequestList.first().requestString.trimmed();

            m_ReceiveBuffer = m_ReceiveBuffer.remove(mpdCompletionString).trimmed(); // remove response result before evaluation
            evaluateOkMessage();
            m_ReceiveBuffer.clear();
            m_bWaitForResponse = false;
        }
        else if (mpdCompletionString.left(3) == "ACK")
        {
            // response complete and NOTOK
            if(0 < m_debugLevel) qDebug() << m_ObjectName << "<< FAIL: Received ACK response to " << m_RequestList.first().requestString.trimmed() << ":" << m_ReceiveBuffer.trimmed();
            evaluateAckMessage();
            m_ReceiveBuffer.clear();
            m_bWaitForResponse = false;
        }
        else
        {
            // response not complete
            if(2 < m_debugLevel) qDebug() << m_ObjectName << "<< Received new response to " << m_RequestList.first().requestString.trimmed() << ":" << newData.size() << "new bytes," <<  m_ReceiveBuffer.trimmed().size() << "bytes in buffer now";
        }

    }

}

bool MPDClientBase::send(MPD_Request request)
{
    bool bRet = true;
    int iWrittenBytes;

    QByteArray msgData = request.requestString.toUtf8();
    iWrittenBytes = m_pSocket->write(msgData);
    if(2 < m_debugLevel) qDebug() << m_ObjectName << ">> Sending" << request.requestString.trimmed() << "(" << iWrittenBytes << " bytes)";
    if (iWrittenBytes != msgData.length()) bRet = false;
    return bRet;
}

void MPDClientBase::bufferRequest(MPD_RequestEnum eRequest, QString param)
{
    QString requestString = "";

    switch (eRequest)
    {
        case E_MPD_IDLE:            requestString = "idle";         break;
        case E_MPD_NOIDLE:          requestString = "noidle";       break;
        case E_MPD_STATUS:          requestString = "status";       break;
        case E_MPD_PLAY:            requestString = "play";         break;
        case E_MPD_STOP:            requestString = "stop";         break;
        case E_MPD_NEXT:            requestString = "next";         break;
        case E_MPD_PREV:            requestString = "previous";     break;
        case E_MPD_PAUSE:           requestString = "pause";        break;
        case E_MPD_SEEK:            requestString = "seek";         break;
        case E_MPD_RANDOM:          requestString = "random";       break;
        case E_MPD_REPEAT:          requestString = "repeat";       break;
        case E_MPD_CROSSFADE:       requestString = "crossfade";    break;
        case E_MPD_SHUFFLE:         requestString = "shuffle";      break;
        case E_MPD_VOLUME:          requestString = "setvol";       break;
        case E_MPD_PLAYSONG:        requestString = "play";         break;
        case E_MPD_REMOVESONG:      requestString = "delete";       break;
        case E_MPD_LOADPLAYLIST:    requestString = "load";         break;
        case E_MPD_CLEARQUEUE:      requestString = "clear";        break;
        case E_MPD_ADDTOQUEUE:      requestString = "findadd";      break;
        case E_MPD_UPDATEQUEUE:     requestString = "playlistinfo"; break;
        case E_MPD_LISTARTIST:      requestString = "list";         break;
        case E_MPD_LISTALBUM:       requestString = "list";         break;
        case E_MPD_LISTTITLE:       requestString = "list";         break;
        case E_MPD_LISTGENRE:       requestString = "list";         break;
        case E_MPD_LISTPLAYLISTS:   requestString = "listplaylists"; break;
        case E_MPD_LISTPLAYLISTITEMS: requestString = "listplaylistinfo"; break;
        case E_MPD_UPDATEDB:        requestString = "update";       break;
        case E_MPD_ADDURI:          requestString = "add";          break;
        case E_MPD_CURRENTSONG:     requestString = "currentsong";  break;
        default: if(0 < m_debugLevel) qDebug() << m_ObjectName << "INVALID REQUEST" << eRequest; break;
    }

    if (!param.isEmpty())
    {
        requestString.append(" ");
        requestString.append(param);
    }

    requestString.append(MPD_COMMAND_END);

    MPD_Request newRequest = {eRequest, requestString};

    QMutexLocker locker(&m_DataMutex);
    // while MPD is not reachable the requests pile up: drop the oldest ones,
    // but keep the first one (it may be the one waiting for its response)
    while (m_RequestList.size() >= MPD_MAX_PENDING_REQUESTS)
    {
        m_RequestList.removeAt(1);
    }
    m_RequestList.append(newRequest);
}

int MPDClientBase::getPort(void) const
{
  return m_Port;
}

QString MPDClientBase::getHostname(void) const
{
  return m_Host;
}


QString MPDClientBase::getMPDImagePath(void)
{
  return m_MPDImagePath;
}
