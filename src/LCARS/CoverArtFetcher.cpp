/**
* @file CoverArtFetcher.cpp
*
* @brief Source file of CoverArtFetcher class.
* @author Cypax
**/
#include "CoverArtFetcher.h"

#include <QCryptographicHash>
#include <QDateTime>
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QImage>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QTimer>
#include <QUrlQuery>

namespace
{
  const int MAX_IMAGE_SIZE          = 600;    // px
  const int MUSICBRAINZ_INTERVAL_MS = 1100;   // MusicBrainz: about 1 request per second
  const int ITUNES_INTERVAL_MS      = 3000;   // iTunes: about 20 requests per minute
  const int MIN_MUSICBRAINZ_SCORE   = 90;     // 0..100, how well a search result matches
  const int MAX_GROUPS_TO_TRY       = 4;      // release groups asked at the Cover Art Archive
  const int MISSING_RETRY_DAYS      = 30;
  const int TRANSFER_TIMEOUT_MS     = 15000;
  const int MAX_RETRIES             = 2;      // busy server or network error
  const int RETRY_DELAY_MS          = 5000;   // times the number of the retry

  /** lower case, single spaces: "The  Corrs" and "the corrs" are the same */
  QString normalized(const QString& s)
  {
    return s.simplified().toLower();
  }

  /** "Artist feat. Other" -> "Artist": the search finds the main artist */
  QString cleanArtist(const QString& s)
  {
    static const QRegularExpression featuring("\\s+(feat\\.?|ft\\.|featuring)\\s.*$", QRegularExpression::CaseInsensitiveOption);
    return QString(s).remove(featuring).simplified();
  }

  /**
   * "Title (Radio Edit)" -> "Title", "Album <xyz> (disc 2)" -> "Album":
   * versions and discs in brackets are often named differently; "???" are
   * characters lost in the tags
   */
  QString cleanTitle(const QString& s)
  {
    static const QRegularExpression brackets("\\s*[\\(\\[<][^\\)\\]>]*[\\)\\]>]");
    static const QRegularExpression lost("\\?{2,}");
    const QString cleaned = QString(s).remove(brackets).remove(lost).simplified();
    return cleaned.isEmpty() ? s.simplified() : cleaned;
  }

  /** a phrase for the MusicBrainz (Lucene) search: in quotes, " and \ escaped */
  QString phrase(QString s)
  {
    s.replace("\\", "\\\\").replace("\"", "\\\"");
    return "\"" + s + "\"";
  }

  int delayFor(const QElapsedTimer& last, int interval)
  {
    if (!last.isValid())
    {
      return 0;
    }
    return qMax(0, interval - static_cast<int>(last.elapsed()));
  }
}

CoverArtFetcher* CoverArtFetcher::instance()
{
  static CoverArtFetcher* s_pInstance = new CoverArtFetcher();
  return s_pInstance;
}

CoverArtFetcher::CoverArtFetcher(QObject* parent) : QObject(parent)
{
  m_UserAgent = "LCARSterm ( https://github.com/CypaxNET/LCARSterm )";
  m_Network.setTransferTimeout(TRANSFER_TIMEOUT_MS);
}

void CoverArtFetcher::setUserAgent(const QString& userAgent)
{
  m_UserAgent = userAgent;
}

void CoverArtFetcher::setEnabled(bool enabled)
{
  m_bEnabled = enabled;
}

bool CoverArtFetcher::isEnabled() const
{
  return m_bEnabled;
}

QString CoverArtFetcher::coverKey(const QString& artist, const QString& album, const QString& title)
{
  const QString a = normalized(artist);
  if (a.isEmpty())
  {
    return QString();
  }
  if (!normalized(album).isEmpty())
  {
    return a + "\n" + normalized(album);
  }
  if (!normalized(title).isEmpty())
  {
    return a + "\n\n" + normalized(title);
  }
  return QString();
}

QString CoverArtFetcher::cacheDir() const
{
  return QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation) + "/LCARSterm/covers";
}

QString CoverArtFetcher::cacheBaseName(const QString& key) const
{
  const QByteArray hash = QCryptographicHash::hash(key.toUtf8(), QCryptographicHash::Sha1).toHex();
  return cacheDir() + "/" + QString::fromLatin1(hash);
}

QString CoverArtFetcher::cachedFile(const QString& key) const
{
  if (key.isEmpty())
  {
    return QString();
  }
  const QString file = cacheBaseName(key) + ".jpg";
  return QFileInfo::exists(file) ? file : QString();
}

bool CoverArtFetcher::isKnownMissing(const QString& key) const
{
  if (key.isEmpty())
  {
    return true;
  }
  if (m_FailedThisRun.contains(key))
  {
    return true;
  }
  const QFileInfo marker(cacheBaseName(key) + ".none");
  return marker.exists()
      && (marker.lastModified().daysTo(QDateTime::currentDateTime()) < MISSING_RETRY_DAYS);
}

void CoverArtFetcher::request(const QString& artist, const QString& album, const QString& title)
{
  const QString key = coverKey(artist, album, title);
  if (!m_bEnabled || key.isEmpty() || !cachedFile(key).isEmpty() || isKnownMissing(key))
  {
    return;
  }
  for (const Job& job : std::as_const(m_Queue))
  {
    if (job.key == key)
    {
      return;
    }
  }

  Job job;
  job.key    = key;
  job.artist = cleanArtist(artist);
  job.album  = album.trimmed().isEmpty() ? QString() : cleanTitle(album);
  job.title  = cleanTitle(title);
  // iTunes first: fast and reliable for well-known music; MusicBrainz for
  // the rest (it is often busy). Songs on compilations: the album search
  // fails (other artist), the search for the song finds its own album.
  if (!job.album.isEmpty())  job.steps << StepITunesAlbum;
  if (!job.title.isEmpty())  job.steps << StepITunesSong;
  if (!job.album.isEmpty())  job.steps << StepMbRelease;
  if (!job.title.isEmpty())  job.steps << StepMbRecording;
  job.steps << StepCoverArtArchive;
  m_Queue.append(job);
  startNext();
}

void CoverArtFetcher::startNext()
{
  if (m_bBusy || m_Queue.isEmpty())
  {
    return;
  }
  m_bBusy = true;
  runStep();
}

void CoverArtFetcher::nextStep()
{
  Job& job = m_Queue.first();
  job.steps.removeFirst();
  job.retries = 0;
  runStep();
}

void CoverArtFetcher::runStep()
{
  Job& job = m_Queue.first();
  if (job.steps.isEmpty())
  {
    // not found anywhere; remembered only if all services answered
    finishJob(QString(), !job.hadError);
    return;
  }

  switch (job.steps.first())
  {
    case StepMbRelease:
    case StepMbRecording:
    {
      const int delay = delayFor(m_LastMusicBrainz, MUSICBRAINZ_INTERVAL_MS);
      if (delay > 0)
      {
        QTimer::singleShot(delay, this, &CoverArtFetcher::runStep);
        return;
      }
      const bool isRelease = (job.steps.first() == StepMbRelease);
      QUrl url(isRelease ? "https://musicbrainz.org/ws/2/release/" : "https://musicbrainz.org/ws/2/recording/");
      const QString query = "artist:" + phrase(job.artist)
                          + (isRelease ? " AND release:" + phrase(job.album) : " AND recording:" + phrase(job.title));
      QUrlQuery q;
      q.addQueryItem("query", query);
      q.addQueryItem("fmt", "json");
      q.addQueryItem("limit", "10");
      url.setQuery(q);
      m_LastMusicBrainz.start();
      get(url);
      break;
    }

    case StepCoverArtArchive:
      if (job.releaseIndex >= job.releaseIds.size())
      {
        nextStep();
        return;
      }
      // "release group": the Cover Art Archive picks a release of the album with a cover
      get(QUrl("https://coverartarchive.org/release-group/" + job.releaseIds.at(job.releaseIndex) + "/front-500"));
      break;

    case StepITunesAlbum:
    case StepITunesSong:
    {
      const int delay = delayFor(m_LastITunes, ITUNES_INTERVAL_MS);
      if (delay > 0)
      {
        QTimer::singleShot(delay, this, &CoverArtFetcher::runStep);
        return;
      }
      const bool isAlbum = (job.steps.first() == StepITunesAlbum);
      QUrl url("https://itunes.apple.com/search");
      QUrlQuery q;
      q.addQueryItem("term", job.artist + " " + (isAlbum ? job.album : job.title));
      q.addQueryItem("media", "music");
      q.addQueryItem("entity", isAlbum ? "album" : "song");
      q.addQueryItem("limit", "10");
      url.setQuery(q);
      m_LastITunes.start();
      get(url);
      break;
    }

    case StepITunesImage:
      get(job.imageUrl);
      break;
  }
}

void CoverArtFetcher::get(const QUrl& url)
{
  QNetworkRequest request(url);
  request.setHeader(QNetworkRequest::UserAgentHeader, m_UserAgent);
  request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
  QNetworkReply* reply = m_Network.get(request);
  connect(reply, &QNetworkReply::finished, this, [this, reply]() { onReply(reply); });
}

void CoverArtFetcher::retryLater()
{
  Job& job = m_Queue.first();
  if (job.retries >= MAX_RETRIES)
  {
    // give up this service, ask the next one
    job.hadError = true;
    nextStep();
    return;
  }
  job.retries++;
  QTimer::singleShot(RETRY_DELAY_MS * job.retries, this, &CoverArtFetcher::runStep);
}

void CoverArtFetcher::onReply(QNetworkReply* reply)
{
  reply->deleteLater();
  if (m_Queue.isEmpty())
  {
    return;
  }
  Job& job = m_Queue.first();
  const Step step = job.steps.first();

  const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
  const bool notFound = (status == 404);
  if ((reply->error() != QNetworkReply::NoError) && !notFound)
  {
    qWarning() << "CoverArtFetcher:" << reply->url().host() << "HTTP" << status << reply->errorString();
    if ((status >= 400) && (status < 500) && (status != 429))
    {
      nextStep();       // this request is wrong (e.g. 400), the next one may work
    }
    else
    {
      retryLater();     // busy (503, 429), server or network problem
    }
    return;
  }
  const QByteArray data = notFound ? QByteArray() : reply->readAll();

  switch (step)
  {
    case StepMbRelease:
    case StepMbRecording:
      evaluateMusicBrainz(data, step == StepMbRelease);
      nextStep();
      break;

    case StepCoverArtArchive:
      if (!notFound && saveImage(data))
      {
        finishJob(cachedFile(job.key), true);
      }
      else
      {
        job.releaseIndex++;   // next album, or the next step
        runStep();
      }
      break;

    case StepITunesAlbum:
    case StepITunesSong:
      if (evaluateITunes(data))
      {
        job.steps.insert(1, StepITunesImage);   // download the artwork found
      }
      nextStep();
      break;

    case StepITunesImage:
      if (!notFound && saveImage(data))
      {
        finishJob(cachedFile(job.key), true);
      }
      else
      {
        nextStep();
      }
      break;
  }
}

void CoverArtFetcher::evaluateMusicBrainz(const QByteArray& data, bool isRelease)
{
  Job& job = m_Queue.first();
  const QJsonArray results = QJsonDocument::fromJson(data).object().value(isRelease ? "releases" : "recordings").toArray();

  auto addGroup = [&job](const QJsonObject& release) {
    const QString id = release.value("release-group").toObject().value("id").toString();
    if (!id.isEmpty() && !job.releaseIds.contains(id) && (job.releaseIds.size() < MAX_GROUPS_TO_TRY))
    {
      job.releaseIds.append(id);
    }
  };

  for (const QJsonValue& v : results)
  {
    const QJsonObject o = v.toObject();
    if (o.value("score").toInt() < MIN_MUSICBRAINZ_SCORE)
    {
      continue;
    }
    if (isRelease)
    {
      addGroup(o);
    }
    else
    {
      for (const QJsonValue& r : o.value("releases").toArray())
      {
        addGroup(r.toObject());
      }
    }
  }
}

bool CoverArtFetcher::evaluateITunes(const QByteArray& data)
{
  Job& job = m_Queue.first();
  const QJsonArray results = QJsonDocument::fromJson(data).object().value("results").toArray();
  const QString artist = normalized(job.artist);
  for (const QJsonValue& v : results)
  {
    const QJsonObject o = v.toObject();
    const QString foundArtist = normalized(o.value("artistName").toString());
    // the search is fuzzy: accept only the same artist
    if (foundArtist.isEmpty() || !(foundArtist.contains(artist) || artist.contains(foundArtist)))
    {
      continue;
    }
    QString artwork = o.value("artworkUrl100").toString();
    if (artwork.isEmpty())
    {
      continue;
    }
    artwork.replace("100x100bb", QString("%1x%1bb").arg(MAX_IMAGE_SIZE));
    job.imageUrl = QUrl(artwork);
    return true;
  }
  return false;
}

bool CoverArtFetcher::saveImage(const QByteArray& data)
{
  QImage image;
  if (data.isEmpty() || !image.loadFromData(data))
  {
    return false;
  }
  if ((image.width() > MAX_IMAGE_SIZE) || (image.height() > MAX_IMAGE_SIZE))
  {
    image = image.scaled(MAX_IMAGE_SIZE, MAX_IMAGE_SIZE, Qt::KeepAspectRatio, Qt::SmoothTransformation);
  }
  QDir().mkpath(cacheDir());
  return image.save(cacheBaseName(m_Queue.first().key) + ".jpg", "JPG", 90);
}

void CoverArtFetcher::finishJob(const QString& filePath, bool remember)
{
  const Job job = m_Queue.takeFirst();
  if (filePath.isEmpty())
  {
    if (remember)
    {
      // empty marker file: not found, do not search again for a while
      QDir().mkpath(cacheDir());
      QFile marker(cacheBaseName(job.key) + ".none");
      if (marker.open(QIODevice::WriteOnly | QIODevice::Truncate))
      {
        marker.close();
      }
    }
    else
    {
      m_FailedThisRun.insert(job.key);
    }
  }
  m_bBusy = false;
  emit coverFinished(job.key, filePath);
  startNext();
}
