/*********************************************//*!@addtogroup file Files*//*@{*/
/*!
 *******************************************************************************
 *
 * @author        Cypax
 *
 * @brief         Class declaration header file of class LCARS_Trapeze.
 */
/************************************************************************//*@}*/

#ifndef LCARS_TRAPEZE_H
#define LCARS_TRAPEZE_H

/******************************************************************************/
/* Library includes                                                           */
/******************************************************************************/
#include <QObject>
#include <QQuickPaintedItem>
#include <QtQml/qqmlregistration.h>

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
class LCARS_Trapeze : public QQuickPaintedItem
{
  Q_OBJECT
  QML_NAMED_ELEMENT(LcarsTrapeze)

/******************************************************************************/
/* Types (typedef)                                                            */
/******************************************//*!@addtogroup typedef Types*//*@{*/
public:

/***** End of: typedef Types ********************************************//*@}*/

/******************************************************************************/
/* Properties (Q_PROPERTY)                                                    */
/**********************************//*!@addtogroup Q_PROPERTY Properties*//*@{*/
  Q_PROPERTY(QColor           colorA              READ colorA              WRITE setColorA)
  Q_PROPERTY(QColor           colorB              READ colorB              WRITE setColorB)
  Q_PROPERTY(int              y1                  READ y1                  WRITE setY1            NOTIFY y1Changed)
  Q_PROPERTY(int              y2                  READ y2                  WRITE setY2            NOTIFY y2Changed)
  Q_PROPERTY(int              y3                  READ y3                  WRITE setY3            NOTIFY y3Changed)
  Q_PROPERTY(int              y4                  READ y4                  WRITE setY4            NOTIFY y4Changed)
  Q_PROPERTY(bool             isVertGradient      READ isVertGradient      WRITE setVertGradient)
/***** End of: Q_PROPERTY Properties ************************************//*@}*/

/******************************************************************************/
/* Constructors                                                               */
/******************************************************************************/
public:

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
  explicit LCARS_Trapeze(QQuickPaintedItem *parent = 0);

  QColor colorA() const;
  void setColorA(const QColor &color);

  QColor colorB() const;
  void setColorB(const QColor &color);

  int y1() const;
  void setY1(const int y1);

  int y2() const;
  void setY2(const int y2);

  int y3() const;
  void setY3(const int y3);

  int y4() const;
  void setY4(const int y4);

  bool isVertGradient() const;
  void setVertGradient(const bool isVertGradient);

  void paint(QPainter * painter);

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
  void y1Changed(int y1);
  void y2Changed(int y2);
  void y3Changed(int y3);
  void y4Changed(int y4);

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
  QColor  m_colorA;
  QColor  m_colorB;
  int     m_y1;
  int     m_y2;
  int     m_y3;
  int     m_y4;
  bool    m_isVertGradient;

/******************************************************************************/
/* Private attributes                                                         */
/******************************************************************************/
private:

};

/***** End of: Classes **************************************************//*@}*/

#endif // LCARS_TRAPEZE_H
/**** Last line of source code                                             ****/
