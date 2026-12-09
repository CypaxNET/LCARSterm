/**
 * @file   WeatherReport.cpp
 * @author Cypax
 *
 * @brief  Weather data from Open-Meteo and rain radar images from a WMS server.
 *         See WeatherReport.h for details and configuration.
 */

#include "WeatherReport.h"

#include <QColor>
#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QPainter>
#include <QDebug>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocale>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QRegularExpression>
#include <QSettings>
#include <QTimeZone>
#include <QUrlQuery>
#include <QXmlStreamReader>
#include <QtMath>

#include <algorithm>

namespace {
  const char* const DEFAULT_FORECAST_URL     = "https://api.open-meteo.com/v1/forecast";
  const char* const DEFAULT_RADAR_WMS_URL    = "https://maps.dwd.de/geoserver/dwd/wms";
  const char* const DEFAULT_RADAR_LAYER      = "dwd:Niederschlagsradar";
  const char* const DEFAULT_RADAR_BASE       = "dwd:Gewaesser,dwd:Laender";
  const char* const DEFAULT_RADAR_BASE_STYLES = "fluesse,laender_beige";
  const char* const DEFAULT_RADAR_BASE_COLORS = "#4D6E99,";
  const char* const DEFAULT_RADAR_CAPS_URL   = "https://maps.dwd.de/geoserver/dwd/Niederschlagsradar/ows?service=WMS&version=1.3.0&request=GetCapabilities";
  const char* const DEFAULT_RADAR_ATTRIBUTION = "Deutscher Wetterdienst";

  // Berlin, used when no location is configured
  const double DEFAULT_LATITUDE  = 52.5200;
  const double DEFAULT_LONGITUDE = 13.4050;

  QDateTime parseLocalTime(const QString& s)
  {
    // Open-Meteo returns local times without offset, e.g. "2026-12-11T21:15"
    QDateTime dt = QDateTime::fromString(s, "yyyy-MM-dd'T'HH:mm");
    if (!dt.isValid())
    {
      dt = QDateTime::fromString(s, Qt::ISODate);
    }
    return dt;
  }
}


WeatherReport::WeatherReport(QString iniFileName, QObject *parent)
  : QObject(parent)
  , m_pNetwork(new QNetworkAccessManager(this))
  , m_IniFileName(iniFileName)
  , m_DayCount(0)
  , m_RadarBaseLoading(false)
{
  loadSettings();
}


WeatherReport::~WeatherReport()
{
}


void WeatherReport::loadSettings()
{
  QSettings settings(m_IniFileName, QSettings::IniFormat);
  settings.beginGroup("Weather");

  // Migration: the former configuration had the location only in the
  // Weather Underground image URLs ("...lat=47.96&lon=7.69...").
  double latitude = DEFAULT_LATITUDE;
  double longitude = DEFAULT_LONGITUDE;
  const QString oldImageURL = settings.value("SatImageURL", settings.value("PreviewImageURL", "")).toString();
  if (!oldImageURL.isEmpty())
  {
    const QUrlQuery oldQuery(QUrl(oldImageURL).query());
    bool okLat = false, okLon = false;
    const double lat = oldQuery.queryItemValue("lat").toDouble(&okLat);
    const double lon = oldQuery.queryItemValue("lon").toDouble(&okLon);
    if (okLat && okLon)
    {
      latitude = lat;
      longitude = lon;
    }
  }

  m_Latitude             = settings.value("Latitude", latitude).toDouble();
  m_Longitude            = settings.value("Longitude", longitude).toDouble();
  m_LocationName         = settings.value("LocationName", "").toString();
  m_ForecastDays         = qBound(1, settings.value("ForecastDays", 10).toInt(), WR_MAX_DAYS);
  m_ForecastBaseURL      = settings.value("OpenMeteoURL", DEFAULT_FORECAST_URL).toString();
  m_RadarWmsURL          = settings.value("RadarWmsURL", DEFAULT_RADAR_WMS_URL).toString();
  m_RadarLayer           = settings.value("RadarLayer", DEFAULT_RADAR_LAYER).toString();
  m_RadarBaseLayers      = settings.value("RadarBaseLayers", DEFAULT_RADAR_BASE).toString();
  if (m_RadarBaseLayers.contains("Laendergrenzen"))
  {
    // layer of earlier versions, does not exist on the DWD server
    m_RadarBaseLayers = DEFAULT_RADAR_BASE;
    settings.remove("RadarBaseStyles");
  }
  m_RadarBaseStyles      = settings.value("RadarBaseStyles", DEFAULT_RADAR_BASE_STYLES).toString();
  if ((m_RadarBaseLayers == "dwd:Laender") && (m_RadarBaseStyles == "laender_beige"))
  {
    // previous default without rivers and lakes
    m_RadarBaseLayers = DEFAULT_RADAR_BASE;
    m_RadarBaseStyles = DEFAULT_RADAR_BASE_STYLES;
  }
  m_RadarBaseColors      = settings.value("RadarBaseColors", DEFAULT_RADAR_BASE_COLORS).toString();
  m_RadarCapabilitiesURL = settings.value("RadarCapabilitiesURL", DEFAULT_RADAR_CAPS_URL).toString();
  m_RadarAttribution     = settings.value("RadarAttribution", DEFAULT_RADAR_ATTRIBUTION).toString();
  m_RadarRadiusKm        = settings.value("RadarRadiusKm", 120.0).toDouble();
  m_RadarImageWidth      = settings.value("RadarImageWidth", 800).toInt();
  m_RadarImageHeight     = settings.value("RadarImageHeight", 450).toInt();
  m_RadarPastMinutes     = settings.value("RadarPastMinutes", 60).toInt();
  m_RadarFutureMinutes   = settings.value("RadarFutureMinutes", 60).toInt();
  m_RadarStepMinutes     = qMax(5, settings.value("RadarStepMinutes", 10).toInt());
  m_RadarFrameIntervalMs = qMax(50, settings.value("RadarFrameIntervalMs", 400).toInt());
  m_RadarHoldIntervalMs  = qMax(0, settings.value("RadarHoldIntervalMs", 1500).toInt());

  // Write all keys, so the configuration can be edited in the file.
  settings.setValue("Latitude", m_Latitude);
  settings.setValue("Longitude", m_Longitude);
  settings.setValue("LocationName", m_LocationName);
  settings.setValue("ForecastDays", m_ForecastDays);
  settings.setValue("OpenMeteoURL", m_ForecastBaseURL);
  settings.setValue("RadarWmsURL", m_RadarWmsURL);
  settings.setValue("RadarLayer", m_RadarLayer);
  settings.setValue("RadarBaseLayers", m_RadarBaseLayers);
  settings.setValue("RadarBaseStyles", m_RadarBaseStyles);
  settings.setValue("RadarBaseColors", m_RadarBaseColors);
  settings.remove("RadarBorderColor");
  settings.remove("RadarDistrictColor");
  settings.setValue("RadarCapabilitiesURL", m_RadarCapabilitiesURL);
  settings.setValue("RadarAttribution", m_RadarAttribution);
  settings.setValue("RadarRadiusKm", m_RadarRadiusKm);
  settings.setValue("RadarImageWidth", m_RadarImageWidth);
  settings.setValue("RadarImageHeight", m_RadarImageHeight);
  settings.setValue("RadarPastMinutes", m_RadarPastMinutes);
  settings.setValue("RadarFutureMinutes", m_RadarFutureMinutes);
  settings.setValue("RadarStepMinutes", m_RadarStepMinutes);
  settings.setValue("RadarFrameIntervalMs", m_RadarFrameIntervalMs);
  settings.setValue("RadarHoldIntervalMs", m_RadarHoldIntervalMs);
  // remove the keys of the former weather.com / Weather Underground configuration
  settings.remove("ForecastURL");
  settings.remove("SatImageURL");
  settings.remove("PreviewImageURL");

  settings.endGroup();
}


QString WeatherReport::getApplicationPath()
{
  return QCoreApplication::applicationDirPath();
}


void WeatherReport::updateReport()
{
  requestForecast();
  requestRadar();
}


/******************************************************************************/
/* Forecast (Open-Meteo)                                                      */
/******************************************************************************/

void WeatherReport::requestForecast()
{
  QUrl url(m_ForecastBaseURL);
  QUrlQuery query;
  query.addQueryItem("latitude", QString::number(m_Latitude, 'f', 4));
  query.addQueryItem("longitude", QString::number(m_Longitude, 'f', 4));
  query.addQueryItem("current", "temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,"
                                "pressure_msl,wind_speed_10m,wind_direction_10m,dew_point_2m,uv_index");
  query.addQueryItem("hourly", "weather_code,precipitation_probability");
  query.addQueryItem("daily", "weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,"
                              "precipitation_probability_max");
  query.addQueryItem("timezone", "auto");
  query.addQueryItem("forecast_days", QString::number(m_ForecastDays));
  query.addQueryItem("wind_speed_unit", "kmh");
  url.setQuery(query);

  QNetworkRequest request(url);
  request.setHeader(QNetworkRequest::UserAgentHeader, "LCARSterm");
  QNetworkReply* pReply = m_pNetwork->get(request);
  connect(pReply, &QNetworkReply::finished, this, &WeatherReport::handleForecastReply);
}


void WeatherReport::handleForecastReply()
{
  QNetworkReply* pReply = qobject_cast<QNetworkReply*>(sender());
  if (!pReply)
  {
    return;
  }
  pReply->deleteLater();

  if (pReply->error() != QNetworkReply::NoError)
  {
    qWarning() << "WeatherReport: forecast request failed:" << pReply->errorString();
    emit weatherFailed();
    return;
  }

  QJsonParseError parseError;
  const QJsonDocument doc = QJsonDocument::fromJson(pReply->readAll(), &parseError);
  if (!doc.isObject())
  {
    qWarning() << "WeatherReport: invalid forecast data:" << parseError.errorString();
    emit weatherFailed();
    return;
  }
  const QJsonObject root = doc.object();
  // English names of days and months, as the rest of the GUI
  const QLocale locale(QLocale::English, QLocale::UnitedKingdom);

  // --- current conditions ---
  const QJsonObject current = root.value("current").toObject();
  const int currentCode = current.value("weather_code").toInt(-1);
  const bool bIsDay = (current.value("is_day").toInt(1) == 1);
  const double windDirection = current.value("wind_direction_10m").toDouble();
  const double uvIndex = current.value("uv_index").toDouble();

  m_Current.lastUpdated          = locale.toString(QDateTime::currentDateTime(), "dd.MM.yyyy HH:mm");
  m_Current.temperature          = roundedString(current.value("temperature_2m").toDouble());
  m_Current.feelsLikeTemperature = roundedString(current.value("apparent_temperature").toDouble());
  m_Current.conditionText        = conditionText(currentCode);
  m_Current.icon                 = iconName(currentCode, bIsDay);
  m_Current.windSpeed            = roundedString(current.value("wind_speed_10m").toDouble());
  m_Current.windDirectionDegree  = roundedString(windDirection);
  m_Current.windDirectionText    = compassDirection(windDirection);
  m_Current.pressure             = roundedString(current.value("pressure_msl").toDouble());
  m_Current.humidity             = roundedString(current.value("relative_humidity_2m").toDouble());
  m_Current.dewPoint             = roundedString(current.value("dew_point_2m").toDouble());
  m_Current.uvIndex              = roundedString(uvIndex);
  m_Current.uvText               = uvText(uvIndex);

  // --- hourly values, for the night forecasts ---
  const QJsonObject hourly = root.value("hourly").toObject();
  const QJsonArray hourlyTime = hourly.value("time").toArray();
  const QJsonArray hourlyCode = hourly.value("weather_code").toArray();
  const QJsonArray hourlyRain = hourly.value("precipitation_probability").toArray();

  // --- daily forecast ---
  const QJsonObject daily = root.value("daily").toObject();
  const QJsonArray dailyTime    = daily.value("time").toArray();
  const QJsonArray dailyCode    = daily.value("weather_code").toArray();
  const QJsonArray dailyMax     = daily.value("temperature_2m_max").toArray();
  const QJsonArray dailyMin     = daily.value("temperature_2m_min").toArray();
  const QJsonArray dailySunrise = daily.value("sunrise").toArray();
  const QJsonArray dailySunset  = daily.value("sunset").toArray();
  const QJsonArray dailyRain    = daily.value("precipitation_probability_max").toArray();

  m_DayCount = qMin(int(dailyTime.size()), WR_MAX_DAYS);
  const QDateTime now = QDateTime::currentDateTime();

  for (int i = 0; i < WR_MAX_DAYS; i++)
  {
    DayReport& report = m_DayReports[i];
    report = DayReport();
    if (i >= m_DayCount)
    {
      continue;
    }

    const QDate date = QDate::fromString(dailyTime.at(i).toString(), Qt::ISODate);
    const QDateTime sunrise = parseLocalTime(dailySunrise.at(i).toString());
    const QDateTime sunset = parseLocalTime(dailySunset.at(i).toString());
    const int dayCode = dailyCode.at(i).toInt(-1);

    report.dayName        = locale.dayName(date.dayOfWeek(), QLocale::LongFormat);
    report.date           = locale.toString(date, "d MMM");
    report.maxTemperature = roundedString(dailyMax.at(i).toDouble());
    report.minTemperature = roundedString(dailyMin.at(i).toDouble());
    report.sunRise        = sunrise.isValid() ? sunrise.toString("HH:mm") : QString();
    report.sunSet         = sunset.isValid() ? sunset.toString("HH:mm") : QString();

    // day part; for today it is hidden after sunset (empty text)
    if (!((0 == i) && sunset.isValid() && (now > sunset)))
    {
      report.day.icon          = iconName(dayCode, true);
      report.day.conditionText = conditionText(dayCode);
      report.day.rainChance    = dailyRain.at(i).isNull() ? QString() : roundedString(dailyRain.at(i).toDouble());
    }

    // night part: 18:00 of this day until 06:00 of the next day
    const QDateTime nightStart(date, QTime(18, 0));
    const QDateTime nightEnd(date.addDays(1), QTime(6, 0));
    int nightCode = -1;
    double nightRain = -1.0;
    for (int h = 0; h < hourlyTime.size(); h++)
    {
      const QDateTime t = parseLocalTime(hourlyTime.at(h).toString());
      if ((t < nightStart) || (t >= nightEnd))
      {
        continue;
      }
      // the WMO codes are roughly ordered by severity
      nightCode = qMax(nightCode, hourlyCode.at(h).toInt(-1));
      if (!hourlyRain.at(h).isNull())
      {
        nightRain = qMax(nightRain, hourlyRain.at(h).toDouble());
      }
    }
    if (nightCode >= 0)
    {
      report.night.icon          = iconName(nightCode, false);
      report.night.conditionText = conditionText(nightCode);
      report.night.rainChance    = (nightRain >= 0.0) ? roundedString(nightRain) : QString();
    }
  }

  emit weatherUpdated();
}


QString WeatherReport::getCurrentCondition(QString item)
{
  if (item == "tmp")    return m_Current.temperature;
  if (item == "flik")   return m_Current.feelsLikeTemperature;
  if (item == "t")      return m_Current.conditionText;
  if (item == "icon")   return m_Current.icon;
  if (item == "lsup")   return m_Current.lastUpdated;
  if (item == "obst")   return m_LocationName.isEmpty()
                               ? QString("%1, %2").arg(m_Latitude, 0, 'f', 2).arg(m_Longitude, 0, 'f', 2)
                               : m_LocationName;
  if (item == "bar.r")  return m_Current.pressure;
  if (item == "hmid")   return m_Current.humidity;
  if (item == "dewp")   return m_Current.dewPoint;
  if (item == "uv.i")   return m_Current.uvIndex;
  if (item == "uv.t")   return m_Current.uvText;
  if (item == "wind.s") return m_Current.windSpeed;
  if (item == "wind.d") return m_Current.windDirectionDegree;
  if (item == "wind.t") return m_Current.windDirectionText;
  return QString();
}


QString WeatherReport::getUnit(QString item)
{
  if (item == "ut") return "C";
  if (item == "us") return "km/h";
  if (item == "up") return "hPa";
  if (item == "ud") return "km";
  if (item == "ur") return "mm";
  return QString();
}


QString WeatherReport::getForecast(unsigned int dayIndex, bool bNight, QString item)
{
  if (dayIndex >= static_cast<unsigned int>(m_DayCount))
  {
    return QString();
  }
  const DayReport& report = m_DayReports[dayIndex];
  const PartOfDay& part = bNight ? report.night : report.day;

  if (item == "dn")   return report.dayName;
  if (item == "dt")   return report.date;
  if (item == "hi")   return report.maxTemperature;
  if (item == "low")  return report.minTemperature;
  if (item == "sunr") return report.sunRise;
  if (item == "suns") return report.sunSet;
  if (item == "icon") return part.icon;
  if (item == "t")    return part.conditionText;
  if (item == "ppcp") return part.rainChance;
  return QString();
}


/******************************************************************************/
/* Rain radar (WMS)                                                           */
/******************************************************************************/

void WeatherReport::requestRadar()
{
  if (m_RadarWmsURL.isEmpty() || m_RadarLayer.isEmpty())
  {
    return;
  }

  if (m_RadarCapabilitiesURL.isEmpty())
  {
    buildRadarFrames(QList<QDateTime>());
    return;
  }

  QNetworkRequest request{QUrl(m_RadarCapabilitiesURL)};
  request.setHeader(QNetworkRequest::UserAgentHeader, "LCARSterm");
  QNetworkReply* pReply = m_pNetwork->get(request);
  connect(pReply, &QNetworkReply::finished, this, &WeatherReport::handleRadarCapabilitiesReply);
}


void WeatherReport::handleRadarCapabilitiesReply()
{
  QNetworkReply* pReply = qobject_cast<QNetworkReply*>(sender());
  if (!pReply)
  {
    return;
  }
  pReply->deleteLater();

  if (pReply->error() != QNetworkReply::NoError)
  {
    qWarning() << "WeatherReport: radar capabilities request failed:" << pReply->errorString();
    buildRadarFrames(QList<QDateTime>()); // fall back to calculated times
    return;
  }

  // Find the time dimension of the radar layer. The layer name may be given
  // with or without workspace prefix ("dwd:Niederschlagsradar").
  const QString wantedName = m_RadarLayer.section(':', -1);
  QString lastLayerName;
  QString extentOfLayer;
  QString firstExtent;

  QXmlStreamReader xml(pReply->readAll());
  while (!xml.atEnd())
  {
    xml.readNext();
    if (!xml.isStartElement())
    {
      continue;
    }
    if (xml.name() == QLatin1String("Name"))
    {
      lastLayerName = xml.readElementText().section(':', -1);
    }
    else if (((xml.name() == QLatin1String("Dimension")) || (xml.name() == QLatin1String("Extent")))
             && (xml.attributes().value("name").toString().toLower() == QLatin1String("time")))
    {
      const QString extent = xml.readElementText().trimmed();
      if (extent.isEmpty())
      {
        continue;
      }
      if (firstExtent.isEmpty())
      {
        firstExtent = extent;
      }
      if (lastLayerName == wantedName)
      {
        extentOfLayer = extent;
        break;
      }
    }
  }

  const QString extent = extentOfLayer.isEmpty() ? firstExtent : extentOfLayer;
  if (extent.isEmpty())
  {
    qWarning() << "WeatherReport: no time dimension found for radar layer" << m_RadarLayer;
  }
  buildRadarFrames(parseTimeDimension(extent));
}


QList<QDateTime> WeatherReport::parseTimeDimension(const QString& extent)
{
  // Formats: "t1,t2,t3" and/or "start/end/period", e.g.
  // "2026-12-11T18:00:00.000Z/2026-12-11T22:00:00.000Z/PT5M"
  QList<QDateTime> times;
  const QDateTime now = QDateTime::currentDateTimeUtc();
  const QDateTime lowerLimit = now.addDays(-1);
  const QDateTime upperLimit = now.addDays(1);

  auto parseTime = [](const QString& s) {
    QDateTime t = QDateTime::fromString(s.trimmed(), Qt::ISODateWithMs);
    if (!t.isValid())
    {
      t = QDateTime::fromString(s.trimmed(), Qt::ISODate);
    }
    return t.toUTC();
  };

  const QStringList items = extent.split(',', Qt::SkipEmptyParts);
  for (const QString& item : items)
  {
    const QStringList parts = item.split('/');
    if (parts.size() == 3)
    {
      const QDateTime start = parseTime(parts.at(0));
      const QDateTime end = parseTime(parts.at(1));
      const QRegularExpressionMatch m =
          QRegularExpression("^P(?:T(?:(\\d+)H)?(?:(\\d+)M)?(?:(\\d+)S)?)?$").match(parts.at(2).trimmed());
      const qint64 period = m.hasMatch()
          ? (m.captured(1).toLongLong() * 3600 + m.captured(2).toLongLong() * 60 + m.captured(3).toLongLong())
          : 0;
      if (!start.isValid() || !end.isValid() || (period <= 0))
      {
        continue;
      }
      // only expand the part around now (the extent may cover weeks)
      QDateTime t = start;
      if (t < lowerLimit)
      {
        const qint64 steps = start.secsTo(lowerLimit) / period;
        t = start.addSecs(steps * period);
      }
      for (; (t <= end) && (t <= upperLimit); t = t.addSecs(period))
      {
        times.append(t);
      }
    }
    else
    {
      const QDateTime t = parseTime(item);
      if (t.isValid() && (t >= lowerLimit) && (t <= upperLimit))
      {
        times.append(t);
      }
    }
  }

  std::sort(times.begin(), times.end());
  return times;
}


void WeatherReport::buildRadarFrames(const QList<QDateTime>& availableTimes)
{
  const QDateTime now = QDateTime::currentDateTimeUtc();

  // reference time: the latest analysis, i.e. the latest available time <= now
  QDateTime reference;
  for (const QDateTime& t : availableTimes)
  {
    if (t <= now)
    {
      reference = t;
    }
  }
  if (!reference.isValid())
  {
    // no time information: assume 5 minute steps with some processing delay
    const qint64 secs = now.toSecsSinceEpoch() - 10 * 60;
    reference = QDateTime::fromSecsSinceEpoch(secs - (secs % 300), QTimeZone::UTC);
  }

  m_RadarFrameURLs.clear();
  m_RadarFrameLabels.clear();
  m_RadarFrameIsForecast.clear();

  const int stepsBack = m_RadarPastMinutes / m_RadarStepMinutes;
  const int stepsAhead = m_RadarFutureMinutes / m_RadarStepMinutes;
  for (int k = -stepsBack; k <= stepsAhead; k++)
  {
    const QDateTime target = reference.addSecs(qint64(k) * m_RadarStepMinutes * 60);
    QDateTime frameTime = target;
    if (!availableTimes.isEmpty())
    {
      if (!availableTimes.contains(target))
      {
        continue; // not offered by the server (e.g. forecast range shorter than configured)
      }
    }
    m_RadarFrameURLs.append(radarGetMapURL(m_RadarLayer, QString(), frameTime));
    m_RadarFrameLabels.append(frameTime.toLocalTime().toString("HH:mm"));
    m_RadarFrameIsForecast.append(frameTime > reference);
  }

  updateRadarBaseImage();

  emit radarUpdated();
}


/******************************************************************************/
/* Radar base image (borders, rivers): downloaded once, then read from file   */
/******************************************************************************/

QString WeatherReport::radarBaseCacheFileName(void) const
{
  const QString key = radarGetMapURL(m_RadarBaseLayers, m_RadarBaseStyles, QDateTime())
                      + '|' + m_RadarBaseColors;
  const QString hash = QString::fromLatin1(
      QCryptographicHash::hash(key.toUtf8(), QCryptographicHash::Md5).toHex().left(12));
  return QFileInfo(m_IniFileName).absoluteDir().filePath("radar_base_" + hash + ".png");
}


void WeatherReport::updateRadarBaseImage(void)
{
  if (m_RadarBaseLayers.isEmpty() || !m_RadarBaseImageURL.isEmpty() || m_RadarBaseLoading)
  {
    return; // nothing to show, already there or download running
  }

  const QString fileName = radarBaseCacheFileName();
  if (QFile::exists(fileName))
  {
    m_RadarBaseImageURL = QUrl::fromLocalFile(fileName);
    return;
  }

  // download the layers one after the other; on failure the next radar
  // update tries again
  m_RadarBaseLoading = true;
  m_RadarBaseParts.clear();
  requestNextRadarBaseLayer();
}


void WeatherReport::requestNextRadarBaseLayer(void)
{
  const QStringList layers = m_RadarBaseLayers.split(',');
  const QStringList styles = m_RadarBaseStyles.split(',');
  const int index = m_RadarBaseParts.size();

  if (index >= layers.size())
  {
    finishRadarBaseImage();
    return;
  }

  const QString style = (index < styles.size()) ? styles.at(index).trimmed() : QString();
  QNetworkRequest request{QUrl(radarGetMapURL(layers.at(index).trimmed(), style, QDateTime()))};
  request.setHeader(QNetworkRequest::UserAgentHeader, "LCARSterm");
  QNetworkReply* pReply = m_pNetwork->get(request);

  connect(pReply, &QNetworkReply::finished, this, [this, pReply]()
  {
    pReply->deleteLater();
    QImage image;
    if (pReply->error() == QNetworkReply::NoError)
    {
      image.loadFromData(pReply->readAll());
    }
    if (image.isNull())
    {
      qWarning() << "WeatherReport: radar base layer download failed:" << pReply->errorString();
      m_RadarBaseLoading = false;
      m_RadarBaseParts.clear();
      return;
    }
    m_RadarBaseParts.append(image.convertToFormat(QImage::Format_ARGB32));
    requestNextRadarBaseLayer();
  });
}


void WeatherReport::finishRadarBaseImage(void)
{
  const QStringList colors = m_RadarBaseColors.split(',');

  QImage result(m_RadarImageWidth, m_RadarImageHeight, QImage::Format_ARGB32_Premultiplied);
  result.fill(Qt::transparent);
  QPainter painter(&result);

  for (int i = 0; i < m_RadarBaseParts.size(); ++i)
  {
    QImage& part = m_RadarBaseParts[i];
    const QColor color = (i < colors.size()) ? QColor::fromString(colors.at(i).trimmed()) : QColor();
    if (color.isValid())
    {
      // replace the color, keep the transparency of the lines
      const QRgb rgb = color.rgb();
      for (int y = 0; y < part.height(); ++y)
      {
        QRgb* line = reinterpret_cast<QRgb*>(part.scanLine(y));
        for (int x = 0; x < part.width(); ++x)
        {
          line[x] = (rgb & 0x00FFFFFF) | (line[x] & 0xFF000000);
        }
      }
    }
    painter.drawImage(result.rect(), part);
  }
  painter.end();

  m_RadarBaseLoading = false;
  m_RadarBaseParts.clear();

  const QString fileName = radarBaseCacheFileName();
  if (!result.save(fileName, "PNG"))
  {
    qWarning() << "WeatherReport: cannot write" << fileName;
    return;
  }

  // remove base images of earlier settings
  const QFileInfo info(fileName);
  const QStringList oldFiles = info.absoluteDir().entryList(QStringList() << "radar_base_*.png", QDir::Files);
  for (const QString& oldFile : oldFiles)
  {
    if (oldFile != info.fileName())
    {
      QFile::remove(info.absoluteDir().filePath(oldFile));
    }
  }

  m_RadarBaseImageURL = QUrl::fromLocalFile(fileName);
  emit radarUpdated();
}


QString WeatherReport::radarGetMapURL(const QString& layers, const QString& styles, const QDateTime& timeUtc) const
{
  // Choose the bounding box so that one pixel covers the same distance
  // horizontally and vertically around the configured location.
  const double kmPerDegree = 111.32;
  const double aspect = double(m_RadarImageWidth) / double(qMax(1, m_RadarImageHeight));
  const double dLat = m_RadarRadiusKm / kmPerDegree;
  const double dLon = (m_RadarRadiusKm * aspect) / (kmPerDegree * qCos(qDegreesToRadians(m_Latitude)));

  QUrl url(m_RadarWmsURL);
  QUrlQuery query;
  query.addQueryItem("SERVICE", "WMS");
  query.addQueryItem("VERSION", "1.1.1");
  query.addQueryItem("REQUEST", "GetMap");
  query.addQueryItem("LAYERS", layers);
  query.addQueryItem("STYLES", styles);
  query.addQueryItem("SRS", "EPSG:4326");
  query.addQueryItem("BBOX", QString("%1,%2,%3,%4")
                     .arg(m_Longitude - dLon, 0, 'f', 5)
                     .arg(m_Latitude - dLat, 0, 'f', 5)
                     .arg(m_Longitude + dLon, 0, 'f', 5)
                     .arg(m_Latitude + dLat, 0, 'f', 5));
  query.addQueryItem("WIDTH", QString::number(m_RadarImageWidth));
  query.addQueryItem("HEIGHT", QString::number(m_RadarImageHeight));
  query.addQueryItem("FORMAT", "image/png");
  query.addQueryItem("TRANSPARENT", "TRUE");
  if (timeUtc.isValid())
  {
    query.addQueryItem("TIME", timeUtc.toUTC().toString(Qt::ISODateWithMs));
  }
  url.setQuery(query);
  return url.toString(QUrl::FullyEncoded);
}



/******************************************************************************/
/* Helpers                                                                    */
/******************************************************************************/

QString WeatherReport::conditionText(int wmoCode)
{
  switch (wmoCode)
  {
    case 0:  return "Clear";
    case 1:  return "Mainly clear";
    case 2:  return "Partly cloudy";
    case 3:  return "Overcast";
    case 45: return "Fog";
    case 48: return "Rime fog";
    case 51: return "Light drizzle";
    case 53: return "Drizzle";
    case 55: return "Dense drizzle";
    case 56: return "Light freezing drizzle";
    case 57: return "Freezing drizzle";
    case 61: return "Light rain";
    case 63: return "Rain";
    case 65: return "Heavy rain";
    case 66: return "Light freezing rain";
    case 67: return "Freezing rain";
    case 71: return "Light snow";
    case 73: return "Snow";
    case 75: return "Heavy snow";
    case 77: return "Snow grains";
    case 80: return "Light showers";
    case 81: return "Showers";
    case 82: return "Heavy showers";
    case 85: return "Snow showers";
    case 86: return "Heavy snow showers";
    case 95: return "Thunderstorm";
    case 96: return "Thunderstorm with hail";
    case 97: return "Heavy thunderstorm";
    case 99: return "Thunderstorm with heavy hail";
    default: return "N/A";
  }
}


QString WeatherReport::iconName(int wmoCode, bool bIsDay)
{
  // names of the Meteocons icons in resources/weathericons/
  const QString dn = bIsDay ? "day" : "night";
  switch (wmoCode)
  {
    case 0:  return "clear-" + dn;
    case 1:  return "mostly-clear-" + dn;
    case 2:  return "partly-cloudy-" + dn;
    case 3:  return "overcast-" + dn;
    case 45:
    case 48: return "fog-" + dn;
    case 51:
    case 53:
    case 55: return "overcast-" + dn + "-drizzle";
    case 56:
    case 57:
    case 66:
    case 67: return "overcast-" + dn + "-sleet";
    case 61:
    case 63: return "overcast-" + dn + "-rain";
    case 65: return "extreme-" + dn + "-rain";
    case 71:
    case 73:
    case 77: return "overcast-" + dn + "-snow";
    case 75: return "extreme-" + dn + "-snow";
    case 80:
    case 81: return "partly-cloudy-" + dn + "-rain";
    case 82: return "extreme-" + dn + "-rain";
    case 85:
    case 86: return "partly-cloudy-" + dn + "-snow";
    case 95:
    case 97: return "thunderstorms-" + dn + "-rain";
    case 96:
    case 99: return "thunderstorms-" + dn + "-hail";
    default: return "not-available";
  }
}


QString WeatherReport::uvText(double uvIndex)
{
  if (uvIndex < 3.0)  return "Low";
  if (uvIndex < 6.0)  return "Moderate";
  if (uvIndex < 8.0)  return "High";
  if (uvIndex < 11.0) return "Very high";
  return "Extreme";
}


QString WeatherReport::compassDirection(double degree)
{
  static const char* const directions[16] = {
    "N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE",
    "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"
  };
  int index = qRound(degree / 22.5) % 16;
  if (index < 0)
  {
    index += 16;
  }
  return directions[index];
}


QString WeatherReport::roundedString(double value)
{
  return QString::number(qRound(value));
}
