/**
* @file lcars_ScrollText.qml
*
* @brief Text which scrolls left-right-left if its text does not fit into its width.
* @author Cypax
**/

import QtQuick 2.4

Item {
    id: thisScrollText
    clip: true
    property int pauseDuration: 2000
    property alias interval: thisScrollTimer.interval
    property alias text: thisText.text
    property alias color: thisText.color
    property alias font: thisText.font
    property bool scrollEnabled: true

    function recalculate() {
        textPrivateProperties.xOffset = thisScrollText.width*0.9 - thisText.paintedWidth
        thisText.x = 0
        thisScrollTimer.stop()
        if (textPrivateProperties.xOffset < (thisScrollText.width*-0.1)) {
            thisScrollTimer.xStep = -1
            thisScrollTimer.pausing = false
            thisScrollTimer.start()
        }
    }

    onWidthChanged: {
        recalculate()
    }

    Text {
        id: thisText
        text: "???"
        font.family: Lcars.fontFamily
        //font.capitalization: Font.AllUppercase
        font.pixelSize: Math.max(1, (parent.height * 0.7 * 1.3))
        color: "#000000"

        Item {
            id: textPrivateProperties
            property int xOffset: 0
        }

        onTextChanged: {
            thisScrollText.recalculate()
        }

        Timer {
            id: thisScrollTimer
            interval: 40
            repeat: true
            running: false
            property int xStep: -1
            property bool pausing: false
            property int delayCounter: thisScrollText.pauseDuration / thisScrollTimer.interval
            onTriggered: {
                if (thisScrollText.scrollEnabled) {
                    if (pausing) {
                        delayCounter--
                        if (delayCounter <= 0) {
                            pausing = false
                        }
                    } else {
                        thisText.x += xStep
                        if (thisText.x <= textPrivateProperties.xOffset) {
                            thisText.x = textPrivateProperties.xOffset
                            xStep = 1
                            interval = 10
                            pausing = true
                            delayCounter = thisScrollText.pauseDuration / thisScrollTimer.interval
                        }
                        else if(thisText.x >= 0) {
                            thisText.x = 0
                            xStep = -1
                            interval = 40
                            pausing = true
                            delayCounter = thisScrollText.pauseDuration / thisScrollTimer.interval
                        }
                    }
                }
            }
        }
    }
}
