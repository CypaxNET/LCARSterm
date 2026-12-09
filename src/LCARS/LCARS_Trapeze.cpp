#include <QPainter>
#include <QPainterPath>
#include "LCARS_Trapeze.h"

LCARS_Trapeze::LCARS_Trapeze(QQuickPaintedItem *parent) : QQuickPaintedItem(parent)
{
    // need to disable this flag to draw inside a QQuickPaintedItem
    //setFlag(QGraphicsItem::ItemHasNoContents, false);

    m_colorB = "#CC9966";
    m_colorA = "#FFCC99";

    m_y1 =  0;
    m_y2 =  10;
    m_y3 =  0;
    m_y4 =  10;
    m_isVertGradient = true;
}

QColor LCARS_Trapeze::colorA() const
{
    return m_colorB;
}

void LCARS_Trapeze::setColorA(const QColor &color)
{
    m_colorA = color;
    update();
}

QColor LCARS_Trapeze::colorB() const
{
    return m_colorB;
}

void LCARS_Trapeze::setColorB(const QColor &color)
{
    m_colorB = color;
    update();
}

int LCARS_Trapeze::y1() const
{
    return m_y1;
}

void LCARS_Trapeze::setY1(const int y1)
{
    m_y1 = y1;
    update();
    emit y1Changed(m_y1);
}

int LCARS_Trapeze::y2() const
{
    return m_y2;
}

void LCARS_Trapeze::setY2(const int y2)
{
    m_y2 = y2;
    update();
    emit y2Changed(m_y2);
}

int LCARS_Trapeze::y3() const
{
    return m_y3;
}

void LCARS_Trapeze::setY3(const int y3)
{
    m_y3 = y3;
    update();
    emit y3Changed(m_y3);
}

int LCARS_Trapeze::y4() const
{
    return m_y4;
}

void LCARS_Trapeze::setY4(const int y4)
{
    m_y4 = y4;
    update();
    emit y4Changed(m_y4);
}

bool LCARS_Trapeze::isVertGradient() const
{
    return m_isVertGradient;
}

void LCARS_Trapeze::setVertGradient(const bool isVertGradient)
{
    m_isVertGradient = isVertGradient;
    update();
}

void LCARS_Trapeze::paint(QPainter* painter)
{
    const int w = boundingRect().width();
    const int h = boundingRect().height();

    QPointF grad1(0, 0);
    QPointF grad2(0, 0);

    if (true == m_isVertGradient)
    {
        grad2.setY(h);
    }
    else
    {
        grad2.setX(w);
    }

    QLinearGradient linearGrad(grad1, grad2);
    linearGrad.setColorAt(0, m_colorA);
    linearGrad.setColorAt(1, m_colorB);

    QPen   spotPen(QColor("#000000"), 0);
    spotPen.setBrush(Qt::NoBrush);
    QBrush spotBrush(linearGrad);

    painter->setRenderHints(QPainter::Antialiasing, true);

    painter->setPen(spotPen);
    painter->setBrush(spotBrush);

    QPainterPath path;

    path.moveTo(0, m_y1);
    path.lineTo(0, m_y2);
    path.lineTo(w, m_y4);
    path.lineTo(w, m_y3);
    path.lineTo(0, m_y1);

    painter->drawPath(path);
}
