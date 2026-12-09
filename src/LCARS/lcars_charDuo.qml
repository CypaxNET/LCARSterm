/**
* @file lcars_CharDuo.qml
*
* @brief Displays two digits (or characters) side by side.
* Both digits will be aligned to the left or respective right side independent of font attributes like character spacing or character width.
* @author Cypax
**/

import QtQuick 2.4

Item {
    id: lcars_charDuo

    property string number
    property int fontPointSize: 13
    property color color

    Text { // lcars_charDuo_1
        id: lcars_charDuo_1
        width: parent.width / 2
        text: lcars_charDuo.number.charAt(0)
        anchors.left: parent.left
        anchors.leftMargin: parent.width * 0.05
        anchors.verticalCenter: parent.verticalCenter
        transform: Scale {xScale: (lcars_charDuo.width / lcars_charDuo_1.paintedWidth)* 0.45 }
        font.family: Lcars.fontFamily
        font.pixelSize: lcars_charDuo.fontPointSize
        color: lcars_charDuo.color
    }

    Text { // lcars_charDuo_2
        id: lcars_charDuo_2
        width: parent.width / 2
        x: width
        text: lcars_charDuo.number.charAt(1)
        anchors.verticalCenter: parent.verticalCenter
        transform: Scale {xScale: (lcars_charDuo.width / lcars_charDuo_2.paintedWidth)* 0.45 }
        font.family: Lcars.fontFamily
        font.pixelSize: lcars_charDuo.fontPointSize
        color: lcars_charDuo.color
    }
}
