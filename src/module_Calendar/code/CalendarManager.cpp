/*********************************************//*!@addtogroup file Files*//*@{*/
/*!
 *******************************************************************************
 *
 * @file          CalendarManager.cpp
 * @author        Cypax (cypax.net)
 *
 * @brief         Implementation file of class CalendarManager.
 */
/************************************************************************//*@}*/

/******************************************************************************/
/* Library includes                                                           */
/******************************************************************************/
#include <QDebug>
#include <QDate>
#include <QColor>
#include <QSettings>

/******************************************************************************/
/* Own includes                                                               */
/******************************************************************************/
#include "CalendarManager.h"
#include <QFutureWatcher>
#include <QtConcurrent/QtConcurrentRun>
#include "CalendarClient_CalDAV.h"
#include "CalendarClient_ICS.h"
#include "SimpleCrypt.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QRandomGenerator>

/******************************************************************************/
/* Namespace                                                                 */
/******************************************************************************/

/******************************************************************************/
/* Constants (#define)                                                        */
/***************************************//*!@addtogroup define Constants*//*@{*/


#define DEBUG_CALENDARMANAGER 0
#if DEBUG_CALENDARMANAGER
#define QDEBUG qDebug()
#else
#define QDEBUG if (0) qDebug()
#endif

/***** End of: define Constants *****************************************//*@}*/

/******************************************************************************/
/* Constructors                                                               */
/**********************************//*!@addtogroup constrc Constructors *//*@{*/
CalendarManager::CalendarManager(QString iniFileName, QObject* parent) : QObject(parent)
{
  m_Date = QDate::currentDate();
  m_IniFileName = iniFileName;
  loadSettings();
}

/***** End of: constrc Constructors *************************************//*@}*/

/******************************************************************************/
/* Deconstructor                                                              */
/******************************//*!@addtogroup deconstrc Deconstructors *//*@{*/
CalendarManager::~CalendarManager()
{
  saveSettings();
  clearCalendarList();
}

/***** End of: deconstrc Constructors ***********************************//*@}*/

/******************************************************************************/
/* Public functions                                                           */
/*****************************//*!@addtogroup pubfunct Public functions *//*@{*/

QList<QObject*> CalendarManager::eventsForDate(const QDate& date)
{
  QList<QObject*> events;

  foreach (CalendarClient* pCalendarClient, m_CalendarList)
  {
    events.append( pCalendarClient->eventsForDate(date) );
  }

  // sort events by time
  for (int x = 1; x < events.count(); x++)
  {
    for (int i = x; i < events.count(); i++)
    {
      if ( ((CalendarEvent*)events[i])->getStartDateTime().time() < ((CalendarEvent*)events[i-1])->getStartDateTime().time() )
      {
        events.swapItemsAt(i, i-1);
      }
    }
  }

  return events;
}

// static: runs in a worker thread, works only on the given snapshot
static QVariantMap computeEventDays(const QList<QList<CalendarEvent>>& eventLists,
                                   const QDate& first, const QDate& last)
{
  QVariantMap result;

  if (!first.isValid() || !last.isValid() || (last < first))
  {
    return result;
  }

  // day -> indexes of the calendars with events on that day
  QMap<QDate, QList<int>> days;

  for (int ci = 0; ci < eventLists.count(); ci++)
  {
    CalendarClient::forEachOccurrenceIn(eventLists.at(ci), first.startOfDay(), QDateTime(last, QTime(23,59,59)),
      [&](CalendarEvent&, const QDateTime& start, const QDateTime& end, bool bIsCanceled)
      {
        if (bIsCanceled)
        {
          return;
        }
        // mark every day of the occurrence that lies within the range
        QDate d = qMax(start.date(), first);
        const QDate lastOfEvent = qMin(end.date(), last);
        for (; d <= lastOfEvent; d = d.addDays(1))
        {
          QList<int>& list = days[d];
          if (!list.contains(ci))
          {
            list.append(ci);
          }
        }
      });
  }

  for (auto it = days.constBegin(); it != days.constEnd(); ++it)
  {
    QVariantList indexes;
    for (int ci : it.value())
    {
      indexes.append(ci);
    }
    result.insert(it.key().toString(Qt::ISODate), indexes);
  }

  return result;
}


QList<QList<CalendarEvent>> CalendarManager::eventListSnapshots(void) const
{
  QList<QList<CalendarEvent>> snapshots;
  for (const CalendarClient* pCalendarClient : m_CalendarList)
  {
    snapshots.append(pCalendarClient->eventListSnapshot());
  }
  return snapshots;
}


QVariantMap CalendarManager::eventDaysInRange(const QString& firstDay, const QString& lastDay)
{
  return computeEventDays(eventListSnapshots(),
                          QDate::fromString(firstDay, Qt::ISODate),
                          QDate::fromString(lastDay, Qt::ISODate));
}


int CalendarManager::requestEventDaysInRange(const QString& firstDay, const QString& lastDay)
{
  const int requestId = ++m_EventDaysRequestId;
  const QDate first = QDate::fromString(firstDay, Qt::ISODate);
  const QDate last  = QDate::fromString(lastDay, Qt::ISODate);

  // The worker only reads this snapshot (implicitly shared copies of the event
  // lists), so the calendars can keep updating in the meantime.
  const QList<QList<CalendarEvent>> snapshot = eventListSnapshots();

  QFutureWatcher<QVariantMap>* pWatcher = new QFutureWatcher<QVariantMap>(this);
  // the finished-handler also holds the snapshot, so it is released in this thread
  connect(pWatcher, &QFutureWatcherBase::finished, this, [this, pWatcher, requestId, snapshot]()
  {
    emit eventDaysReady(requestId, pWatcher->result());
    pWatcher->deleteLater();
  });
  pWatcher->setFuture(QtConcurrent::run([snapshot, first, last]()
  {
    return computeEventDays(snapshot, first, last);
  }));

  return requestId;
}

/***** End of: pubfunct Public functions ********************************//*@}*/

/******************************************************************************/
/* Protected functions                                                        */
/*************************//*!@addtogroup protfunct Protected functions *//*@{*/

void CalendarManager::clearCalendarList(void)
{
  foreach (QObject* pListItem, m_CalendarList)
  {
    pListItem->deleteLater();
  }
  m_CalendarList.clear();
}

/**
 * @brief Returns the key for the password encryption of this installation.
 *
 * The key is stored in a file next to the ini file (calendar.ini ->
 * calendar.key). If the file does not exist, a random key is created.
 * Both files are made readable for the owner only.
 * Passwords stored with another key can't be decrypted and have to be
 * entered again.
 */
static quint64 passwordKey(const QString& iniFileName)
{
  const QFileInfo iniInfo(iniFileName);
  const QString keyFileName = iniInfo.absoluteDir().filePath(iniInfo.completeBaseName() + ".key");
  const QFileDevice::Permissions ownerOnly = QFileDevice::ReadOwner | QFileDevice::WriteOwner;

  QFile keyFile(keyFileName);
  if (keyFile.open(QIODevice::ReadOnly))
  {
    bool bOk = false;
    const quint64 key = keyFile.readAll().trimmed().toULongLong(&bOk, 16);
    keyFile.close();
    if (bOk && (0 != key))
    {
      return key;
    }
  }

  quint64 key = 0;
  while (0 == key)
  {
    key = QRandomGenerator::system()->generate64();
  }

  if (keyFile.open(QIODevice::WriteOnly | QIODevice::Truncate))
  {
    keyFile.write(QByteArray::number(key, 16));
    keyFile.close();
    keyFile.setPermissions(ownerOnly);
  }
  else
  {
    qWarning() << "CalendarManager: cannot write" << keyFileName;
  }
  return key;
}


void CalendarManager::saveSettings(void)
{
  SimpleCrypt crypto(passwordKey(m_IniFileName));
  QSettings settings(m_IniFileName, QSettings::IniFormat);
  settings.clear();

  for (int index = 0; index < m_CalendarList.count(); index++)
  {
    settings.beginGroup("Calendar"+QString::number(index));
      settings.setValue("DisplayName", m_CalendarList.at(index)->getDisplayName());
      settings.setValue("Type", m_CalendarList.at(index)->getCalendarType());
      settings.setValue("URL", m_CalendarList.at(index)->getHostURL());
      settings.setValue("Color", m_CalendarList.at(index)->getColor());
      if (CalendarClient::E_CALENDAR_CALDAV == m_CalendarList.at(index)->getCalendarType() )
      {
        const CalendarClient_CalDAV* pCalDAVClient = (const CalendarClient_CalDAV*)m_CalendarList[index];
        settings.setValue("Username", pCalDAVClient->getUsername());
        settings.setValue("Password", crypto.encryptToString(pCalDAVClient->getPassword()));
      }
    settings.endGroup();
  }

  settings.sync();
  QFile::setPermissions(m_IniFileName, QFileDevice::ReadOwner | QFileDevice::WriteOwner);
}


void CalendarManager::loadSettings(void)
{
  SimpleCrypt crypto(passwordKey(m_IniFileName));
  QSettings settings(m_IniFileName, QSettings::IniFormat);

  bool bAbort = false;
  int index = 0;

  clearCalendarList();

  while(false == bAbort)
  {

    QString group = "Calendar";
    group.append(QString::number(index));
    group.append("/");

    QString key = group;
    key.append("URL");
    QString url = settings.value(key, "").toString();

    key = group;
    key.append("DisplayName");
    QString displayName = settings.value(key, "").toString();

    key = group;
    key.append("Color");
    QString color = settings.value(key, "").toString();

    key = group;
    key.append("Type");
    int type = settings.value(key, -1).toInt();

    if (-1 != type)
    {
      switch ((CalendarClient::E_CalendarType)type)
      {
        case CalendarClient::E_CALENDAR_ICS:
        {
          addICS_Calendar(color, displayName, QUrl(url));
        }
        break;

        case CalendarClient::E_CALENDAR_CALDAV:
        {
          key = group;
          key.append("Username");
          QString username = settings.value(key, "").toString();

          key = group;
          key.append("Password");
          QString password = settings.value(key, "").toString();
          if (!password.isEmpty())
          {
            QString decryptedPassword = crypto.decryptToString(password);
            if (!decryptedPassword.isEmpty())
            {
              password = decryptedPassword;
            }
          }

          addCalDAV_Calendar(color, displayName, QUrl(url), username, password);
        }
        break;

        default:
        {
          QDEBUG << "ERROR:" << type << "is no valid CalendarClient::E_CalendarType";
        }
        break;
      }

    }
    else
    {
      bAbort = true;
    }
    index++;
  }

}


/***** End of: protfunct Protected functions ****************************//*@}*/

/******************************************************************************/
/* Private functions                                                          */
/*************************//*!@addtogroup privfunct Private functions   *//*@{*/
/***** End of: privfunct Private functions ******************************//*@}*/

/******************************************************************************/
/* Public slots                                                               */
/*************************//*!@addtogroup pubslots Public slots         *//*@{*/

QDate CalendarManager::getDate() const
{
  return m_Date;
}


void CalendarManager::setDate(const QDate& newDate)
{
  if (m_Date != newDate)
  {
    QDEBUG << "Date changed to " << newDate.toString();
    m_Date = newDate;
    foreach (CalendarClient* pListItem, m_CalendarList)
    {
      if (CalendarClient::E_CALENDAR_CALDAV == pListItem->getCalendarType())
      {
        CalendarClient_CalDAV* pCalendarClient_CalDAV = (CalendarClient_CalDAV*)pListItem;
        pCalendarClient_CalDAV->setYear(newDate.year());
        pCalendarClient_CalDAV->setMonth(newDate.month());
      }
      else if (CalendarClient::E_CALENDAR_ICS == pListItem->getCalendarType())
      {
        pListItem->startSynchronization();
      }
    }
    emit dateChanged();
  }
}


QList<QObject*> CalendarManager::getListOfCalendars(void)
{
  QList<QObject*> returnList;
  foreach (CalendarClient* pListItem, m_CalendarList)
  {
    returnList.append(pListItem);
  }
  return returnList;
}

QList<QObject*> CalendarManager::getListOfEvents(void)
{
  QList<QObject*> returnList;
  foreach (CalendarClient* pListItem, m_CalendarList)
  {
    returnList.append(pListItem->allEvents());
  }

  return returnList;
}


void CalendarManager::addCalDAV_Calendar(QString color, QString calendarName, QUrl url, QString username, QString password)
{
  CalendarClient_CalDAV* pCalendar = new CalendarClient_CalDAV(this);
  pCalendar->setColor(color);
  pCalendar->setHostURL(url);
  pCalendar->setUsername(username);
  pCalendar->setPassword(password);
  pCalendar->setDisplayName(calendarName);

  m_CalendarList.append(pCalendar);

  connect(pCalendar, SIGNAL(eventsUpdated()), this, SLOT(handleEventUpdate()));

  emit listOfCalendarsChanged();
}

void CalendarManager::addICS_Calendar(QString color, QString calendarName, QUrl url)
{
  CalendarClient_ICS* pCalendar = new CalendarClient_ICS(this);

  pCalendar->setColor(color);
  pCalendar->setDisplayName(calendarName);
  pCalendar->setHostURL(url);

  m_CalendarList.append(pCalendar);

  connect(pCalendar, SIGNAL(eventsUpdated()), this, SLOT(handleEventUpdate()));

  pCalendar->startSynchronization();
  emit listOfCalendarsChanged();
}

CalendarClient* CalendarManager::getListItemAt(int index)
{
  if ( (index < 0) || (index >= m_CalendarList.count()) )
  {
    QDEBUG << "ERROR: index" << index << "is invalid in m_CalendarList(" << m_CalendarList.count() << ")";
    return NULL;
  }

  return m_CalendarList[index];
}

bool CalendarManager::removeListItemAt(int index)
{
  if ((-1 == index) && (m_CalendarList.count() > 0))
  {
    m_CalendarList.removeLast();
    emit listOfCalendarsChanged();
    return true;
  }

  if ( (index >= 0) && (index < m_CalendarList.count()) )
  {
    m_CalendarList.removeAt(index);
    emit listOfCalendarsChanged();
    return true;
  }

  QDEBUG << "ERROR: index" << index << "is invalid in m_CalendarList(" << m_CalendarList.count() << ")";
  return false;
}

int CalendarManager::getCalendarCount(void) const
{
    return m_CalendarList.count();
}

/***** End of: pubslots Public slots ************************************//*@}*/

/******************************************************************************/
/* Protected slots                                                            */
/*********************//*!@addtogroup protslots Protected slots         *//*@{*/

void CalendarManager::handleEventUpdate(void)
{
  emit eventsUpdated();
  emit listOfEventsChanged();
}

/***** End of: protslots Protected slots ********************************//*@}*/

/******************************************************************************/
/* Private slots                                                              */
/*************************//*!@addtogroup privslots Private slots       *//*@{*/
/***** End of:privslots Private slots ***********************************//*@}*/

/**** Last line of source code                                             ****/
