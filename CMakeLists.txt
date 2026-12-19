cmake_minimum_required(VERSION 3.21)

project(LCARSterm LANGUAGES CXX) # version: see src/version.h

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.8 REQUIRED COMPONENTS
    Core Gui Qml Quick QuickControls2 Network Multimedia Xml StateMachine Concurrent OpenGL)

qt_standard_project_setup(REQUIRES 6.8)

# --- libmpv (video player) ------------------------------------------------------
# Linux (Raspberry Pi): package libmpv-dev, found via pkg-config.
# Windows: development package "mpv-dev-x86_64-..." (libmpv-2.dll,
# libmpv.dll.a, include/mpv), by default in C:/libs/mpv, otherwise
# cmake -DMPV_DIR=<path> .
if(WIN32)
    set(MPV_DIR "C:/libs/mpv" CACHE PATH "Directory of the libmpv development package")
    if(NOT EXISTS "${MPV_DIR}/include/mpv/client.h")
        message(FATAL_ERROR "libmpv not found in ${MPV_DIR} (set MPV_DIR)")
    endif()
    add_library(mpv SHARED IMPORTED)
    set_target_properties(mpv PROPERTIES
        IMPORTED_IMPLIB "${MPV_DIR}/libmpv.dll.a"
        IMPORTED_LOCATION "${MPV_DIR}/libmpv-2.dll"
        INTERFACE_INCLUDE_DIRECTORIES "${MPV_DIR}/include")
else()
    find_package(PkgConfig REQUIRED)
    pkg_check_modules(MPV REQUIRED IMPORTED_TARGET mpv)
    add_library(mpv ALIAS PkgConfig::MPV)
endif()
set(CMAKE_AUTORCC ON)

# Generated QML modules (qmldir, type information) go to build/<config>/qml,
# so qmllint finds them: bash tools/qmllint.sh
set(QT_QML_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml)
# ...and Qt Creator (code model, QML warnings in the editor)
set(QML_IMPORT_PATH ${CMAKE_BINARY_DIR}/qml CACHE STRING "QML import path for Qt Creator" FORCE)

# --- QML modules ------------------------------------------------------------------
add_subdirectory(src/LCARS)

# --- Application ----------------------------------------------------------------
qt_add_executable(LCARS_terminal
    src/AppInfo.cpp
    src/AppInfo.h
    src/ApplicationSettings.cpp
    src/ApplicationSettings.h
    src/QmlTypes.h
    src/SoundPlayer.cpp
    src/SoundPlayer.h
    src/main.cpp
    src/module_Timer/code/KitchenTimerManager.cpp
    src/module_Timer/code/KitchenTimerManager.h
    src/module_Calendar/code/CalendarClient.cpp
    src/module_Calendar/code/CalendarClient.h
    src/module_Calendar/code/CalendarClient_CalDAV.cpp
    src/module_Calendar/code/CalendarClient_CalDAV.h
    src/module_Calendar/code/CalendarClient_CalDAV_ReceiveResponse.cpp
    src/module_Calendar/code/CalendarClient_CalDAV_SendRequest.cpp
    src/module_Calendar/code/CalendarClient_CalDAV_StateMachine.cpp
    src/module_Calendar/code/CalendarClient_CalDAV_Utils.cpp
    src/module_Calendar/code/CalendarClient_ICS.cpp
    src/module_Calendar/code/CalendarClient_ICS.h
    src/module_Calendar/code/CalendarClient_ICS_ReceiveResponse.cpp
    src/module_Calendar/code/CalendarClient_ICS_SendRequest.cpp
    src/module_Calendar/code/CalendarClient_ICS_StateMachine.cpp
    src/module_Calendar/code/CalendarEvent.cpp
    src/module_Calendar/code/CalendarEvent.h
    src/module_Calendar/code/CalendarManager.cpp
    src/module_Calendar/code/CalendarManager.h
    src/module_Calendar/code/DateUtils.cpp
    src/module_Calendar/code/DateUtils.h
    src/module_Calendar/code/SimpleCrypt.cpp
    src/module_Calendar/code/SimpleCrypt.h
    src/module_MPDClient/code/MPDClient.cpp
    src/module_MPDClient/code/MPDClient.h
    src/module_MPDClient/code/MPDClientBase.cpp
    src/module_MPDClient/code/MPDClientBase.h
    src/module_MPDClient/code/MPDClientSlots.cpp
    src/module_MPDClient/code/MPDClientUtils.cpp
    src/module_MPDClient/code/MPDCommon.h
    src/module_MPDClient/code/MPDNotifier.cpp
    src/module_MPDClient/code/MPDNotifier.h
    src/module_MPDClient/code/MPDStatus.cpp
    src/module_MPDClient/code/MPDStatus.h
    src/module_Movies/code/MovieLibrary.cpp
    src/module_Movies/code/MovieLibrary.h
    src/module_Movies/code/MpvPlayer.cpp
    src/module_Engineering/code/SystemStatus.cpp
    src/module_Engineering/code/SystemStatus.h
    src/module_Bluetooth/code/BluetoothManager.cpp
    src/module_Bluetooth/code/BluetoothManager.h
    src/module_Movies/code/MpvPlayer.h
    src/module_WeatherForecast/code/WeatherReport.cpp
    src/module_WeatherForecast/code/WeatherReport.h
    src/version.h
    src/qml.qrc
    src/images.qrc
    src/fonts.qrc
    src/module_WeatherForecast/res_WeatherForecast.qrc
    src/module_MPDClient/res_MPDCLient.qrc
    src/module_Calendar/res_Calendar.qrc
)

target_include_directories(LCARS_terminal PRIVATE
    src
    # QML types registered directly in their own header (generated registration
    # code includes the header by its file name)
    src/module_Timer/code
    src/module_Movies/code
    src/module_Engineering/code
    src/module_Bluetooth/code)

# QML module "LCARSterm" of the application itself: the C++ objects of the app
# as QML singletons (src/QmlTypes.h, src/AppInfo.h), import LCARSterm in QML
qt_add_qml_module(LCARS_terminal
    URI LCARSterm
    VERSION 1.0
    DEPENDENCIES QtQuick
)

target_link_libraries(LCARS_terminal PRIVATE
    Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::Network
    Qt6::Multimedia Qt6::Xml Qt6::StateMachine Qt6::QuickControls2 Qt6::Concurrent Qt6::OpenGL
    lcarsplugin mpv)

# Linux: Bluetooth speaker page, BlueZ over D-Bus (without D-Bus: "not available")
if(UNIX AND NOT APPLE)
    find_package(Qt6 6.8 COMPONENTS DBus)
    if(Qt6DBus_FOUND)
        target_link_libraries(LCARS_terminal PRIVATE Qt6::DBus)
        target_compile_definitions(LCARS_terminal PRIVATE LCARS_HAVE_BLUEZ)
    endif()
endif()

# Windows: network statistics of the engineering page (GetIfTable2)
if(WIN32)
    target_link_libraries(LCARS_terminal PRIVATE iphlpapi)
endif()

# Windows: the libmpv DLL has to be next to the executable
if(WIN32)
    add_custom_command(TARGET LCARS_terminal POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
            "${MPV_DIR}/libmpv-2.dll" $<TARGET_FILE_DIR:LCARS_terminal>
        COMMENT "Copying libmpv-2.dll")
endif()

# Runtime files are expected next to the executable (sounds/, *.ini).
# The sounds are part of the repository (src/sounds); most of them are
# generated by tools/make_lcars_sounds.py.
# A separate target, so the files are copied on every build, not only when
# the executable is linked again.
add_custom_target(copy_sounds ALL
    COMMAND ${CMAKE_COMMAND} -E copy_directory
        ${CMAKE_CURRENT_SOURCE_DIR}/src/sounds
        $<TARGET_FILE_DIR:LCARS_terminal>/sounds
    COMMENT "Copying sounds")
add_dependencies(copy_sounds LCARS_terminal)

install(TARGETS LCARS_terminal RUNTIME DESTINATION bin)
