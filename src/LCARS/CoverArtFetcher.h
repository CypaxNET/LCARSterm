/**
* @file CoverArtFetcher.h
*
* @brief Looks up cover images online (MusicBrainz / Cover Art Archive, then
*        the iTunes Search API) and keeps them in a cache directory.
*
* Used by LcarsPreviewImage when a song has no cover of its own (no embedded
* picture, no cover.jpg / folder.jpg), and for radio streams.
*
* Search order (steps without the needed tags are left out):
*  1. iTunes album by artist and album
*  2. iTunes song by artist and title (songs on compilations, radio)
*  3. MusicBrainz release by artist and album  } for what iTunes does not
*  4. MusicBrainz recording by artist and title } know; MusicBrainz is often
*  5. front cover of the albums found, at the   } busy (503), so it comes
*     Cover Art Archive                         } second
*
* - One lookup at a time; MusicBrainz is asked at most about once per second,
*   iTunes at most every 3 seconds (their usage rules). A busy server (503)
*   or a network error is retried twice; then the next service is asked.
* - Found covers are saved as JPEG (max. 600 px) in
*   <generic cache location>/LCARSterm/covers, e.g. ~/.cache/LCARSterm/covers.
* - "Not found" is saved too (empty marker file), so the same album is not
*   searched again for 30 days. Network errors are not saved.
*
* @author Cypax
**/
#ifndef COVERARTFETCHER_H
#define COVERARTFETCHER_H

#include <QObject>
#include <QString>
#include <QStringList>
#include <QList>
#include <QSet>
#include <QUrl>
#include <QElapsedTimer>
#include <QNetworkAccessManager>

class QNetworkReply;

class CoverArtFetcher : public QObject
{
  Q_OBJECT

public:
  static CoverArtFetcher* instance();

  /** User-Agent of all requests; MusicBrainz asks for name, version and contact. */
  void setUserAgent(const QString& userAgent);

  /** Switch the online search on or off (e.g. from the INI file). Default: on. */
  void setEnabled(bool enabled);
  bool isEnabled() const;

  /**
   * @brief Key of a cover: artist and album, or artist and title if there is
   * no album (radio). Empty if there is nothing to search for.
   */
  static QString coverKey(const QString& artist, const QString& album, const QString& title);

  /** Path of the cached cover, or empty if it is not in the cache. */
  QString cachedFile(const QString& key) const;

  /** true if the cover was searched for before (less than 30 days ago) and not found. */
  bool isKnownMissing(const QString& key) const;

  /**
   * @brief Search the cover online (in the background).
   * Emits coverFinished() when done; nothing happens if the search is off,
   * or the key is already queued, in the cache or known to be missing.
   */
  void request(const QString& artist, const QString& album, const QString& title);

signals:
  /** Lookup done: filePath is the cached file, or empty if no cover was found. */
  void coverFinished(const QString& key, const QString& filePath);

private:
  explicit CoverArtFetcher(QObject* parent = nullptr);

  enum Step { StepMbRelease, StepMbRecording, StepCoverArtArchive, StepITunesAlbum, StepITunesSong, StepITunesImage };

  struct Job
  {
    QString key;
    QString artist;           // cleaned for the search
    QString album;
    QString title;
    QList<Step> steps;        // still to do
    QStringList releaseIds;   // MusicBrainz releases to try at the Cover Art Archive
    int releaseIndex = 0;
    QUrl imageUrl;            // iTunes artwork
    int retries = 0;
    bool hadError = false;    // a step failed: "not found" is not remembered
  };

  QString cacheDir() const;
  QString cacheBaseName(const QString& key) const;

  void startNext();
  void runStep();
  void nextStep();
  void retryLater();
  void finishJob(const QString& filePath, bool remember);

  void get(const QUrl& url);
  void onReply(QNetworkReply* reply);
  void evaluateMusicBrainz(const QByteArray& data, bool isRelease);
  bool evaluateITunes(const QByteArray& data);
  bool saveImage(const QByteArray& data);

  QNetworkAccessManager m_Network;
  QString               m_UserAgent;
  bool                  m_bEnabled = true;
  QList<Job>            m_Queue;           // first entry: the job in progress
  bool                  m_bBusy = false;
  QSet<QString>         m_FailedThisRun;   // network errors: not again until restart
  QElapsedTimer         m_LastMusicBrainz;
  QElapsedTimer         m_LastITunes;
};

#endif // COVERARTFETCHER_H
