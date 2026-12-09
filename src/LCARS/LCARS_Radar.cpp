#include <QPainter>
#include "LCARS_Radar.h"

LCARS_Radar::LCARS_Radar(QQuickPaintedItem* parent) :  QQuickPaintedItem(parent)
{
    // need to disable this flag to draw inside a QQuickPaintedItem
    //setFlag(QGraphicsItem::ItemHasNoContents, false);

    m_Color = "#ffffff";
    m_BackgroundColor = "#000000";
    m_LineWidth = 1;
    m_CircleCount = 3;
    m_SegmentCount = 8;
    m_BorderWidth = 2;
    emit segmentCountChanged(m_SegmentCount);
    emit circleCountChanged(m_CircleCount);
    emit lineWidthChanged(m_LineWidth);
    emit backgroundColorChanged(m_BackgroundColor);
    emit colorChanged(m_Color);
    emit borderWidthChanged(m_BorderWidth);
}

void LCARS_Radar::setColor(const QColor& color)
{
    m_Color = color;
    update();
    emit colorChanged(m_Color);
}

QColor LCARS_Radar::getColor() const
{
    return m_Color;
}

void LCARS_Radar::setBackgroundColor(const QColor& color)
{
    m_BackgroundColor = color;
    update();
    emit backgroundColorChanged(m_BackgroundColor);
}

QColor LCARS_Radar::getBackgroundColor() const
{
    return m_Color;
}

void LCARS_Radar::setLineWidth(const int& width)
{
    if (width >= 0)
    {
        m_LineWidth = width;
        update();
        emit lineWidthChanged(m_LineWidth);
    }
}

int LCARS_Radar::getLineWidth() const
{
    return m_LineWidth;
}

void LCARS_Radar::setBorderWidth(const int& width)
{
    if (width >= 0)
    {
        m_BorderWidth = width;
        update();
        emit borderWidthChanged(m_BorderWidth);
    }
}

int LCARS_Radar::getBorderWidth() const
{
    return m_BorderWidth;
}
void LCARS_Radar::setCircleCount(const int& count)
{
    if (count > 0)
    {
        m_CircleCount = count;
        update();
        emit circleCountChanged(m_CircleCount);
    }
}

int LCARS_Radar::getCircleCount() const
{
    return m_CircleCount;
}

void LCARS_Radar::setSegmentCount(const int& count)
{
    if (count > 0)
    {
        m_SegmentCount = count;
        update();
        emit segmentCountChanged(m_SegmentCount);
    }
}

int LCARS_Radar::getSegmentCount() const
{
    return m_SegmentCount;
}

void LCARS_Radar::paint(QPainter* painter)
{
    int x;
    int y;
    int w;
    int h;
    int xStepSize;
    int yStepSize;

    QPen   myPen(m_Color, m_BorderWidth);
    QBrush myBrush(m_BackgroundColor);
    painter->setRenderHints(QPainter::Antialiasing, true);
    painter->setPen(myPen);
    painter->setBrush(myBrush);

    // draw border
    if (m_BorderWidth > 0)
    {
        painter->drawEllipse(boundingRect());
    }

    // draw circles
    myPen.setWidth(m_LineWidth);
    painter->setPen(myPen);
    x = 0;
    y = 0;
    w = boundingRect().width();
    h = boundingRect().height();
    xStepSize = w/2 / m_CircleCount;
    yStepSize = h/2 / m_CircleCount;
    for (int i = 0; i < m_CircleCount; i++)
    {
        painter->drawEllipse(x, y, w, h);
        x += xStepSize;
        y += yStepSize;
        w -= xStepSize*2;
        h -= yStepSize*2;
    }

    // draw segments
    painter->setBrush(Qt::NoBrush);
    double angleStep = 360.0 / m_SegmentCount * 16.0;
    for (int i = 0; i < m_SegmentCount; i++)
    {
        painter->drawPie(boundingRect(), angleStep * i, angleStep);
    }
}
