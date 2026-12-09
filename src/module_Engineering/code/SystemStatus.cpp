/*!
 * @file   SystemStatus.cpp
 * @brief  QML singleton "SystemStatus", see SystemStatus.h.
 */
#include "SystemStatus.h"

#include <QFile>
#include <QHostAddress>
#include <QNetworkInterface>
#include <QQmlEngine>
#include <QStorageInfo>
#include <QTextStream>

#include <mpv/client.h>

#ifdef Q_OS_WIN
// order matters: winsock2.h before windows.h, iphlpapi.h includes netioapi.h
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <winternl.h>
#include <iphlpapi.h>
#endif

namespace
{
#ifdef Q_OS_WIN
  // NtQuerySystemInformation(SystemProcessorPerformanceInformation): times per core
  struct ProcessorPerformance
  {
    LARGE_INTEGER IdleTime;
    LARGE_INTEGER KernelTime;   // includes the idle time
    LARGE_INTEGER UserTime;
    LARGE_INTEGER Reserved1[2];
    ULONG         Reserved2;
  };
  using NtQuerySystemInformationFunc = LONG (WINAPI*)(int, PVOID, ULONG, PULONG);
#endif

  QString readFirstLine(const QString& path)
  {
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
    {
      return QString();
    }
    return QString::fromUtf8(file.readLine()).trimmed();
  }
}


SystemStatus* SystemStatus::instance(void)
{
  static SystemStatus s_Instance;
  return &s_Instance;
}


SystemStatus* SystemStatus::create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine)
{
  Q_UNUSED(pJsEngine);
  SystemStatus* pInstance = instance();
  pQmlEngine->setObjectOwnership(pInstance, QQmlEngine::CppOwnership);
  return pInstance;
}


SystemStatus::SystemStatus(QObject* pParent) : QObject(pParent)
{
  m_Timer.setInterval(POLL_INTERVAL_MS);
  connect(&m_Timer, &QTimer::timeout, this, &SystemStatus::poll);
  m_UptimeTimer.setInterval(1000);
  connect(&m_UptimeTimer, &QTimer::timeout, this, &SystemStatus::readUptime);
}


void SystemStatus::start(void)
{
  readUptime();
  m_LastCpuTimes = readCpuTimes();
  m_bNetworkValid = readNetworkBytes(m_LastRx, m_LastTx);
  m_NetworkClock.start();
  poll();
  m_Timer.start();
  m_UptimeTimer.start();
}


QString SystemStatus::qtVersion() const
{
  return QString::fromLatin1(qVersion());
}


QString SystemStatus::mpvVersion() const
{
  const unsigned long version = mpv_client_api_version();
  return QString::number(version >> 16) + "." + QString::number(version & 0xFFFF);
}


void SystemStatus::poll(void)
{
  readTemperature();
  readCpuLoads();
  readMemory();
  readDisk();
  readNetwork();

  m_StepPolls++;
  m_StepTemperature += m_Temperature;
  m_StepRx += m_RxRate;
  m_StepTx += m_TxRate;
  if (m_StepPolls * POLL_INTERVAL_MS >= HISTORY_STEP_SECONDS * 1000)
  {
    addHistory();
  }
  emit updated();
}


void SystemStatus::addHistory(void)
{
  const auto append = [](QVariantList& list, double value)
  {
    list.append(value);
    while (list.size() > HISTORY_LENGTH)
    {
      list.removeFirst();
    }
  };
  if (m_bTemperatureAvailable)
  {
    append(m_TemperatureHistory, m_StepTemperature / m_StepPolls);
  }
  append(m_RxHistory, m_StepRx / m_StepPolls);
  append(m_TxHistory, m_StepTx / m_StepPolls);
  m_StepPolls = 0;
  m_StepTemperature = m_StepRx = m_StepTx = 0.0;
  emit historyUpdated();
}


void SystemStatus::readTemperature(void)
{
#ifdef Q_OS_LINUX
  bool ok = false;
  const double milliDegrees = readFirstLine("/sys/class/thermal/thermal_zone0/temp").toDouble(&ok);
  m_bTemperatureAvailable = ok;
  m_Temperature = ok ? milliDegrees / 1000.0 : 0.0;
#else
  m_bTemperatureAvailable = false; // no standard way without vendor drivers
#endif
}


QList<SystemStatus::CpuTimes> SystemStatus::readCpuTimes(void) const
{
  QList<CpuTimes> times;
#ifdef Q_OS_LINUX
  // lines "cpuN user nice system idle iowait irq softirq steal ..."
  QFile file("/proc/stat");
  if (file.open(QIODevice::ReadOnly | QIODevice::Text))
  {
    QTextStream stream(&file);
    QString line;
    while (stream.readLineInto(&line))
    {
      if (!line.startsWith("cpu") || line.startsWith("cpu "))
      {
        continue;
      }
      const QStringList fields = line.split(' ', Qt::SkipEmptyParts);
      if (fields.size() < 5)
      {
        continue;
      }
      CpuTimes cpu;
      for (int i = 1; i < fields.size() && i <= 8; i++)
      {
        cpu.total += fields.at(i).toULongLong();
      }
      const quint64 idle = fields.at(4).toULongLong() + ((fields.size() > 5) ? fields.at(5).toULongLong() : 0);
      cpu.busy = cpu.total - idle;
      times.append(cpu);
    }
  }
#elif defined(Q_OS_WIN)
  static const auto query = reinterpret_cast<NtQuerySystemInformationFunc>(
    reinterpret_cast<void*>(GetProcAddress(GetModuleHandleW(L"ntdll.dll"), "NtQuerySystemInformation")));
  if (nullptr != query)
  {
    SYSTEM_INFO info;
    GetSystemInfo(&info);
    QList<ProcessorPerformance> perf(info.dwNumberOfProcessors);
    ULONG length = 0;
    if (0 == query(8 /* SystemProcessorPerformanceInformation */, perf.data(),
                   ULONG(perf.size() * sizeof(ProcessorPerformance)), &length))
    {
      for (const ProcessorPerformance& p : perf)
      {
        CpuTimes cpu;
        cpu.total = quint64(p.KernelTime.QuadPart) + quint64(p.UserTime.QuadPart);
        cpu.busy = cpu.total - quint64(p.IdleTime.QuadPart);
        times.append(cpu);
      }
    }
  }
#endif
  return times;
}


void SystemStatus::readCpuLoads(void)
{
  const QList<CpuTimes> times = readCpuTimes();
  QVariantList loads;
  for (int i = 0; i < times.size(); i++)
  {
    int percent = 0;
    if (i < m_LastCpuTimes.size())
    {
      const quint64 total = times.at(i).total - m_LastCpuTimes.at(i).total;
      const quint64 busy = times.at(i).busy - m_LastCpuTimes.at(i).busy;
      percent = (total > 0) ? int(qRound(100.0 * double(busy) / double(total))) : 0;
    }
    loads.append(qBound(0, percent, 100));
  }
  m_LastCpuTimes = times;
  m_CoreLoads = loads;
}


void SystemStatus::readMemory(void)
{
#ifdef Q_OS_LINUX
  QFile file("/proc/meminfo");
  double totalKb = 0.0;
  double availableKb = 0.0;
  if (file.open(QIODevice::ReadOnly | QIODevice::Text))
  {
    QTextStream stream(&file);
    QString line;
    while (stream.readLineInto(&line))
    {
      const QStringList fields = line.split(' ', Qt::SkipEmptyParts);
      if (fields.size() < 2) continue;
      if (fields.at(0) == "MemTotal:")     totalKb = fields.at(1).toDouble();
      if (fields.at(0) == "MemAvailable:") availableKb = fields.at(1).toDouble();
    }
  }
  m_MemoryTotal = totalKb * 1024.0;
  m_MemoryUsed = (totalKb - availableKb) * 1024.0;
#elif defined(Q_OS_WIN)
  MEMORYSTATUSEX status;
  status.dwLength = sizeof(status);
  if (GlobalMemoryStatusEx(&status))
  {
    m_MemoryTotal = double(status.ullTotalPhys);
    m_MemoryUsed = double(status.ullTotalPhys - status.ullAvailPhys);
  }
#endif
}


void SystemStatus::readDisk(void)
{
  // system drive: "/" on Linux, the Windows drive (usually C:) on Windows
  QStorageInfo storage = QStorageInfo::root();
  storage.refresh();
  m_DiskTotal = double(storage.bytesTotal());
  m_DiskUsed = double(storage.bytesTotal() - storage.bytesAvailable());
}


void SystemStatus::readUptime(void)
{
#ifdef Q_OS_LINUX
  m_UptimeSeconds = readFirstLine("/proc/uptime").section(' ', 0, 0).toDouble();
#elif defined(Q_OS_WIN)
  m_UptimeSeconds = double(GetTickCount64()) / 1000.0;
#endif
  emit uptimeChanged();
}


bool SystemStatus::readNetworkBytes(quint64& rx, quint64& tx) const
{
  rx = tx = 0;
#ifdef Q_OS_LINUX
  // "  eth0: rxbytes rxpackets ... (8 rx fields) txbytes ..."
  QFile file("/proc/net/dev");
  if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
  {
    return false;
  }
  QTextStream stream(&file);
  QString line;
  while (stream.readLineInto(&line))
  {
    const int colon = line.indexOf(':');
    if (colon < 0) continue;
    const QString name = line.left(colon).trimmed();
    if (name == "lo") continue;
    const QStringList fields = line.mid(colon + 1).split(' ', Qt::SkipEmptyParts);
    if (fields.size() < 9) continue;
    rx += fields.at(0).toULongLong();
    tx += fields.at(8).toULongLong();
  }
  return true;
#elif defined(Q_OS_WIN)
  PMIB_IF_TABLE2 pTable = nullptr;
  if (NO_ERROR != GetIfTable2(&pTable))
  {
    return false;
  }
  for (ULONG i = 0; i < pTable->NumEntries; i++)
  {
    const MIB_IF_ROW2& row = pTable->Table[i];
    // physical interfaces only (no filters, loopback, virtual copies)
    if ((IF_TYPE_SOFTWARE_LOOPBACK == row.Type) || !row.InterfaceAndOperStatusFlags.HardwareInterface
        || row.InterfaceAndOperStatusFlags.FilterInterface)
    {
      continue;
    }
    rx += row.InOctets;
    tx += row.OutOctets;
  }
  FreeMibTable(pTable);
  return true;
#else
  return false;
#endif
}


void SystemStatus::readNetwork(void)
{
  quint64 rx = 0;
  quint64 tx = 0;
  const bool valid = readNetworkBytes(rx, tx);
  const double seconds = double(m_NetworkClock.restart()) / 1000.0;
  if (valid && m_bNetworkValid && (seconds > 0.0) && (rx >= m_LastRx) && (tx >= m_LastTx))
  {
    m_RxRate = double(rx - m_LastRx) / seconds;
    m_TxRate = double(tx - m_LastTx) / seconds;
  }
  else
  {
    m_RxRate = m_TxRate = 0.0;
  }
  m_bNetworkValid = valid;
  m_LastRx = rx;
  m_LastTx = tx;

  // first IPv4 address that is not the loopback
  m_IpAddress.clear();
  const QList<QHostAddress> addresses = QNetworkInterface::allAddresses();
  for (const QHostAddress& address : addresses)
  {
    if ((QAbstractSocket::IPv4Protocol == address.protocol()) && !address.isLoopback())
    {
      m_IpAddress = address.toString();
      break;
    }
  }

  m_WifiSignal = -1;
#ifdef Q_OS_LINUX
  // "wlan0: 0000   54.  -56.  -256  ..." (link quality of 70)
  QFile file("/proc/net/wireless");
  if (file.open(QIODevice::ReadOnly | QIODevice::Text))
  {
    QTextStream stream(&file);
    QString line;
    while (stream.readLineInto(&line))
    {
      const int colon = line.indexOf(':');
      if (colon < 0) continue;
      const QStringList fields = line.mid(colon + 1).split(' ', Qt::SkipEmptyParts);
      if (fields.size() < 2) continue;
      bool ok = false;
      const double quality = QString(fields.at(1)).remove('.').toDouble(&ok);
      if (ok)
      {
        m_WifiSignal = qBound(0, int(qRound(quality * 100.0 / 70.0)), 100);
        break;
      }
    }
  }
#endif
}
