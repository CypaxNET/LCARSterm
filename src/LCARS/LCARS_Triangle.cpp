#include <QPainter>
#include <QPainterPath>
#include "LCARS_Triangle.h"

lcars_Triangle::lcars_Triangle(QQuickPaintedItem *parent) :  QQuickPaintedItem(parent)
{
    // need to disable this flag to draw inside a QQuickPaintedItem
    //setFlag(QGraphicsItem::ItemHasNoContents, false);

    m_colorA = "#CC9966";
    m_colorB = "#FFCC99";
    m_isVertGradient = true;
}

QColor lcars_Triangle::colorA() const
{
    return m_colorA;
}

void lcars_Triangle::setColorA(const QColor &color)
{
    m_colorA = color;
    update();
}

QColor lcars_Triangle::colorB() const
{
    return m_colorB;
}

void lcars_Triangle::setColorB(const QColor &color)
{
    m_colorB = color;
    update();
}

bool lcars_Triangle::isVertGradient() const
{
    return m_isVertGradient;
}

void lcars_Triangle::setVertGradient(const bool isVertGradient)
{
    m_isVertGradient = isVertGradient;
    update();
}

void lcars_Triangle::paint(QPainter* painter)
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
    linearGrad.setColorAt(0, m_colorB);
    linearGrad.setColorAt(1, m_colorA);

    QPen   spotPen(QColor("#000000"), 0);
    spotPen.setBrush(Qt::NoBrush);
    QBrush spotBrush(linearGrad);

    painter->setRenderHints(QPainter::Antialiasing, true);

    painter->setPen(spotPen);
    painter->setBrush(spotBrush);

    QPainterPath path;

    path.moveTo(0, 0);
    path.lineTo(w, 0);
    path.lineTo(w/2, h);

    painter->drawPath(path);
}
