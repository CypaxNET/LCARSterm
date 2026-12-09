/**
* @file lcars_ListBrace.qml
*
* @brief LCARS styled brace to attach to a LCARS button list.
* @author Cypax
**/

import QtQuick 2.4

Item {
    id: thisListBrace

    /* public r/w properties */
    property int horzSpacing: 8
    property int vertSpacing: 8
    property double rodWidthFactor: 0.14
    property double elbowWidthFactor: 0.5
    property double bendRadiusFactor: 0.15
    property LcarsListElement relatedList: null
    // LcarsBar or LcarsCap (selected list item), both have colorA/colorB
    property var relatedButton: null

    /* properties which shall not be written from outside */
    property double privateRodWidth: thisListBrace.width * thisListBrace.rodWidthFactor
    property double privateElbowRowHeight: thisListBrace.relatedList.controlBtnHeight
    property double privateElbowHeight: thisListBrace.relatedList.controlBtnHeight + thisListBrace.vertSpacing / 2.0
    property double privateRightElbowsWidth: thisListBrace.width * thisListBrace.elbowWidthFactor
    property double privateLeftElbowsWidth: thisListBrace.width - thisListBrace.privateRightElbowsWidth + thisListBrace.privateRodWidth
    property double privateButtonY: (relatedButton === null) ? 0 : relatedButton.mapToItem(null, 0, relatedButton.y).y - thisListBrace.mapToItem(null, 0, relatedButton.y).y
    property double privateButtonHeight: (relatedButton === null) ? 0 : thisListBrace.relatedButton.height

    LcarsElbow {
        id: braceElbow1
        x: thisListBrace.width - width
        width: thisListBrace.privateRightElbowsWidth
        rowHeight: thisListBrace.privateElbowRowHeight
        height: thisListBrace.privateElbowHeight
        colWidth: thisListBrace.privateRodWidth
        bendRadius: thisListBrace.privateElbowRowHeight * thisListBrace.bendRadiusFactor
        colorA: (null === thisListBrace.relatedButton) ? Lcars.colorText : thisListBrace.relatedButton.colorB
        colorB: (null === thisListBrace.relatedButton) ? Lcars.colorText : thisListBrace.relatedButton.colorA
    }

    LcarsBar {
        x: braceElbow2.width - thisListBrace.privateRodWidth
        y: braceElbow1.height + thisListBrace.vertSpacing
        width: thisListBrace.privateRodWidth
        height: thisListBrace.privateButtonY - y - thisListBrace.vertSpacing - (braceElbow2.h - braceElbow2.rH)
        colorA: (null === thisListBrace.relatedButton) ? Lcars.colorText : thisListBrace.relatedButton.colorB
        colorB: (null === thisListBrace.relatedButton) ? Lcars.colorText : thisListBrace.relatedButton.colorA
    }

    LcarsElbow {
        id: braceElbow2
        property double rH: (thisListBrace.privateButtonHeight - thisListBrace.vertSpacing) / 2
        property double h: thisListBrace.privateButtonHeight / 2
        y: thisListBrace.privateButtonY - (h - rH)
        width: thisListBrace.privateLeftElbowsWidth
        rowHeight: rH
        height: h
        colWidth: thisListBrace.privateRodWidth
        bendRadius: thisListBrace.privateElbowRowHeight * thisListBrace.bendRadiusFactor
        colorA: (null === thisListBrace.relatedButton) ? Lcars.colorText : thisListBrace.relatedButton.colorB
        colorB: (null === thisListBrace.relatedButton) ? Lcars.colorText : thisListBrace.relatedButton.colorA
        rotation: 180
    }

    LcarsElbow {
        id: braceElbow3
        property double rH: (thisListBrace.privateButtonHeight - thisListBrace.vertSpacing) / 2
        property double h: thisListBrace.privateButtonHeight / 2
        y: thisListBrace.privateButtonY + h + (h - rH)
        width: thisListBrace.privateLeftElbowsWidth
        rowHeight: rH
        height: h
        colWidth: thisListBrace.privateRodWidth
        bendRadius: thisListBrace.privateElbowRowHeight * thisListBrace.bendRadiusFactor
        colorA: (null === thisListBrace.relatedButton) ? Lcars.colorText : thisListBrace.relatedButton.colorA
        colorB: (null === thisListBrace.relatedButton) ? Lcars.colorText : thisListBrace.relatedButton.colorB
        isMirrored: true
    }

    LcarsBar {
        x: braceElbow2.width - thisListBrace.privateRodWidth
        y: thisListBrace.privateButtonY + thisListBrace.privateButtonHeight + (braceElbow3.h - braceElbow3.rH) + thisListBrace.vertSpacing
        width: thisListBrace.privateRodWidth
        height: (thisListBrace.height - braceElbow4.height - thisListBrace.vertSpacing) - y
        colorA: (null === thisListBrace.relatedButton) ? Lcars.colorText : thisListBrace.relatedButton.colorB
        colorB: (null === thisListBrace.relatedButton) ? Lcars.colorText : thisListBrace.relatedButton.colorA
    }

    LcarsElbow {
        id: braceElbow4
        x: thisListBrace.width - width
        y: thisListBrace.height - height
        width: thisListBrace.privateRightElbowsWidth
        rowHeight: thisListBrace.privateElbowRowHeight
        height: thisListBrace.privateElbowHeight
        colWidth: thisListBrace.privateRodWidth
        bendRadius: thisListBrace.privateElbowRowHeight * thisListBrace.bendRadiusFactor
        isMirrored: true
        rotation: 180
        colorA: (null === thisListBrace.relatedButton) ? Lcars.colorText : thisListBrace.relatedButton.colorB
        colorB: (null === thisListBrace.relatedButton) ? Lcars.colorText : thisListBrace.relatedButton.colorA
    }
}
