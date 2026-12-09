/**
* @file page_Menu.qml
*
* @brief A GUI page to display the application main menu.
* @author Cypax
**/

//import "helperFunctions.js" as HelperFunctions
pragma ComponentBehavior: Bound

import QtQuick 2.4
import LCARS 1.0
import GUI_Templates 1.0
import LCARSterm

/**
 * @brief This menu page is shon upon start of the application.
 *
 * This page provides the user a main menu to select one of the available GUI pages.
 * @note: If a page has been selected by the user, a corresponding signal is emitted
 * which is intended to be handled by the page's user (main.qml).
 * The menu entries come from menuProvider, see there.
**/
Page {
    id: pageMain

    caption: "Menu"
    subheading: "Main menu page"

    // signal for selectable GUI pages
    signal selectedMenuItem(int group, int index)

    // Provides the groups and entries of the menu (main.qml: its root item).
    // It has to provide:
    //   groupCount                     number of groups
    //   getGroupCaption(group)         caption of a group
    //   getGroupItemCount(group)       number of entries of a group
    //   getPageCaption(group, index)   caption of an entry
    //   isTimerGroup(group)            group of the kitchen timers (entries without leading numbers)
    //   isMenuItemSelectable(group, index)  false: entry can not be selected (deny sound)
    // (group: 0 = first group)
    required property var menuProvider

    property int btnHeight: (pageMain.height - elbowTopLeft.height - elbowBottomLeft.height - pageMain.vertSpacing*(3 + pageMain.menuProvider.groupCount) - buttonEscape.height*2) / pageMain.menuProvider.groupCount

    property int section1Width: pageMain.width * 0.35
    property int section2Width: pageMain.width * 0.15

    property bool doneOnce: false


    states: [
        State {
            name: "state_start"
            PropertyChanges { pageMain.opacity: 1 }
        },
        State {
            name: "state_fadedIn"
            PropertyChanges { pageMain.opacity: 1 }
        }
    ]

    transitions: [
        Transition {
            from: "state_start"; to: "state_fadedIn"
            SequentialAnimation {
                    PropertyAnimation { target: null ; property: ""; duration: 500; easing.type: Easing.Linear }
                    //ScriptAction { script: SoundPlayer.play("/sounds/231.wav") }
                    ScriptAction { script: introTimer.start() }
                    PropertyAnimation { target: pageMain; property: "opacity"; duration: 1714  }
                    PropertyAnimation { target: null ; property: ""; duration: 500; easing.type: Easing.Linear }

            }
        }
    ]

    state: "state_start"

    onVisibleChanged: {
        if ( (true == visible) && (false == doneOnce)) {
            doneOnce = true
            pageMain.state = "state_fadedIn"
        }
    }


    Component.onCompleted: {
        // start the intro animation only when the menu is shown (it is hidden
        // while the loading screen is visible)
        if (visible && (false == doneOnce)) {
            state = "state_fadedIn"
            doneOnce = true
        }
    }

    function deselectMenu() {
        menuItemsList.selectedItemIndex = -1
    }

    Row {
        id: upperRow
        spacing: pageMain.horzSpacing

        LcarsElbow {
            id: elbowTopLeft
            width: pageMain.colWidth * 1.3
            height: pageMain.height * 0.1
            bendRadius: elbowTopLeft.height * 0.4
            rowHeight: pageMain.rowHeight
            colWidth: pageMain.colWidth
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        LcarsBar {
            id: firstRowBar
            width: pageMain.width * 0.08
            height: pageMain.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        Item {
            height: pageMain.rowHeight
            width: captionText.paintedWidth
            // capital letters exactly as high as the bar (BarText)
            BarText {
                id: captionText
                anchors.baseline: parent.bottom
                text: AppInfo.applicationTitle
                color: Lcars.colorPagetitle
            }
        }

        LcarsBar {
            width: pageMain.section1Width - firstRowBar.width - captionText.paintedWidth - pageMain.horzSpacing*2
            height: pageMain.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        LcarsBar {
            id: lastRowBar
            width: pageMain.section2Width - pageMain.horzSpacing
            height: pageMain.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        LcarsCap {
            width: pageMain.width - x
            height: pageMain.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
            orientation: 1
        }
    }

    Column {
        id: buttonColumn
        width: pageMain.colWidth
        y: elbowTopLeft.height + pageMain.vertSpacing
        spacing: pageMain.vertSpacing
        property int selectedGroup: -1
        readonly property bool timerGroupSelected: (selectedGroup !== -1) && pageMain.menuProvider.isTimerGroup(selectedGroup-1)

        // the entries of the timer group change with the timers
        Connections {
            target: KitchenTimers
            function onTimersChanged() {
                if (buttonColumn.timerGroupSelected) {
                    menuItemsList.setItemCount(pageMain.menuProvider.getGroupItemCount(buttonColumn.selectedGroup-1))
                }
            }
        }

        onSelectedGroupChanged: {
            if (selectedGroup !== -1) {
                menuItemsList.setItemCount(pageMain.menuProvider.getGroupItemCount(selectedGroup-1))
                listBrace.relatedButton = menuButtonRepeater.itemAt(selectedGroup-1)
                listBrace.visible = true
                menuItemsList.visible = true
                if ("Settings" == pageMain.menuProvider.getGroupCaption(selectedGroup-1)) {
                    pageMain.section1Width = pageMain.width * 0.3
                    pageMain.section2Width = pageMain.width * 0.05
                } else {
                    pageMain.section1Width = pageMain.width * 0.35
                    pageMain.section2Width = pageMain.width * 0.15
                }
            }
        }

        LcarsConfirmButton {
            id: buttonShutdown
            width: parent.width
            height: pageMain.height * 0.11
            buttonCaption: "SELF DESTRUCT"
            confirmCaption: "CONFIRM"
            onButtonPressed: {
                buttonColumn.selectedGroup = -1
                menuItemsList.selectedItemIndex = -1
                listBrace.visible = false
                menuItemsList.visible = false
            }
            onConfirmed: {
                listBrace.visible = false
                menuItemsList.visible = false
                AppSettings.requestSystemShutdown()
                Qt.quit()
            }
        }


        Timer {
            id: introTimer
            interval: 200
            repeat: true
            running: false
            triggeredOnStart: true
            property int idx: 0
            onTriggered: {
                menuButtonRepeater.itemAt(introTimer.idx).visible = true
                introTimer.idx = introTimer.idx + 1
                if (introTimer.idx < menuButtonRepeater.count) {
                    SoundPlayer.play("/sounds/214_1.wav")
                }
                else {
                    SoundPlayer.play("/sounds/231.wav")
                    introTimer.stop()
                }
            }
        }

        Repeater {
            id: menuButtonRepeater
            model: pageMain.menuProvider.groupCount

            delegate: LcarsBar {
                id: menuButton
                width: buttonColumn.width * 0.9
                x: buttonColumn.width * 0.1
                height: pageMain.btnHeight
                colorA: Lcars.colorLavenderLight
                colorB: Lcars.colorLavender

                visible: false

                property string groupName: ""
                property int groupIndex: -1
                Text {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: parent.height * 0.04
                    anchors.left: parent.left
                    anchors.leftMargin: parent.width * 0.04
                    text: HelperFunctions.addLeadingZeros(parent.groupIndex,2 ) + " " +parent.groupName
                    font.capitalization: Font.AllUppercase
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, (parent.height * 0.27 * 1.3))
                    color: Lcars.colorText
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        buttonColumn.selectedGroup = menuButton.groupIndex
                        SoundPlayer.play("/sounds/214_1.wav")
                    }
                }
            }

            Component.onCompleted: {
                for (var index = 0; index < menuButtonRepeater.count; index++) {
                    menuButtonRepeater.itemAt(index).groupIndex = index + 1
                    menuButtonRepeater.itemAt(index).groupName = pageMain.menuProvider.getGroupCaption(index)
                }
            }

        }

        LcarsBar {
            id: buttonEscape
            width: parent.width
            height: pageMain.height * 0.11
            colorA: Lcars.colorYellow
            colorB: Lcars.colorYellowLight
            Text {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: parent.height * 0.04
                anchors.right: parent.right
                anchors.rightMargin: parent.width * 0.04
                text: "ESC"
                font.family: Lcars.fontFamily
                font.capitalization: Font.AllUppercase
                font.pixelSize: Math.max(1, (parent.height * 0.3 * 1.3))
                color: Lcars.colorText
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    buttonColumn.selectedGroup = -1
                    menuItemsList.selectedItemIndex = -1
                    listBrace.visible = false
                    menuItemsList.visible = false
                    SoundPlayer.play("/sounds/computerbeep_41.wav")
                }
            }
        }

    }


    Row {
        id: bottomRow
        y: buttonColumn.height + buttonColumn.y + pageMain.vertSpacing
        spacing: pageMain.horzSpacing

        LcarsElbow {
            id: elbowBottomLeft
            width: pageMain.colWidth * 1.3
            height: pageMain.height * 0.1
            bendRadius: elbowTopLeft.height * 0.4
            rowHeight: pageMain.rowHeight
            colWidth: pageMain.colWidth
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
            rotation: 180
            isMirrored: true
        }

        LcarsBar {
            y: parent.height - height
            width: menuItemsList.controlBarWidth
            height: pageMain.rowHeight
            colorA: Lcars.colorInactiveLight
            colorB: Lcars.colorInactive
        }

        LcarsBar {
            y: parent.height - height
            width: pageMain.section2Width - pageMain.horzSpacing
            height: pageMain.rowHeight
            colorA: Lcars.colorInactiveLight
            colorB: Lcars.colorInactive
        }

        LcarsCap {
            y: parent.height - height
            width: pageMain.width - x
            height: pageMain.rowHeight
            colorA: Lcars.colorInactiveLight
            colorB: Lcars.colorInactive
            orientation: 1
            Text {
                anchors.fill: parent
                anchors.rightMargin: parent.width * 0.1
                horizontalAlignment: Text.AlignRight
                verticalAlignment: Text.AlignVCenter
                text: "© CYPAX.NET"
                font.family: Lcars.fontFamily
                font.pixelSize: Math.max(1, (height * 0.6))
                color: Qt.darker(Lcars.colorInactive, 3.0)
            }

        }
    }


    Column {
        id: infoText
        visible: !menuItemsList.visible
        x: firstRowBar.x
        y: elbowTopLeft.height + pageMain.vertSpacing
        width: pageMain.section1Width
        spacing: pageMain.vertSpacing
        Text {
            width: parent.width
            height: pageMain.rowHeight
            verticalAlignment: Text.AlignTop
            horizontalAlignment: Text.AlignLeft
            text: "VERSION"
            font.family: Lcars.fontFamily
            font.pixelSize: Math.max(1, (pageMain.rowHeight * 2))
            color: Lcars.colorYellow
            visible: font.pixelSize > 1
        }
        Text {
            width: parent.width
            verticalAlignment: Text.AlignTop
            horizontalAlignment: Text.AlignRight
            text: AppInfo.version
            font.family: Lcars.fontFamily
            font.pixelSize: Math.max(1, (pageMain.rowHeight * 1.8))
            color: Lcars.colorYellowLight
            visible: font.pixelSize > 1
        }
        Text {
            width: parent.width
            height: pageMain.rowHeight
            verticalAlignment: Text.AlignTop
            horizontalAlignment: Text.AlignLeft
            text: "SYSTEM NETWORK"
            font.family: Lcars.fontFamily
            font.capitalization: Font.AllUppercase
            font.pixelSize: Math.max(1, (pageMain.rowHeight * 2))
            color: Lcars.colorYellow
            visible: font.pixelSize > 1
        }
        Text {
            width: parent.width
            verticalAlignment: Text.AlignTop
            horizontalAlignment: Text.AlignRight
            text: AppInfo.ipAddressList
            font.family: Lcars.fontFamily
            font.pixelSize: Math.max(1, (pageMain.rowHeight * 1.8))
            color: Lcars.colorYellowLight
            visible: font.pixelSize > 1
        }
    }


    LcarsListBrace {
        id: listBrace
        visible: false
        x: pageMain.colWidth + listBrace.horzSpacing
        y: menuItemsList.y
        width: menuItemsList.x - x - pageMain.horzSpacing
        height: menuItemsList.calculatedHeight
        relatedList: menuItemsList
        relatedButton: menuItemsList.selectedItem
        bendRadiusFactor: 0.12
        horzSpacing: pageMain.horzSpacing
        vertSpacing: pageMain.vertSpacing
    }


    LcarsListElement {
        id: menuItemsList
        visible: false
        x: firstRowBar.x
        y: elbowTopLeft.height + pageMain.vertSpacing
        width: pageMain.section1Width + pageMain.section2Width

        controlButtonColor1: Lcars.colorLavender
        controlButtonColor2: Lcars.colorLavenderLight
        selectedColor1: Lcars.colorLavender
        selectedColor2: Lcars.colorLavenderLight

        maxBtnCount: 4
        // the timer entries are named after their expiration time (no number)
        numberOfLeadingZeros: buttonColumn.timerGroupSelected ? 0 : 2
        showSubheadings: false
        btnHeight: parent.height / 7
        controlBtnHeight: parent.height / 18
        spacerHeight: parent.height / 40
        horzSpacing: pageMain.horzSpacing
        vertSpacing: pageMain.vertSpacing * 2
        controlBarWidth: pageMain.section1Width

        Component.onCompleted: {
            menuItemsList.setItemCount(5)
            //menuItemsList.jumpToIndex(1)
        }

        onSelectedItemIndexChanged: {
            if (menuItemsList.selectedItemIndex < 0) {
                return // deselected
            }
            // no confirmation beep if the entry can not be selected (the
            // handler of selectedMenuItem plays the deny sound then)
            if (pageMain.menuProvider.isMenuItemSelectable(buttonColumn.selectedGroup-1, menuItemsList.selectedItemIndex)) {
                SoundPlayer.play("/sounds/keyok3.wav")
            }
            pageMain.selectedMenuItem(buttonColumn.selectedGroup, menuItemsList.selectedItemIndex)
        }

        onDrawCaption: (index) => {
            if (buttonColumn.selectedGroup !== -1) {
                setCaption(index, pageMain.menuProvider.getPageCaption(buttonColumn.selectedGroup-1, index))
            }
        }
        onDrawSubheading: (index) => {
            setSubheading(index, "")
        }

    }
}
