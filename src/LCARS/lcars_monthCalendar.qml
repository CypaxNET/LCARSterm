/**
* @file lcars_monthCalendar.qml
*
* @brief LCARS month calendar based on the Qt 6 calendar controls
*        (MonthGrid, DayOfWeekRow, WeekNumberColumn).
*
* Replaces the Calendar/CalendarStyle of QtQuick.Controls 1, which no longer
* exists in Qt 6. The look is defined by the using page through the delegate
* properties below.
*
* Delegates get their data as required properties:
*  - dayDelegate:        date (date), month (int), today (bool)
*  - dayOfWeekDelegate:  day (int), shortName (string), longName (string)
*  - weekNumberDelegate: weekNumber (int)
*  - navigationBar, weekNumberHeader: no data, refer to the calendar by its id
*
* @author Cypax
**/
import QtQuick
import QtQuick.Controls

Item {
    id: root

    property date selectedDate: new Date()
    property int visibleMonth: 0
    property int visibleYear: 2000

    property bool weekNumbersVisible: false
    property color gridColor: "transparent"
    property real gridSpacing: 1
    property real navigationBarHeight: height * 0.1
    property real dayOfWeekHeight: height * 0.05 + 1
    property real weekNumberWidth: width * 0.06

    property Component navigationBar: null
    property Component weekNumberHeader: null
    property Component dayOfWeekDelegate: null
    property Component weekNumberDelegate: null
    property Component dayDelegate: null

    readonly property string title: Qt.locale("en_GB").standaloneMonthName(visibleMonth, Locale.LongFormat) + " " + visibleYear

    signal clicked(date date)

    function showPreviousMonth() {
        if (visibleMonth === 0) { visibleMonth = 11; visibleYear-- } else { visibleMonth-- }
    }

    function showNextMonth() {
        if (visibleMonth === 11) { visibleMonth = 0; visibleYear++ } else { visibleMonth++ }
    }

    function isSelected(d) {
        return (d.getFullYear() === selectedDate.getFullYear())
            && (d.getMonth() === selectedDate.getMonth())
            && (d.getDate() === selectedDate.getDate())
    }

    // Like the old Calendar: selecting a date shows its month.
    onSelectedDateChanged: {
        visibleMonth = selectedDate.getMonth()
        visibleYear = selectedDate.getFullYear()
    }
    Component.onCompleted: {
        visibleMonth = selectedDate.getMonth()
        visibleYear = selectedDate.getFullYear()
        // not directly: this may still be part of the asynchronous loading
        _completeTimer.start()
    }

    property bool _completed: false
    Timer {
        id: _completeTimer
        interval: 0
        onTriggered: root._completed = true
    }

    readonly property real _leftColumnWidth: weekNumbersVisible ? weekNumberWidth + gridSpacing : 0

    Loader {
        id: navLoader
        width: parent.width
        height: (root.navigationBar !== null) ? root.navigationBarHeight : 0
        sourceComponent: root.navigationBar
    }

    // The day/week grid is only created after the calendar has been created
    // completely (one event loop cycle later) and has a size. When the page is
    // loaded asynchronously, the cells of MonthGrid and WeekNumberColumn are
    // created asynchronously as well - after the grid has already set the cell
    // sizes - and stay tiny or invisible.
    Loader {
        id: contentLoader
        anchors.top: navLoader.bottom
        anchors.bottom: parent.bottom
        width: parent.width
        active: root._completed && (root.width > 0) && (root.height > 0)
        sourceComponent: Item {
            Item {
                id: headerRow
                anchors.top: parent.top
                width: parent.width
                height: root.dayOfWeekHeight

                Loader {
                    width: root.weekNumberWidth
                    height: parent.height
                    active: root.weekNumbersVisible
                    sourceComponent: root.weekNumberHeader
                }

                DayOfWeekRow {
                    x: root._leftColumnWidth
                    width: parent.width - x
                    height: parent.height
                    locale: Qt.locale("en_GB")
                    spacing: root.gridSpacing
                    // all four explicitly: the style sets some of them itself (e.g. topPadding: 6),
                    // these would win over "padding" and the cells would be smaller than the row
                    padding: 0
                    topPadding: 0
                    bottomPadding: 0
                    leftPadding: 0
                    rightPadding: 0
                    background: null
                    delegate: (root.dayOfWeekDelegate !== null) ? root.dayOfWeekDelegate : defaultDayOfWeek
                }
            }

            Rectangle {
                id: gridArea
                anchors.top: headerRow.bottom
                anchors.bottom: parent.bottom
                width: parent.width
                color: "transparent"

                // grid lines only behind the days, not behind the week numbers
                Rectangle {
                    x: grid.x
                    width: grid.width
                    height: grid.height
                    color: root.gridColor
                }

                WeekNumberColumn {
                    visible: root.weekNumbersVisible
                    width: root.weekNumberWidth
                    height: parent.height
                    month: root.visibleMonth
                    year: root.visibleYear
                    locale: Qt.locale("en_GB")
                    spacing: root.gridSpacing
                    // all four explicitly: the style sets some of them itself (e.g. topPadding: 6),
                    // these would win over "padding" and the cells would be smaller than the row
                    padding: 0
                    topPadding: 0
                    bottomPadding: 0
                    leftPadding: 0
                    rightPadding: 0
                    background: null
                    delegate: (root.weekNumberDelegate !== null) ? root.weekNumberDelegate : defaultWeekNumber
                }

                MonthGrid {
                    id: grid
                    x: root._leftColumnWidth
                    width: parent.width - x
                    height: parent.height
                    month: root.visibleMonth
                    year: root.visibleYear
                    locale: Qt.locale("en_GB")
                    spacing: root.gridSpacing
                    // all four explicitly: the style sets some of them itself (e.g. topPadding: 6),
                    // these would win over "padding" and the cells would be smaller than the row
                    padding: 0
                    topPadding: 0
                    bottomPadding: 0
                    leftPadding: 0
                    rightPadding: 0
                    background: null
                    delegate: (root.dayDelegate !== null) ? root.dayDelegate : defaultDay
                    onClicked: (date) => {
                        root.selectedDate = date
                        root.clicked(date)
                    }
                }
            }
        }
    }

    // --- fallback delegates ----------------------------------------------------
    Component {
        id: defaultDay
        Text {
            required property date date
            text: date.getDate()
            color: "white"
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
    Component {
        id: defaultDayOfWeek
        Text {
            required property string shortName
            text: shortName
            color: "white"
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
    Component {
        id: defaultWeekNumber
        Text {
            required property int weekNumber
            text: weekNumber
            color: "white"
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
}
