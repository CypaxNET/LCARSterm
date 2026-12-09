/**
* @file page_Calendar.qml
*
* @brief A GUI page to display a calendar.
* @author Cypax
**/

pragma ComponentBehavior: Bound

import QtQuick 2.4
import QtQuick.Controls

import LCARS 1.0
import GUI_Templates 1.0
import LCARSterm

Page { // pageCalendar
    id: pageCalendar

    caption: "Calendar"
    subheading: "Scheduler"

    colWidth: Math.round(width * 0.16) // 256 at 1600 px

    Row {
        id: row_Upper
        spacing: pageCalendar.horzSpacing

        LcarsElbow {
            id: elbowTopLeft
            width: pageCalendar.width * 0.208     // 332.8 at 1600x900
            height: pageCalendar.height / 15      // 60
            bendRadius: elbowTopLeft.height * 0.4
            rowHeight: pageCalendar.rowHeight
            colWidth: pageCalendar.colWidth
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        LcarsBar {
            id: firstRowBar
            width: pageCalendar.width * 0.075     // 120 at 1600 px
            height: pageCalendar.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        LcarsBar {
            id: secondRowBar
            width: pageCalendar.width * 0.2368    // 378.88 at 1600 px
            height: pageCalendar.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        Item {
            height: pageCalendar.rowHeight
            width: captionText.paintedWidth
            // capital letters exactly as high as the bar (BarText)
            BarText {
                id: captionText
                anchors.baseline: parent.bottom
                text: pageCalendar.caption
                color: Lcars.colorSky
            }
        }

        LcarsCap {
            id: rowTopEndcap
            width: pageCalendar.width - x
            height: pageCalendar.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
            orientation: 1
        }

    }

    // remaining time of the next running timer, at the right end of the top bar
    NextTimerDisplay {
        height: pageCalendar.rowHeight
        x: row_Upper.x + rowTopEndcap.x + rowTopEndcap.width - width - height * 2
        y: row_Upper.y
        onClicked: pageCalendar.pageRequest("Timer")
    }

    Item {
        id: item_TopContent
        anchors {
            left: parent.left
            right: parent.right
            top: row_Upper.bottom
            topMargin: pageCalendar.vertSpacing
        }
        height: buttonMenu.height

        LcarsBar {
            id: buttonMenu
            width: pageCalendar.colWidth
            height: pageCalendar.height * 0.1     // 90 at 900 px
            colorA: Lcars.colorYellowLight
            colorB: Lcars.colorYellow
            Text {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 3.6
                anchors.right: parent.right
                anchors.rightMargin: 10.24
                text: "01 MENU"
                font.capitalization: Font.AllUppercase
                font.family: Lcars.fontFamily
                font.pixelSize: Math.max(1, 31.5)
                color: Lcars.colorText
            }
            MouseArea {
                anchors.fill: parent
                onPressed: {
                    SoundPlayer.play("/sounds/keyok2.wav")
                    pageCalendar.menuRequest()
                }
            }
        }

        Item {
            id: item_TopContentLeft
            anchors {
                left: parent.left
                leftMargin: pageCalendar.horzSpacing + elbowTopLeft.width
            }
            width: firstRowBar.width
            height: (elbowTopLeft.height - elbowTopLeft.rowHeight) + (elbowMiddleLeft.height - elbowMiddleLeft.rowHeight) + buttonMenu.height + pageCalendar.vertSpacing
            y: -(elbowTopLeft.height - elbowTopLeft.rowHeight)

            Column {
                id: col_Buttons
                spacing: pageCalendar.vertSpacing
                anchors.fill: parent
                property real itemHeight: col_Buttons.height / 2 - spacing
                LcarsBar {
                    id: btn_Today
                    colorA: Lcars.colorVioletLight
                    colorB: Lcars.colorViolet
                    height: col_Buttons.itemHeight
                    width: parent.width
                    Text {
                        anchors.fill: parent
                        anchors.margins: pageCalendar.horzSpacing
                        text: "02 TODAY"
                        font.capitalization: Font.AllUppercase
                        font.family: Lcars.fontFamily
                        font.pixelSize: Math.max(1, (height * 0.4 * 1.3))
                        fontSizeMode: Text.HorizontalFit // shrink if the button is too narrow
                        minimumPixelSize: 1
                        color: Lcars.colorText
                    }
                    MouseArea {
                        anchors.fill: parent
                        onPressed: {
                            SoundPlayer.play("/sounds/keyok2.wav")
                            calendar.selectedDate = new Date()
                            item_Calendars.visible = false
                            item_CurrentDateTime.visible = true
                        }
                    }
                }

                LcarsBar {
                    id: btn_Calendars
                    colorA: Lcars.colorMauveLight
                    colorB: Lcars.colorMauve
                    height: col_Buttons.itemHeight
                    width: parent.width
                    Text {
                        anchors.fill: parent
                        anchors.margins: pageCalendar.horzSpacing
                        text: "03 CONFIG"
                        font.capitalization: Font.AllUppercase
                        font.family: Lcars.fontFamily
                        font.pixelSize: Math.max(1, (height * 0.4 * 1.3))
                        fontSizeMode: Text.HorizontalFit // shrink if the button is too narrow
                        minimumPixelSize: 1
                        color: Lcars.colorText
                    }
                    MouseArea {
                        anchors.fill: parent
                        onPressed: {
                            SoundPlayer.play("/sounds/keyok2.wav")
                            lv_CalendarSources.positionViewAtBeginning()
                            lv_CalendarSources.currentIndex = 0
                            item_CurrentDateTime.visible = false
                            item_Calendars.visible = true
                        }
                    }
                }

            }
        }

        Item {
            id: item_TopContentRight
            anchors {
                left: item_TopContentLeft.right
                leftMargin: pageCalendar.horzSpacing
                right: parent.right
            }
            height: (elbowTopLeft.height - elbowTopLeft.rowHeight) + (elbowMiddleLeft.height - elbowMiddleLeft.rowHeight) + buttonMenu.height
            y: -(elbowTopLeft.height - elbowTopLeft.rowHeight)

            Item {
                id: item_CurrentDateTime
                anchors.fill: parent
                property int hours
                property int minutes
                property int seconds
                property real shift
                property bool night: false
                property real rStardate

                property string m_sHourMinute: ""   // "hh:mm" with leading space
                property string m_sSeconds: ""      // seconds ("ss") with leading zeros
                property string m_sDate: ""         // date as string
                property string m_sDow: ""          // day of week as string
                property real   m_rStardate: 0      // stardate as real

                Timer {
                    triggeredOnStart: true
                    interval: 1000
                    running: true
                    repeat: true
                    onTriggered: {
                        var today = new Date()
                        item_CurrentDateTime.hours = item_CurrentDateTime.shift ? today.getUTCHours() + Math.floor(item_CurrentDateTime.shift) : today.getHours()
                        item_CurrentDateTime.night = ( item_CurrentDateTime.hours < 7 || item_CurrentDateTime.hours > 19 )
                        item_CurrentDateTime.minutes = item_CurrentDateTime.shift ? today.getUTCMinutes() + ((item_CurrentDateTime.shift % 1) * 60) : today.getMinutes()
                        item_CurrentDateTime.seconds = today.getUTCSeconds();
                        item_CurrentDateTime.m_sHourMinute = ((item_CurrentDateTime.hours < 10) ? " " + item_CurrentDateTime.hours : item_CurrentDateTime.hours) + ":" + ((item_CurrentDateTime.minutes < 10) ? "0" + item_CurrentDateTime.minutes : item_CurrentDateTime.minutes)
                        item_CurrentDateTime.m_sSeconds =    ((item_CurrentDateTime.seconds < 10) ? "0" + item_CurrentDateTime.seconds : item_CurrentDateTime.seconds)
                        item_CurrentDateTime.m_sDate = Qt.formatDate(today, "dd.MM.yyyy")
                        item_CurrentDateTime.m_sDow = Qt.locale("en_GB").toString(today, "dddd") // current day name (English, as the GUI)
                        item_CurrentDateTime.m_rStardate = today.valueOf() * 0.03167 / 1000000
                    }
                }

                Item {
                    id: item_CurrentDate
                    anchors {
                        top: parent.top
                        bottom: parent.bottom
                        left: parent.left
                        leftMargin: elbow_MiddleRowRight.width - elbow_MiddleRowRight.colWidth - pageCalendar.horzSpacing
                    }
                    width: parent.width * 0.5

                    Text {
                        id: timeDayOfWeek
                        text: item_CurrentDateTime.m_sDow
                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                        }
                        height: parent.height * 0.3
                        verticalAlignment: Text.AlignTop
                        horizontalAlignment: Text.AlignLeft
                        font.family: Lcars.fontFamily
                        font.pixelSize: Math.max(1, (height*0.95 * 1.3))
                        color: Lcars.colorYellowLight
                    }
                    Text {
                        id: text_Date
                        text: item_CurrentDateTime.m_sDate
                        anchors {
                            left: parent.left
                            right: parent.right
                            bottom: text_StarDate.top
                            bottomMargin: pageCalendar.vertSpacing
                        }
                        height: parent.height * 0.3
                        verticalAlignment: Text.AlignTop
                        horizontalAlignment: Text.AlignLeft
                        font.family: Lcars.fontFamily
                        font.pixelSize: Math.max(1, (height*0.95 * 1.3))
                        color: Lcars.colorLavender
                    }
                    Text {
                        id: text_StarDate
                        text: "STARDATE " + item_CurrentDateTime.m_rStardate.toFixed(1)
                        anchors {
                            left: parent.left
                            right: parent.right
                            bottom: parent.bottom
                            bottomMargin: pageCalendar.vertSpacing
                        }
                        height: parent.height * 0.20
                        verticalAlignment: Text.AlignTop
                        horizontalAlignment: Text.AlignLeft
                        font.capitalization: Font.AllUppercase
                        font.family: Lcars.fontFamily
                        font.pixelSize: Math.max(1, (height*0.95 * 1.3))
                        color: Lcars.colorMauve
                    }

                }

                Item {
                    id: item_CurrentTime
                    anchors {
                        top: parent.top
                        bottom: parent.bottom
                        left: item_CurrentDate.right
                        leftMargin: pageCalendar.horzSpacing*3
                        right: parent.right
                    }
                    Text {
                        id: timeText
                        text: item_CurrentDateTime.m_sHourMinute
                        anchors.fill: parent
                        anchors.topMargin: parent.height * -0.18
                        verticalAlignment: Text.AlignTop
                        horizontalAlignment: Text.AlignRight
                        font.family: Lcars.fontFamily
                        font.pixelSize: Math.max(1, (parent.height*0.95 * 1.3))
                        color: Lcars.colorLavender
                    }
                }
            }


            Item {
                id: item_Calendars
                anchors.fill: parent
                visible: false

                LcarsBar {
                    id: rect_CalendarFill
                    colorA: Lcars.colorLavenderLight
                    colorB: Lcars.colorLavender
                    width: elbow_CalendarHeader.colWidth
                    height: parent.height - elbow_CalendarHeader.height - pageCalendar.vertSpacing
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    visible: (lv_CalendarSources.count < 1)
                }

                Component {
                    id: comp_CalendarSource
                    Item {
                        id: calSourceItem
                        required property var modelData
                        required property int index
                        width: lv_CalendarSources.width // parent is null while the delegate is created
                        height: lv_CalendarSources.height
                        clip: true
                        /*
                        Column {
                            id: col_CalSource
                            anchors {
                                left: parent.left
                            }
                            width: parent.width * 0.75
                            anchors.margins: 4
                            spacing: 4
                            Row { width: parent.width; spacing: 8; Label { width: 50; color: "#fff"; text: "Type:"; } Label { color: "#fff"; clip: true; width: parent.width-parent.spacing-50; text: CalendarManager.getListItemAt(calSourceItem.index).calendarType === CalendarClient_CalDAV.E_CALENDAR_ICS ? "ICS" : "CalDAV"; } }
                            Row { width: parent.width; spacing: 8; Label { width: 50; color: "#fff"; text: "Name:"; } Label { color: "#fff"; clip: true; width: parent.width-parent.spacing-50; text: CalendarManager.getListItemAt(calSourceItem.index).displayName; } }
                            //Row { width: parent.width; spacing: 8; Label { width: 50; color: "#fff"; text: "URL:"; } Label { color: "#fff"; clip: true; width: parent.width-parent.spacing-50; text: CalendarManager.getListItemAt(calSourceItem.index).hostURL; } }
                            //Button { text: qsTr("remove"); width: 80; onClicked: { CalendarManager.removeListItemAt(calSourceItem.index) } }
                            Button {
                                text: qsTr("edit"); width: 80;
                                onClicked: {
                                    console.log("todo")
                                    //calendarDialog.calendarColor = CalendarManager.getListItemAt(calSourceItem.index).color;
                                    //calendarDialog.calendarIndex = calSourceItem.index;
                                    //calendarDialog.open()
                                }
                            }
                            Button {
                                id: btn_AddEvent
                                text: qsTr("Add Event")
                                width: 80
                                visible: CalendarManager.getListItemAt(calSourceItem.index).calendarType === CalendarClient_CalDAV.E_CALENDAR_CALDAV
                                onClicked: {
                                    console.log("todo")
                                    //eventDialog.clearOptions()
                                    //eventDialog.calendarColor = CalendarManager.getListItemAt(calSourceItem.index).color
                                    //eventDialog.calendarPtr = CalendarManager.getListItemAt(calSourceItem.index)
                                    //eventDialog.open()
                                }
                            }

                        }

                        Item {
                            anchors {
                                left: col_CalSource.right
                                right: parent.right
                                top: parent.top
                                bottom: parent.bottom
                            }

                            BusyIndicator {
                                id: bi_SyncState
                                running: (CalendarManager.getListItemAt(calSourceItem.index).syncState === CalendarClient.E_STATE_BUSY)
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 8
                            }

                            Image {
                                visible: (CalendarManager.getListItemAt(calSourceItem.index).syncState === CalendarClient.E_STATE_ERROR)
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 8
                                width: bi_SyncState.width
                                height: bi_SyncState.height
                                source: "qrc:///resources/icon_error.svg"
                                MouseArea {
                                    anchors.fill: parent
                                    onPressed: {
                                        // try to resolve error
                                        CalendarManager.getListItemAt(calSourceItem.index).recover()
                                    }
                                }
                            }
                        }
                        */

                        LcarsBar {
                            id: rect_CalendarColor
                            colorA: Qt.lighter(colorB)
                            colorB: calSourceItem.modelData.color
                            height: parent.height
                            width: parent.width * 0.1
                            MouseArea {
                                anchors.fill: parent
                                onPressed: {
                                    item_ColorPicker.visible = !item_ColorPicker.visible
                                    if (false === item_ColorPicker.visible) {
                                        // save new color if changed
                                        if (CalendarManager.getListItemAt(calSourceItem.index).color !== rect_CalendarColor.colorB) {
                                            CalendarManager.getListItemAt(calSourceItem.index).setColor(rect_CalendarColor.colorB)
                                            CalendarManager.getListItemAt(calSourceItem.index).startSynchronization()
                                        }
                                    }
                                    SoundPlayer.play("/sounds/keyok3.wav")
                                }
                            }
                        }

                        Item {
                            id: item_ColorPicker
                            anchors {
                                top: parent.top
                                bottom: parent.bottom
                                left: rect_CalendarColor.right
                                leftMargin: 2
                            }
                            width: height * 1.2
                            visible: false
                            Grid {
                                id: colorPickerGrid
                                anchors.fill: parent
                                columns: 5
                                rows: 4
                                spacing: 0
                                property real itemWidth: width  / columns
                                property real itemHeight: height / rows
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.90, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.85, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.80, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.75, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.70, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.65, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.60, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.55, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.50, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.45, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.40, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.35, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.30, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.25, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.20, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.15, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.10, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(0.00, 1.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(1.00, 0.0, 1.0, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                                Rectangle { border.width: 2; border.color: Lcars.colorBackground; color: Qt.hsla(1.00, 0.0, 0.5, 1); width: colorPickerGrid.itemWidth; height: colorPickerGrid.itemHeight; MouseArea {anchors.fill:parent; onPressed: {rect_CalendarColor.colorB=parent.color;SoundPlayer.play("/sounds/206.wav");} } }
                            }
                        }

                        Item {
                            id: item_CalendarValues
                            anchors {
                                top: parent.top
                                bottom: parent.bottom
                                left: rect_CalendarColor.right
                                leftMargin: pageCalendar.horzSpacing
                                right: item_CalendarStatus.left
                                rightMargin: pageCalendar.horzSpacing
                            }
                            visible: !item_ColorPicker.visible

                            Item {
                                anchors.fill: parent
                                property real itemHeight: (height - 4*pageCalendar.vertSpacing) / 5

                                Item {
                                    id: item_CalendarType
                                    width: parent.width
                                    height: parent.itemHeight
                                    Text {
                                        id: text_CalendarType
                                        text: calSourceItem.modelData.calendarType === CalendarClient_CalDAV.E_CALENDAR_CALDAV ? "CALDAV" : "ICS"
                                        width: parent.width * 0.75
                                        anchors {
                                            right: parent.right
                                        }
                                        height: parent.height
                                        verticalAlignment: Text.AlignVCenter
                                        font.family: Lcars.fontFamily
                                        font.capitalization: Font.AllUppercase
                                        font.pixelSize: Math.max(1, (height * 0.9))
                                        color: Lcars.colorSky
                                    }
                                    Text {
                                        anchors {
                                            top: parent.top
                                            bottom: parent.bottom
                                            left: parent.left
                                            right: text_CalendarType.left
                                            rightMargin: pageCalendar.horzSpacing
                                        }
                                        text: "TYPE:"
                                        verticalAlignment: Text.AlignVCenter
                                        font.family: Lcars.fontFamily
                                        font.capitalization: Font.AllUppercase
                                        font.pixelSize: Math.max(1, (height * 0.9))
                                        color: Lcars.colorLightgrey
                                    }
                                }
                                Item {
                                    id: item_CalendarName
                                    width: parent.width
                                    height: parent.itemHeight
                                    anchors.top: item_CalendarType.bottom
                                    anchors.topMargin: pageCalendar.vertSpacing
                                    TextField {
                                        id: tf_Name
                                        width: parent.width * 0.75
                                        anchors {
                                            right: parent.right
                                        }
                                        height: parent.height
                                        // no padding of the Controls 2 style, otherwise the text is clipped
                                        padding: 0
                                        verticalAlignment: TextInput.AlignVCenter
                                        font.pixelSize: Math.max(1, parent.height * 0.75)
                                        text: calSourceItem.modelData.displayName
                                        background: Item { }
                                        selectionColor: Lcars.colorBlueLight
                                        selectedTextColor: Lcars.colorWhite
                                        color: Lcars.colorSky
                                        onEditingFinished: {
                                            CalendarManager.getListItemAt(calSourceItem.index).displayName = tf_Name.text
                                        }

                                    }

                                    Text {
                                        anchors {
                                            top: parent.top
                                            bottom: parent.bottom
                                            left: parent.left
                                            right: tf_Name.left
                                            rightMargin: pageCalendar.horzSpacing
                                        }
                                        text: "NAME:"
                                        verticalAlignment: Text.AlignVCenter
                                        horizontalAlignment: Text.AlignLeft
                                        font.family: Lcars.fontFamily
                                        font.capitalization: Font.AllUppercase
                                        font.pixelSize: Math.max(1, (height * 0.9))
                                        color: Lcars.colorLightgrey
                                    }
                                }
                                Item {
                                    id: item_CalendarURL
                                    width: parent.width
                                    height: parent.itemHeight
                                    anchors.top: item_CalendarName.bottom
                                    anchors.topMargin: pageCalendar.vertSpacing
                                    TextField {
                                        id: tf_URL
                                        width: parent.width * 0.75
                                        anchors {
                                            right: parent.right
                                        }
                                        height: parent.height
                                        // no padding of the Controls 2 style, otherwise the text is clipped
                                        padding: 0
                                        verticalAlignment: TextInput.AlignVCenter
                                        font.pixelSize: Math.max(1, parent.height * 0.75)
                                        text: calSourceItem.modelData.hostURL
                                        background: Item { }
                                        selectionColor: Lcars.colorBlueLight
                                        selectedTextColor: Lcars.colorWhite
                                        color: Lcars.colorSky
                                        onEditingFinished: {
                                            CalendarManager.getListItemAt(calSourceItem.index).hostURL = tf_URL.text
                                        }

                                    }

                                    Text {
                                        anchors {
                                            top: parent.top
                                            bottom: parent.bottom
                                            left: parent.left
                                            right: tf_URL.left
                                            rightMargin: pageCalendar.horzSpacing
                                        }
                                        text: "URL:"
                                        verticalAlignment: Text.AlignVCenter
                                        horizontalAlignment: Text.AlignLeft
                                        font.family: Lcars.fontFamily
                                        font.capitalization: Font.AllUppercase
                                        font.pixelSize: Math.max(1, (height * 0.9))
                                        color: Lcars.colorLightgrey
                                    }
                                }
                                Item {
                                    id: item_CalendarUsername
                                    width: parent.width
                                    height: parent.itemHeight
                                    anchors.top: item_CalendarURL.bottom
                                    anchors.topMargin: pageCalendar.vertSpacing
                                    visible: (calSourceItem.modelData.calendarType === CalendarClient_CalDAV.E_CALENDAR_CALDAV)
                                    TextField {
                                        id: tf_Username
                                        width: parent.width * 0.75
                                        anchors {
                                            right: parent.right
                                        }
                                        height: parent.height
                                        // no padding of the Controls 2 style, otherwise the text is clipped
                                        padding: 0
                                        verticalAlignment: TextInput.AlignVCenter
                                        font.pixelSize: Math.max(1, parent.height * 0.75)
                                        text: (calSourceItem.modelData.calendarType === CalendarClient_CalDAV.E_CALENDAR_CALDAV) ? calSourceItem.modelData.username : ""
                                        background: Item { }
                                        selectionColor: Lcars.colorBlueLight
                                        selectedTextColor: Lcars.colorWhite
                                        color: Lcars.colorSky
                                        onEditingFinished: {
                                            if (CalendarManager.getListItemAt(calSourceItem.index).calendarType === CalendarClient_CalDAV.E_CALENDAR_CALDAV) {
                                                CalendarManager.getListItemAt(calSourceItem.index).username = tf_Username.text
                                            }
                                        }

                                    }

                                    Text {
                                        anchors {
                                            top: parent.top
                                            bottom: parent.bottom
                                            left: parent.left
                                            right: tf_Username.left
                                            rightMargin: pageCalendar.horzSpacing
                                        }
                                        text: "Username:"
                                        verticalAlignment: Text.AlignVCenter
                                        horizontalAlignment: Text.AlignLeft
                                        font.family: Lcars.fontFamily
                                        font.capitalization: Font.AllUppercase
                                        font.pixelSize: Math.max(1, (height * 0.9))
                                        color: Lcars.colorLightgrey
                                    }
                                }
                                Item {
                                    id: item_CalendarPassword
                                    width: parent.width
                                    height: parent.itemHeight
                                    anchors.top: item_CalendarUsername.bottom
                                    anchors.topMargin: pageCalendar.vertSpacing
                                    visible: (calSourceItem.modelData.calendarType === CalendarClient_CalDAV.E_CALENDAR_CALDAV)
                                    TextField {
                                        id: tf_Password
                                        echoMode: TextInput.Password
                                        width: parent.width * 0.75
                                        anchors {
                                            right: parent.right
                                        }
                                        height: parent.height
                                        // no padding of the Controls 2 style, otherwise the text is clipped
                                        padding: 0
                                        verticalAlignment: TextInput.AlignVCenter
                                        font.pixelSize: Math.max(1, parent.height * 0.75)
                                        text: (calSourceItem.modelData.calendarType === CalendarClient_CalDAV.E_CALENDAR_CALDAV) ? calSourceItem.modelData.password : ""
                                        background: Item { }
                                        selectionColor: Lcars.colorBlueLight
                                        selectedTextColor: Lcars.colorWhite
                                        color: Lcars.colorSky
                                        onEditingFinished: {
                                            if (CalendarManager.getListItemAt(calSourceItem.index).calendarType === CalendarClient_CalDAV.E_CALENDAR_CALDAV) {
                                                CalendarManager.getListItemAt(calSourceItem.index).password = tf_Password.text
                                            }
                                        }
                                    }

                                    Text {
                                        anchors {
                                            top: parent.top
                                            bottom: parent.bottom
                                            left: parent.left
                                            right: tf_Password.left
                                            rightMargin: pageCalendar.horzSpacing
                                        }
                                        text: "Password:"
                                        verticalAlignment: Text.AlignVCenter
                                        horizontalAlignment: Text.AlignLeft
                                        font.family: Lcars.fontFamily
                                        font.capitalization: Font.AllUppercase
                                        font.pixelSize: Math.max(1, (height * 0.9))
                                        color: Lcars.colorLightgrey
                                    }
                                }
                            }


                        }

                        Item {
                            id: item_CalendarStatus
                            anchors {
                                top: parent.top
                                topMargin: elbow_CalendarHeader.height - elbow_CalendarHeader.rowHeight
                                bottom: parent.bottom
                                right: parent.right
                            }
                            width: elbow_CalendarHeader.colWidth

                            LcarsBar {
                                id: btn_CalendarStatus
                                colorA: Lcars.colorLavenderLight
                                colorB: Lcars.colorLavender
                                anchors.fill: parent
                                MouseArea {
                                    anchors.fill: parent
                                    onPressed: {
                                        CalendarManager.getListItemAt(calSourceItem.index).startSynchronization()
                                        SoundPlayer.play("/sounds/208.wav")
                                    }
                                }

                                BusyIndicator {
                                    id: bi_SyncState
                                    running: (calSourceItem.modelData.syncState === CalendarClient.E_STATE_BUSY)
                                    anchors.fill: parent
                                    anchors.topMargin: text_CalendarStatus.height + pageCalendar.vertSpacing
                                    anchors.centerIn: parent
                                }
                                Image {
                                    visible: (calSourceItem.modelData.syncState === CalendarClient.E_STATE_ERROR)
                                    anchors.fill: bi_SyncState
                                    anchors.centerIn: bi_SyncState
                                    width: bi_SyncState.width
                                    height: bi_SyncState.height
                                    source: "qrc:///resources/icon_error.svg"
                                    fillMode: Image.PreserveAspectFit
                                    MouseArea {
                                        anchors.fill: parent
                                        onPressed: {
                                            // try to resolve error
                                            console.log("try to recover")
                                            CalendarManager.getListItemAt(calSourceItem.index).recover()
                                            SoundPlayer.play("/sounds/213.wav");
                                        }
                                    }
                                }
                                Text {
                                    id: text_CalendarStatus
                                        height: parent.height * 0.22
                                    x: pageCalendar.horzSpacing
                                    text: (calSourceItem.modelData.syncState === CalendarClient.E_STATE_BUSY) ? "STATUS: BUSY" : ((calSourceItem.modelData.syncState === CalendarClient.E_STATE_ERROR) ? "STATUS: ERROR" : "STATUS: IDLE")
                                    font.family: Lcars.fontFamily
                                    font.capitalization: Font.AllUppercase
                                    font.pixelSize: Math.max(1, (height * 0.9 * 1.3))
                                    color: Lcars.colorText
                                }

                            }

                        } // END: item_CalendarStatus

                    }

                } // END: comp_CalendarSource

                ListView {
                    id: lv_CalendarSources
                    interactive: false // disables scrolling
                    height: parent.height * 0.8
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    anchors.left: item_CalendarListScrollButtons.right
                    anchors.leftMargin: pageCalendar.horzSpacing
                    delegate: comp_CalendarSource
                    model: CalendarManager.listOfCalendars
                    focus: true
                    clip: true
                    spacing: pageCalendar.vertSpacing
                    snapMode: ListView.SnapToItem
                } // END: lv_CalendarSources


                Item {
                    id: item_CalendarListHeader
                    height: parent.height * 0.2 - pageCalendar.vertSpacing
                    width: lv_CalendarSources.width + btn_ScrollBack.width/2 + pageCalendar.horzSpacing
                    anchors.right: lv_CalendarSources.right
                    //clip: true

                    /*
                    LcarsCap {
                        colorA: Lcars.colorLavender
                        colorB: Lcars.colorLavenderLight
                        anchors.fill: parent
                        orientation: 1
                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: pageCalendar.horzSpacing*2 + btn_ScrollBack.width/2
                            verticalAlignment: Text.AlignTop
                            horizontalAlignment: Text.AlignLeft
                            text: lv_CalendarSources.count > 0 ? "CALENDAR " + (lv_CalendarSources.currentIndex+1) : ""
                            font.family: Lcars.fontFamily
                            font.pixelSize: Math.max(1, (height * 0.75 * 1.3))
                            color: Lcars.colorText
                        }
                    }
                    */

                    Rectangle {
                        color: Lcars.colorBackground
                        anchors.right: parent.right
                        anchors.bottom: elbow_CalendarHeader.bottom
                        width: elbow_CalendarHeader.colWidth
                        height: elbow_CalendarHeader.height - elbow_CalendarHeader.rowHeight
                    }

                    LcarsElbow {
                        id: elbow_CalendarHeader
                        colorA: Lcars.colorLavender
                        colorB: Lcars.colorLavenderLight
                        height: parent.height * 2
                        width: parent.width
                        rowHeight: parent.height
                        colWidth: lv_CalendarSources.height
                        bendRadius: height * 0.5
                        isMirrored: true
                    }

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: pageCalendar.horzSpacing*2 + btn_ScrollBack.width/2
                        verticalAlignment: Text.AlignTop
                        text: lv_CalendarSources.count > 0 ? ("CALENDAR " + (lv_CalendarSources.currentIndex+1)) : ""
                        font.family: Lcars.fontFamily
                        font.capitalization: Font.AllUppercase
                        font.pixelSize: Math.max(1, (height * 0.75 * 1.3))
                        color: Lcars.colorText
                    }

                    Rectangle {
                        color: Lcars.colorBackground
                        height: btn_ScrollBack.height * 2
                        width: btn_ScrollBack.width + pageCalendar.horzSpacing*2
                        radius: width/2
                        x: -width/2
                        y: -pageCalendar.vertSpacing + 1
                    }

                }


                Item {
                    id: item_CalendarListScrollButtons
                    width: elbow_MiddleRowRight.width - elbow_MiddleRowRight.colWidth - pageCalendar.horzSpacing
                    height: parent.height
                    LcarsCap {
                        id: btn_ScrollBack
                        colorA: Lcars.colorMauve
                        colorB: Lcars.colorMauveLight
                        width: parent.width * 0.7
                        anchors.right: parent.right
                        height: (parent.height - pageCalendar.vertSpacing) / 2
                        orientation: 0
                        fontFamily: Lcars.fontFamily
                        fontSizeFactor: 1
                        caption: "⇧"
                        onClicked: {
                            lv_CalendarSources.decrementCurrentIndex()
                            SoundPlayer.play("/sounds/single_scroll.wav")
                        }
                    }

                    LcarsCap {
                        id: btn_ScrollForward
                        colorA: Lcars.colorMauveLight
                        colorB: Lcars.colorMauve
                        width: parent.width * 0.7
                        anchors.right: parent.right
                        height: (parent.height - pageCalendar.vertSpacing) / 2
                        anchors.bottom: parent.bottom
                        orientation: 2
                        fontFamily: Lcars.fontFamily
                        fontSizeFactor: 1
                        caption: "⇩"
                        onClicked: {
                            lv_CalendarSources.incrementCurrentIndex()
                            SoundPlayer.play("/sounds/single_scroll.wav")
                        }
                    }
                }


            }

        }

    }

    Row {
        id: row_Middle
        spacing: pageCalendar.horzSpacing
        anchors {
            top: item_TopContent.bottom
            topMargin: pageCalendar.vertSpacing
        }
        height: pageCalendar.height * 0.09

        LcarsElbow {
            id: elbowMiddleLeft
            width: pageCalendar.width * 0.208     // 332.8 at 1600 px
            height: pageCalendar.height * 0.09
            bendRadius: elbowTopLeft.height * 0.4
            rowHeight: pageCalendar.rowHeight / 2
            colWidth: pageCalendar.colWidth
            colorA: Lcars.colorInactiveLight
            colorB: Lcars.colorInactive
            isMirrored: true
            rotation: 180
        }

        LcarsBar {
            width: firstRowBar.width
            height: pageCalendar.rowHeight / 2
            anchors.bottom: parent.bottom
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

    }

    Item {
        id: item_MiddleRowRight
        anchors {
            left: row_Middle.right
            leftMargin: pageCalendar.horzSpacing
            right: parent.right
            top: row_Middle.bottom
            topMargin: -pageCalendar.rowHeight / 2
        }
        height: pageCalendar.rowHeight / 2


        LcarsElbow {
            id: elbow_MiddleRowRight
            anchors.left: parent.left
            anchors.right: parent.right
            height: pageCalendar.height * 0.05
            bendRadius: height * 0.4
            rowHeight: pageCalendar.rowHeight / 2
            colWidth: width * 0.9
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
            isMirrored: true
        }

    }

    Item {
        id: item_EventListButtonArea
        anchors {
            left: parent.left
            top: item_CalendarArea.top
            bottom: parent.bottom
            leftMargin: pageCalendar.horzSpacing
            bottomMargin: pageCalendar.vertSpacing
        }
        width: (elbow_MiddleRowRight.width - elbow_MiddleRowRight.colWidth)
        Item {
            id: item_Top
            width: parent.width
            height: rect_EvtListHeader.height
            clip: true
            Rectangle {
                width: parent.width * 2
                height: parent.height * 2
                radius: width/2
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Lcars.colorInactiveLight}
                    GradientStop { position: 0.5; color: Lcars.colorInactive }
                    GradientStop { position: 1.0; color: Lcars.colorInactive }
                }
            }
        }

        Item {
            id: item_Bottom
            width: parent.width
            height: rect_EvtListFooter.height
            anchors.bottom: parent.bottom
            clip: true
            Rectangle {
                width: parent.width * 2
                height: parent.height * 2
                radius: width/2
                y: -height/2
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Lcars.colorInactive }
                    GradientStop { position: 0.5; color: Lcars.colorInactive }
                    GradientStop { position: 1.0; color: Lcars.colorInactiveLight }
                }
            }
        }

        Item {
            id: item_Middle
            anchors {
                left: parent.left
                right: parent.right
                top: item_Top.bottom
                topMargin: pageCalendar.vertSpacing
                bottom: item_Bottom.top
                bottomMargin: pageCalendar.vertSpacing
            }

            LcarsCap {
                id: btn_EventScrollBack
                colorA: Lcars.colorMauve
                colorB: Lcars.colorMauveLight
                width: parent.width
                height: (parent.height - pageCalendar.vertSpacing) / 2
                orientation: 0
                radiusFactor: 0
                fontFamily: Lcars.fontFamily
                fontSizeFactor: 0.6
                caption: "⇧"
                onClicked: {
                    if (lv_EventList.contentY >= (lv_EventList.height*0.3)) {
                        lv_EventList.contentY = lv_EventList.contentY - (lv_EventList.height*0.3)
                    } else {
                        lv_EventList.contentY = 0
                    }
                    SoundPlayer.play("/sounds/single_scroll.wav")
                }
            }
            LcarsCap {
                id: btn_EventScrollForward
                colorA: Lcars.colorMauveLight
                colorB: Lcars.colorMauve
                width: parent.width
                height: (parent.height - pageCalendar.vertSpacing) / 2
                anchors.bottom: parent.bottom
                orientation: 2
                radiusFactor: 0
                fontFamily: Lcars.fontFamily
                fontSizeFactor: 0.6
                caption: "⇩"
                onClicked: {
                    if (lv_EventList.contentY < (lv_EventList.contentHeight - lv_EventList.height) ) {
                        lv_EventList.contentY = lv_EventList.contentY + (lv_EventList.height*0.3)
                    } else {
                        lv_EventList.contentY = lv_EventList.contentHeight - lv_EventList.height
                    }
                    SoundPlayer.play("/sounds/single_scroll.wav")
                }
            }


        }

    }

    Item {
        id: item_EventArea
        anchors {
            top: item_CalendarArea.top
            bottom: parent.bottom
            left: item_EventListButtonArea.right
            right: item_CalendarArea.left
            rightMargin: pageCalendar.horzSpacing
            bottomMargin: pageCalendar.vertSpacing
        }


        Item {
            id: rect_EventList
            anchors.fill: parent

            LcarsBar {
                id: rect_EvtListHeader
                width: parent.width
                height: calendar.height * 0.15 + pageCalendar.vertSpacing
                colorA: Lcars.colorInactiveLight
                colorB: Lcars.colorInactive

                // day of the month as high as both lines right of it: the top
                // of its digits aligned with the capital letters of the day
                // name, its baseline with the baseline of the month (BarText)
                Row {
                    id: eventDateRow
                    anchors.fill: parent
                    anchors.leftMargin: pageCalendar.horzSpacing*3
                    spacing: pageCalendar.horzSpacing*3

                    readonly property real margin: height * 0.17      // above and below the texts
                    readonly property real capDay: height * 0.38      // capital letters of the day name
                    readonly property real gapLines: height * 0.1     // between the two lines
                    readonly property real capMonth: height * 0.25    // capital letters of the month
                    readonly property real baselineMonth: margin + capDay + gapLines + capMonth

                    Item {
                        width: eventDayLabel.paintedWidth
                        height: parent.height
                        BarText {
                            id: eventDayLabel
                            capHeight: eventDateRow.baselineMonth - eventDateRow.margin
                            anchors.baseline: parent.top
                            anchors.baselineOffset: eventDateRow.baselineMonth
                            text: calendar.selectedDate.getDate()
                            color: Lcars.colorBlack
                        }
                    }

                    Item {
                        width: Math.max(dayNameText.paintedWidth, monthText.paintedWidth)
                        height: parent.height
                        BarText {
                            id: dayNameText
                            capHeight: eventDateRow.capDay
                            anchors.baseline: parent.top
                            anchors.baselineOffset: eventDateRow.margin + eventDateRow.capDay
                            text: Qt.locale("en_GB").standaloneDayName(calendar.selectedDate.getDay(), Locale.LongFormat)
                            color: Lcars.colorBlack
                        }
                        BarText {
                            id: monthText
                            capHeight: eventDateRow.capMonth
                            anchors.baseline: parent.top
                            anchors.baselineOffset: eventDateRow.baselineMonth
                            text: Qt.locale("en_GB").standaloneMonthName(calendar.selectedDate.getMonth())
                                  + calendar.selectedDate.toLocaleDateString(Qt.locale("en_GB"), " yyyy")
                            color: Lcars.colorBlack
                        }
                    }
                }


            }

            Text {
                text: "NO EVENTS"
                color: Lcars.colorLightgrey
                anchors {
                    top: rect_EvtListHeader.bottom
                    left: parent.left
                    right: parent.right
                    bottom: rect_EvtListFooter.top
                }
                visible: !lv_EventList.visible
                anchors.margins: pageCalendar.horzSpacing
                font.family: Lcars.fontFamily
                font.capitalization: Font.AllUppercase
                font.pixelSize: Math.max(1, (height * 0.2))
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            ListView {
                id: lv_EventList
                interactive: false // disables scrolling
                anchors {
                    top: rect_EvtListHeader.bottom
                    topMargin: pageCalendar.vertSpacing
                    left: parent.left
                    leftMargin: pageCalendar.horzSpacing
                    right: parent.right
                    bottom: rect_EvtListFooter.top
                }
                visible: (count > 0)
                //model: CalendarManager.eventsForDate(calendar.selectedDate)

                headerPositioning: ListView.OverlayHeader
                clip: true
                spacing: pageCalendar.vertSpacing
                //snapMode: ListView.SnapToItem

                Behavior on contentY {
                    NumberAnimation { duration: 400 }
                }

                Connections {
                    target: CalendarManager
                    function onEventsUpdated() {
                        lv_EventList.model = CalendarManager.eventsForDate(calendar.selectedDate)
                    }
                    function onListOfCalendarsChanged() {
                        lv_EventList.model = CalendarManager.eventsForDate(calendar.selectedDate)
                    }
                }
                Connections {
                    target: calendar
                    function onSelectedDateChanged() {
                        lv_EventList.model = CalendarManager.eventsForDate(calendar.selectedDate)
                    }
                }


                delegate: Rectangle {
                    id: eventItem
                    required property var modelData
                    width: lv_EventList.width
                    height: eventItemColumn.height + pageCalendar.vertSpacing * 2
                    color: Lcars.colorBackground

                    // "13:37 - 14:37", "all-day" or "Starting 13:37"
                    function timeText() {
                        const start = eventItem.modelData.startDateTime
                        const end = eventItem.modelData.endDateTime
                        const startsAtMidnight = (start.getHours() === 0) && (start.getMinutes() === 0)
                        const endsAtDayEnd = ((end.getHours() === 0) && (end.getMinutes() === 0)) || ((end.getHours() === 23) && (end.getMinutes() === 59))
                        if (startsAtMidnight && endsAtDayEnd) {
                            return qsTr("all-day")
                        }
                        const startText = start.toLocaleTimeString(Qt.locale("en_GB"), Locale.ShortFormat)
                        if ((start.getHours() === end.getHours()) && (start.getMinutes() === end.getMinutes())) {
                            return qsTr("Starting %1").arg(startText)
                        }
                        return qsTr("%1 - %2").arg(startText).arg(end.toLocaleTimeString(Qt.locale("en_GB"), Locale.ShortFormat))
                    }

                    MouseArea {
                        anchors.fill: parent
                        onPressed: {
                            descriptionLabel.visible = !descriptionLabel.visible
                            SoundPlayer.play("/sounds/keyok1.wav")
                        }
                    }

                    LcarsBar {
                        id: evtImage
                        anchors.top: parent.top
                        width: 16
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: pageCalendar.vertSpacing
                        radius: width/2
                        colorA: Qt.lighter(colorB)
                        colorB: eventItem.modelData.color
                        rotation: descriptionLabel.visible ? 180 : 0 // TODO
                    }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Lcars.colorDarkgrey
                        anchors.bottom: parent.bottom
                    }

                    Column {
                        id: eventItemColumn
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.topMargin: pageCalendar.vertSpacing / 2
                        anchors.leftMargin: 20
                        anchors.right: parent.right
                        spacing: pageCalendar.vertSpacing / 2

                        Label {
                            id: nameLabel
                            width: parent.width
                            wrapMode: Text.Wrap
                            text: (eventItem.modelData.isCanceled ? qsTr("CANCELED: ") : "") + qsTr("%1: %2").arg(eventItem.modelData.calendarName).arg(eventItem.modelData.name)
                            font.pixelSize: Math.max(1, pageCalendar.height * 0.03)
                            font.strikeout: eventItem.modelData.isCanceled
                            color: eventItem.modelData.isCanceled ? Lcars.colorPrimeRed : Lcars.colorStratos
                        }

                        Label {
                            id: detailsLabel
                            width: parent.width
                            wrapMode: Text.Wrap
                            text: eventItem.timeText() + ((eventItem.modelData.location !== "") ? qsTr(", Location: %1").arg(eventItem.modelData.location) : "")
                            font.pixelSize: Math.max(1, pageCalendar.height * 0.02)
                            color: Lcars.colorLightgrey
                            font.strikeout: eventItem.modelData.isCanceled
                        }

                        Label {
                            id: descriptionLabel
                            width: parent.width
                            wrapMode: Text.Wrap
                            text: eventItem.modelData.description
                            font.pixelSize: Math.max(1, pageCalendar.height * 0.02)
                            color: Lcars.colorLightgrey
                            visible: false
                            font.strikeout: eventItem.modelData.isCanceled
                        }
                    }
                }
            }


            LcarsBar {
                id: rect_EvtListFooter
                width: parent.width
                height: Math.round(rect_EvtListHeader.height * 0.3)  // (was a quarter of the old day label)
                anchors.bottom: parent.bottom
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
            }

        } // END: rect_EventList

    }

    Item {
        id: item_CalendarArea
        anchors {
            top: item_MiddleRowRight.top
            bottom: parent.bottom
            right: parent.right
            topMargin: elbow_MiddleRowRight.height + pageCalendar.vertSpacing
            bottomMargin: pageCalendar.vertSpacing
        }
        width: elbow_MiddleRowRight.colWidth

        LcarsMonthCalendar {
            id: calendar
            anchors.fill: parent
            weekNumbersVisible: true
            gridColor: Lcars.colorDarkgrey
            dayOfWeekHeight: height * 0.05 + pageCalendar.vertSpacing
            selectedDate: new Date()
            property real stardate: (new Date(visibleYear, visibleMonth, 1)).valueOf() * 0.03167 / 1000000

            // day ("yyyy-MM-dd") -> indexes of calendars with events, for the visible weeks
            property var eventDays: ({})
            property int pendingEventDaysRequest: -1

            function refreshEventDays() {
                // generous range: covers every day the month grid can show
                var first = new Date(visibleYear, visibleMonth, 1 - 7)
                var last = new Date(visibleYear, visibleMonth, 1 + 49)
                // computed in a worker thread, the result arrives via onEventDaysReady
                pendingEventDaysRequest = CalendarManager.requestEventDaysInRange(
                            Qt.formatDate(first, "yyyy-MM-dd"), Qt.formatDate(last, "yyyy-MM-dd"))
            }

            Component.onCompleted: refreshEventDays()

            Connections {
                target: CalendarManager
                function onEventsUpdated() { calendar.refreshEventDays() }
                function onListOfCalendarsChanged() { calendar.refreshEventDays() }
                function onEventDaysReady(requestId, days) {
                    // ignore results of outdated requests (e.g. after fast PREV/NEXT)
                    if (requestId === calendar.pendingEventDaysRequest) {
                        calendar.eventDays = days
                    }
                }
            }

            onVisibleMonthChanged: {
                CalendarManager.date = new Date(calendar.visibleYear, calendar.visibleMonth, 1)
                refreshEventDays()
            }
            onVisibleYearChanged: {
                CalendarManager.date = new Date(calendar.visibleYear, calendar.visibleMonth, 1)
                refreshEventDays()
            }
            onSelectedDateChanged: {
                SoundPlayer.play("/sounds/keyok2.wav")
            }

            dayOfWeekDelegate: Component {
                Item {
                    id: dayOfWeekItem
                    required property string shortName
                    LcarsBar {
                        anchors.fill: parent
                        anchors.topMargin: pageCalendar.vertSpacing
                        colorA: Lcars.colorInactive
                        colorB: Lcars.colorInactiveLight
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

            weekNumberHeader: Component {
                Item {
                    // corner between the day names and the week numbers,
                    // rounded at the top left (outer corner of the calendar)
                    LcarsBar {
                        anchors.fill: parent
                        anchors.topMargin: pageCalendar.vertSpacing
                        anchors.bottomMargin: calendar.gridSpacing
                        topLeftRadius: Math.min(width, height) * 0.8
                        colorA: Lcars.colorInactive
                        colorB: Lcars.colorInactiveLight
                    }
                }
            }

            navigationBar: Component {
                Item {
                    LcarsBar {
                        id: previousMonth
                        height: parent.height
                        width: elbow_CalendarHeader.colWidth
                        colorA: Lcars.colorLavenderLight
                        colorB: Lcars.colorLavender
                        Text {
                            text: "PREV"
                            anchors.fill: parent
                            anchors.leftMargin: pageCalendar.horzSpacing
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignLeft
                            font.family: Lcars.fontFamily
                            font.capitalization: Font.AllUppercase
                            font.pixelSize: Math.max(1, (parent.height * 0.7 * 1.3))
                            color: Lcars.colorText
                        }
                        MouseArea {
                            anchors.fill: parent
                            onPressed: {
                                calendar.showPreviousMonth()
                                SoundPlayer.play("/sounds/204.wav")
                            }
                        }
                    }

                    LcarsBar {
                        id: dateText
                        colorA: Lcars.colorInactiveLight
                        colorB: Lcars.colorInactive
                        height: parent.height
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: previousMonth.right
                        anchors.leftMargin: pageCalendar.horzSpacing
                        anchors.right: nextMonth.left
                        anchors.rightMargin: pageCalendar.horzSpacing
                        Text {
                            text: calendar.title
                            font.family: Lcars.fontFamily
                            font.pixelSize: Math.max(1, (parent.height * 0.7 * 1.3))
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                            anchors.fill: parent
                        }
                    }

                    LcarsBar {
                        id: nextMonth
                        height: parent.height
                        width: elbow_CalendarHeader.colWidth
                        anchors.right: parent.right
                        colorA: Lcars.colorLavenderLight
                        colorB: Lcars.colorLavender
                        Text {
                            text: "NEXT"
                            anchors.fill: parent
                            anchors.rightMargin: pageCalendar.horzSpacing
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignRight
                            font.family: Lcars.fontFamily
                            font.capitalization: Font.AllUppercase
                            font.pixelSize: Math.max(1, (parent.height * 0.7 * 1.3))
                            color: Lcars.colorText
                        }
                        MouseArea {
                            anchors.fill: parent
                            onPressed: {
                                calendar.showNextMonth()
                                SoundPlayer.play("/sounds/204.wav")
                            }
                        }
                    }
                }
            }

            weekNumberDelegate: Component {
                Item {
                    id: weekNumberItem
                    required property int weekNumber
                    LcarsBar {
                        anchors.fill: parent
                        colorA: Lcars.colorInactive
                        colorB: Lcars.colorInactiveLight
                        Text {
                            text: weekNumberItem.weekNumber
                            font.family: Lcars.fontFamily
                            font.pixelSize: Math.max(1, (parent.height * 0.3 * 1.3))
                            color: Lcars.colorBlack
                            x: pageCalendar.horzSpacing
                        }
                    }
                }
            }

            dayDelegate: Component {
                Item {
                    id: thisItem
                    required property date date
                    required property int month
                    readonly property bool selected: calendar.isSelected(date)
                    readonly property bool visibleMonth: (month === calendar.visibleMonth)

                    Rectangle {
                        anchors.fill: parent
                        border.color: "transparent"
                        color: thisItem.selected ? Lcars.colorYellow : Lcars.colorBackground
                        anchors.margins: thisItem.selected ? -1 : 0
                    }

                    Text {
                        id: dayDelegateText
                        text: thisItem.date.getDate()
                        anchors {
                            top: parent.top
                            bottom: parent.bottom
                            left: parent.left
                            margins: 4
                        }
                        width: parent.width / 3
                        font.bold: thisItem.visibleMonth
                        font.family: Lcars.fontFamily
                        font.pixelSize: Math.max(1, (parent.height * 0.5 * 1.3))
                        color: thisItem.selected ? Lcars.colorBlack : thisItem.visibleMonth ? Lcars.colorWhite : Lcars.colorDarkgrey
                    }

                    Grid  {
                        id: thisGrid
                        anchors {
                            top: parent.top
                            bottom: parent.bottom
                            left: dayDelegateText.right
                            right: parent.right
                        }

                        anchors.margins: 4
                        columns: 2
                        rows: 4
                        spacing: 4
                        readonly property real itemWidth: (thisGrid.width - (thisGrid.spacing*thisGrid.columns))/thisGrid.columns
                        readonly property real itemHeight: (thisGrid.height - (thisGrid.spacing*thisGrid.rows))/thisGrid.rows

                        Repeater {
                            id: rep_DayCalendars
                            // indexes of the calendars with events on this day
                            model: calendar.eventDays[Qt.formatDate(thisItem.date, "yyyy-MM-dd")] || []
                            delegate: LcarsBar {
                                required property int modelData
                                width: thisGrid.itemWidth
                                height: thisGrid.itemHeight
                                colorA: Qt.lighter(colorB)
                                colorB: CalendarManager.getListItemAt(modelData).color
                            }
                        }
                    }
                }
            }
        }
    }

}
