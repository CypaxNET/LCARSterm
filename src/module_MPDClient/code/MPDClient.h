/*********************************************//*!@addtogroup file Files*//*@{*/
/*!
 *******************************************************************************
 *
 * @author        Cypax
 *
 * @brief         Class declaration header file of class MPDClient.
 */
/************************************************************************//*@}*/

#ifndef MPDCLIENT_H
#define MPDCLIENT_H

/******************************************************************************/
/* Library includes                                                           */
/******************************************************************************/
#include <atomic>
#include <QObject>
#include <QThread>
#include <QtNetwork/QTcpSocket>
#include <QStringList>

/******************************************************************************/
/* Own includes                                                               */
/******************************************************************************/
#include "MPDCommon.h"
#include "MPDClientBase.h"

/******************************************************************************/
/* Constants (#define)                                                        */
/***************************************//*!@addtogroup define Constants*//*@{*/
/***** End of: define Constants *****************************************//*@}*/

/******************************************************************************/
/* Class                                                                      */
/******************************************//*!@addtogroup class Classes*//*@{*/
/**
 * @brief Objects of this class represent TCP clients for communication with a MPD server.
 *
 * A MPDClient object establishes a TCP connection with a MPD service and may be
 * used to send requests and evaluate corresponding responses.
 * The general procedure is non-blocking. Requests will be added to a FIFO buffer.
 * A thread sends the requests from the buffer sequentially and waits until a
 * response has been received before removing the current request from the buffer
 * and continue with the next oldest request.
 * When a response has been received, the MPDClient evaluates the message and
 * emits a respective signal.
 *
 * Especially when querying the MPD database, responses from the MPD server may
 * consist of several TCP messages. In its receive procedure the MPCClient
 * reassembles the complete response before evaluating it. However, no other
 * requests can be sent until the full response has been received. Due to this, it
 * it highly recommended to use separate MPDClient instances for controlling the
 * MPD (play, stop, next, ...) and for performing database queries.
**/
class MPDClient : public MPDClientBase
{
  Q_OBJECT

/******************************************************************************/
/* Types (typedef)                                                            */
/******************************************//*!@addtogroup typedef Types*//*@{*/
public:
  enum MPDCLIENT_TYPES_ENUM
  {
    TYPE_ARTIST   = 0,
    TYPE_ALBUM    = 1,
    TYPE_TITLE    = 2,
    TYPE_GENRE    = 3,
    TYPE_PLAYLIST = 4,
    TYPE_QUEUE    = 5
  };
  Q_ENUM(MPDCLIENT_TYPES_ENUM)

  typedef struct _MPD_ListItemStruct {
      QString uri;            /**< @brief Path and filename of song relatively to MPD music directory. */
      QString artist;         /**< @brief Embedded artist tag. */
      QString album;          /**< @brief Embedded album tag. */
      QString title;          /**< @brief Embedded title tag. */
      QString track;          /**< @brief Embedded track tag. */
      QString genre;          /**< @brief Embedded genre tag. */
      int secondsDuration;    /**< @brief Duration of song in seconds. */
      int songID;             /**< @brief ID of song in queue. */
      int songPos;            /**< @brief Position of song in queue. */
  } MPD_ListItemStruct;

  typedef struct _MPD_QueueStruct {
      int songCount;
      int currentSongPos;
      int currentSongID;
      int currentSongSecondsElapsed;
      int nextSongPos;
      int nextSongID;
      MPD_ListItemStruct currentSong;
      MPD_ListItemStruct nextSong;
  } MPD_QueueStruct;

  typedef struct _MPD_StatusStruct {
      bool  connected;      /**< @brief Connection status of TCP socket. true = connected, false = disconnected */
      int   playState;      /**< @brief Play state. @sa playStateChanged */
      int   volume;         /**< @brief Volume in seconds. @sa volumeChanged */
      bool  repeat;         /**< @brief Repeat flag. @sa repeatChanged */
      bool  random;         /**< @brief Random flag. @sa randomChanged */
      int   crossfade;      /**< @brief Crossfade value. @sa crossfadeChanged */
      int   updatingJobID;  /**< @brief ID of updating job */
  } MPD_StatusStruct;
	

  typedef struct _MPD_StatsStruct {
      int artists;    	/**< @brief Number of artists */
      int   albums;    	/**< @brief Number of albums */
      int   songs;      /**< @brief Number of songs */
      int  uptime;      /**< @brief Daemon uptime in seconds */
      int  db_playtime;	/**< @brief Last db update in UNIX time */
      int   playtime;   /**< @brief Time length of music played  */
  } MPD_StatsStruct;


/***** End of: typedef Types ********************************************//*@}*/

/******************************************************************************/
/* Properties (Q_PROPERTY)                                                    */
/**********************************//*!@addtogroup Q_PROPERTY Properties*//*@{*/
  Q_PROPERTY(int currentSongPos READ getCurrentSongPos NOTIFY currentSongPosChanged)
  Q_PROPERTY(int currentSongID READ getCurrentSongID NOTIFY currentSongIdChanged)
/***** End of: Q_PROPERTY Properties ************************************//*@}*/

/******************************************************************************/
/* Constructors                                                               */
/******************************************************************************/
public:
  explicit MPDClient(QString iniFileName, QObject* parent = NULL);

/******************************************************************************/
/* Destructor                                                                 */
/******************************************************************************/
public:

/******************************************************************************/
/* Operators                                                                  */
/******************************************************************************/
public:

/******************************************************************************/
/* Public function prototypes                                                 */
/******************************************************************************/
public:

/******************************************************************************/
/* Protected function prototypes                                              */
/******************************************************************************/
protected:
  void evaluateOkMessage();
  void evaluateAckMessage();

  bool evaluateStatus(QString aString);
  bool evaluateQueue(QString aString);
  bool evaluateArtistList(QString aString);
  bool evaluateAlbumList(QString aString);
  bool evaluateTitleList(QString aString);
  bool evaluateGenreList(QString aString);
  bool evaluatePlaylists(QString aString);
  bool evaluatePlaylistItems(QString aString);
  bool evaluateCurrentSong(QString aString);

/******************************************************************************/
/* Private function prototypes                                                */
/******************************************************************************/
private:

/******************************************************************************/
/* Signals                                                                    */
/******************************************************************************/
signals:
  // Signals from MPD status changes
  /**
   * @brief This signal will be emitted when the MPD volume has changed in comparison with the last known value.
   * @sa m_LastStatus
   * @param volume Volume in percent (0..100) or -1 if not readable
   */
  void volumeChanged(int volume);
  /**
   * @brief This signal will be emitted when the MPD play state has changed in comparison with the last known value.
   * @sa m_LastStatus
   * @param playState 1 = stopped, 2 = playing, 3 = paused
   */
  void playStateChanged(int playState);
  /**
   * @brief This signal will be emitted when the MPD repeat flag has changed in comparison with the last known value.
   * @sa m_LastStatus
   * @param repeatState true = repeat is enabled, false = repeat is disabled
   */
  void repeatChanged(bool repeatState);
  /**
   * @brief This signal will be emitted when the MPD random flag has changed in comparison with the last known value.
   * @sa m_LastStatus
   * @param randomState true = random mode is enabled, false = random mode is disabled
   */
  void randomChanged(bool randomState);
  /**
   * @brief This signal will be emitted when the MPD crossfade value has changed in comparison with the last known value.
   * @sa m_LastStatus
   * @param crossfade Crossfade value in seconds or -1 of not readable
   */
  void crossfadeChanged(int crossfade);
  /**
   * @brief This signal will be emitted when the updating ID has changed (when a DB update hast started or ended).
   * @sa m_LastStatus
   * @param crossfade ID of updating job
   */
  void updatingJobIDChanged(int updatingJobID);

  // Signals concerning current song queue
  void currentSongIdChanged(int id);
  void currentSongPosChanged(int pos);
  void nextSongIdChanged(int id);
  void nextSongPosChanged(int pos);
  void songCountChanged(int songCount);
  void currentSongSecondsElapsedChanged(int seconds);

  void queueUpdated(int count);
  /**
   * @brief The tags of the current song have changed, e.g. the title sent by
   * a radio stream. @param pos Position of the song in the queue
   */
  void currentSongTagsChanged(int pos);

  void playlistUpdated(int count);

  // Signals concerning database queries
  void artistListChanged(int count);
  void albumListChanged(int count);
  void titleListChanged(int count);
  void genreListChanged(int count);
  void playlistsChanged(int count);

/******************************************************************************/
/* Public slots                                                               */
/******************************************************************************/
public slots:
  void next();    /**< @brief Play next song in queue. */
  void prev();    /**< @brief Play previous song in queue. */
  void stop();    /**< @brief Stop playing. */
  void play();    /**< @brief Start playing. */
  void pause(bool bPause);    /**< @brief Pause or unpause playing. @param bPause true = pausing, false = continuing */
  void seek(int position);    /**< @brief Seek to position in current song. @param position Position to seek to in seconds */
  void random(bool bRandom);  /**< @brief Enable or disable random mode. @param bRandom true = random mode enabled, false = random mode disabled */
  void repeat(bool bRepeat);  /**< @brief Enable or disable repeat mode. @param bRepeat true = repeat mode enabled, false = repeat mode disabled */
  void toggleRandom();        /**< @brief Toggle random mode. */
  void toggleRepeat();        /**< @brief Toggle repeat mode. */
  void setCrossfade(unsigned int fadeDuration);   /**< @brief Set crossfade value. @param fadeDuration Crossfade duration in seconds. */
  void shuffle();     /**< @brief Shuffle queue. */
  void clearQueue();  /**< @brief Clear entire queue. */
  void updateDatabase();  /**< @brief Let MPD scan the music directory for new and changed files. */
  /**
   * @brief Add a song or a stream to the queue by its URI, e.g. an entry of a
   * stored playlist. Unlike addToQueue() this works without tags (streams).
   * @param uri Path relative to the music directory or URL of a stream
   */
  void addUri(QString uri);
  /**
   * @brief Read the tags of the current song again. A stream sends the title
   * of the song it is playing; MPD reports a change with "player".
   * @sa currentSongTagsChanged
   */
  void updateCurrentSong();
  void setVolume(unsigned int volume);    /**< @brief Set volume. @sa volumeChanged @param volume Volume in percent. */
  void playSong(unsigned int songPos);    /**< @brief Play specific song from queue. @param songPos Position of song in queue. */
  void removeSong(unsigned int songPos);  /**< @brief Remove song from queue. @param songPos Position of song in queue. */
  void loadPlaylist(QString playlist);    /**< @brief Add playlist to queue. @param playlist Path and filename of playlist reletively to MPD playlist directory. */

  /**
   * @brief Add a song to the queue which matches the given constraints.
   * Leave constraints empty to not use these filters.
   * @param artist_constraint Filter for embedded artist tag (default = "")
   * @param album_constraint Filter for embedded album tag (default = "")
   * @param title_constraint Filter for embedded title tag (default = "")
   * @param genre_constraint Filter for embedded genre tag (default = "")
   */
  void addToQueue(QString artist_constraint, QString album_constraint, QString title_constraint, QString genre_constraint);

  void updateStatus();    /**< @brief Update MPD status. */
  /**
   * @brief Update MPD status and emit all status signals, also for unchanged
   * values. For GUI elements created after the status has been received.
   */
  void refreshStatus();



  void listArtist();
  int getArtistCount();
  QString getArtist(int index);

  void listAlbum(QString artist_constraint);
  int getAlbumCount();
  QString getAlbum(int index);

  void listTitle(QString artist_constraint, QString album_constraint, QString genre_constraint);
  int getTitleCount();
  QString getTitle(int index);

  void listGenre();
  int getGenreCount();
  QString getGenre(int index);

  void listPlaylists();
  int getPlaylistsCount();
  QString getPlaylist(int index);


  void listPlaylistItems(QString plName);


  void updateQueue();

  int getQueueSize();
  int getSongCount();
  int getCurrentSongPos();
  int getCurrentSongID();
  int getCurrentSongSecondsElapsed();
  int getNextSongPos();
  int getNextSongID();

  QString getQueueURI(int i);
  QString getQueueTitle(int i);
  QString getQueueArtist(int i);
  QString getQueueAlbum(int i);
  QString getQueueGenre(int i);
  int getQueueDuration(int i);

  QString getPlaylistURI(int i);
  QString getPlaylistTitle(int i);
  QString getPlaylistArtist(int i);
  QString getPlaylistAlbum(int i);
  QString getPlaylistGenre(int i);
  int getPlaylistDuration(int i);



  MPD_StatusStruct getStatus();
  bool getStatusConnected();
  int getStatusPlayState();
  int getStatusVolume();
  bool getStatusRepeat();
  bool getStatusRandom();
  int getStatusCrossfade();
	int getStatusUpdatingJobID();

  /*
  bool toggleRepeat();
  bool toggleRandom();

  int listPlaylist();
  int listQueue();
  QString getPlaylist(int index);
  */

/******************************************************************************/
/* Protected slots                                                            */
/******************************************************************************/
protected slots:
  // Slots for TCP
  void connected();
  void disconnected();

/******************************************************************************/
/* Private slots                                                              */
/******************************************************************************/
private slots:

/******************************************************************************/
/* Protected attributes                                                       */
/******************************************************************************/
protected:
  MPD_StatusStruct            m_Status;
  MPD_StatusStruct            m_LastStatus;
  MPD_QueueStruct             m_Queue;
  MPD_QueueStruct             m_LastQueue;
  std::atomic<bool>           m_bForceStatusSignals {false}; //!< @see refreshStatus()
  QList<MPD_ListItemStruct>   m_QueueItems;
  QList<MPD_ListItemStruct>   m_PlaylistItems;
  QStringList                 m_ArtistList;
  QStringList                 m_AlbumList;
  QStringList                 m_TitleList;
  QStringList                 m_GenreList;
  QStringList                 m_Playlists;

/******************************************************************************/
/* Private attributes                                                         */
/******************************************************************************/
private:

};

/***** End of: Classes **************************************************//*@}*/

#endif // MPDCLIENT_H
/**** Last line of source code                                             ****/
