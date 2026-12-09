/*********************************************//*!@addtogroup file Files*//*@{*/
/*!
 *******************************************************************************
 *
 * @author        Cypax
 *
 * @brief         Class declaration header file of class MPDClientBase.
 */
/************************************************************************//*@}*/

#ifndef MPDCLIENTBASE_H
#define MPDCLIENTBASE_H

/******************************************************************************/
/* Library includes                                                           */
/******************************************************************************/
#include <QObject>
#include <QThread>
#include <QtNetwork/QTcpSocket>
#include <QList>
#include <QMutex>
#include <QRecursiveMutex>

/******************************************************************************/
/* Own includes                                                               */
/******************************************************************************/
#include "MPDCommon.h"

/******************************************************************************/
/* Constants (#define)                                                        */
/***************************************//*!@addtogroup define Constants*//*@{*/
/***** End of: define Constants *****************************************//*@}*/

/******************************************************************************/
/* Class                                                                      */
/******************************************//*!@addtogroup class Classes*//*@{*/
/**
 * @brief This abstract class represents the functional basis of MPD clients.
 *
 * The MPDClientBase class provides all functionality which is required to establish a connection
 * to a MPD service, to send requests and to receive corresponding responses.
 *
 * The general procedure is non-blocking. Requests will be added to a FIFO buffer.
 * A thread sends the requests from the buffer sequentially and waits until a
 * response has been received.
 * If the MPD confirms the request, the response can be evaluated in the abstract
 * evaluateOkMessage() method. Otherwise the abstract evaluateAckMessage() will be called.
 * In both cases it is the responsibility of child classes to decide whether to remove
 * the request from the buffer or not.
**/
class MPDClientBase : public QThread
{
  Q_OBJECT

/******************************************************************************/
/* Types (typedef)                                                            */
/******************************************//*!@addtogroup typedef Types*//*@{*/
public:

/***** End of: typedef Types ********************************************//*@}*/

/******************************************************************************/
/* Properties (Q_PROPERTY)                                                    */
/**********************************//*!@addtogroup Q_PROPERTY Properties*//*@{*/
  Q_PROPERTY(int port READ getPort NOTIFY portChanged)
  Q_PROPERTY(QString hostname READ getHostname NOTIFY hostnameChanged)
  Q_PROPERTY(QString  mpdImagePath    READ getMPDImagePath NOTIFY mpdImagePathChanged)

/***** End of: Q_PROPERTY Properties ************************************//*@}*/

/******************************************************************************/
/* Constructors                                                               */
/******************************************************************************/
public:
  explicit MPDClientBase(QString iniFileName, QObject *parent = 0);

/******************************************************************************/
/* Destructor                                                                 */
/******************************************************************************/
public:
  /**
   * @brief Exits the thread by setting m_bDoExitThread to true.
   */
  ~MPDClientBase();

/******************************************************************************/
/* Operators                                                                  */
/******************************************************************************/
public:

/******************************************************************************/
/* Public function prototypes                                                 */
/******************************************************************************/
public:
  /**
   * @brief Starts the thread.
   * @param debugLevel 1=errors, 2=errors+warnings and process, 3=errors+warnings and process+information
   * @param port TCP port of remote MPD service
   * @param host Hostname or IP address of remote MPD service
   * @param clientName Used to distinguish debug messages from multiple instances (default = "")
   */
  void initialize(int debugLevel, int port, QString host, QString clientName = "");

  /**
   * @brief Tries to stop the thread.
   */
  void stopThread();

/******************************************************************************/
/* Protected function prototypes                                              */
/******************************************************************************/
protected:
  /**
   * @brief Contains thread loop. Will be exited if m_bDoExitThread is true.
   */
  void run();


  /**
   * @brief Sends a MPD_Request to the MPD service.
   * @param request The request to be sent (usually the first element of m_RequestList)
   */
  bool send(MPD_Request request);

  /**
   * @brief Appends a MPD_Request to the request buffer:
   * @param eRequest The request to be sent (may be used to evaluate the MPD response)
   * @param param Additional request parameters (default = "")
   */
  void bufferRequest(MPD_RequestEnum eRequest, QString param = "");

  /**
   * @brief This function will be called if the MPD service has confirmed a request.
   *
   * Child classes must implement this function. It is their responsibility to evaluate
   * the response in the m_ReceiveBuffer and then to remove the first item of m_RequestList.
   */
  virtual void evaluateOkMessage() = 0;

  /**
   * @brief This function will be called if the MPD service has denied a request.
   *
   * Child classes must implement this function. It is their responsibility to decide to
   * retry the request or to remove the first item of m_RequestList.
   */
  virtual void evaluateAckMessage() = 0;

/******************************************************************************/
/* Private function prototypes                                                */
/******************************************************************************/
private:

/******************************************************************************/
/* Signals                                                                    */
/******************************************************************************/
signals:
  // Signals from TCP socket
  /**
   * @brief This signal will be emitted when the TCP socket has connected.
   */
  void connectedToMPD();
  /**
   * @brief This signal will be emitted when the TCP socked has disconnected.
   */
  void disconnectedFromMPD();

  void portChanged(int port);
  void hostnameChanged(QString hostname);
  void mpdImagePathChanged(QString mpdImagePath);

/******************************************************************************/
/* Public slots                                                               */
/******************************************************************************/
public slots:
  int getPort(void) const;
  QString getHostname(void) const;
  QString getMPDImagePath(void);

/******************************************************************************/
/* Protected slots                                                            */
/******************************************************************************/
protected slots:
  // Slots for TCP
  void connected();
  void disconnected();
  void dataReceived();
  void error(QAbstractSocket::SocketError socketError);

/******************************************************************************/
/* Private slots                                                              */
/******************************************************************************/
private slots:

/******************************************************************************/
/* Protected attributes                                                       */
/******************************************************************************/
protected:
  /*!
   * @brief Protects the data shared by the TCP thread and the GUI thread:
   * m_RequestList, m_ReceiveBuffer, m_bWaitForResponse and all data evaluated
   * from the responses (status, queue, lists). Without it, the GUI thread
   * could add a request or read a list while the TCP thread changes it, which
   * corrupts the memory (crash "corrupted double-linked list").
   * Recursive: functions holding it may call other functions locking it.
   */
  mutable QRecursiveMutex m_DataMutex;
  QList<MPD_Request>  m_RequestList;      /*!< @brief Buffer for requests. */
  QTcpSocket*         m_pSocket;          /*!< @brief Pointer to TCP socket. Will be used by send and receive methods. */
  int                 m_debugLevel;       /*!< @brief Debug level @sa initialize() */
  QString             m_ObjectName;       /*!< @brief Prefix for debug messages to distinguish from multiple instances */
  bool                m_bDoExitThread;    /*!< @brief Used by the destructor to stop the thread. */
  int                 m_Port;             /*!< @brief TCP port number of MPD server. */
  QString             m_Host;             /*!< @brief Hostname or IP address of MPD server. */
  bool                m_bWaitForResponse; /*!< @brief True if a request has been sent which is still unanswered. */
  QString             m_ReceiveBuffer;    /*!< @brief Buffer to store received TCP messages until a complete MPD response has been received. */
  bool                m_bIgnoreTimeout;   /*!< @brief Flag to temporarily ignore timeout errors while waiting for data to be received. */
  QString             m_MPDImagePath;     /*!< @brief Base path where MP3 cover images are located. */
/******************************************************************************/
/* Private attributes                                                         */
/******************************************************************************/
private:

};

/***** End of: Classes **************************************************//*@}*/

#endif // MPDCLIENTBASE_H
/**** Last line of source code                                             ****/
