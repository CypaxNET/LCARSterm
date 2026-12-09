/**
* @file page_Template.qml
*
* @brief Template for GUI pages.
* @author Cypax
**/

import QtQuick 2.4
import LCARS 1.0
import LCARSterm

Rectangle { // pageTemplate
    id: thisPage

    width:  800 // used for QML Designer
    height: 450 // used for QML Designer

    // relative to the page size, the values in brackets are those of a 1600x900 page
    property int rowHeight: Math.round(thisPage.height / 30)  // (30)
    property int colWidth: Math.round(thisPage.width * 0.3125) // (500)

    anchors.fill: parent
    anchors.centerIn: parent
    color: Lcars.colorBackground

    property string caption: "page caption"         // name/title of page
    property string subheading: "page subheading"   // additional title / short description

    property string jumpToPages: "" // string list of pages which can be accessed directly from the page; separated by |

    // caption of a jump button (entry of jumpToPages, "" if there is none);
    // the timer page is "NEXT TIMER" if a timer is set up, else "ADD TIMER"
    function jumpCaption(index) {
        var page = thisPage.jumpToPages.split("|")[index]
        if (page === undefined) return ""
        if (page === "Timer") return (KitchenTimers.count > 0) ? "Next Timer" : "Add Timer"
        return page
    }

    property int horzSpacing: thisPage.width / 200
    property int vertSpacing: thisPage.height / 112 // should not be smaller than this value to prevent display errors with list braces

    signal selectedRecentPage(int recentItemIndex)
    signal menuRequest()                                // signal when the user wants to return to the main menu
    signal pageRequest(string pageCaption)  // signal when the user wants to jump to a specific GUI page
    signal popupRequest()  // signal when the page needs user attention
}
