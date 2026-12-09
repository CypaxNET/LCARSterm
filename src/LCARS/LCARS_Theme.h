/*!
 * @file   LCARS_Theme.h
 * @brief  QML singleton "Lcars" with the LCARS colors and the LCARS font.
 *
 * Usage in QML (import LCARS):  color: Lcars.colorYellow,  font.family: Lcars.fontFamily
 *
 * The colors have built-in defaults and can be overridden by the application
 * (main.cpp reads them from LCARS_terminal.ini, section [LCARS colors], keys
 * LCARS_COLOR_<NAME>, e.g. LCARS_COLOR_YELLOW=#CC9900).
 */
#ifndef LCARS_THEME_H
#define LCARS_THEME_H

#include <QObject>
#include <QColor>
#include <QHash>
#include <QStringList>
#include <QtQml/qqmlregistration.h>

class QQmlEngine;
class QJSEngine;

class LCARS_Theme : public QObject
{
  Q_OBJECT
  QML_NAMED_ELEMENT(Lcars)
  QML_SINGLETON

  Q_PROPERTY(QString fontFamily READ fontFamily NOTIFY fontFamilyChanged)
  Q_PROPERTY(QColor colorBlack READ colorBlack NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorDarkgrey READ colorDarkgrey NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorMediumgrey READ colorMediumgrey NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorLightgrey READ colorLightgrey NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorWhite READ colorWhite NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorPrimeRed READ colorPrimeRed NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorBeige READ colorBeige NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorCanvas READ colorCanvas NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorStratos READ colorStratos NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorSky READ colorSky NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorLilac READ colorLilac NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorBloodorange READ colorBloodorange NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorAmber READ colorAmber NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorAmberLight READ colorAmberLight NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorRedDark READ colorRedDark NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorRed READ colorRed NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorRedLight READ colorRedLight NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorBlue READ colorBlue NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorBlueLight READ colorBlueLight NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorNavy READ colorNavy NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorNavyLight READ colorNavyLight NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorTan READ colorTan NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorTanLight READ colorTanLight NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorOrange READ colorOrange NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorOrangeLight READ colorOrangeLight NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorYellow READ colorYellow NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorYellowLight READ colorYellowLight NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorMauve READ colorMauve NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorMauveLight READ colorMauveLight NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorPurple READ colorPurple NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorPurpleLight READ colorPurpleLight NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorViolet READ colorViolet NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorVioletLight READ colorVioletLight NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorLavender READ colorLavender NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorLavenderLight READ colorLavenderLight NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorBackground READ colorBackground NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorPagetitle READ colorPagetitle NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorText READ colorText NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorInactive READ colorInactive NOTIFY colorsChanged)
  Q_PROPERTY(QColor colorInactiveLight READ colorInactiveLight NOTIFY colorsChanged)

public:
  /// the one instance, also used by QML
  static LCARS_Theme* instance(void);
  /// called by the QML engine to get the singleton
  static LCARS_Theme* create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine);

  /// names of all colors, e.g. "LCARS_COLOR_YELLOW"
  QStringList colorNames(void) const;
  QColor color(const QString& name) const;
  void setColor(const QString& name, const QColor& color);

  QString fontFamily(void) const { return m_FontFamily; }
  void setFontFamily(const QString& fontFamily);

  QColor colorBlack(void) const { return color(QStringLiteral("LCARS_COLOR_BLACK")); }
  QColor colorDarkgrey(void) const { return color(QStringLiteral("LCARS_COLOR_DARKGREY")); }
  QColor colorMediumgrey(void) const { return color(QStringLiteral("LCARS_COLOR_MEDIUMGREY")); }
  QColor colorLightgrey(void) const { return color(QStringLiteral("LCARS_COLOR_LIGHTGREY")); }
  QColor colorWhite(void) const { return color(QStringLiteral("LCARS_COLOR_WHITE")); }
  QColor colorPrimeRed(void) const { return color(QStringLiteral("LCARS_COLOR_PRIME_RED")); }
  QColor colorBeige(void) const { return color(QStringLiteral("LCARS_COLOR_BEIGE")); }
  QColor colorCanvas(void) const { return color(QStringLiteral("LCARS_COLOR_CANVAS")); }
  QColor colorStratos(void) const { return color(QStringLiteral("LCARS_COLOR_STRATOS")); }
  QColor colorSky(void) const { return color(QStringLiteral("LCARS_COLOR_SKY")); }
  QColor colorLilac(void) const { return color(QStringLiteral("LCARS_COLOR_LILAC")); }
  QColor colorBloodorange(void) const { return color(QStringLiteral("LCARS_COLOR_BLOODORANGE")); }
  QColor colorAmber(void) const { return color(QStringLiteral("LCARS_COLOR_AMBER")); }
  QColor colorAmberLight(void) const { return color(QStringLiteral("LCARS_COLOR_AMBER_LIGHT")); }
  QColor colorRedDark(void) const { return color(QStringLiteral("LCARS_COLOR_RED_DARK")); }
  QColor colorRed(void) const { return color(QStringLiteral("LCARS_COLOR_RED")); }
  QColor colorRedLight(void) const { return color(QStringLiteral("LCARS_COLOR_RED_LIGHT")); }
  QColor colorBlue(void) const { return color(QStringLiteral("LCARS_COLOR_BLUE")); }
  QColor colorBlueLight(void) const { return color(QStringLiteral("LCARS_COLOR_BLUE_LIGHT")); }
  QColor colorNavy(void) const { return color(QStringLiteral("LCARS_COLOR_NAVY")); }
  QColor colorNavyLight(void) const { return color(QStringLiteral("LCARS_COLOR_NAVY_LIGHT")); }
  QColor colorTan(void) const { return color(QStringLiteral("LCARS_COLOR_TAN")); }
  QColor colorTanLight(void) const { return color(QStringLiteral("LCARS_COLOR_TAN_LIGHT")); }
  QColor colorOrange(void) const { return color(QStringLiteral("LCARS_COLOR_ORANGE")); }
  QColor colorOrangeLight(void) const { return color(QStringLiteral("LCARS_COLOR_ORANGE_LIGHT")); }
  QColor colorYellow(void) const { return color(QStringLiteral("LCARS_COLOR_YELLOW")); }
  QColor colorYellowLight(void) const { return color(QStringLiteral("LCARS_COLOR_YELLOW_LIGHT")); }
  QColor colorMauve(void) const { return color(QStringLiteral("LCARS_COLOR_MAUVE")); }
  QColor colorMauveLight(void) const { return color(QStringLiteral("LCARS_COLOR_MAUVE_LIGHT")); }
  QColor colorPurple(void) const { return color(QStringLiteral("LCARS_COLOR_PURPLE")); }
  QColor colorPurpleLight(void) const { return color(QStringLiteral("LCARS_COLOR_PURPLE_LIGHT")); }
  QColor colorViolet(void) const { return color(QStringLiteral("LCARS_COLOR_VIOLET")); }
  QColor colorVioletLight(void) const { return color(QStringLiteral("LCARS_COLOR_VIOLET_LIGHT")); }
  QColor colorLavender(void) const { return color(QStringLiteral("LCARS_COLOR_LAVENDER")); }
  QColor colorLavenderLight(void) const { return color(QStringLiteral("LCARS_COLOR_LAVENDER_LIGHT")); }
  QColor colorBackground(void) const { return color(QStringLiteral("LCARS_COLOR_BACKGROUND")); }
  QColor colorPagetitle(void) const { return color(QStringLiteral("LCARS_COLOR_PAGETITLE")); }
  QColor colorText(void) const { return color(QStringLiteral("LCARS_COLOR_TEXT")); }
  QColor colorInactive(void) const { return color(QStringLiteral("LCARS_COLOR_INACTIVE")); }
  QColor colorInactiveLight(void) const { return color(QStringLiteral("LCARS_COLOR_INACTIVE_LIGHT")); }

  /// Requests a sound of an LCARS element (e.g. "/sounds/keyok2.wav"). The
  /// elements do not play sounds themselves: the application connects
  /// soundRequested() to its sound player (see main.cpp).
  Q_INVOKABLE void playSound(const QString& filePath) { emit soundRequested(filePath); }

signals:
  void colorsChanged(void);
  void fontFamilyChanged(void);
  /// see playSound()
  void soundRequested(const QString& filePath);

private:
  explicit LCARS_Theme(QObject* parent = nullptr);

  QStringList            m_ColorNames;
  QHash<QString, QColor> m_Colors;
  QString                m_FontFamily;
};

#endif // LCARS_THEME_H
