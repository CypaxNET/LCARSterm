/*********************************************//*!@addtogroup file Files*//*@{*/
/*!
 *******************************************************************************
 *
 * @author        Cypax
 *
 * @brief         Class declaration header file of class LCARS_Radar.
 */
/************************************************************************//*@}*/

#ifndef LCARS_RADAR_H
#define LCARS_RADAR_H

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
class LCARS_Radar : public QQuickPaintedItem
{
  Q_OBJECT
  QML_NAMED_ELEMENT(LcarsRadar)

/******************************************************************************/
/* Types (typedef)                                                            */
/******************************************//*!@addtogroup typedef Types*//*@{*/
public:

/***** End of: typedef Types ********************************************//*@}*/

/******************************************************************************/
/* Properties (Q_PROPERTY)                                                    */
/**********************************//*!@addtogroup Q_PROPERTY Properties*//*@{*/
  Q_PROPERTY(QColor   backgroundColor     READ getBackgroundColor    WRITE setBackgroundColor NOTIFY backgroundColorChanged)
  Q_PROPERTY(QColor   color               READ getColor              WRITE setColor           NOTIFY colorChanged)
  Q_PROPERTY(int      lineWidth           READ getLineWidth          WRITE setLineWidth       NOTIFY lineWidthChanged)
  Q_PROPERTY(int      borderWidth         READ getBorderWidth        WRITE setBorderWidth     NOTIFY borderWidthChanged)
  Q_PROPERTY(int      circleCount         READ getCircleCount        WRITE setCircleCount     NOTIFY circleCountChanged)
  Q_PROPERTY(int      segmentCount        READ getSegmentCount       WRITE setSegmentCount    NOTIFY segmentCountChanged)

/***** End of: Q_PROPERTY Properties ************************************//*@}*/

/******************************************************************************/
/* Constructors                                                               */
/******************************************************************************/
public:
  explicit LCARS_Radar(QQuickPaintedItem *parent = 0);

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
  QColor getColor() const;
  void setColor(const QColor& color);

  QColor getBackgroundColor() const;
  void setBackgroundColor(const QColor& color);

  int getLineWidth() const;
  void setLineWidth(const int& width);

  int getBorderWidth() const;
  void setBorderWidth(const int& width);

  int getCircleCount() const;
  void setCircleCount(const int& count);

  int getSegmentCount() const;
  void setSegmentCount(const int& count);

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
  void backgroundColorChanged(const QColor& color);
  void colorChanged(const QColor& color);
  void lineWidthChanged(int lineWidth);
  void borderWidthChanged(int borderWidth);
  void circleCountChanged(int circleCount);
  void segmentCountChanged(int segmentCount);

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
  QColor  m_Color;
  QColor  m_BackgroundColor;
  int     m_LineWidth;
  int     m_BorderWidth;
  int     m_CircleCount;
  int     m_SegmentCount;

/******************************************************************************/
/* Private attributes                                                         */
/******************************************************************************/
private:

};

/***** End of: Classes **************************************************//*@}*/

#endif // LCARS_RADAR_H
/**** Last line of source code                                             ****/


