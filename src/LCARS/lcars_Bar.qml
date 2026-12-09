/**
* @file lcars_Bar.qml
*
* @brief Rectangle with vertical color gradient.
* @author Cypax
**/

// without version: properties of newer Qt versions (e.g. topLeftRadius, Qt 6.7)
import QtQuick

Rectangle {
    id: thisLcarsBar

    height: 10; width: 10
    property color colorA: "#ffcc33"
    property color colorB: "#cc9900"
    gradient: Gradient {
        GradientStop { position: 0.0; color: thisLcarsBar.colorA }
        GradientStop { position: 1.0; color: thisLcarsBar.colorB }
    }

}


