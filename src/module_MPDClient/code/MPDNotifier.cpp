/**
* @file MPDNotifier.cpp
*
* @brief Source file of MPDNotifier class.
* @author Cypax
**/
#include "MPDNotifier.h"

MPDNotifier::MPDNotifier(QString iniFileName, QObject *parent) :  MPDClientBase(iniFileName, parent)
{
    bufferRequest(E_MPD_IDLE);
}

void MPDNotifier::evaluateOkMessage()
{
    QStringList aList = m_ReceiveBuffer.split(MPD_LIST_DELIMITER);
    int iListSize = aList.size();

    for (int i = 0; i < iListSize; i++)
    {
        QString aChange = aList.at(i).trimmed();
        if ("OK" == aChange) continue;
        aChange.remove("changed:", Qt::CaseInsensitive);
        aChange = aChange.trimmed();
        if (aChange.isEmpty()) continue;

        if(2 < m_debugLevel) qDebug() << m_ObjectName << "changed:" << aChange;

        if ("database" == aChange)
        {
            emit databaseChanged();
        }
        else if ("update" == aChange)
        {
            emit databaseUpdate();
        }
        else if ("stored_playlist" == aChange)
        {
            emit storedPlaylistChanged();
        }
        else if ("playlist" == aChange)
        {
            emit queueChanged();
        }
        else if ("player" == aChange)
        {
            emit playerChanged();
        }
        else if ("mixer" == aChange)
        {
            emit mixerChanged();
        }
        else if ("output" == aChange)
        {
            emit outputChanged();
        }
        else if ("options" == aChange)
        {
            emit optionsChanged();
        }
        else if ("sticker" == aChange)
        {
            emit stickerChanged();
        }

    } // end: for
}

void MPDNotifier::evaluateAckMessage()
{
}
