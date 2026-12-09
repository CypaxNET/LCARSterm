/**
*
* @file MPDClientUtils.cpp
* @brief Source file of MPDClient class utility functions.
* @author Cypax
**/
#include <QStringList>

#include "MPDClient.h"

/**
 * @brief Title and artist of a stream: the title is the song the station
 * plays (if it sends it), the artist the name of the station. Without the
 * song, the name of the station is the title.
 */
static void applyStationName(QString& title, QString& artist, const QString& stationName)
{
    if (stationName.isEmpty()) return;
    if (title.isEmpty())
    {
        title = stationName;
    }
    else if (artist.isEmpty())
    {
        artist = stationName;
    }
}

bool MPDClient::evaluatePlaylists(QString aString)
{
    QStringList aList = aString.split(MPD_LIST_DELIMITER);
    int iListSize = aList.size();

    m_Playlists.clear();

    for (int i = 0; i < iListSize; i++)
    {
        QString aPlaylist = aList.at(i).trimmed();
        if (aPlaylist.startsWith("Last-Modified")) continue;
        aPlaylist.remove("playlist:", Qt::CaseInsensitive);
        aPlaylist = aPlaylist.trimmed();

        if (aPlaylist.isEmpty()) aPlaylist = MPD_UNKNOWN_TAG;

        m_Playlists.append(aPlaylist);
    } // end: for

    m_Playlists.sort();

    emit playlistsChanged(m_Playlists.size());

    return true;
}



bool MPDClient::evaluateGenreList(QString aString)
{
    QStringList aList = aString.split(MPD_LIST_DELIMITER);
    int iListSize = aList.size();

    m_GenreList.clear();

    for (int i = 0; i < iListSize; i++)
    {
        QString aGenre = aList.at(i).trimmed();
        if ("OK" == aGenre) continue;
        aGenre.remove("genre:", Qt::CaseInsensitive);
        aGenre = aGenre.trimmed();

        if (aGenre.isEmpty()) aGenre = MPD_UNKNOWN_TAG;

        m_GenreList.append(aGenre);
    } // end: for

    m_GenreList.sort();

    emit genreListChanged(m_GenreList.size());

    return true;
}

bool MPDClient::evaluateTitleList(QString aString)
{
    QStringList aList = aString.split(MPD_LIST_DELIMITER);
    int iListSize = aList.size();

    m_TitleList.clear();

    for (int i = 0; i < iListSize; i++)
    {
        QString aTitle = aList.at(i).trimmed();
        if ("OK" == aTitle) continue;
        aTitle.remove("Title:", Qt::CaseInsensitive);
        aTitle = aTitle.trimmed();

        if (aTitle.isEmpty()) aTitle = MPD_UNKNOWN_TAG;

        m_TitleList.append(aTitle);
    } // end: for

    m_TitleList.sort();

    emit titleListChanged(m_TitleList.size());

    return true;
}

bool MPDClient::evaluateAlbumList(QString aString)
{
    QStringList aList = aString.split(MPD_LIST_DELIMITER);
    int iListSize = aList.size();

    m_AlbumList.clear();

    for (int i = 0; i < iListSize; i++)
    {
        QString aAlbum = aList.at(i).trimmed();
        if ("OK" == aAlbum) continue;
        aAlbum.remove("Album:", Qt::CaseInsensitive);
        aAlbum = aAlbum.trimmed();

        if (aAlbum.isEmpty()) aAlbum = MPD_UNKNOWN_TAG;

        m_AlbumList.append(aAlbum);
    } // end: for

    m_AlbumList.sort();

    emit albumListChanged(m_AlbumList.size());

    return true;
}



bool MPDClient::evaluateArtistList(QString aString)
{
    QStringList aList = aString.split(MPD_LIST_DELIMITER);
    int iListSize = aList.size();

    m_ArtistList.clear();

    for (int i = 0; i < iListSize; i++)
    {
        QString aArtist = aList.at(i).trimmed();
        if ("OK" == aArtist) continue;
        aArtist.remove("Artist:", Qt::CaseInsensitive);
        aArtist = aArtist.trimmed();

        if (aArtist.isEmpty()) aArtist = MPD_UNKNOWN_TAG;

        m_ArtistList.append(aArtist);
    } // end: for

    m_ArtistList.sort();

    emit artistListChanged(m_ArtistList.size());

    return true;
}

bool MPDClient::evaluateStatus(QString aString)
{
    int itemCount = 0;
    // after refreshStatus(): emit all signals, not only those of changed values
    const bool force = m_bForceStatusSignals.exchange(false);
    bool bUpdatingDb = false;   // "updating_db" is only sent while MPD updates its database

    QStringList aList = aString.split(MPD_LIST_DELIMITER);
    int iListSize = aList.size();

    for (int i = 0; i < iListSize; i++)
    {
        QString aListItem = aList.at(i);
        int iPosCol = aListItem.indexOf(":");

        if (-1 == iPosCol)
        {
            continue;
        }

        QString aArgument = aListItem.right(aListItem.length() - (iPosCol + 2));
        bool bConvResult = false;

        if (true == aListItem.startsWith("volume: "))
        {
            itemCount++;

            int iValue = aArgument.toInt(&bConvResult);
            if (true == bConvResult) m_Status.volume = iValue;
            else m_Status.volume = -1;
            if (force || (m_Status.volume != m_LastStatus.volume)) emit volumeChanged(m_Status.volume);
        }
        else if (true == aListItem.startsWith("repeat: "))
        {
            itemCount++;

            if (true == aArgument.startsWith(MPD_TRUE)) m_Status.repeat = true;
            else m_Status.repeat = false;

            if (force || (m_Status.repeat != m_LastStatus.repeat)) emit repeatChanged(m_Status.repeat);
        }
        else if (true == aListItem.startsWith("random: "))
        {
            itemCount++;

            if (true == aArgument.startsWith(MPD_TRUE)) m_Status.random = true;
            else m_Status.random = false;

            if (force || (m_Status.random != m_LastStatus.random)) emit randomChanged(m_Status.random);
        }
        else if (true == aListItem.startsWith("state: "))
        {
            itemCount++;

            if (true == aArgument.startsWith("stop")) m_Status.playState = 1;
            else if (true == aArgument.startsWith("play")) m_Status.playState = 2;
            else if (true == aArgument.startsWith("pause")) m_Status.playState = 3;
            else m_Status.playState = 0;

            if (force || (m_Status.playState != m_LastStatus.playState)) emit playStateChanged(m_Status.playState);

        }
        else if (true == aListItem.startsWith("playlistlength: "))
        {
            itemCount++;

            int iValue = aArgument.toInt(&bConvResult);
            if (true == bConvResult) m_Queue.songCount = iValue;
            else m_Queue.songCount  = -1;

            if (force || (m_Queue.songCount != m_LastQueue.songCount)) emit songCountChanged(m_Queue.songCount);
        }
        else if (true == aListItem.startsWith("song: "))
        {
            itemCount++;

            int iValue = aArgument.toInt(&bConvResult);
            if (true == bConvResult) m_Queue.currentSongPos = iValue;
            else m_Queue.currentSongPos  = -1;

            if (force || (m_Queue.currentSongPos != m_LastQueue.currentSongPos)) emit currentSongPosChanged(m_Queue.currentSongPos);
        }
        else if (true == aListItem.startsWith("songid: "))
        {
            itemCount++;

            int iValue = aArgument.toInt(&bConvResult);
            if (true == bConvResult) m_Queue.currentSongID = iValue;
            else m_Queue.currentSongID = -1;

            if (force || (m_Queue.currentSongID != m_LastQueue.currentSongID)) emit currentSongIdChanged(m_Queue.currentSongID);
        }
        else if (true == aListItem.startsWith("nextsong: "))
        {
            itemCount++;

            int iValue = aArgument.toInt(&bConvResult);
            if (true == bConvResult) m_Queue.nextSongPos = iValue;
            else m_Queue.nextSongPos = -1;

            if (force || (m_Queue.nextSongPos != m_LastQueue.nextSongPos)) emit nextSongPosChanged(m_Queue.nextSongPos);
        }
        else if (true == aListItem.startsWith("nextsongid: "))
        {
            itemCount++;

            int iValue = aArgument.toInt(&bConvResult);
            if (true == bConvResult) m_Queue.nextSongID = iValue;
            else m_Queue.nextSongID = -1;

            if (force || (m_Queue.nextSongID != m_LastQueue.nextSongID)) emit nextSongIdChanged(m_Queue.nextSongID);
        }
        else if (true == aListItem.startsWith("time: "))
        {
            itemCount++;

            iPosCol = aArgument.indexOf(":");
            if (-1 != iPosCol) aArgument = aArgument.left(iPosCol);
            int iValue = aArgument.toInt(&bConvResult);
            if (true == bConvResult) m_Queue.currentSongSecondsElapsed = iValue;
            else m_Queue.currentSongSecondsElapsed = -1;

            if (force || (m_Queue.currentSongSecondsElapsed != m_LastQueue.currentSongSecondsElapsed)) emit currentSongSecondsElapsedChanged(m_Queue.currentSongSecondsElapsed);
        }
        else if (true == aListItem.startsWith("updating_db: "))
        {
            itemCount++;
            bUpdatingDb = true;

            iPosCol = aArgument.indexOf(":");
            if (-1 != iPosCol) aArgument = aArgument.left(iPosCol);
            int iValue = aArgument.toInt(&bConvResult);
            if (true == bConvResult) m_Status.updatingJobID = iValue;
            else m_Status.updatingJobID = -1;

            if (force || (m_Status.updatingJobID != m_LastStatus.updatingJobID)) emit updatingJobIDChanged(m_Status.updatingJobID);
        }

    } // end: for

    if (false == bUpdatingDb)
    {
        // no update running (any more)
        m_Status.updatingJobID = -1;
        if (force || (m_Status.updatingJobID != m_LastStatus.updatingJobID)) emit updatingJobIDChanged(m_Status.updatingJobID);
    }

    m_LastStatus = m_Status;
    m_LastQueue = m_Queue;

    return (itemCount > 0 ? true : false);
}


bool MPDClient::evaluatePlaylistItems(QString aString)
{
  m_PlaylistItems.clear();

  MPD_ListItemStruct songObject;

  aString = aString.trimmed();

  QStringList aList = aString.split("file: ");
  int iListSize = aList.size();

  for (int i = 0; i < iListSize; i++)
  {
      QString aListItem = aList.at(i);

      if (aListItem.isEmpty())
      {
          continue;
      }

      songObject.album = "";
      songObject.artist = "";
      songObject.genre = "";
      songObject.secondsDuration = -1;
      songObject.songID = -1;
      songObject.title = "";
      songObject.track = "";
      songObject.uri = "";

      QStringList songItems = aListItem.split(MPD_LIST_DELIMITER);
      int iSongItemCount = songItems.size();

      songObject.uri = songItems.at(0).trimmed();

      int itemCount = 0;
      bool bConvResult;

      for (int ii = 1; ii < iSongItemCount; ii++)
      {
          QString aSongItem = songItems.at(ii);

          int iPosCol = aSongItem.indexOf(":");
          if (-1 == iPosCol)
          {
              continue;
          }

          QString aArgument = aSongItem.right(aSongItem.length() - (iPosCol + 2));

          if (true == aSongItem.startsWith("Time: "))
          {
              itemCount++;

              int iValue = aArgument.toInt(&bConvResult);
              if (true == bConvResult) songObject.secondsDuration = iValue;
          }
          else if (true == aSongItem.startsWith("Artist: "))
          {
              itemCount++;
              songObject.artist = aArgument;
          }
          else if (true == aSongItem.startsWith("Track: "))
          {
              itemCount++;
              songObject.track = aArgument;
          }
          else if (true == aSongItem.startsWith("Genre: "))
          {
              itemCount++;
              songObject.genre = aArgument;
          }
          else if (true == aSongItem.startsWith("Album: "))
          {
              itemCount++;
              songObject.album = aArgument;
          }
          else if (true == aSongItem.startsWith("Pos: "))
          {
              int iValue = aArgument.toInt(&bConvResult);
              if (true == bConvResult) songObject.songPos = iValue;
          }
          else if (true == aSongItem.startsWith("Id: "))
          {
              int iValue = aArgument.toInt(&bConvResult);
              if (true == bConvResult) songObject.songID = iValue;
          }
          else if (true == aSongItem.startsWith("Title: "))
          {
              itemCount++;
              songObject.title = aArgument;
          }

      } // for ii

      // streams usually have no tags at all, only their URL
      if ((itemCount > 0) || (false == songObject.uri.isEmpty()))
      {
          m_PlaylistItems.append(songObject);
      }
  }

  emit playlistUpdated(m_PlaylistItems.size());

  return true;
}


bool MPDClient::evaluateQueue(QString aString)
{
    m_QueueItems.clear();

    MPD_ListItemStruct songObject;

    aString = aString.trimmed();

    QStringList aList = aString.split("file: ");
    int iListSize = aList.size();

    for (int i = 0; i < iListSize; i++)
    {
        QString aListItem = aList.at(i);

        if (aListItem.isEmpty())
        {
            continue;
        }

        songObject.album = "";
        songObject.artist = "";
        songObject.genre = "";
        songObject.secondsDuration = -1;
        songObject.songID = -1;
        songObject.title = "";
        songObject.track = "";
        songObject.uri = "";

        QStringList songItems = aListItem.split(MPD_LIST_DELIMITER);
        int iSongItemCount = songItems.size();

        songObject.uri = songItems.at(0).trimmed();
        QString stationName;    // "Name" of a stream (radio station)

        int itemCount = 0;
        bool bConvResult;

        for (int ii = 1; ii < iSongItemCount; ii++)
        {
            QString aSongItem = songItems.at(ii);

            int iPosCol = aSongItem.indexOf(":");
            if (-1 == iPosCol)
            {
                continue;
            }

            QString aArgument = aSongItem.right(aSongItem.length() - (iPosCol + 2));

            if (true == aSongItem.startsWith("Time: "))
            {
                itemCount++;

                int iValue = aArgument.toInt(&bConvResult);
                if (true == bConvResult) songObject.secondsDuration = iValue;
            }
            else if (true == aSongItem.startsWith("Artist: "))
            {
                itemCount++;
                songObject.artist = aArgument;
            }
            else if (true == aSongItem.startsWith("Track: "))
            {
                itemCount++;
                songObject.track = aArgument;
            }
            else if (true == aSongItem.startsWith("Genre: "))
            {
                itemCount++;
                songObject.genre = aArgument;
            }
            else if (true == aSongItem.startsWith("Album: "))
            {
                itemCount++;
                songObject.album = aArgument;
            }
            else if (true == aSongItem.startsWith("Pos: "))
            {
                int iValue = aArgument.toInt(&bConvResult);
                if (true == bConvResult) songObject.songPos = iValue;
            }
            else if (true == aSongItem.startsWith("Id: "))
            {
                int iValue = aArgument.toInt(&bConvResult);
                if (true == bConvResult) songObject.songID = iValue;
            }
            else if (true == aSongItem.startsWith("Name: "))
            {
                stationName = aArgument;
            }
            else if (true == aSongItem.startsWith("Title: "))
            {
                itemCount++;
                songObject.title = aArgument;
            }

        } // for ii

        applyStationName(songObject.title, songObject.artist, stationName);

        // streams may have no tags at all, only their URL; without them in
        // the list, the indices would not match the queue of MPD any more
        if ((itemCount > 0) || (false == songObject.uri.isEmpty()))
        {
            m_QueueItems.append(songObject);
        }
    }

    emit queueUpdated(m_QueueItems.size());

    return (m_QueueItems.size() == m_Queue.songCount ? true : false);
}

bool MPDClient::evaluateCurrentSong(QString aString)
{
    QString uri, title, artist, stationName;
    int pos = -1;

    const QStringList aList = aString.trimmed().split(MPD_LIST_DELIMITER);
    for (const QString& aItem : aList)
    {
        int iPosCol = aItem.indexOf(": ");
        if (-1 == iPosCol) continue;
        const QString aKey = aItem.left(iPosCol);
        const QString aArgument = aItem.mid(iPosCol + 2);

        if ("file" == aKey)        uri = aArgument.trimmed();
        else if ("Title" == aKey)  title = aArgument;
        else if ("Artist" == aKey) artist = aArgument;
        else if ("Name" == aKey)   stationName = aArgument;
        else if ("Pos" == aKey)    pos = aArgument.toInt();
    }
    applyStationName(title, artist, stationName);

    // only if the queue still matches (it may be read again just now)
    if ((pos < 0) || (pos >= m_QueueItems.size()) || (m_QueueItems.at(pos).uri != uri))
    {
        return false;
    }
    MPD_ListItemStruct& song = m_QueueItems[pos];
    if ((song.title != title) || (song.artist != artist))
    {
        song.title = title;
        song.artist = artist;
        emit currentSongTagsChanged(pos);
    }
    return true;
}
