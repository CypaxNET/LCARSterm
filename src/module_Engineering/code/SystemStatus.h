/*!
 * @file   SystemStatus.h
 * @brief  QML singleton "SystemStatus": state of the computer for the
 *         engineering page (temperature, CPU load, memory, file system,
 *         uptime, network traffic).
 *
 * The values are read every pollInterval milliseconds (the uptime every
 * second); the histories hold
 * one value per HISTORY_STEP_SECONDS for the last HISTORY_LENGTH steps
 * (10 minutes). Linux reads /proc and /sys, Windows the system API. Values
 * that are not available (e.g. the CPU temperature on Windows) are flagged.
 */
#ifndef SYSTEMSTATUS_H
#define SYSTEMSTATUS_H

#include <QElapsedTimer>
#include <QList>
#include <QObject>
#include <QString>
#include <QTimer>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

class QQmlEngine;
class QJSEngine;

class SystemStatus : public QObject
{
  Q_OBJECT
  QML_NAMED_ELEMENT(SystemStatus)
  QML_SINGLETON

  Q_PROPERTY(int pollInterval READ pollInterval CONSTANT)
  Q_PROPERTY(int historyMinutes READ historyMinutes CONSTANT)
  Q_PROPERTY(QString qtVersion READ qtVersion CONSTANT)
  Q_PROPERTY(QString mpvVersion READ mpvVersion CONSTANT)

  Q_PROPERTY(bool temperatureAvailable READ temperatureAvailable NOTIFY updated)
  Q_PROPERTY(double temperature READ temperature NOTIFY updated)            ///< °C
  Q_PROPERTY(QVariantList temperatureHistory READ temperatureHistory NOTIFY historyUpdated)
  Q_PROPERTY(QVariantList coreLoads READ coreLoads NOTIFY updated)          ///< percent per core
  Q_PROPERTY(double memoryUsed READ memoryUsed NOTIFY updated)              ///< bytes
  Q_PROPERTY(double memoryTotal READ memoryTotal NOTIFY updated)            ///< bytes
  Q_PROPERTY(double diskUsed READ diskUsed NOTIFY updated)                  ///< bytes, system drive
  Q_PROPERTY(double diskTotal READ diskTotal NOTIFY updated)                ///< bytes
  Q_PROPERTY(double uptimeSeconds READ uptimeSeconds NOTIFY uptimeChanged)  ///< of the computer
  Q_PROPERTY(double rxRate READ rxRate NOTIFY updated)                      ///< received bytes/s
  Q_PROPERTY(double txRate READ txRate NOTIFY updated)                      ///< sent bytes/s
  Q_PROPERTY(QVariantList rxHistory READ rxHistory NOTIFY historyUpdated)
  Q_PROPERTY(QVariantList txHistory READ txHistory NOTIFY historyUpdated)
  Q_PROPERTY(QString ipAddress READ ipAddress NOTIFY updated)
  Q_PROPERTY(int wifiSignal READ wifiSignal NOTIFY updated)                 ///< percent, -1: no WLAN

public:
  static SystemStatus* instance(void);
  static SystemStatus* create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine);

  static constexpr int POLL_INTERVAL_MS = 5000;
  static constexpr int HISTORY_STEP_SECONDS = 10;
  static constexpr int HISTORY_LENGTH = 60;

  /// starts the polling
  void start(void);

  int pollInterval() const { return POLL_INTERVAL_MS; }
  int historyMinutes() const { return HISTORY_STEP_SECONDS * HISTORY_LENGTH / 60; }
  QString qtVersion() const;
  QString mpvVersion() const;

  bool temperatureAvailable() const { return m_bTemperatureAvailable; }
  double temperature() const { return m_Temperature; }
  QVariantList temperatureHistory() const { return m_TemperatureHistory; }
  QVariantList coreLoads() const { return m_CoreLoads; }
  double memoryUsed() const { return m_MemoryUsed; }
  double memoryTotal() const { return m_MemoryTotal; }
  double diskUsed() const { return m_DiskUsed; }
  double diskTotal() const { return m_DiskTotal; }
  double uptimeSeconds() const { return m_UptimeSeconds; }
  double rxRate() const { return m_RxRate; }
  double txRate() const { return m_TxRate; }
  QVariantList rxHistory() const { return m_RxHistory; }
  QVariantList txHistory() const { return m_TxHistory; }
  QString ipAddress() const { return m_IpAddress; }
  int wifiSignal() const { return m_WifiSignal; }

signals:
  void updated();
  void historyUpdated();
  void uptimeChanged();

private:
  explicit SystemStatus(QObject* pParent = nullptr);

  void poll(void);
  void readTemperature(void);
  void readCpuLoads(void);
  void readMemory(void);
  void readDisk(void);
  void readUptime(void);
  void readNetwork(void);
  void addHistory(void);

  /// busy and total time of each core (since an arbitrary point in time)
  struct CpuTimes { quint64 busy = 0; quint64 total = 0; };
  QList<CpuTimes> readCpuTimes(void) const;
  /// received and sent bytes of all network interfaces except loopback
  bool readNetworkBytes(quint64& rx, quint64& tx) const;

  QTimer m_Timer;
  QTimer m_UptimeTimer;  ///< the uptime is shown with seconds

  bool         m_bTemperatureAvailable = false;
  double       m_Temperature = 0.0;
  QVariantList m_TemperatureHistory;
  QList<CpuTimes> m_LastCpuTimes;
  QVariantList m_CoreLoads;
  double       m_MemoryUsed = 0.0;
  double       m_MemoryTotal = 0.0;
  double       m_DiskUsed = 0.0;
  double       m_DiskTotal = 0.0;
  double       m_UptimeSeconds = 0.0;

  bool          m_bNetworkValid = false;
  quint64       m_LastRx = 0;
  quint64       m_LastTx = 0;
  QElapsedTimer m_NetworkClock;
  double        m_RxRate = 0.0;
  double        m_TxRate = 0.0;
  QVariantList  m_RxHistory;
  QVariantList  m_TxHistory;
  QString       m_IpAddress;
  int           m_WifiSignal = -1;

  // averages for the next history step
  int    m_StepPolls = 0;
  double m_StepTemperature = 0.0;
  double m_StepRx = 0.0;
  double m_StepTx = 0.0;
};

#endif // SYSTEMSTATUS_H
