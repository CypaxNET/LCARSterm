/**
* @file lcars_UpDownControl.qml
*
* @brief A LCARS styled control component to adjust a two-digit number with increment and decement buttons.
* @author Cypax
**/

import QtQuick 2.4

Item {
    id: lcars_upDownControl

    property int value: 0
    property int maxValue: 99
    property color colorA
    property color colorB
    property color color
    property bool fallThrough : true
    property bool enabled : false

    signal overflow
    signal underflow

    width: 32
    height: 128

    LcarsCap {
        orientation: 0
        width: parent.width
        height: parent.height / 3
        colorA: lcars_upDownControl.colorA
        colorB: lcars_upDownControl.colorB
        caption: "UP"
        fontSizeFactor: 0.5
        onClicked: {
            if (lcars_upDownControl.enabled)
            {
                Lcars.playSound("/sounds/keyok2.wav")

                if (lcars_upDownControl.value < lcars_upDownControl.maxValue) {
                    lcars_upDownControl.value += 1;
                }
                else
                {
                    if (lcars_upDownControl.fallThrough) {
                        lcars_upDownControl.value = 0
                        lcars_upDownControl.overflow()
                    }
                }
            }
            else
            {
                Lcars.playSound("/sounds/denybeep4.wav")
            }
        }
    }


    LcarsCharDuo {
        id: timer_valueText
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: parent.height / 3
        number: lcars_upDownControl.value < 10 ? "0"+lcars_upDownControl.value : lcars_upDownControl.value
        fontPointSize: Math.max(1, height * 0.85)
        color: lcars_upDownControl.color
    }

    LcarsCap {
        orientation: 2
        y: parent.height - height
        width: parent.width
        height: parent.height / 3
        colorA: lcars_upDownControl.colorA
        colorB: lcars_upDownControl.colorB
        caption: "DOWN"
        fontSizeFactor: 0.5
        onClicked: {
            if (lcars_upDownControl.enabled)
            {
                Lcars.playSound("/sounds/keyok1.wav")

                if (lcars_upDownControl.value > 0) lcars_upDownControl.value -= 1;
                else
                {
                    if (lcars_upDownControl.fallThrough) {
                        lcars_upDownControl.value = lcars_upDownControl.maxValue
                        lcars_upDownControl.underflow()
                    }
                }
            }
            else
            {
                Lcars.playSound("/sounds/denybeep4.wav")
            }

        }
    }
}
