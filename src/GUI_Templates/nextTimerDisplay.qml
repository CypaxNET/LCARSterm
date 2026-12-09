/**
* @file nextTimerDisplay.qml
*
* @brief Remaining time of the next running kitchen timer, for the top bar of
* a page (black box with yellow text, like the page captions). Invisible if no
* timer is running.
*
* The capital letters and digits are as high as the bar (BarText). Each digit
* has the same width, so the text does not change its width while counting.
* @author Cypax
**/
pragma ComponentBehavior: Bound

import QtQuick
import LCARS 1.0
import LCARSterm

Rectangle {
    id: nextTimerDisplay

    readonly property int remaining: KitchenTimers.nextRunningRemaining

    // touched: the page should show the next timer
    signal clicked()

    visible: remaining >= 0
    width: content.width + height * 0.6
    color: Lcars.colorBackground

    function two(v) { return (v < 10 ? "0" : "") + v }
    readonly property int shownSeconds: Math.max(0, remaining)
    readonly property string timeText: two(Math.floor(shownSeconds / 3600)) + ":"
                                       + two(Math.floor((shownSeconds % 3600) / 60)) + ":"
                                       + two(shownSeconds % 60)

    FontMetrics {
        id: digitMetrics
        font.family: caption.font.family
        font.pixelSize: caption.font.pixelSize
    }
    // The function advanceWidth() is no binding dependency: without reading
    // the font size here, the widths would be calculated only once, with the
    // initial font size of 1 px, and never again.
    // the widest digit: width of every digit position
    readonly property real digitWidth: {
        var unusedSize = digitMetrics.font.pixelSize
        var widest = 0
        for (var d = 0; d <= 9; d++) {
            widest = Math.max(widest, digitMetrics.advanceWidth("" + d))
        }
        return widest
    }
    readonly property real colonWidth: {
        var unusedSize = digitMetrics.font.pixelSize
        return digitMetrics.advanceWidth(":")
    }

    Row {
        id: content
        anchors.horizontalCenter: parent.horizontalCenter
        height: parent.height
        spacing: parent.height * 0.25

        BarText {
            id: caption
            anchors.baseline: parent.bottom
            text: "TIMER"
            color: Lcars.colorYellow
        }

        Row {
            height: parent.height
            Repeater {
                model: 8 // "hh:mm:ss"
                delegate: Item {
                    id: charCell
                    required property int index
                    readonly property string character: nextTimerDisplay.timeText.charAt(index)
                    height: parent.height
                    width: (character === ":") ? nextTimerDisplay.colonWidth : nextTimerDisplay.digitWidth
                    BarText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.baseline: parent.bottom
                        text: charCell.character
                        color: Lcars.colorYellow
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: {
            SoundPlayer.play("/sounds/keyok2.wav")
            nextTimerDisplay.clicked()
        }
    }
}
