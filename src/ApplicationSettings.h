/*********************************************//*!@addtogroup file Files*//*@{*/
/*!
 *******************************************************************************
 *
 * @author        Cypax
 *
 * @brief         Class declaration header file of class ApplicationSettings.
 */
/************************************************************************//*@}*/

#ifndef APPLICATIONSETTINGS_H
#define APPLICATIONSETTINGS_H

/******************************************************************************/
/* Library includes                                                           */
/******************************************************************************/
#include <QObject>
#include <QSettings>
#include <QColor>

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
class ApplicationSettings : public QObject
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
  Q_PROPERTY(bool     showFullscreen    READ getShowFullscreen    WRITE setShowFullscreen     NOTIFY showFullscreenChanged)

/***** End of: Q_PROPERTY Properties ************************************//*@}*/

/******************************************************************************/
/* Constructors                                                               */
/******************************************************************************/
public:
  ApplicationSettings(std::string m_appPath);

/******************************************************************************/
/* Destructor                                                                 */
/******************************************************************************/
public:
  ~ApplicationSettings();

/******************************************************************************/
/* Operators                                                                  */
/******************************************************************************/
public:

/******************************************************************************/
/* Public function prototypes                                                 */
/******************************************************************************/
public:
  /**
   * @brief Reads a LCARS specific GUI color from the ini file.
   * @param colorName Name of the requested color.
   * @param defaultValue Default value if not found in ini file.
   * @return Returns stored color or default value if not contained in ini file.
   */
  QColor getLCARSColor(QString colorName, QColor defaultValue);

  /**
   * @brief Called by the "self destruct" button: the application quits and the
   *        system is shut down afterwards (see shutdownCommand()).
   */
  Q_INVOKABLE void requestSystemShutdown(void);

  /**
   * @brief true if requestSystemShutdown() has been called.
   */
  bool isSystemShutdownRequested(void) const;

  /**
   * @brief Command to shut the system down, from LCARS_terminal.ini
   *        ("Application settings/ShutdownCommand"). Defaults to
   *        "sudo shutdown -h now" on Linux and to "" (no shutdown) elsewhere.
   */
  QString shutdownCommand(void) const;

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
  void showFullscreenChanged(bool showFullscreen);

/******************************************************************************/
/* Public slots                                                               */
/******************************************************************************/
public slots:
  bool getShowFullscreen(void);
  void setShowFullscreen(bool showFullscreen);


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
  QString m_appPath;
  QSettings m_Settings;

  bool    m_ShowFullscreen;
  bool    m_SystemShutdownRequested = false;
  QString m_ShutdownCommand;

/******************************************************************************/
/* Private attributes                                                         */
/******************************************************************************/
private:

};

/***** End of: Classes **************************************************//*@}*/

#endif // APPLICATIONSETTINGS_H
/**** Last line of source code                                             ****/
