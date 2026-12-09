/*!
 * @file   LCARS_Theme.cpp
 * @brief  QML singleton "Lcars" with the LCARS colors and the LCARS font.
 */
#include <QJSEngine>
#include <QQmlEngine>

#include "LCARS_Theme.h"

namespace
{
  struct ColorDefault
  {
    const char* name;
    const char* value;
  };

  const ColorDefault COLOR_DEFAULTS[] =
  {
    // common colors
    { "LCARS_COLOR_BLACK", "#000000" },
    { "LCARS_COLOR_DARKGREY", "#333333" },
    { "LCARS_COLOR_MEDIUMGREY", "#666666" },
    { "LCARS_COLOR_LIGHTGREY", "#AAAAAA" },
    { "LCARS_COLOR_WHITE", "#FFFFFF" },
    { "LCARS_COLOR_PRIME_RED", "#CC6666" },
    { "LCARS_COLOR_BEIGE", "#FFCC00" },
    { "LCARS_COLOR_CANVAS", "#FFCC99" },
    { "LCARS_COLOR_STRATOS", "#9999FF" },
    { "LCARS_COLOR_SKY", "#99CCFF" },
    { "LCARS_COLOR_LILAC", "#CC99CC" },
    { "LCARS_COLOR_BLOODORANGE", "#FF3300" },
    { "LCARS_COLOR_AMBER", "#996600" },
    { "LCARS_COLOR_AMBER_LIGHT", "#FF9900" },
    { "LCARS_COLOR_RED_DARK", "#660000" },
    { "LCARS_COLOR_RED", "#990000" },
    { "LCARS_COLOR_RED_LIGHT", "#FF0000" },
    { "LCARS_COLOR_BLUE", "#0033CC" },
    { "LCARS_COLOR_BLUE_LIGHT", "#0066FF" },
    { "LCARS_COLOR_NAVY", "#000066" },
    { "LCARS_COLOR_NAVY_LIGHT", "#003399" },
    { "LCARS_COLOR_TAN", "#CCAA66" },
    { "LCARS_COLOR_TAN_LIGHT", "#FFDD99" },
    { "LCARS_COLOR_ORANGE", "#CC6600" },
    { "LCARS_COLOR_ORANGE_LIGHT", "#FF9900" },
    { "LCARS_COLOR_YELLOW", "#CC9900" },
    { "LCARS_COLOR_YELLOW_LIGHT", "#FFCC33" },
    { "LCARS_COLOR_MAUVE", "#9999CC" },
    { "LCARS_COLOR_MAUVE_LIGHT", "#CCCCFF" },
    { "LCARS_COLOR_PURPLE", "#AA88BB" },
    { "LCARS_COLOR_PURPLE_LIGHT", "#775588" },
    { "LCARS_COLOR_VIOLET", "#666699" },
    { "LCARS_COLOR_VIOLET_LIGHT", "#9999CC" },
    { "LCARS_COLOR_LAVENDER", "#AAAADD" },
    { "LCARS_COLOR_LAVENDER_LIGHT", "#DDDDFF" },

    // functional colors
    { "LCARS_COLOR_BACKGROUND", "#000000" },
    { "LCARS_COLOR_PAGETITLE", "#99CCFF" },
    { "LCARS_COLOR_TEXT", "#000000" },
    { "LCARS_COLOR_INACTIVE", "#969696" },
    { "LCARS_COLOR_INACTIVE_LIGHT", "#AAAAAA" },
  };
}


LCARS_Theme::LCARS_Theme(QObject* parent)
  : QObject(parent)
  , m_FontFamily("sans-serif")
{
  for (const ColorDefault& entry : COLOR_DEFAULTS)
  {
    const QString name = QString::fromLatin1(entry.name);
    m_ColorNames.append(name);
    m_Colors.insert(name, QColor::fromString(QLatin1String(entry.value)));
  }
}


LCARS_Theme* LCARS_Theme::instance(void)
{
  static LCARS_Theme theme;
  return &theme;
}


LCARS_Theme* LCARS_Theme::create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine)
{
  Q_UNUSED(pQmlEngine)
  Q_UNUSED(pJsEngine)
  LCARS_Theme* pTheme = instance();
  // the instance is owned by C++, the QML engine must not delete it
  QJSEngine::setObjectOwnership(pTheme, QJSEngine::CppOwnership);
  return pTheme;
}


QStringList LCARS_Theme::colorNames(void) const
{
  return m_ColorNames;
}


QColor LCARS_Theme::color(const QString& name) const
{
  return m_Colors.value(name, QColor(Qt::magenta)); // magenta: unknown color name
}


void LCARS_Theme::setColor(const QString& name, const QColor& color)
{
  if (m_Colors.contains(name) && color.isValid() && (m_Colors.value(name) != color))
  {
    m_Colors.insert(name, color);
    emit colorsChanged();
  }
}


void LCARS_Theme::setFontFamily(const QString& fontFamily)
{
  if (!fontFamily.isEmpty() && (fontFamily != m_FontFamily))
  {
    m_FontFamily = fontFamily;
    emit fontFamilyChanged();
  }
}
