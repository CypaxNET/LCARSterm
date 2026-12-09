/**
* @file MPDClient.cpp
*
* @brief Major source file of MPDClient class.
* @author Cypax
**/
#include "MPDClient.h"

MPDClient::MPDClient(QString iniFileName, QObject *parent) :  MPDClientBase(iniFileName, parent)
{
    m_LastStatus.connected = false;
    m_LastStatus.crossfade = -1;
    m_LastStatus.random    = false;
    m_LastStatus.repeat    = false;
    m_LastStatus.playState = 0;
    m_LastStatus.volume    = -1;
    m_LastStatus.updatingJobID = -1;


    m_LastQueue.currentSongID = -1;
    m_LastQueue.currentSongPos = -1;
    m_LastQueue.currentSongSecondsElapsed = -1;
    m_LastQueue.nextSongID = -1;
    m_LastQueue.nextSongPos = -1;
    m_LastQueue.songCount = -1;

    m_QueueItems.clear();
    m_ArtistList.clear();
    m_AlbumList.clear();
    m_TitleList.clear();
    m_GenreList.clear();
    m_Playlists.clear();
    m_PlaylistItems.clear();

    m_Status            = m_LastStatus;
    m_Queue             = m_LastQueue;

    emit currentSongPosChanged(-1);
}

void MPDClient::connected()
{
    QMutexLocker locker(&m_DataMutex);
    m_Status.connected = true;
    MPDClientBase::connected();
}

void MPDClient::disconnected()
{
    QMutexLocker locker(&m_DataMutex);
    m_Status.connected = false;
    MPDClientBase::disconnected();  // (was connected())
}

void MPDClient::evaluateOkMessage()
{
    switch (m_RequestList.first().eRequest)
    {
        case  E_MPD_STATUS:
            evaluateStatus(m_ReceiveBuffer);
        break;

        case E_MPD_UPDATEQUEUE:
            evaluateQueue(m_ReceiveBuffer);
        break;

        case E_MPD_LISTARTIST:
            evaluateArtistList(m_ReceiveBuffer);
        break;

        case E_MPD_LISTALBUM:
            evaluateAlbumList(m_ReceiveBuffer);
        break;

        case E_MPD_LISTTITLE:
            evaluateTitleList(m_ReceiveBuffer);
        break;

        case E_MPD_LISTGENRE:
            evaluateGenreList(m_ReceiveBuffer);
        break;

        case E_MPD_LISTPLAYLISTS:
          evaluatePlaylists(m_ReceiveBuffer);
        break;

        case E_MPD_LISTPLAYLISTITEMS:
          evaluatePlaylistItems(m_ReceiveBuffer);
        break;

        case E_MPD_CURRENTSONG:
          evaluateCurrentSong(m_ReceiveBuffer);
        break;

        default:
            if(2 < m_debugLevel) qDebug() << m_ObjectName << "<< Received " << m_ReceiveBuffer.trimmed() << "(" << m_ReceiveBuffer.size() << " bytes) of payload";
        break;
    }
    m_RequestList.removeFirst();
}


void MPDClient::evaluateAckMessage()
{
  if (m_RequestList.first().requestString.trimmed().startsWith("setvol"))
  {
      m_Status.volume = -1;
      emit volumeChanged(m_Status.volume);
  }

  m_RequestList.removeFirst();
}
