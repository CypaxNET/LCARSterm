/**
* @file lcars_Brace.qml
*
* @brief Brace consisting of two LCARS elbows and a rectangle in between.
* Can be mirrored with property bRight.
* @author Cypax
**/

import QtQuick 2.4

Item {
    id: lcars_cap

    property color colorA
    property color colorB
    property bool bRight
    property real barHeight
    property real barWidth
    property real bendRadius
    property real rowHeight
    property real spacing: 4

    property color capColorA: colorA
    property color capColorB: colorB

    LcarsElbow {
        x: 0
        y: 0
        width: parent.width
        height: (parent.height - lcars_cap.spacing*2.0 - lcars_cap.barHeight ) / 2.0
        bendRadius: parent.bendRadius
        colorA: lcars_cap.capColorA
        colorB: lcars_cap.capColorB
        colWidth: lcars_cap.barWidth
        rowHeight: parent.rowHeight
        isMirrored: lcars_cap.bRight
        isElliptic: false
    }

    LcarsBar {
        x: lcars_cap.bRight ? parent.width - lcars_cap.barWidth  : 0
        y: (parent.height - lcars_cap.barHeight) / 2.0
        width: lcars_cap.barWidth
        height: lcars_cap.barHeight
        colorA: lcars_cap.colorA
        colorB: lcars_cap.colorB
    }


    LcarsElbow {
        x: 0
        y: (parent.height + lcars_cap.barHeight)/2.0 + lcars_cap.spacing
        width: parent.width
        height: (parent.height - lcars_cap.spacing*2.0 - lcars_cap.barHeight ) / 2.0
        bendRadius: parent.bendRadius
        colorA: lcars_cap.capColorB
        colorB: lcars_cap.capColorA
        colWidth: lcars_cap.barWidth
        rowHeight: parent.rowHeight
        isMirrored: !lcars_cap.bRight
        rotation: 180
        isElliptic: false
    }
}
