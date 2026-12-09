#include "SoundPlayer.h"
#include <QCoreApplication>
#include <QUrl>
#include <QSettings>
#include <QProcess>
#include <QDebug>
#include <QtMultimedia/qtaudio.h>

SoundPlayer::SoundPlayer(QString iniFileName, QObject *parent) : QObject(parent)
{
  m_IniFileName = iniFileName;
  m_SoundCommand = "";
  m_SoundPostfix = "";
  m_Volume = 100;
  m_pAudioOutput = new QAudioOutput(this);
  m_pPlayer = new QMediaPlayer(this);
  m_pPlayer->setAudioOutput(m_pAudioOutput);
  loadSettings();
}

SoundPlayer::~SoundPlayer()
{
}

void SoundPlayer::play(QString filePath)
{
  playWithVolume(filePath, m_Volume);
}

void SoundPlayer::playAtFullVolume(QString filePath)
{
  playWithVolume(filePath, 100);
}

void SoundPlayer::playWithVolume(const QString& filePath, int volume)
{
  if (volume <= 0)
  {
    return;
  }

  // volume in percent as perceived by the ear -> linear factor
  const double factor = QtAudio::convertVolume(volume / 100.0,
                                               QtAudio::LogarithmicVolumeScale,
                                               QtAudio::LinearVolumeScale);

  QString soundFilePath = QCoreApplication::applicationDirPath() + filePath;
  if (m_SoundCommand.isEmpty())
  {
    m_pPlayer->stop();
    m_pAudioOutput->setVolume(factor);
    m_pPlayer->setSource(QUrl::fromLocalFile(soundFilePath));
    m_pPlayer->play();
  }
  else
  {
    // Started directly (without a shell) and detached: the GUI does not wait
    // for the command and no shell is needed. The file name is a separate
    // argument, so paths with spaces work.
    const QString volumeText = QString::number(factor, 'f', 2);
    QStringList arguments = QProcess::splitCommand(QString(m_SoundCommand).replace("%volume%", volumeText));
    if (arguments.isEmpty())
    {
      return;
    }
    const QString program = arguments.takeFirst();
    arguments.append(soundFilePath);

    QStringList postfixArguments = QProcess::splitCommand(QString(m_SoundPostfix).replace("%volume%", volumeText));
    // "&" was needed with the shell to run the command in the background; a
    // detached process always runs in the background
    postfixArguments.removeAll("&");
    arguments.append(postfixArguments);

    if (!QProcess::startDetached(program, arguments))
    {
      qWarning() << "SoundPlayer: could not start" << program << arguments;
    }
  }
}

void SoundPlayer::stop()
{
  m_pPlayer->stop();
}


void SoundPlayer::loadSettings(void)
{
  QSettings settings(m_IniFileName, QSettings::IniFormat);

  m_SoundCommand = settings.value("Sound/Command", "").toString();
  m_SoundPostfix = settings.value("Sound/Postfix", "").toString();
  m_Volume = qBound(0, settings.value("Sound/Volume", 100).toInt(), 100);
  if (!settings.contains("Sound/Volume"))
  {
    // write the default, so the option is visible in the INI file
    settings.setValue("Sound/Volume", m_Volume);
  }
}
