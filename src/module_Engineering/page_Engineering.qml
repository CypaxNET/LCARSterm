/**
* @file page_Engineering.qml
*
* @brief GUI page with the state of the computer (temperature, CPU load,
* memory, file system, uptime, network traffic) and of the subsystems of the
* application (network, MPD, calendar, weather, movies, Bluetooth, software).
*
* The layout is drawn on a grid of 1600 x 900 units, scaled to the page size
* (sx(), sy()).
* @author Cypax
**/
pragma ComponentBehavior: Bound

import QtQuick

import LCARS 1.0
import GUI_Templates 1.0
import LCARSterm

Page { // pageEngineering
    id: pageEngineering

    caption: "System"
    subheading: "System status"

    colWidth: sx(320)
    readonly property int buttonHeight: Math.round(pageEngineering.height * 0.12)

    // layout units: 1600 x 900 grid scaled to the page
    function sx(v) { return Math.round(v * pageEngineering.width / 1600) }
    function sy(v) { return Math.round(v * pageEngineering.height / 900) }

    // ------------------------------------------------------------- formatting
    function two(v) { return (v < 10 ? "0" : "") + v }
    function rateText(bytesPerSecond) {
        if (bytesPerSecond >= 1024 * 1024) return (bytesPerSecond / 1024 / 1024).toFixed(1) + " MB/S"
        if (bytesPerSecond >= 1024) return Math.round(bytesPerSecond / 1024) + " KB/S"
        return Math.round(bytesPerSecond) + " B/S"
    }
    function uptimeText(seconds) {
        var s = Math.floor(seconds)
        var days = Math.floor(s / 86400)
        return two(days) + "D " + two(Math.floor((s % 86400) / 3600)) + ":"
               + two(Math.floor((s % 3600) / 60)) + ":" + two(s % 60)
    }
    function maxOf(list) {
        var m = 0
        for (var i = 0; i < list.length; i++) m = Math.max(m, list[i])
        return m
    }

    // -------------------------------------------------- state of the subsystems
    property bool mpdConnected: false
    property int mpdPlayState: 0
    property string weatherState: "WAITING"
    property string weatherDetail: "NO DATA YET"

    Timer {
        interval: SystemStatus.pollInterval
        running: pageEngineering.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            pageEngineering.mpdConnected = MPDClient.getStatusConnected()
            pageEngineering.mpdPlayState = MPDClient.getStatusPlayState()
        }
    }

    Connections {
        target: WeatherReport
        function onWeatherUpdated() {
            pageEngineering.weatherState = "ONLINE"
            pageEngineering.weatherDetail = "LAST UPDATE " + Qt.formatTime(new Date(), "hh:mm")
        }
        function onWeatherFailed() {
            pageEngineering.weatherState = "OFFLINE"
            pageEngineering.weatherDetail = "UPDATE FAILED " + Qt.formatTime(new Date(), "hh:mm")
        }
    }

    // ------------------------------------------- subsystems appear one by one
    // Each time the page is shown, the subsystem rows appear one after the
    // other (as the buttons of the main menu); until then the footer of the
    // frame follows directly below "SUBSYSTEMS".
    property int shownSubsystems: 0
    readonly property int subsystemCount: Bluetooth.supported ? 7 : 6

    onVisibleChanged: {
        if (pageEngineering.visible) {
            pageEngineering.shownSubsystems = 0
            subsystemTimer.interval = 400   // short pause before the first row
            subsystemTimer.restart()
        } else {
            subsystemTimer.stop()
        }
    }

    Timer {
        id: subsystemTimer
        repeat: true
        onTriggered: {
            subsystemTimer.interval = 120
            pageEngineering.shownSubsystems++
            // a beep per row (as in the intro of the main menu), another one at the end
            if (pageEngineering.shownSubsystems >= pageEngineering.subsystemCount) {
                SoundPlayer.play("/sounds/203.wav")
                subsystemTimer.stop()
            } else {
                SoundPlayer.play("/sounds/214_1.wav")
            }
        }
    }

    // ------------------------------------------------------------ components

    // button of the left column
    component SideButton: LcarsBar {
        id: sideButton
        property string text: ""
        signal activated()
        colorA: sideButton.enabled ? Lcars.colorLavender : Lcars.colorInactive
        colorB: sideButton.enabled ? Lcars.colorLavenderLight : Lcars.colorInactiveLight
        Text {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: parent.height * 0.04
            anchors.right: parent.right
            anchors.rightMargin: parent.width * 0.04
            text: sideButton.text
            font.family: Lcars.fontFamily
            font.capitalization: Font.AllUppercase
            font.pixelSize: Math.max(1, (parent.height * 0.35 * 1.3))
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

    // orange header bar with a title in a black box
    component SectionHeader: LcarsBar {
        id: sectionHeader
        property string title: ""
        property real textOffset: height * 1.3
        topLeftRadius: height / 2
        bottomLeftRadius: height / 2
        colorA: Lcars.colorOrange
        colorB: Lcars.colorOrangeLight
        Rectangle {
            x: sectionHeader.textOffset
            height: parent.height
            width: headerText.paintedWidth + sectionHeader.height * 0.4
            color: Lcars.colorBackground
            BarText {
                id: headerText
                x: sectionHeader.height * 0.2
                anchors.baseline: parent.bottom
                text: sectionHeader.title
                color: Lcars.colorOrangeLight
            }
        }
    }

    // caption (orange) and value (right, lavender) of a gauge
    component ValueLine: Item {
        id: valueLine
        property string label: ""
        property string value: ""
        // capital letters as high as the item (no access to the page from an inline component)
        readonly property real capHeight: height
        BarText {
            anchors.baseline: parent.bottom
            capHeight: valueLine.capHeight
            text: valueLine.label
            color: Lcars.colorOrangeLight
        }
        BarText {
            anchors.right: parent.right
            anchors.baseline: parent.bottom
            capHeight: valueLine.capHeight
            text: valueLine.value
            color: Lcars.colorLavenderLight
        }
    }

    // bar with black stripes (as the seek bar of the MPD client), filled up to fraction
    component StripedGauge: Item {
        id: gauge
        property real fraction: 0
        property color fillA: Lcars.colorLavender
        property color fillB: Lcars.colorLavenderLight
        property color backA: Lcars.colorViolet
        property color backB: Lcars.colorVioletLight
        LcarsBar {
            anchors.fill: parent
            colorA: gauge.backA
            colorB: gauge.backB
        }
        LcarsBar {
            width: parent.width * Math.max(0, Math.min(1, gauge.fraction))
            height: parent.height
            colorA: gauge.fillA
            colorB: gauge.fillB
        }
        Row {
            id: stripes
            anchors.fill: parent
            readonly property int count: 41
            readonly property real stripeWidth: Math.max(2, Math.round(height * 4 / 34))
            readonly property real itemWidth: (width - stripeWidth * count) / count
            readonly property real hChange: (itemWidth - 1) / 40
            Repeater {
                model: stripes.count
                delegate: Item {
                    required property int index
                    height: stripes.height
                    width: stripes.stripeWidth + stripes.itemWidth + (index - 20) * stripes.hChange
                    Rectangle {
                        anchors.right: parent.right
                        width: stripes.stripeWidth
                        height: parent.height
                        color: Lcars.colorBackground
                    }
                }
            }
        }
    }

    // one subsystem: status field, separator, name and detail
    component SubsystemRow: Item {
        id: subsystem
        property string name: ""
        property string state: ""
        property string detail: ""
        property bool ok: true
        property bool neutral: false
        // layout unit: the row is 56 units high
        readonly property real u: height / 56
        readonly property real rowHeight: height - 8 * u
        readonly property color colorA: subsystem.neutral ? Lcars.colorInactive : (subsystem.ok ? Lcars.colorLavender : Lcars.colorRed)
        readonly property color colorB: subsystem.neutral ? Lcars.colorInactiveLight : (subsystem.ok ? Lcars.colorLavenderLight : Lcars.colorRedLight)
        // narrow bar, name and detail, status field rounded at the right
        LcarsBar {
            id: marker
            width: 10 * subsystem.u
            height: subsystem.rowHeight
            colorA: subsystem.ok || subsystem.neutral ? Lcars.colorLavender : Lcars.colorRed
            colorB: subsystem.ok || subsystem.neutral ? Lcars.colorLavenderLight : Lcars.colorRedLight
        }
        BarText {
            x: marker.width + 16 * subsystem.u
            anchors.baseline: parent.top
            anchors.baselineOffset: 22 * subsystem.u
            capHeight: 20 * subsystem.u
            text: subsystem.name
            color: Lcars.colorOrangeLight
        }
        BarText {
            x: marker.width + 16 * subsystem.u
            anchors.baseline: parent.top
            anchors.baselineOffset: subsystem.rowHeight - 4 * subsystem.u
            capHeight: 14 * subsystem.u
            text: subsystem.detail
            color: Lcars.colorLavenderLight
        }
        LcarsBar {
            anchors.right: parent.right
            width: 150 * subsystem.u
            height: subsystem.rowHeight
            topRightRadius: height / 2
            bottomRightRadius: height / 2
            colorA: subsystem.colorA
            colorB: subsystem.colorB
            BarText {
                x: 12 * subsystem.u
                anchors.baseline: parent.bottom
                anchors.baselineOffset: -10 * subsystem.u
                capHeight: 20 * subsystem.u
                text: subsystem.state
                color: Lcars.colorText
            }
        }
    }

    // ----------------------------------------------------------- page frame

    Row {
        id: upperRow
        spacing: pageEngineering.horzSpacing

        LcarsElbow {
            id: elbowTopLeft
            width: pageEngineering.colWidth * 1.3
            height: pageEngineering.height * 0.1
            bendRadius: elbowTopLeft.height * 0.4
            rowHeight: pageEngineering.rowHeight
            colWidth: pageEngineering.colWidth
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        LcarsBar {
            id: firstRowBar
            width: pageEngineering.sx(982) - x  // the subsystems elbow follows
            height: pageEngineering.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight

            // page caption at the left end of this bar
            Rectangle {
                height: parent.height
                width: captionText.paintedWidth + pageEngineering.horzSpacing
                color: Lcars.colorBackground
                BarText {
                    id: captionText
                    anchors.baseline: parent.bottom
                    text: pageEngineering.caption
                    color: Lcars.colorSky
                }
            }
        }
    }

    // remaining time of the next running timer, at the right end of the top bar
    NextTimerDisplay {
        height: pageEngineering.rowHeight
        x: pageEngineering.width - width - height * 2
        y: upperRow.y
        onClicked: pageEngineering.pageRequest("Timer")
    }

    Column {
        id: buttonColumn
        width: pageEngineering.colWidth
        y: elbowTopLeft.height + pageEngineering.vertSpacing
        spacing: pageEngineering.vertSpacing

        LcarsBar {
            width: parent.width
            height: pageEngineering.buttonHeight
            colorA: Lcars.colorYellowLight
            colorB: Lcars.colorYellow
            Text {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: parent.height * 0.04
                anchors.right: parent.right
                anchors.rightMargin: parent.width * 0.04
                text: "01 MENU"
                font.family: Lcars.fontFamily
                font.capitalization: Font.AllUppercase
                font.pixelSize: Math.max(1, (parent.height * 0.35 * 1.3))
                color: Lcars.colorText
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    SoundPlayer.play("/sounds/keyok2.wav")
                    pageEngineering.menuRequest()
                }
            }
        }

        // jumps to the other pages (jumpToPages, see main.qml)
        Repeater {
            id: jumpButtons
            model: 5
            delegate: SideButton {
                required property int index
                width: buttonColumn.width
                height: pageEngineering.buttonHeight
                text: (pageEngineering.jumpCaption(index) !== "") ? (pageEngineering.two(index + 2) + " " + pageEngineering.jumpCaption(index)) : ""
                enabled: pageEngineering.jumpCaption(index) !== ""
                onActivated: pageEngineering.pageRequest(pageEngineering.jumpToPages.split("|")[index])
            }
        }

        // rest of the column down to the bottom of the page
        LcarsBar {
            width: parent.width
            height: Math.max(0, pageEngineering.height - buttonColumn.y - (pageEngineering.buttonHeight + pageEngineering.vertSpacing) * 6)
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }
    }

    // ------------------------------------------------------------ SYSTEM (left)
    Item {
        id: systemArea
        x: pageEngineering.sx(368)
        y: pageEngineering.rowHeight + pageEngineering.sy(12)
        width: pageEngineering.sx(600)
        height: pageEngineering.height - y

        Column {
            id: systemColumn
            width: parent.width
            spacing: pageEngineering.sy(10)

            // CPU temperature (not available on every system, then hidden)
            ValueLine {
                visible: SystemStatus.temperatureAvailable
                width: parent.width
                height: pageEngineering.sy(30)
                label: "CPU temperature"
                value: SystemStatus.temperatureAvailable ? (SystemStatus.temperature.toFixed(1) + " °C") : "N/A"
            }
            StripedGauge {
                visible: SystemStatus.temperatureAvailable
                width: parent.width
                height: pageEngineering.sy(34)
                fraction: SystemStatus.temperatureAvailable ? SystemStatus.temperature / 100 : 0
                // beige (value ok) up to 60 °C, then orange, from 75 °C red
                fillA: (SystemStatus.temperature >= 75) ? Lcars.colorRed : ((SystemStatus.temperature >= 60) ? Lcars.colorOrange : Lcars.colorBeige)
                fillB: (SystemStatus.temperature >= 75) ? Lcars.colorRedLight : ((SystemStatus.temperature >= 60) ? Lcars.colorOrangeLight : Lcars.colorBeige)
                backA: Lcars.colorMauve
                backB: Lcars.colorMauveLight
            }

            // temperature of the last minutes
            Item {
                visible: SystemStatus.temperatureAvailable
                width: parent.width
                height: pageEngineering.sy(42)
                BarText {
                    id: historyCaption
                    anchors.baseline: parent.bottom
                    anchors.baselineOffset: -pageEngineering.sy(14)
                    capHeight: pageEngineering.sy(22)
                    text: SystemStatus.historyMinutes + " min"
                    color: Lcars.colorMauve
                }
                Row {
                    id: temperatureHistory
                    x: historyCaption.paintedWidth + pageEngineering.sx(20)
                    width: parent.width - x
                    height: parent.height
                    readonly property real barWidth: width / 60
                    Repeater {
                        // fixed number of delegates: with the list as model the Repeater would
                        // destroy and re-create all bars on every update
                        model: 60
                        delegate: Item {
                            id: tempBar
                            required property int index
                            readonly property real modelData: SystemStatus.temperatureHistory[index] ?? 0
                            visible: index < SystemStatus.temperatureHistory.length
                            width: temperatureHistory.barWidth
                            height: temperatureHistory.height
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width - Math.max(1, pageEngineering.sx(2))
                                // 30 °C .. 80 °C
                                height: parent.height * Math.max(0.05, Math.min(1, (tempBar.modelData - 30) / 50))
                                color: (tempBar.modelData >= 75) ? Lcars.colorRedLight : ((tempBar.modelData >= 60) ? Lcars.colorOrangeLight : Lcars.colorBeige)
                            }
                        }
                    }
                }
            }

            // CPU load: a row per core (up to 4), otherwise a column per core
            ValueLine {
                width: parent.width
                height: pageEngineering.sy(30)
                label: "CPU load"
                value: (SystemStatus.coreLoads.length > 4) ? (SystemStatus.coreLoads.length + " cores") : ""
            }
            Item {
                id: cpuLoadArea
                width: parent.width
                height: pageEngineering.sy(144)
                readonly property bool columns: SystemStatus.coreLoads.length > 4

                Column {
                    visible: !cpuLoadArea.columns
                    width: parent.width
                    Repeater {
                        // only the number of cores as model: the bars are created once
                        model: cpuLoadArea.columns ? 0 : SystemStatus.coreLoads.length
                        delegate: Item {
                            id: coreRow
                            required property int index
                            readonly property real modelData: SystemStatus.coreLoads[index] ?? 0
                            width: cpuLoadArea.width
                            height: pageEngineering.sy(36)
                            BarText {
                                anchors.baseline: parent.top
                                anchors.baselineOffset: pageEngineering.sy(26)
                                capHeight: pageEngineering.sy(24)
                                text: "Core " + (coreRow.index + 1)
                                color: Lcars.colorMauve
                            }
                            LcarsBar {
                                id: coreBack
                                x: pageEngineering.sx(110)
                                y: pageEngineering.sy(3)
                                width: parent.width - x - pageEngineering.sx(80)
                                height: pageEngineering.sy(24)
                                colorA: Lcars.colorViolet
                                colorB: Lcars.colorVioletLight
                                LcarsBar {
                                    width: parent.width * coreRow.modelData / 100
                                    height: parent.height
                                    colorA: Lcars.colorBeige
                                    colorB: Lcars.colorBeige
                                }
                            }
                            BarText {
                                anchors.right: parent.right
                                anchors.baseline: parent.top
                                anchors.baselineOffset: pageEngineering.sy(26)
                                capHeight: pageEngineering.sy(24)
                                text: coreRow.modelData + " %"
                                color: Lcars.colorLavenderLight
                            }
                        }
                    }
                }

                Row {
                    id: coreColumns
                    visible: cpuLoadArea.columns
                    anchors.fill: parent
                    spacing: Math.max(1, pageEngineering.sx(4))
                    readonly property real columnWidth: (width - spacing * (SystemStatus.coreLoads.length - 1)) / Math.max(1, SystemStatus.coreLoads.length)
                    Repeater {
                        model: cpuLoadArea.columns ? SystemStatus.coreLoads.length : 0
                        delegate: LcarsBar {
                            id: coreColumn
                            required property int index
                            readonly property real modelData: SystemStatus.coreLoads[index] ?? 0
                            width: coreColumns.columnWidth
                            height: coreColumns.height
                            colorA: Lcars.colorViolet
                            colorB: Lcars.colorVioletLight
                            LcarsBar {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: parent.height * coreColumn.modelData / 100
                                colorA: Lcars.colorBeige
                                colorB: Lcars.colorBeige
                            }
                        }
                    }
                }
            }

            ValueLine {
                width: parent.width
                height: pageEngineering.sy(30)
                label: "Memory"
                value: Math.round(SystemStatus.memoryUsed / 1048576) + " / " + Math.round(SystemStatus.memoryTotal / 1048576) + " MB"
            }
            StripedGauge {
                width: parent.width
                height: pageEngineering.sy(34)
                fraction: (SystemStatus.memoryTotal > 0) ? SystemStatus.memoryUsed / SystemStatus.memoryTotal : 0
                fillA: Lcars.colorBeige
                fillB: Lcars.colorBeige
            }

            ValueLine {
                width: parent.width
                height: pageEngineering.sy(30)
                label: "File system"
                value: (SystemStatus.diskUsed / 1073741824).toFixed(1) + " / " + (SystemStatus.diskTotal / 1073741824).toFixed(1) + " GB"
            }
            StripedGauge {
                width: parent.width
                height: pageEngineering.sy(34)
                fraction: (SystemStatus.diskTotal > 0) ? SystemStatus.diskUsed / SystemStatus.diskTotal : 0
                fillA: Lcars.colorBeige
                fillB: Lcars.colorBeige
            }

            Item { width: 1; height: pageEngineering.sy(8) }
            ValueLine {
                width: parent.width
                height: pageEngineering.sy(30)
                label: "Uptime"
                value: pageEngineering.uptimeText(SystemStatus.uptimeSeconds)
            }
        }
    }

    // ------------------------------------------------------- SUBSYSTEMS (right)
    Item {
        id: subsystemsArea
        x: pageEngineering.sx(990)
        y: 0
        width: pageEngineering.width - x    // up to the right edge
        height: pageEngineering.height - y
        readonly property real innerX: pageEngineering.sx(1105 - 990)

        // frame: the top bar of the page bends down into a block on the right
        LcarsElbow {
            id: subsystemsElbow
            width: parent.width
            height: pageEngineering.sy(80)
            isMirrored: true
            bendRadius: pageEngineering.sy(20)  // inner radius; the outer one is twice as large
            rowHeight: pageEngineering.rowHeight
            colWidth: parent.width - subsystemsArea.innerX
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
            BarText {
                x: subsystemsArea.innerX + pageEngineering.sx(6)
                anchors.baseline: parent.bottom
                anchors.baselineOffset: -pageEngineering.sy(4)
                capHeight: pageEngineering.sy(34)
                text: "Subsystems"
                color: Lcars.colorText
            }
        }

        Column {
            id: subsystemRows
            x: subsystemsArea.innerX
            y: subsystemsElbow.height + pageEngineering.sy(10)
            width: parent.width - x

            SubsystemRow {
                width: parent.width
                visible: pageEngineering.shownSubsystems > 0
                height: pageEngineering.sy(70)
                name: "Network"
                ok: SystemStatus.ipAddress !== ""
                state: ok ? "ONLINE" : "OFFLINE"
                detail: ok ? (SystemStatus.ipAddress + ((SystemStatus.wifiSignal >= 0) ? ("   WLAN " + SystemStatus.wifiSignal + " %") : ""))
                           : "NO IP ADDRESS"
            }
            SubsystemRow {
                width: parent.width
                visible: pageEngineering.shownSubsystems > 1
                height: pageEngineering.sy(70)
                name: "MPD"
                ok: pageEngineering.mpdConnected
                state: ok ? "ONLINE" : "OFFLINE"
                detail: !ok ? "NOT CONNECTED"
                            : ((pageEngineering.mpdPlayState === 2) ? "PLAYING" : ((pageEngineering.mpdPlayState === 3) ? "PAUSED" : "STOPPED"))
            }
            SubsystemRow {
                width: parent.width
                visible: pageEngineering.shownSubsystems > 2
                height: pageEngineering.sy(70)
                name: "Calendar"
                ok: CalendarManager.listOfCalendars.length > 0
                state: ok ? "ONLINE" : "OFFLINE"
                detail: CalendarManager.listOfCalendars.length + " CALENDARS"
            }
            SubsystemRow {
                width: parent.width
                visible: pageEngineering.shownSubsystems > 3
                height: pageEngineering.sy(70)
                name: "Weather"
                ok: pageEngineering.weatherState !== "OFFLINE"
                neutral: pageEngineering.weatherState === "WAITING"
                state: pageEngineering.weatherState
                detail: pageEngineering.weatherDetail
            }
            SubsystemRow {
                width: parent.width
                visible: pageEngineering.shownSubsystems > 4
                height: pageEngineering.sy(70)
                name: "Movies"
                ok: Movies.available
                state: ok ? "ONLINE" : "OFFLINE"
                detail: ok ? "MOVIE FOLDER AVAILABLE" : "NO MOVIE FOLDER (SEE MOVIES.INI)"
            }
            // only where BlueZ is available (not on Windows)
            SubsystemRow {
                width: parent.width
                visible: Bluetooth.supported && (pageEngineering.shownSubsystems > 5)
                height: pageEngineering.sy(70)
                name: "Bluetooth"
                ok: Bluetooth.available
                neutral: Bluetooth.available && !Bluetooth.powered
                state: !Bluetooth.available ? "OFFLINE" : (Bluetooth.powered ? "ONLINE" : "OFF")
                detail: !Bluetooth.available ? "BLUEZ NOT AVAILABLE"
                        : (!Bluetooth.powered ? "SWITCHED OFF"
                        : ((Bluetooth.connectedName !== "") ? ("CONNECTED WITH " + Bluetooth.connectedName)
                        : (Bluetooth.deviceCount + " PAIRED DEVICES")))
            }
            SubsystemRow {
                width: parent.width
                visible: pageEngineering.shownSubsystems > (Bluetooth.supported ? 6 : 5)
                height: pageEngineering.sy(70)
                name: "Software"
                neutral: true
                state: AppInfo.version
                detail: "QT " + SystemStatus.qtVersion + "   LIBMPV " + SystemStatus.mpvVersion
            }
        }

        // lower end of the frame
        LcarsBar {
            id: subsystemsFooter
            x: subsystemsArea.innerX
            y: subsystemRows.y + subsystemRows.height + pageEngineering.sy(2)
            width: parent.width - x
            height: pageEngineering.sy(30)
            bottomLeftRadius: height
            bottomRightRadius: height
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
            // capital letters centered vertically in the bar (a vertical
            // center anchor would center the whole line incl. the descenders)
            BarText {
                id: pollText
                anchors.right: parent.right
                anchors.rightMargin: pageEngineering.sx(50)
                anchors.baseline: parent.top
                anchors.baselineOffset: (parent.height + pollText.capHeight) / 2
                capHeight: pageEngineering.sy(20)
                text: "Poll interval " + (SystemStatus.pollInterval / 1000) + " sec"
                color: Lcars.colorText
            }
        }
    }

    // ------------------------------------------- NETWORK TRAFFIC (full width)
    Item {
        id: trafficArea
        x: systemArea.x
        y: Math.max(systemArea.y + systemColumn.y + systemColumn.height,
                    subsystemsArea.y + subsystemsFooter.y + subsystemsFooter.height) + pageEngineering.sy(24)
        width: pageEngineering.width - x
        height: pageEngineering.height - y - pageEngineering.vertSpacing

        readonly property real peak: Math.max(pageEngineering.maxOf(SystemStatus.rxHistory),
                                              pageEngineering.maxOf(SystemStatus.txHistory), 1024)
        readonly property real labelWidth: pageEngineering.sx(240)

        SectionHeader {
            id: trafficHeader
            width: parent.width
            height: pageEngineering.sy(32)
            title: "Network traffic"

            // time span and peak at the right end of the header
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: parent.height * 1.3
                height: parent.height
                width: trafficInfo.paintedWidth + parent.height * 0.4
                color: Lcars.colorBackground
                BarText {
                    id: trafficInfo
                    x: trafficHeader.height * 0.2
                    anchors.baseline: parent.bottom
                    text: SystemStatus.historyMinutes + " min   peak " + pageEngineering.rateText(trafficArea.peak)
                    color: Lcars.colorOrangeLight
                }
            }
        }

        // received upwards (lavender), sent downwards (orange); the current
        // rates left of the graph
        Item {
            id: trafficGraph
            y: trafficHeader.height + pageEngineering.sy(14)
            width: parent.width
            height: parent.height - y
            readonly property real half: height / 2
            readonly property real graphX: trafficArea.labelWidth
            readonly property real barWidth: (width - graphX) / 60

            ValueLine {
                y: trafficGraph.half - height - pageEngineering.sy(10)
                width: trafficArea.labelWidth - pageEngineering.sx(30)
                height: pageEngineering.sy(28)
                label: "RX"
                value: pageEngineering.rateText(SystemStatus.rxRate)
            }
            ValueLine {
                y: trafficGraph.half + pageEngineering.sy(10)
                width: trafficArea.labelWidth - pageEngineering.sx(30)
                height: pageEngineering.sy(28)
                label: "TX"
                value: pageEngineering.rateText(SystemStatus.txRate)
            }

            Rectangle {
                x: trafficGraph.graphX
                y: trafficGraph.half - height / 2
                width: parent.width - x
                height: Math.max(1, pageEngineering.sy(2))
                color: Lcars.colorInactive
            }
            Row {
                x: trafficGraph.graphX
                Repeater {
                    // fixed number of delegates: with the list as model the Repeater would
                    // destroy and re-create all bars on every update
                    model: 60
                    delegate: Item {
                        id: rxBar
                        required property int index
                        readonly property real modelData: SystemStatus.rxHistory[index] ?? 0
                        visible: index < SystemStatus.rxHistory.length
                        width: trafficGraph.barWidth
                        height: trafficGraph.half - pageEngineering.sy(2)
                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width - Math.max(1, pageEngineering.sx(3))
                            height: Math.max(1, parent.height * rxBar.modelData / trafficArea.peak)
                            color: Lcars.colorLavender
                        }
                    }
                }
            }
            Row {
                x: trafficGraph.graphX
                y: trafficGraph.half + pageEngineering.sy(2)
                Repeater {
                    // fixed number of delegates: with the list as model the Repeater would
                    // destroy and re-create all bars on every update
                    model: 60
                    delegate: Item {
                        id: txBar
                        required property int index
                        readonly property real modelData: SystemStatus.txHistory[index] ?? 0
                        visible: index < SystemStatus.txHistory.length
                        width: trafficGraph.barWidth
                        height: trafficGraph.half - pageEngineering.sy(2)
                        Rectangle {
                            width: parent.width - Math.max(1, pageEngineering.sx(3))
                            height: Math.max(1, parent.height * txBar.modelData / trafficArea.peak)
                            color: Lcars.colorBeige
                        }
                    }
                }
            }
        }
    }
}
