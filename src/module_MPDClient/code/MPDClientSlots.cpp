/**
*
* @file MPDClientSlots.cpp
* @brief Source file of MPDClient class public slots and related functions.
* @author Cypax
**/
#include "MPDClient.h"

#define INVALID_INDEX_RETURN_STRING    "INVALID INDEX"

void MPDClient::next()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    bufferRequest(E_MPD_NEXT);
}

void MPDClient::prev()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    bufferRequest(E_MPD_PREV);
}

void MPDClient::play()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    bufferRequest(E_MPD_PLAY);
}

void MPDClient::stop()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    bufferRequest(E_MPD_STOP);
}

void MPDClient::pause(bool bPause)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    if (true == bPause)
    {
        bufferRequest(E_MPD_PAUSE, MPD_TRUE);
    }
    else
    {
        bufferRequest(E_MPD_PAUSE, MPD_FALSE);
    }
}

void MPDClient::updateQueue()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    bufferRequest(E_MPD_UPDATEQUEUE);
}

void MPDClient::updateStatus()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    bufferRequest(E_MPD_STATUS);
}

void MPDClient::refreshStatus()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    m_bForceStatusSignals = true;
    bufferRequest(E_MPD_STATUS);
}

void MPDClient::seek(int position)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    QString strValue = QString::number(m_Queue.currentSongPos) + " " + QString::number(position);
    bufferRequest(E_MPD_SEEK, strValue);
}

void MPDClient::random(bool bRandom)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    if (true == bRandom)
    {
        bufferRequest(E_MPD_RANDOM, MPD_TRUE);
    }
    else
    {
        bufferRequest(E_MPD_RANDOM, MPD_FALSE);
    }
}

void MPDClient::repeat(bool bRepeat)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    if (true == bRepeat)
    {
        bufferRequest(E_MPD_REPEAT, MPD_TRUE);
    }
    else
    {
        bufferRequest(E_MPD_REPEAT, MPD_FALSE);
    }
}

void MPDClient::toggleRandom()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    bufferRequest(E_MPD_RANDOM);
}

void MPDClient::toggleRepeat()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    bufferRequest(E_MPD_REPEAT);
}


void MPDClient::setCrossfade(unsigned int fadeDuration)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    QString strValue = QString::number(fadeDuration);
    bufferRequest(E_MPD_CROSSFADE, strValue);
}

void MPDClient::shuffle()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    bufferRequest(E_MPD_SHUFFLE);
}

void MPDClient::setVolume(unsigned int volume)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    QString strValue = QString::number(volume);
    if (volume > 100) volume = 100;
    bufferRequest(E_MPD_VOLUME, strValue);
}

void MPDClient::playSong(unsigned int songPos)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    QString strValue = QString::number(songPos);
    bufferRequest(E_MPD_PLAYSONG, strValue);
}

void MPDClient::removeSong(unsigned int songPos)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    QString strValue = QString::number(songPos);
    bufferRequest(E_MPD_REMOVESONG, strValue);
}

void MPDClient::clearQueue()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    bufferRequest(E_MPD_CLEARQUEUE);
}

void MPDClient::updateDatabase()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    bufferRequest(E_MPD_UPDATEDB);
}

void MPDClient::updateCurrentSong()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    bufferRequest(E_MPD_CURRENTSONG);
}

void MPDClient::addUri(QString uri)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    uri = uri.trimmed();
    if (uri.isEmpty()) return;
    // MPD protocol: argument in quotes, backslash and quote escaped
    uri.replace("\\", "\\\\").replace("\"", "\\\"");
    bufferRequest(E_MPD_ADDURI, "\"" + uri + "\"");
}

void MPDClient::loadPlaylist(QString playlist)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    bufferRequest(E_MPD_LOADPLAYLIST, playlist);
}

void MPDClient::addToQueue(QString artist_constraint, QString album_constraint, QString title_constraint, QString genre_constraint)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    QString argument;

    if (artist_constraint == MPD_UNKNOWN_TAG) argument += " artist \"\"";
    else if (!artist_constraint.isEmpty()) argument += " artist \"" + artist_constraint + "\"";

    if (album_constraint  == MPD_UNKNOWN_TAG) argument += " album \"\"";
    else if (!album_constraint.isEmpty())  argument += " album \"" + album_constraint + "\"";

    if (title_constraint  == MPD_UNKNOWN_TAG) argument += " title \"\"";
    else if (!title_constraint.isEmpty())  argument += " title \"" + title_constraint + "\"";

    if (genre_constraint  == MPD_UNKNOWN_TAG) argument += " genre \"\"";
    else if (!genre_constraint.isEmpty())  argument += " genre \"" + genre_constraint + "\"";

    qDebug() << "adding to queue: " << argument.trimmed();
    bufferRequest(E_MPD_ADDTOQUEUE, argument.trimmed());
}

void MPDClient::listArtist()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    bufferRequest(E_MPD_LISTARTIST, "artist");
}

int MPDClient::getArtistCount()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_ArtistList.size();
}

QString MPDClient::getArtist(int index)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    if ((index < m_ArtistList.size()) && (index >= 0) )
    {
        return m_ArtistList.at(index);
    }
    return INVALID_INDEX_RETURN_STRING;
}

void MPDClient::listAlbum(QString artist_constraint = "")
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    QString param = "album";
    if (!artist_constraint.isEmpty())
    {
        param.append(" artist \"");
        param.append(artist_constraint);
        param.append("\"");
    }
    bufferRequest(E_MPD_LISTALBUM, param);
}

int MPDClient::getAlbumCount()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_AlbumList.size();
}

QString MPDClient::getAlbum(int index)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    if ((index < m_AlbumList.size()) && (index >= 0) )
    {
        return m_AlbumList.at(index);
    }
    return INVALID_INDEX_RETURN_STRING;
}

void MPDClient::listTitle(QString artist_constraint = "", QString album_constraint = "", QString genre_constraint = "")
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    QString param = "title";
    if (!artist_constraint.isEmpty())
    {
        param.append(" artist \"");
        param.append(artist_constraint);
        param.append("\"");
    }
    if (!album_constraint.isEmpty())
    {
        param.append(" album \"");
        param.append(album_constraint);
        param.append("\"");
    }
    if (!genre_constraint.isEmpty())
    {
        param.append(" genre \"");
        param.append(genre_constraint);
        param.append("\"");
    }
    bufferRequest(E_MPD_LISTTITLE, param);
}

int MPDClient::getTitleCount()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_TitleList.size();
}

QString MPDClient::getTitle(int index)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    if ( (index < m_TitleList.size()) && (index >= 0) )
    {
        return m_TitleList.at(index);
    }
    return INVALID_INDEX_RETURN_STRING;
}

void MPDClient::listGenre()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    bufferRequest(E_MPD_LISTGENRE, "genre");
}

int MPDClient::getGenreCount()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_GenreList.size();
}

QString MPDClient::getGenre(int index)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    if ( (index < m_GenreList.size()) && (index >= 0) )
    {
        return m_GenreList.at(index);
    }
    return INVALID_INDEX_RETURN_STRING;
}


void MPDClient::listPlaylistItems(QString plName)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
  bufferRequest(E_MPD_LISTPLAYLISTITEMS, plName);
}




void MPDClient::listPlaylists()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
  bufferRequest(E_MPD_LISTPLAYLISTS, "");
}

int MPDClient::getPlaylistsCount()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_Playlists.size();
}

QString MPDClient::getPlaylist(int index)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    if ( (index < m_Playlists.size()) && (index >= 0) )
    {
        return m_Playlists.at(index);
    }
    return INVALID_INDEX_RETURN_STRING;
}



int MPDClient::getQueueSize()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_QueueItems.size();
}

int MPDClient::getSongCount()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_Queue.songCount;
}

int MPDClient::getCurrentSongPos()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_Queue.currentSongPos;
}

int MPDClient::getCurrentSongID()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_Queue.currentSongID;
}

int MPDClient::getCurrentSongSecondsElapsed()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_Queue.currentSongSecondsElapsed;
}

int MPDClient::getNextSongPos()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_Queue.nextSongPos;
}

int MPDClient::getNextSongID()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_Queue.nextSongID;
}

QString MPDClient::getQueueURI(int i)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    if ( (i < m_QueueItems.size()) && (i >= 0) )
    {
        return m_QueueItems.at(i).uri;
    }
    return INVALID_INDEX_RETURN_STRING;
}

QString MPDClient::getQueueTitle(int i)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    if ( (i < m_QueueItems.length()) && (i >= 0) )
    {
        return m_QueueItems.at(i).title;
    }
    return INVALID_INDEX_RETURN_STRING;
}

QString MPDClient::getQueueArtist(int i)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    if ( (i < m_QueueItems.length()) && (i >= 0) )
    {
        return m_QueueItems.at(i).artist;
    }
    return INVALID_INDEX_RETURN_STRING;
}

QString MPDClient::getQueueAlbum(int i)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    if ( (i < m_QueueItems.length()) && (i >= 0) )
    {
        return m_QueueItems.at(i).album;
    }
    return INVALID_INDEX_RETURN_STRING;
}

QString MPDClient::getQueueGenre(int i)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    if ( (i < m_QueueItems.length()) && (i >= 0) )
    {
        return m_QueueItems.at(i).genre;
    }
    return INVALID_INDEX_RETURN_STRING;
}

int MPDClient::getQueueDuration(int i)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    if ( (i < m_QueueItems.length()) && (i >= 0) )
    {
        return m_QueueItems.at(i).secondsDuration;
    }
    return 0;
}


QString MPDClient::getPlaylistURI(int i)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    if ( (i < m_PlaylistItems.size()) && (i >= 0) )
    {
        return m_PlaylistItems.at(i).uri;
    }
    return INVALID_INDEX_RETURN_STRING;
}

QString MPDClient::getPlaylistTitle(int i)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
  if ( (i < m_PlaylistItems.length()) && (i >= 0) )
  {
      return m_PlaylistItems.at(i).title;
  }
  return INVALID_INDEX_RETURN_STRING;
}

QString MPDClient::getPlaylistArtist(int i)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
  if ( (i < m_PlaylistItems.length()) && (i >= 0) )
  {
      return m_PlaylistItems.at(i).artist;
  }
  return INVALID_INDEX_RETURN_STRING;
}

QString MPDClient::getPlaylistAlbum(int i)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
  if ( (i < m_PlaylistItems.length()) && (i >= 0) )
  {
      return m_PlaylistItems.at(i).album;
  }
  return INVALID_INDEX_RETURN_STRING;
}

QString MPDClient::getPlaylistGenre(int i)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
  if ( (i < m_PlaylistItems.length()) && (i >= 0) )
  {
      return m_PlaylistItems.at(i).genre;
  }
  return INVALID_INDEX_RETURN_STRING;
}

int MPDClient::getPlaylistDuration(int i)
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
  if ( (i < m_PlaylistItems.length()) && (i >= 0) )
  {
      return m_PlaylistItems.at(i).secondsDuration;
  }
  return 0;
}




MPDClient::MPD_StatusStruct MPDClient::getStatus()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_Status;
}

bool MPDClient::getStatusConnected()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_Status.connected;
}

int MPDClient::getStatusPlayState()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_Status.playState;
}

int MPDClient::getStatusVolume()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_Status.volume;
}

bool MPDClient::getStatusRepeat()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_Status.repeat;
}

bool MPDClient::getStatusRandom()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_Status.random;
}

int MPDClient::getStatusCrossfade()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_Status.crossfade;
}

int MPDClient::getStatusUpdatingJobID()
{
    QMutexLocker locker(&m_DataMutex);  // data of the TCP thread
    return m_Status.updatingJobID;
}

