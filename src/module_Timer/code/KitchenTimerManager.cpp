/*!
 * @file   KitchenTimerManager.cpp
 * @brief  QML singleton "KitchenTimers": up to three independent kitchen timers.
 */
#include "KitchenTimerManager.h"

#include <QQmlEngine>
#include <QSettings>
#include <QVariantMap>
#include <algorithm>

KitchenTimerManager* KitchenTimerManager::instance(void)
{
  static KitchenTimerManager s_Instance;
  return &s_Instance;
}

KitchenTimerManager* KitchenTimerManager::create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine)
{
  Q_UNUSED(pJsEngine);
  KitchenTimerManager* pInstance = instance();
  // the object belongs to C++, QML must not delete it
  pQmlEngine->setObjectOwnership(pInstance, QQmlEngine::CppOwnership);
  return pInstance;
}

KitchenTimerManager::KitchenTimerManager(QObject* parent) : QObject(parent)
{
  // polled more often than once per second, so the display does not skip seconds
  m_PollTimer.setInterval(200);
  connect(&m_PollTimer, &QTimer::timeout, this, &KitchenTimerManager::onPoll);
  m_LastDate = QDate::currentDate();
}

void KitchenTimerManager::init(const QString& iniFileName)
{
  m_IniFileName = iniFileName;
  load();
  m_PollTimer.start();
}

// --- state -----------------------------------------------------------------------

const KitchenTimerManager::Timer* KitchenTimerManager::find(int id) const
{
  for (const Timer& t : m_Timers)
  {
    if (t.id == id) return &t;
  }
  return nullptr;
}

KitchenTimerManager::Timer* KitchenTimerManager::find(int id)
{
  for (Timer& t : m_Timers)
  {
    if (t.id == id) return &t;
  }
  return nullptr;
}

int KitchenTimerManager::remainingOf(const Timer& t) const
{
  switch (t.state)
  {
    case State::Paused:
      return t.remaining;
    case State::Expired:
      return 0;
    case State::Running:
    default:
    {
      // round up: the display shows 00:00:01 during the last second
      const qint64 ms = QDateTime::currentDateTime().msecsTo(t.expiration);
      return (ms <= 0) ? 0 : int((ms + 999) / 1000);
    }
  }
}

static QString formatDuration(int seconds)
{
  return QString("%1:%2:%3")
      .arg(seconds / 3600, 2, 10, QChar('0'))
      .arg((seconds % 3600) / 60, 2, 10, QChar('0'))
      .arg(seconds % 60, 2, 10, QChar('0'));
}

QString KitchenTimerManager::labelOf(const Timer& t) const
{
  if (t.state == State::Paused)
  {
    return "PAUSED " + formatDuration(t.remaining);
  }
  QString label = "TIMER " + t.expiration.time().toString("hh:mm:ss");
  if (t.expiration.date() != QDate::currentDate())
  {
    label += ", morgen";
  }
  return label;
}

QVariantList KitchenTimerManager::timers(void) const
{
  // sorted: by expiration, paused timers last (by remaining time)
  QList<const Timer*> sorted;
  for (const Timer& t : m_Timers) sorted.append(&t);
  std::stable_sort(sorted.begin(), sorted.end(), [](const Timer* a, const Timer* b) {
    const bool aPaused = (a->state == State::Paused);
    const bool bPaused = (b->state == State::Paused);
    if (aPaused != bPaused) return bPaused;
    if (aPaused) return a->remaining < b->remaining;
    return a->expiration < b->expiration;
  });

  QVariantList list;
  for (const Timer* t : sorted)
  {
    QVariantMap map;
    map["id"] = t->id;
    map["state"] = state(t->id);
    map["remainingSeconds"] = remainingOf(*t);
    map["expiration"] = (t->state == State::Paused) ? QDateTime() : t->expiration;
    map["expiresTomorrow"] = (t->state != State::Paused) && (t->expiration.date() != QDate::currentDate());
    map["label"] = labelOf(*t);
    list.append(map);
  }
  return list;
}

int KitchenTimerManager::nextRunningId(void) const
{
  const Timer* next = nullptr;
  for (const Timer& t : m_Timers)
  {
    if ((t.state == State::Running) && ((next == nullptr) || (t.expiration < next->expiration)))
    {
      next = &t;
    }
  }
  return (next != nullptr) ? next->id : -1;
}

int KitchenTimerManager::nextRunningRemaining(void) const
{
  const Timer* t = find(nextRunningId());
  return (t != nullptr) ? remainingOf(*t) : -1;
}

int KitchenTimerManager::nextTimerId(void) const
{
  const int running = nextRunningId();
  if (running >= 0) return running;
  for (const Timer& t : m_Timers)
  {
    if (t.state == State::Expired) return t.id;
  }
  const QVariantList list = timers();   // paused ones, sorted
  return list.isEmpty() ? -1 : list.first().toMap().value("id").toInt();
}

bool KitchenTimerManager::exists(int id) const
{
  return find(id) != nullptr;
}

QString KitchenTimerManager::state(int id) const
{
  const Timer* t = find(id);
  if (t == nullptr) return "";
  switch (t->state)
  {
    case State::Running: return "running";
    case State::Paused:  return "paused";
    case State::Expired: return "expired";
  }
  return "";
}

int KitchenTimerManager::remainingSeconds(int id) const
{
  const Timer* t = find(id);
  return (t != nullptr) ? remainingOf(*t) : 0;
}

QDateTime KitchenTimerManager::expiration(int id) const
{
  const Timer* t = find(id);
  if ((t == nullptr) || (t->state == State::Paused)) return QDateTime();
  return t->expiration;
}

// --- actions ---------------------------------------------------------------------

int KitchenTimerManager::start(int seconds)
{
  if ((m_Timers.size() >= MaxTimers) || (seconds <= 0))
  {
    return -1;
  }
  Timer t;
  t.id = m_NextId++;
  t.state = State::Running;
  t.expiration = QDateTime::currentDateTime().addSecs(seconds);
  m_Timers.append(t);
  save();
  emit timersChanged();
  emit tick();
  return t.id;
}

void KitchenTimerManager::pause(int id)
{
  Timer* t = find(id);
  if ((t == nullptr) || (t->state != State::Running)) return;
  t->remaining = remainingOf(*t);
  t->state = State::Paused;
  save();
  emit timersChanged();
  emit tick();
}

void KitchenTimerManager::resume(int id)
{
  Timer* t = find(id);
  if ((t == nullptr) || (t->state != State::Paused)) return;
  t->expiration = QDateTime::currentDateTime().addSecs(t->remaining);
  t->state = State::Running;
  save();
  emit timersChanged();
  emit tick();
}

void KitchenTimerManager::setRemaining(int id, int seconds)
{
  Timer* t = find(id);
  if ((t == nullptr) || (t->state != State::Paused)) return;
  t->remaining = qMax(0, seconds);
  save();
  emit timersChanged();
  emit tick();
}

void KitchenTimerManager::remove(int id)
{
  for (int i = 0; i < m_Timers.size(); i++)
  {
    if (m_Timers.at(i).id == id)
    {
      m_Timers.removeAt(i);
      m_LastRemaining.remove(id);
      save();
      emit timersChanged();
      emit tick();
      return;
    }
  }
}

void KitchenTimerManager::setActive(bool active)
{
  m_Active = active;
  if (m_Active)
  {
    // e.g. expired while the application was not running
    for (const Timer& t : m_Timers)
    {
      if (t.state == State::Expired) emit timerExpired(t.id);
    }
  }
}

void KitchenTimerManager::onPoll()
{
  bool changed = false;
  bool remainingChanged = false;
  QList<int> expired;

  for (Timer& t : m_Timers)
  {
    if (t.state != State::Running) continue;
    const int remaining = remainingOf(t);
    // the remaining seconds of a timer change at its own second boundaries
    if (remaining != m_LastRemaining.value(t.id, -1))
    {
      m_LastRemaining[t.id] = remaining;
      remainingChanged = true;
      if ((remaining > 0) && (remaining < 10) && m_Active)
      {
        emit countdown(t.id, remaining);
      }
    }
    if (remaining <= 0)
    {
      t.state = State::Expired;
      expired.append(t.id);
      changed = true;
    }
  }

  if (changed) save();

  // the labels contain "morgen": update them after midnight
  const QDate today = QDate::currentDate();
  if (today != m_LastDate)
  {
    m_LastDate = today;
    changed = true;
  }

  if (changed) emit timersChanged();
  if (changed || remainingChanged) emit tick();
  if (m_Active)
  {
    for (int id : expired) emit timerExpired(id);
  }
}

// --- persistence -----------------------------------------------------------------

void KitchenTimerManager::save() const
{
  if (m_IniFileName.isEmpty()) return;
  QSettings settings(m_IniFileName, QSettings::IniFormat);
  settings.remove("Timers");
  settings.beginWriteArray("Timers", int(m_Timers.size()));
  for (int i = 0; i < m_Timers.size(); i++)
  {
    const Timer& t = m_Timers.at(i);
    settings.setArrayIndex(i);
    switch (t.state)
    {
      case State::Running: settings.setValue("State", "running"); break;
      case State::Paused:  settings.setValue("State", "paused");  break;
      case State::Expired: settings.setValue("State", "expired"); break;
    }
    // UTC, so a change of the daylight saving time does not matter
    settings.setValue("Expiration", t.expiration.toUTC().toString(Qt::ISODateWithMs));
    settings.setValue("Remaining", t.remaining);
  }
  settings.endArray();
  settings.sync();
}

void KitchenTimerManager::load()
{
  m_Timers.clear();
  QSettings settings(m_IniFileName, QSettings::IniFormat);
  const int size = settings.beginReadArray("Timers");
  for (int i = 0; (i < size) && (m_Timers.size() < MaxTimers); i++)
  {
    settings.setArrayIndex(i);
    Timer t;
    t.id = m_NextId++;
    const QString state = settings.value("State").toString();
    t.expiration = QDateTime::fromString(settings.value("Expiration").toString(), Qt::ISODateWithMs).toLocalTime();
    t.remaining = settings.value("Remaining", 0).toInt();
    if (state == "paused")
    {
      t.state = State::Paused;
    }
    else if ((state == "running") || (state == "expired"))
    {
      if (!t.expiration.isValid()) continue;
      // a running timer may have expired while the application was not running
      t.state = ((state == "expired") || (t.expiration <= QDateTime::currentDateTime()))
                  ? State::Expired : State::Running;
    }
    else
    {
      continue;
    }
    m_Timers.append(t);
  }
  settings.endArray();
}
