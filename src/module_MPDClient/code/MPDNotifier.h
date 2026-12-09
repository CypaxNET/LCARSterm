/*********************************************//*!@addtogroup file Files*//*@{*/
/*!
 *******************************************************************************
 *
 * @author        Cypax
 *
 * @brief         Class declaration header file of class MPDNotifier.
 */
/************************************************************************//*@}*/

#ifndef MPDNOTIFIER_H
#define MPDNOTIFIER_H

/******************************************************************************/
/* Library includes                                                           */
/******************************************************************************/
#include <QObject>
#include <QThread>
#include <QtNetwork/QTcpSocket>
#include <QList>
#include <QStringList>

/******************************************************************************/
/* Own includes                                                               */
/******************************************************************************/
#include "MPDCommon.h"
#include "MPDClientBase.h"

/******************************************************************************/
/* Constants (#define)                                                        */
/***************************************//*!@addtogroup define Constants*//*@{*/
/***** End of: define Constants *****************************************//*@}*/

/******************************************************************************/
/* Class                                                                      */
/******************************************//*!@addtogroup class Classes*//*@{*/
/**
 * @brief Objects of this class emit signals whenever a change in a MPD subsystem have occurred.
 *
 * The MPDNotifier class is a child class of the abstract MPDClientBase class and
 * establishes a TCP connection with a MPD service.
 * However this class does not provide any functionality to control playback or get
 * MPD information but simply operates in idle mode
 * (see <a href="http://www.musicpd.org/doc/protocol/command_reference.html#status_commands">Querying MPD's status</a>)
 * to be informed whenever a change in one or more of MPD's subsystems has occurred.
 * In this case, the MPDNotifier object emits a respective signal.
**/
class MPDNotifier : public MPDClientBase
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
  /**
   * @brief In its constructor one single E_MPD_IDLE request is inserted in the request buffer.
   *
   * This idle request will never be removed from the list so that the MPDNotifier permanently stays in idle mode.
   */
  explicit MPDNotifier(QString iniFileName, QObject* parent = NULL);

/******************************************************************************/
/* Destructor                                                                 */
/******************************************************************************/
public:

/******************************************************************************/
/* Operators                                                                  */
/******************************************************************************/
public:

/******************************************************************************/
/* Public function prototypes                                                 */
/******************************************************************************/
public:

/******************************************************************************/
/* Protected function prototypes                                              */
/******************************************************************************/
protected:
  /**
   * @brief In this method, the respective changed subsystem(s) will be evaluated and a corresponding signal will be emitted.
   *
   * @note The idle request in the request list will not be removed, so that the MPDNotifier immediately continues the idle mode.
   */
  void evaluateOkMessage();

  /**
   * @brief The MPDNotifier does not handle ACK messages.
   *
   * @note The idle request in the request list will not be removed, so that the MPDNotifier immediately continues the idle mode.
   */
  void evaluateAckMessage();

/******************************************************************************/
/* Private function prototypes                                                */
/******************************************************************************/
private:

/******************************************************************************/
/* Signals                                                                    */
/******************************************************************************/
signals:
  // Signals from MPD changes
  /**
   * @brief This signal will be emitted when the MPD song database has been modified.
   */
  void databaseChanged();

  /**
   * @brief This signal will be emitted when a MPD song database update has been started or finished.
   */
  void databaseUpdate();

  /**
   * @brief This signal will be emitted when a stored playlist has been modified, renamed, created or deleted.
   */
  void storedPlaylistChanged();

  /**
   * @brief This signal will be emitted when the queue (the current playlist) has been changed.
   */
  void queueChanged();

  /**
   * @brief This signal will be emitted when the player has been started, stopped or seeked (also when another song is being played).
   */
  void playerChanged();

  /**
   * @brief This signal will be emitted when the volume has been changed.
   */
  void mixerChanged();

  /**
   * @brief This signal will be emitted when an audio output has been enabled or disabed.
   */
  void outputChanged();

  /**
   * @brief This signal will be emitted when options like repeat, random or crossfade have been changed.
   */
  void optionsChanged();

  /**
   * @brief This signal will be emitted when the sticker database has been modified.
   */
  void stickerChanged();

/******************************************************************************/
/* Public slots                                                               */
/******************************************************************************/
public slots:

/******************************************************************************/
/* Protected slots                                                            */
/******************************************************************************/
protected slots:

/******************************************************************************/
/* Private slots                                                              */
/******************************************************************************/
private slots:

/******************************************************************************/
/* Protected attributes                                                       */
/******************************************************************************/
protected:

/******************************************************************************/
/* Private attributes                                                         */
/******************************************************************************/
private:

};

/***** End of: Classes **************************************************//*@}*/

#endif // MPDNOTIFIER_H
/**** Last line of source code                                             ****/
