/**
* @file template_RadarView.qml
*
* @brief Animated rain radar: the frames of WeatherReport.radarFrameURLs are
*        shown one after the other on top of WeatherReport.radarBaseImageURL
*        (borders). The center of the images is the configured location.
*
* @author Cypax
**/
pragma ComponentBehavior: Bound

import QtQuick
import LCARS 1.0
import LCARSterm

Item {
    id: radar

    property bool showLabels: true          // time of the frame
    property bool showAttribution: true     // source of the data (required by its license)
    property bool running: visible
    // from weather.ini, can be overridden per view
    property int frameInterval: WeatherReport.radarFrameIntervalMs   // ms per frame
    property int holdInterval: WeatherReport.radarHoldIntervalMs     // ms on the last frame before restarting

    readonly property var frames: WeatherReport.radarFrameURLs
    readonly property var labels: WeatherReport.radarFrameLabels
    readonly property var forecast: WeatherReport.radarFrameIsForecast
    property int currentFrame: 0

    onFramesChanged: currentFrame = 0
    clip: true

    // Images of the DWD server sometimes fail to load (busy server, SSL
    // errors). A failed image is loaded again a few times after a random
    // delay, and the animation only shows frames that are loaded.
    component RetryImage: Image {
        id: retryImage
        property url imageSource
        property int retries: 0
        property int maxRetries: 3

        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        source: imageSource

        onImageSourceChanged: retries = 0
        onStatusChanged: {
            if (status === Image.Error && retries < maxRetries) {
                retryTimer.interval = 5000 + Math.random() * 10000
                retryTimer.start()
            }
        }

        Timer {
            id: retryTimer
            onTriggered: {
                retryImage.retries++
                retryImage.source = ""
                retryImage.source = Qt.binding(() => retryImage.imageSource)
            }
        }
    }

    RetryImage {
        id: baseImage
        imageSource: WeatherReport.radarBaseImageURL
    }

    // all frames are loaded once and only switched visible
    Repeater {
        id: frameRepeater
        model: radar.frames
        delegate: RetryImage {
            required property string modelData
            required property int index
            imageSource: modelData
            visible: (index === radar.currentFrame) && (status === Image.Ready)
        }
    }

    function isFrameReady(i) {
        const item = frameRepeater.itemAt(i) as Image
        return (item !== null) && (item.status === Image.Ready)
    }

    // next loaded frame after the current one; stays on the current frame
    // if no other frame is loaded
    function nextReadyFrame() {
        const n = radar.frames.length
        for (let k = 1; k <= n; ++k) {
            const i = (radar.currentFrame + k) % n
            if (isFrameReady(i)) {
                return i
            }
        }
        return radar.currentFrame
    }

    property int holdTicks: 0

    Timer {
        interval: radar.frameInterval
        repeat: true
        running: radar.running && (radar.frames.length > 1)
        onTriggered: {
            const next = radar.nextReadyFrame()
            if (next <= radar.currentFrame) {
                // end of the animation: hold the newest frame for a while
                if (radar.holdTicks * radar.frameInterval < radar.holdInterval) {
                    radar.holdTicks++
                    return
                }
                radar.holdTicks = 0
            }
            radar.currentFrame = next
        }
    }

    Text {
        visible: radar.showLabels && (radar.labels.length > radar.currentFrame)
        anchors { left: parent.left; bottom: parent.bottom; margins: 6 }
        text: visible ? (radar.labels[radar.currentFrame] + (radar.forecast[radar.currentFrame] ? "  FORECAST" : "")) : ""
        font.family: Lcars.fontFamily
        font.pixelSize: Math.max(1, radar.height * 0.07)
        color: (visible && radar.forecast[radar.currentFrame]) ? Lcars.colorYellowLight : Lcars.colorMauveLight
    }

    // "Data basis": the images are styled by the application (colors of the
    // base layers), the license of the DWD data asks to mark this
    Text {
        visible: radar.showAttribution && (WeatherReport.radarAttribution !== "")
        anchors { right: parent.right; bottom: parent.bottom; margins: 6 }
        text: "DATA BASIS: " + WeatherReport.radarAttribution.toUpperCase()
        font.family: Lcars.fontFamily
        font.pixelSize: Math.max(10, radar.height * 0.045)
        color: Lcars.colorLightgrey
    }
}
