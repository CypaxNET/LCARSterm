/*!
 * @file   BluetoothManager.h
 * @brief  QML singleton "Bluetooth": the terminal as a Bluetooth speaker.
 *
 * The audio itself is handled by BlueALSA (bluealsa, bluealsa-aplay, see
 * INSTALL.md); this class controls BlueZ over D-Bus:
 * - switches the Bluetooth adapter on and off (saved in bluetooth.ini),
 * - makes it visible and pairable for a few minutes ("pairing mode"),
 * - registers an agent: a pairing (with the six digit code) and a connection
 *   of a paired but not trusted device have to be accepted on the screen,
 *   everything else is rejected,
 * - lists the paired devices, removes them,
 * - shows the song the connected device plays and remote controls it (AVRCP).
 *
 * Without BlueZ (Windows, or no D-Bus) "available" is false.
 */
#ifndef BLUETOOTHMANAGER_H
#define BLUETOOTHMANAGER_H

#include <QList>
#include <QMap>
#include <QObject>
#include <QString>
#include <QTimer>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

#ifdef LCARS_HAVE_BLUEZ
#include <QDBusMessage>
#include <QDBusObjectPath>
#endif

class QQmlEngine;
class QJSEngine;

class BluetoothManager : public QObject
{
  Q_OBJECT
  QML_NAMED_ELEMENT(Bluetooth)
  QML_SINGLETON

  Q_PROPERTY(bool supported READ supported CONSTANT)                         ///< built with BlueZ (Linux)
  Q_PROPERTY(bool available READ available NOTIFY stateChanged)
  Q_PROPERTY(bool powered READ powered NOTIFY stateChanged)
  Q_PROPERTY(QString name READ name NOTIFY stateChanged)                     ///< name the devices see (host name)
  Q_PROPERTY(bool pairing READ pairing NOTIFY stateChanged)                  ///< visible and pairable
  Q_PROPERTY(int pairingSecondsLeft READ pairingSecondsLeft NOTIFY stateChanged)
  Q_PROPERTY(int deviceCount READ deviceCount NOTIFY devicesChanged)         ///< paired devices
  Q_PROPERTY(QString connectedName READ connectedName NOTIFY devicesChanged) ///< empty: none connected
  Q_PROPERTY(QString trackTitle READ trackTitle NOTIFY trackChanged)
  Q_PROPERTY(QString trackArtist READ trackArtist NOTIFY trackChanged)
  Q_PROPERTY(QString trackAlbum READ trackAlbum NOTIFY trackChanged)
  Q_PROPERTY(QString playbackStatus READ playbackStatus NOTIFY trackChanged) ///< "playing", "paused", "stopped", ""
  Q_PROPERTY(bool requestPending READ requestPending NOTIFY requestChanged)  ///< a question on the screen
  Q_PROPERTY(bool requestIsPairing READ requestIsPairing NOTIFY requestChanged) ///< else: connection
  Q_PROPERTY(QString requestDevice READ requestDevice NOTIFY requestChanged)
  Q_PROPERTY(QString requestCode READ requestCode NOTIFY requestChanged)     ///< six digits, empty without code

public:
  static BluetoothManager* instance(void);
  static BluetoothManager* create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine);

  /** pairing mode: visible and pairable for this time */
  static constexpr int PAIRING_SECONDS = 120;
  /** a question not answered on the screen is rejected after this time */
  static constexpr int REQUEST_TIMEOUT_SECONDS = 30;

  /** Reads bluetooth.ini, connects to BlueZ, registers the agent. */
  void init(const QString& iniFilePath);

#ifdef LCARS_HAVE_BLUEZ
  bool supported() const        { return true; }
#else
  bool supported() const        { return false; }
#endif
  bool available() const        { return m_bAvailable; }
  bool powered() const          { return m_bPowered; }
  QString name() const          { return m_Name; }
  bool pairing() const          { return m_bPairing; }
  int pairingSecondsLeft() const { return m_PairingSecondsLeft; }
  int deviceCount() const       { return m_Devices.size(); }
  QString connectedName() const;
  QString trackTitle() const    { return m_TrackTitle; }
  QString trackArtist() const   { return m_TrackArtist; }
  QString trackAlbum() const    { return m_TrackAlbum; }
  QString playbackStatus() const { return m_PlaybackStatus; }
  bool requestPending() const   { return m_Request.pending; }
  bool requestIsPairing() const { return m_Request.isPairing; }
  QString requestDevice() const { return m_Request.deviceName; }
  QString requestCode() const   { return m_Request.code; }

  Q_INVOKABLE QString deviceName(int index) const;
  Q_INVOKABLE QString deviceAddress(int index) const;
  Q_INVOKABLE bool deviceConnected(int index) const;

  Q_INVOKABLE void setPowered(bool on);
  Q_INVOKABLE void startPairing();
  Q_INVOKABLE void stopPairing();
  Q_INVOKABLE void acceptRequest();
  Q_INVOKABLE void rejectRequest();
  Q_INVOKABLE void removeDevice(int index);

  // remote control of the connected device
  Q_INVOKABLE void play();
  Q_INVOKABLE void pause();
  Q_INVOKABLE void stop();
  Q_INVOKABLE void next();
  Q_INVOKABLE void previous();

signals:
  void stateChanged();
  void devicesChanged();
  void trackChanged();
  void requestChanged();
  /** a device has started to stream audio (e.g. to pause the MPD) */
  void streamStarted();
  /** BlueZ has refused to remove a device */
  void removeDeviceFailed();

private:
  explicit BluetoothManager(QObject* pParent = nullptr);

  struct Device
  {
    QString path;
    QString address;
    QString name;
    bool    connected = false;
  };

  struct Request
  {
    bool    pending = false;
    bool    isPairing = false;
    QString devicePath;
    QString deviceName;
    QString code;
#ifdef LCARS_HAVE_BLUEZ
    QDBusMessage message;     // delayed reply to BlueZ
#endif
  };

  bool m_bAvailable = false;
  bool m_bPowered = false;
  QString m_Name;
  bool m_bPairing = false;
  int m_PairingSecondsLeft = 0;
  QList<Device> m_Devices;
  QString m_TrackTitle;
  QString m_TrackArtist;
  QString m_TrackAlbum;
  QString m_PlaybackStatus;
  Request m_Request;
  QString m_IniFilePath;
  QTimer m_PairingTimer;      // 1 s steps of the pairing mode
  QTimer m_RequestTimer;      // timeout of a question

#ifdef LCARS_HAVE_BLUEZ
  friend class BluezAgentAdaptor;

  // all BlueZ objects: path -> interface -> properties
  QMap<QString, QMap<QString, QVariantMap>> m_Objects;
  QString m_AdapterPath;
  QString m_PlayerPath;
  QMap<QString, QString> m_TransportStates;   // path -> "idle", "pending", "active"

  void loadObjects();
  void update();
  void setAdapterProperty(const QString& name, const QVariant& value);
  void setDeviceTrusted(const QString& devicePath);
  void callPlayer(const QString& method);
  QString deviceDisplayName(const QString& devicePath) const;
  bool isTrusted(const QString& devicePath) const;

  // agent (called by BluezAgentAdaptor)
  void agentRequestConfirmation(const QString& devicePath, uint passkey, const QDBusMessage& message);
  void agentRequestAuthorization(const QString& devicePath, const QDBusMessage& message);
  void agentAuthorizeService(const QString& devicePath, const QString& uuid, const QDBusMessage& message);
  void agentCancel();
  void askUser(bool isPairing, const QString& devicePath, const QString& code, const QDBusMessage& message);
  void answerRequest(bool accepted);

private slots:
  void onInterfacesAdded(const QDBusObjectPath& path, const QMap<QString, QVariantMap>& interfaces);
  void onInterfacesRemoved(const QDBusObjectPath& path, const QStringList& interfaces);
  void onPropertiesChanged(const QString& interface, const QVariantMap& changed,
                           const QStringList& invalidated, const QDBusMessage& message);
#endif
};

#endif // BLUETOOTHMANAGER_H
