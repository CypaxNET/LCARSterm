/**
* @file lcars_ListElement.qml
*
* @brief Template file for a list of buttons.
* @author Cypax
**/

pragma ComponentBehavior: Bound

import "helperFunctions.js" as HelperFunctions
import QtQuick 2.4

/**
 * @brief A scrollable list of buttons, arranged in a vertical order.
 *
 * This element shows a list of buttons, framed by a "previous" button on top and a "next" button on
 * the bottom to scroll.\n
 * The "next" and the "previous" buttons are disabled if there are no further or previous items to display.\n
 * On the left side of the "previous" button the total number of items is displayed.\n
 * On the left side of the "next" button, a special button for user defined actions can be shown.\n
 * When a button in the list has been selected, the signals selectedItemIndex and selectedItemCaption will be emitted.
**/
Item {
    id: thisLcarsList

    signal drawCaption(int index)   /*!< @brief This signal will be emitted if the list redraws its items and needs the caption of a specific item. */
    signal itemClicked(int index)   /*!< @brief This signal will be emitted if the user has touched a list item (not if it is selected by jumpToIndex()). */
    signal drawSubheading(int index)   /*!< @brief This signal will be emitted if the list redraws its items and needs the subheading of a specific item. */

    /* public properties */
    property color controlButtonColor1: "#ffcc33"   /*!< @brief Color 1 of control buttons. */
    property color controlButtonColor2: "#cc9900"   /*!< @brief Color 2 of control buttons. */
    property color itemColor1: "#ffdd99"        /*!< @brief Color 1 of list buttons. */
    property color itemColor2: "#ccaa66"        /*!< @brief Color 2 of list buttons. */
    property color selectedColor1: "#775588"    /*!< @brief Color 1 of selected list button. */
    property color selectedColor2: "#aa88bb"
    property color highlightColor1: "#ffcc99"   /*!< @brief Color 1 of highlighted list buttons. @sa setHighlighted */
    property color highlightColor2: "#cc9966"   /*!< @brief Color 2 of highlighted list buttons. @sa setHighlighted */
    property string headerText: ""              /*!< @brief Text in the top bar right of the item count. */    /*!< @brief Color 2 of selected list button. */

    property bool showSubheadings: false        /*!< @brief True if buttons shall provide a subheading below the caption. */
    property int numberOfLeadingZeros: 4        /*!< @brief Maximum number of leading zeros for item numbering. 0 = no numbering. */

    property double captionSubheadingRatio: 0.6 /*!< @brief Font size ratio between button captions and subheadings. Must be < 1.0. @sa showSubheadings */

    property int itemCount: 0                   /*!< @brief Total number of items in the list. */
    property int maxBtnCount: 8                 /*!< @brief Maximum number of viewable items in the list. */

    property string btnFont: Lcars.fontFamily        /*!< @brief Font name of button captions and subheadings. */
    property int btnHeight: 46                  /*!< @brief Height in pixels of buttons. */
    property int spacerHeight: 8                /*!< @brief Height in pixels of space between control buttons and list buttons. */
    property int horzSpacing: 4                 /*!< @brief Width in pixels of space between graphical elements. */
    property int vertSpacing: 4                 /*!< @brief Height in pixels of space between graphical elements. */
    property int controlBtnHeight: 40           /*!< @brief Height in pixels of control buttons (next, previous). */

    /* properties which shall not be written from outside */
    property string selectedItemCaption: ""     /*!< @brief Caption of the selected or last selected button. */
    property Item selectedItem: null
    property int selectedItemIndex: -1          /*!< @brief Index of the selected button. -1 if no button is selected. */
    property int btnCount: 0                    /*!< @brief Number of currently shown buttons. */
    property int startOffset: 0                 /*!< @brief Startoffset of the buttons in the list with respect to itemCount. */
    property int controlBarWidth: (thisLcarsList.width - thisLcarsList.horzSpacing) * 0.7 // left part of control buttons is 70% of list width wide
    /**
     * @brief Calculated height of the list given by the number of viewable items and the height of buttons and control buttons.
    */
    property int calculatedHeight: thisLcarsList.controlBtnHeight + thisLcarsList.spacerHeight + thisLcarsList.maxBtnCount * (thisLcarsList.btnHeight + thisLcarsList.vertSpacing)+ thisLcarsList.vertSpacing + thisLcarsList.spacerHeight + thisLcarsList.controlBtnHeight


    /**
     * @brief Use this function to set the item count instead of setting the property itemCount directly.
     * @param type:int new_count New number of items in the list
     */
    function setItemCount(new_count) {
        thisLcarsList.itemCount = Math.max(0, new_count) // e.g. -1 while the MPD queue is unknown
        thisLcarsList.selectedItemCaption = ""
        thisLcarsList.selectedItemIndex = -1
        thisLcarsList.selectedItem = null
        if (thisLcarsList.itemCount >= thisLcarsList.maxBtnCount) {
            thisLcarsList.btnCount = thisLcarsList.maxBtnCount
        }
        else {
            thisLcarsList.btnCount = thisLcarsList.itemCount
        }
        thisLcarsList.startOffset = 0
        thisLcarsList.listItems()
    }

    /**
     * @brief Sets the caption of a item in the list.
     * @param type:int index Index of the corresponding item in the list. Must be in the range 0 .. (btnCount-1)
     * @param type:string captionString New caption
     */
    function setCaption(index, captionString) {
        var listIndex = index - thisLcarsList.startOffset
        if ((listIndex >= 0) && (listIndex < btnCount)) {
            listRepeater.itemAt(listIndex).btnCaption = captionString
        }
    }

    /**
     * @brief Highlights an item in the list (other colors, e.g. for folders).
     * Call it in the handler of drawCaption; listItems() resets it.
     * @param type:int index Index of the corresponding item in the list
     * @param type:bool highlighted True: highlightColor1/2 instead of itemColor1/2
     */
    function setHighlighted(index, highlighted) {
        var listIndex = index - thisLcarsList.startOffset
        if ((listIndex >= 0) && (listIndex < btnCount)) {
            listRepeater.itemAt(listIndex).highlighted = highlighted
        }
    }

    /**
     * @brief Sets the subheading of a item in the list.
     * @sa showSubheadings
     * @param type:int index Index of the corresponding item in the list. Must be in the range 0 .. (btnCount-1)
     * @param type:string subheadingString New subheading text
     */
    function setSubheading(index, subheadingString) {
        var listIndex = index - thisLcarsList.startOffset
        if ((listIndex >= 0) && (listIndex < btnCount)) {
            listRepeater.itemAt(listIndex).secCaption = subheadingString
        }
    }

    /**
     * @brief (Re-)draws the list items.
     *
     * Emits signals to request the respective captions and subheadings.
     * @sa drawCaption
     * @sa drawSubheading
     */
    function listItems() {
        for (var i = 0; i < thisLcarsList.btnCount; i++) {
            var index = i + thisLcarsList.startOffset;
            listRepeater.itemAt(i).highlighted = false
            drawCaption(index)
            drawSubheading(index)
            listRepeater.itemAt(i).buttonIndex = i;
        }
    }

    /**
     * @brief Scrolls to the given index in the list and selects the item.
     *
     * Emits signals to request the respective captions and subheadings.
     * @param type:int index Index of the item to be selected in the list
     * @return type:bool False if the index is already selected
     */
    function jumpToIndex(index) {
        if (index === thisLcarsList.selectedItemIndex) {
            return false
        }
        else if ((index > -1) && (index < thisLcarsList.itemCount)) {
            var newOffset = (Math.floor(index / thisLcarsList.maxBtnCount)) * thisLcarsList.maxBtnCount
            thisLcarsList.btnCount = ((newOffset + thisLcarsList.maxBtnCount) < thisLcarsList.itemCount) ? thisLcarsList.maxBtnCount : thisLcarsList.itemCount - newOffset
            thisLcarsList.startOffset = newOffset
            thisLcarsList.selectedItemCaption = listRepeater.itemAt(index-newOffset).btnCaption
            thisLcarsList.selectedItem = listRepeater.itemAt(index-newOffset)
            thisLcarsList.selectedItemIndex = index
            return true
        }
    }

    /**
     * @brief Bar on top of list with previous button.
    **/
    Item {
        id: topBar
        height: thisLcarsList.controlBtnHeight
        width: thisLcarsList.width

        /**
         * @brief Decides whether the previous button is displayed as a button or just as a decorative border for the list.
        */
        property bool isButtonDisplayed: ((thisLcarsList.startOffset - thisLcarsList.maxBtnCount) >= 0)

        LcarsBar {
            id: prevButtonBar
            width: thisLcarsList.controlBarWidth
            height: parent.height
            colorA: thisLcarsList.controlButtonColor1
            colorB: thisLcarsList.controlButtonColor2
            Text {
                anchors.fill: parent
                anchors.leftMargin: parent.width * 0.02
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignLeft
                text: thisLcarsList.itemCount + ((thisLcarsList.headerText !== "") ? ("   " + thisLcarsList.headerText) : "")
                elide: Text.ElideRight
                font.capitalization: Font.AllUppercase
                font.family: Lcars.fontFamily
                font.pointSize: Math.max(1, (height * 0.55 * 1.3))
                clip: false
                color: "#000000"
            }
        }

        LcarsCap {
            x: parent.width - width
            width: ((parent.width - thisLcarsList.horzSpacing) - thisLcarsList.controlBarWidth)
            height: parent.height
            colorA: thisLcarsList.controlButtonColor1
            colorB: thisLcarsList.controlButtonColor2
            orientation: 1
            Text {
                anchors.fill: parent
                anchors.rightMargin: parent.width * 0.1
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignRight
                text: topBar.isButtonDisplayed ? "PREVIOUS" : ""
                font.capitalization: Font.AllUppercase
                font.family: Lcars.fontFamily
                font.pixelSize: Math.max(1, (height * 0.55 * 1.3))
                color: "#000000"
            }

        }

        MouseArea {
            anchors.fill: parent

            Timer {
                id: prevBtnTimer
                interval: 100
                running: false
                triggeredOnStart: true
                repeat: true
                onTriggered: {
                    parent.scrollBack()
                }
            }

            /**
             * @brief Scrolls the list in backward direction.
             */
            function scrollBack() {
                if (parent.isButtonDisplayed) {
                    thisLcarsList.btnCount = (thisLcarsList.itemCount >= thisLcarsList.maxBtnCount) ? thisLcarsList.maxBtnCount : thisLcarsList.itemCount
                    thisLcarsList.startOffset -= thisLcarsList.maxBtnCount
                    thisLcarsList.selectedItemIndex = -1
                    thisLcarsList.listItems()
                    Lcars.playSound("/sounds/single_scroll.wav")
                }
                else {
                    prevBtnTimer.stop()
                }
            }

            onClicked: {
                if (parent.isButtonDisplayed) {
                    scrollBack()
                }
            }

            onPressAndHold: {
                if (parent.isButtonDisplayed) {
                    prevBtnTimer.start()
                }
            }

            onReleased: {
                if (prevBtnTimer.running) {
                    prevBtnTimer.stop()
                }
            }
        }
    } // END: Item topBar

    /**
     * @brief Vertical grid for list.
    **/
    Grid {
        id: buttonGrid
        y: thisLcarsList.controlBtnHeight
        columns: 1
        flow: Grid.TopToBottom
        spacing: thisLcarsList.vertSpacing
        width: thisLcarsList.width

        Rectangle {height: thisLcarsList.spacerHeight; width: thisLcarsList.width; color: "#000000" }

        Repeater {
            id: listRepeater
            model: thisLcarsList.btnCount

            delegate: LcarsCap {
                width: buttonGrid.width
                height: thisLcarsList.btnHeight
                /**
                 * @brief Each item in the repeater will have an index which is assigned in listItems() and
                 * used to calculate the appropriate selected index then the button has been selected/pressed.
                **/
                property int buttonIndex: 0
                property string btnCaption: ""  /*!< @brief Button caption. */
                property string secCaption: ""  /*!< @brief Button subheading. @sa showSubheadings */
                property bool highlighted: false  /*!< @brief Highlighted button. @sa setHighlighted */
                colorA: (thisLcarsList.selectedItemIndex === buttonIndex + thisLcarsList.startOffset) ? thisLcarsList.selectedColor2
                        : (highlighted ? thisLcarsList.highlightColor2 : thisLcarsList.itemColor2)
                colorB: (thisLcarsList.selectedItemIndex === buttonIndex + thisLcarsList.startOffset) ? thisLcarsList.selectedColor1
                        : (highlighted ? thisLcarsList.highlightColor1 : thisLcarsList.itemColor1)
                orientation: 3


                /**
                 * @brief Text displaying the buttonIndex and - if subheadings are not shown - the button caption.
                **/
                Text {
                    id: captionText
                    anchors.fill: parent
                    anchors.leftMargin: thisLcarsList.btnHeight / 4
                    clip: true
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignLeft
                    readonly property string numberText: (thisLcarsList.numberOfLeadingZeros > 0) ? HelperFunctions.addLeadingZeros((parent.buttonIndex + thisLcarsList.startOffset + 1), thisLcarsList.numberOfLeadingZeros) + " " : ""
                    text: (thisLcarsList.showSubheadings != true) ? captionText.numberText + parent.btnCaption : captionText.numberText
                    font.capitalization: Font.AllUppercase
                    font.family: thisLcarsList.btnFont
                    font.pixelSize: Math.max(1, (height * 0.7 * 1.3) * thisLcarsList.captionSubheadingRatio)
                    color: "#000000"
                }

                /**
                 * @brief Text displaying the button caption.
                **/
                Text {
                    anchors.fill: parent
                    anchors.leftMargin: captionText.paintedWidth * 1.8
                    clip: true
                    verticalAlignment: Text.AlignTop
                    horizontalAlignment: Text.AlignLeft
                    text: parent.btnCaption
                    font.capitalization: Font.AllUppercase
                    font.family: thisLcarsList.btnFont
                    font.pixelSize: Math.max(1, (height * 0.7 * 1.3) * thisLcarsList.captionSubheadingRatio)
                    color: "#000000"
                    visible: thisLcarsList.showSubheadings
                }

                /**
                 * @brief Text displaying the button subheading.
                **/
                Text {
                    anchors.fill: parent
                    anchors.leftMargin: captionText.paintedWidth * 1.8
                    clip: true
                    verticalAlignment: Text.AlignBottom
                    horizontalAlignment: Text.AlignLeft
                    text: parent.secCaption
                    font.capitalization: Font.AllUppercase
                    font.family: thisLcarsList.btnFont
                    font.pixelSize: Math.max(1, (height * 0.7 * 1.3) * (1 - thisLcarsList.captionSubheadingRatio))
                    color: "#000000"
                    visible: thisLcarsList.showSubheadings
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        thisLcarsList.selectedItemCaption = parent.btnCaption
                        thisLcarsList.selectedItemIndex = (parent.buttonIndex + thisLcarsList.startOffset)
                        thisLcarsList.selectedItem = parent
                        thisLcarsList.itemClicked(parent.buttonIndex + thisLcarsList.startOffset)
                    }
                }
            } // END: delegate LcarsCap

        } // END: Repeater listRepeater

        Rectangle {height: thisLcarsList.spacerHeight; width: thisLcarsList.width; color: "#000000" }

    } // END: Grid buttonGrid


    /**
     * @brief Bar on bottom of list with previous button.
    **/
    Item {
        id: bottomBar
        height: thisLcarsList.controlBtnHeight
        width: thisLcarsList.width

        Row {
            id: posRow
            y: thisLcarsList.calculatedHeight - height
            width: thisLcarsList.controlBarWidth
            height: parent.height
            //property int btnCount: 10
            property int btnCount: Math.max(1, Math.min(10, thisLcarsList.itemCount / thisLcarsList.maxBtnCount))
            property int itemOffset: thisLcarsList.itemCount / btnCount
            property real itemWidth: (width - spacing * (btnCount - 1)) / btnCount
            visible: btnCount > 1
            spacing: 4

            Repeater {
                model: posRow.btnCount
                delegate: LcarsBar {
                    id: rowDelegate
                    required property int index
                    width: posRow.itemWidth
                    height: posRow.height
                    colorA: thisLcarsList.startOffset + thisLcarsList.btnCount <= (posRow.itemOffset * index) ? thisLcarsList.controlButtonColor2 : Lcars.colorOrangeLight
                    colorB: thisLcarsList.startOffset + thisLcarsList.btnCount <= (posRow.itemOffset * index) ? thisLcarsList.controlButtonColor1 : Lcars.colorOrange
                    property int idx: index

                    MouseArea {
                        id: thisMouseArea
                        property string text: ""
                        anchors.fill: parent
                        //hoverEnabled: true
                        onEntered: {
                            //console.log("scroll to index " + (posRow.itemOffset * rowDelegate.idx))
                            thisLcarsList.jumpToIndex(posRow.itemOffset * rowDelegate.idx)
                            thisLcarsList.selectedItemIndex = -1
                            thisLcarsList.listItems()
                            thisMouseArea.text = listRepeater.itemAt(0).btnCaption
                            Lcars.playSound("/sounds/single_scroll.wav")
                        }
                    }
                    LcarsBar {
                        height: parent.height
                        width: parent.width
                        y: -height
                        visible: thisMouseArea.containsMouse
                        colorA: Lcars.colorOrange
                        colorB: Lcars.colorOrangeLight
                        Text {
                            anchors.fill: parent
                            text: thisMouseArea.text
                            font.family: Lcars.fontFamily
                            font.capitalization: Font.AllUppercase
                            font.pixelSize: Math.max(1, height * 0.75 * 1.3)
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            color: Lcars.colorText
                            wrapMode: Text.WrapAnywhere
                            clip: true
                            maximumLineCount: 1
                        }
                    }
                }
            }
        }


        LcarsBar {
            visible: !posRow.visible
            y: thisLcarsList.calculatedHeight - height
            width: thisLcarsList.controlBarWidth
            height: parent.height
            colorA: thisLcarsList.controlButtonColor2
            colorB: thisLcarsList.controlButtonColor1
        }

        LcarsCap {
            x: parent.width - width
            y: thisLcarsList.calculatedHeight - height
            width:  (parent.width - thisLcarsList.horzSpacing) - thisLcarsList.controlBarWidth
            height: parent.height
            colorA: thisLcarsList.controlButtonColor2
            colorB: thisLcarsList.controlButtonColor1
            orientation: 1
            /**
             * @brief Decides whether the next button is displayed as a button or just as a decorative border for the list.
            */
            property bool isButtonDisplayed: ((thisLcarsList.startOffset + thisLcarsList.maxBtnCount) < thisLcarsList.itemCount)

            Text {
                anchors.fill: parent
                anchors.rightMargin: parent.width * 0.1
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignRight
                text: parent.isButtonDisplayed ? "NEXT" : ""
                font.capitalization: Font.AllUppercase
                font.family: Lcars.fontFamily
                font.pixelSize: Math.max(1, (height * 0.55 * 1.3))
                color: "#000000"
            }


            MouseArea {
                anchors.fill: parent
                Timer {
                    id: nextBtnTimer
                    interval: 100
                    running: false
                    triggeredOnStart: true
                    repeat: true
                    onTriggered: {
                        parent.scrollForward()
                    }
                }

                /**
                 * @brief Scrolls the list in forward direction.
                 */
                function scrollForward() {
                    if (parent.isButtonDisplayed) {
                        thisLcarsList.btnCount = ((thisLcarsList.startOffset + thisLcarsList.maxBtnCount + thisLcarsList.maxBtnCount) < thisLcarsList.itemCount) ? thisLcarsList.maxBtnCount : thisLcarsList.itemCount - thisLcarsList.startOffset - thisLcarsList.maxBtnCount
                        thisLcarsList.startOffset+= thisLcarsList.maxBtnCount
                        thisLcarsList.selectedItemIndex = -1
                        thisLcarsList.listItems()
                        Lcars.playSound("/sounds/single_scroll.wav")
                    }
                    else {
                        nextBtnTimer.stop()
                    }
                }

                onClicked: {
                    if (parent.isButtonDisplayed) {
                        scrollForward()
                    }
                }

                onPressAndHold: {
                    if (parent.isButtonDisplayed) {
                        nextBtnTimer.start()
                    }
                }
                onReleased: {
                    if (nextBtnTimer.running) {
                        nextBtnTimer.stop()
                    }
                }
            } // END: MouseArea

        } // END: LcarsCap

    } // END: Item bottomBar

} // END: Item thisLcarsList


