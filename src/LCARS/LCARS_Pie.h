/*********************************************//*!@addtogroup file Files*//*@{*/
/*!
 *******************************************************************************
 *
 * @author        Cypax
 *
 * @brief         Class declaration header file of class lcars_Pie.
 */
/************************************************************************//*@}*/

#ifndef LCARS_PIE_H
#define LCARS_PIE_H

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
class lcars_Pie : public QQuickPaintedItem
{
  Q_OBJECT
  QML_NAMED_ELEMENT(LcarsPie)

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
  Q_PROPERTY(int              startAngle          READ startAngle          WRITE setStartAngle)
  Q_PROPERTY(int              spanAngle           READ spanAngle           WRITE setSpanAngle)
  Q_PROPERTY(qreal            gradientStop        READ gradientStop        WRITE setGradientStop)
/***** End of: Q_PROPERTY Properties ************************************//*@}*/

/******************************************************************************/
/* Constructors                                                               */
/******************************************************************************/
public:
  explicit lcars_Pie(QQuickPaintedItem *parent = 0);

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
  QColor colorA() const;
  void setColorA(const QColor &color);

  QColor colorB() const;
  void setColorB(const QColor &color);

  int startAngle() const;
  void setStartAngle(const int angle);

  int spanAngle() const;
  void setSpanAngle(const int angle);

  qreal gradientStop() const;
  void setGradientStop(const qreal gradientStop);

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
  int     m_StartAngle;
  int     m_SpanAngle;
  int     m_Radius;
  qreal   m_GradientStop;

/******************************************************************************/
/* Private attributes                                                         */
/******************************************************************************/
private:

};

/***** End of: Classes **************************************************//*@}*/

#endif // LCARS_PIE_H
/**** Last line of source code                                             ****/
