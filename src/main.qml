/**
* @file main.qml
*
* @brief Main QML file of LCARS terminal application.
* @author Cypax
**/
//import Qt 4.7
pragma ComponentBehavior: Bound

import QtQuick 2.4
import QtQuick.Window 2.2
import QtQuick.Controls
import LCARS 1.0
import LCARSterm
import GUI_Templates 1.0


/**
 * @brief The screenRect shows the GUI either in 16:9 aspect ratio
 * or stretched or with black areas at left/right or top/bottom.
 *
 * This black rectangle is intended to fill the entire screen. The LCARS application is
 * designed for a 16:9 screen aspect ratio. When the size of the screenRect has changed,
 * the actual aspect ratio is (re-)calculated and the child rectangle rootRect is either
 * stretched accordingly or centered within the screenRect while showing unused black areas
 * on left/right or on top/bottom.
**/
ApplicationWindow {
    id: screenRect

    // Start with the final size: some pages don't adapt completely when the window
    // size changes after they have been created.
    width: noWindowSystem ? Screen.width : 1600
    height: noWindowSystem ? Screen.height : 900
    /*
    width: 800
    height: 480
    */

    visible: true
    // Without a window system (eglfs/linuxfb on the Raspberry Pi) the window always
    // covers the whole screen, so the GUI must be laid out for the screen size.
    readonly property bool noWindowSystem: (Qt.platform.pluginName === "eglfs") || (Qt.platform.pluginName === "linuxfb")
    visibility: (AppSettings.showFullscreen || noWindowSystem) ? Window.FullScreen : Window.Windowed

    color: Lcars.colorBackground

    title: AppInfo.applicationTitle + " " + AppInfo.version

    function sizeChanged() {
        var screenAspectRatio = screenRect.width / screenRect.height;
        if (screenAspectRatio > (1.78 + 0.2))
        {
            // aspect ratio differs too much from 16:9 ratio - GUI will show black bars on left/right
            //console.debug("black bars left/right: "+screenAspectRatio+" "+screenRect.width+"x"+screenRect.height);
            rootRect.height = screenRect.height;
            rootRect.width = screenRect.height * 1.78;
            rootRect.x = (screenRect.width - rootRect.width) / 2;
            rootRect.y = 0;
        }
        else if (screenAspectRatio < (1.78 - 0.2))
        {
            // aspect ratio differs too much from 16:9 ratio - GUI will show black bars on top/bottom
            //console.debug("black bars top/bottom: "+screenAspectRatio+" "+screenRect.width+"x"+screenRect.height);
            rootRect.width = screenRect.width;
            rootRect.height = screenRect.width / 1.78;
            rootRect.x = 0;
            rootRect.y = (screenRect.height - rootRect.height) / 2;
        }
        else
        {
            // GUI will be stretched to fit into screen
            //console.debug("stretching: "+screenAspectRatio+" "+screenRect.width+"x"+screenRect.height);
            rootRect.width = screenRect.width
            rootRect.height = screenRect.height
            rootRect.x = 0;
            rootRect.y = 0;
        }
    }


    onHeightChanged: {
        testTimer.restart()
    }


    onWidthChanged: {
        testTimer.restart()
    }


    Component.onCompleted: {
        // set the size right away, so the GUI is visible from the first frame;
        // the timer only handles later size changes
        screenRect.sizeChanged()
        rootRect.startTime = Date.now()
    }

    // Start creating the pages once the loading screen is really on the screen.
    // Creating them blocks the GUI thread for a while (several seconds on a
    // Raspberry Pi); the stars of the loading screen keep turning meanwhile,
    // because they are animated on the render thread.
    onFrameSwapped: {
        if (!rootRect.loadPages && !startLoadingTimer.running) {
            startLoadingTimer.start()
        }
    }

    Timer {
        id: startLoadingTimer
        interval: 50
        onTriggered: {
            rootRect.loadPages = true   // creates all pages (synchronously)
            idleTimer.lastTick = Date.now()
            idleTimer.start()
        }
    }

    // After creating the pages, there is still a lot to do for a while (first
    // MPD queue, calendar, weather data and images, ...), which blocks the GUI
    // thread. Keep the loading screen until the GUI thread is idle again:
    // this timer ticks on time only when nothing else is running. Then the
    // menu animation runs smoothly.
    Timer {
        id: idleTimer
        interval: 100
        repeat: true
        property double lastTick: 0
        property int calmTicks: 0
        onTriggered: {
            var now = Date.now()
            var lag = now - idleTimer.lastTick - idleTimer.interval
            idleTimer.lastTick = now
            idleTimer.calmTicks = (lag < 40) ? idleTimer.calmTicks + 1 : 0
            var shownFor = now - rootRect.startTime
            // idle for half a second and shown for at least one second,
            // but never longer than 20 seconds
            if (((idleTimer.calmTicks >= 5) && (shownFor >= 1000)) || (shownFor > 20000)) {
                idleTimer.stop()
                pageIntro.close()
            }
        }
    }

    Timer {
        id: testTimer
        running: false
        repeat: false
        interval: 500
        onTriggered: {
            testTimer.stop()
            screenRect.sizeChanged()
        }
    }

    /**
     * @brief Parent rectangle for all GUI pages.
     *
     * The rootRect handles all GUI signals of its child elements.
    **/
    Rectangle {
        id: rootRect
        color: Lcars.colorBackground

        property alias groupCount: lm_PageGroups.count
        property bool loadPages: false  // see screenRect.onFrameSwapped
        property double startTime: 0

        ListModel {
            id: lm_PageGroups

            ListElement {
                name: "Information"
                pages: []
            }
            ListElement {
                name: "Entertainment"
                pages: [
                    ListElement {
                        template: "qrc:///module_MPDClient/page_MPDClient.qml"
                        jumpToPages: "Timer|Clock"
                    },
                    ListElement {
                        template: "qrc:///module_Movies/page_Movies.qml"
                        jumpToPages: "MPD Client"
                    }
                ]
            }
            ListElement {
                name: "Tools"
                pages: [
                    ListElement {
                        template: "qrc:///module_Timer/page_Timer.qml"
                        jumpToPages: "Clock|MPD Client"
                    }
                ]
            }

            Component.onCompleted: {
                lm_PageGroups.get(0).pages.append( {"template":"qrc:///module_WeatherForecast/page_Weather.qml", "jumpToPages":"Calendar|MPD Client"} )
                lm_PageGroups.get(0).pages.append( {"template":"qrc:///module_Clock/page_Clock.qml", "jumpToPages":"Calendar|Timer|MPD Client|Movies"} )
                lm_PageGroups.get(0).pages.append( {"template":"qrc:///module_Calendar/page_Calendar.qml", "jumpToPages":"Clock|MPD Client"} )
                lm_PageGroups.get(0).pages.append( {"template":"qrc:///module_Engineering/page_Engineering.qml", "jumpToPages":"Clock|Calendar|Weather|MPD Client|Movies"} )
                // only if built with BlueZ (Linux), not on Windows
                if (Bluetooth.supported) {
                    lm_PageGroups.get(1).pages.append( {"template":"qrc:///module_Bluetooth/page_Bluetooth.qml", "jumpToPages":"MPD Client"} )
                }
            }


        }

        function getGroupCaption(groupIndex) {
            if ((lm_PageGroups.count > 0) && (groupIndex >= 0) && (groupIndex < lm_PageGroups.count)) {
                return lm_PageGroups.get(groupIndex).name
            } else {
                console.log("ERROR: invalid index")
                return ""
            }
        }

        // The group "Tools" (timer page) shows "01 ADD TIMER" and the set up
        // timers as menu entries instead of its pages.
        readonly property string timerGroupName: "Tools"
        function isTimerGroup(groupIndex) {
            return (groupIndex >= 0) && (groupIndex < lm_PageGroups.count)
                    && (lm_PageGroups.get(groupIndex).name === rootRect.timerGroupName)
        }
        function timerGroupIndex() {
            for (var i = 0; i < lm_PageGroups.count; i++) {
                if (lm_PageGroups.get(i).name === rootRect.timerGroupName) return i
            }
            return -1
        }

        // "01 ADD TIMER" can not be selected if there are already three timers
        function isMenuItemSelectable(groupIndex, pageIndex) {
            return !(rootRect.isTimerGroup(groupIndex) && (pageIndex === 0) && !KitchenTimers.canAdd)
        }

        // shows the timer page with a timer, or with timerId -1 a new timer
        function showTimer(timerId) {
            var groupIndex = rootRect.timerGroupIndex()
            if (groupIndex < 0) return
            var loader = rootRect.pageLoader(groupIndex, 0)
            rootRect.hideAllPages()
            pageMenu.deselectMenu()
            pageMenu.visible = false
            if (loader.item !== null) {
                if (timerId < 0) {
                    loader.item.newTimer()
                } else {
                    loader.item.timerId = timerId
                }
            }
            loader.visible = true
        }

        function getGroupItemCount(groupIndex) {
            if (rootRect.isTimerGroup(groupIndex)) {
                return 1 + KitchenTimers.count
            }
            if ((lm_PageGroups.count > 0) && (groupIndex >= 0) && (groupIndex < lm_PageGroups.count)) {
                return lm_PageGroups.get(groupIndex).pages.count
            } else {
                console.log("ERROR: invalid index")
                return 0
            }
        }

        function getPageCaption(groupIndex, pageIndex) {
            if (rootRect.isTimerGroup(groupIndex)) {
                if (pageIndex === 0) return "01 ADD TIMER"
                var timerList = KitchenTimers.timers
                return (pageIndex - 1 < timerList.length) ? timerList[pageIndex - 1].label : ""
            }
            if ((repeater_Groups.count > 0) && (groupIndex >= 0) && (groupIndex < repeater_Groups.count)) {
                if (((repeater_Groups.itemAt(groupIndex) as Repeater).count > 0) && (pageIndex >= 0) && (pageIndex < (repeater_Groups.itemAt(groupIndex) as Repeater).count)) {
                    var pageItem = rootRect.pageLoader(groupIndex, pageIndex).item
                    return (pageItem !== null) ? pageItem.caption : ""
                } else {
                    console.log("ERROR: invalid index")
                    return ""
                }
            } else {
                console.log("ERROR: invalid index")
                return ""
            }

        }

        function hideAllPages() {
            for (var groupIndex = 0; groupIndex < repeater_Groups.count; groupIndex++) {
                for (var pageIndex = 0; pageIndex < (repeater_Groups.itemAt(groupIndex) as Repeater).count; pageIndex++) {
                    rootRect.pageLoader(groupIndex, pageIndex).visible = false
                }
            }
        }

        // Loader of a GUI page; a statement must not start with "(" (no automatic semicolon in JS)
        function pageLoader(groupIndex, pageIndex) {
            return (repeater_Groups.itemAt(groupIndex) as Repeater).itemAt(pageIndex) as Loader
        }

        function showPageByCaption(pageCaption) {
            var canBreak = false
            for (var groupIndex = 0; groupIndex < repeater_Groups.count; groupIndex++) {
                if (canBreak) break
                for (var pageIndex = 0; pageIndex < (repeater_Groups.itemAt(groupIndex) as Repeater).count; pageIndex++) {
                    var pageItem = rootRect.pageLoader(groupIndex, pageIndex).item
                    if ((pageItem !== null) && (pageItem.caption === pageCaption)) {
                        canBreak = true
                        rootRect.pageLoader(groupIndex, pageIndex).visible = true
                    }

                    if (canBreak) break
                }
            }
        }

        function showPageByIndex(groupIndex, pageIndex) {
            if ((repeater_Groups.count > 0) && (groupIndex >= 0) && (groupIndex < repeater_Groups.count)) {
                if (((repeater_Groups.itemAt(groupIndex) as Repeater).count > 0) && (pageIndex >= 0) && (pageIndex < (repeater_Groups.itemAt(groupIndex) as Repeater).count)) {
                    rootRect.pageLoader(groupIndex, pageIndex).visible = true
                } else {
                    console.log("ERROR: invalid index")
                }
            } else {
                console.log("ERROR: invalid index")
            }
        }

        Repeater {
            id: repeater_Groups
            model: lm_PageGroups
            anchors.fill: parent

            delegate: Repeater {
                anchors.fill: parent
                id: repeater_Pages
                required property int index

                // The pages list model itself (not just its count): appending a page
                // then adds one delegate instead of re-creating all pages of the group.
                model: lm_PageGroups.get(index).pages
                property int groupIndex: index
                delegate: Loader {
                    id: loader_Item
                    required property int index
                    required property string template
                    required property string jumpToPages
                    anchors.fill: parent
                    source: loader_Item.template
                    active: rootRect.loadPages
                    visible: false
                    onLoaded: {
                        console.log("item " + loader_Item.template + " loaded")
                        item.jumpToPages = loader_Item.jumpToPages
                    }

                    Connections {
                        target: loader_Item.item
                        function onMenuRequest() {
                            rootRect.hideAllPages()
                            pageMenu.deselectMenu()
                            pageMenu.visible = true
                        }
                        function onPageRequest(pageCaption) {
                            if (pageCaption === "Timer") {
                                // jump button "NEXT TIMER" / "ADD TIMER"
                                rootRect.showTimer(KitchenTimers.nextTimerId)
                                return
                            }
                            rootRect.hideAllPages()
                            pageMenu.deselectMenu()
                            rootRect.showPageByCaption(pageCaption)
                        }
                        function onPopupRequest() {
                            rootRect.hideAllPages()
                            pageMenu.deselectMenu()
                            pageMenu.visible = false
                            rootRect.showPageByIndex(repeater_Pages.groupIndex, loader_Item.index)
                        }

                    }
                }

            }
        }

        PageMenu {
            id: pageMenu
            menuProvider: rootRect
            caption: "Menu"
            subheading: "Main menu"
            visible: false  // shown when the loading screen has finished
            onSelectedMenuItem: (group, index) => {
                if ((group > 0) && (index > -1) && rootRect.isTimerGroup(group-1)) {
                    if (index === 0) {
                        if (KitchenTimers.canAdd) {
                            rootRect.showTimer(-1)
                        } else {
                            pageMenu.deselectMenu()
                            SoundPlayer.play("/sounds/denybeep4.wav") // already three timers
                        }
                    } else {
                        var timerList = KitchenTimers.timers
                        if (index - 1 < timerList.length) {
                            rootRect.showTimer(timerList[index - 1].id)
                        }
                    }
                    return
                }
                if ((group > 0) && (index > -1)) {
                    var aItem = (repeater_Groups.itemAt(group-1) as Repeater).itemAt(index)
                    if (null !== aItem) {
                        rootRect.hideAllPages()
                        pageMenu.deselectMenu()
                        pageMenu.visible = false
                        aItem.visible = true
                    }
                }
            }
        }

        // remaining time of the next running timer, top right on the menu
        // (the clock and music page show it in their own top bar)
        NextTimerDisplay {
            visible: (remaining >= 0) && pageMenu.visible
            height: Math.round(rootRect.height / 30)   // rowHeight of the menu: its top bar
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.rightMargin: height * 2            // keep the rounded end of the bar visible
            onClicked: rootRect.showTimer(KitchenTimers.nextRunningId)
        }

        PageIntro {
            id: pageIntro
            anchors.fill: parent
            onFinished: {
                pageMenu.visible = true
                // from now on: countdown sounds and showing expired timers
                KitchenTimers.setActive(true)
            }
        }
    }
}
