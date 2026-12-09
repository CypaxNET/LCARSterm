/**
* @file barText.qml
*
* @brief Text in an LCARS bar: the capital letters are exactly as high as
* the bar. Anchor the baseline to the bottom of the bar:
*     BarText { anchors.baseline: parent.bottom; text: "..." }
*
* The font size of a text is the height of a whole line (with ascender,
* descender and line spacing), not the height of the capital letters. So the
* height of a capital letter is measured once and the font size calculated
* from it.
* @author Cypax
**/

import QtQuick
import LCARS 1.0

Text {
    id: barText

    // height of the capital letters (default: height of the parent, the bar)
    property real capHeight: (parent !== null) ? parent.height : 0

    FontMetrics {
        id: referenceMetrics
        font.family: barText.font.family
        font.pixelSize: 100
    }
    // height of a capital letter relative to the font size
    readonly property real capRatio: referenceMetrics.tightBoundingRect("H").height / 100

    font.family: Lcars.fontFamily
    font.capitalization: Font.AllUppercase
    font.pixelSize: Math.max(1, (capRatio > 0) ? capHeight / capRatio : capHeight)
}
