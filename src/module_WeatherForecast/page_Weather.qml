/**
* @file page_Weather.qml
*
* @brief A GUI page to display weather forecast.
* @author Cypax
**/

//import "helperFunctions.js" as HelperFunctions
pragma ComponentBehavior: Bound

import QtQuick 2.4
import LCARS 1.0
import GUI_Templates 1.0
import LCARSterm

Page { // pageWeather
    id: pageWeather

    caption: "Weather"
    subheading: "Current condition and forecast"

    Component.onCompleted: {
        pageWeather.requestWeather()
    }

    Timer { // update weather every 10 minutes
        interval: 600000
        running: true
        triggeredOnStart: false
        repeat: true
        onTriggered: {
            if (btnWeather.allowRequest)
            {
                pageWeather.requestWeather()
            }
        }
    }


    function requestWeather() {
        btnWeather.allowRequest = false
        WeatherReport.updateReport()
    }



    Connections {
        target: WeatherReport

        function onWeatherFailed() {
            btnWeather.allowRequest = true
        }

        function onWeatherUpdated() {
            btnWeather.allowRequest = true

            currentIcon.source = "qrc:///resources/weathericons/" + WeatherReport.getCurrentCondition("icon") + ".png"
            locationText.text = "WEATHER IN " + WeatherReport.getCurrentCondition("obst")+". LAST UPDATED "+ WeatherReport.getCurrentCondition("lsup") + ". DATA: " + WeatherReport.weatherAttribution.toUpperCase()
                              + ((WeatherReport.radarAttribution !== "") ? ", " + WeatherReport.radarAttribution.toUpperCase() : "");
            weatherText.text = WeatherReport.getCurrentCondition("t");

            currentDewpoint.text = WeatherReport.getCurrentCondition("dewp")+" °"+WeatherReport.getUnit("ut");
            currentFeelsLike.text = WeatherReport.getCurrentCondition("flik")+" °"+WeatherReport.getUnit("ut");
            currentHumidity.text = WeatherReport.getCurrentCondition("hmid")+" %";
            currentPressure.text = WeatherReport.getCurrentCondition("bar.r") + " " + WeatherReport.getUnit("up");

            currentTemperature.text = WeatherReport.getCurrentCondition("tmp")+" °"+WeatherReport.getUnit("ut");

            currentUvText.text = WeatherReport.getCurrentCondition("uv.i") + " (" + WeatherReport.getCurrentCondition("uv.t") + ")"

            uvIndicator.value = parseInt(WeatherReport.getCurrentCondition("uv.i"),10)

            if ( isNaN(parseInt(WeatherReport.getCurrentCondition("wind.s"))) ) {
                windIndicator.rotation = 0
                windIndicator.windStrength = 0
                windIndicator.visible = false
                windspeedText.text = "0 "+WeatherReport.getUnit("us");
                winddirText.text = "CALM"
            } else {
                var direction = parseInt(WeatherReport.getCurrentCondition("wind.d"),10) - 180
                if (direction < 0) direction += 360
                windIndicator.rotation = direction
                windIndicator.windStrength = parseInt(WeatherReport.getCurrentCondition("wind.s"), 10)
                windIndicator.visible = true
                windspeedText.text = WeatherReport.getCurrentCondition("wind.s") + " "+WeatherReport.getUnit("us");
                winddirText.text = "from "+WeatherReport.getCurrentCondition("wind.t")+" ("+WeatherReport.getCurrentCondition("wind.d")+"°)"
            }


            for (var i=0; i<conditionsForecastRow.itemCount; i++)
            {
                var todayDayVisible = true

                if (i == 0)
                {
                    var todayForecastDay = WeatherReport.getForecast(i, false, "t")
                    if ("" == todayForecastDay)
                    {
                        todayDayVisible = false
                        conditionsForecastRow.setDayForecastVisible(0, false)
                        upperForecastRow.setDayForecastVisible(0, false)
                    }
                    else
                    {
                        conditionsForecastRow.setDayForecastVisible(0, true)
                        upperForecastRow.setDayForecastVisible(0, true)
                    }
                }

                conditionsForecastRow.setCaption( i, WeatherReport.getForecast(i, false, "dn")+", "+WeatherReport.getForecast(i, false, "dt") )
                conditionsForecastRow.setSun( i, WeatherReport.getForecast(i, false, "sunr")+" – "+WeatherReport.getForecast(i, false, "suns") )
                upperForecastRow.setCaption( i, WeatherReport.getForecast(i, false, "dn")+", "+WeatherReport.getForecast(i, false, "dt") )
                upperForecastRow.setSun( i, WeatherReport.getForecast(i, false, "sunr")+" – "+WeatherReport.getForecast(i, false, "suns") )

                if ( !((!todayDayVisible)&&(0 == i)) ) {
                    conditionsForecastRow.setDayImage( i, "qrc:///resources/weathericons/" + WeatherReport.getForecast(i, false, "icon") + ".png" )
                    conditionsForecastRow.setDayRain( i, "RAIN "+WeatherReport.getForecast(i, false, "ppcp")+"%" )
                    conditionsForecastRow.setDayDescription( i, WeatherReport.getForecast(i, false, "t") )
                    conditionsForecastRow.setTemperature( i, WeatherReport.getForecast(i, false, "low")+" – "+WeatherReport.getForecast(i, false, "hi")+" °"+WeatherReport.getUnit("ut") )
                    upperForecastRow.setDayImage( i, "qrc:///resources/weathericons/" + WeatherReport.getForecast(i, false, "icon") + ".png" )
                    upperForecastRow.setDayRain( i, "RAIN "+WeatherReport.getForecast(i, false, "ppcp")+"%" )
                    upperForecastRow.setDayDescription( i, WeatherReport.getForecast(i, false, "t") )
                    upperForecastRow.setTemperature( i, WeatherReport.getForecast(i, false, "low")+" – "+WeatherReport.getForecast(i, false, "hi")+" °"+WeatherReport.getUnit("ut") )
                } else {
                    conditionsForecastRow.setTemperature( i, WeatherReport.getForecast(i, false, "low")+" °"+WeatherReport.getUnit("ut") )
                    upperForecastRow.setTemperature( i, WeatherReport.getForecast(i, false, "low")+" °"+WeatherReport.getUnit("ut") )
                }

                conditionsForecastRow.setNightImage( i, "qrc:///resources/weathericons/" + WeatherReport.getForecast(i, true, "icon") + ".png" )
                conditionsForecastRow.setNightRain( i, "RAIN "+WeatherReport.getForecast(i, true, "ppcp")+"%" )
                conditionsForecastRow.setNightDescription( i, WeatherReport.getForecast(i, true, "t") )
                upperForecastRow.setNightImage( i, "qrc:///resources/weathericons/" + WeatherReport.getForecast(i, true, "icon") + ".png" )
                upperForecastRow.setNightRain( i, "RAIN "+WeatherReport.getForecast(i, true, "ppcp")+"%" )
                upperForecastRow.setNightDescription( i, WeatherReport.getForecast(i, true, "t") )

            }
            for (var i=0; i<lowerForecastRow.itemCount; i++)
            {
                var todayDayVisible = true

                if (i == 0)
                {
                    var todayForecastDay = WeatherReport.getForecast(i+upperForecastRow.itemCount, false, "t")
                    if ("" == todayForecastDay)
                    {
                        todayDayVisible = false
                        lowerForecastRow.setDayForecastVisible(0, false)
                    }
                    else
                    {
                        lowerForecastRow.setDayForecastVisible(0, true)
                    }
                }

                lowerForecastRow.setCaption( i, WeatherReport.getForecast(i+upperForecastRow.itemCount, false, "dn")+", "+WeatherReport.getForecast(i+upperForecastRow.itemCount, false, "dt") )
                lowerForecastRow.setSun( i, WeatherReport.getForecast(i+upperForecastRow.itemCount, false, "sunr")+" – "+WeatherReport.getForecast(i+upperForecastRow.itemCount, false, "suns") )

                if ( !((!todayDayVisible)&&(0 == i)) ) {
                    lowerForecastRow.setDayImage( i, "qrc:///resources/weathericons/" + WeatherReport.getForecast(i+upperForecastRow.itemCount, false, "icon") + ".png" )
                    lowerForecastRow.setDayRain( i, "RAIN "+WeatherReport.getForecast(i+upperForecastRow.itemCount, false, "ppcp")+"%" )
                    lowerForecastRow.setDayDescription( i, WeatherReport.getForecast(i+upperForecastRow.itemCount, false, "t") )
                    lowerForecastRow.setTemperature( i, WeatherReport.getForecast(i+upperForecastRow.itemCount, false, "low")+" – "+WeatherReport.getForecast(i+upperForecastRow.itemCount, false, "hi")+" °"+WeatherReport.getUnit("ut") )
                } else {
                    lowerForecastRow.setTemperature( i, WeatherReport.getForecast(i+upperForecastRow.itemCount, false, "low")+" °"+WeatherReport.getUnit("ut") )
                }

                lowerForecastRow.setNightImage( i, "qrc:///resources/weathericons/" + WeatherReport.getForecast(i+upperForecastRow.itemCount, true, "icon") + ".png" )
                lowerForecastRow.setNightRain( i, "RAIN "+WeatherReport.getForecast(i+upperForecastRow.itemCount, true, "ppcp")+"%" )
                lowerForecastRow.setNightDescription( i, WeatherReport.getForecast(i+upperForecastRow.itemCount, true, "t") )
            }

        }
    }

    colWidth: Math.round(width * 0.128) // 205 at 1600 px
    property int btnHeight: pageWeather.height * 0.12

    Item {
        id: conditionsDisplay
        anchors.fill: parent

        Row {
            id: upperRow
            width: pageWeather.width
            height: pageWeather.rowHeight
            spacing: pageWeather.horzSpacing

            LcarsCap {
                id: bar1
                height: pageWeather.rowHeight
                width: pageWeather.width * 0.27
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
                orientation: 3
            }

            LcarsBar {
                id: bar2
                width: pageWeather.width * 0.42
                height: pageWeather.rowHeight
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
            }

            LcarsBar {
                id: bar3
                width: pageWeather.width * 0.02
                height: pageWeather.rowHeight
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
            }

            Row {
                id: bar4
                width: parent.width - x
                spacing: pageWeather.horzSpacing
                Item {
                    height: pageWeather.rowHeight
                    width: captionText.paintedWidth
                    // capital letters exactly as high as the bar (BarText)
                    BarText {
                        id: captionText
                        anchors.baseline: parent.bottom
                        text: pageWeather.caption
                        color: Lcars.colorSky
                    }
                }

                LcarsCap {
                    orientation: 1
                    width: bar4.width - x
                    height: pageWeather.rowHeight
                    colorA: Lcars.colorInactive
                    colorB: Lcars.colorInactiveLight
                }
            }
        }

        // remaining time of the next running timer, at the right end of the
        // long top bar (right of the caption there is not enough space)
        NextTimerDisplay {
            height: pageWeather.rowHeight
            x: upperRow.x + bar2.x + bar2.width - width - height * 2
            y: upperRow.y
            onClicked: pageWeather.pageRequest("Timer")
        }


        Row {
            id: middleRow
            spacing: pageWeather.horzSpacing
            height: pageWeather.rowHeight * 1.25
            y: pageWeather.height * 0.51

            LcarsElbow {
                id: buttonElbow
                y: parent.height - pageWeather.rowHeight / 2
                width: bar1.width
                height: pageWeather.height * 0.12
                bendRadius: (height - pageWeather.rowHeight / 2) * 0.5
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
                colWidth: leftColumn.btnWidth
                rowHeight: pageWeather.rowHeight / 2
                isMirrored: false
                isElliptic: false
                rotation: 0
            }

            LcarsBar {
                id: bar2_1
                y: parent.height - height
                width: conditionsForecastRow.itemWidth
                height: pageWeather.rowHeight / 2
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
            }

            LcarsElbow {
                id: middleElbow
                width: pageWeather.width - x
                height: pageWeather.rowHeight * 1.25
                bendRadius: (height - pageWeather.rowHeight / 2) * 0.5
                colorA: Lcars.colorInactiveLight
                colorB: Lcars.colorInactive
                colWidth: conditionsForecastRow.itemWidth * Math.round(conditionsForecastRow.itemCount /2) + pageWeather.horzSpacing * 2
                rowHeight: pageWeather.rowHeight / 2
                isMirrored: false
                isElliptic: false
                rotation: 180
                Rectangle {
                    id: blackRect
                    x: -radius + 1
                    y: parent.height - pageWeather.vertSpacing
                    radius: height / 2
                    width: satColumn.width + pageWeather.horzSpacing + radius
                    height: pageWeather.vertSpacing * 2
                    color: Lcars.colorBackground
                }
            }
        }

        Text {
            id: locationText
            x: pageWeather.horzSpacing
            y: pageWeather.rowHeight + pageWeather.vertSpacing
            text: "WEATHER NOT AVAILABLE"
            font.family: Lcars.fontFamily
            font.capitalization: Font.AllUppercase
            font.pixelSize: Math.max(1, pageWeather.height * 0.025 * 1.3)
            color: Lcars.colorMauveLight
        }

        Item {
            id: upperDisplay
            x: pageWeather.horzSpacing
            y: pageWeather.rowHeight + pageWeather.vertSpacing*2 + locationText.paintedHeight
            width: bar1.width - pageWeather.horzSpacing
            height: middleRow.y - y + middleRow.height - pageWeather.rowHeight / 2 - pageWeather.vertSpacing
            clip: true

            Row {
                id: currentWeatherIcon
                y: 0
                height: upperDisplay.height - middleElbow.height + middleElbow.rowHeight
                spacing: pageWeather.horzSpacing
                width: bar1.width
                x: bar1.width - leftBrace.width - currentIcon.width - rightBrace.width - pageWeather.horzSpacing*3

                property bool animateMe: false

                Timer {
                    interval: 600
                    running: currentWeatherIcon.animateMe
                    triggeredOnStart: false
                    repeat: false
                    onTriggered: {
                        currentWeatherIcon.animateMe = false
                    }
                }

                states: [
                    State {
                        name: "preview_closed"
                        when: currentWeatherIcon.animateMe
                        //PropertyChanges { leftBrace.x: 90 }
                        //PropertyChanges { rightBrace.x: 118 }
                        PropertyChanges { currentIcon.visible: false }
                    },
                    State {
                        name: "preview_open"
                        when: !currentWeatherIcon.animateMe
                        //PropertyChanges { leftBrace.x: 0 }
                        //PropertyChanges { rightBrace.x: 208 }
                        PropertyChanges { currentIcon.visible: true }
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
                    width: pageWeather.width * 0.015
                    barHeight: parent.height - (upperBar.height + pageWeather.vertSpacing)*2
                    bendRadius: pageWeather.vertSpacing /2
                    spacing: pageWeather.vertSpacing
                    barWidth: pageWeather.width * 0.01
                    bRight: false
                    colorA: Lcars.colorPurple
                    colorB: Lcars.colorPurpleLight
                    capColorA: Lcars.colorMauve
                    capColorB: Lcars.colorMauveLight
                }

                Image {
                    id: currentIcon
                    width: parent.width - leftBrace.width - rightBrace.width - pageWeather.horzSpacing*3
                    height: Math.min(width, parent.height)
                    y: (parent.height - height) / 2
                    smooth: true
                    source: ""
                    onSourceChanged: {
                        currentWeatherIcon.animateMe = true
                    }
                }

                LcarsBrace {
                    id: rightBrace
                    height: parent.height
                    width: pageWeather.width * 0.015
                    barHeight: parent.height - (upperBar.height + pageWeather.vertSpacing)*2
                    bendRadius: pageWeather.vertSpacing /2
                    spacing: pageWeather.vertSpacing
                    barWidth: pageWeather.width * 0.01
                    bRight: true
                    colorA: Lcars.colorPurple
                    colorB: Lcars.colorPurpleLight
                    capColorA: Lcars.colorMauve
                    capColorB: Lcars.colorMauveLight
                }
            }

            Text {
                id: weatherText
                anchors.top: parent.top
                x: bar1.width - pageWeather.horzSpacing*2 - rightBrace.width - weatherText.paintedWidth
                text: "?"
                font.family: Lcars.fontFamily
                font.pixelSize: Math.max(1, upperBar.height * 0.75 * 1.3)
                color: Lcars.colorMauveLight
                wrapMode: Text.Wrap
                visible: currentWeatherIcon.state == "preview_closed" ? false : true
            }
        }

        Item {
            id: upperDisplay2
            x: upperDisplay.x + upperDisplay.width + pageWeather.horzSpacing
            y: pageWeather.rowHeight + pageWeather.vertSpacing*2 + locationText.paintedHeight
            width: pageWeather.width - x
            height: middleRow.y - y - pageWeather.vertSpacing
            clip: true

            property int middleElbowColWidth : middleElbow.colWidth
            property int middleElbowEffectiveColWidth: middleElbow.colWidth - blackRect.width + pageWeather.horzSpacing
            property int middleElbowWindColWidth: upperDisplay2.middleElbowEffectiveColWidth - bar3.width/2
            // the UV bar is level with the lower end piece of the brace next to it
            property real uvTop: currentWeatherIcon.height - upperBar.height
            // height of one line of the captions/values above the UV bar
            property real infoLineHeight: (uvTop - pageWeather.vertSpacing - (upperBar.height + pageWeather.vertSpacing)) / 5
            property real infoFontSize: Math.max(1, infoLineHeight * 0.65 * 1.3)

            Row {
                spacing: pageWeather.horzSpacing
                x: bar2.width + bar3.width / 2 - upperDisplay2.middleElbowEffectiveColWidth
                height: parent.height

                Item {
                    width: upperDisplay2.middleElbowWindColWidth
                    height: parent.height

                    Column {
                        spacing: pageWeather.vertSpacing
                        height: parent.height
                        width: parent.width

                        LcarsBar {
                            id: windbar
                            height: (upperDisplay2.middleElbowWindColWidth - pageWeather.vertSpacing*3) /2 +  upperBar.height //(parent.height - pageWeather.vertSpacing) * 0.47
                            x: width + pageWeather.horzSpacing
                            width: upperDisplay2.middleElbowWindColWidth / 2 - pageWeather.horzSpacing /2
                            colorA: Lcars.colorMauve
                            colorB: Lcars.colorMauveLight
                            Text {
                                text: "WIND"
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.rightMargin: upperDisplay2.width * 0.01
                                // stay inside the bar, shrink the font if needed
                                width: parent.width - anchors.rightMargin * 2
                                horizontalAlignment: Text.AlignRight
                                fontSizeMode: Text.HorizontalFit
                                minimumPixelSize: 1
                                font.family: Lcars.fontFamily
                                font.capitalization: Font.AllUppercase
                                font.pixelSize: Math.max(1, upperBar.height * 0.75 * 1.3)
                                color: Lcars.colorText
                            }
                        }

                        LcarsBar {
                            height: parent.height - pageWeather.vertSpacing - windbar.height
                            width: parent.width
                            colorA: Lcars.colorPurple
                            colorB: Lcars.colorPurpleLight
                            Text {
                                id: windspeedText
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left
                                anchors.leftMargin: upperDisplay2.width * 0.01
                                anchors.bottomMargin: winddirText.paintedHeight
                                text: "?"
                                color: Lcars.colorText
                                font.family: Lcars.fontFamily
                                font.pixelSize: Math.max(1, upperBar.height * 0.5 * 1.3)
                            }
                            Text {
                                id: winddirText
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left
                                anchors.leftMargin: upperDisplay2.width * 0.01
                                text: "?"
                                color: Lcars.colorText
                                font.family: Lcars.fontFamily
                                font.pixelSize: Math.max(1, upperBar.height * 0.4 * 1.3)
                            }
                        }

                    }


                    Rectangle {
                        color: Lcars.colorBackground
                        width: upperDisplay2.middleElbowWindColWidth - pageWeather.vertSpacing*2
                        height: width
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: upperBar.height
                        radius: width / 2

                        Rectangle {
                            width: parent.width - pageWeather.vertSpacing*2
                            height: width
                            anchors.centerIn: parent
                            radius: width/2
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: Lcars.colorMauveLight }
                                GradientStop { position: 1.0; color: Lcars.colorPurpleLight }
                            }

                            Rectangle {
                                color: Lcars.colorBackground
                                width: parent.width - pageWeather.vertSpacing
                                height: width
                                anchors.centerIn: parent
                                radius: width / 2

                                LcarsRadar {
                                    id: windRadar
                                    width: parent.width - pageWeather.vertSpacing*2
                                    height: width
                                    anchors.centerIn: parent
                                    lineWidth: 1
                                    circleCount: 6
                                    segmentCount: 12
                                    borderWidth: 0
                                    color: Lcars.colorMediumgrey
                                    backgroundColor: Lcars.colorBackground

                                    Item {
                                        id: windIndicator
                                        opacity: 0.5
                                        anchors.fill: parent
                                        property int windStrength: 100
                                        property int animationWindStrength: 0
                                        property int marginValue: windRadar.lineWidth
                                        rotation: 0
                                        LcarsPie {
                                            anchors.fill: parent
                                            anchors.margins: parent.marginValue
                                            spanAngle: (360*16)/ windRadar.segmentCount
                                            startAngle: -(360*16)/ windRadar.segmentCount / 2
                                            rotation: 270
                                            colorA: Lcars.colorBlueLight
                                            colorB: Lcars.colorNavyLight
                                        }
                                        LcarsPie {
                                            x: (windIndicator.width-radius)/2
                                            y: (windIndicator.height-radius)/2
                                            property int radius: windIndicator.animationWindStrength * (windIndicator.height - windIndicator.marginValue*2) / windRadar.circleCount
                                            height: radius
                                            width: radius
                                            startAngle: -(360*16)/ windRadar.segmentCount / 2
                                            spanAngle: (360*16)/ windRadar.segmentCount
                                            rotation: 270
                                            colorA: Lcars.colorWhite
                                            colorB: Lcars.colorAmberLight
                                            Timer {
                                                running: (windIndicator.windStrength > 0) && (true == pageWeather.visible)
                                                repeat: true
                                                interval: 100 + 800 - 800 * (((windIndicator.windStrength > 70) ? 70 : windIndicator.windStrength) / 70)
                                                onTriggered: {
                                                    if (windIndicator.animationWindStrength < windRadar.circleCount) {
                                                        windIndicator.animationWindStrength += 1
                                                    } else {
                                                        windIndicator.animationWindStrength = 0
                                                    }
                                                }

                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                x: parent.width/2 -paintedWidth/2
                                y: -paintedHeight/3
                                text: "N"
                                color: Lcars.colorWhite
                                font.family: Lcars.fontFamily
                                font.pixelSize: Math.max(1, pageWeather.height * 0.02 * 1.3)
                            }
                            Text {
                                x: parent.width/2 -paintedWidth/2
                                y: parent.height - paintedHeight/5*3
                                text: "S"
                                color: Lcars.colorWhite
                                font.family: Lcars.fontFamily
                                font.pixelSize: Math.max(1, pageWeather.height * 0.02 * 1.3)
                            }
                            Text {
                                x: -paintedWidth/3
                                y: parent.height/2-paintedHeight/2
                                text: "W"
                                color: Lcars.colorWhite
                                font.family: Lcars.fontFamily
                                font.pixelSize: Math.max(1, pageWeather.height * 0.02 * 1.3)
                            }
                            Text {
                                x: parent.width - paintedWidth/3*2
                                y: parent.height/2-paintedHeight/2
                                text: "E"
                                color: Lcars.colorWhite
                                font.family: Lcars.fontFamily
                                font.pixelSize: Math.max(1, pageWeather.height * 0.02 * 1.3)
                            }

                        }

                    }
                }

                Column {
                    spacing: pageWeather.vertSpacing
                    height: parent.height
                    width: bar3.width

                    LcarsBar {
                        colorA: Lcars.colorMauve
                        colorB: Lcars.colorMauveLight
                        height: windbar.height
                        width: parent.width

                    }

                    LcarsBar {
                        colorA: Lcars.colorPurple
                        colorB: Lcars.colorPurpleLight
                        height: parent.height - pageWeather.vertSpacing - windbar.height
                        width: parent.width
                    }

                }


            }

            LcarsBar {
                id: upperBar
                width: bar2.width + bar3.width/2 - upperDisplay2.middleElbowEffectiveColWidth + upperDisplay2.middleElbowWindColWidth / 2 - pageWeather.horzSpacing /2
                height: parent.height * 0.15
                colorA: Lcars.colorMauve
                colorB: Lcars.colorMauveLight
                Text {
                    id: temperatureCaption
                    text: "TEMPERATURE"
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.leftMargin: pageWeather.horzSpacing /2
                    font.family: Lcars.fontFamily
                    font.capitalization: Font.AllUppercase
                    font.pixelSize: Math.max(1, parent.height * 0.75 * 1.3)
                    color: Lcars.colorText
                }
                Text {
                    id: currentTemperature
                    text: "?"
                    anchors.top: parent.top
                    // aligned with the values below, but never on top of the caption
                    x: Math.max(valuesColumn.x,
                                temperatureCaption.x + temperatureCaption.paintedWidth + pageWeather.horzSpacing)
                    font.family: Lcars.fontFamily
                    font.pixelSize: Math.max(1, parent.height * 0.75 * 1.3)
                    color: Lcars.colorText
                }
            }

            Column {
                id: captionsColumn
                height: parent.height
                y: upperBar.height + pageWeather.vertSpacing
                property color textColor : Lcars.colorPurple
                spacing: 0

                Text {
                    text: "FEELS LIKE"
                    font.family: Lcars.fontFamily
                    font.capitalization: Font.AllUppercase
                    height: upperDisplay2.infoLineHeight
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: upperDisplay2.infoFontSize
                    color: parent.textColor
                }

                Text {
                    text: "HUMIDITY"
                    font.family: Lcars.fontFamily
                    font.capitalization: Font.AllUppercase
                    height: upperDisplay2.infoLineHeight
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: upperDisplay2.infoFontSize
                    color: parent.textColor
                }

                Text {
                    text: "PRESSURE"
                    font.family: Lcars.fontFamily
                    font.capitalization: Font.AllUppercase
                    height: upperDisplay2.infoLineHeight
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: upperDisplay2.infoFontSize
                    color: parent.textColor
                }

                Text {
                    text: "DEW POINT"
                    font.family: Lcars.fontFamily
                    font.capitalization: Font.AllUppercase
                    height: upperDisplay2.infoLineHeight
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: upperDisplay2.infoFontSize
                    color: parent.textColor
                }

                Text {
                    text: "UV"
                    font.family: Lcars.fontFamily
                    font.capitalization: Font.AllUppercase
                    height: upperDisplay2.infoLineHeight
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: upperDisplay2.infoFontSize
                    color: parent.textColor
                }

            }

            Row {
                id: uvIndicator

                property int value: 1
                // from the left edge up to the wind display
                width: bar2.width + bar3.width / 2 - upperDisplay2.middleElbowEffectiveColWidth - pageWeather.horzSpacing * 2
                spacing: pageWeather.horzSpacing / 4
                y: upperDisplay2.uvTop
                height: upperBar.height

                Repeater
                {
                    id: uvIndicatorRepeater
                    model: 16
                    delegate: Rectangle {
                        id: uvSegment
                        required property int index
                        height: uvIndicator.height
                        width: (uvIndicator.width - uvIndicator.spacing * (uvIndicatorRepeater.count - 1)) / uvIndicatorRepeater.count
                        radius: width / 3
                        property bool selected: uvSegment.index < uvIndicator.value
                        property color color1: Lcars.colorMauve
                        property color color2: Lcars.colorViolet
                        property color selectedColor1: Lcars.colorTanLight
                        property color selectedColor2: Lcars.colorTan
                        gradient: Gradient {
                            GradientStop { position: 1.0; color: (uvSegment.selected ? uvSegment.selectedColor1 : uvSegment.color1) }
                            GradientStop { position: 0.0; color: (uvSegment.selected ? uvSegment.selectedColor2 : uvSegment.color2) }
                        }
                    }
                }
            }

            Column {
                id: valuesColumn
                height: parent.height
                x: conditionsForecastRow.itemWidth + pageWeather.horzSpacing
                y: upperBar.height + pageWeather.vertSpacing
                property color textColor : Lcars.colorMauveLight
                property int fontPointSize: upperDisplay2.infoFontSize // same as captionsColumn
                spacing: 0

                Text {
                    id: currentFeelsLike
                    text: "?"
                    height: upperDisplay2.infoLineHeight
                    verticalAlignment: Text.AlignVCenter
                    font.family: Lcars.fontFamily
                    font.pixelSize: valuesColumn.fontPointSize
                    color: parent.textColor
                }

                Text {
                    id: currentHumidity
                    text: "?"
                    height: upperDisplay2.infoLineHeight
                    verticalAlignment: Text.AlignVCenter
                    font.family: Lcars.fontFamily
                    font.pixelSize: valuesColumn.fontPointSize
                    color: parent.textColor
                }

                Text {
                    id: currentPressure
                    text: "?"
                    height: upperDisplay2.infoLineHeight
                    verticalAlignment: Text.AlignVCenter
                    font.family: Lcars.fontFamily
                    font.pixelSize: valuesColumn.fontPointSize
                    color: valuesColumn.textColor
                }

                Text {
                    id: currentDewpoint
                    text: "?"
                    height: upperDisplay2.infoLineHeight
                    verticalAlignment: Text.AlignVCenter
                    font.family: Lcars.fontFamily
                    font.pixelSize: valuesColumn.fontPointSize
                    color: parent.textColor
                }

                Text {
                    id: currentUvText
                    text: "?"
                    height: upperDisplay2.infoLineHeight
                    verticalAlignment: Text.AlignVCenter
                    font.family: Lcars.fontFamily
                    font.pixelSize: valuesColumn.fontPointSize
                    color: parent.textColor
                }

            }

            Item {
                id: satColumn
                x: parent.width - width
                width: bar4.width + pageWeather.horzSpacing +  bar3.width / 2
                height: parent.height

                Rectangle {
                    width:  parent.width + pageWeather.horzSpacing
                    x: - pageWeather.horzSpacing
                    color: Lcars.colorBackground
                    y: parent.height * 0.15
                    height: parent.height + radius - y
                    radius: blackRect.radius

                    Rectangle {
                        x: pageWeather.horzSpacing*2
                        y: pageWeather.vertSpacing*2
                        width: parent.width-pageWeather.horzSpacing*2
                        height: parent.height-pageWeather.vertSpacing*3
                        color: Lcars.colorMauveLight
                        Rectangle {
                            x: 1
                            y: 1
                            width: parent.width - 2
                            height: parent.height - 2
                            color: Lcars.colorBackground
                            LcarsRadarView {
                                id: satImage
                                anchors.fill: parent
                                showLabels: false
                            }
                            Item {
                                // coordinate cross
                                anchors.fill: parent
                                opacity: 1
                                Rectangle { x: parent.width/2; height: parent.height; width: 1; color: Lcars.colorMauveLight }
                                Rectangle { y: parent.height/2; height: 1; width: parent.width; color: Lcars.colorMauveLight }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                SoundPlayer.play("/sounds/computerbeep_7.wav")
                                conditionsDisplay.visible = false
                                satelliteDisplay.visible = true
                            }
                        }
                    }

                }

                LcarsBar {
                    width: bar4.width
                    x: parent.width - width
                    height: parent.height * 0.15
                    colorA: Lcars.colorMauve
                    colorB: Lcars.colorMauveLight
                    Text {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.leftMargin: upperDisplay2.width * 0.01
                        text: "SATELLITE"
                        color: Lcars.colorText
                        font.family: Lcars.fontFamily
                        font.capitalization: Font.AllUppercase
                        font.pixelSize: Math.max(1, parent.height * 0.75 * 1.3)
                    }
                }
            }
        }

        Item {
            id: lowerDisplay
            x: bar1.width + pageWeather.horzSpacing
            y: middleRow.y + middleRow.height + pageWeather.vertSpacing
            width: parent.width - x
            height: parent.height - y

            LcarsForecastRow {
                id: conditionsForecastRow
                horzSpacing: pageWeather.horzSpacing
                vertSpacing: pageWeather.vertSpacing
                fontSize: Math.max(1, pageWeather.height* 0.02)
                rowHeight: pageWeather.rowHeight
                itemCount: 5
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    conditionsDisplay.visible = false
                    forecastDisplay.visible = true
                    SoundPlayer.play("/sounds/205.wav")
                }
            }
        }

        Column {
            id: leftColumn
            property int btnWidth: bar1.width * 2 / 3
            property int btnHeight: (leftColumn.height - pageWeather.vertSpacing * 2) / 3
            width: pageWeather.width * 0.16
            y: middleRow.y + middleRow.height + buttonElbow.height - buttonElbow.rowHeight + pageWeather.vertSpacing
            height: pageWeather.height - y
            spacing: pageWeather.vertSpacing

            LcarsBar {
                width: parent.btnWidth
                height: parent.btnHeight
                colorA: Lcars.colorYellowLight
                colorB: Lcars.colorYellow
                Text {
                    anchors.fill: parent
                    anchors.margins: 5
                    verticalAlignment: Text.AlignTop
                    horizontalAlignment: Text.AlignLeft
                    text: "01 MENU"
                    font.family: Lcars.fontFamily
                    font.capitalization: Font.AllUppercase
                    font.pixelSize: Math.max(1, parent.height * 0.3 * 1.3)
                    color: Lcars.colorText
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        SoundPlayer.play("/sounds/keyok2.wav")
                        pageWeather.menuRequest()
                    }
                }
            }


            LcarsBar {
                id: btnWeather
                width: parent.btnWidth
                height: parent.btnHeight
                colorA: allowRequest ? Lcars.colorLavenderLight : Lcars.colorDarkgrey
                colorB: allowRequest ? Lcars.colorLavender : Lcars.colorDarkgrey
                property bool allowRequest: true
                Text {
                    anchors.fill: parent
                    anchors.margins: 5
                    verticalAlignment: Text.AlignTop
                    horizontalAlignment: Text.AlignLeft
                    text: "02 UPDATE"
                    font.family: Lcars.fontFamily
                    font.capitalization: Font.AllUppercase
                    font.pixelSize: Math.max(1, parent.height * 0.3 * 1.3)
                    color: Lcars.colorText
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        if(btnWeather.allowRequest)
                        {
                            btnWeather.allowRequest = false
                            SoundPlayer.play("/sounds/keyok2.wav")
                            pageWeather.requestWeather()
                        }
                        else
                        {
                            SoundPlayer.play("/sounds/denybeep4.wav")
                        }

                    }
                }
            }

            LcarsBar {
                id: buttonRecent
                width: parent.btnWidth
                height: parent.btnHeight
                colorA: caption === "" ? Lcars.colorInactive : Lcars.colorPurple
                colorB: caption === "" ? Lcars.colorInactiveLight : Lcars.colorPurpleLight
                property string caption: pageWeather.jumpToPages.split("|")[0] !== undefined ? "03 " + pageWeather.jumpToPages.split("|")[0] : ""
                property int recentIndex : -1
                Text {
                    anchors.fill: parent
                    anchors.margins: 5
                    verticalAlignment: Text.AlignTop
                    horizontalAlignment: Text.AlignLeft
                    text: parent.caption
                    font.family: Lcars.fontFamily
                    font.capitalization: Font.AllUppercase
                    font.pixelSize: Math.max(1, parent.height * 0.3 * 1.3)
                    color: Lcars.colorText
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: parent.caption === "" ? false : true
                    onClicked: {
                        SoundPlayer.play("/sounds/keyok2.wav")
                        pageWeather.pageRequest(pageWeather.jumpToPages.split("|")[0])
                    }
                }

            }
        }
    }

    Item {
        id: satelliteDisplay
        visible: false
        anchors.fill: parent

        states: [
            State {
                name: "state_closed"
                PropertyChanges { leftSeeker.x: parent.width/2 }
                PropertyChanges { rightSeeker.x: parent.width/2 }
                PropertyChanges { topSeeker.y: parent.height/2 }
                PropertyChanges { bottomSeeker.y: parent.height/2 }
            },
            State {
                name: "state_open"
                PropertyChanges { leftSeeker.x: 0 }
                PropertyChanges { rightSeeker.x: rightSeeker.parent.width }
                PropertyChanges { topSeeker.y: 0 }
                PropertyChanges { bottomSeeker.y: bottomSeeker.parent.height }
            }
        ]


        transitions: [
            Transition {
                from: "state_open"; to: "state_closed"
                ParallelAnimation {
                    PropertyAnimation { target: leftSeeker; property: "x"; duration: 1400; easing.type: Easing.InOutQuad }
                    PropertyAnimation { target: rightSeeker; property: "x"; duration: 1400; easing.type: Easing.InOutQuad }
                    PropertyAnimation { target: topSeeker; property: "y"; duration: 1400; easing.type: Easing.InOutQuad }
                    PropertyAnimation { target: bottomSeeker; property: "y"; duration: 1400; easing.type: Easing.InOutQuad }
                }
            }
        ]

        state: "state_open"

        onVisibleChanged: {
            if (true == satelliteDisplay.visible) {
                state = "state_closed"
            }
            else {
                state = "state_open"
            }
        }

        Row {
            id: sateUpperRow
            width: parent.width
            height: pageWeather.rowHeight
            spacing: pageWeather.horzSpacing

            LcarsCap {
                height: parent.height
                width: bar1.width
                colorA: Lcars.colorYellow
                colorB: Lcars.colorYellowLight
                orientation: 3
                caption: "01 BACK"
                fontSizeFactor: 0.7
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        satelliteDisplay.visible = false
                        conditionsDisplay.visible = true
                        SoundPlayer.play("/sounds/computerbeep_8.wav")
                    }
                }
            }

            LcarsBar {
                width: bar2.width
                height: pageWeather.rowHeight
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
            }

            LcarsBar {
                width: bar3.width
                height: pageWeather.rowHeight
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
            }

            Item {
                height: pageWeather.rowHeight
                width: satTitle.paintedWidth
                // capital letters exactly as high as the bar (BarText)
                BarText {
                    id: satTitle
                    anchors.baseline: parent.bottom
                    text: "SATELLITE"
                    color: Lcars.colorSky
                }
            }

            LcarsCap {
                orientation: 1
                width: parent.width - x
                height: pageWeather.rowHeight
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
            }

        }


        Rectangle {
            width: parent.width
            height: parent.height - (pageWeather.rowHeight+pageWeather.vertSpacing)*2
            y: pageWeather.rowHeight+pageWeather.vertSpacing
            color: Lcars.colorMauveLight
            Rectangle {
                x: 1
                y: 1
                width: parent.width - 2
                height: parent.height - 2
                color: Lcars.colorBackground
                LcarsRadarView {
                    id: fullSatImage
                    anchors.fill: parent
                    showLabels: true
                    running: satelliteDisplay.visible
                }
                Item {
                    // coordinate cross
                    anchors.fill: parent
                    opacity: 1
                    Rectangle { id: leftSeeker; x: parent.width/2; height: parent.height; width: 1; color: Lcars.colorMauveLight }
                    Rectangle { id: rightSeeker; x: parent.width/2; height: parent.height; width: 1; color: Lcars.colorMauveLight }
                    Rectangle { id: topSeeker; y: parent.height/2; height: 1; width: parent.width; color: Lcars.colorMauveLight }
                    Rectangle { id: bottomSeeker; y: parent.height/2; height: 1; width: parent.width; color: Lcars.colorMauveLight }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        SoundPlayer.play("/sounds/computerbeep_8.wav")
                        satelliteDisplay.visible = false
                        conditionsDisplay.visible = true
                    }
                }

            }
        }


        Row {
            id: sateLowerRow
            width: parent.width
            height: pageWeather.rowHeight
            spacing: pageWeather.horzSpacing
            y: parent.height - height

            LcarsCap {
                height: parent.height
                width: bar1.width
                colorA: Lcars.colorInactiveLight
                colorB: Lcars.colorInactive
                orientation: 3
            }

            LcarsCap {
                orientation: 1
                width: parent.width - x
                height: pageWeather.rowHeight
                colorA: Lcars.colorInactiveLight
                colorB: Lcars.colorInactive
            }
        }

    }

    Item {
        id: forecastDisplay
        visible: false
        anchors.fill: parent

        states: [
            State {
                name: "state_closed"
            },
            State {
                name: "state_open"
            }
        ]


        transitions: [
            Transition {
                from: "state_open"; to: "state_closed"
                ParallelAnimation {
                }
            }
        ]

        state: "state_open"

        onVisibleChanged: {
            if (true == forecastDisplay.visible) {
                state = "state_closed"
            }
            else {
                state = "state_open"
            }
        }

        Row {
            id: fcastUpperRow
            width: parent.width
            height: pageWeather.rowHeight
            spacing: pageWeather.horzSpacing

            LcarsCap {
                height: parent.height
                width: upperForecastRow.itemWidth
                colorA: Lcars.colorYellow
                colorB: Lcars.colorYellowLight
                orientation: 3
                caption: "01 BACK"
                fontSizeFactor: 0.7
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        forecastDisplay.visible = false
                        conditionsDisplay.visible = true
                        SoundPlayer.play("/sounds/computerbeep_8.wav")
                    }
                }
            }

            LcarsBar {
                width: upperForecastRow.itemWidth*2 + pageWeather.horzSpacing
                height: pageWeather.rowHeight
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
            }

            LcarsBar {
                width: upperForecastRow.itemWidth - forecastTitle.paintedWidth - pageWeather.horzSpacing
                height: pageWeather.rowHeight
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
            }

            Item {
                height: pageWeather.rowHeight
                width: forecastTitle.paintedWidth
                // capital letters exactly as high as the bar (BarText)
                BarText {
                    id: forecastTitle
                    anchors.baseline: parent.bottom
                    text: (upperForecastRow.itemCount+lowerForecastRow.itemCount)+ " DAY FORECAST"
                    color: Lcars.colorSky
                }
            }

            LcarsCap {
                orientation: 1
                width: parent.width - x
                height: pageWeather.rowHeight
                colorA: Lcars.colorInactive
                colorB: Lcars.colorInactiveLight
            }

        }


        Rectangle {
            width: parent.width
            height: parent.height - (pageWeather.rowHeight+pageWeather.vertSpacing)*2 - pageWeather.vertSpacing
            y: pageWeather.rowHeight+pageWeather.vertSpacing
            color: Lcars.colorBackground

            LcarsForecastRow {
                id: upperForecastRow
                height: parent.height / 2
                horzSpacing: pageWeather.horzSpacing
                vertSpacing: pageWeather.vertSpacing
                fontSize: Math.max(1, pageWeather.height* 0.02)
                rowHeight: pageWeather.rowHeight
                itemCount: 5
            }

            LcarsForecastRow {
                id: lowerForecastRow
                y: upperForecastRow.y + upperForecastRow.height + pageWeather.vertSpacing
                height: parent.height / 2
                horzSpacing: pageWeather.horzSpacing
                vertSpacing: pageWeather.vertSpacing
                fontSize: Math.max(1, pageWeather.height* 0.02)
                rowHeight: pageWeather.rowHeight
                itemCount: 5
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    forecastDisplay.visible = false;
                    conditionsDisplay.visible = true
                    SoundPlayer.play("/sounds/computerbeep_8.wav")
                }
            }
        }


        Row {
            id: fcastLowerRow
            width: parent.width
            height: pageWeather.rowHeight
            spacing: pageWeather.horzSpacing
            y: parent.height - height

            LcarsCap {
                height: parent.height
                width: upperForecastRow.itemWidth
                colorA: Lcars.colorInactiveLight
                colorB: Lcars.colorInactive
                orientation: 3
            }

            LcarsBar {
                width: upperForecastRow.itemWidth*2 + pageWeather.horzSpacing
                height: pageWeather.rowHeight
                colorA: Lcars.colorInactiveLight
                colorB: Lcars.colorInactive
            }

            LcarsCap {
                orientation: 1
                width: parent.width - x
                height: pageWeather.rowHeight
                colorA: Lcars.colorInactiveLight
                colorB: Lcars.colorInactive
            }
        }

    }


}
