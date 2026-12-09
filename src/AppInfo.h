/*!
 * @file   AppInfo.h
 * @brief  QML singleton "AppInfo" with constant information about the application.
 *
 * Usage in QML (import LCARSterm): AppInfo.applicationTitle, AppInfo.version, AppInfo.ipAddressList
 */
#ifndef APPINFO_H
#define APPINFO_H

#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

class QQmlEngine;
class QJSEngine;

class AppInfo : public QObject
{
  Q_OBJECT
  QML_ELEMENT
  QML_SINGLETON

  Q_PROPERTY(QString applicationTitle READ applicationTitle CONSTANT)
  Q_PROPERTY(QString version READ version CONSTANT)
  Q_PROPERTY(QString ipAddressList READ ipAddressList CONSTANT)

public:
  static AppInfo* instance(void);
  static AppInfo* create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine);

  QString applicationTitle(void) const { return m_ApplicationTitle; }
  QString version(void) const { return m_Version; }
  QString ipAddressList(void) const { return m_IpAddressList; }

  /// must be called before the QML engine loads the GUI
  void setValues(const QString& applicationTitle, const QString& version, const QString& ipAddressList);

private:
  explicit AppInfo(QObject* parent = nullptr) : QObject(parent) {}

  QString m_ApplicationTitle;
  QString m_Version;
  QString m_IpAddressList;
};

#endif // APPINFO_H
