/**
* @file lcars_ForecastRow.qml
*
* @brief Weather forecast element for a single day.
* @author Cypax
**/

pragma ComponentBehavior: Bound

import QtQuick 2.4
import LCARS 1.0

Row {
    id: thisForecastRow
    width: parent.width
    height: parent.height

    property int horzSpacing: 8
    property int vertSpacing: 8
    property int fontSize: 18
    property int rowHeight: 20
    property int itemCount: 5
    property int captionHeight: rowHeight
    spacing: thisForecastRow.horzSpacing

    // read only properties
    property int itemWidth: (thisForecastRow.width + thisForecastRow.horzSpacing) / thisForecastRow.itemCount - thisForecastRow.horzSpacing
    // rain chance and description: depends on the space of a day, not only on the height
    property int detailFontSize: Math.max(fontSize, Math.min(height * 0.09, itemWidth * 0.14))
    // weather symbol: not wider than 40 % of a day, leaves room for the texts
    property real imageSize: Math.min(height * 0.3, itemWidth * 0.4)

    Repeater {
        id: itemRepeater
        model: thisForecastRow.itemCount
        delegate: Item {
            width: thisForecastRow.itemWidth
            height: thisForecastRow.height
            clip: true
            property alias caption: itemCaption.text
            property alias temp: itemTemp.text
            property alias sun: itemSun.text
            property alias dayImage: dayImage.source
            property alias dayRain: dayRain.text
            property alias dayDescription: dayDescription.text
            property alias nightImage: nightImage.source
            property alias nightRain: nightRain.text
            property alias nightDescription: nightDescription.text
            property alias dayForecastVisible: dayForecast.visible

            LcarsBar {
                width: parent.width
                height: thisForecastRow.captionHeight
                colorA: Lcars.colorMauve
                colorB: Lcars.colorViolet
                Text {
                    id: itemCaption
                    anchors.fill: parent;
                    anchors.leftMargin: thisForecastRow.horzSpacing
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    text: "TITLE"
                    font.family: Lcars.fontFamily
                    font.capitalization: Font.AllUppercase
                    font.pixelSize: Math.max(1, parent.height * 0.75 * 1.3)
                    color: Lcars.colorText
                }
            }

            Rectangle {
                width: parent.width
                height: parent.height - y
                y: thisForecastRow.rowHeight
                color: Lcars.colorViolet

                Rectangle {
                    color: Lcars.colorText
                    anchors.fill: parent
                    anchors.margins: 1
                    Column {
                        anchors.fill: parent
                        anchors.margins: 1
                        spacing: thisForecastRow.vertSpacing

                        Item { // vertical spacer
                            height: thisForecastRow.vertSpacing / 4
                            width: 1
                        }
                        Text {
                            id: itemTemp
                            x: thisForecastRow.horzSpacing
                            text: "??"
                            font.family: Lcars.fontFamily
                            font.pixelSize: Math.max(1, Math.min(parent.height * 0.07, thisForecastRow.itemWidth * 0.12) * 1.3)
                            color: Lcars.colorYellowLight
                        }
                        Text {
                            id: itemSun
                            x: thisForecastRow.horzSpacing
                            text: "??"
                            font.family: Lcars.fontFamily
                            font.pixelSize: Math.max(1, Math.min(parent.height * 0.07, thisForecastRow.itemWidth * 0.12) * 1.3)
                            color: Lcars.colorYellowLight
                        }

                        Item { // day forecast
                            width: parent.width
                            height: (parent.height - y)/2 - thisForecastRow.vertSpacing
                            Item {
                                id: dayForecast
                                anchors.fill: parent
                                visible: true
                                LcarsCap {
                                    width: parent.width * 0.75
                                    height: thisForecastRow.rowHeight * 0.9
                                    colorB: Lcars.colorMauve
                                    colorA: Lcars.colorViolet
                                    orientation: 1
                                    Text {
                                        anchors.fill: parent;
                                        anchors.leftMargin: thisForecastRow.horzSpacing / 2
                                        text: "DAY"
                                        font.family: Lcars.fontFamily
                                        font.pixelSize: Math.max(1, parent.height * 0.75 * 1.3)
                                        color: Lcars.colorText
                                    }
                                }
                                Image {
                                    id: dayImage
                                    x: parent.width - width -4
                                    width: height
                                    height: thisForecastRow.imageSize
                                    source: ""
                                    smooth: true
                                }
                                Text {
                                    id: dayRain
                                    y: thisForecastRow.rowHeight * 0.6 + thisForecastRow.vertSpacing
                                    x: thisForecastRow.horzSpacing
                                    text: "??"
                                    font.family: Lcars.fontFamily
                                    font.pixelSize: thisForecastRow.detailFontSize
                                    color: Lcars.colorPurple
                                }
                                Text {
                                    id: dayDescription
                                    y: dayRain.y + dayRain.paintedHeight + thisForecastRow.vertSpacing / 2
                                    x: thisForecastRow.horzSpacing
                                    // space left of the weather symbol, long texts wrap (max. 2 lines)
                                    width: dayImage.x - x - thisForecastRow.horzSpacing / 2
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    fontSizeMode: Text.HorizontalFit
                                    minimumPixelSize: thisForecastRow.fontSize
                                    verticalAlignment: Text.AlignTop
                                    text: "??"
                                    font.family: Lcars.fontFamily
                                    font.pixelSize: thisForecastRow.detailFontSize
                                    color: Lcars.colorPurple
                                }
                            }

                        }

                        Item { // night forecast
                            width: parent.width
                            height: (parent.height - y)/2 - thisForecastRow.vertSpacing
                            LcarsCap {
                                width: parent.width * 0.75
                                height: thisForecastRow.rowHeight * 0.9
                                colorB: Lcars.colorMauve
                                colorA: Lcars.colorViolet
                                orientation: 1
                                Text {
                                    anchors.fill: parent;
                                    anchors.leftMargin: thisForecastRow.horzSpacing / 2
                                    text: "NIGHT"
                                    font.family: Lcars.fontFamily
                                    font.pixelSize: Math.max(1, parent.height * 0.75 * 1.3)
                                    color: Lcars.colorText
                                }
                            }
                            Image {
                                id: nightImage
                                x: parent.width - width -4
                                width: height
                                height: thisForecastRow.imageSize
                                source: ""
                                smooth: true
                            }
                            Text {
                                id: nightRain
                                y: thisForecastRow.rowHeight * 0.6 + thisForecastRow.vertSpacing
                                x: thisForecastRow.horzSpacing
                                text: "??"
                                font.family: Lcars.fontFamily
                                font.pixelSize: thisForecastRow.detailFontSize
                                color: Lcars.colorPurple
                            }
                            Text {
                                id: nightDescription
                                y: nightRain.y + nightRain.paintedHeight + thisForecastRow.vertSpacing / 2
                                x: thisForecastRow.horzSpacing
                                // space left of the weather symbol, long texts wrap (max. 2 lines)
                                width: nightImage.x - x - thisForecastRow.horzSpacing / 2
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                fontSizeMode: Text.HorizontalFit
                                minimumPixelSize: thisForecastRow.fontSize
                                verticalAlignment: Text.AlignTop
                                text: "??"
                                font.family: Lcars.fontFamily
                                font.pixelSize: thisForecastRow.detailFontSize
                                color: Lcars.colorPurple
                            }
                        }
                    }
                }

            }
        }
    }


    function setCaption(index, newCaption)
    {
        itemRepeater.itemAt(index).caption = newCaption;
    }

    function setTemperature(index, newTemperature)
    {
        itemRepeater.itemAt(index).temp = newTemperature;
    }

    function setSun(index, newSun)
    {
        itemRepeater.itemAt(index).sun = newSun;
    }

    function setDayForecastVisible(index, isVisible)
    {
        itemRepeater.itemAt(index).dayForecastVisible = isVisible;
    }
    function setDayImage(index, newSource)
    {
        itemRepeater.itemAt(index).dayImage = newSource;
    }
    function setDayRain(index, newRain)
    {
        itemRepeater.itemAt(index).dayRain = newRain;
    }
    function setDayDescription(index, newDescription)
    {
        itemRepeater.itemAt(index).dayDescription = newDescription;
    }

    function setNightImage(index, newSource)
    {
        itemRepeater.itemAt(index).nightImage = newSource;
    }
    function setNightRain(index, newRain)
    {
        itemRepeater.itemAt(index).nightRain = newRain;
    }
    function setNightDescription(index, newDescription)
    {
        itemRepeater.itemAt(index).nightDescription = newDescription;
    }
}
