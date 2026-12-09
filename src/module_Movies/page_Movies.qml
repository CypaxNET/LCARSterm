/**
* @file page_Movies.qml
*
* @brief GUI page of the video player: browses the movie folder (see
* movies.ini) and plays the selected movie on the whole page.
* @author Cypax
**/
pragma ComponentBehavior: Bound

import QtQuick 2.4

import LCARS 1.0
import GUI_Templates 1.0
import LCARSterm

Page { // pageMovies
    id: pageMovies

    caption: "Movies"
    subheading: "Movie player"

    colWidth: Math.round(pageMovies.width * 0.2)    // (320) width of the left column
    readonly property int buttonHeight: Math.round(pageMovies.height * 0.12)

    // jump of the buttons << and >> in seconds
    readonly property int seekSeconds: 30

    // Everything is played as a playlist (a single movie: a playlist of one).
    // currentPlaylist: the files given to mpv (index: player.playlistIndex).
    property var currentPlaylist: []
    // The playlist ended with BACK or STOP (or by an expired timer), the movie
    // being played then and its position, for CONTINUE; empty if there is none
    // (also when the playlist has been played to the end).
    property var lastPlaylist: []
    property int lastIndex: 0
    property real lastPosition: 0
    // CONTINUE starts a few seconds before the position where the movie ended
    readonly property int continueRewindSeconds: 5
    // set by stopMovie(): the end of the playback is no end of the playlist
    property bool stopping: false

    function playMovies(paths, startIndex, startSeconds) {
        if (paths.length === 0) return
        // the music of the MPD would play along: pause it
        if (MPDClient.getStatusPlayState() === 2) {
            MPDClient.pause(true)
        }
        var index = (startIndex !== undefined) ? startIndex : 0
        // mpv gets the files from startIndex on, see MpvPlayer::playList()
        pageMovies.currentPlaylist = paths.slice(index)
        player.playList(paths, index, (startSeconds !== undefined) ? startSeconds : 0)
    }

    function playMovie(path) {
        if (path === "") return
        pageMovies.playMovies([path])
    }

    // continues the last playlist where it ended
    function continueMovie() {
        if (pageMovies.lastPlaylist.length === 0) return
        pageMovies.playMovies(pageMovies.lastPlaylist, pageMovies.lastIndex,
                              Math.max(0, pageMovies.lastPosition - pageMovies.continueRewindSeconds))
    }

    // all movies of the current folder and its subfolders, in order or shuffled
    function playFolder(shuffled) {
        Movies.collectFolder(shuffled)  // result: Movies.onFolderCollected
    }

    // "mm:ss", or "h:mm:ss" if the movie is at least one hour long
    function timeText(seconds, duration) {
        var s = Math.max(0, Math.floor(seconds))
        var two = function(v) { return (v < 10 ? "0" : "") + v }
        if (duration >= 3600) {
            return Math.floor(s / 3600) + ":" + two(Math.floor((s % 3600) / 60)) + ":" + two(s % 60)
        }
        return two(Math.floor(s / 60)) + ":" + two(s % 60)
    }

    // file name without folder and extension
    function movieName(path) {
        var name = path.split(/[\\/]/).pop()
        var dot = name.lastIndexOf(".")
        return (dot > 0) ? name.substring(0, dot) : name
    }

    // steps of the volume (touching the volume column)
    readonly property int volumeStep: 5

    // ends the movie, back to the list
    function stopMovie() {
        if (player.active) {
            pageMovies.lastPlaylist = pageMovies.currentPlaylist
            pageMovies.lastIndex = Math.max(0, player.playlistIndex)
            pageMovies.lastPosition = player.position
            pageMovies.stopping = true
        }
        player.stop()
    }

    // a folder has been read: show its entries
    Connections {
        target: Movies
        function onFolderChanged() { movieList.setItemCount(Movies.count) }
        function onFolderCollected(paths) {
            if (paths.length === 0) {
                SoundPlayer.play("/sounds/denybeep4.wav")  // no movies in the folder
                return
            }
            pageMovies.playMovies(paths)
        }
    }

    Component.onCompleted: movieList.setItemCount(Movies.count)

    // the page is hidden (e.g. by an expired kitchen timer): end the movie as
    // with STOP, CONTINUE continues it
    onVisibleChanged: {
        if (!pageMovies.visible && player.active) pageMovies.stopMovie()
    }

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
            horizontalAlignment: Text.AlignRight
            lineHeight: 0.85
            text: sideButton.text
            font.family: Lcars.fontFamily
            font.capitalization: Font.AllUppercase
            // two lines ("\n" in the text): smaller
            font.pixelSize: Math.max(1, (parent.height * ((sideButton.text.indexOf("\n") >= 0) ? 0.25 : 0.35) * 1.3))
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

    Row {
        id: upperRow
        spacing: pageMovies.horzSpacing

        LcarsElbow {
            id: elbowTopLeft
            width: pageMovies.colWidth + listBrace.width + pageMovies.horzSpacing
            height: pageMovies.height * 0.1
            bendRadius: elbowTopLeft.height * 0.4
            rowHeight: pageMovies.rowHeight
            colWidth: pageMovies.colWidth
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        LcarsBar {
            id: firstRowBar
            width: pageMovies.width * 0.25
            height: pageMovies.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight

            // page caption at the left end of this bar
            Rectangle {
                height: parent.height
                width: captionText.paintedWidth + pageMovies.horzSpacing
                color: Lcars.colorBackground
                // capital letters exactly as high as the bar (BarText)
                BarText {
                    id: captionText
                    anchors.baseline: parent.bottom
                    text: pageMovies.caption
                    color: Lcars.colorSky
                }
            }
        }

        LcarsBar {
            width: pageMovies.width * 0.02
            height: pageMovies.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }

        LcarsCap {
            id: rowTopEndcap
            width: pageMovies.width - x
            height: pageMovies.rowHeight
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
            orientation: 1
        }
    }

    // remaining time of the next running timer, at the right end of the top bar
    NextTimerDisplay {
        id: nextTimer
        height: pageMovies.rowHeight
        x: upperRow.x + rowTopEndcap.x + rowTopEndcap.width - width - height * 2
        y: upperRow.y
        onClicked: pageMovies.pageRequest("Timer")
    }

    Column {
        id: buttonColumn
        width: pageMovies.colWidth
        y: elbowTopLeft.height + pageMovies.vertSpacing
        spacing: pageMovies.vertSpacing

        LcarsBar {
            width: parent.width
            height: pageMovies.buttonHeight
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
                    pageMovies.menuRequest()
                }
            }
        }

        // back to the parent folder (the list brace is attached to it)
        SideButton {
            id: backButton
            width: parent.width
            height: pageMovies.buttonHeight
            text: "02 BACK"
            enabled: Movies.folder !== ""
            onActivated: Movies.up()
        }

        // continues the last movie where it ended
        SideButton {
            width: parent.width
            height: pageMovies.buttonHeight
            text: "03 CONTINUE"
            enabled: pageMovies.lastPlaylist.length > 0
            onActivated: pageMovies.continueMovie()
        }

        // all movies of the current folder (not of the movie folder itself)
        SideButton {
            width: parent.width
            height: pageMovies.buttonHeight
            text: "04 PLAY FOLDER"
            enabled: (Movies.folder !== "") && !Movies.collecting
            onActivated: pageMovies.playFolder(false)
        }

        SideButton {
            width: parent.width
            height: pageMovies.buttonHeight
            text: "05 PLAY FOLDER\nRANDOMLY"
            enabled: (Movies.folder !== "") && !Movies.collecting
            onActivated: pageMovies.playFolder(true)
        }

        // rest of the column down to the bottom of the page
        LcarsBar {
            width: parent.width
            height: pageMovies.height - buttonColumn.y - (pageMovies.buttonHeight + pageMovies.vertSpacing) * 5
            colorA: Lcars.colorInactive
            colorB: Lcars.colorInactiveLight
        }
    }

    // brace between the BACK button and the list
    LcarsListBrace {
        id: listBrace
        x: buttonColumn.width + pageMovies.horzSpacing
        y: movieList.y
        width: Math.round(pageMovies.colWidth * 0.3)
        height: movieList.calculatedHeight
        relatedList: movieList
        relatedButton: backButton
        bendRadiusFactor: 0.12
        horzSpacing: pageMovies.horzSpacing
        vertSpacing: pageMovies.vertSpacing
    }

    LcarsListElement {
        id: movieList

        readonly property int availableHeight: pageMovies.height - y - pageMovies.vertSpacing

        x: listBrace.x + listBrace.width + pageMovies.horzSpacing
        y: elbowTopLeft.height + pageMovies.vertSpacing * 2
        width: pageMovies.width - x - pageMovies.rowHeight

        maxBtnCount: 10
        numberOfLeadingZeros: 3
        showSubheadings: true
        captionSubheadingRatio: 0.65
        controlBtnHeight: Math.round(pageMovies.height / 20)
        // PREVIOUS and NEXT start below the left end of the timer display
        controlBarWidth: nextTimer.x - x - pageMovies.horzSpacing
        // current folder in the top bar, right of the number of entries
        headerText: Movies.available ? (Movies.loading ? "Loading ..." : ("/" + Movies.folder))
                                     : "No movie folder (see Path in movies.ini)"
        spacerHeight: Math.round(pageMovies.height / 90)
        btnHeight: Math.floor((availableHeight - controlBtnHeight * 2 - spacerHeight * 2
                               - pageMovies.vertSpacing * (maxBtnCount + 1)) / maxBtnCount)
        horzSpacing: pageMovies.horzSpacing
        vertSpacing: pageMovies.vertSpacing

        controlButtonColor1: Lcars.colorLavenderLight
        controlButtonColor2: Lcars.colorLavender
        selectedColor1: Lcars.colorPurpleLight
        selectedColor2: Lcars.colorPurple
        // folders: slightly different color than the movies
        highlightColor1: "#ffcc99"
        highlightColor2: "#cc9966"

        onDrawCaption: (index) => {
            movieList.setCaption(index, Movies.name(index))
            movieList.setHighlighted(index, Movies.isFolder(index))
        }
        onDrawSubheading: (index) => movieList.setSubheading(index, Movies.description(index))

        // only a touched item, not one selected by scrolling (jumpToIndex)
        onItemClicked: (index) => {
            if (Movies.isFolder(index)) {
                SoundPlayer.play("/sounds/214_1.wav")
                Movies.open(index)  // folderChanged shows the new entries
            } else {
                SoundPlayer.play("/sounds/keyok2.wav")
                movieList.selectedItemIndex = -1
                pageMovies.playMovie(Movies.filePath(index))
            }
        }
    }

    // the movie on the whole page, with LCARS controls shown on touch
    Rectangle {
        id: playerArea
        anchors.fill: parent
        color: "black"
        visible: player.active

        property bool controlsVisible: true
        readonly property int barHeight: Math.round(pageMovies.height * 0.05)
        readonly property int buttonTextSize: Math.max(1, Math.round(pageMovies.height * 0.12 * 0.35 * 1.3))

        // shows the controls; they hide after a while (not while paused)
        function showControls() {
            playerArea.controlsVisible = true
            hideTimer.restart()
        }

        onVisibleChanged: {
            if (playerArea.visible) playerArea.showControls()
        }

        Timer {
            id: hideTimer
            interval: 5000
            onTriggered: {
                if (!player.paused && !seekArea.pressed) playerArea.controlsVisible = false
            }
        }

        MpvPlayer {
            id: player
            anchors.fill: parent
            hwdec: Movies.hwdec
            audioOutput: Movies.audioOutput
            Component.onCompleted: player.volume = Movies.volume
            onErrorOccurred: (message) => {
                console.log("Movies: cannot play the movie:", message)
                SoundPlayer.play("/sounds/denybeep4.wav")
            }
            onPausedChanged: playerArea.showControls()
            // the playback ended without STOP: played to the end, nothing to continue
            onActiveChanged: {
                if (!player.active) {
                    if (!pageMovies.stopping) pageMovies.lastPlaylist = []
                    pageMovies.stopping = false
                }
            }
        }

        // touch on the video: show or hide the controls
        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (playerArea.controlsVisible) {
                    playerArea.controlsVisible = false
                } else {
                    playerArea.showControls()
                }
            }
        }

        Item {
            id: controls
            anchors.fill: parent
            visible: playerArea.controlsVisible

            // black background of the top bar, the video must not shine through
            Rectangle {
                width: parent.width
                height: playerArea.barHeight + pageMovies.vertSpacing
                color: Lcars.colorBackground
            }

            // top: BACK, seek bar, next timer
            Row {
                id: topRow
                width: parent.width
                height: playerArea.barHeight
                spacing: pageMovies.horzSpacing

                LcarsCap {
                    width: Math.round(parent.width * 0.12)
                    height: parent.height
                    orientation: 3
                    colorA: Lcars.colorYellow
                    colorB: Lcars.colorYellowLight
                    caption: "01 BACK"
                    fontSizeFactor: 0.75
                    onClicked: {
                        SoundPlayer.play("/sounds/keyok2.wav")
                        pageMovies.stopMovie()
                    }
                }

                Rectangle {
                    id: seekArea
                    width: parent.width - x - topEndcap.width - pageMovies.horzSpacing
                    height: parent.height
                    property int touchPos: 0
                    property bool pressed: false
                    color: Lcars.colorMauveLight

                    LcarsBar {
                        width: seekArea.pressed ? seekArea.touchPos
                                                : ((player.duration > 0) ? Math.min(seekArea.width, player.position * seekArea.width / player.duration) : 0)
                        height: parent.height
                        anchors.bottom: parent.bottom
                        colorA: Lcars.colorOrange
                        colorB: Lcars.colorOrangeLight
                        visible: player.duration > 0
                    }

                    MouseArea {
                        anchors.fill: parent
                        onPressed: {
                            seekArea.touchPos = Math.max(0, Math.min(seekArea.width, mouseX))
                            seekArea.pressed = true
                            playerArea.showControls()
                            SoundPlayer.play("/sounds/keyok1.wav")
                        }
                        onPositionChanged: {
                            seekArea.touchPos = Math.max(0, Math.min(seekArea.width, mouseX))
                        }
                        onReleased: {
                            if (player.duration > 0) {
                                player.seekTo(seekArea.touchPos / seekArea.width * player.duration)
                                SoundPlayer.play("/sounds/keyok2.wav")
                            } else {
                                SoundPlayer.play("/sounds/203.wav")
                            }
                            seekArea.pressed = false
                            playerArea.showControls()
                        }
                    }

                    // black stripes, narrow at the ends and wide in the middle (as in the MPD client)
                    Row {
                        id: seeker
                        anchors.fill: parent
                        spacing: 0
                        property int itemWidth: (seeker.width - 4*50) / 51

                        Repeater {
                            id: seekerRepeater
                            model: 51
                            property real hChange: (seeker.itemWidth - 1) / 25
                            delegate: Item {
                                required property int index
                                height: seeker.height
                                width: 4 + (index == 0 ? 0 : seeker.itemWidth + (index-25) * seekerRepeater.hChange)
                                Rectangle {
                                    color: Lcars.colorBackground
                                    height: seeker.height
                                    width: 4
                                    anchors.right: parent.right
                                }
                            }
                        }
                    }
                }

                // wide enough for the timer display and the rounded end
                LcarsCap {
                    id: topEndcap
                    width: Math.round(playerTimer.width + playerArea.barHeight * 3)
                    height: parent.height
                    orientation: 1
                    colorA: Lcars.colorInactive
                    colorB: Lcars.colorInactiveLight
                }
            }

            // position, duration and name of the movie below the seek bar
            // (white on the video, a thin black outline for readability)
            Text {
                x: topRow.x + seekArea.x
                y: playerArea.barHeight + pageMovies.vertSpacing * 2
                width: parent.width - x - pageMovies.horzSpacing * 2
                elide: Text.ElideRight
                text: pageMovies.timeText(player.position, player.duration) + "/"
                      + pageMovies.timeText(player.duration, player.duration) + "  "
                      + pageMovies.movieName(player.source)
                font.family: Lcars.fontFamily
                font.capitalization: Font.AllUppercase
                font.pixelSize: Math.max(1, playerArea.barHeight * 0.8)
                color: Lcars.colorWhite
                style: Text.Outline
                styleColor: Lcars.colorBackground
            }

            // remaining time of the next running timer, in the gray cap
            NextTimerDisplay {
                id: playerTimer
                height: playerArea.barHeight
                x: topRow.x + topEndcap.x + topEndcap.width - width - height * 2
                y: topRow.y
                onClicked: pageMovies.pageRequest("Timer")
            }

            // bottom: << STOP PAUSE | volume | PLAY >> (as in the MPD client)
            Item {
                id: controlsArea
                width: Math.round(parent.width * 0.6)
                readonly property real mainWidth: width
                height: Math.round(parent.height * 0.22)
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: pageMovies.vertSpacing * 4

                // black outline around the bar (as around the inner ellipse):
                // a black shape slightly larger behind the bar
                Rectangle {
                    anchors.centerIn: controlBar
                    width: controlBar.width + pageMovies.vertSpacing * 2
                    height: controlBar.height + pageMovies.vertSpacing * 2
                    radius: controlBar.radius + pageMovies.vertSpacing
                    color: Lcars.colorBackground
                }

                LcarsBar {
                    id: controlBar
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    height: parent.height * 0.8
                    width: parent.width
                    radius: height * 0.4
                    colorA: Lcars.colorMauve
                    colorB: Lcars.colorMauveLight

                    Rectangle {
                        width: controlsArea.mainWidth * 0.6
                        height: controlsArea.height + pageMovies.vertSpacing*2
                        y: - pageMovies.vertSpacing - parent.y
                        x: (controlsArea.mainWidth - width) / 2
                        radius: height * 0.5
                        color: Lcars.colorBackground
                        Row {
                            id: innerEllipse
                            width: parent.width - pageMovies.horzSpacing * 2
                            height: parent.height - pageMovies.vertSpacing * 2
                            anchors.centerIn: parent
                            spacing: pageMovies.horzSpacing
                            readonly property real volumeWidth: Math.round(height * 0.6)
                            property real itemWidth: (width - volumeWidth - pageMovies.horzSpacing*3) / 3

                            Item {
                                width: innerEllipse.itemWidth
                                height: parent.height
                                LcarsPie {
                                    width: parent.height
                                    height: parent.height
                                    colorA: Lcars.colorPurpleLight
                                    colorB: Lcars.colorPurple
                                    startAngle: 180 * 16
                                    spanAngle: 180 * 16
                                    rotation: 90
                                }
                                LcarsBar {
                                    x: parent.width - width
                                    width: parent.width - parent.height/2 + 1
                                    height: parent.height
                                    colorA: Lcars.colorPurpleLight
                                    colorB: Lcars.colorPurple
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: "STOP"
                                    font.family: Lcars.fontFamily
                                    font.pixelSize: playerArea.buttonTextSize
                                    color: Lcars.colorText
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        SoundPlayer.play("/sounds/keyok2.wav")
                                        pageMovies.stopMovie()
                                    }
                                }
                            }

                            LcarsBar {
                                width: innerEllipse.itemWidth
                                height: parent.height
                                colorA: Lcars.colorViolet
                                colorB: Lcars.colorVioletLight
                                Text {
                                    anchors.centerIn: parent
                                    text: "PAUSE"
                                    font.family: Lcars.fontFamily
                                    font.pixelSize: playerArea.buttonTextSize
                                    color: Lcars.colorText
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        SoundPlayer.play("/sounds/keyok2.wav")
                                        player.paused = true
                                        playerArea.showControls()
                                    }
                                }
                            }

                            // volume: stripes, lit (orange) from the bottom up to the
                            // volume; touch or drag sets the volume (top: 100)
                            Item {
                                id: volumeColumn
                                width: innerEllipse.volumeWidth
                                height: parent.height

                                readonly property int stripeCount: 12
                                readonly property real gap: Math.max(2, height * 0.025)
                                // the stripes get thinner from top to bottom
                                function stripeWeight(i) { return 1 - 0.6 * i / (volumeColumn.stripeCount - 1) }
                                readonly property real weightSum: {
                                    var sum = 0
                                    for (var i = 0; i < volumeColumn.stripeCount; i++) sum += volumeColumn.stripeWeight(i)
                                    return sum
                                }
                                readonly property real stripeSpace: height - gap * (stripeCount - 1)

                                Column {
                                    anchors.fill: parent
                                    spacing: volumeColumn.gap
                                    Repeater {
                                        model: volumeColumn.stripeCount
                                        delegate: Rectangle {
                                            required property int index
                                            width: volumeColumn.width
                                            height: volumeColumn.stripeSpace * volumeColumn.stripeWeight(index) / volumeColumn.weightSum
                                            // lit: stripe (counted from the bottom) within the volume
                                            readonly property bool lit: (volumeColumn.stripeCount - index) <= Math.round(player.volume * volumeColumn.stripeCount / 100)
                                            color: lit ? Lcars.colorOrange : Lcars.colorLavender
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    function setVolume(mouseY) {
                                        var volume = Math.round((1 - mouseY / height) * 100 / pageMovies.volumeStep) * pageMovies.volumeStep
                                        volume = Math.max(0, Math.min(100, volume))
                                        player.volume = volume
                                        Movies.volume = volume
                                        playerArea.showControls()
                                    }
                                    onPressed: (mouse) => {
                                        SoundPlayer.play("/sounds/keyok1.wav")
                                        setVolume(mouse.y)
                                    }
                                    onPositionChanged: (mouse) => setVolume(mouse.y)
                                }
                            }

                            Item {
                                width: innerEllipse.itemWidth
                                height: parent.height
                                LcarsBar {
                                    width: parent.width - parent.height * 0.5 + 1
                                    height: parent.height
                                    colorA: Lcars.colorYellow
                                    colorB: Lcars.colorYellowLight
                                }
                                LcarsPie {
                                    x: parent.width - parent.height
                                    width: parent.height
                                    height: parent.height
                                    colorA: Lcars.colorYellow
                                    colorB: Lcars.colorYellowLight
                                    startAngle: 0 * 16
                                    spanAngle: 180 * 16
                                    rotation: 90
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: "PLAY"
                                    font.family: Lcars.fontFamily
                                    font.pixelSize: playerArea.buttonTextSize
                                    color: Lcars.colorText
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        SoundPlayer.play("/sounds/keyok2.wav")
                                        player.paused = false
                                        playerArea.showControls()
                                    }
                                }
                            }
                        }
                    }

                    // 30 seconds back
                    Item {
                        height: parent.height
                        width: controlsArea.mainWidth * 0.2
                        Text {
                            anchors.centerIn: parent
                            text: "«"   // «
                            font.family: Lcars.fontFamily
                            font.pixelSize: playerArea.buttonTextSize * 1.4
                            color: Lcars.colorText
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                SoundPlayer.play("/sounds/207.wav")
                                player.seek(-pageMovies.seekSeconds)
                                playerArea.showControls()
                            }
                        }
                    }

                    // 30 seconds forward
                    Item {
                        height: parent.height
                        width: controlsArea.mainWidth * 0.2
                        x: controlsArea.mainWidth - width
                        Text {
                            anchors.centerIn: parent
                            text: "»"   // »
                            font.family: Lcars.fontFamily
                            font.pixelSize: playerArea.buttonTextSize * 1.4
                            color: Lcars.colorText
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                SoundPlayer.play("/sounds/207.wav")
                                player.seek(pageMovies.seekSeconds)
                                playerArea.showControls()
                            }
                        }
                    }
                }
            }

        }
    }
}
