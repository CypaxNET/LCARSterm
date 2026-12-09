/*!
 * @file   MovieLibrary.h
 * @brief  QML singleton "Movies": browses the movie folder (file browser of
 *         the movies page) and holds the settings of the video player.
 *
 * Settings: movies.ini next to the executable, section [Movies]:
 *   Path        movie folder, e.g. /mnt/movies (Raspberry Pi) or X:/Filme
 *   Extensions  file extensions shown as movies, separated by commas
 *   Hwdec       hardware decoding of mpv ("no", "auto-copy", "v4l2m2m-copy", ...)
 *   AudioOutput audio output of mpv (empty: automatic, "alsa" on the Pi)
 *   Volume      volume of the movies 0..100 (saved on every change)
 * Missing keys are written with their default values.
 *
 * The folders are listed in a separate thread (a network share can be slow).
 * Subfolders first, then the movies, each sorted by name (numbers by value).
 *
 * Usage in QML (import LCARSterm):
 *   Movies.count, Movies.name(i), Movies.isFolder(i), Movies.open(i), Movies.up()
 */
#ifndef MOVIELIBRARY_H
#define MOVIELIBRARY_H

#include <QFutureWatcher>
#include <QList>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QtQml/qqmlregistration.h>

class QQmlEngine;
class QJSEngine;

/// entry of a folder: a subfolder or a movie
struct MovieEntry
{
  QString name;       ///< file or folder name
  bool    isFolder = false;
  qint64  size = 0;   ///< file size in bytes (movies only)
};

class MovieLibrary : public QObject
{
  Q_OBJECT
  QML_NAMED_ELEMENT(Movies)
  QML_SINGLETON

  /// the movie folder is configured and exists
  Q_PROPERTY(bool available READ available CONSTANT)
  Q_PROPERTY(QString hwdec READ hwdec CONSTANT)
  Q_PROPERTY(QString audioOutput READ audioOutput CONSTANT)
  /// volume of the movies 0..100, saved in the INI file
  Q_PROPERTY(int volume READ volume WRITE setVolume NOTIFY volumeChanged)
  /// current folder relative to the movie folder ("" = movie folder itself)
  Q_PROPERTY(QString folder READ folder NOTIFY folderChanged)
  /// number of entries of the current folder
  Q_PROPERTY(int count READ count NOTIFY folderChanged)
  /// the current folder is being read
  Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged)
  /// the movies of a folder are being collected (see collectFolder())
  Q_PROPERTY(bool collecting READ collecting NOTIFY collectingChanged)

public:
  static MovieLibrary* instance(void);
  static MovieLibrary* create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine);

  /// reads the settings and lists the movie folder
  void init(const QString& iniFilePath);

  bool    available() const   { return m_bAvailable; }
  QString hwdec() const       { return m_Hwdec; }
  QString audioOutput() const { return m_AudioOutput; }
  QString folder() const      { return m_Folder; }
  int     count() const       { return m_Entries.size(); }
  bool    loading() const     { return m_bLoading; }
  bool    collecting() const  { return m_bCollecting; }
  int     volume() const      { return m_Volume; }
  void    setVolume(int volume);

  /// name of an entry (movies without file extension)
  Q_INVOKABLE QString name(int index) const;
  Q_INVOKABLE bool    isFolder(int index) const;
  /// short description: "FOLDER" or e.g. "AVI  700 MB"
  Q_INVOKABLE QString description(int index) const;
  /// full path of a movie (empty for folders and invalid indexes)
  Q_INVOKABLE QString filePath(int index) const;

  /// opens a subfolder of the current folder
  Q_INVOKABLE void open(int index);
  /// goes to the parent folder (not above the movie folder)
  Q_INVOKABLE void up();
  /// reads the current folder again
  Q_INVOKABLE void refresh();
  /// collects the movies of the current folder and all its subfolders (in
  /// the order of the browser: subfolders first, then the movies, each by
  /// name; or shuffled), see folderCollected()
  Q_INVOKABLE void collectFolder(bool shuffled);

signals:
  void folderChanged();
  void loadingChanged();
  void collectingChanged();
  /// result of collectFolder(): full paths of the movies (may be empty)
  void folderCollected(const QStringList& paths);
  void volumeChanged();

private:
  explicit MovieLibrary(QObject* pParent = nullptr);

  void load(const QString& folder);
  void onLoaded();
  QString absolutePath(const QString& folder) const;

  static QList<MovieEntry> readFolder(const QString& path, const QStringList& extensions);
  static QStringList collectMovies(const QString& path, const QStringList& extensions, bool shuffled);
  static void collectMoviesRecursive(const QString& path, const QStringList& extensions, int depth, QStringList& result);

  bool        m_bAvailable = false;
  QString     m_RootPath;
  QStringList m_Extensions;
  QString     m_Hwdec;
  QString     m_AudioOutput;
  QString     m_IniFilePath;
  int         m_Volume = 80;

  QString           m_Folder;
  QList<MovieEntry> m_Entries;

  bool    m_bLoading = false;
  QString m_LoadingFolder;
  QFutureWatcher<QList<MovieEntry>> m_Watcher;

  bool m_bCollecting = false;
  QFutureWatcher<QStringList> m_CollectWatcher;
};

#endif // MOVIELIBRARY_H
