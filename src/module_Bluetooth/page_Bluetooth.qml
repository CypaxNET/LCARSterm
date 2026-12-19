/**
* @file page_Bluetooth.qml
*
* @brief GUI page of the Bluetooth speaker: switches Bluetooth on and off,
* pairs new devices, lists the paired devices, shows and remote controls the
* song the connected device plays. Pairings and connections of untrusted
* devices have to be accepted on this page (request overlay).
*
* Layout on a grid of 1600x900 (sx(), sy()), see the design of the page.
* @author Cypax
**/
pragma ComponentBehavior: Bound

import QtQuick

import LCARS 1.0
import GUI_Templates 1.0
import LCARSterm

Page { // pageBluetooth
    id: pageBluetooth

    caption: "Bluetooth"
    subheading: "Bluetooth speaker"

    colWidth: Math.round(pageBluetooth.width * 0.25)       // (400) left column
    rowHeight: Math.round(pageBluetooth.height * 0.033)     // (30) bars
    readonly property int buttonHeight: Math.round(pageBluetooth.height * 0.117)
    readonly property int buttonTextSize: Math.max(1, Math.round(pageBluetooth.buttonHeight * 0.35 * 1.3))

    function sx(v) { return Math.round(pageBluetooth.width * v / 1600) }
    function sy(v) { return Math.round(pageBluetooth.height * v / 900) }

    // "1:45"
    function minutesText(seconds) {
        var s = Math.max(0, seconds)
        return Math.floor(s / 60) + ":" + ((s % 60 < 10) ? "0" : "") + (s % 60)
    }

    // "Artist - Title" of the song the connected device plays
    function trackText() {
        if (Bluetooth.trackTitle === "") return ""
        return (Bluetooth.trackArtist !== "") ? Bluetooth.trackArtist + " - " + Bluetooth.trackTitle
                                              : Bluetooth.trackTitle
    }

    // the list of the paired devices is shown after a touch on "04 DEVICES"
    property bool devicesShown: false

    readonly property bool remoteControlEnabled: Bluetooth.powered && (Bluetooth.connectedName !== "")

    // color of an element of the remote control: grey while it cannot be used
    function controlColor(c, light) {
        if (pageBluetooth.remoteControlEnabled) return c
        return light ? Lcars.colorInactiveLight : Lcars.colorInactive
    }

    Connections {
        target: Bluetooth
        function onDevicesChanged() {
            deviceList.setItemCount(Bluetooth.deviceCount)
        }
        // a device starts to play: the music of the MPD would play along
        function onRemoveDeviceFailed() {
            SoundPlayer.play("/sounds/denybeep4.wav")
        }
        function onStreamStarted() {
            if (MPDClient.getStatusPlayState() === 2) {
                MPDClient.pause(true)
            }
        }
        // a pairing or connection has to be accepted: show this page
        function onRequestChanged() {
            if (Bluetooth.requestPending) {
                SoundPlayer.play("/sounds/computerbeep_75.wav")
                pageBluetooth.popupRequest()
            }
        }
    }

    Component.onCompleted: deviceList.setItemCount(Bluetooth.deviceCount)

    // button of the left column, caption at the bottom left
    component SideButton: LcarsBar {
        id: sideButton
        property string text: ""
        property color activeColorA: Lcars.colorLavenderLight
        property color activeColorB: Lcars.colorLavender
        signal activated()
        colorA: sideButton.enabled ? sideButton.activeColorA : Lcars.colorInactiveLight
        colorB: sideButton.enabled ? sideButton.activeColorB : Lcars.colorInactive
        Text {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: parent.height * 0.04
            anchors.left: parent.left
            anchors.leftMargin: parent.width * 0.04
            text: sideButton.text
            font.family: Lcars.fontFamily
            font.capitalization: Font.AllUppercase
            font.pixelSize: pageBluetooth.buttonTextSize
            color: Lcars.colorText
        }
        MouseArea {
            anchors.fill: parent
            onClicked: {
                SoundPlayer.play("/sounds/keyok2.wav")
                sideButton.activated()
            }
        }
    }

    // --- top bar ----------------------------------------------------------------

    Row {
        id: upperRow
        spacing: pageBluetooth.horzSpacing

        LcarsElbow {
            id: elbowTopLeft
            width: Math.round(pageBluetooth.colWidth * 1.3)
            height: Math.round(pageBluetooth.height * 0.1)
            bendRadius: elbowTopLeft.height * 0.4
            rowHeight: pageBluetooth.rowHeight
            colWidth: pageBluetooth.colWidth
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        LcarsBar {
            id: firstRowBar
            width: Math.round(pageBluetooth.width * 0.42)
            height: pageBluetooth.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight

            // page caption at the left end of this bar
            Rectangle {
                height: parent.height
                width: captionText.paintedWidth + pageBluetooth.horzSpacing
                color: Lcars.colorBackground
                BarText {
                    id: captionText
                    anchors.baseline: parent.bottom
                    text: pageBluetooth.caption
                    color: Lcars.colorSky
                }
            }
        }

        LcarsCap {
            id: rowTopEndcap
            width: pageBluetooth.width - x
            height: pageBluetooth.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
            orientation: 1
        }
    }

    // remaining time of the next running timer, at the right end of the top bar
    NextTimerDisplay {
        id: nextTimer
        height: pageBluetooth.rowHeight
        x: upperRow.x + rowTopEndcap.x + rowTopEndcap.width - width - height * 2
        y: upperRow.y
        onClicked: pageBluetooth.pageRequest("Timer")
    }

    // --- left column --------------------------------------------------------------

    Item {
        id: leftColumn
        width: pageBluetooth.colWidth
        y: elbowTopLeft.height + pageBluetooth.vertSpacing
        height: pageBluetooth.height - y

        LcarsBar {
            id: menuButton
            width: parent.width
            height: pageBluetooth.buttonHeight
            colorA: Lcars.colorYellowLight
            colorB: Lcars.colorYellow
            Text {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: parent.height * 0.04
                anchors.left: parent.left
                anchors.leftMargin: parent.width * 0.04
                text: "01 MENU"
                font.family: Lcars.fontFamily
                font.pixelSize: pageBluetooth.buttonTextSize
                color: Lcars.colorText
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    SoundPlayer.play("/sounds/keyok2.wav")
                    pageBluetooth.menuRequest()
                }
            }
        }

        // on/off; the segment at the right end is shown while Bluetooth is on
        SideButton {
            id: powerButton
            y: menuButton.y + menuButton.height + pageBluetooth.vertSpacing
            width: parent.width
            height: pageBluetooth.buttonHeight
            text: "02 BLUETOOTH"
            enabled: Bluetooth.available
            onActivated: Bluetooth.setPowered(!Bluetooth.powered)
            Rectangle {
                height: parent.height + 1
                width: Bluetooth.powered ? pageBluetooth.horzSpacing : parent.width * 0.1 + 1
                x: parent.width * 0.9
                color: Lcars.colorBackground
            }
        }

        SideButton {
            id: pairButton
            y: powerButton.y + powerButton.height + pageBluetooth.vertSpacing
            width: parent.width
            height: pageBluetooth.buttonHeight
            text: Bluetooth.pairing ? "03 STOP PAIRING" : "03 PAIR NEW DEVICE"
            activeColorA: Lcars.colorPurple
            activeColorB: Lcars.colorPurpleLight
            enabled: Bluetooth.available && Bluetooth.powered
            onActivated: {
                if (Bluetooth.pairing) {
                    Bluetooth.stopPairing()
                } else {
                    Bluetooth.startPairing()
                }
            }
        }

        LcarsBar {
            y: pairButton.y + pairButton.height + pageBluetooth.vertSpacing
            width: parent.width
            height: devicesButton.y - y - pageBluetooth.vertSpacing
            colorA: Lcars.colorInactiveLight
            colorB: Lcars.colorInactive
        }

        // the brace of the device list is attached to it (in the middle of the list)
        SideButton {
            id: devicesButton
            y: deviceList.y + deviceList.calculatedHeight / 2 - height / 2 - leftColumn.y
            width: parent.width
            height: pageBluetooth.buttonHeight
            text: "04 DEVICES"
            activeColorA: Lcars.colorVioletLight
            activeColorB: Lcars.colorViolet
            enabled: Bluetooth.available
            onActivated: pageBluetooth.devicesShown = !pageBluetooth.devicesShown
        }

        LcarsBar {
            y: devicesButton.y + devicesButton.height + pageBluetooth.vertSpacing
            width: parent.width
            height: leftColumn.height - y
            colorA: Lcars.colorInactiveLight
            colorB: Lcars.colorInactive
        }
    }

    // --- status, song, remote control -----------------------------------------------

    Item {
        id: statusArea
        x: elbowTopLeft.width + pageBluetooth.horzSpacing
        y: pageBluetooth.sy(70)
        width: pageBluetooth.width - x
        height: pageBluetooth.sy(45)

        BarText {
            anchors.baseline: parent.bottom
            capHeight: parent.height
            color: Lcars.colorBeige
            text: !Bluetooth.available ? "Bluetooth not available"
                : !Bluetooth.powered ? "Bluetooth is off"
                : (Bluetooth.connectedName !== "") ? "Connected with " + Bluetooth.connectedName
                : "No device connected"
        }
    }

    // name and visibility, top right
    Column {
        x: pageBluetooth.sx(1200)
        y: pageBluetooth.sy(62)
        spacing: pageBluetooth.sy(12)
        Item {
            width: 1
            height: pageBluetooth.sy(30)
            BarText {
                anchors.baseline: parent.bottom
                capHeight: parent.height
                color: Lcars.colorInactiveLight
                text: (Bluetooth.name !== "") ? "Name: " + Bluetooth.name : ""
            }
        }
        Item {
            width: 1
            height: pageBluetooth.sy(30)
            BarText {
                anchors.baseline: parent.bottom
                capHeight: parent.height
                color: Bluetooth.pairing ? Lcars.colorOrangeLight : Lcars.colorInactiveLight
                text: !Bluetooth.available ? ""
                    : Bluetooth.pairing ? "Visible: yes " + pageBluetooth.minutesText(Bluetooth.pairingSecondsLeft)
                    : "Visible: no"
            }
        }
    }

    // song of the connected device
    Item {
        x: statusArea.x
        y: pageBluetooth.sy(188)
        width: pageBluetooth.width - x - pageBluetooth.horzSpacing
        height: pageBluetooth.sy(55)
        BarText {
            anchors.baseline: parent.bottom
            width: parent.width
            capHeight: parent.height
            elide: Text.ElideRight
            font.capitalization: Font.MixedCase
            color: Lcars.colorSky
            text: pageBluetooth.remoteControlEnabled ? pageBluetooth.trackText() : ""
        }
    }

    // remote control, as the controls of the MPD client: PREV, STOP, PAUSE, PLAY, NEXT
    Item {
        id: controlsArea
        x: statusArea.x
        y: pageBluetooth.sy(265)
        width: pageBluetooth.sx(655)
        height: pageBluetooth.sy(175)

        LcarsBar {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: parent.height * 0.8
            radius: height * 0.5
            colorA: pageBluetooth.controlColor(Lcars.colorMauve, false)
            colorB: pageBluetooth.controlColor(Lcars.colorMauveLight, true)
        }

        Rectangle {
            id: innerEllipse
            width: parent.width * 0.6
            height: parent.height
            anchors.centerIn: parent
            radius: height * 0.5
            color: Lcars.colorBackground

            Row {
                id: innerRow
                anchors.fill: parent
                anchors.margins: pageBluetooth.horzSpacing
                spacing: pageBluetooth.horzSpacing
                readonly property real itemWidth: (width - spacing * 2) / 3

                Item {
                    width: innerRow.itemWidth
                    height: parent.height
                    LcarsPie {
                        width: parent.height
                        height: parent.height
                        colorA: pageBluetooth.controlColor(Lcars.colorPurpleLight, true)
                        colorB: pageBluetooth.controlColor(Lcars.colorPurple, false)
                        startAngle: 180 * 16
                        spanAngle: 180 * 16
                        rotation: 90
                    }
                    LcarsBar {
                        x: parent.width - width
                        width: parent.width - parent.height / 2 + 1
                        height: parent.height
                        colorA: pageBluetooth.controlColor(Lcars.colorPurpleLight, true)
                        colorB: pageBluetooth.controlColor(Lcars.colorPurple, false)
                    }
                    Text {
                        anchors.centerIn: parent
                        text: "STOP"
                        font.family: Lcars.fontFamily
                        font.pixelSize: pageBluetooth.buttonTextSize
                        color: Lcars.colorText
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: pageBluetooth.remoteControlEnabled
                        onClicked: {
                            SoundPlayer.play("/sounds/keyok2.wav")
                            Bluetooth.stop()
                        }
                    }
                }

                LcarsBar {
                    width: innerRow.itemWidth
                    height: parent.height
                    colorA: pageBluetooth.controlColor(Lcars.colorViolet, false)
                    colorB: pageBluetooth.controlColor(Lcars.colorVioletLight, true)
                    Text {
                        anchors.centerIn: parent
                        text: "PAUSE"
                        font.family: Lcars.fontFamily
                        font.pixelSize: pageBluetooth.buttonTextSize
                        color: Lcars.colorText
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: pageBluetooth.remoteControlEnabled
                        onClicked: {
                            SoundPlayer.play("/sounds/keyok2.wav")
                            Bluetooth.pause()
                        }
                    }
                }

                Item {
                    width: innerRow.itemWidth
                    height: parent.height
                    LcarsBar {
                        width: parent.width - parent.height * 0.5 + 1
                        height: parent.height
                        colorA: pageBluetooth.controlColor(Lcars.colorYellow, false)
                        colorB: pageBluetooth.controlColor(Lcars.colorYellowLight, true)
                    }
                    LcarsPie {
                        x: parent.width - parent.height
                        width: parent.height
                        height: parent.height
                        colorA: pageBluetooth.controlColor(Lcars.colorYellow, false)
                        colorB: pageBluetooth.controlColor(Lcars.colorYellowLight, true)
                        startAngle: 0 * 16
                        spanAngle: 180 * 16
                        rotation: 90
                    }
                    Text {
                        anchors.centerIn: parent
                        text: "PLAY"
                        font.family: Lcars.fontFamily
                        font.pixelSize: pageBluetooth.buttonTextSize
                        color: Lcars.colorText
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: pageBluetooth.remoteControlEnabled
                        onClicked: {
                            SoundPlayer.play("/sounds/keyok2.wav")
                            Bluetooth.play()
                        }
                    }
                }
            }
        }

        Item {
            width: parent.width * 0.2
            height: parent.height
            Text {
                anchors.centerIn: parent
                text: "PREV"
                font.family: Lcars.fontFamily
                font.pixelSize: pageBluetooth.buttonTextSize
                color: Lcars.colorText
            }
            MouseArea {
                anchors.fill: parent
                enabled: pageBluetooth.remoteControlEnabled
                onClicked: {
                    SoundPlayer.play("/sounds/207.wav")
                    Bluetooth.previous()
                }
            }
        }

        Item {
            x: parent.width - width
            width: parent.width * 0.2
            height: parent.height
            Text {
                anchors.centerIn: parent
                text: "NEXT"
                font.family: Lcars.fontFamily
                font.pixelSize: pageBluetooth.buttonTextSize
                color: Lcars.colorText
            }
            MouseArea {
                anchors.fill: parent
                enabled: pageBluetooth.remoteControlEnabled
                onClicked: {
                    SoundPlayer.play("/sounds/207.wav")
                    Bluetooth.next()
                }
            }
        }
    }

    // --- paired devices -----------------------------------------------------------------

    LcarsListBrace {
        id: listBrace
        visible: pageBluetooth.devicesShown
        x: pageBluetooth.colWidth + pageBluetooth.horzSpacing
        y: deviceList.y
        width: Math.round(pageBluetooth.colWidth * 0.28)
        height: deviceList.calculatedHeight
        relatedList: deviceList
        relatedButton: devicesButton
        bendRadiusFactor: 0.12
        horzSpacing: pageBluetooth.horzSpacing
        vertSpacing: pageBluetooth.vertSpacing
    }

    LcarsListElement {
        id: deviceList

        readonly property int availableHeight: pageBluetooth.height - y

        x: listBrace.x + listBrace.width + pageBluetooth.horzSpacing
        y: pageBluetooth.sy(480)
        width: pageBluetooth.sx(560)
        visible: pageBluetooth.devicesShown
        // also usable while Bluetooth is off: devices can be removed then too
        enabled: Bluetooth.available

        maxBtnCount: 4
        numberOfLeadingZeros: 3
        controlBtnHeight: pageBluetooth.sy(52)
        spacerHeight: pageBluetooth.sy(10)
        btnHeight: Math.floor((availableHeight - controlBtnHeight * 2 - spacerHeight * 2
                               - pageBluetooth.vertSpacing * (maxBtnCount + 1)) / maxBtnCount)
        horzSpacing: pageBluetooth.horzSpacing
        vertSpacing: pageBluetooth.vertSpacing
        controlButtonColor1: deviceList.enabled ? Lcars.colorViolet : Lcars.colorInactive
        controlButtonColor2: deviceList.enabled ? Lcars.colorVioletLight : Lcars.colorInactiveLight
        selectedColor1: Lcars.colorOrange
        selectedColor2: Lcars.colorOrangeLight

        onDrawCaption: (index) => deviceList.setCaption(index, Bluetooth.deviceName(index))
        onItemClicked: (index) => SoundPlayer.play("/sounds/keyok2.wav")
    }

    // options of the selected device: brace, its address, "REMOVE THIS DEVICE"
    Row {
        id: deviceOptions
        visible: pageBluetooth.devicesShown && deviceList.enabled && (deviceList.selectedItemIndex >= 0) && (deviceList.selectedItem !== null)
        x: deviceList.x + deviceList.width + pageBluetooth.horzSpacing
        width: pageBluetooth.width - x
        height: deviceList.btnHeight * 2 + pageBluetooth.vertSpacing
        // centered on the selected device
        y: (deviceList.selectedItem === null) ? 0
           : deviceList.selectedItem.mapToItem(pageBluetooth, 0, 0).y + deviceList.btnHeight / 2 - height / 2
        spacing: pageBluetooth.horzSpacing

        Item {
            height: parent.height
            width: listBrace.width

            LcarsBrace {
                id: optionsBrace
                height: parent.height
                width: parent.width
                barHeight: 0
                bendRadius: 8
                spacing: deviceList.btnHeight / 2.0 + pageBluetooth.vertSpacing
                barWidth: width * 0.3
                bRight: false
                colorA: Lcars.colorLavender
                colorB: Lcars.colorLavenderLight
                capColorA: Lcars.colorLavender
                capColorB: Lcars.colorLavenderLight
                // connection from the selected device to the brace
                LcarsBar {
                    x: -pageBluetooth.horzSpacing * 2
                    anchors.verticalCenter: parent.verticalCenter
                    height: deviceList.btnHeight
                    width: optionsBrace.barWidth + pageBluetooth.horzSpacing * 2
                    colorA: deviceList.selectedColor2
                    colorB: deviceList.selectedColor1
                }
            }
        }

        Column {
            width: parent.width - listBrace.width - parent.spacing
            spacing: pageBluetooth.vertSpacing

            LcarsBar {
                width: parent.width
                height: deviceList.btnHeight
                colorA: Lcars.colorLavenderLight
                colorB: Lcars.colorLavender
                Text {
                    anchors.fill: parent
                    anchors.leftMargin: parent.width * 0.06
                    verticalAlignment: Text.AlignVCenter
                    text: "ID: " + Bluetooth.deviceAddress(deviceList.selectedItemIndex)
                    font.capitalization: Font.AllUppercase
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, (height * 0.55 * 1.3))
                    color: Lcars.colorText
                }
            }

            LcarsBar {
                width: parent.width
                height: deviceList.btnHeight
                // BlueZ removes devices only while the adapter is switched on
                colorA: Bluetooth.powered ? Lcars.colorPurple : Lcars.colorInactive
                colorB: Bluetooth.powered ? Lcars.colorPurpleLight : Lcars.colorInactiveLight
                Text {
                    anchors.fill: parent
                    anchors.leftMargin: parent.width * 0.06
                    verticalAlignment: Text.AlignVCenter
                    text: "Remove this device"
                    font.capitalization: Font.AllUppercase
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, (height * 0.55 * 1.3))
                    color: Lcars.colorText
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: Bluetooth.powered
                    onClicked: {
                        SoundPlayer.play("/sounds/computerbeep_41.wav")
                        Bluetooth.removeDevice(deviceList.selectedItemIndex)
                        deviceList.selectedItemIndex = -1
                    }
                }
            }
        }
    }

    // --- request: pairing or connection to be accepted ----------------------------------

    Rectangle {
        id: requestOverlay
        anchors.fill: parent
        color: Lcars.colorBackground
        visible: Bluetooth.requestPending

        // the page below must not get the touches
        MouseArea { anchors.fill: parent }

        Item {
            id: requestFrame
            x: pageBluetooth.sx(240)
            y: pageBluetooth.sy(230)
            width: pageBluetooth.sx(1115)
            height: pageBluetooth.sy(425)

            readonly property int barHeight: pageBluetooth.sy(30)
            readonly property int elbowWidth: pageBluetooth.sx(520)
            readonly property int elbowHeight: pageBluetooth.sy(95)

            LcarsElbow {
                id: requestElbowTop
                width: requestFrame.elbowWidth
                height: requestFrame.elbowHeight
                bendRadius: requestElbowTop.height * 0.4
                rowHeight: requestFrame.barHeight
                colWidth: pageBluetooth.sx(400)
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
            }

            // bottom elbow: the top one upside down
            LcarsElbow {
                y: requestFrame.height - height
                width: requestFrame.elbowWidth
                height: requestFrame.elbowHeight
                bendRadius: height * 0.4
                rowHeight: requestFrame.barHeight
                colWidth: pageBluetooth.sx(400)
                colorA: Lcars.colorInactiveLight
                colorB: Lcars.colorInactive
                transform: Scale { origin.y: requestFrame.elbowHeight / 2; yScale: -1 }
            }

            // top bar with the title, bottom bar
            Row {
                id: requestTopRow
                x: requestFrame.elbowWidth + pageBluetooth.horzSpacing
                spacing: pageBluetooth.horzSpacing
                LcarsBar {
                    width: pageBluetooth.sx(85)
                    height: requestFrame.barHeight
                    colorA: Lcars.colorInactive
                    colorB: Lcars.colorInactiveLight
                }
                Item {
                    width: requestTitle.paintedWidth
                    height: requestFrame.barHeight
                    BarText {
                        id: requestTitle
                        anchors.baseline: parent.bottom
                        text: Bluetooth.requestIsPairing ? "Pairing request" : "Connection request"
                        color: Lcars.colorSky
                    }
                }
                LcarsBar {
                    width: pageBluetooth.sx(120)
                    height: requestFrame.barHeight
                    colorA: Lcars.colorInactive
                    colorB: Lcars.colorInactiveLight
                }
                LcarsCap {
                    width: Math.max(1, requestFrame.width - requestTopRow.x - x)
                    height: requestFrame.barHeight
                    colorA: Lcars.colorInactive
                    colorB: Lcars.colorInactiveLight
                    orientation: 1
                }
            }
            Row {
                id: requestBottomRow
                x: requestFrame.elbowWidth + pageBluetooth.horzSpacing
                y: requestFrame.height - requestFrame.barHeight
                spacing: pageBluetooth.horzSpacing
                LcarsBar {
                    width: pageBluetooth.sx(450)
                    height: requestFrame.barHeight
                    colorA: Lcars.colorInactive
                    colorB: Lcars.colorInactiveLight
                }
                LcarsCap {
                    width: Math.max(1, requestFrame.width - requestBottomRow.x - x)
                    height: requestFrame.barHeight
                    colorA: Lcars.colorInactive
                    colorB: Lcars.colorInactiveLight
                    orientation: 1
                }
            }

            SideButton {
                id: acceptButton
                y: requestFrame.elbowHeight + pageBluetooth.vertSpacing
                width: pageBluetooth.sx(400)
                height: (requestFrame.height - requestFrame.elbowHeight * 2 - pageBluetooth.vertSpacing * 3) / 2
                text: "01 ACCEPT"
                onActivated: Bluetooth.acceptRequest()
            }
            SideButton {
                y: acceptButton.y + acceptButton.height + pageBluetooth.vertSpacing
                width: acceptButton.width
                height: acceptButton.height
                text: "02 DENY"
                activeColorA: Lcars.colorPurple
                activeColorB: Lcars.colorPurpleLight
                onActivated: Bluetooth.rejectRequest()
            }

            // device, code, hint
            Item {
                x: pageBluetooth.sx(525)
                y: pageBluetooth.sy(80)
                width: requestFrame.width - x - pageBluetooth.horzSpacing
                height: pageBluetooth.sy(55)
                BarText {
                    anchors.baseline: parent.bottom
                    capHeight: pageBluetooth.sy(35)
                    color: Lcars.colorBeige
                    text: "Device"
                }
                BarText {
                    x: pageBluetooth.sx(205)
                    width: parent.width - x
                    anchors.baseline: parent.bottom
                    capHeight: parent.height
                    elide: Text.ElideRight
                    color: Lcars.colorLavender
                    text: Bluetooth.requestDevice
                }
            }
            Item {
                visible: Bluetooth.requestCode !== ""
                x: pageBluetooth.sx(525)
                y: pageBluetooth.sy(195)
                width: requestFrame.width - x
                height: pageBluetooth.sy(75)
                BarText {
                    anchors.baseline: parent.bottom
                    capHeight: pageBluetooth.sy(35)
                    color: Lcars.colorBeige
                    text: "Code"
                }
                BarText {
                    x: pageBluetooth.sx(210)
                    anchors.baseline: parent.bottom
                    capHeight: parent.height
                    color: Lcars.colorOrange
                    text: Bluetooth.requestCode
                }
            }
            Item {
                visible: Bluetooth.requestCode !== ""
                x: pageBluetooth.sx(525)
                y: pageBluetooth.sy(305)
                width: requestFrame.width - x
                height: pageBluetooth.sy(28)
                BarText {
                    anchors.baseline: parent.bottom
                    capHeight: parent.height
                    color: Lcars.colorInactiveLight
                    text: "Same code on the device?"
                }
            }
        }
    }
}
