/*!
 * @file   AppInfo.cpp
 * @brief  QML singleton "AppInfo" with constant information about the application.
 */
#include <QJSEngine>
#include <QQmlEngine>

#include "AppInfo.h"


AppInfo* AppInfo::instance(void)
{
  static AppInfo appInfo;
  return &appInfo;
}


AppInfo* AppInfo::create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine)
{
  Q_UNUSED(pQmlEngine)
  Q_UNUSED(pJsEngine)
  AppInfo* pAppInfo = instance();
  QJSEngine::setObjectOwnership(pAppInfo, QJSEngine::CppOwnership);
  return pAppInfo;
}


void AppInfo::setValues(const QString& applicationTitle, const QString& version, const QString& ipAddressList)
{
  m_ApplicationTitle = applicationTitle;
  m_Version = version;
  m_IpAddressList = ipAddressList;
}
