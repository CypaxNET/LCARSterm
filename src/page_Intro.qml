/**
* @file page_Intro.qml
*
* @brief Loading screen, shown while the GUI pages are created.
*
* Shows the emblem (images/loading_screen.png) with stars circling around it.
* The stars are rotated by a RotationAnimator, which runs on the render
* thread: the animation keeps moving even while the GUI thread is busy
* creating the pages.
* @author Cypax
**/
pragma ComponentBehavior: Bound

import QtQuick
import LCARS 1.0
import LCARSterm

Rectangle {
    id: pageIntro
    color: "black"

    // emblem in loading_screen.png (1600 x 900): centre and radius, relative
    // to the image height
    readonly property real emblemCenterX: 800 / 1600
    readonly property real emblemCenterY: 397 / 900
    readonly property real emblemRadius: 315 / 900

    // fades out the loading screen, then hides it and emits finished()
    signal finished()
    function close() {
        fadeOut.start()
    }

    OpacityAnimator {
        id: fadeOut
        target: pageIntro
        from: 1
        to: 0
        duration: 400
        onFinished: {
            pageIntro.visible = false
            pageIntro.finished()
        }
    }

    Image {
        id: background
        anchors.fill: parent
        source: "qrc:/images/loading_screen.png"
        fillMode: Image.PreserveAspectFit
        smooth: true
        // synchronous: the image must be there in the very first frame
        asynchronous: false

        // area actually covered by the image (letterboxing)
        readonly property real imgScale: Math.min(width / sourceSize.width, height / sourceSize.height)
        readonly property real imgHeight: sourceSize.height * imgScale
        readonly property real imgX: (width - sourceSize.width * imgScale) / 2
        readonly property real imgY: (height - imgHeight) / 2
    }

    // ring of stars around the emblem; a "comet" of stars getting smaller
    // and fainter towards its end, turning like a loading indicator
    Item {
        id: starRing
        readonly property real radius: background.imgHeight * (pageIntro.emblemRadius + 0.045)
        readonly property int starCount: 14
        width: radius * 2
        height: radius * 2
        x: background.imgX + background.sourceSize.width * background.imgScale * pageIntro.emblemCenterX - radius
        y: background.imgY + background.imgHeight * pageIntro.emblemCenterY - radius

        Repeater {
            model: starRing.starCount
            delegate: Item {
                id: star
                required property int index
                // 0 = head of the comet, 1 = end of the tail
                readonly property real tail: index / (starRing.starCount - 1)
                readonly property real angle: -index * (Math.PI * 1.3 / starRing.starCount)
                readonly property real size: background.imgHeight * 0.03 * (1.0 - tail * 0.7)
                width: size
                height: size
                x: starRing.radius + Math.cos(angle) * starRing.radius - width / 2
                y: starRing.radius + Math.sin(angle) * starRing.radius - height / 2
                opacity: 1.0 - tail * 0.85

                // four-pointed sparkle: two thin bars and a small core
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width
                    height: Math.max(1, parent.height * 0.16)
                    radius: height / 2
                    color: "white"
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: Math.max(1, parent.width * 0.16)
                    height: parent.height
                    radius: width / 2
                    color: "white"
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.4
                    height: width
                    radius: width / 2
                    rotation: 45
                    color: "white"
                }
            }
        }

        RotationAnimator on rotation {
            from: 0
            to: 360
            duration: 4000
            loops: Animation.Infinite
            running: pageIntro.visible
        }
    }

    Text {
        id: titleText
        anchors.horizontalCenter: parent.horizontalCenter
        y: background.imgY + background.imgHeight * 0.86
        text: AppInfo.applicationTitle + " " + AppInfo.version
        font.family: Lcars.fontFamily
        font.pixelSize: Math.max(1, background.imgHeight * 0.05 * 1.3)
        font.capitalization: Font.AllUppercase
        color: Lcars.colorLightgrey
    }
}
