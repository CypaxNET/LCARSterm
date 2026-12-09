/**
* @file page_MusicPlayer.qml
*
* @brief A GUI page to display a MPD based music player client.
* @author Cypax
**/

//import "helperFunctions.js" as HelperFunctions
pragma ComponentBehavior: Bound

import QtQuick 2.4
import LCARS 1.0
import GUI_Templates 1.0

import LCARSterm

Page { // pageMusicPlayer
    id: pageMusicPlayer

    caption: "MPD Client"
    subheading: "Music player and database"

    property real rowHeight: pageMusicPlayer.height * 0.05
    property real colWidth: pageMusicPlayer.width * 0.25

    Item {
        id: mpdHandler

        property bool queueUpdated: false
        property bool statusUpdated: false
        property bool needToWriteSongInfo: false

        property int secondsElapsed: 0
        property int secondsDuration: 0
        property int playState: -1
        property int currentSongPos: -1
        property bool updatingDatabase: false   // MPD scans its music directory

        // title of a playlist entry; without title tag (e.g. a stream) the URL,
        // or the file name without folder and extension
        function playlistItemCaption(index) {
            const title = MPDClient.getPlaylistTitle(index)
            if (title !== "") {
                return title
            }
            const uri = MPDClient.getPlaylistURI(index)
            if (uri.indexOf("://") >= 0) {
                return uri
            }
            return uri.split("/").pop().replace(/\.[^.]*$/, "")
        }

        // cover of the current song; called again when the queue arrives,
        // because the song position can be known before the queue is
        function updateCoverImage() {
            if (mpdHandler.currentSongPos >= 0) {
                const pos = mpdHandler.currentSongPos
                const uri = MPDClient.getQueueURI(pos)
                if (uri === "INVALID INDEX") {
                    return   // queue not read yet; called again when it arrives
                }
                let artist = MPDClient.getQueueArtist(pos)
                let album = MPDClient.getQueueAlbum(pos)
                let title = MPDClient.getQueueTitle(pos)
                if (uri.indexOf("://") >= 0) {
                    // stream: no file; the station sends "artist - title"
                    // (the artist field holds the name of the station)
                    const sep = title.indexOf(" - ")
                    artist = (sep > 0) ? title.substring(0, sep) : ""
                    title = (sep > 0) ? title.substring(sep + 3) : ""
                    album = ""
                    coverImage.load("", artist, album, title)
                } else {
                    // own cover of the file, else searched online
                    coverImage.load(MPDClient.mpdImagePath + uri, artist, album, title)
                }
            }
        }

        Connections {
            target: MPDNotifier

            function onPlayerChanged() {
                console.log("player changed")
                MPDClient.updateStatus()
                // also sent when a stream reports the next song
                MPDClient.updateCurrentSong()
            }

            function onQueueChanged() {
                //console.log("queue changed")
                MPDClient.updateQueue()
                mpdHandler.queueUpdated = false
                mpdHandler.statusUpdated = false
            }

            function onOptionsChanged() {
                console.log("options changed")
                MPDClient.updateStatus()
            }

            function onMixerChanged() {
                console.log("mixer changed")
                MPDClient.updateStatus()
            }

            // a database update has started or finished
            function onDatabaseUpdate() {
                MPDClient.updateStatus()
            }
        }

        Connections {
            target: MPDClient

            function onConnectedToMPD() {
                MPDClient.updateQueue()
                MPDClient.updateStatus()
                mpdHandler.queueUpdated = false
                mpdHandler.statusUpdated = false
            }

            Component.onCompleted: {
                // the page may be created after MPD has already sent its status,
                // so request all values again (not only changed ones)
                MPDClient.refreshStatus()
                MPDClient.updateQueue()
                mpdHandler.queueUpdated = false
                mpdHandler.statusUpdated = false
            }

            function onCurrentSongTagsChanged(pos) {
                if (pos === MPDClient.getCurrentSongPos()) {
                    mpdHandler.writeSongInformation()
                    mpdHandler.updateCoverImage()   // next song of a stream
                }
            }

            function onUpdatingJobIDChanged(updatingJobID) {
                mpdHandler.updatingDatabase = (updatingJobID >= 0)
            }

            function onRepeatChanged(repeatState) {
                repeatButton.isSet = repeatState
            }

            function onRandomChanged(randomState) {
                randomButton.isSet = randomState
            }

            function onCurrentSongPosChanged(pos) {
                console.log("current song pos changed to " + pos)
                mpdHandler.writeSongInformation()
                cover_preview.animateMe = true
                mpdHandler.currentSongPos = pos
                mpdHandler.updateCoverImage()
                console.log("cover image: " + MPDClient.mpdImagePath + MPDClient.getQueueURI(pos))
            }

            function onQueueUpdated(count) {
                console.log("queue updated")
                MPDClient.updateStatus()
                mpdHandler.queueUpdated = true
                mpdHandler.updateCoverImage()
                // always: the queue is also read again when a stream reports
                // the next song (MPD updates the tags of the queue entry)
                mpdHandler.needToWriteSongInfo = false
                mpdHandler.writeSongInformation()
                if (list1.type == MPDClient.TYPE_QUEUE) {
                    list1.setItemCount(count)
                }
            }

            function onPlaylistUpdated(count) {
                console.log("playlist updated" + count)
                list2.setItemCount(count)
            }

            function onCurrentSongSecondsElapsedChanged(seconds) {
                console.log("secondsElapsed changed")
                mpdHandler.secondsElapsed = seconds
            }

            function onPlayStateChanged(playState) {
                console.log("secondsElapsed changed")
                // 1 = stopped, 2 = playing, 3 = paused
                mpdHandler.playState = playState
                if (timerSecondsElapsed.running) {
                    timerSecondsElapsed.restart() // to keep synchronous with actual elapsed time
                }
            }

            function onVolumeChanged(volume) {
                console.log("volume changed to "+volume)
                if (volume >= 0) {
                    scala.volume = volume
                } else {
                    scala.clearVolume()
                    SoundPlayer.play("/sounds/denybeep4.wav")
                }
            }

            function onArtistListChanged(count) {
                console.log("Artist count: "+count)
                list1.setItemCount(count)
            }

            function onAlbumListChanged(count) {
                if (MPDClient.TYPE_ALBUM === list1.type) {
                    list1.setItemCount(count)
                } else if (MPDClient.TYPE_ARTIST === list1.type) {
                    list2.setItemCount(count)
                }
            }

            function onGenreListChanged(count) {
                console.log("Genre count: "+count)
                list1.setItemCount(count)
            }

            function onTitleListChanged(count) {
                if ( (MPDClient.TYPE_ALBUM === list1.type) || (MPDClient.TYPE_GENRE === list1.type)  || (MPDClient.TYPE_ARTIST === list1.type) ) {
                    list2.setItemCount(count)
                }
                console.log("Title count: "+count)
            }

            function onPlaylistsChanged(count) {
                if ( (MPDClient.TYPE_PLAYLIST === list1.type) ) {
                    list1.setItemCount(count)
                }
                console.log("Playlists count: "+count)
            }

        }

        Timer {
            id: timerSecondsElapsed
            interval: 1000
            repeat: true
            triggeredOnStart: false
            running: mpdHandler.playState == 2 ? true : false
            onTriggered: {
                mpdHandler.secondsElapsed++
            }
        }

        Component.onCompleted: {
            listQueue()
        }

        function secondsToMMSS(secValue) {
            var minute
            var second
            minute = Math.floor(secValue / 60)
            second = Math.floor(secValue % 60)
            return (HelperFunctions.addLeadingZeros(minute, 2) + ":" + HelperFunctions.addLeadingZeros(second, 2))
        }

        function writeSongInformation() {
            var pos = MPDClient.getCurrentSongPos()
            if (true == mpdHandler.queueUpdated) {
                var title = MPDClient.getQueueTitle(pos)
                if ("" === title) {
                    // if we can't get the title, at least show the filename
                    title = MPDClient.getQueueURI(pos)
                    title = title.replace(/(.mp3)|(.mP3)|(.Mp3)|(.MP3)/g, "")
                    title = title.replace(/(.ogg)|(.ogG)|(.oGg)|(.oGG)|(.Ogg)|(.OgG)|(.OGg)|(.OGG)/g, "")
                    title = title.replace(/(.wma)|(.wmA)|(.wMa)|(.wMA)|(.Wma)|(.WmA)|(.WMa)|(.WMA)/g, "")
                }
                textTitle.text = title
                textArtist.text = MPDClient.getQueueArtist(pos)
                textAlbum.text =  MPDClient.getQueueAlbum(pos)
                textGenre.text =  MPDClient.getQueueGenre(pos)
                mpdHandler.secondsDuration = MPDClient.getQueueDuration(pos)
                mpdHandler.secondsElapsed = MPDClient.getCurrentSongSecondsElapsed()
                if (mpdHandler.secondsDuration > 0 )
                    textSongDuration.text = secondsToMMSS(mpdHandler.secondsDuration)
                else
                    textSongDuration.text = "n/a"
            } else {
                MPDClient.updateQueue()
                mpdHandler.needToWriteSongInfo = true
            }
        }

        function listQueue() {
            listBrace1.relatedButton = queueButton
            list1.type = MPDClient.TYPE_QUEUE // 5 = QUEUE
            list1.showSubheadings = true
            list2.showSubheadings = false
            list2.setItemCount(0)
            list1.setItemCount(MPDClient.getSongCount())
        }
    }

    Item {
        id: controlArea

        anchors.fill: parent

        Row {
            id: upperRow
            spacing: pageMusicPlayer.horzSpacing

            LcarsElbow {
                id: elbowTopLeft
                width: pageMusicPlayer.colWidth * 1.3
                height: pageMusicPlayer.height * 0.1
                bendRadius: elbowTopLeft.height * 0.4
                rowHeight: pageMusicPlayer.rowHeight
                colWidth: pageMusicPlayer.colWidth
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
            }

            LcarsBar {
                id: firstRowBar
                width: pageMusicPlayer.width * 0.25
                height: pageMusicPlayer.rowHeight
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight

                // page caption at the left end of this bar (the bar keeps its
                // size, other elements are aligned to it)
                Rectangle {
                    height: parent.height
                    width: captionText.paintedWidth + pageMusicPlayer.horzSpacing
                    color: Lcars.colorBackground
                    // capital letters exactly as high as the bar (BarText)
                    BarText {
                        id: captionText
                        anchors.baseline: parent.bottom
                        text: pageMusicPlayer.caption
                        color: Lcars.colorSky
                    }
                }
            }

            LcarsBar {
                id: secondRowBar
                width: pageMusicPlayer.width * 0.02
                height: pageMusicPlayer.rowHeight
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
            }


            LcarsCap {
                id: rowTopEndcap
                width: pageMusicPlayer.width - x
                height: pageMusicPlayer.rowHeight
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
                orientation: 1
            }
        }

        // remaining time of the next running timer, at the right end of the top bar
        NextTimerDisplay {
            height: pageMusicPlayer.rowHeight
            x: upperRow.x + rowTopEndcap.x + rowTopEndcap.width - width - height * 2
            y: upperRow.y
            onClicked: pageMusicPlayer.pageRequest("Timer")
        }

        Item {

            id: upperArea
            width: parent.width
            height: parent.height * 0.5
            y: elbowTopLeft.height + pageMusicPlayer.vertSpacing

            Column {
                id: buttonColumn
                height: buttonHeight*3 + pageMusicPlayer.vertSpacing*2
                width: pageMusicPlayer.colWidth
                spacing: pageMusicPlayer.vertSpacing

                property int buttonHeight: pageMusicPlayer.height * 0.13
                property int buttonCaptionOffset: 2

                LcarsBar {
                    id: menuButton
                    width: buttonColumn.width * 0.9
                    x: buttonColumn.width * 0.1
                    height: buttonColumn.buttonHeight * 0.9
                    colorA: Lcars.colorYellowLight
                    colorB: Lcars.colorYellow
                    Text {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: parent.height * 0.04
                        anchors.right: parent.right
                        anchors.rightMargin: parent.width * 0.04
                        text: "01 MENU"
                        font.family: Lcars.fontFamily
                        font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                        color: Lcars.colorText
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            SoundPlayer.play("/sounds/keyok2.wav")
                            pageMusicPlayer.menuRequest()
                        }
                    }
                }

                LcarsBar {
                    id: buttonTimer
                    width: buttonColumn.width * 0.9
                    x: buttonColumn.width * 0.1
                    height: buttonColumn.buttonHeight * 1.05
                    colorA: Lcars.colorLavender
                    colorB: Lcars.colorLavenderLight
                    Text {
                        id: text_BtnJumpTo1
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: parent.height * 0.04
                        anchors.right: parent.right
                        anchors.rightMargin: parent.width * 0.04
                        text: pageMusicPlayer.jumpCaption(0) !== "" ? "02 " + pageMusicPlayer.jumpCaption(0) : ""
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
                            pageMusicPlayer.pageRequest(pageMusicPlayer.jumpToPages.split("|")[0])
                        }
                    }
                }


                LcarsBar {
                    id: btn_ShuffleQueue
                    width: buttonColumn.width * 0.9
                    x: buttonColumn.width * 0.1
                    height: buttonColumn.buttonHeight * 1.05
                    colorA: Lcars.colorPurple
                    colorB: Lcars.colorPurpleLight
                    Text {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: parent.height * 0.04
                        anchors.right: parent.right
                        anchors.rightMargin: parent.width * 0.04
                        text: "03 SHUFFLE QUEUE"
                        font.family: Lcars.fontFamily
                        font.capitalization: Font.AllUppercase
                        font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                        color: Lcars.colorText
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            SoundPlayer.play("/sounds/keyok2.wav")
                            MPDClient.shuffle()
                        }
                    }
                }


                /*
                LcarsBar {
                    id: databaseButton
                    width: buttonColumn.width
                    height: buttonColumn.buttonHeight
                    colorA: Lcars.colorMauveLight
                    colorB: Lcars.colorMauve
                    Text {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: parent.height * 0.04
                        anchors.left: parent.left
                        anchors.leftMargin: parent.width * 0.04
                        text: "02 DATABASE"
                        font.family: Lcars.fontFamily
                        font.pixelSize: Math.max(1, (parent.height * 0.35 * 1.3))
                        color: Lcars.colorText
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            SoundPlayer.play("/sounds/keyok2.wav")
                            //TODO
                        }
                    }
                }
                */

                LcarsElbow {
                    id: elbowMiddleTop
                    width: pageMusicPlayer.colWidth * 1.3
                    height: upperArea.height - buttonColumn.height - pageMusicPlayer.vertSpacing
                    bendRadius: elbowMiddleTop.height * 0.3
                    rowHeight: (pageMusicPlayer.rowHeight - pageMusicPlayer.vertSpacing) / 2
                    colWidth: pageMusicPlayer.colWidth
                    colorA: Lcars.colorInactive
                    colorB: Lcars.colorInactiveLight
                    isMirrored: true
                    rotation: 180
                }
            }


            Row {
                id: middleRowTop
                spacing: pageMusicPlayer.horzSpacing
                x: pageMusicPlayer.horzSpacing + elbowMiddleTop.width
                y: parent.height - height
                height: (pageMusicPlayer.rowHeight - pageMusicPlayer.vertSpacing) / 2
                width: pageMusicPlayer.width - x

                Rectangle {
                    id: seekArea
                    width: parent.width - elbowVolume.width - pageMusicPlayer.horzSpacing
                    height: pageMusicPlayer.rowHeight
                    property int touchPos: 0
                    property bool pressed: false
                    color: Lcars.colorMauveLight

                    LcarsBar {
                        id: songPos
                        width: (seekArea.pressed ? seekArea.touchPos : ( mpdHandler.secondsDuration > 0 ? mpdHandler.secondsElapsed * (seekArea.width) / mpdHandler.secondsDuration : 0))
                        //width: (leftBrace.width - pageMusicPlayer.horzSpacing)    //+ pageMusicPlayer.horzSpacing) * 2
                        height: parent.height
                        anchors.bottom: parent.bottom
                        //radius: Math.min(height, width) / 4
                        colorA: Lcars.colorOrange
                        colorB: Lcars.colorOrangeLight
                        visible: mpdHandler.secondsDuration > 0 ? true : false
                    }

                    MouseArea {
                        anchors.fill: parent
                        onPressed: {
                            if ((mouseX >= seekArea.x) && (mouseX <= seekArea.width - 0)) seekArea.touchPos = mouseX
                            seekArea.pressed = true
                            SoundPlayer.play("/sounds/keyok1.wav")
                        }
                        onPositionChanged: {
                            if ((mouseX >= seekArea.x) && (mouseX <= seekArea.width - 0)) seekArea.touchPos = mouseX
                            seekArea.pressed = true
                        }
                        onReleased:  {
                            if (mpdHandler.secondsDuration > 0) {
                                if (MPDClient.seek(seekArea.touchPos / seekArea.width * mpdHandler.secondsDuration)) {
                                    SoundPlayer.play("/sounds/keyok2.wav")
                                }
                            }
                            else {
                                SoundPlayer.play("/sounds/203.wav")
                            }
                            seekArea.pressed = false
                        }
                    }

                    Row {
                        id: seeker
                        anchors.fill: parent
                        spacing: 0
                        property int itemWidth: (seeker.width - 4*50) / 51
                        property int touchPos: 0
                        property bool pressed: false
                        property int volume: 0


                        Repeater {
                            id: seekerRepeater
                            model: 51
                            property real hChange: (seeker.itemWidth - 1) / 25
                            property real sumitemWidth: 51 * seeker.itemWidth + 50 * 4
                            delegate: Item {
                                required property int index
                                property bool selected: false
                                height: seeker.height
                                width: 4 + (index == 0 ? 0 : seeker.itemWidth + (index-25) * seekerRepeater.hChange)
                                Rectangle {
                                    color: Lcars.colorBackground
                                    height: seeker.height
                                    width: 4 //pageMusicPlayer.horzSpacing
                                    anchors.right: parent.right
                                }
                            }
                        }
                    }
                }

                LcarsElbow {
                    id: elbowVolume
                    width: pageMusicPlayer.width*0.12
                    rowHeight: pageMusicPlayer.rowHeight // - pageMusicPlayer.vertSpacing) / 2
                    height: pageMusicPlayer.height * 0.1
                    colWidth: width * 0.6
                    colorA: Lcars.colorLavenderLight
                    colorB: Lcars.colorLavender
                    bendRadius: elbowVolume.height * 0.2
                    isMirrored: true
                    Text {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: parent.height * 0.04
                        anchors.right: parent.right
                        anchors.rightMargin: parent.width * 0.04
                        text: "INC"
                        font.family: Lcars.fontFamily
                        font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                        color: Lcars.colorText
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (scala.volume < 100) {
                                MPDClient.setVolume(Math.min(100, scala.volume + 10))
                                SoundPlayer.play("/sounds/keyok2.wav")
                            }
                            else {
                                SoundPlayer.play("/sounds/denybeep4.wav")
                            }

                        }
                    }
                }


            }


            Item {
                id: songArea
                x: firstRowBar.x
                height: upperArea.height - pageMusicPlayer.vertSpacing - elbowMiddleTop.height + cover_preview.elbowHeight
                width: parent.width - x

                Row {
                    spacing: pageMusicPlayer.horzSpacing
                    height: songArea.height - textTitle.height*0.67 - pageMusicPlayer.vertSpacing
                    width: parent.width
                    y: textTitle.height*0.67 + pageMusicPlayer.vertSpacing


                    Item {
                        id: cover_preview
                        width: firstRowBar.width
                        height: parent.height
                        x: firstRowBar.x
                        property bool animateMe: false
                        property int elbowHeight: buttonColumn.buttonHeight *0.9 * 0.4

                        Timer {
                            interval: 600
                            running: cover_preview.animateMe
                            triggeredOnStart: false
                            repeat: false
                            onTriggered: {
                                cover_preview.animateMe = false
                            }
                        }

                        states: [
                            State {
                                name: "preview_closed"
                                when: cover_preview.animateMe
                                PropertyChanges { leftBrace.x: (cover_preview.width-leftBrace.width)/2-pageMusicPlayer.horzSpacing*3 }
                                PropertyChanges { rightBrace.x: (cover_preview.width)/2+pageMusicPlayer.horzSpacing*3 }
                                PropertyChanges { coverImage.visible: false }
                            },
                            State {
                                name: "preview_open"
                                when: !cover_preview.animateMe
                                PropertyChanges { leftBrace.x: 0 }
                                PropertyChanges { rightBrace.x: cover_preview.width-rightBrace.width }
                                PropertyChanges { coverImage.visible: true }
                            }
                        ]

                        transitions: [
                            Transition {
                                from: "preview_open"; to: "preview_closed"
                                SequentialAnimation {
                                    PropertyAction { property: "visible" }
                                    PropertyAnimation { property: "x"; duration: 300; easing.type: Easing.InOutQuad }
                                }
                            },
                            Transition {
                                from: "preview_closed"; to: "preview_open"
                                SequentialAnimation {
                                    PropertyAnimation { property: "x"; duration: 300; easing.type: Easing.InOutQuad }
                                    PropertyAction { property: "visible" }
                                }
                            }
                        ]

                        LcarsBrace {
                            id: leftBrace
                            height: parent.height
                            width: parent.width * 0.15
                            capColorA: Lcars.colorYellowLight
                            capColorB: Lcars.colorYellow
                            colorA: Lcars.colorPurpleLight
                            colorB: Lcars.colorPurple
                            barHeight: height - cover_preview.elbowHeight*2
                            barWidth: width * 0.3
                            bendRadius: pageMusicPlayer.vertSpacing
                            rowHeight: pageMusicPlayer.vertSpacing
                            spacing: pageMusicPlayer.vertSpacing
                            bRight: false
                        }

                        Image {
                            anchors.centerIn: parent
                            width: parent.height * 0.85
                            height: width
                            fillMode: Image.Stretch
                            scale: 0.8
                            source: "qrc:///resources/default.png"
                            visible: coverImage.visible
                        }

                        LcarsPreviewImage {
                            id: coverImage
                            anchors.centerIn: parent
                            width: parent.height * 0.85
                            height: width
                        }

                        LcarsBrace {
                            id: rightBrace
                            x: parent.width - width
                            height: parent.height
                            width: parent.width * 0.15
                            capColorA: Lcars.colorYellowLight
                            capColorB: Lcars.colorYellow
                            colorA: Lcars.colorPurpleLight
                            colorB: Lcars.colorPurple
                            barHeight: height - cover_preview.elbowHeight*2
                            barWidth: width * 0.3
                            bendRadius: pageMusicPlayer.vertSpacing
                            rowHeight: pageMusicPlayer.vertSpacing
                            spacing: pageMusicPlayer.vertSpacing
                            bRight: true
                        }

                    }

                    Item {
                        id: songInfoArea
                        width: parent.width - x
                        height: parent.height

                        Row {
                            id: rowId3TagInfo
                            y: pageMusicPlayer.height * 0.04 * -0.25
                            width: parent.width
                            height: parent.height * 0.48

                            Column {
                                id: captionsColumn
                                width: parent.width * 0.25
                                spacing: pageMusicPlayer.vertSpacing
                                Text {
                                    text: "ARTIST"
                                    height: pageMusicPlayer.height * 0.06
                                    font.family: Lcars.fontFamily
                                    //font.capitalization: Font.AllUppercase
                                    font.pixelSize: Math.max(1, pageMusicPlayer.height * 0.04 * 1.3)
                                    color: Lcars.colorYellow
                                }
                                Text {
                                    text: "ALBUM"
                                    height: pageMusicPlayer.height * 0.06
                                    font.family: Lcars.fontFamily
                                    //font.capitalization: Font.AllUppercase
                                    font.pixelSize: Math.max(1, pageMusicPlayer.height * 0.04 * 1.3)
                                    color: Lcars.colorPurpleLight
                                }
                                Text {
                                    text: "GENRE"
                                    height: pageMusicPlayer.height * 0.06
                                    font.family: Lcars.fontFamily
                                    //font.capitalization: Font.AllUppercase
                                    font.pixelSize: Math.max(1, pageMusicPlayer.height * 0.04 * 1.3)
                                    color: Lcars.colorPurpleLight
                                }
                                Text {
                                    text: "DURATION"
                                    height: pageMusicPlayer.height * 0.06
                                    font.family: Lcars.fontFamily
                                    //font.capitalization: Font.AllUppercase
                                    font.pixelSize: Math.max(1, pageMusicPlayer.height * 0.04 * 1.3)
                                    color: Lcars.colorPurpleLight
                                }
                            }

                            Column {
                                id: valuesColumn
                                x: captionsColumn.width + pageMusicPlayer.horzSpacing
                                width: parent.width - x
                                spacing: pageMusicPlayer.vertSpacing
                                LcarsScrollText {
                                    id: textArtist
                                    width: parent.width
                                    height: pageMusicPlayer.height * 0.06
                                    color: Lcars.colorMauveLight
                                    text: "???"
                                    font.family: Lcars.fontFamily
                                    font.pixelSize: Math.max(1, pageMusicPlayer.height * 0.04 * 1.3)
                                    interval: 40
                                    pauseDuration: 2000
                                    scrollEnabled: pageMusicPlayer.visible
                                }
                                LcarsScrollText {
                                    id: textAlbum
                                    width: parent.width
                                    height: pageMusicPlayer.height * 0.06
                                    color: Lcars.colorStratos
                                    text: "???"
                                    font.family: Lcars.fontFamily
                                    font.pixelSize: Math.max(1, pageMusicPlayer.height * 0.04 * 1.3)
                                    interval: 40
                                    pauseDuration: 2000
                                    scrollEnabled: pageMusicPlayer.visible
                                }
                                LcarsScrollText {
                                    id: textGenre
                                    width: parent.width
                                    height: pageMusicPlayer.height * 0.06
                                    color: Lcars.colorStratos
                                    text: "???"
                                    font.family: Lcars.fontFamily
                                    font.pixelSize: Math.max(1, pageMusicPlayer.height * 0.04 * 1.3)
                                    interval: 40
                                    pauseDuration: 2000
                                    scrollEnabled: pageMusicPlayer.visible
                                }
                                Text {
                                    id: textSongDuration
                                    //y: rowId3TagInfo.height + rowId3TagInfo.y + pageMusicPlayer.vertSpacing
                                    text: "??:??"
                                    font.family: Lcars.fontFamily
                                    font.capitalization: Font.AllUppercase
                                    font.pixelSize: Math.max(1, pageMusicPlayer.height * 0.04 * 1.3)
                                    color: Lcars.colorStratos
                                }
                            }
                        }



                        Text {
                            id: textSongElapsed
                            y: parent.height - textSongElapsed.font.pixelSize * 1.25
                            text: seekArea.pressed ? mpdHandler.secondsToMMSS(seekArea.touchPos / seekArea.width * mpdHandler.secondsDuration) : mpdHandler.secondsToMMSS(mpdHandler.secondsElapsed)
                            font.family: Lcars.fontFamily
                            font.capitalization: Font.AllUppercase
                            font.pixelSize: Math.max(1, songInfoArea.height * 0.2 * 1.3)
                            color: Lcars.colorYellowLight
                        }


                        Text {
                            id: text_Info
                            //anchors.top: textSongElapsed.top
                            anchors.bottom: textSongElapsed.bottom
                            anchors.right: parent.right
                            anchors.rightMargin: pageMusicPlayer.horzSpacing
                            text: "MPD: " + MPDClient.hostname+":"+MPDClient.port + "\r\nSong ID: " + MPDClient.currentSongID + "\r\nPlaying " + (MPDClient.currentSongPos+1) + " of " + queueCount
                            font.family: Lcars.fontFamily
                            font.pixelSize: Math.max(1, textSongElapsed.height * 0.18 * 1.3)
                            verticalAlignment: Text.AlignBottom
                            horizontalAlignment: Text.AlignRight
                            color: Lcars.colorMediumgrey
                            property int queueCount: 0
                            Connections {
                                target: MPDClient
                                function onSongCountChanged(songCount) {
                                    text_Info.queueCount = songCount
                                }
                                function onQueueUpdated(count) {
                                    text_Info.queueCount = count
                                }
                            }
                        }


                    }
                }

                LcarsScrollText {
                    id: textTitle
                    width: parent.width
                    height: buttonColumn.buttonHeight * 0.8
                    color: Lcars.colorMauveLight
                    text: "???"
                    anchors.top: parent.top
                    anchors.topMargin: font.pixelSize * -(0.25 * 1.3)
                    font.family: Lcars.fontFamily
                    //font.capitalization: Font.AllUppercase
                    //font.pixelSize: Math.max(1, (textTitle.height * 0.6))
                    font.pixelSize: Math.max(1, (textTitle.height * 0.6 * 1.3))
                    interval: 40
                    pauseDuration: 2000
                    scrollEnabled: pageMusicPlayer.visible
                }


            }

        }

        Item {
            id: lowerArea
            width: parent.width
            height: parent.height - y
            y: upperArea.y + upperArea.height + pageMusicPlayer.vertSpacing

            Column {
                id: lowerColumn
                width: elbowMiddleTop.width
                height: parent.height
                spacing: pageMusicPlayer.vertSpacing

                LcarsElbow {
                    id: elbowMiddleBottom
                    width: elbowMiddleTop.width
                    height: pageMusicPlayer.height * 0.07
                    bendRadius: elbowMiddleTop.height * 0.3
                    rowHeight: (pageMusicPlayer.rowHeight - pageMusicPlayer.vertSpacing) / 2
                    colWidth: pageMusicPlayer.colWidth
                    colorA: Lcars.colorInactive
                    colorB: Lcars.colorInactiveLight
                    isMirrored: false
                }

                LcarsBar {
                    id: repeatButton
                    width: elbowMiddleBottom.colWidth
                    height: (lowerColumn.height - elbowMiddleBottom.height - pageMusicPlayer.vertSpacing*3)/3
                    colorA: Lcars.colorMauveLight
                    colorB: Lcars.colorMauve
                    property bool isSet: false
                    Text {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: parent.height * 0.04
                        anchors.left: parent.left
                        anchors.leftMargin: parent.width * 0.04
                        text: "04 REPEAT"
                        font.family: Lcars.fontFamily
                        font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                        color: Lcars.colorText
                    }
                    Rectangle {
                        height: parent.height+1
                        width: parent.isSet ? pageMusicPlayer.horzSpacing : parent.width * 0.1+1
                        x: parent.width * 0.9
                        color: Lcars.colorBackground
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            SoundPlayer.play("/sounds/keyok2.wav")
                            MPDClient.repeat(!MPDClient.getStatusRepeat())
                        }
                    }
                }

                LcarsBar {
                    id: randomButton
                    width: elbowMiddleBottom.colWidth
                    height: (lowerColumn.height - elbowMiddleBottom.height - pageMusicPlayer.vertSpacing*3)/3
                    colorA: Lcars.colorMauve
                    colorB: Lcars.colorMauveLight
                    property bool isSet: false
                    Text {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: parent.height * 0.04
                        anchors.left: parent.left
                        anchors.leftMargin: parent.width * 0.04
                        text: "05 RANDOM"
                        font.family: Lcars.fontFamily
                        font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                        color: Lcars.colorText
                    }
                    Rectangle {
                        height: parent.height+1
                        width: parent.isSet ? pageMusicPlayer.horzSpacing : parent.width * 0.1+1
                        x: parent.width * 0.9
                        color: Lcars.colorBackground
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            SoundPlayer.play("/sounds/keyok2.wav")
                            MPDClient.random(!MPDClient.getStatusRandom())
                        }
                    }
                }

                LcarsBar {
                    id: databaseButton
                    width: elbowMiddleBottom.colWidth
                    height: (lowerColumn.height - elbowMiddleBottom.height - pageMusicPlayer.vertSpacing*3)/3
                    colorA: Lcars.colorPurpleLight
                    colorB: Lcars.colorPurple
                    Text {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: parent.height * 0.04
                        anchors.left: parent.left
                        anchors.leftMargin: parent.width * 0.04
                        text: "06 DATABASE"
                        font.family: Lcars.fontFamily
                        font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                        color: Lcars.colorText
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            SoundPlayer.play("/sounds/keyok2.wav")
                            controlArea.visible = false
                            databaseArea.visible = true
                        }
                    }
                }

            }

            Column {
                id: volumeControlArea
                x: parent.width - width
                y: elbowMiddleBottom.height + pageMusicPlayer.vertSpacing
                width: elbowVolume.colWidth
                height: parent.height - y
                spacing: pageMusicPlayer.vertSpacing

                Item {
                    width:parent.width
                    height: parent.height - volumeDownButton.height - pageMusicPlayer.vertSpacing
                    Column {
                        id: scala
                        anchors.fill: parent
                        spacing: pageMusicPlayer.vertSpacing
                        property int itemHeight: (scala.height - scala.spacing*10) / 11
                        property int touchPos: 0
                        property bool pressed: false
                        property int volume: 0

                        function clearVolume() {
                            for (var i = 0; i < scalaRepeater.count; i++) {
                                scalaRepeater.itemAt(i).selected = false
                            }
                        }

                        Repeater {
                            id: scalaRepeater
                            model: 11
                            property real hChange: (scala.itemHeight - 1) / 5
                            property real sumItemHeight: 11 * scala.itemHeight + 10 * scala.spacing
                            delegate: Rectangle {
                                required property int index
                                property bool selected: false
                                width: scala.width
                                height: index == 0 ? scala.height - scalaRepeater.sumItemHeight + scala.itemHeight + (5-index) * scalaRepeater.hChange : scala.itemHeight + (5-index) * scalaRepeater.hChange
                                color: selected ? Lcars.colorOrangeLight : Lcars.colorLavender
                            }
                        }

                        onVolumeChanged: {
                            if (volume > 100) volume = 100
                            if (volume < 0) volume = 0
                            var index = 10 - Math.round(volume / 10)
                            for (var i = 0; i < scalaRepeater.count; i++) {
                                if ((i+1) < index)
                                    scalaRepeater.itemAt(i).selected = false
                                else
                                    scalaRepeater.itemAt(i).selected = true
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onPressed: {
                            if ((mouseY >= 0) && (mouseY <= scala.height)) scala.touchPos = mouseY
                            scala.pressed = true
                            SoundPlayer.play("/sounds/keyok1.wav")
                        }
                        onPositionChanged: {
                            if ((mouseY >= 0) && (mouseY <= scala.height)) scala.touchPos = mouseY
                            scala.volume = 100 - scala.touchPos / scala.height * 100
                            MPDClient.setVolume(scala.volume)
                            scala.pressed = true
                        }
                        onReleased:  {
                            scala.pressed = false
                            scala.volume = 100 - scala.touchPos / scala.height * 100
                            MPDClient.setVolume(scala.volume)
                            SoundPlayer.play("/sounds/keyok2.wav")
                        }
                    }
                }


                LcarsBar {
                    id: volumeDownButton
                    width: parent.width
                    height: elbowVolume.height
                    colorA: Lcars.colorPurpleLight
                    colorB: Lcars.colorPurple
                    Text {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: parent.height * 0.04
                        anchors.right: parent.right
                        anchors.rightMargin: parent.width * 0.04
                        text: "DEC"
                        font.family: Lcars.fontFamily
                        font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                        color: Lcars.colorText
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (scala.volume > 0) {
                                MPDClient.setVolume(Math.max(0, scala.volume - 10))
                                SoundPlayer.play("/sounds/keyok2.wav")
                            }
                            else {
                                SoundPlayer.play("/sounds/denybeep4.wav")
                            }
                        }
                    }
                }
            }

            Item {
                id: controlsArea
                width: seekArea.width-1
                height: parent.height - y - pageMusicPlayer.vertSpacing*5
                x: middleRowTop.x
                y: elbowMiddleBottom.height + pageMusicPlayer.vertSpacing
                LcarsBar {
                    //anchors.centerIn: parent
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: parent.height * 0.8 //repeatButton.height*2 + pageMusicPlayer.vertSpacing
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    radius: height * 0.4
                    colorA: Lcars.colorMauve
                    colorB: Lcars.colorMauveLight

                    Rectangle {
                        width: parent.width * 0.6
                        height: controlsArea.height + pageMusicPlayer.vertSpacing*2
                        //anchors.centerIn: parent
                        y: - pageMusicPlayer.vertSpacing - parent.y
                        anchors.horizontalCenter: parent.horizontalCenter
                        radius: height * 0.5
                        color: Lcars.colorBackground
                        Row {
                            id: innerEllipse
                            width: parent.width - pageMusicPlayer.horzSpacing * 2
                            height: parent.height - pageMusicPlayer.vertSpacing * 2
                            anchors.centerIn: parent
                            spacing: pageMusicPlayer.horzSpacing
                            property real itemWidth: (width - pageMusicPlayer.horzSpacing*2) / 3

                            Item {
                                id: stopbutton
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
                                    font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                                    color: Lcars.colorText
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        MPDClient.stop()
                                        SoundPlayer.play("/sounds/keyok2.wav")
                                    }
                                }

                            }

                            LcarsBar {
                                id: pauseButton
                                width: innerEllipse.itemWidth
                                height: parent.height
                                colorA: Lcars.colorViolet
                                colorB: Lcars.colorVioletLight
                                Text {
                                    anchors.centerIn: parent
                                    text: "PAUSE"
                                    font.family: Lcars.fontFamily
                                    font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                                    color: Lcars.colorText
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        var playState = MPDClient.getStatusPlayState();
                                        if (2 === playState) {
                                            SoundPlayer.play("/sounds/keyok2.wav")
                                            MPDClient.pause(true)
                                        } else if (3 === playState) {
                                            SoundPlayer.play("/sounds/keyok2.wav")
                                            MPDClient.pause(false)
                                        }
                                    }
                                }

                            }

                            Item {
                                id: playButton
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
                                    font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                                    color: Lcars.colorText
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        MPDClient.play()
                                        SoundPlayer.play("/sounds/keyok2.wav")
                                    }
                                }

                            }

                        }
                    }

                    Item {
                        id: prevButton
                        height: parent.height
                        width: parent.width * 0.2
                        Text {
                            anchors.centerIn: parent
                            text: "PREV"
                            font.family: Lcars.fontFamily
                            font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                            color: Lcars.colorText
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                MPDClient.prev()
                                SoundPlayer.play("/sounds/207.wav")
                            }
                        }
                    }

                    Item {
                        id:nextButton
                        height: parent.height
                        width: parent.width * 0.2
                        x: parent.width - width
                        Text {
                            anchors.centerIn: parent
                            text: "NEXT"
                            font.family: Lcars.fontFamily
                            font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                            color: Lcars.colorText
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                MPDClient.next()
                                SoundPlayer.play("/sounds/207.wav")
                            }
                        }
                    }

                    //spacing: pageMusicPlayer.horzSpacing
            /*
                    LcarsCap {
                        id: btnPrev
                        width: parent.width * 0.35
                        height: parent.height
                        orientation: 3
                        property bool allowAction: true
                        colorA: allowAction ? Lcars.colorLavenderLight : Lcars.colorInactiveLight
                        colorB: allowAction ? Lcars.colorLavender : Lcars.colorInactive
                        Text {
                            anchors.fill: parent
                            anchors.margins: 10
                            verticalAlignment: Text.AlignTop
                            horizontalAlignment: Text.AlignLeft
                            text: "15 PREV"
                            font.family: Lcars.fontFamily
                            font.pixelSize: 26
                            color: "#000000"
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (parent.allowAction) {
                                    MPDClient.prev()
                                    SoundPlayer.play("/sounds/keyok2.wav")
                                }
                                else {
                                    SoundPlayer.play("/sounds/denybeep4.wav")
                                }
                            }
                        }
                    }

                    Rectangle {
                        color: "yellow"
                        height: parent.height
                        width: parent.width * 0.3  - pageMusicPlayer.vertSpacing*2
                    }
                    LcarsCap {
                        id: nextButton
                        width: parent.width * 0.35
                        height: parent.height
                        colorA: Lcars.colorInactiveLight
                        colorB: Lcars.colorInactive
                        orientation: 1
                    }
                    */
                }

            }


        }

    }


///////////////////////////////////////////////////////////////////////////
///////////////////////////////////////////////////////////////////////////
///////////////////////////////////////////////////////////////////////////
///////////////////////////////////////////////////////////////////////////


    Item {
        id: databaseArea
        visible: false
        anchors.fill: parent


        Text {
            id: titleTextPlaylist
            anchors.top: parent.top
            anchors.left: buttonsColumn.right
            anchors.leftMargin: pageMusicPlayer.horzSpacing + listBrace1.privateRightElbowsWidth
            text: "NOW PLAYING " + textSongElapsed.text + " / " + textSongDuration.text + " / " + textTitle.text
            font.family: Lcars.fontFamily
            font.pixelSize: Math.max(1, (pageMusicPlayer.rowHeight * 0.8 * 1.3))
            color: Lcars.colorLightgrey
        }

        Column {
            id: buttonsColumn
            height: parent.height
            width: elbowMiddleBottom.colWidth
            spacing: pageMusicPlayer.vertSpacing
            property int btnHeight: (height - pageMusicPlayer.vertSpacing * 7) / 8

            LcarsBar {
                id: controlButton
                width: buttonsColumn.width
                height: buttonsColumn.btnHeight
                colorA: Lcars.colorYellowLight
                colorB: Lcars.colorYellow
                Text {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: parent.height * 0.04
                    anchors.left: parent.left
                    anchors.leftMargin: parent.width * 0.04
                    text: "01 BACK"
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                    color: Lcars.colorText
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        SoundPlayer.play("/sounds/keyok2.wav")
                        databaseArea.visible = false
                        controlArea.visible = true
                    }
                }
            }

            LcarsBar {
                id: artistsButton
                width: buttonsColumn.width
                height: buttonsColumn.btnHeight
                colorA: Lcars.colorLavenderLight
                colorB: Lcars.colorLavender
                Text {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: parent.height * 0.04
                    anchors.left: parent.left
                    anchors.leftMargin: parent.width * 0.04
                    text: "02 ARTISTS"
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                    color: Lcars.colorText
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        SoundPlayer.play("/sounds/keyok2.wav")
                        listBrace1.relatedButton = artistsButton
                        list1.type = MPDClient.TYPE_ARTIST // 0 = ARTIST
                        list1.showSubheadings = false
                        list2.showSubheadings = true
                        list2.setItemCount(0)
                        MPDClient.listArtist()
                    }
                }
            }

            LcarsBar {
                id: albumButton
                width: buttonsColumn.width
                height: buttonsColumn.btnHeight
                colorA: Lcars.colorLavenderLight
                colorB: Lcars.colorLavender
                Text {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: parent.height * 0.04
                    anchors.left: parent.left
                    anchors.leftMargin: parent.width * 0.04
                    text: "03 ALBUMS"
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                    color: Lcars.colorText
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        SoundPlayer.play("/sounds/keyok2.wav")
                        listBrace1.relatedButton = albumButton
                        list1.type = MPDClient.TYPE_ALBUM // 1 = ALBUM
                        list1.showSubheadings = false
                        list2.showSubheadings = true
                        list2.setItemCount(0)
                        MPDClient.listAlbum("")
                    }
                }
            }

            LcarsBar {
                id: genreButton
                width: buttonsColumn.width
                height: buttonsColumn.btnHeight
                colorA: Lcars.colorLavenderLight
                colorB: Lcars.colorLavender
                Text {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: parent.height * 0.04
                    anchors.left: parent.left
                    anchors.leftMargin: parent.width * 0.04
                    text: "04 GENRES"
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                    color: Lcars.colorText
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        SoundPlayer.play("/sounds/keyok2.wav")
                        listBrace1.relatedButton = genreButton
                        list1.type = MPDClient.TYPE_GENRE // 3 = GENRE
                        list1.showSubheadings = false
                        list2.showSubheadings = true
                        list2.setItemCount(0)
                        MPDClient.listGenre()
                    }
                }
            }

            LcarsBar {
                id: playlistsButton
                width: buttonsColumn.width
                height: buttonsColumn.btnHeight
                colorA: Lcars.colorVioletLight
                colorB: Lcars.colorViolet
                Text {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: parent.height * 0.04
                    anchors.left: parent.left
                    anchors.leftMargin: parent.width * 0.04
                    text: "05 PLAYLISTS"
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                    color: Lcars.colorText
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        SoundPlayer.play("/sounds/keyok2.wav")
                        listBrace1.relatedButton = playlistsButton
                        list1.type = MPDClient.TYPE_PLAYLIST // 4 = PLAYLISTS
                        list1.showSubheadings = false
                        list2.showSubheadings = true
                        list2.setItemCount(0)
                        MPDClient.listPlaylists()
                    }
                }
            }

            LcarsBar {
                id: queueButton
                width: buttonsColumn.width
                height: buttonsColumn.btnHeight
                colorA: Lcars.colorVioletLight
                colorB: Lcars.colorViolet
                Text {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: parent.height * 0.04
                    anchors.left: parent.left
                    anchors.leftMargin: parent.width * 0.04
                    text: "06 QUEUE"
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                    color: Lcars.colorText
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        SoundPlayer.play("/sounds/keyok2.wav")
                        mpdHandler.listQueue();
                    }
                }
            }

            LcarsBar {
                id: updateButton
                width: buttonsColumn.width
                height: buttonsColumn.btnHeight
                // grey while MPD is updating its database
                colorA: mpdHandler.updatingDatabase ? Lcars.colorInactive : Lcars.colorPurpleLight
                colorB: mpdHandler.updatingDatabase ? Lcars.colorInactiveLight : Lcars.colorPurple
                Text {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: parent.height * 0.04
                    anchors.left: parent.left
                    anchors.leftMargin: parent.width * 0.04
                    text: mpdHandler.updatingDatabase ? "07 UPDATING" : "07 UPDATE"
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, (buttonColumn.buttonHeight * 0.35 * 1.3))
                    color: Lcars.colorText
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: !mpdHandler.updatingDatabase
                    onClicked: {
                        // let MPD scan the music directory (new songs, playlists)
                        SoundPlayer.play("/sounds/keyok2.wav")
                        mpdHandler.updatingDatabase = true   // until the status says otherwise
                        MPDClient.updateDatabase()
                        MPDClient.updateStatus()
                    }
                }
            }

            LcarsElbow {
                id: elbowDatabaseBottomLeft
                width: pageMusicPlayer.colWidth * 1.3
                height: buttonsColumn.height - y
                bendRadius: elbowTopLeft.height * 0.4
                rowHeight: pageMusicPlayer.rowHeight * 1.2
                colWidth: pageMusicPlayer.colWidth
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
                rotation: 180
                isMirrored: true
            }

        }

        Item {
            id: listArea
            x: buttonsColumn.width + pageMusicPlayer.horzSpacing
            y: pageMusicPlayer.rowHeight + pageMusicPlayer.vertSpacing*2
            width: parent.width - x
            height: parent.height - y
            property int controlBtnHeight: height / 16
            // the lists end one spacing above the function buttons at the bottom
            property int listHeight: height - elbowDatabaseBottomLeft.rowHeight - pageMusicPlayer.horzSpacing

            LcarsListBrace {
                id: listBrace1
                visible: true
                //x: pageMain.colWidth + listBrace1.horzSpacing
                y: list1.y
                width: list1.x - x - pageMusicPlayer.horzSpacing
                height: list1.calculatedHeight
                relatedList: list1
                relatedButton: artistsButton
                bendRadiusFactor: 0.12
                horzSpacing: pageMusicPlayer.horzSpacing
                vertSpacing: pageMusicPlayer.vertSpacing
            }

            LcarsListElement {
                id: list1
                visible: true

                x: elbowDatabaseBottomLeft.width - elbowDatabaseBottomLeft.colWidth
                //y: pageMusicPlayer.rowHeight + pageMusicPlayer.vertSpacing

                width: (listArea.width - x - listBrace1.width - pageMusicPlayer.horzSpacing * 3) / 2

                maxBtnCount: 10
                numberOfLeadingZeros: 4
                showSubheadings: false
                // fills listArea.listHeight exactly (see calculatedHeight of LcarsListElement)
                btnHeight: Math.floor((listArea.listHeight - 2 * controlBtnHeight - 2 * spacerHeight - (maxBtnCount + 1) * vertSpacing) / maxBtnCount)
                //btnHeight: (listArea.height - list1.controlBtnHeight * 2 - list1.spacerHeight*(list1.maxBtnCount+3)) / list1.maxBtnCount
                controlBtnHeight: listArea.controlBtnHeight
                spacerHeight: parent.height / 40
                horzSpacing: pageMusicPlayer.horzSpacing
                vertSpacing: pageMusicPlayer.vertSpacing

                // 0 = ARTIST
                // 1 = ALBUM
                // 2 = TITLE
                // 3 = GENRE
                // 4 = PLAYLIST
                // 5 = QUEUE
                property int type: MPDClient.TYPE_ARTIST

                controlButtonColor1: listBrace1.relatedButton.colorB
                controlButtonColor2: listBrace1.relatedButton.colorA
                selectedColor1: Lcars.colorPurpleLight
                selectedColor2: Lcars.colorPurple

                Component.onCompleted: {
                    //list1.setItemCount(10)
                    //menuItemsList.jumpToIndex(1)
                }

                onSelectedItemIndexChanged: {
                    if (selectedItemIndex > -1) {
                        SoundPlayer.play("/sounds/214_1.wav")
                        if (MPDClient.TYPE_ARTIST === type) {
                            list2.showSubheadings = false
                            list2.type = MPDClient.TYPE_TITLE // 2 = TITLE
                            MPDClient.listTitle(selectedItemCaption, "", "")
                            console.log(selectedItemCaption)
                        } else if (MPDClient.TYPE_ALBUM === type) {
                            list2.showSubheadings = false
                            list2.type = MPDClient.TYPE_TITLE // 2 = TITLE
                            MPDClient.listTitle("", selectedItemCaption, "")
                            console.log(selectedItemCaption)
                        } else if (MPDClient.TYPE_GENRE === type) {
                            list2.showSubheadings = false
                            list2.type = MPDClient.TYPE_TITLE // 2 = TITLE
                            MPDClient.listTitle("", "", selectedItemCaption)
                            console.log(selectedItemCaption)
                        } else if (MPDClient.TYPE_PLAYLIST === type) {
                            list2.showSubheadings = true
                            list2.type = MPDClient.TYPE_TITLE // 2 = TITLE
                            MPDClient.listPlaylistItems(selectedItemCaption)
                            console.log(selectedItemCaption)
                        }
                    }
                }

                onDrawCaption: (index) => {
                    if (MPDClient.TYPE_ARTIST === type) {
                        setCaption(index, MPDClient.getArtist(index))
                    } else if (MPDClient.TYPE_ALBUM === type) {
                        setCaption(index, MPDClient.getAlbum(index))
                    } else if (MPDClient.TYPE_GENRE === type) {
                        setCaption(index, MPDClient.getGenre(index))
                    } else if (MPDClient.TYPE_PLAYLIST === type) {
                        setCaption(index, MPDClient.getPlaylist(index))
                    } else if (MPDClient.TYPE_QUEUE === type) {
                        var title = MPDClient.getQueueTitle(index)
                        if ("" === title) {
                            // if we can't get the title, at least show the filename
                            title = MPDClient.getQueueURI(index)
                            title = title.replace(/(.mp3)|(.mP3)|(.Mp3)|(.MP3)/g, "")
                            title = title.replace(/(.ogg)|(.ogG)|(.oGg)|(.oGG)|(.Ogg)|(.OgG)|(.OGg)|(.OGG)/g, "")
                            title = title.replace(/(.wma)|(.wmA)|(.wMa)|(.wMA)|(.Wma)|(.WmA)|(.WMa)|(.WMA)/g, "")
                        }
                        setCaption(index, title)
                    }
                }

                onDrawSubheading: (index) => {
                    if (MPDClient.TYPE_ARTIST === type) {
                        setSubheading(index, "")
                    } else if (MPDClient.TYPE_QUEUE === type) {
                        setSubheading(index, MPDClient.getQueueArtist(index))
                    }
                }

            }


            LcarsListBrace {
                id: listBrace2
                visible: list2.visible
                anchors.left: list1.right
                anchors.leftMargin: pageMusicPlayer.horzSpacing
                y: list2.y
                width: listBrace1.width
                height: list2.calculatedHeight
                relatedList: list2
                relatedButton: list1.selectedItem
                bendRadiusFactor: 0.12
                horzSpacing: pageMusicPlayer.horzSpacing
                vertSpacing: pageMusicPlayer.vertSpacing
            }

            LcarsListElement {
                id: list2

                anchors.left: listBrace2.right
                anchors.leftMargin: pageMusicPlayer.horzSpacing
                //y: pageMusicPlayer.rowHeight + pageMusicPlayer.vertSpacing

                width: list1.width

                maxBtnCount: 10
                numberOfLeadingZeros: 4
                showSubheadings: false
                btnHeight: list1.btnHeight // same height as list1, so that both lists end at the same level
                controlBtnHeight: listArea.controlBtnHeight
                spacerHeight: parent.height / 40
                horzSpacing: pageMusicPlayer.horzSpacing
                vertSpacing: pageMusicPlayer.vertSpacing
                visible: (list1.selectedItemIndex > -1) && (itemCount > 0)

                // 0 = ARTIST
                // 1 = ALBUM
                // 2 = TITLE
                // 3 = GENRE
                // 4 = PLAYLIST
                // 5 = QUEUE
                property int type: MPDClient.TYPE_ALBUM

                controlButtonColor1: listBrace2.relatedButton != null ? listBrace2.relatedButton.colorB : Lcars.colorLavenderLight
                controlButtonColor2: listBrace2.relatedButton != null ? listBrace2.relatedButton.colorA : Lcars.colorLavender
                selectedColor1: Lcars.colorAmberLight
                selectedColor2: Lcars.colorAmber

                onSelectedItemIndexChanged: {
                    if (selectedItemIndex > -1) {
                        SoundPlayer.play("/sounds/214_1.wav")
                    }
                }

                Component.onCompleted: {
                    //list1.setItemCount(10)
                    //menuItemsList.jumpToIndex(1)
                }

                onDrawCaption: (index) => {
                    if (MPDClient.TYPE_TITLE === type) {
                        if (MPDClient.TYPE_PLAYLIST === list1.type) {
                            setCaption(index, mpdHandler.playlistItemCaption(index))
                        }
                        else if (MPDClient.TYPE_ALBUM === list1.type) {
                            setCaption(index, MPDClient.getTitle(index))
                        } else if (MPDClient.TYPE_GENRE === list1.type) {
                            setCaption(index, MPDClient.getTitle(index))
                        } else if (MPDClient.TYPE_ARTIST === list1.type) {
                            setCaption(index, MPDClient.getTitle(index))
                        }
                    }
                }

                onDrawSubheading: (index) => {
                    if (MPDClient.TYPE_ARTIST === list1.type) {
                        setSubheading(index, MPDClient.getQueueAlbum(index))
                    } else if (MPDClient.TYPE_ALBUM === list1.type) {
                        setSubheading(index, MPDClient.getQueueArtist(index))
                    } else if (MPDClient.TYPE_GENRE === list1.type) {
                        setSubheading(index, MPDClient.getQueueArtist(index))
                    } else if (MPDClient.TYPE_PLAYLIST === list1.type) {
                        setSubheading(index, MPDClient.getPlaylistArtist(index))
                    }
                }

            }


            Row {
                id: area_QueueButtons
                visible: (list1.visible) && (list1.type == MPDClient.TYPE_QUEUE) && (list1.selectedItemIndex != -1)
                anchors.left: listBrace2.left
                anchors.right: parent.right
                height: list1.btnHeight * 3 + list1.vertSpacing * 2
                y: list1.selectedItem == null ? 0 : list1.selectedItem.y + list1.controlBtnHeight - list1.btnHeight - list1.vertSpacing
                spacing: pageMusicPlayer.horzSpacing



                Item {
                    height: parent.height
                    width: listBrace2.width


                    LcarsBrace {
                        id: brace_Queue
                        height: parent.height
                        width: parent.width
                        barHeight: 0
                        bendRadius: 8
                        spacing: (list1.btnHeight / 2.0 + pageMusicPlayer.vertSpacing)
                        barWidth: width * 0.3
                        bRight: false
                        colorA: Lcars.colorPurple
                        colorB: Lcars.colorPurpleLight
                        capColorA: Lcars.colorMauve
                        capColorB: Lcars.colorMauveLight
                        LcarsBar {
                            x: -pageMusicPlayer.horzSpacing
                            anchors.verticalCenter: parent.verticalCenter
                            height: list1.btnHeight
                            width: brace_Queue.barWidth + pageMusicPlayer.horzSpacing
                            colorA: list1.selectedColor2
                            colorB: list1.selectedColor1
                        }
                    }


                    /*
                    property int trapezeHeight: (list1.btnHeight - list1.vertSpacing * 2 ) /3
                    LcarsTrapeze {
                        width: parent.width
                        height: parent.height
                        colorA: list1.selectedColor2
                        colorB: btn_PlayThis.colorA
                        y1: list1.vertSpacing + list1.btnHeight
                        y2: list1.vertSpacing + list1.btnHeight + parent.trapezeHeight
                        y3: 0
                        y4: list1.btnHeight
                        isVertGradient: false
                    }
                    LcarsTrapeze {
                        width: parent.width
                        height: parent.height
                        colorA: list1.selectedColor1
                        colorB: btn_RemoveSong.colorA
                        y1: list1.vertSpacing*2 + list1.btnHeight + parent.trapezeHeight
                        y2: list1.vertSpacing*2 + list1.btnHeight + parent.trapezeHeight*2
                        y3: list1.btnHeight + list1.vertSpacing
                        y4: list1.btnHeight*2 + list1.vertSpacing
                        isVertGradient: false
                    }
                    LcarsTrapeze {
                        width: parent.width
                        height: parent.height
                        colorA: list1.selectedColor1
                        colorB: btn_RemoveArtist.colorA
                        y1: list1.vertSpacing*3 + list1.btnHeight + parent.trapezeHeight*2
                        y2: list1.vertSpacing*3 + list1.btnHeight + parent.trapezeHeight*3
                        y3: list1.btnHeight*2 + list1.vertSpacing*2
                        y4: list1.btnHeight*3 + list1.vertSpacing*2
                        isVertGradient: false
                        visible: btn_RemoveArtist.visible
                    }
                    */
                }

                Column {
                    width: list2.width
                    spacing: list1.vertSpacing
                    anchors.verticalCenter: parent.verticalCenter
                    LcarsBar {
                        id: btn_PlayThis
                        width: parent.width
                        height: list1.btnHeight
                        colorA: list1.selectedColor2
                        colorB: list1.selectedColor1
                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: parent.width * 0.02
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignLeft
                            text: "Play this"
                            font.capitalization: Font.AllUppercase
                            font.family: Lcars.fontFamily
                            font.pixelSize: Math.max(1, (height * 0.55 * 1.3))
                            clip: false
                            color: "#000000"
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                SoundPlayer.play("/sounds/computerbeep_4.wav")
                                MPDClient.playSong(list1.selectedItemIndex)
                            }
                        }
                    }

                    LcarsBar {
                        id: btn_RemoveSong
                        width: parent.width
                        height: list1.btnHeight
                        colorA: Lcars.colorLavenderLight
                        colorB: Lcars.colorLavender
                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: parent.width * 0.02
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignLeft
                            text: "Remove song from queue"
                            font.capitalization: Font.AllUppercase
                            font.family: Lcars.fontFamily
                            font.pixelSize: Math.max(1, (height * 0.55 * 1.3))
                            clip: false
                            color: "#000000"
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                SoundPlayer.play("/sounds/computerbeep_41.wav")
                                MPDClient.removeSong(list1.selectedItemIndex)
                            }
                        }
                    }

                    LcarsBar {
                        id: btn_RemoveArtist
                        width: parent.width
                        height: list1.btnHeight
                        colorA: Lcars.colorLavenderLight
                        colorB: Lcars.colorLavender
                        visible: (list1.selectedItemIndex >= 0) && (MPDClient.getQueueArtist(list1.selectedItemIndex) !== "")
                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: parent.width * 0.02
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignLeft
                            text: "Remove artist from queue"
                            font.capitalization: Font.AllUppercase
                            font.family: Lcars.fontFamily
                            font.pixelSize: Math.max(1, (height * 0.55 * 1.3))
                            clip: false
                            color: "#000000"
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                var selIdx = list1.selectedItemIndex
                                if (selIdx >= 0) {
                                    var artist = MPDClient.getQueueArtist(selIdx)
                                    for (var index = list1.itemCount-1; index >= 0; index--) {
                                        if (MPDClient.getQueueArtist(index) == artist) {
                                            //console.log("deleting "+index)
                                            MPDClient.removeSong(index)
                                        }
                                    }
                                    SoundPlayer.play("/sounds/computerbeep_41.wav")
                                }
                            }
                        }
                    }

                }


            }

        }

        Row {
            anchors.bottom: buttonsColumn.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: elbowDatabaseBottomLeft.width + pageMusicPlayer.horzSpacing
            height: elbowDatabaseBottomLeft.rowHeight
            spacing: pageMusicPlayer.horzSpacing

            LcarsBar {
                id: btn_Funct1
                height: parent.height
                width: list1.width
                colorA: (list1.visible) && ((list1.type == MPDClient.TYPE_QUEUE) || (list1.selectedItemIndex >= 0)) ? list1.selectedColor2 : Lcars.colorInactiveLight
                colorB: (list1.visible) && ((list1.type == MPDClient.TYPE_QUEUE) || (list1.selectedItemIndex >= 0)) ? list1.selectedColor2 : Lcars.colorInactive
                Text {
                    visible: (list1.visible)
                    anchors.fill: parent
                    anchors.leftMargin: parent.width * 0.02
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignLeft
                    text: list1.type == MPDClient.TYPE_QUEUE ? "JUMP TO CURRENT SONG" : list1.selectedItemIndex < 0 ? "" : list1.type == MPDClient.TYPE_PLAYLIST ? "ADD PLAYLIST TO QUEUE" : list1.type == MPDClient.TYPE_GENRE ? "ADD GENRE TO QUEUE" : list1.type == MPDClient.TYPE_TITLE ? "ADD TITLE TO QUEUE" : list1.type == MPDClient.TYPE_ALBUM ? "ADD ALBUM TO QUEUE" : list1.type == MPDClient.TYPE_ARTIST ? "ADD ARTIST TO QUEUE" : ""
                    font.capitalization: Font.AllUppercase
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, (height * 0.55 * 1.3))
                    clip: false
                    color: "#000000"
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        if (list1.type == MPDClient.TYPE_ARTIST) {
                            SoundPlayer.play("/sounds/keyok3.wav")
                            MPDClient.addToQueue(MPDClient.getArtist(list1.selectedItemIndex), "", "", "")
                        } else if (list1.type == MPDClient.TYPE_ALBUM) {
                            SoundPlayer.play("/sounds/keyok3.wav")
                            MPDClient.addToQueue("", MPDClient.getAlbum(list1.selectedItemIndex), "", "")
                        } else if (list1.type == MPDClient.TYPE_TITLE) {
                            SoundPlayer.play("/sounds/keyok3.wav")
                            MPDClient.addToQueue("", "", MPDClient.getTitle(list1.selectedItemIndex), "")
                        } else if (list1.type == MPDClient.TYPE_GENRE) {
                            SoundPlayer.play("/sounds/keyok3.wav")
                            MPDClient.addToQueue("", "", "", MPDClient.getGenre(list1.selectedItemIndex))
                        } else if (list1.type == MPDClient.TYPE_PLAYLIST) {
                            SoundPlayer.play("/sounds/211.wav")
                            MPDClient.loadPlaylist(list1.selectedItemCaption)
                        } else if (list1.type == MPDClient.TYPE_QUEUE) {
                            SoundPlayer.play("/sounds/205.wav")
                            list1.jumpToIndex(MPDClient.currentSongPos)
                            list1.listItems()
                        }
                    }
                }
            }

            LcarsBar {
                height: parent.height
                width: listBrace2.width
                colorA: Lcars.colorInactiveLight
                colorB: Lcars.colorInactive
            }

            LcarsConfirmButton {
                id: btn_ClearQueue
                height: parent.height
                width: list2.width
                visible: list1.type == MPDClient.TYPE_QUEUE
                buttonCaption: "Clear Queue"
                confirmCaption: "Confirm"
                text.anchors.fill: btn_ClearQueue
                text.anchors.leftMargin: list2.width * 0.02
                text.verticalAlignment: Text.AlignVCenter
                text.horizontalAlignment: Text.AlignLeft
                text.font.pixelSize: Math.max(1, (text.height * 0.55 * 1.3))
                onConfirmed: {
                    MPDClient.clearQueue()
                    list1.setItemCount(0)
                }
            }


            LcarsBar {
                id: btn_Funct2
                height: parent.height
                width: list2.width
                visible: list2.visible
                colorA: (list2.selectedItemIndex != -1) ? list2.selectedColor1 : Lcars.colorInactiveLight
                colorB: (list2.selectedItemIndex != -1) ? list2.selectedColor2 : Lcars.colorInactive
                Text {
                    visible: (list2.visible && list2.selectedItemIndex != -1)
                    anchors.fill: parent
                    anchors.leftMargin: parent.width * 0.02
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignLeft
                    text: "ADD SONG TO QUEUE"
                    font.capitalization: Font.AllUppercase
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, (height * 0.55 * 1.3))
                    clip: false
                    color: "#000000"
                }
                MouseArea {
                    enabled: (list2.selectedItemIndex != -1)
                    anchors.fill: parent
                    onClicked: {

                        if (list1.type == MPDClient.TYPE_ARTIST) {
                            SoundPlayer.play("/sounds/keyok3.wav")
                            MPDClient.addToQueue(MPDClient.getArtist(list1.selectedItemIndex), "", MPDClient.getTitle(list2.selectedItemIndex), "")
                        } else if (list1.type == MPDClient.TYPE_ALBUM) {
                            SoundPlayer.play("/sounds/keyok3.wav")
                            MPDClient.addToQueue("", MPDClient.getAlbum(list1.selectedItemIndex), MPDClient.getTitle(list2.selectedItemIndex), "")
                        } else if (list1.type == MPDClient.TYPE_GENRE) {
                            SoundPlayer.play("/sounds/keyok3.wav")
                            MPDClient.addToQueue("", "", MPDClient.getTitle(list2.selectedItemIndex), MPDClient.getGenre(list1.selectedItemIndex))
                        } else if (list1.type == MPDClient.TYPE_PLAYLIST) {
                            SoundPlayer.play("/sounds/keyok3.wav")
                            // by URI: works also for streams, which have no tags
                            MPDClient.addUri(MPDClient.getPlaylistURI(list2.selectedItemIndex))
                        }

                    }
                }

            }

            LcarsBar {
                height: parent.height
                width: list2.width
                visible: !btn_Funct2.visible
                colorA: Lcars.colorInactiveLight
                colorB: Lcars.colorInactive
            }


        }
    }

}
