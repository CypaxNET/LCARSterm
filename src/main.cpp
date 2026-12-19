/**
* @file main.cpp
*
* @brief Application file of LCARS terminal. Contains main().
* @author Cypax
**/
#include <stdio.h>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QDebug>
#include <QtNetwork/QHostAddress>
#include <QNetworkInterface>
#include <QProcess>
#include <QString>
#include <QSettings>
#include <QQmlContext>
#include <QLoggingCategory>
#include <QMetaType>
#include <QtQml>
#include <QFontDatabase>
#include <QQuickStyle>
#include <QQmlExtensionPlugin>

// static QML module "LCARS" (src/LCARS/CMakeLists.txt)
Q_IMPORT_QML_PLUGIN(LCARSPlugin)

#include "version.h"
#include "ApplicationSettings.h"
#include "module_MPDClient/code/MPDNotifier.h"
#include "module_MPDClient/code/MPDClient.h"
#include "module_WeatherForecast/code/WeatherReport.h"
#include "module_Calendar/code/CalendarManager.h"
#include "module_Calendar/code/CalendarClient_CalDAV.h"
#include "module_Calendar/code/CalendarClient_ICS.h"
#include "module_Calendar/code/CalendarClient.h"
#include "module_Timer/code/KitchenTimerManager.h"
#include "module_Movies/code/MovieLibrary.h"
#include "module_Bluetooth/code/BluetoothManager.h"
#include "module_Engineering/code/SystemStatus.h"
#include "LCARS/LCARS_Theme.h"
#include "LCARS/CoverArtFetcher.h"
#include "AppInfo.h"
#include "QmlTypes.h"
#include "SoundPlayer.h"

#include <QQuickWindow>
#include <clocale>
#include <mpv/client.h>

#define APPLICATION_TITLE "LCARS terminal"
#define LCARS_TERMINAL_VERSION VER_FILEVERSION_STR

void printUsage()
{
    printf("USAGE:\n"
           "  -swogl  Use software OpenGL (for troubleshooting with graphic errors).\n"
           "  -?      This help text.\n"
           );
}

Q_DECL_EXPORT int main(int argc, char *argv[])
{
    int iRet = 0;

    // Suppress the info output of Qt Multimedia's FFmpeg backend (e.g. the
    // "Input #0, wav, ..." dump for every played sound). Warnings remain.
    // Can be re-enabled with the environment variable QT_LOGGING_RULES,
    // e.g. QT_LOGGING_RULES="qt.multimedia.ffmpeg*.info=true".
    QLoggingCategory::setFilterRules("qt.multimedia.ffmpeg*.info=false");

    qDebug() << VER_FILEVERSION_STR;
    qDebug() << "libmpv client API" << (mpv_client_api_version() >> 16) << "." << (mpv_client_api_version() & 0xFFFF);

    // evaluate the parameters before the application object is created:
    // attributes like AA_UseSoftwareOpenGL only work if set before
    for (int i = 1; i < argc; i++)
    {
        if (0 == strcmp("-?", argv[i]))
        {
            printUsage();
            return 0;
        }
#ifdef Q_OS_WIN
        else if (0 == strcmp("-swogl", argv[i]))
        {
            QCoreApplication::setAttribute(Qt::AA_UseSoftwareOpenGL);
            qDebug() << "Using software OpenGL";
        }
#endif
    }

    QGuiApplication app(argc, argv);

    // libmpv (video player) requires the C locale for numbers
    std::setlocale(LC_NUMERIC, "C");
    // The video player draws with OpenGL; Qt Quick must use OpenGL as well
    // (default on Windows: Direct3D 11).
    QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL);

    MPDNotifier mpdNotifier(QString(app.applicationDirPath()+"/mpdclient.ini"));
    MPDClient   mpdClient(QString(app.applicationDirPath()+"/mpdclient.ini"));

    QString     ipAddressList = "";

    ApplicationSettings obj_Settings(app.applicationDirPath().toStdString());

    CalendarManager calendarManager(QString(app.applicationDirPath()+"/calendar.ini"));

    foreach (const QHostAddress &address, QNetworkInterface::allAddresses())
    {
        if (address.protocol() == QAbstractSocket::IPv4Protocol && address != QHostAddress(QHostAddress::LocalHost))
        {
            ipAddressList.append(address.toString());
            ipAddressList.append("\n");
        }
    }

    //mpdNotifier.initialize(debugLevel, iPort, strHost, "NOTIFIER");
    //mpdClient.initialize(debugLevel, iPort, strHost, "MPDClient");

    //QScopedPointer<QApplication> app(createApplication(argc, argv));
    //app.setOverrideCursor(QCursor(Qt::BlankCursor));
    //app.setApplicationName("mpcute");

    //QmlApplicationengine engine;

    SoundPlayer sndPlayer(QString(app.applicationDirPath()+"/sound.ini"));
    WeatherReport weatherReport(QString(app.applicationDirPath()+"/weather.ini"));

    // The engine must be created after (and thus destroyed before) all objects
    // that are exposed to QML.
    QQuickStyle::setStyle("Basic");
    QQmlApplicationEngine engine;

    // C++ objects for QML: singletons of the QML module LCARSterm (see QmlTypes.h)
    ApplicationSettingsForeign::s_pInstance = &obj_Settings;
    SoundPlayerForeign::s_pInstance         = &sndPlayer;
    MPDClientForeign::s_pInstance           = &mpdClient;
    MPDNotifierForeign::s_pInstance         = &mpdNotifier;
    WeatherReportForeign::s_pInstance       = &weatherReport;
    CalendarManagerForeign::s_pInstance     = &calendarManager;
    KitchenTimerManager::instance()->init(app.applicationDirPath() + "/timers.ini");
    MovieLibrary::instance()->init(app.applicationDirPath() + "/movies.ini");
    SystemStatus::instance()->start();
    BluetoothManager::instance()->init(app.applicationDirPath() + "/bluetooth.ini");
    // MusicBrainz asks for the name, version and a contact of the application
    CoverArtFetcher::instance()->setUserAgent(QString("LCARSterm/%1 ( https://github.com/CypaxNET/LCARSterm )").arg(VER_STRING));
    CoverArtFetcher::instance()->setEnabled(
        QSettings(app.applicationDirPath() + "/mpdclient.ini", QSettings::IniFormat).value("MP3-settings/OnlineCovers", true).toBool());
    AppInfo::instance()->setValues(QString(APPLICATION_TITLE), QString(LCARS_TERMINAL_VERSION), ipAddressList);

    // LCARS colors: defaults of the QML singleton "Lcars", overridden by LCARS_terminal.ini
    LCARS_Theme* pTheme = LCARS_Theme::instance();
    // sounds of the LCARS elements (they do not know the sound player)
    QObject::connect(pTheme, &LCARS_Theme::soundRequested, &sndPlayer, &SoundPlayer::play);
    const QStringList colorNames = pTheme->colorNames();
    for (const QString& colorName : colorNames)
    {
        pTheme->setColor(colorName, obj_Settings.getLCARSColor(colorName, pTheme->color(colorName)));
    }

    // LCARS font: Antonio, scaled to the size of the former Helvetica UltraCompressed
    // (SIL Open Font License, see fonts/Antonio/OFL.txt and tools/make_lcars_font.py)
    const int fontId = QFontDatabase::addApplicationFont(":/fonts/Antonio/lcars/LCARSAntonio-SemiBold.ttf");
    QFontDatabase::addApplicationFont(":/fonts/Antonio/lcars/LCARSAntonio-Bold.ttf"); // used by font.bold
    const QStringList fontFamilies = QFontDatabase::applicationFontFamilies(fontId);
    if (fontFamilies.isEmpty())
    {
        qWarning() << "Cannot load the LCARS font";
    }
    else
    {
        pTheme->setFontFamily(fontFamilies.first());
    }

    //engine.addImportPath("../code");
    //engine.addImportPath(app.applicationDirPath() + "/../code/GUI_Templates");
    engine.addImportPath(":/");

    //engine.setOrientation(QmlApplicationengine::ScreenOrientationAuto);
    engine.load(QUrl(QStringLiteral("qrc:///main.qml")));

    iRet = app.exec();

    mpdNotifier.stopThread();
    mpdClient.stopThread();

    // Shut the system down only if requested by the user ("self destruct"),
    // not whenever the application ends.
    if (obj_Settings.isSystemShutdownRequested() && !obj_Settings.shutdownCommand().isEmpty())
    {
        qDebug() << "shutdown OS:" << obj_Settings.shutdownCommand();
        system(obj_Settings.shutdownCommand().toLocal8Bit().constData());
    }
    return iRet;
}
