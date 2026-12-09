#include <QPainter>

#include "LCARS_Pie.h"

lcars_Pie::lcars_Pie(QQuickPaintedItem *parent) :
    QQuickPaintedItem(parent)
{
    // need to disable this flag to draw inside a QQuickPaintedItem
    //setFlag(QGraphicsItem::ItemHasNoContents, false);

    m_colorA = "#CC9966";
    m_colorB = "#FFCC99";
    m_GradientStop = 1.0;
}

QColor lcars_Pie::colorA() const
{
    return m_colorA;
}

void lcars_Pie::setColorA(const QColor &color)
{
    m_colorA = color;
    update();
}

QColor lcars_Pie::colorB() const
{
    return m_colorB;
}

void lcars_Pie::setColorB(const QColor &color)
{
    m_colorB = color;
    update();
}

int lcars_Pie::startAngle() const
{
    return m_StartAngle;
}
void lcars_Pie::setStartAngle(const int angle)
{
    m_StartAngle = angle;
    update();
}

int lcars_Pie::spanAngle() const
{
    return m_SpanAngle;
}

void lcars_Pie::setSpanAngle(const int angle)
{
    m_SpanAngle = angle;
    update();
}


qreal lcars_Pie::gradientStop() const
{
    return m_GradientStop;
}

void lcars_Pie::setGradientStop(const qreal gradientStop)
{
    m_GradientStop = gradientStop;
    update();
}

void lcars_Pie::paint(QPainter* painter)
{
    const int w = boundingRect().width();
    const int h = boundingRect().height();

    QPointF grad1(0, h/2);
    QPointF grad2(w, h/2);

    QLinearGradient linearGrad(grad1, grad2);
    linearGrad.setColorAt(0, m_colorA);
    linearGrad.setColorAt(m_GradientStop, m_colorB);

    QPen   spotPen(QColor("#000000"), 0);
    spotPen.setBrush(Qt::NoBrush);
    QBrush spotBrush(linearGrad);

    painter->setRenderHints(QPainter::Antialiasing, true);

    painter->setPen(spotPen);
    painter->setBrush(spotBrush);

    painter->drawPie(boundingRect(), m_StartAngle, m_SpanAngle);
}
