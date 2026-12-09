/*********************************************//*!@addtogroup file Files*//*@{*/
/*!
 *******************************************************************************
 *
 * @file          CalendarClient_ICS.h
 * @author        Cypax (cypax.net)
 *
 * @brief         File based calendar client.
 */
/************************************************************************//*@}*/

#ifndef CALENDARCLIENT_ICS_H
#define CALENDARCLIENT_ICS_H

/******************************************************************************/
/* Library includes                                                           */
/******************************************************************************/
#include <QObject>

/******************************************************************************/
/* Own includes                                                               */
/******************************************************************************/
#include "CalendarClient.h"
#include "CalendarEvent.h"

/******************************************************************************/
/* Namespace                                                                 */
/******************************************************************************/

/******************************************************************************/
/* Constants (#define)                                                        */
/***************************************//*!@addtogroup define Constants*//*@{*/
/***** End of: define Constants *****************************************//*@}*/

/******************************************************************************/
/* Class                                                                      */
/******************************************//*!@addtogroup class Classes*//*@{*/
/**
* @brief Calendar class which obtains CalendarEvent objects from a iCalendar file.
*
* The URL property can specify network or local files (also with relative paths)
* in the style
* https://server.tld/folder/filename.ics
* or
* file:///directory/subdirectory/filename.ics
* or
* file:///../../subdirectory/filename.ics
**/
class CalendarClient_ICS : public CalendarClient
{
  Q_OBJECT

/******************************************************************************/
/* Types (typedef)                                                            */
/******************************************//*!@addtogroup typedef Types*//*@{*/
public:

/***** End of: typedef Types ********************************************//*@}*/

/******************************************************************************/
/* Properties (Q_PROPERTY)                                                    */
/**********************************//*!@addtogroup Q_PROPERTY Properties*//*@{*/
/***** End of: Q_PROPERTY Properties ************************************//*@}*/

/******************************************************************************/
/* Constructors                                                               */
/******************************************************************************/
public:
  CalendarClient_ICS(QObject* parent = NULL);

/******************************************************************************/
/* Destructor                                                                 */
/******************************************************************************/
public:
  ~CalendarClient_ICS();

/******************************************************************************/
/* Public function prototypes                                                 */
/******************************************************************************/
public:

/******************************************************************************/
/* Protected function prototypes                                                */
/******************************************************************************/
protected:
  void setupStateMachine(void);
  void sendRequest(void);

/******************************************************************************/
/* Private function prototypes                                                */
/******************************************************************************/
private:

/******************************************************************************/
/* Signals                                                                    */
/******************************************************************************/
signals:

  // emitted, when reading the file has finished successful
  void readingDone(void);

/******************************************************************************/
/* Public slots                                                               */
/******************************************************************************/
public slots:

  void startSynchronization(void);
  void stopSynchronization(void);
  void recover(void);

  bool setHostURL(const QUrl hostURL);

/******************************************************************************/
/* Protected slots                                                            */
/******************************************************************************/
protected slots:

  void handleStateWaitingEntry(void);
  void handleStateWaitingExit(void);
  void handleStateReadingEntry(void);
  void handleStateReadingExit(void);
  void handleStateErrorEntry(void);
  void debug_handleTimerTimeout(void);

  void handleRequestFinished(void);
  void handleHTTPError(void);


/******************************************************************************/
/* Private slots                                                               */
/******************************************************************************/
private slots:

/******************************************************************************/
/* Protected attributes                                                         */
/******************************************************************************/
protected:

  bool m_bFileReadRequested;

/******************************************************************************/
/* Private attributes                                                         */
/******************************************************************************/
private:

};

/***** End of: Classes **************************************************//*@}*/

#endif // CALENDARCLIENT_ICS_H
/**** Last line of source code                                             ****/





