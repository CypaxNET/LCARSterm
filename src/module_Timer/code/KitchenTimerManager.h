/*!
 * @file   KitchenTimerManager.h
 * @brief  QML singleton "KitchenTimers": up to three independent kitchen timers.
 *
 * A timer is "set up" from its start until it is removed (ABORT/DEACTIVATE).
 * States: running (counts down to a fixed point in time), paused (keeps its
 * remaining time) and expired.
 *
 * The timers are saved to an INI file on every change, so they survive a
 * restart of the application (or a power cut): running timers keep their
 * point in time of expiration, paused timers their remaining time. A timer
 * that expired while the application was not running is expired after the
 * start.
 *
 * Signals about expiring timers (countdown(), timerExpired()) are only emitted
 * after setActive(true), i.e. when the GUI is ready.
 *
 * Usage in QML (import LCARSterm): KitchenTimers.timers, KitchenTimers.start(seconds), ...
 */
#ifndef KITCHENTIMERMANAGER_H
#define KITCHENTIMERMANAGER_H

#include <QObject>
#include <QString>
#include <QDateTime>
#include <QList>
#include <QHash>
#include <QTimer>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

class QQmlEngine;
class QJSEngine;

class KitchenTimerManager : public QObject
{
  Q_OBJECT
  QML_NAMED_ELEMENT(KitchenTimers)
  QML_SINGLETON

  /// List of the timers, sorted by expiration (paused timers last). Each entry
  /// is a map with: id, state ("running", "paused", "expired"),
  /// remainingSeconds, expiration (date, not valid for paused timers),
  /// expiresTomorrow (bool) and label (e.g. "TIMER 13:37:00",
  /// "TIMER 02:05:34, morgen", "PAUSED 01:23:45").
  Q_PROPERTY(QVariantList timers READ timers NOTIFY timersChanged)
  Q_PROPERTY(int count READ count NOTIFY timersChanged)
  Q_PROPERTY(int maxCount READ maxCount CONSTANT)
  Q_PROPERTY(bool canAdd READ canAdd NOTIFY timersChanged)
  /// Running timer which expires next, -1 if there is none
  Q_PROPERTY(int nextRunningId READ nextRunningId NOTIFY tick)
  /// Remaining seconds of nextRunningId, -1 if there is none
  Q_PROPERTY(int nextRunningRemaining READ nextRunningRemaining NOTIFY tick)
  /// Timer to jump to with "NEXT TIMER": the next running one, else the first
  /// expired one, else the first paused one; -1 if there are no timers
  Q_PROPERTY(int nextTimerId READ nextTimerId NOTIFY tick)

public:
  static KitchenTimerManager* instance(void);
  static KitchenTimerManager* create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine);

  /// loads the saved timers; must be called before the QML engine loads the GUI
  void init(const QString& iniFileName);

  QVariantList timers(void) const;
  int count(void) const { return int(m_Timers.size()); }
  int maxCount(void) const { return MaxTimers; }
  bool canAdd(void) const { return m_Timers.size() < MaxTimers; }
  int nextRunningId(void) const;
  int nextRunningRemaining(void) const;
  int nextTimerId(void) const;

  /// starts a new timer; returns its id, or -1 if there are already three timers
  Q_INVOKABLE int start(int seconds);
  Q_INVOKABLE void pause(int id);
  Q_INVOKABLE void resume(int id);
  /// sets the remaining time of a paused timer
  Q_INVOKABLE void setRemaining(int id, int seconds);
  /// removes a timer (ABORT, DEACTIVATE)
  Q_INVOKABLE void remove(int id);

  Q_INVOKABLE bool exists(int id) const;
  /// "running", "paused", "expired" or "" if there is no such timer
  Q_INVOKABLE QString state(int id) const;
  Q_INVOKABLE int remainingSeconds(int id) const;
  Q_INVOKABLE QDateTime expiration(int id) const;

  /// GUI ready: from now on countdown() and timerExpired() are emitted;
  /// timerExpired() is emitted at once for timers that are already expired
  Q_INVOKABLE void setActive(bool active);

signals:
  void timersChanged();
  /// every second while a timer is set up
  void tick();
  /// during the last ten seconds of a running timer, once per second
  void countdown(int id, int seconds);
  void timerExpired(int id);

private:
  explicit KitchenTimerManager(QObject* parent = nullptr);

  enum class State { Running, Paused, Expired };
  struct Timer
  {
    int       id = -1;
    State     state = State::Running;
    QDateTime expiration;       // running, expired
    int       remaining = 0;    // paused
  };

  static constexpr int MaxTimers = 3;

  void onPoll();
  void save() const;
  void load();
  int remainingOf(const Timer& t) const;
  QString labelOf(const Timer& t) const;
  const Timer* find(int id) const;
  Timer* find(int id);

  QList<Timer> m_Timers;
  QString      m_IniFileName;
  int          m_NextId = 1;
  bool         m_Active = false;
  QTimer       m_PollTimer;
  QHash<int, int> m_LastRemaining; // per timer: to emit tick()/countdown() once per second
  QDate        m_LastDate;          // to update the labels ("morgen") at midnight
};

#endif // KITCHENTIMERMANAGER_H
