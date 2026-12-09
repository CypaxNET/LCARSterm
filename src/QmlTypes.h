/*!
 * @file   QmlTypes.h
 * @brief  Registers the C++ objects and types of the application in the QML module "LCARSterm".
 *
 * The classes themselves stay free of QML macros: each one is registered here as
 * "foreign" type. The objects are created in main.cpp; main.cpp stores their
 * addresses in s_pInstance before the QML engine loads the GUI.
 *
 * Usage in QML (import LCARSterm):
 *   SoundPlayer.play(...), MPDClient.play(), MPDClient.MPD_..., WeatherReport.getForecast(...),
 *   CalendarManager..., CalendarClient.E_STATE_..., AppSettings.showFullscreen
 */
#ifndef QMLTYPES_H
#define QMLTYPES_H

#include <QJSEngine>
#include <QQmlEngine>
#include <QtQml/qqmlregistration.h>

#include "ApplicationSettings.h"
#include "SoundPlayer.h"
#include "module_MPDClient/code/MPDClient.h"
#include "module_MPDClient/code/MPDNotifier.h"
#include "module_WeatherForecast/code/WeatherReport.h"
#include "module_Calendar/code/CalendarClient.h"
#include "module_Calendar/code/CalendarClient_CalDAV.h"
#include "module_Calendar/code/CalendarClient_ICS.h"
#include "module_Calendar/code/CalendarManager.h"

/// Common part of the foreign singletons: hands the object created in main.cpp to QML.
template <typename T>
struct QmlSingletonInstance
{
  inline static T* s_pInstance = nullptr;

  static T* create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine)
  {
    Q_UNUSED(pQmlEngine)
    Q_ASSERT(nullptr != s_pInstance);
    Q_ASSERT(pJsEngine->thread() == s_pInstance->thread());
    // the object is owned by main.cpp, the QML engine must not delete it
    QJSEngine::setObjectOwnership(s_pInstance, QJSEngine::CppOwnership);
    return s_pInstance;
  }
};

struct ApplicationSettingsForeign : QmlSingletonInstance<ApplicationSettings>
{
  Q_GADGET
  QML_FOREIGN(ApplicationSettings)
  QML_NAMED_ELEMENT(AppSettings)
  QML_SINGLETON
};

struct SoundPlayerForeign : QmlSingletonInstance<SoundPlayer>
{
  Q_GADGET
  QML_FOREIGN(SoundPlayer)
  QML_NAMED_ELEMENT(SoundPlayer)
  QML_SINGLETON
};

struct MPDClientForeign : QmlSingletonInstance<MPDClient>
{
  Q_GADGET
  QML_FOREIGN(MPDClient)
  QML_NAMED_ELEMENT(MPDClient)
  QML_SINGLETON
};

struct MPDNotifierForeign : QmlSingletonInstance<MPDNotifier>
{
  Q_GADGET
  QML_FOREIGN(MPDNotifier)
  QML_NAMED_ELEMENT(MPDNotifier)
  QML_SINGLETON
};

struct WeatherReportForeign : QmlSingletonInstance<WeatherReport>
{
  Q_GADGET
  QML_FOREIGN(WeatherReport)
  QML_NAMED_ELEMENT(WeatherReport)
  QML_SINGLETON
};

struct CalendarManagerForeign : QmlSingletonInstance<CalendarManager>
{
  Q_GADGET
  QML_FOREIGN(CalendarManager)
  QML_NAMED_ELEMENT(CalendarManager)
  QML_SINGLETON
};

// calendar clients: created by the CalendarManager, used in QML for their enums
struct CalendarClientForeign
{
  Q_GADGET
  QML_FOREIGN(CalendarClient)
  QML_NAMED_ELEMENT(CalendarClient)
  QML_UNCREATABLE("CalendarClient is created by the CalendarManager")
};

struct CalendarClient_CalDAVForeign
{
  Q_GADGET
  QML_FOREIGN(CalendarClient_CalDAV)
  QML_NAMED_ELEMENT(CalendarClient_CalDAV)
  QML_UNCREATABLE("CalendarClient_CalDAV is created by the CalendarManager")
};

struct CalendarClient_ICSForeign
{
  Q_GADGET
  QML_FOREIGN(CalendarClient_ICS)
  QML_NAMED_ELEMENT(CalendarClient_ICS)
  QML_UNCREATABLE("CalendarClient_ICS is created by the CalendarManager")
};

#endif // QMLTYPES_H
