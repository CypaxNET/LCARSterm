/**
* @file lcars_ConfirmButton.qml
*
* @brief LCARS button which needs to be pressed twice within a configurable time span.
* @author Cypax
**/

import QtQuick 2.4

LcarsBar {
    id: thisConfirmButton

    property string buttonCaption: ""
    property string confirmCaption: ""
    property color buttonColor1: Lcars.colorYellowLight
    property color buttonColor2: Lcars.colorYellow
    property color confirmColor1: Lcars.colorRed
    property color confirmColor2: Lcars.colorBloodorange

    property int maxDuration: 1000
    property alias text: thisConfirmButtonCaption
    property alias timer: shutdownTimeoutTimer
    property real fontSizeFactor: 0.3

    signal buttonPressed
    signal confirmed

    states: [
        State {
            name: "inactive"    // waiting for button press
            PropertyChanges { thisConfirmButton.colorA: thisConfirmButton.buttonColor1 }
            PropertyChanges { thisConfirmButton.colorB: thisConfirmButton.buttonColor2 }
            PropertyChanges { thisConfirmButtonCaption.text: thisConfirmButton.buttonCaption }
            PropertyChanges { thisConfirmButtonCaption.color: Lcars.colorText }
            PropertyChanges { shutdownTimeoutTimer.running: false }
        },
        State {
            name: "wait_confirm"    // waiting for confirm button press
            PropertyChanges { thisConfirmButton.colorB: thisConfirmButton.confirmColor1 }
            PropertyChanges { thisConfirmButton.colorA: thisConfirmButton.confirmColor2 }
            PropertyChanges { thisConfirmButtonCaption.text: thisConfirmButton.confirmCaption }
            PropertyChanges { thisConfirmButtonCaption.color: Lcars.colorWhite }
            PropertyChanges { shutdownTimeoutTimer.duration: 0 }
            PropertyChanges { shutdownTimeoutTimer.running: true }
        }
    ]

    state: "inactive"

    Timer {
        id: shutdownTimeoutTimer
        interval: 100
        running: false
        triggeredOnStart: false
        repeat: true
        property int duration: 0

        onTriggered: {
            duration += 100
            if (duration >= thisConfirmButton.maxDuration)
            {
                thisConfirmButton.state = "inactive"
                Lcars.playSound("/sounds/computerbeep_3.wav")
            }
        }
    }
    Text {
        id: thisConfirmButtonCaption
        anchors.bottom: parent.bottom
        anchors.bottomMargin: parent.height * 0.04
        anchors.right: parent.right
        anchors.rightMargin: parent.width * 0.04
        text: ""
        font.family: Lcars.fontFamily
        font.capitalization: Font.AllUppercase
        //font.pointSize: Math.max(1, (parent.height * thisConfirmButton.fontSizeFactor))
        font.pixelSize: Math.max(1, (parent.height * thisConfirmButton.fontSizeFactor * 1.3))
        color: Lcars.colorText
    }

    Rectangle {
        y: parent.height - height
        width: parent.width / thisConfirmButton.maxDuration * (thisConfirmButton.maxDuration - shutdownTimeoutTimer.duration)
        anchors.horizontalCenter: parent.horizontalCenter
        height: 4
        color: Lcars.colorLavenderLight
        visible: shutdownTimeoutTimer.running
    }

    Rectangle {
        y: 0
        width: parent.width / thisConfirmButton.maxDuration * (thisConfirmButton.maxDuration - shutdownTimeoutTimer.duration)
        anchors.horizontalCenter: parent.horizontalCenter
        height: 4
        color: Lcars.colorLavenderLight
        visible: shutdownTimeoutTimer.running
    }

    MouseArea {
        anchors.fill: parent
        onClicked: {
            if (thisConfirmButton.state == "inactive") {
                thisConfirmButton.buttonPressed()
                thisConfirmButton.state = "wait_confirm"
                Lcars.playSound("/sounds/keyok2.wav")
            }
            else {
                thisConfirmButton.confirmed()
                thisConfirmButton.state = "inactive"
                Lcars.playSound("/sounds/endcredits.wav")
            }
        }
    }
}
