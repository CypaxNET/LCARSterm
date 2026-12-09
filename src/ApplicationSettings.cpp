/**
* @file ApplicationSettings.cpp
*
* @brief Class to store and load settings from an .ini-file.
* @author Philipp Bank
**/

#include <QSettings>


#include "ApplicationSettings.h"

#define INI_FILENAME  "/LCARS_terminal.ini"

ApplicationSettings::ApplicationSettings(std::string m_appPath) : m_Settings(QString::fromStdString(m_appPath) + INI_FILENAME, QSettings::IniFormat)
{
  this->m_appPath = QString::fromStdString(m_appPath);

  m_ShowFullscreen = m_Settings.value("Application settings/ShowFullscreen", false).toBool();
#if defined(Q_OS_LINUX)
  m_ShutdownCommand = m_Settings.value("Application settings/ShutdownCommand", "sudo shutdown -h now").toString();
#else
  m_ShutdownCommand = m_Settings.value("Application settings/ShutdownCommand", "").toString();
#endif
}

ApplicationSettings::~ApplicationSettings()
{
}

QColor ApplicationSettings::getLCARSColor(QString colorName, QColor defaultValue)
{
  QColor cRet;
  QString key = "LCARS colors/";
  key.append(colorName);
  QString value = m_Settings.value(key, "").toString();

  cRet = QColor::fromString(value);

  if (false == cRet.isValid())
  {
    cRet = defaultValue;
  }

  return cRet;
}


void ApplicationSettings::requestSystemShutdown(void)
{
  m_SystemShutdownRequested = true;
}

bool ApplicationSettings::isSystemShutdownRequested(void) const
{
  return m_SystemShutdownRequested;
}

QString ApplicationSettings::shutdownCommand(void) const
{
  return m_ShutdownCommand;
}

bool ApplicationSettings::getShowFullscreen(void)
{
  return m_ShowFullscreen;
}

void ApplicationSettings::setShowFullscreen(bool showFullscreen)
{
  if (showFullscreen != m_ShowFullscreen)
  {
    m_ShowFullscreen = showFullscreen;
    m_Settings.beginGroup("Application settings");
    m_Settings.setValue("ShowFullscreen", m_ShowFullscreen);
    m_Settings.endGroup();
    emit showFullscreenChanged(m_ShowFullscreen);
  }
}

