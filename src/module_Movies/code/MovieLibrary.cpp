/*!
 * @file   MovieLibrary.cpp
 * @brief  QML singleton "Movies", see MovieLibrary.h.
 */
#include "MovieLibrary.h"

#include <QCollator>
#include <QDebug>
#include <QDir>
#include <QFileInfo>
#include <QQmlEngine>
#include <QSettings>
#include <QtConcurrent>

#include <algorithm>
#include <random>

namespace
{
  const char* const DEFAULT_EXTENSIONS = "avi,divx,mpg,mpeg,mp4,m4v,mkv,mov,wmv,ogm,vob,ts,flv,webm";

  // reads a setting; a missing key is written with its default value
  QString readSetting(QSettings& settings, const QString& key, const QString& defaultValue)
  {
    if (!settings.contains(key))
    {
      settings.setValue(key, defaultValue);
    }
    return settings.value(key, defaultValue).toString().trimmed();
  }
}


MovieLibrary* MovieLibrary::instance(void)
{
  static MovieLibrary s_Instance;
  return &s_Instance;
}


MovieLibrary* MovieLibrary::create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine)
{
  Q_UNUSED(pJsEngine);
  MovieLibrary* pInstance = instance();
  // the object belongs to C++, QML must not delete it
  pQmlEngine->setObjectOwnership(pInstance, QQmlEngine::CppOwnership);
  return pInstance;
}


MovieLibrary::MovieLibrary(QObject* pParent) : QObject(pParent)
{
  connect(&m_Watcher, &QFutureWatcher<QList<MovieEntry>>::finished, this, &MovieLibrary::onLoaded);
  connect(&m_CollectWatcher, &QFutureWatcher<QStringList>::finished, this, [this]()
  {
    m_bCollecting = false;
    emit collectingChanged();
    emit folderCollected(m_CollectWatcher.result());
  });
}


void MovieLibrary::init(const QString& iniFilePath)
{
  m_IniFilePath = iniFilePath;
  QSettings settings(iniFilePath, QSettings::IniFormat);
  m_Volume      = qBound(0, readSetting(settings, "Movies/Volume", "80").toInt(), 100);
  m_RootPath    = QDir::cleanPath(readSetting(settings, "Movies/Path", ""));
  m_Hwdec       = readSetting(settings, "Movies/Hwdec", "auto-copy");
  m_AudioOutput = readSetting(settings, "Movies/AudioOutput", "");
  // a list with commas is read as QStringList by QSettings
  const QVariant extensions = settings.value("Movies/Extensions");
  if (!extensions.isValid())
  {
    settings.setValue("Movies/Extensions", QString(DEFAULT_EXTENSIONS));
  }
  const QStringList extensionList = extensions.isValid()
                                      ? ((extensions.typeId() == QMetaType::QStringList) ? extensions.toStringList() : extensions.toString().split(','))
                                      : QString(DEFAULT_EXTENSIONS).split(',');
  m_Extensions.clear();
  for (const QString& extension : extensionList)
  {
    const QString trimmed = extension.trimmed().toLower();
    if (!trimmed.isEmpty())
    {
      m_Extensions.append(trimmed);
    }
  }

  m_bAvailable = !m_RootPath.isEmpty() && (m_RootPath != ".") && QFileInfo(m_RootPath).isDir();
  if (!m_bAvailable)
  {
    qWarning() << "Movies: movie folder not available:" << m_RootPath << "(see Path in" << iniFilePath << ")";
    return;
  }
  load("");
}


void MovieLibrary::setVolume(int volume)
{
  volume = qBound(0, volume, 100);
  if (volume == m_Volume)
  {
    return;
  }
  m_Volume = volume;
  if (!m_IniFilePath.isEmpty())
  {
    QSettings settings(m_IniFilePath, QSettings::IniFormat);
    settings.setValue("Movies/Volume", m_Volume);
  }
  emit volumeChanged();
}


QString MovieLibrary::name(int index) const
{
  if ((index < 0) || (index >= m_Entries.size()))
  {
    return QString();
  }
  const MovieEntry& entry = m_Entries.at(index);
  return entry.isFolder ? entry.name : QFileInfo(entry.name).completeBaseName();
}


bool MovieLibrary::isFolder(int index) const
{
  return (index >= 0) && (index < m_Entries.size()) && m_Entries.at(index).isFolder;
}


QString MovieLibrary::description(int index) const
{
  if ((index < 0) || (index >= m_Entries.size()))
  {
    return QString();
  }
  const MovieEntry& entry = m_Entries.at(index);
  if (entry.isFolder)
  {
    return "FOLDER";
  }
  const QString extension = QFileInfo(entry.name).suffix().toUpper();
  const qint64 megabytes = (entry.size + 512 * 1024) / (1024 * 1024);
  return extension + "  " + QString::number(megabytes) + " MB";
}


QString MovieLibrary::filePath(int index) const
{
  if ((index < 0) || (index >= m_Entries.size()) || m_Entries.at(index).isFolder)
  {
    return QString();
  }
  return QDir(absolutePath(m_Folder)).filePath(m_Entries.at(index).name);
}


void MovieLibrary::open(int index)
{
  if (isFolder(index))
  {
    load(m_Folder.isEmpty() ? m_Entries.at(index).name : (m_Folder + "/" + m_Entries.at(index).name));
  }
}


void MovieLibrary::up()
{
  if (m_Folder.isEmpty())
  {
    return;
  }
  const int separator = m_Folder.lastIndexOf('/');
  load((separator < 0) ? QString() : m_Folder.left(separator));
}


void MovieLibrary::refresh()
{
  load(m_Folder);
}


void MovieLibrary::collectFolder(bool shuffled)
{
  if (!m_bAvailable || m_bCollecting)
  {
    return;
  }
  m_bCollecting = true;
  emit collectingChanged();
  // in a separate thread: a network share with many folders can be slow
  m_CollectWatcher.setFuture(QtConcurrent::run(&MovieLibrary::collectMovies, absolutePath(m_Folder), m_Extensions, shuffled));
}


QStringList MovieLibrary::collectMovies(const QString& path, const QStringList& extensions, bool shuffled)
{
  QStringList result;
  collectMoviesRecursive(path, extensions, 0, result);
  if (shuffled)
  {
    std::shuffle(result.begin(), result.end(), std::mt19937(std::random_device{}()));
  }
  return result;
}


void MovieLibrary::collectMoviesRecursive(const QString& path, const QStringList& extensions, int depth, QStringList& result)
{
  // limited depth: protection against folder links pointing to their parents
  if (depth > 10)
  {
    return;
  }
  const QList<MovieEntry> entries = readFolder(path, extensions);
  for (const MovieEntry& entry : entries)
  {
    const QString entryPath = QDir(path).filePath(entry.name);
    if (entry.isFolder)
    {
      collectMoviesRecursive(entryPath, extensions, depth + 1, result);
    }
    else
    {
      result.append(entryPath);
    }
  }
}


QString MovieLibrary::absolutePath(const QString& folder) const
{
  return folder.isEmpty() ? m_RootPath : (m_RootPath + "/" + folder);
}


void MovieLibrary::load(const QString& folder)
{
  if (!m_bAvailable)
  {
    return;
  }
  if (m_Watcher.isRunning())
  {
    // only the last request counts; the running one is ignored when finished
    m_LoadingFolder = folder;
    m_Watcher.waitForFinished();
  }
  m_LoadingFolder = folder;
  if (!m_bLoading)
  {
    m_bLoading = true;
    emit loadingChanged();
  }
  m_Watcher.setFuture(QtConcurrent::run(&MovieLibrary::readFolder, absolutePath(folder), m_Extensions));
}


void MovieLibrary::onLoaded()
{
  m_Entries = m_Watcher.result();
  m_Folder = m_LoadingFolder;
  m_bLoading = false;
  emit loadingChanged();
  emit folderChanged();
}


QList<MovieEntry> MovieLibrary::readFolder(const QString& path, const QStringList& extensions)
{
  QList<MovieEntry> folders;
  QList<MovieEntry> movies;

  const QFileInfoList infos = QDir(path).entryInfoList(QDir::Dirs | QDir::Files | QDir::NoDotAndDotDot | QDir::Readable);
  for (const QFileInfo& info : infos)
  {
    if (info.fileName().startsWith('.'))
    {
      continue; // hidden files and folders
    }
    MovieEntry entry;
    entry.name = info.fileName();
    if (info.isDir())
    {
      entry.isFolder = true;
      folders.append(entry);
    }
    else if (extensions.contains(info.suffix().toLower()))
    {
      entry.size = info.size();
      movies.append(entry);
    }
  }

  QCollator collator;
  collator.setNumericMode(true);
  collator.setCaseSensitivity(Qt::CaseInsensitive);
  const auto byName = [&collator](const MovieEntry& a, const MovieEntry& b) { return collator.compare(a.name, b.name) < 0; };
  std::sort(folders.begin(), folders.end(), byName);
  std::sort(movies.begin(), movies.end(), byName);

  return folders + movies;
}
