/**
* @file page_Timer.qml
*
* @brief A GUI page to display countdown timer.
* @author Cypax
**/

//import "helperFunctions.js" as HelperFunctions
pragma ComponentBehavior: Bound

import QtQuick 2.4
import LCARS 1.0
import GUI_Templates 1.0
import LCARSterm

Page { // pageTimer
    id: pageTimer

    caption: "Timer"
    subheading: "Countdown timer"

    colWidth: Math.round(width * 0.25) // 400 at 1600 px

    property string sCountdownText: "– "+secondsToClock(remainingSeconds)
    property int remainingSeconds: 0

    // The timers are managed by KitchenTimers (C++). This page shows one of
    // them, or - with timerId -1 - the configuration of a new timer.
    property int timerId: -1
    onTimerIdChanged: pageTimer.updateFromTimers()

    // configuration of a new timer, starting at 00:00:00
    function newTimer() {
        pageTimer.timerId = -1
        timer_hourCtrl.value = 0
        timer_minuteCtrl.value = 0
        timer_secondCtrl.value = 0
        pageTimer.updateFromTimers()
    }

    // state of the page from the state of the shown timer
    function updateFromTimers() {
        if ((pageTimer.timerId >= 0) && !KitchenTimers.exists(pageTimer.timerId)) {
            pageTimer.timerId = -1   // removed, e.g. on another page
            return                   // onTimerIdChanged calls this again
        }
        var timerState = (pageTimer.timerId >= 0) ? KitchenTimers.state(pageTimer.timerId) : ""
        if (timerState === "running") {
            pageTimer.state = "timer_Running"
        } else if (timerState === "paused") {
            pageTimer.state = "timer_Paused"
        } else if (timerState === "expired") {
            pageTimer.state = "timer_Expired"
        } else {
            pageTimer.state = (setTimer.duration > 0) ? "timer_ConfigOK" : "timer_Config"
        }
        pageTimer.remainingSeconds = (pageTimer.timerId >= 0) ? KitchenTimers.remainingSeconds(pageTimer.timerId)
                                                              : setTimer.duration
        timer_clock.timer_timeChanged()
    }

    Connections {
        target: KitchenTimers
        function onTimersChanged() { pageTimer.updateFromTimers() }
        function onTick() {
            if (pageTimer.timerId >= 0) {
                pageTimer.remainingSeconds = KitchenTimers.remainingSeconds(pageTimer.timerId)
            }
        }
        // the last ten seconds of a timer
        function onCountdown(id, seconds) {
            SoundPlayer.play("/sounds/203.wav")
        }
        // show the expired timer
        function onTimerExpired(id) {
            pageTimer.timerId = id
            pageTimer.updateFromTimers()
            pageTimer.popupRequest()
        }
    }

    // alarm while at least one timer is expired
    property bool anyTimerExpired: {
        var list = KitchenTimers.timers
        for (var i = 0; i < list.length; i++) {
            if (list[i].state === "expired") return true
        }
        return false
    }

    Component.onCompleted: {
        // show a timer which is already set up (e.g. restored after a restart)
        pageTimer.timerId = KitchenTimers.nextTimerId
        pageTimer.updateFromTimers()
    }

    property color disabledColor: Lcars.colorInactive

    property color countdownColor1: Lcars.colorYellowLight
    property color countdownColor2: Lcars.colorYellow
    property color plusbtnColor1: Lcars.colorLavenderLight
    property color plusbtnColor2: Lcars.colorLavender
    property color minusbtnColor1: Lcars.colorPurple
    property color minusbtnColor2: Lcars.colorPurpleLight
    property color settimerColor: Lcars.colorMauve
    property color setbtnColor1: Lcars.colorTan
    property color setbtnColor2: Lcars.colorTanLight
    property color settextcolor: Lcars.colorTanLight
    property color startbtnColor1: Lcars.colorLavenderLight
    property color startbtnColor2: Lcars.colorLavender
    property color countdownExpireColor1: Lcars.colorRedLight
    property color countdownExpireColor2: Lcars.colorRedDark

    property int btnHeight: pageTimer.height * 0.12

    states: [
        State {
            name: "timer_Config"    // countdown configuration, duration is 0
            PropertyChanges { displayAnimation.running: false }
            PropertyChanges { setTimerCaption.color: settextcolor }
            PropertyChanges { columnIncrementButtons.colorA: plusbtnColor1; columnIncrementButtons.colorB: plusbtnColor2 }
            PropertyChanges { columnDecrementButtons.colorA: minusbtnColor1; columnDecrementButtons.colorB: minusbtnColor2 }
            PropertyChanges { dp1.color: settimerColor }
            PropertyChanges { dp2.color: settimerColor }
            PropertyChanges { timer_hourCtrl.color: settimerColor; timer_hourCtrl.colorA: setbtnColor1; timer_hourCtrl.colorB: setbtnColor2 }
            PropertyChanges { timer_minuteCtrl.color: settimerColor; timer_minuteCtrl.colorA: setbtnColor1; timer_minuteCtrl.colorB: setbtnColor2 }
            PropertyChanges { timer_secondCtrl.color: settimerColor; timer_secondCtrl.colorA: setbtnColor1; timer_secondCtrl.colorB: setbtnColor2 }
            PropertyChanges { resetBtn.colorA: setbtnColor2; resetBtn.colorB: setbtnColor1 }
            PropertyChanges { countTimeText.visible: false }
            PropertyChanges { ctrlBtn.visible: false }
            PropertyChanges { ctrlBtnLeftCap.colorA: disabledColor; ctrlBtnLeftCap.colorB: disabledColor }
            PropertyChanges { ctrlBtnRightCap.colorA: disabledColor; ctrlBtnRightCap.colorB: disabledColor }
            PropertyChanges { expirationCaptions.color: disabledColor }
            PropertyChanges { startBtnText.text: "" }
            PropertyChanges { startbtnBar.colorA: disabledColor; startbtnBar.colorB: disabledColor }
        },
        State {
            name: "timer_ConfigOK"    // countdown configuration, duration is > 0
            PropertyChanges { displayAnimation.running: false }
            PropertyChanges { setTimerCaption.color: settextcolor }
            PropertyChanges { columnIncrementButtons.colorA: plusbtnColor1; columnIncrementButtons.colorB: plusbtnColor2 }
            PropertyChanges { columnDecrementButtons.colorA: minusbtnColor1; columnDecrementButtons.colorB: minusbtnColor2 }
            PropertyChanges { dp1.color: settimerColor }
            PropertyChanges { dp2.color: settimerColor }
            PropertyChanges { timer_hourCtrl.color: settimerColor; timer_hourCtrl.colorA: setbtnColor1; timer_hourCtrl.colorB: setbtnColor2 }
            PropertyChanges { timer_minuteCtrl.color: settimerColor; timer_minuteCtrl.colorA: setbtnColor1; timer_minuteCtrl.colorB: setbtnColor2 }
            PropertyChanges { timer_secondCtrl.color: settimerColor; timer_secondCtrl.colorA: setbtnColor1; timer_secondCtrl.colorB: setbtnColor2 }
            PropertyChanges { resetBtn.colorA: setbtnColor2; resetBtn.colorB: setbtnColor1 }
            PropertyChanges { countTimeText.visible: false }
            PropertyChanges { ctrlBtn.visible: false }
            PropertyChanges { ctrlBtnLeftCap.colorA: disabledColor; ctrlBtnLeftCap.colorB: disabledColor }
            PropertyChanges { ctrlBtnRightCap.colorA: disabledColor; ctrlBtnRightCap.colorB: disabledColor }
            PropertyChanges { expirationCaptions.color: disabledColor }
            PropertyChanges { startBtnText.text: "12 START" }
            PropertyChanges { startbtnBar.colorA: startbtnColor2; startbtnBar.colorB: startbtnColor1 }

        },
        State {
            name: "timer_Running" // countdown running
            PropertyChanges { displayAnimation.running: false }
            PropertyChanges { countTimeText.visible: true }
            PropertyChanges { countTimeText.color: countdownColor1 }
            PropertyChanges { ctrlBtn.visible: true }
            PropertyChanges { ctrlBtnLeftCap.colorA: countdownColor1; ctrlBtnLeftCap.colorB: countdownColor2 }
            PropertyChanges { ctrlBtnRightCap.colorA: countdownColor1; ctrlBtnRightCap.colorB: countdownColor2 }
            PropertyChanges { expirationCaptions.color: countdownColor1 }
            PropertyChanges { ctrlBtnRightCap.caption: "SUSPEND" }
            PropertyChanges { startBtnText.text: "14 ABORT" }
            PropertyChanges { startbtnBar.colorA: minusbtnColor2; startbtnBar.colorB: minusbtnColor1 }
            PropertyChanges { setTimerCaption.color: disabledColor }
            PropertyChanges { columnIncrementButtons.colorA: disabledColor; columnIncrementButtons.colorB: disabledColor }
            PropertyChanges { columnDecrementButtons.colorA: disabledColor; columnDecrementButtons.colorB: disabledColor }
            PropertyChanges { dp1.color: disabledColor }
            PropertyChanges { dp2.color: disabledColor }
            PropertyChanges { timer_hourCtrl.color: disabledColor; timer_hourCtrl.colorA: disabledColor; timer_hourCtrl.colorB: disabledColor }
            PropertyChanges { timer_minuteCtrl.color: disabledColor; timer_minuteCtrl.colorA: disabledColor; timer_minuteCtrl.colorB: disabledColor }
            PropertyChanges { timer_secondCtrl.color: disabledColor; timer_secondCtrl.colorA: disabledColor; timer_secondCtrl.colorB: disabledColor }
            PropertyChanges { resetBtn.colorA: disabledColor; resetBtn.colorB: disabledColor }
        },
        State {
            name: "timer_Paused" // countdown suspended
            PropertyChanges { displayAnimation.running: false }
            PropertyChanges { countTimeText.visible: true }
            PropertyChanges { countTimeText.color: disabledColor }
            PropertyChanges { ctrlBtn.visible: true }
            PropertyChanges { ctrlBtnLeftCap.colorA: countdownColor1; ctrlBtnLeftCap.colorB: countdownColor2 }
            PropertyChanges { ctrlBtnRightCap.colorA: countdownColor1; ctrlBtnRightCap.colorB: countdownColor2 }
            PropertyChanges { expirationCaptions.color: disabledColor }
            PropertyChanges { ctrlBtnRightCap.caption: "CONTINUE" }
            PropertyChanges { startBtnText.text: "14 ABORT" }
            PropertyChanges { startbtnBar.colorA: minusbtnColor2; startbtnBar.colorB: minusbtnColor1 }
            PropertyChanges { setTimerCaption.color: disabledColor }
            PropertyChanges { columnIncrementButtons.colorA: disabledColor; columnIncrementButtons.colorB: disabledColor }
            PropertyChanges { columnDecrementButtons.colorA: disabledColor; columnDecrementButtons.colorB: disabledColor }
            PropertyChanges { dp1.color: disabledColor }
            PropertyChanges { dp2.color: disabledColor }
            PropertyChanges { timer_hourCtrl.color: disabledColor; timer_hourCtrl.colorA: disabledColor; timer_hourCtrl.colorB: disabledColor }
            PropertyChanges { timer_minuteCtrl.color: disabledColor; timer_minuteCtrl.colorA: disabledColor; timer_minuteCtrl.colorB: disabledColor }
            PropertyChanges { timer_secondCtrl.color: disabledColor; timer_secondCtrl.colorA: disabledColor; timer_secondCtrl.colorB: disabledColor }
            PropertyChanges { resetBtn.colorA: disabledColor; resetBtn.colorB: disabledColor }
        },
        State {
            name: "timer_Expired" // countdown expired
            PropertyChanges { countTimeText.visible: true }
            PropertyChanges { countTimeText.color: countdownExpireColor1 }
            PropertyChanges { displayAnimation.running: true }
            PropertyChanges { ctrlBtn.visible: true }
            PropertyChanges { ctrlBtnLeftCap.colorA: countdownExpireColor1; ctrlBtnLeftCap.colorB: countdownExpireColor2 }
            PropertyChanges { ctrlBtnRightCap.colorA: countdownExpireColor1; ctrlBtnRightCap.colorB: countdownExpireColor2 }
            PropertyChanges { expirationCaptions.color: countdownExpireColor1 }
            PropertyChanges { ctrlBtnRightCap.caption: "DEACTIVATE" }
            PropertyChanges { startBtnText.text: "13 DEACTIVATE" }
            PropertyChanges { startbtnBar.colorA: countdownExpireColor2; startbtnBar.colorB: countdownExpireColor1 }
            PropertyChanges { setTimerCaption.color: disabledColor }
            PropertyChanges { columnIncrementButtons.colorA: disabledColor; columnIncrementButtons.colorB: disabledColor }
            PropertyChanges { columnDecrementButtons.colorA: disabledColor; columnDecrementButtons.colorB: disabledColor }
            PropertyChanges { dp1.color: disabledColor }
            PropertyChanges { dp2.color: disabledColor }
            PropertyChanges { timer_hourCtrl.color: disabledColor; timer_hourCtrl.colorA: disabledColor; timer_hourCtrl.colorB: disabledColor }
            PropertyChanges { timer_minuteCtrl.color: disabledColor; timer_minuteCtrl.colorA: disabledColor; timer_minuteCtrl.colorB: disabledColor }
            PropertyChanges { timer_secondCtrl.color: disabledColor; timer_secondCtrl.colorA: disabledColor; timer_secondCtrl.colorB: disabledColor }
            PropertyChanges { resetBtn.colorA: disabledColor; resetBtn.colorB: disabledColor }
        }
    ]

    state: "timer_Config"

    function secondsToClock(secValue)
    {
        var hour
        var minute
        var second
        hour = Math.floor(secValue / 3600);
        minute = Math.floor((secValue%3600) / 60);
        second = Math.floor(secValue%60);
        if ( hour < 10 ) {
         hour = "0"+hour;
        }
        if ( minute < 10 ) {
         minute = "0"+minute;
        }
        if ( second < 10 ) {
         second = "0"+second;
        }
        return (hour+":"+minute+":"+second)
    }

    function incMinutes(incValue)
    {
        var h = timer_hourCtrl.value
        var m = timer_minuteCtrl.value
        if (m+incValue <= timer_minuteCtrl.maxValue)
        {
            timer_minuteCtrl.value += incValue
        }
        else
        {
            if (timer_hourCtrl.value < timer_hourCtrl.maxValue)
            {
                timer_minuteCtrl.value = m + incValue - timer_minuteCtrl.maxValue - 1
                timer_hourCtrl.value += 1
            }
            else
            {
                timer_minuteCtrl.value = timer_minuteCtrl.maxValue
            }
        }
    }

    function decMinutes(decValue)
    {
        var h = timer_hourCtrl.value
        var m = timer_minuteCtrl.value
        if (m-decValue >= 0)
        {
            timer_minuteCtrl.value -= decValue
        }
        else
        {
            if (timer_hourCtrl.value > 0)
            {
                timer_minuteCtrl.value = m - decValue + timer_minuteCtrl.maxValue + 1
                timer_hourCtrl.value -= 1
            }
            else
            {
                timer_minuteCtrl.value = timer_minuteCtrl.maxValue + 1 - decValue
            }
        }
    }

    Row {
        spacing: pageTimer.horzSpacing

        LcarsElbow {
            id: elbowTopLeft
            width: pageTimer.colWidth * 1.3
            height: pageTimer.height * 0.229
            bendRadius: pageTimer.height * 0.04
            colorA: Lcars.colorYellow
            colorB: Lcars.colorYellowLight
            colWidth: pageTimer.colWidth
            rowHeight: pageTimer.rowHeight
            isMirrored: false
            isElliptic: false

            Text {
                anchors.fill: parent
                anchors.rightMargin: (parent.width - pageTimer.colWidth) + pageTimer.colWidth * 0.04
                anchors.bottomMargin: parent.height * 0.02
                verticalAlignment: Text.AlignBottom
                horizontalAlignment: Text.AlignRight
                text: "01 MENU"
                font.family: Lcars.fontFamily
                font.capitalization: Font.AllUppercase
                font.pixelSize: Math.max(1, parent.height * 0.185 * 1.3)
                color: Lcars.colorText
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    SoundPlayer.play("/sounds/keyok2.wav")
                    pageTimer.menuRequest()
                }
            }
        }

        LcarsBar {
            id: firstRowBar
            width: pageTimer.width * 0.12
            height: pageTimer.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        LcarsBar {
            width: pageTimer.width * 0.045
            height: pageTimer.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        Item {
            height: pageTimer.rowHeight
            width: captionText.paintedWidth
            // capital letters exactly as high as the bar (BarText)
            BarText {
                id: captionText
                anchors.baseline: parent.bottom
                text: pageTimer.subheading
                color: Lcars.colorSky
            }
        }

        LcarsBar {
            width: pageTimer.width - pageTimer.colWidth - pageTimer.vertSpacing - x
            height: pageTimer.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        LcarsCap {
            width: pageTimer.colWidth
            height: pageTimer.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
            orientation: 1
        }

    }

    Column {
        id: buttonColumn
        width: pageTimer.colWidth
        y: elbowTopLeft.height + pageTimer.vertSpacing
        spacing: pageTimer.vertSpacing

        LcarsBar {
            id: buttonClock
            width: parent.width
            height: pageTimer.btnHeight
            colorA: Lcars.colorLavenderLight
            colorB: Lcars.colorLavender
            Text {
                id: text_BtnClock
                anchors.bottom: parent.bottom
                anchors.bottomMargin: parent.height * 0.04
                anchors.right: parent.right
                anchors.rightMargin: parent.width * 0.04
                text: pageTimer.jumpToPages.split("|")[0] !== undefined ? "02 " + pageTimer.jumpToPages.split("|")[0] : ""
                font.family: Lcars.fontFamily
                font.capitalization: Font.AllUppercase
                font.pixelSize: Math.max(1, (parent.height * 0.35 * 1.3))
                color: Lcars.colorText
            }
            MouseArea {
                enabled: text_BtnClock.text === "" ? false : true
                anchors.fill: parent
                onClicked: {
                    SoundPlayer.play("/sounds/keyok2.wav")
                    pageTimer.pageRequest(pageTimer.jumpToPages.split("|")[0])
                }
            }
        }

        LcarsBar {
            id: buttonRecent
            width: parent.width
            height: pageTimer.btnHeight
            colorA: caption === "" ? Lcars.colorInactive : Lcars.colorPurple
            colorB: caption === "" ? Lcars.colorInactiveLight : Lcars.colorPurpleLight
            property string caption: pageTimer.jumpToPages.split("|")[1] !== undefined ? "03 " + pageTimer.jumpToPages.split("|")[1] : ""
            property int recentIndex : -1
            Text {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: parent.height * 0.04
                anchors.right: parent.right
                anchors.rightMargin: parent.width * 0.04
                text: parent.caption
                font.family: Lcars.fontFamily
                font.capitalization: Font.AllUppercase
                font.pixelSize: Math.max(1, (parent.height * 0.35 * 1.3))
                color: Lcars.colorText
            }
            MouseArea {
                anchors.fill: parent
                enabled: parent.caption === "" ? false : true
                onClicked: {
                    SoundPlayer.play("/sounds/keyok2.wav")
                    pageTimer.pageRequest(pageTimer.jumpToPages.split("|")[1])
                }
            }

        }

    }

    Row {
        id: middleRow
        y: buttonColumn.y + buttonColumn.height + pageTimer.vertSpacing
        spacing: pageTimer.horzSpacing

        LcarsElbow {
            id: elbowMiddleLeft
            width: pageTimer.colWidth * 1.3
            height: pageTimer.height * 0.1
            bendRadius: pageTimer.height * 0.04
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
            colWidth: pageTimer.colWidth
            rowHeight: pageTimer.rowHeight * 0.5
            isMirrored: true
            rotation: 180
        }

        LcarsBar {
            id: barMiddle
            y: parent.height - height
            width: firstRowBar.width
            height: pageTimer.rowHeight * 0.5
            colorA: Lcars.colorInactiveLight
            colorB: Lcars.colorInactive
        }
    }

    Column {
        x: barMiddle.x + barMiddle.width + pageTimer.horzSpacing
        y:  middleRow.y + barMiddle.y
        width: pageTimer.width - x
        height: pageTimer.height - y
        spacing: pageTimer.vertSpacing

        LcarsElbow {
            id: elbowMiddleRight
            width: parent.width
            height: timer_hourCtrl.height / 3 + pageTimer.vertSpacing + pageTimer.rowHeight * 0.5 // pageTimer.height * 0.15
            bendRadius: pageTimer.height * 0.04
            colorA: Lcars.colorInactiveLight
            colorB: Lcars.colorInactive
            colWidth: pageTimer.colWidth
            rowHeight: pageTimer.rowHeight * 0.5
            isMirrored: true
        }

        LcarsBar {
            id: startbtnBar
            x: parent.width - width
            width: pageTimer.colWidth
            height: parent.height - elbowMiddleRight.height - pageTimer.vertSpacing
            colorA: pageTimer.startbtnColor1
            colorB:  pageTimer.startbtnColor2
            Text {
                id: startBtnText
                anchors.fill: parent
                anchors.margins: parent.width * 0.02
                verticalAlignment: Text.AlignTop
                horizontalAlignment: Text.AlignLeft
                text: ""
                font.family: Lcars.fontFamily
                font.capitalization: Font.AllUppercase
                font.pixelSize: Math.max(1, parent.height * 0.25 * 1.3)
                color: Lcars.colorText
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (pageTimer.state == "timer_Config") {
                        SoundPlayer.play("/sounds/denybeep4.wav")
                    }
                    else if (pageTimer.state == "timer_ConfigOK") {
                        // START COUNTDOWN (as a new timer)
                        var id = KitchenTimers.start(setTimer.duration)
                        if (id < 0) {
                            SoundPlayer.play("/sounds/denybeep4.wav") // already three timers
                        } else {
                            SoundPlayer.play("/sounds/computerbeep_70.wav")
                            pageTimer.timerId = id
                        }
                    }
                    else if ((pageTimer.state == "timer_Running") || (pageTimer.state == "timer_Paused")) {
                        // ABORT COUNTDOWN
                        SoundPlayer.play("/sounds/computerbeep_71.wav")
                        KitchenTimers.remove(pageTimer.timerId)
                    }
                    else {
                        // Countdown expired: DEACTIVATE
                        SoundPlayer.play("/sounds/keyok6.wav")
                        KitchenTimers.remove(pageTimer.timerId)
                    }
                }
            }
        }

    }


    Item {
        id: setTimer
        y: middleRow.y + middleRow.height + pageTimer.vertSpacing
        height: parent.height - y

        property int duration: timer_hourCtrl.value * 3600 + timer_minuteCtrl.value * 60 + timer_secondCtrl.value

        onDurationChanged: {
            if (pageTimer.timerId < 0) {
                pageTimer.updateFromTimers()
            }
        }

        Text {
            id: setTimerCaption
            text: "TIMER CONFIGURATION"
            font.family: Lcars.fontFamily
            font.capitalization: Font.AllUppercase
            x: pageTimer.horzSpacing
            font.pixelSize: Math.max(1, pageTimer.height * 0.035 * 1.3)
            color: pageTimer.settextcolor
        }

        Column {
            id: columnIncrementButtons
            x: pageTimer.horzSpacing
            spacing: pageTimer.vertSpacing
            y: (pageTimer.height - parent.y) - (buttonHeight + spacing) * 3
            property int buttonHeight: pageTimer.height * 0.09
            property color colorA: pageTimer.plusbtnColor1
            property color colorB: pageTimer.plusbtnColor2
            Repeater {
                id: repeaterIncrementButtons
                model: 3
                delegate: LcarsCap {
                    required property int index
                    orientation: 3
                    width: elbowTopLeft.width  / 2 - pageTimer.horzSpacing
                    height: columnIncrementButtons.buttonHeight
                    colorA: columnIncrementButtons.colorA
                    colorB: columnIncrementButtons.colorB
                    caption: "+ " + incrementValue + " MIN"
                    fontSizeFactor: 0.4
                    property int incrementValue: (index + 1) * 5
                    onClicked: {
                        if ((pageTimer.state == "timer_Config") || (pageTimer.state == "timer_ConfigOK")) {
                            pageTimer.incMinutes(incrementValue)
                            SoundPlayer.play("/sounds/keyok2.wav")
                        }
                        else {
                            SoundPlayer.play("/sounds/denybeep4.wav")
                        }
                    }
                }
            }
        }

        Column {
            id: columnDecrementButtons
            x: columnIncrementButtons.width + columnIncrementButtons.x + pageTimer.horzSpacing
            spacing: pageTimer.vertSpacing
            y: columnIncrementButtons.y
            property int buttonHeight: columnIncrementButtons.buttonHeight
            property color colorA: pageTimer.minusbtnColor1
            property color colorB: pageTimer.minusbtnColor2
            Repeater {
                id: repeaterDecrementButtons
                model: 3
                delegate: LcarsCap {
                    required property int index
                    orientation: 1
                    width: elbowTopLeft.width  / 2 - pageTimer.horzSpacing
                    height: columnDecrementButtons.buttonHeight
                    colorA: columnDecrementButtons.colorA
                    colorB: columnDecrementButtons.colorB
                    caption: "– " + decrementValue + " MIN"
                    fontSizeFactor: 0.4
                    property int decrementValue: (index + 1) * 5
                    onClicked: {
                        if ((pageTimer.state == "timer_Config") || (pageTimer.state == "timer_ConfigOK")) {
                            pageTimer.decMinutes(decrementValue)
                            SoundPlayer.play("/sounds/keyok2.wav")
                        }
                        else {
                            SoundPlayer.play("/sounds/denybeep4.wav")
                        }
                    }
                }
            }
        }

        Row {
            x: barMiddle.x
            height: parent.height - pageTimer.vertSpacing //startbtnBar.height + elbowMiddleRight.height - pageTimer.vertSpacing - elbowMiddleRight.rowHeight
            width: pageTimer.width - startbtnBar.width - x - pageTimer.height * 0.04
            spacing: pageTimer.horzSpacing

            Item {
                height: parent.height
                width: barMiddle.width
                LcarsCap {
                    id: resetBtn
                    orientation: 3
                    width: parent.width * 0.8
                    height: parent.height / 3 - pageTimer.vertSpacing*2
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    colorA: pageTimer.setbtnColor1
                    colorB: pageTimer.setbtnColor2
                    caption: "RESET"
                    fontSizeFactor: 0.27
                    onClicked: {
                        if ((pageTimer.state == "timer_Config") || (pageTimer.state == "timer_ConfigOK")) {
                            timer_hourCtrl.value = 0
                            timer_minuteCtrl.value = 0
                            timer_secondCtrl.value = 0
                            SoundPlayer.play("/sounds/204.wav")
                        }
                        else {
                            SoundPlayer.play("/sounds/denybeep4.wav")
                        }
                    }
                }
            }

            Row {
                id: rowUpDownButtons
                height: parent.height
                width: parent.width - parent.spacing*4 - x
                spacing: parent.spacing

                LcarsUpDownControl {
                    id: timer_hourCtrl
                    height: parent.height
                    width: (parent.width - parent.spacing * 4 - dp1.paintedWidth * 2) /3
                    maxValue: 23
                    colorA: pageTimer.setbtnColor1
                    colorB: pageTimer.setbtnColor2
                    color: pageTimer.settimerColor
                    enabled: ((pageTimer.state == "timer_Config") || (pageTimer.state == "timer_ConfigOK"))
                    onValueChanged: timer_clock.timer_timeChanged()
                }

                Text {
                    id: dp1
                    text: ":"
                    font.family: Lcars.fontFamily
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: Math.max(1, parent.height * 0.25 * 1.3)
                    color: pageTimer.settimerColor
                }

                LcarsUpDownControl {
                    id: timer_minuteCtrl
                    height: parent.height
                    width: parent.width / 3 - parent.spacing * 2/3 - dp1.width * 2/3
                    maxValue: 59
                    colorA: pageTimer.setbtnColor1
                    colorB: pageTimer.setbtnColor2
                    color: pageTimer.settimerColor
                    enabled: ((pageTimer.state == "timer_Config") || (pageTimer.state == "timer_ConfigOK"))
                    onOverflow: {
                        if (timer_hourCtrl.value < timer_hourCtrl.maxValue) {
                            timer_hourCtrl.value += 1
                        }
                    }
                    onUnderflow: {
                        if (timer_hourCtrl.value > 0) {
                            timer_hourCtrl.value -= 1
                        }
                    }
                    onValueChanged: timer_clock.timer_timeChanged()
                }

                Text {
                    id: dp2
                    text: ":"
                    font.family: Lcars.fontFamily
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: Math.max(1, parent.height * 0.25 * 1.3)
                    color: pageTimer.settimerColor
                }

                LcarsUpDownControl {
                    id: timer_secondCtrl
                    height: parent.height
                    width: parent.width / 3 - parent.spacing * 2/3 - dp1.width * 2/3
                    maxValue: 59
                    colorA: pageTimer.setbtnColor1
                    colorB: pageTimer.setbtnColor2
                    color: pageTimer.settimerColor
                    enabled: ((pageTimer.state == "timer_Config") || (pageTimer.state == "timer_ConfigOK"))
                    onOverflow: pageTimer.incMinutes(1)
                    onUnderflow: if ( timer_minuteCtrl.value > 0 ) pageTimer.decMinutes(1)
                    onValueChanged: timer_clock.timer_timeChanged()
                }

            }

        }

    }



    Item {
        id: upperDisplay
        x: firstRowBar.x
        y: pageTimer.rowHeight + pageTimer.vertSpacing
        height: middleRow.y
        width: pageTimer.width - x

        Text {
            id: countTimeText
            text: pageTimer.sCountdownText
            font.family: Lcars.fontFamily
            font.pixelSize: Math.max(1, pageTimer.height * 0.27 * 1.3)
            color: pageTimer.countdownColor1

            SequentialAnimation on color {
                id: displayAnimation
                running: false
                ColorAnimation { to: pageTimer.countdownExpireColor1; duration: 1 }
                SequentialAnimation {
                    loops: Animation.Infinite
                    ColorAnimation { to: pageTimer.countdownExpireColor1; duration: 1500 }
                    ColorAnimation { to: Lcars.colorBackground; duration: 1500 }
                }
            }
        }

        Item { // ctrlBtn
            id: ctrlBtn
            anchors.left: parent.left
            anchors.leftMargin: firstRowBar.width + pageTimer.horzSpacing
            anchors.bottom: parent.bottom
            width: rowUpDownButtons.width
            height: pageTimer.height * 0.12
            LcarsCap {
                id: ctrlBtnLeftCap
                orientation: 3
                x: 0
                y: 0
                // a cap narrower than high gets a smaller round end (lower than
                // the button next to it), so keep it a bit wider than high
                width: Math.max(parent.width * 0.25, parent.height * 1.3)
                height: parent.height
                colorA: pageTimer.countdownColor1
                colorB: pageTimer.countdownColor2
                caption: "13"
                fontSizeFactor: 0.4
            }
            LcarsCap {
                id: ctrlBtnRightCap
                orientation: 1
                x: ctrlBtnLeftCap.width + pageTimer.horzSpacing
                y: 0
                width: parent.width + pageTimer.horzSpacing - x
                height: parent.height
                colorA: pageTimer.countdownColor1
                colorB: pageTimer.countdownColor2
                caption: "STOP"
                fontSizeFactor: 0.4
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (pageTimer.state == "timer_Running")
                    {
                        // PAUSE
                        SoundPlayer.play("/sounds/computerbeep_74.wav")
                        KitchenTimers.pause(pageTimer.timerId)
                    }
                    else if (pageTimer.state == "timer_Paused")
                    {
                        // CONTINUE
                        SoundPlayer.play("/sounds/computerbeep_75.wav")
                        KitchenTimers.resume(pageTimer.timerId)
                    }
                    else if (pageTimer.state == "timer_Expired")
                    {
                        // DEACTIVATE
                        SoundPlayer.play("/sounds/keyok6.wav")
                        KitchenTimers.remove(pageTimer.timerId)
                    }
                }
            }
        }

        Column {
            id: expirationCaptions
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: pageTimer.colWidth
            spacing: pageTimer.vertSpacing
            property color color: pageTimer.countdownColor1
            Text {
                anchors.left: parent.left
                text: "EXPIRATION TIME:"
                font.family: Lcars.fontFamily
                font.capitalization: Font.AllUppercase
                font.pixelSize: Math.max(1, pageTimer.height * 0.027 * 1.3)
                color: parent.color
            }
            Text {
                anchors.left: parent.left
                text: timer_clock.sExpirationTime
                font.family: Lcars.fontFamily
                font.pixelSize: Math.max(1, pageTimer.height * 0.04 * 1.3)
                color: parent.color
            }
        }

        Column {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            width: firstRowBar.width
            spacing: pageTimer.vertSpacing
            Text {
                anchors.left: parent.left
                text: "CURRENT TIME:"
                font.family: Lcars.fontFamily
                font.capitalization: Font.AllUppercase
                font.pixelSize: Math.max(1, pageTimer.height * 0.027 * 1.3)
                color: pageTimer.countdownColor1
            }
            Text {
                anchors.left: parent.left
                text: timer_clock.sNowTime
                font.family: Lcars.fontFamily
                font.pixelSize: Math.max(1, pageTimer.height * 0.04 * 1.3)
                color: pageTimer.countdownColor1
            }
        }


    }

    Item { // timer_clock
        id: timer_clock;
        property string sNowTime: ""
        property string sExpirationTime: ""
        property date now: new Date()

        // point in time when the timer expires (fixed while it is running)
        property date expiration: new Date()

        // time of day of the expiration; if that is tomorrow, it is added,
        // e.g. "03:08:45, morgen" (a timer is at most 23:59:59). Evaluated
        // every second, so "morgen" disappears at midnight.
        function expirationText() {
            var text = Qt.formatTime(timer_clock.expiration, "hh:mm:ss")
            if (timer_clock.expiration.getDate() !== timer_clock.now.getDate()) {
                text += ", morgen"
            }
            return text
        }

        function timer_timeChanged() {
            now = new Date()
            sNowTime = Qt.formatTime(timer_clock.now, "hh:mm:ss")

            if ((pageTimer.state == "timer_Running") || (pageTimer.state == "timer_Expired"))
            {
                expiration = KitchenTimers.expiration(pageTimer.timerId)
            }
            else
            {
                expiration = new Date(now.getTime() + pageTimer.remainingSeconds * 1000)
            }
            sExpirationTime = timer_clock.expirationText()

        }
    }


    Timer {
        id: clockTimer
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            // current time; the timers themselves count in KitchenTimers
            timer_clock.timer_timeChanged()
        }


    }

    Timer {
        id: alertTimer
        interval: 3000
        running: pageTimer.anyTimerExpired
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            SoundPlayer.playAtFullVolume("/sounds/alert09.wav")
        }
    }

}
