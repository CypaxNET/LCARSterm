#include <QPainter>
#include <QPainterPath>
#include "LCARS_Elbow.h"

LCARS_Elbow::LCARS_Elbow(QQuickPaintedItem *parent) : QQuickPaintedItem(parent)
{
    // need to disable this flag to draw inside a QQuickPaintedItem
    //setFlag(QGraphicsItem::ItemHasNoContents, false);

    m_colorB = "#CC9966";
    m_colorA = "#FFCC99";

    m_rowHeight =  0;
    m_colWidth = 0;
    m_isElliptic = false;
    m_isMirrored = false;
    m_isVertGradient = true;
}

QColor LCARS_Elbow::colorA() const
{
    return m_colorB;
}

void LCARS_Elbow::setColorA(const QColor &color)
{
    m_colorA = color;
    update();
}

QColor LCARS_Elbow::colorB() const
{
    return m_colorB;
}

void LCARS_Elbow::setColorB(const QColor &color)
{
    m_colorB = color;
    update();
}


float LCARS_Elbow::rowHeight() const
{
    return m_rowHeight;
}

void LCARS_Elbow::setRowHeight(const float rowHeight)
{
    m_rowHeight = rowHeight;
    update();
    emit rowHeightChanged(m_rowHeight);
}

float LCARS_Elbow::colWidth() const
{
    return m_colWidth;
}

void LCARS_Elbow::setColWidth(const float colWidth)
{
    m_colWidth = colWidth;
    update();
    emit colWidthChanged(m_colWidth);
}

bool LCARS_Elbow::isElliptic() const
{
    return m_isElliptic;
}

void LCARS_Elbow::setElliptic(const bool isElliptic)
{
    m_isElliptic = isElliptic;
    update();
}

bool LCARS_Elbow::isMirrored() const
{
    return m_isMirrored;
}

void LCARS_Elbow::setMirrored(const bool isMirrored)
{
    m_isMirrored = isMirrored;
    update();
}

bool LCARS_Elbow::isVertGradient() const
{
    return m_isVertGradient;
}

void LCARS_Elbow::setVertGradient(const bool isVertGradient)
{
    m_isVertGradient = isVertGradient;
    update();
}

float LCARS_Elbow::bendRadius() const
{
    return m_bendRadius;
}

void LCARS_Elbow::setBendRadius(const float bendRadius)
{
    m_bendRadius = bendRadius;
    update();
}

void LCARS_Elbow::paint(QPainter* painter)
{
    if (0 == m_colWidth) {
        m_colWidth = boundingRect().width()/2;
    }
    if (0 == m_rowHeight) {
        m_rowHeight = boundingRect().height()/4;
    }

    const float w = boundingRect().width();
    const float h = boundingRect().height();
    const float cw = m_colWidth;
    const float rh = m_rowHeight;
    const float br = m_bendRadius;

    QPointF grad1(0, 0);
    QPointF grad2(0, 0);

    if (true == m_isVertGradient)
    {
        grad2.setY(rh);
    }
    else
    {
        if (false == m_isMirrored)
        {
            grad2.setX(cw);
        }
        else
        {
            grad1.setX(w-cw);
            grad2.setX(w);
        }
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

    if (false == m_isMirrored)
    {
        path.moveTo(cw+br, 0);
        path.lineTo(w, 0);
        path.lineTo(w, rh);
        path.lineTo(cw+br, rh);
        path.arcTo(QRectF(cw, rh, br*2, br*2), 90, 90);
        path.lineTo(cw, h);
        path.lineTo(0, h);
        path.lineTo(0, br*2);
        if(true == m_isElliptic) {
            path.arcTo(QRectF(0, 0, br*8, br*4), 180, -90);
        } else {
            path.arcTo(QRectF(0, 0, br*4, br*4), 180, -90);
        }
    }
    else
    {
        path.moveTo(w-cw, 0);
        path.lineTo(0, 0);
        path.lineTo(0, rh);
        path.lineTo(w-cw-br, rh);
        path.arcTo(QRectF(w-cw-br*2, rh, br*2, br*2), 90, -90);
        path.lineTo(w-cw, h);
        path.lineTo(w, h);
        path.lineTo(w, br*2);
        if(true == m_isElliptic) {
            path.arcTo(QRectF(w-br*8, 0, br*8, br*4), 0, 90);
        } else {
            path.arcTo(QRectF(w-br*4, 0, br*4, br*4), 0, 90);
        }
    }

    painter->drawPath(path);
}
