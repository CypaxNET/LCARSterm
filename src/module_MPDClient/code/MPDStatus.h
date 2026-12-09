/*********************************************//*!@addtogroup file Files*//*@{*/
/*!
 *******************************************************************************
 *
 * @author        Cypax
 *
 * @brief         Class declaration header file of class ClassName.
 */
/************************************************************************//*@}*/

#ifndef MPDSTATUS_H
#define MPDSTATUS_H

/******************************************************************************/
/* Library includes                                                           */
/******************************************************************************/
#include <QObject>
#include <QMetaType>

/******************************************************************************/
/* Own includes                                                               */
/******************************************************************************/

/******************************************************************************/
/* Constants (#define)                                                        */
/***************************************//*!@addtogroup define Constants*//*@{*/
/***** End of: define Constants *****************************************//*@}*/

/******************************************************************************/
/* Class                                                                      */
/******************************************//*!@addtogroup class Classes*//*@{*/
/**
* @brief <DESCRIPTION>
**/
class MPDStatus : public QObject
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
  Q_PROPERTY(bool     connected     MEMBER  connected     NOTIFY connectedChanged)
  Q_PROPERTY(int      playState     MEMBER  playState     NOTIFY playStateChanged)
  Q_PROPERTY(int      crossfade     MEMBER  crossfade     NOTIFY crossfadeChanged)
  Q_PROPERTY(int      volume        MEMBER  volume        NOTIFY volumeChanged)
  Q_PROPERTY(bool     repeat        MEMBER  repeat        NOTIFY repeatChanged)
  Q_PROPERTY(bool     random        MEMBER  random        NOTIFY randomChanged)
  Q_PROPERTY(int      updatingJobID MEMBER  random        NOTIFY updatingJobIDChanged)

/***** End of: Q_PROPERTY Properties ************************************//*@}*/

/******************************************************************************/
/* Constructors                                                               */
/******************************************************************************/
public:
  explicit MPDStatus(QObject *parent = 0);
  MPDStatus(const MPDStatus& other);  // copy constructor

/******************************************************************************/
/* Destructor                                                                 */
/******************************************************************************/
public:

/******************************************************************************/
/* Operators                                                                  */
/******************************************************************************/
public:
  MPDStatus& operator=(const MPDStatus& other);

/******************************************************************************/
/* Public function prototypes                                                 */
/******************************************************************************/
public:

/******************************************************************************/
/* Protected function prototypes                                              */
/******************************************************************************/
protected:

/******************************************************************************/
/* Private function prototypes                                                */
/******************************************************************************/
private:

/******************************************************************************/
/* Signals                                                                    */
/******************************************************************************/
signals:
  void connectedChanged();
  void playStateChanged();
  void crossfadeChanged();
  void volumeChanged();
  void repeatChanged();
  void randomChanged();
  void updatingJobIDChanged();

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
/* Public attributes                                                       */
/******************************************************************************/
public:
  bool  connected;      /**< @brief Connection status of TCP socket. true = connected, false = disconnected */
  int   playState;      /**< @brief Play state */
  int   crossfade;      /**< @brief Crossfade value */
  int   volume;         /**< @brief Volume in seconds */
  bool  repeat;         /**< @brief Repeat flag */
  bool  random;         /**< @brief Random flag */
  int   updatingJobID;  /**< @brief ID of updating job */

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

Q_DECLARE_METATYPE(MPDStatus)

#endif // MPDSTATUS_H
/**** Last line of source code                                             ****/
