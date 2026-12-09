# QML module "LCARS": the LCARS user interface elements (QML and C++).
# Built as a static library with a static QML plugin, see main.cpp
# (Q_IMPORT_QML_PLUGIN). The generated type information lets qmllint and
# Qt Creator check the QML code that uses these elements.

qt_add_library(lcars STATIC)

# QML type names differ from the file names
set_source_files_properties(lcars_Bar.qml           PROPERTIES QT_QML_SOURCE_TYPENAME LcarsBar)
set_source_files_properties(lcars_ListElement.qml   PROPERTIES QT_QML_SOURCE_TYPENAME LcarsListElement)
set_source_files_properties(lcars_ListBrace.qml     PROPERTIES QT_QML_SOURCE_TYPENAME LcarsListBrace)
set_source_files_properties(lcars_brace.qml         PROPERTIES QT_QML_SOURCE_TYPENAME LcarsBrace)
set_source_files_properties(lcars_ConfirmButton.qml PROPERTIES QT_QML_SOURCE_TYPENAME LcarsConfirmButton)
set_source_files_properties(lcars_cap.qml           PROPERTIES QT_QML_SOURCE_TYPENAME LcarsCap)
set_source_files_properties(lcars_charDuo.qml       PROPERTIES QT_QML_SOURCE_TYPENAME LcarsCharDuo)
set_source_files_properties(lcars_upDownControl.qml PROPERTIES QT_QML_SOURCE_TYPENAME LcarsUpDownControl)
set_source_files_properties(lcars_scrollText.qml    PROPERTIES QT_QML_SOURCE_TYPENAME LcarsScrollText)
set_source_files_properties(lcars_monthCalendar.qml PROPERTIES QT_QML_SOURCE_TYPENAME LcarsMonthCalendar)
set_source_files_properties(helperFunctions.js      PROPERTIES QT_QML_SOURCE_TYPENAME HelperFunctions)

qt_add_qml_module(lcars
    URI LCARS
    VERSION 1.0
    PLUGIN_TARGET lcarsplugin
    CLASS_NAME LCARSPlugin
    # base types of the C++ elements (QQuickPaintedItem) for qmllint and Qt Creator
    DEPENDENCIES QtQuick
    QML_FILES
        lcars_Bar.qml
        lcars_ListElement.qml
        lcars_ListBrace.qml
        lcars_brace.qml
        lcars_ConfirmButton.qml
        lcars_cap.qml
        lcars_charDuo.qml
        lcars_upDownControl.qml
        lcars_scrollText.qml
        lcars_monthCalendar.qml
        helperFunctions.js
    SOURCES
        LCARS_Elbow.cpp LCARS_Elbow.h
        LCARS_Pie.cpp LCARS_Pie.h
        LCARS_PreviewImage.cpp LCARS_PreviewImage.h
        LCARS_Radar.cpp LCARS_Radar.h
        LCARS_Theme.cpp LCARS_Theme.h
        LCARS_Trapeze.cpp LCARS_Trapeze.h
        LCARS_Triangle.cpp LCARS_Triangle.h
        imageextractor.cpp imageextractor.h
        CoverArtFetcher.cpp CoverArtFetcher.h
)

target_link_libraries(lcars PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::Concurrent Qt6::Network)
