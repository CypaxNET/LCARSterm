/*!
 * @file   BluetoothManager.cpp
 * @brief  Implementation of the QML singleton "Bluetooth" (BlueZ over D-Bus).
 */
#include "BluetoothManager.h"

#include <QDebug>
#include <QQmlEngine>
#include <QSettings>

#ifdef LCARS_HAVE_BLUEZ
#include <QDBusAbstractAdaptor>
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusMetaType>
#include <QDBusPendingCall>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusReply>
#include <QDBusServiceWatcher>
#include <QDBusVariant>
#include <algorithm>

namespace
{
  const QString BLUEZ          = "org.bluez";
  const QString IF_ADAPTER     = "org.bluez.Adapter1";
  const QString IF_DEVICE      = "org.bluez.Device1";
  const QString IF_PLAYER      = "org.bluez.MediaPlayer1";
  const QString IF_TRANSPORT   = "org.bluez.MediaTransport1";
  const QString IF_PROPERTIES  = "org.freedesktop.DBus.Properties";
  const QString IF_OBJMANAGER  = "org.freedesktop.DBus.ObjectManager";
  const QString AGENT_PATH     = "/org/lcarsterm/agent";
  const QString ERROR_REJECTED = "org.bluez.Error.Rejected";

  /** a{sv} inside a variant arrives as QDBusArgument */
  QVariantMap toMap(const QVariant& value)
  {
    if (value.canConvert<QDBusArgument>())
    {
      return qdbus_cast<QVariantMap>(value.value<QDBusArgument>());
    }
    return value.toMap();
  }

  QString objectPath(const QVariant& value)
  {
    if (value.canConvert<QDBusObjectPath>())
    {
      return value.value<QDBusObjectPath>().path();
    }
    return value.toString();
  }
}

/**
 * @brief The agent BlueZ asks for pairings and connections (org.bluez.Agent1).
 * All questions go to the BluetoothManager, which answers them later
 * (delayed D-Bus replies) when the user has decided on the screen.
 */
class BluezAgentAdaptor : public QDBusAbstractAdaptor
{
  Q_OBJECT
  Q_CLASSINFO("D-Bus Interface", "org.bluez.Agent1")

public:
  explicit BluezAgentAdaptor(BluetoothManager* pManager) : QDBusAbstractAdaptor(pManager), m_pManager(pManager) {}

public slots:
  void Release() {}

  // pairing with a PIN or passkey typed in: not possible on a touch screen without keyboard
  QString RequestPinCode(const QDBusObjectPath&, const QDBusMessage& message)
  {
    reject(message);
    return QString();
  }
  uint RequestPasskey(const QDBusObjectPath&, const QDBusMessage& message)
  {
    reject(message);
    return 0;
  }
  void DisplayPinCode(const QDBusObjectPath&, const QString&) {}
  void DisplayPasskey(const QDBusObjectPath&, uint, quint16) {}

  void RequestConfirmation(const QDBusObjectPath& device, uint passkey, const QDBusMessage& message)
  {
    m_pManager->agentRequestConfirmation(device.path(), passkey, message);
  }
  void RequestAuthorization(const QDBusObjectPath& device, const QDBusMessage& message)
  {
    m_pManager->agentRequestAuthorization(device.path(), message);
  }
  void AuthorizeService(const QDBusObjectPath& device, const QString& uuid, const QDBusMessage& message)
  {
    m_pManager->agentAuthorizeService(device.path(), uuid, message);
  }
  void Cancel()
  {
    m_pManager->agentCancel();
  }

private:
  static void reject(const QDBusMessage& message)
  {
    message.setDelayedReply(true);
    QDBusConnection::systemBus().send(message.createErrorReply(ERROR_REJECTED, "Not supported"));
  }

  BluetoothManager* m_pManager;
};
#endif // LCARS_HAVE_BLUEZ


BluetoothManager* BluetoothManager::instance(void)
{
  static BluetoothManager* s_pInstance = new BluetoothManager();
  return s_pInstance;
}

BluetoothManager* BluetoothManager::create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine)
{
  Q_UNUSED(pQmlEngine)
  Q_UNUSED(pJsEngine)
  BluetoothManager* pInstance = instance();
  QQmlEngine::setObjectOwnership(pInstance, QQmlEngine::CppOwnership);
  return pInstance;
}

BluetoothManager::BluetoothManager(QObject* pParent) : QObject(pParent)
{
  m_PairingTimer.setInterval(1000);
  connect(&m_PairingTimer, &QTimer::timeout, this, [this]() {
    m_PairingSecondsLeft--;
    if (m_PairingSecondsLeft <= 0)
    {
      stopPairing();
    }
    else
    {
      emit stateChanged();
    }
  });

  m_RequestTimer.setSingleShot(true);
  m_RequestTimer.setInterval(REQUEST_TIMEOUT_SECONDS * 1000);
#ifdef LCARS_HAVE_BLUEZ
  connect(&m_RequestTimer, &QTimer::timeout, this, [this]() { answerRequest(false); });
#endif
}

QString BluetoothManager::connectedName() const
{
  for (const Device& device : m_Devices)
  {
    if (device.connected)
    {
      return device.name;
    }
  }
  return QString();
}

QString BluetoothManager::deviceName(int index) const
{
  return ((index >= 0) && (index < m_Devices.size())) ? m_Devices.at(index).name : QString();
}

QString BluetoothManager::deviceAddress(int index) const
{
  return ((index >= 0) && (index < m_Devices.size())) ? m_Devices.at(index).address : QString();
}

bool BluetoothManager::deviceConnected(int index) const
{
  return ((index >= 0) && (index < m_Devices.size())) ? m_Devices.at(index).connected : false;
}


#ifndef LCARS_HAVE_BLUEZ
// --- without BlueZ (Windows): nothing available ------------------------------

void BluetoothManager::init(const QString& iniFilePath) { m_IniFilePath = iniFilePath; }
void BluetoothManager::setPowered(bool) {}
void BluetoothManager::startPairing() {}
void BluetoothManager::stopPairing() { m_bPairing = false; m_PairingTimer.stop(); }
void BluetoothManager::acceptRequest() {}
void BluetoothManager::rejectRequest() {}
void BluetoothManager::removeDevice(int) {}
void BluetoothManager::play() {}
void BluetoothManager::pause() {}
void BluetoothManager::stop() {}
void BluetoothManager::next() {}
void BluetoothManager::previous() {}

#else
// --- BlueZ --------------------------------------------------------------------

void BluetoothManager::init(const QString& iniFilePath)
{
  m_IniFilePath = iniFilePath;
  qDBusRegisterMetaType<QVariantMap>();
  qDBusRegisterMetaType<QMap<QString, QVariantMap>>();

  QDBusConnection bus = QDBusConnection::systemBus();
  if (!bus.isConnected())
  {
    qWarning() << "Bluetooth: no D-Bus system bus";
    return;
  }

  bus.connect(BLUEZ, "/", IF_OBJMANAGER, "InterfacesAdded",
              this, SLOT(onInterfacesAdded(QDBusObjectPath,QMap<QString,QVariantMap>)));
  bus.connect(BLUEZ, "/", IF_OBJMANAGER, "InterfacesRemoved",
              this, SLOT(onInterfacesRemoved(QDBusObjectPath,QStringList)));
  // all objects of BlueZ (empty path)
  bus.connect(BLUEZ, QString(), IF_PROPERTIES, "PropertiesChanged",
              this, SLOT(onPropertiesChanged(QString,QVariantMap,QStringList,QDBusMessage)));

  new BluezAgentAdaptor(this);
  if (!bus.registerObject(AGENT_PATH, this, QDBusConnection::ExportAdaptors))
  {
    qWarning() << "Bluetooth: cannot register the agent object";
  }

  // BlueZ (re)started: read everything, register the agent, apply the settings
  auto start = [this]() {
    loadObjects();
    if (m_AdapterPath.isEmpty())
    {
      qWarning() << "Bluetooth: no adapter (BlueZ not running?)";
      return;
    }
    QDBusInterface agentManager(BLUEZ, "/org/bluez", "org.bluez.AgentManager1", QDBusConnection::systemBus());
    QDBusMessage reply = agentManager.call("RegisterAgent", QVariant::fromValue(QDBusObjectPath(AGENT_PATH)), QString("DisplayYesNo"));
    if (reply.type() == QDBusMessage::ErrorMessage)
    {
      qWarning() << "Bluetooth: RegisterAgent:" << reply.errorMessage();
    }
    agentManager.call("RequestDefaultAgent", QVariant::fromValue(QDBusObjectPath(AGENT_PATH)));

    // not visible, not pairable, except in the pairing mode
    setAdapterProperty("Discoverable", false);
    setAdapterProperty("Pairable", false);
    const bool enabled = QSettings(m_IniFilePath, QSettings::IniFormat).value("Bluetooth/Enabled", false).toBool();
    setAdapterProperty("Powered", enabled);
  };

  auto* pWatcher = new QDBusServiceWatcher(BLUEZ, bus, QDBusServiceWatcher::WatchForRegistration, this);
  connect(pWatcher, &QDBusServiceWatcher::serviceRegistered, this, start);
  start();
}

void BluetoothManager::loadObjects()
{
  m_Objects.clear();
  QDBusMessage call = QDBusMessage::createMethodCall(BLUEZ, "/", IF_OBJMANAGER, "GetManagedObjects");
  QDBusMessage reply = QDBusConnection::systemBus().call(call);
  if ((reply.type() != QDBusMessage::ReplyMessage) || reply.arguments().isEmpty())
  {
    update();
    return;
  }
  const QDBusArgument arg = reply.arguments().at(0).value<QDBusArgument>();
  arg.beginMap();
  while (!arg.atEnd())
  {
    QDBusObjectPath path;
    QMap<QString, QVariantMap> interfaces;
    arg.beginMapEntry();
    arg >> path >> interfaces;
    arg.endMapEntry();
    m_Objects.insert(path.path(), interfaces);
  }
  arg.endMap();
  update();
}

void BluetoothManager::onInterfacesAdded(const QDBusObjectPath& path, const QMap<QString, QVariantMap>& interfaces)
{
  QMap<QString, QVariantMap>& object = m_Objects[path.path()];
  for (auto it = interfaces.cbegin(); it != interfaces.cend(); ++it)
  {
    object.insert(it.key(), it.value());
  }
  update();
}

void BluetoothManager::onInterfacesRemoved(const QDBusObjectPath& path, const QStringList& interfaces)
{
  auto object = m_Objects.find(path.path());
  if (object == m_Objects.end())
  {
    return;
  }
  for (const QString& interface : interfaces)
  {
    object->remove(interface);
  }
  if (object->isEmpty())
  {
    m_Objects.erase(object);
  }
  update();
}

void BluetoothManager::onPropertiesChanged(const QString& interface, const QVariantMap& changed,
                                           const QStringList& invalidated, const QDBusMessage& message)
{
  auto object = m_Objects.find(message.path());
  if ((object == m_Objects.end()) || !object->contains(interface))
  {
    return;
  }
  QVariantMap& properties = (*object)[interface];
  for (auto it = changed.cbegin(); it != changed.cend(); ++it)
  {
    properties.insert(it.key(), it.value());
  }
  // the adapter is not visible any more (e.g. switched off by another program)
  if (m_bPairing && (interface == IF_ADAPTER) && (message.path() == m_AdapterPath)
      && changed.contains("Discoverable") && !changed.value("Discoverable").toBool())
  {
    m_bPairing = false;
    m_PairingTimer.stop();
    emit stateChanged();
  }
  for (const QString& name : invalidated)
  {
    properties.remove(name);
  }
  update();
}

void BluetoothManager::update()
{
  // adapter: hci0 if there are several
  QString adapterPath;
  for (auto it = m_Objects.cbegin(); it != m_Objects.cend(); ++it)
  {
    if (it.value().contains(IF_ADAPTER) && (adapterPath.isEmpty() || it.key().endsWith("hci0")))
    {
      adapterPath = it.key();
    }
  }
  m_AdapterPath = adapterPath;
  const QVariantMap adapter = m_Objects.value(adapterPath).value(IF_ADAPTER);

  const bool available = !adapterPath.isEmpty();
  const bool powered = adapter.value("Powered").toBool();
  const QString name = adapter.value("Alias").toString();
  bool stateChange = (available != m_bAvailable) || (powered != m_bPowered) || (name != m_Name);
  m_bAvailable = available;
  m_bPowered = powered;
  m_Name = name;

  // the pairing mode ended outside: adapter switched off (an end of the
  // visibility is handled in onPropertiesChanged(): here the cached value can
  // still be the old one right after startPairing())
  if (m_bPairing && !powered)
  {
    m_bPairing = false;
    m_PairingTimer.stop();
    stateChange = true;
  }

  // paired devices of the adapter, sorted by name
  QList<Device> devices;
  QString connectedPath;
  for (auto it = m_Objects.cbegin(); it != m_Objects.cend(); ++it)
  {
    const QVariantMap device = it.value().value(IF_DEVICE);
    if (device.isEmpty() || (objectPath(device.value("Adapter")) != adapterPath)
        || !(device.value("Paired").toBool() || device.value("Bonded").toBool()))
    {
      continue;
    }
    Device d;
    d.path = it.key();
    d.address = device.value("Address").toString();
    d.name = device.value("Alias").toString();
    d.connected = device.value("Connected").toBool();
    if (d.connected && connectedPath.isEmpty())
    {
      connectedPath = d.path;
    }
    devices.append(d);
  }
  std::sort(devices.begin(), devices.end(), [](const Device& a, const Device& b) {
    return a.name.compare(b.name, Qt::CaseInsensitive) < 0;
  });
  bool devicesChange = (devices.size() != m_Devices.size());
  for (int i = 0; !devicesChange && (i < devices.size()); i++)
  {
    devicesChange = (devices.at(i).path != m_Devices.at(i).path) || (devices.at(i).name != m_Devices.at(i).name)
                 || (devices.at(i).connected != m_Devices.at(i).connected);
  }
  m_Devices = devices;

  // media player (AVRCP) of the connected device
  QString playerPath;
  QVariantMap player;
  for (auto it = m_Objects.cbegin(); it != m_Objects.cend(); ++it)
  {
    if (!connectedPath.isEmpty() && it.key().startsWith(connectedPath + "/") && it.value().contains(IF_PLAYER))
    {
      playerPath = it.key();
      player = it.value().value(IF_PLAYER);
      break;
    }
  }
  m_PlayerPath = playerPath;
  const QVariantMap track = toMap(player.value("Track"));
  const QString title = track.value("Title").toString();
  const QString artist = track.value("Artist").toString();
  const QString album = track.value("Album").toString();
  const QString status = player.value("Status").toString();
  const bool trackChange = (title != m_TrackTitle) || (artist != m_TrackArtist)
                        || (album != m_TrackAlbum) || (status != m_PlaybackStatus);
  m_TrackTitle = title;
  m_TrackArtist = artist;
  m_TrackAlbum = album;
  m_PlaybackStatus = status;

  // audio streams: one becoming active means a device starts to play
  QMap<QString, QString> transportStates;
  bool started = false;
  for (auto it = m_Objects.cbegin(); it != m_Objects.cend(); ++it)
  {
    if (it.value().contains(IF_TRANSPORT))
    {
      const QString state = it.value().value(IF_TRANSPORT).value("State").toString();
      transportStates.insert(it.key(), state);
      if ((state == "active") && (m_TransportStates.value(it.key()) != "active"))
      {
        started = true;
      }
    }
  }
  m_TransportStates = transportStates;

  if (stateChange)   emit stateChanged();
  if (devicesChange) emit devicesChanged();
  if (trackChange)   emit trackChanged();
  if (started)       emit streamStarted();
}

void BluetoothManager::setAdapterProperty(const QString& name, const QVariant& value)
{
  if (m_AdapterPath.isEmpty())
  {
    return;
  }
  QDBusMessage call = QDBusMessage::createMethodCall(BLUEZ, m_AdapterPath, IF_PROPERTIES, "Set");
  call << IF_ADAPTER << name << QVariant::fromValue(QDBusVariant(value));
  QDBusMessage reply = QDBusConnection::systemBus().call(call);
  if (reply.type() == QDBusMessage::ErrorMessage)
  {
    // e.g. Powered while Bluetooth is blocked (rfkill)
    qWarning() << "Bluetooth: cannot set" << name << ":" << reply.errorMessage();
  }
}

void BluetoothManager::setDeviceTrusted(const QString& devicePath)
{
  QDBusMessage call = QDBusMessage::createMethodCall(BLUEZ, devicePath, IF_PROPERTIES, "Set");
  call << IF_DEVICE << QString("Trusted") << QVariant::fromValue(QDBusVariant(true));
  QDBusConnection::systemBus().asyncCall(call);
}

bool BluetoothManager::isTrusted(const QString& devicePath) const
{
  return m_Objects.value(devicePath).value(IF_DEVICE).value("Trusted").toBool();
}

QString BluetoothManager::deviceDisplayName(const QString& devicePath) const
{
  const QVariantMap device = m_Objects.value(devicePath).value(IF_DEVICE);
  const QString alias = device.value("Alias").toString();
  return alias.isEmpty() ? device.value("Address").toString() : alias;
}

void BluetoothManager::setPowered(bool on)
{
  if (!on)
  {
    stopPairing();
  }
  setAdapterProperty("Powered", on);
  QSettings settings(m_IniFilePath, QSettings::IniFormat);
  settings.setValue("Bluetooth/Enabled", on);
}

void BluetoothManager::startPairing()
{
  if (!m_bPowered)
  {
    return;
  }
  setAdapterProperty("DiscoverableTimeout", QVariant::fromValue(uint(0)));   // ended by this class
  setAdapterProperty("Pairable", true);
  setAdapterProperty("Discoverable", true);
  m_bPairing = true;
  m_PairingSecondsLeft = PAIRING_SECONDS;
  m_PairingTimer.start();
  emit stateChanged();
}

void BluetoothManager::stopPairing()
{
  m_PairingTimer.stop();
  const bool wasPairing = m_bPairing;
  m_bPairing = false;
  m_PairingSecondsLeft = 0;
  setAdapterProperty("Discoverable", false);
  setAdapterProperty("Pairable", false);
  if (wasPairing)
  {
    emit stateChanged();
  }
}

void BluetoothManager::removeDevice(int index)
{
  if ((index < 0) || (index >= m_Devices.size()) || m_AdapterPath.isEmpty())
  {
    return;
  }
  QDBusMessage call = QDBusMessage::createMethodCall(BLUEZ, m_AdapterPath, IF_ADAPTER, "RemoveDevice");
  call << QVariant::fromValue(QDBusObjectPath(m_Devices.at(index).path));
  auto* pWatcher = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(call), this);
  connect(pWatcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher* pCall)
  {
    QDBusPendingReply<> reply = *pCall;
    if (reply.isError())
    {
      qWarning() << "Bluetooth: removing the device failed:" << reply.error().name() << reply.error().message();
      emit removeDeviceFailed();
    }
    pCall->deleteLater();
  });
}

void BluetoothManager::callPlayer(const QString& method)
{
  if (m_PlayerPath.isEmpty())
  {
    return;
  }
  QDBusConnection::systemBus().asyncCall(QDBusMessage::createMethodCall(BLUEZ, m_PlayerPath, IF_PLAYER, method));
}

void BluetoothManager::play()     { callPlayer("Play"); }
void BluetoothManager::pause()    { callPlayer("Pause"); }
void BluetoothManager::stop()     { callPlayer("Stop"); }
void BluetoothManager::next()     { callPlayer("Next"); }
void BluetoothManager::previous() { callPlayer("Previous"); }

// --- agent ---------------------------------------------------------------------

void BluetoothManager::agentRequestConfirmation(const QString& devicePath, uint passkey, const QDBusMessage& message)
{
  message.setDelayedReply(true);
  if (!m_bPairing)
  {
    // pairing only in the pairing mode
    QDBusConnection::systemBus().send(message.createErrorReply(ERROR_REJECTED, "Not in pairing mode"));
    return;
  }
  askUser(true, devicePath, QString("%1").arg(passkey, 6, 10, QChar('0')), message);
}

void BluetoothManager::agentRequestAuthorization(const QString& devicePath, const QDBusMessage& message)
{
  message.setDelayedReply(true);
  if (!m_bPairing)
  {
    QDBusConnection::systemBus().send(message.createErrorReply(ERROR_REJECTED, "Not in pairing mode"));
    return;
  }
  askUser(true, devicePath, QString(), message);   // pairing without code
}

void BluetoothManager::agentAuthorizeService(const QString& devicePath, const QString& uuid, const QDBusMessage& message)
{
  Q_UNUSED(uuid)
  message.setDelayedReply(true);
  if (isTrusted(devicePath))
  {
    QDBusConnection::systemBus().send(message.createReply());
    return;
  }
  // a paired device that is not trusted: ask
  askUser(false, devicePath, QString(), message);
}

void BluetoothManager::askUser(bool isPairing, const QString& devicePath, const QString& code, const QDBusMessage& message)
{
  if (m_Request.pending)
  {
    // one question at a time
    QDBusConnection::systemBus().send(message.createErrorReply(ERROR_REJECTED, "Busy"));
    return;
  }
  m_Request.pending = true;
  m_Request.isPairing = isPairing;
  m_Request.devicePath = devicePath;
  m_Request.deviceName = deviceDisplayName(devicePath);
  m_Request.code = code;
  m_Request.message = message;
  m_RequestTimer.start();
  emit requestChanged();
}

void BluetoothManager::answerRequest(bool accepted)
{
  if (!m_Request.pending)
  {
    return;
  }
  m_RequestTimer.stop();
  if (accepted)
  {
    QDBusConnection::systemBus().send(m_Request.message.createReply());
    // accepted once: connects later without a question
    setDeviceTrusted(m_Request.devicePath);
  }
  else
  {
    QDBusConnection::systemBus().send(m_Request.message.createErrorReply(ERROR_REJECTED, "Rejected by the user"));
  }
  m_Request = Request();
  emit requestChanged();
}

void BluetoothManager::agentCancel()
{
  // BlueZ gave up waiting (e.g. the device cancelled the pairing)
  if (m_Request.pending)
  {
    m_RequestTimer.stop();
    m_Request = Request();
    emit requestChanged();
  }
}

void BluetoothManager::acceptRequest() { answerRequest(true); }
void BluetoothManager::rejectRequest() { answerRequest(false); }

#include "BluetoothManager.moc"

#endif // LCARS_HAVE_BLUEZ
