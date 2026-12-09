/**
* @file lcars_Cap.qml
*
* @brief LCARS element with on rounded side.
* Can be oriented with property orientation while still keeping its vertical gradient.
* @author Cypax
**/

import QtQuick 2.4

Item {
    id: lcars_cap

    property color colorA
    property color colorB
    property int orientation
    property string caption
    property real fontSizeFactor: 0.5
    property string fontFamily: Lcars.fontFamily
    property real radiusFactor: 0.5

    signal clicked

    height: 10

    onWidthChanged: lcars_cap.lcars_cap_redraw()
    onHeightChanged: lcars_cap.lcars_cap_redraw()
    onOrientationChanged: lcars_cap.lcars_cap_redraw()
    onColorAChanged: lcars_cap.lcars_cap_redraw()
    onColorBChanged: lcars_cap.lcars_cap_redraw()

    function lcars_cap_redraw() {
        var w = lcars_cap.width < lcars_cap.height ? lcars_cap.width : lcars_cap.height
        var h = lcars_cap.width < lcars_cap.height ? lcars_cap.height : lcars_cap.width

        capCircle.radius = w * radiusFactor
        capCircle.width = w
        capCircle.height = w
        switch (lcars_cap.orientation)
        {
            // °
            // |
            case 0:
                capCircle.x = (lcars_cap.width - w) / 2
                capCircle.y = 0
                capRect.width = w
                capRect.height = lcars_cap.height - w/2
                capRect.x = capCircle.x
                capRect.y = w/2
                capCircle.color1 = lcars_cap.colorA
                capCircle.color2 = lcars_cap.colorA
                break;
            // -°
            case 1:
                capCircle.x = lcars_cap.width - w
                capCircle.y = (lcars_cap.height - w) / 2
                capRect.width = lcars_cap.width - w/2
                capRect.height = w
                capRect.x = 0
                capRect.y = capCircle.y
                capCircle.color1 = lcars_cap.colorA
                capCircle.color2 = lcars_cap.colorB
                break;
            // |
            // °
            case 2:
                capCircle.x = (lcars_cap.width - w) / 2
                capCircle.y = lcars_cap.height - w
                capRect.width = w
                capRect.height = lcars_cap.height - w/2
                capRect.x = capCircle.x
                capRect.y = 0
                capCircle.color1 = lcars_cap.colorB
                capCircle.color2 = lcars_cap.colorB
                break;
            // °-
            case 3:
            default:
                capCircle.x = 0
                capCircle.y = (lcars_cap.height - w) / 2
                capRect.width = lcars_cap.width - w/2
                capRect.height = w
                capRect.x = w/2
                capRect.y = capCircle.y
                capCircle.color1 = lcars_cap.colorA
                capCircle.color2 = lcars_cap.colorB
                break;
        }
    }

    // circle
    Rectangle {
        id: capCircle
        property color color1
        property color color2
        gradient: Gradient {
            GradientStop { position: 0.0; color: capCircle.color1 }
            GradientStop { position: 1.0; color: capCircle.color2 }
        }
        smooth: true
    }

    // rect
    Rectangle {
        id: capRect
        gradient: Gradient {
            GradientStop { position: 0.0; color: lcars_cap.colorA }
            GradientStop { position: 1.0; color: lcars_cap.colorB }
        }
        // text
        Text {
            id: capText
            anchors.verticalCenter: parent.verticalCenter
            x: parent.width * 0.02
            text: lcars_cap.caption
            font.family: lcars_cap.fontFamily
            font.capitalization: Font.AllUppercase
            font.pixelSize: Math.max(1, parent.height * lcars_cap.fontSizeFactor * 1.3)
            color: "#000000"
        }
    }

    Timer {
        id: pressTimer
        interval: 120
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            lcars_cap.clicked()
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: {
            lcars_cap.clicked()
        }
        onPressAndHold: {
            pressTimer.restart()
        }
        onReleased: {
            pressTimer.stop()
        }
    }

}
