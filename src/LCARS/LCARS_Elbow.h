/*********************************************//*!@addtogroup file Files*//*@{*/
/*!
 *******************************************************************************
 *
 * @author        Cypax
 *
 * @brief         Class declaration header file of class LCARS_Elbow.
 */
/************************************************************************//*@}*/

#ifndef LCARS_ELBOW_H
#define LCARS_ELBOW_H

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
class LCARS_Elbow : public QQuickPaintedItem
{
  Q_OBJECT
  QML_NAMED_ELEMENT(LcarsElbow)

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
  Q_PROPERTY(float            rowHeight           READ rowHeight           WRITE setRowHeight     NOTIFY rowHeightChanged)
  Q_PROPERTY(float            colWidth            READ colWidth            WRITE setColWidth      NOTIFY colWidthChanged)
  Q_PROPERTY(bool             isElliptic          READ isElliptic          WRITE setElliptic)
  Q_PROPERTY(bool             isMirrored          READ isMirrored          WRITE setMirrored)
  Q_PROPERTY(bool             isVertGradient      READ isVertGradient      WRITE setVertGradient)
  Q_PROPERTY(float            bendRadius          READ bendRadius          WRITE setBendRadius)
/***** End of: Q_PROPERTY Properties ************************************//*@}*/

/******************************************************************************/
/* Constructors                                                               */
/******************************************************************************/
public:
  explicit LCARS_Elbow(QQuickPaintedItem *parent = 0);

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

  float rowHeight() const;
  void setRowHeight(const float rowHeight);

  float colWidth() const;
  void setColWidth(const float colWidth);

  bool isElliptic() const;
  void setElliptic(const bool isElliptic);

  bool isMirrored() const;
  void setMirrored(const bool isMirrored);

  bool isVertGradient() const;
  void setVertGradient(const bool isVertGradient);

  float bendRadius() const;
  void setBendRadius(const float bendRadius);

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
  void rowHeightChanged(float rowHeight);
  void colWidthChanged(float colWidth);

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
  float   m_rowHeight;
  float   m_colWidth;
  bool    m_isElliptic;
  bool    m_isMirrored;
  bool    m_isVertGradient;
  float   m_bendRadius;

/******************************************************************************/
/* Private attributes                                                         */
/******************************************************************************/
private:

};

/***** End of: Classes **************************************************//*@}*/

#endif // LCARS_ELBOW_H
/**** Last line of source code                                             ****/
