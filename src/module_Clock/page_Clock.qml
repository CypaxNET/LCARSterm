/**
* @file page_Clock.qml
*
* @brief A GUI page to display current time and date.
* @author Cypax
**/

//import "helperFunctions.js" as HelperFunctions
pragma ComponentBehavior: Bound

import QtQuick 2.4

import LCARS 1.0
import GUI_Templates 1.0
import LCARSterm

Page { // pageClock
    id: pageClock

    caption: "Clock"
    subheading: "Time and date"

    property string m_sHourMinute: ""   // "hh:mm" with leading space
    property string m_sSeconds: ""      // seconds ("ss") with leading zeros
    property string m_sDate: ""         // date as string
    property string m_sDow: ""          // day of week as string
    property real   m_rStardate: 0      // stardate as real

    signal selectedTimer
    signal selectedCalendar

    Row {
        id: upperRow
        spacing: pageClock.horzSpacing

        LcarsElbow {
            id: elbowTopLeft
            width: pageClock.colWidth * 1.3
            height: pageClock.height * 0.1
            bendRadius: elbowTopLeft.height * 0.4
            rowHeight: pageClock.rowHeight
            colWidth: pageClock.colWidth
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        LcarsBar {
            id: firstRowBar
            width: pageClock.width * 0.35
            height: pageClock.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight

            // page caption at the left end of this bar (the bar keeps its
            // size, other elements may be aligned to it)
            Rectangle {
                height: parent.height
                width: captionText.paintedWidth + pageClock.horzSpacing
                color: Lcars.colorBackground
                // capital letters exactly as high as the bar (BarText)
                BarText {
                    id: captionText
                    anchors.baseline: parent.bottom
                    text: pageClock.subheading
                    color: Lcars.colorSky
                }
            }
        }

        LcarsBar {
            id: secondRowBar
            width: pageClock.width * 0.02
            height: pageClock.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }


        LcarsCap {
            id: rowTopEndcap
            width: pageClock.width - x
            height: pageClock.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
            orientation: 1
        }
    }

    // remaining time of the next running timer, at the right end of the top bar
    NextTimerDisplay {
        height: pageClock.rowHeight
        x: upperRow.x + rowTopEndcap.x + rowTopEndcap.width - width - height * 2
        y: upperRow.y
        onClicked: pageClock.pageRequest("Timer")
    }

    Column {
        id: buttonColumn
        width: pageClock.colWidth
        y: elbowTopLeft.height + pageClock.vertSpacing
        spacing: pageClock.vertSpacing

        LcarsBar {
            id: buttonMenu
            width: parent.width
            height: pageClock.height * 0.12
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
                    pageClock.menuRequest()
                }
            }
        }

        LcarsBar {
            id: buttonTimer
            width: parent.width
            height: pageClock.height * 0.12
            colorA: Lcars.colorLavender
            colorB: Lcars.colorLavenderLight
            Text {
                id: text_BtnJumpTo1
                anchors.bottom: parent.bottom
                anchors.bottomMargin: parent.height * 0.04
                anchors.right: parent.right
                anchors.rightMargin: parent.width * 0.04
                text: pageClock.jumpCaption(0) !== "" ? "02 " + pageClock.jumpCaption(0) : ""
                font.family: Lcars.fontFamily
                font.capitalization: Font.AllUppercase
                font.pixelSize: Math.max(1, (parent.height * 0.35 * 1.3))
                color: Lcars.colorText
            }
            MouseArea {
                enabled: text_BtnJumpTo1.text != ""
                anchors.fill: parent
                onClicked: {
                    SoundPlayer.play("/sounds/keyok2.wav")
                    pageClock.pageRequest(pageClock.jumpToPages.split("|")[0])
                }
            }
        }

    }


    Row {
        id: middleTopRow
        spacing: pageClock.horzSpacing
        y: buttonColumn.height + elbowTopLeft.height + pageClock.vertSpacing * 2

        LcarsElbow {
            id: elbowMiddleTop
            width: pageClock.colWidth * 1.3
            height: pageClock.height * 0.1
            bendRadius: elbowTopLeft.height * 0.4
            rowHeight: pageClock.rowHeight / 2
            colWidth: pageClock.colWidth
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
            isMirrored: true
            rotation: 180
        }

        LcarsBar {
            id: timeRow
            width: pageClock.width - x - rowTopEndcap.width - pageClock.horzSpacing
            height: pageClock.rowHeight / 2
            y: middleTopRow.height - height
            colorA: Lcars.colorInactiveLight
            colorB: Lcars.colorInactive
        }

        LcarsBar {
            width: rowTopEndcap.width
            height: pageClock.rowHeight / 2
            y: middleTopRow.height - height
            colorA: Lcars.colorInactiveLight
            colorB: Lcars.colorInactive
        }
    }

    Row {
        id: middleBottomRow
        spacing: pageClock.horzSpacing
        y: buttonColumn.height + elbowTopLeft.height + pageClock.vertSpacing * 3 + middleTopRow.height

        LcarsElbow {
            id: elbowMiddleBottom
            width: pageClock.colWidth * 1.3
            height: pageClock.height * 0.1
            bendRadius: elbowTopLeft.height * 0.4
            rowHeight: pageClock.rowHeight / 2
            colWidth: pageClock.colWidth
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        LcarsBar {
            width: timeRow.width
            height: pageClock.rowHeight / 2
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        LcarsBar {
            width: rowTopEndcap.width
            height: pageClock.rowHeight / 2
            colorA: Lcars.colorYellow
            colorB: Lcars.colorYellowLight
        }
    }

    Rectangle {
        id: gimmick
        width: rowTopEndcap.width / 4
        height: pageClock.rowHeight / 2 + pageClock.vertSpacing
        x: rowTopEndcap.x
        y: middleBottomRow.y - height/2 - pageClock.vertSpacing / 2
        color: Lcars.colorBackground
        LcarsBar {
            width: parent.width / 8
            height: parent.height * 0.8
            y: parent.height * 0.1
            x: (parent.width - width - pageClock.horzSpacing) * clock.seconds / 59
            colorA: Lcars.colorOrange
            colorB: Lcars.colorOrangeLight
        }
    }

    LcarsElbow {
        y: pageClock.height - height
        width: pageClock.colWidth * 1.3
        height: pageClock.height - bottomColumn.height - bottomColumn.y - pageClock.vertSpacing
        bendRadius: elbowTopLeft.height * 0.4
        rowHeight: pageClock.rowHeight / 2
        colWidth: pageClock.colWidth
        colorA: Lcars.colorInactive
        colorB: Lcars.colorInactiveLight
        isMirrored: true
        rotation: 180
        Rectangle {
            property int antialiasingBorder: -1
            y: antialiasingBorder
            x: antialiasingBorder
            height: parent.height - antialiasingBorder
            width: parent.width - pageClock.colWidth - antialiasingBorder
            color: Lcars.colorBackground
        }
    }

    Column {
        id: bottomColumn
        y: middleBottomRow.y + middleBottomRow.height + pageClock.vertSpacing
        width: pageClock.colWidth
        spacing: pageClock.vertSpacing
        property int buttonHeight: pageClock.height * 0.1
        property int buttonCaptionOffset: 3

        Repeater {
            id: recentButtonpageTimer
            model: 3

            delegate: LcarsBar {
                id: recentButton
                required property int index
                width: bottomColumn.width * 0.9
                x: bottomColumn.width * 0.1
                height: bottomColumn.buttonHeight
                colorA: caption === "" ? Lcars.colorInactive : Lcars.colorPurpleLight
                colorB: caption === "" ? Lcars.colorInactiveLight : Lcars.colorPurple
                property string caption: pageClock.jumpCaption(index+1) !== "" ? HelperFunctions.addLeadingZeros(index+3, 2) + " " + pageClock.jumpCaption(index+1) : ""
                property int recentIndex : -1
                Text {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: parent.height * 0.04
                    anchors.right: parent.right
                    anchors.rightMargin: parent.width * 0.04
                    text: parent.caption
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, (parent.height * 0.35 * 1.3))
                    font.capitalization: Font.AllUppercase
                    color: Lcars.colorText
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: parent.caption === "" ? false : true
                    onClicked: {
                        SoundPlayer.play("/sounds/keyok2.wav")
                        pageClock.pageRequest(pageClock.jumpToPages.split("|")[recentButton.index+1])
                    }
                }
            }


        }
    }

    LcarsMonthCalendar {
        id: clock_calendar
        x: secondRowBar.x
        y: elbowTopLeft.rowHeight + pageClock.vertSpacing
        width: pageClock.width - x
        height: middleTopRow.y - y + elbowMiddleTop.height - elbowMiddleTop.rowHeight - pageClock.vertSpacing

        gridColor: Lcars.colorDarkgrey

        dayOfWeekDelegate: Component {
            Item {
                id: dayOfWeekItem
                required property string shortName
                LcarsBar {
                    anchors.fill: parent
                    anchors.topMargin: 1
                    colorA: Lcars.colorLavender
                    colorB: Lcars.colorLavenderLight
                    Text {
                        text: dayOfWeekItem.shortName
                        font.family: Lcars.fontFamily
                        font.pixelSize: Math.max(1, (parent.height * 0.8 * 1.3))
                        font.capitalization: Font.AllUppercase
                        color: Lcars.colorBlack
                        anchors.centerIn: parent
                    }
                }
            }
        }

        navigationBar: Component {
            LcarsBar {
                colorA: Lcars.colorLavenderLight
                colorB: Lcars.colorLavender
                Text {
                    text: clock_calendar.title
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, (parent.height * 0.7 * 1.3))
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                    anchors.fill: parent
                }
            }
        }

        dayDelegate: Component {
            Item {
                id: thisItem
                required property date date
                required property int month
                readonly property bool selected: clock_calendar.isSelected(date)
                readonly property bool visibleMonth: (month === clock_calendar.visibleMonth)

                Rectangle {
                    anchors.fill: parent
                    border.color: "transparent"
                    color: thisItem.selected ? Lcars.colorYellow : Lcars.colorBackground
                    anchors.margins: thisItem.selected ? -1 : 0
                }

                Text {
                    text: thisItem.date.getDate()
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    font.bold: thisItem.visibleMonth
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, (parent.height * 0.5 * 1.3))
                    color: thisItem.selected ? Lcars.colorBlack : thisItem.visibleMonth ? Lcars.colorWhite : Lcars.colorDarkgrey
                }
            }
        }

        selectedDate: today

        MouseArea {
            anchors.fill: parent
            onPressed: {
                SoundPlayer.play("/sounds/keyok2.wav")
                pageClock.pageRequest("Calendar")
            }
        }

        property date today: new Date()
        property date showDate: new Date()
        property int dayInMonth: new Date(clock_calendar.showDate.getFullYear(), clock_calendar.showDate.getMonth() + 1, 0).getDate()
        property int firstDay: new Date(clock_calendar.showDate.getFullYear(), clock_calendar.showDate.getMonth(), 1).getDay()

        function isToday(index) {
            if (today.getFullYear() != clock_calendar.showDate.getFullYear())
                return false;
            if (today.getMonth() != clock_calendar.showDate.getMonth())
                return false;

            return (index === today.getDate() - 1)
        }

        function updateDate()
        {
            today = new Date()
            showDate = new Date()
            dayInMonth = new Date(clock_calendar.showDate.getFullYear(), clock_calendar.showDate.getMonth() + 1, 0).getDate()
            firstDay = new Date(clock_calendar.showDate.getFullYear(), clock_calendar.showDate.getMonth(), 1).getDay()
        }


    }

    Item {
        x: firstRowBar.x
        y: buttonColumn.y
        height: pageClock.height * 0.12
        width: firstRowBar.width
        Text {
            id: clock_dayOfWeekText
            anchors.fill: parent
            anchors.topMargin: parent.height * 0.1
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignLeft
            text: pageClock.m_sDow
            font.family: Lcars.fontFamily
            font.pixelSize: Math.max(1, (parent.height * 1.3))
            color: Lcars.colorYellowLight
        }
    }

    Item {
        x: firstRowBar.x
        y: buttonColumn.y + pageClock.height * 0.12 +  pageClock.vertSpacing
        height: pageClock.height * 0.12
        width: firstRowBar.width
        Text {
            id: clock_dateText
            anchors.fill: parent
            anchors.topMargin: parent.height * 0.1
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignLeft
            text: pageClock.m_sDate
            font.family: Lcars.fontFamily
            font.pixelSize: Math.max(1, (parent.height * 0.8 * 1.3))
            color: Lcars.colorMauveLight
        }
    }

    Item {
        x: firstRowBar.x
        y: middleTopRow.y
        height: pageClock.height * 0.12 - pageClock.rowHeight / 2 - pageClock.vertSpacing*2
        width: firstRowBar.width
        Text {
            id: clock_stardateText
            anchors.fill: parent
            anchors.topMargin: parent.height * -0.1
            verticalAlignment: Text.AlignTop
            horizontalAlignment: Text.AlignLeft
            text: "STARDATE " + pageClock.m_rStardate.toFixed(1)
            font.family: Lcars.fontFamily
            font.capitalization: Font.AllUppercase
            font.pixelSize: Math.max(1, (parent.height * 0.5 * 1.3))
            color: Lcars.colorMauve
        }
    }


    Item {
        id: clock_time
        x: firstRowBar.x
        y: middleBottomRow.y + middleBottomRow.height / 2
        width: timeRow.width
        height: pageClock.height - y
        // width of "00:00" at 100 px: the time must also fit into the width
        // (displays narrower than 16:9, e.g. 800x480 on the Raspberry Pi)
        TextMetrics {
            id: timeMetrics
            font.family: Lcars.fontFamily
            font.pixelSize: 100
            text: "00:00"
        }
        Text {
            id: timeText
            text: pageClock.m_sHourMinute
            anchors.fill: parent
            anchors.topMargin: font.pixelSize * -0.21
            verticalAlignment: Text.AlignTop
            horizontalAlignment: Text.AlignRight
            font.family: Lcars.fontFamily
            font.pixelSize: Math.max(1, Math.min(parent.height,
                                                 (timeMetrics.advanceWidth > 0) ? (parent.width * 0.98 * 100 / timeMetrics.advanceWidth) : parent.height))
            color: Lcars.colorLavender
        }
    }

    Item {
        x: clock_time.x + clock_time.width
        y: bottomColumn.y
        width: timeRow.width
        height: pageClock.height - y
        Text {
            id: secondsText
            anchors.fill: parent
            anchors.leftMargin: parent.width * 0.05
            anchors.topMargin: parent.height * -0.22
            verticalAlignment: Text.AlignTop
            horizontalAlignment: Text.AlignLeft
            font.family: Lcars.fontFamily
            font.pixelSize: Math.max(1, (parent.height*0.45 * 1.1))
            color: Lcars.colorYellowLight
            text: pageClock.m_sSeconds
        }
    }


    Item {
        id: clock;
        property int hours
        property int minutes
        property int seconds
        property real shift
        property bool night: false
        property real rStardate

        function timeChanged() {
            clock.hours = clock.shift ? clock_calendar.today.getUTCHours() + Math.floor(clock.shift) : clock_calendar.today.getHours()
            clock.night = ( clock.hours < 7 || clock.hours > 19 )
            clock.minutes = clock.shift ? clock_calendar.today.getUTCMinutes() + ((clock.shift % 1) * 60) : clock_calendar.today.getMinutes()
            clock.seconds = clock_calendar.today.getUTCSeconds();
            pageClock.m_sHourMinute = ((clock.hours < 10) ? " " + clock.hours : clock.hours) + ":" + ((clock.minutes < 10) ? "0" + clock.minutes : clock.minutes)
            pageClock.m_sSeconds =    ((clock.seconds < 10) ? "0" + clock.seconds : clock.seconds)
            pageClock.m_sDate = Qt.formatDate(clock_calendar.today, "dd.MM.yyyy")
            pageClock.m_sDow = Qt.locale("en_GB").toString(clock_calendar.today, "dddd") // current day name (English, as the GUI)
            pageClock.m_rStardate = clock_calendar.today.valueOf() * 0.03167 / 1000000
        }
    }

    Timer {
        id: clockTimer
        interval: 1000
        running: pageClock.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            clock_calendar.updateDate()
            clock.timeChanged()
        }
    }
}
