/**
 * @file   WeatherReport.h
 * @author Cypax
 *
 * @brief  Weather data for the weather page.
 *
 * Current conditions and the daily forecast come from Open-Meteo
 * (https://open-meteo.com, data licensed under CC BY 4.0). The rain radar is
 * a sequence of images from a WMS server with a time dimension, by default the
 * precipitation radar of the Deutscher Wetterdienst (maps.dwd.de, CC BY 4.0),
 * which includes a forecast for the next two hours.
 *
 * The interface towards QML (getCurrentCondition(), getForecast(), getUnit())
 * keeps the item keys of the former weather.com based implementation, so the
 * weather page needs only few changes.
 *
 * Configuration (weather.ini, group [Weather]):
 *  - Latitude, Longitude    location (decimal degrees)
 *  - LocationName           name shown on the weather page
 *  - ForecastDays           number of forecast days (1..16, default 10)
 *  - RadarWmsURL            WMS endpoint for the radar images
 *  - RadarLayer             WMS layer with a time dimension
 *  - RadarBaseLayers        WMS layers drawn below the radar (borders)
 *  - RadarBaseStyles        WMS styles of the base layers (comma separated,
 *                           empty for the server's default styles)
 *  - RadarBaseColors        color per base layer (comma separated, e.g. "#4D6E99,");
 *                           empty keeps the colors of the server
 *  The base layers are downloaded once and stored as radar_base_<key>.png next
 *  to the ini file. The key changes with location, size, layers and colors.
 *  - RadarCapabilitiesURL   GetCapabilities URL to look up the available times
 *  - RadarAttribution       source shown below the radar images
 *  - RadarRadiusKm          shown area: distance from the center to top/bottom
 *  - RadarImageWidth/Height size of the requested images in pixels
 *  - RadarPastMinutes, RadarFutureMinutes, RadarStepMinutes  animation range
 *  - RadarFrameIntervalMs   animation: time per radar image in milliseconds
 *  - RadarHoldIntervalMs    animation: pause on the newest image in milliseconds
 */

#ifndef WEATHERREPORT_H
#define WEATHERREPORT_H

#include <QObject>
#include <QUrl>
#include <QDate>
#include <QDateTime>
#include <QStringList>
#include <QVariantList>
#include <QImage>
#include <QList>

class QNetworkAccessManager;
class QNetworkReply;

#define WR_MAX_DAYS 16

class WeatherReport : public QObject
{
  Q_OBJECT

  Q_PROPERTY(QUrl         radarBaseImageURL    READ getRadarBaseImageURL    NOTIFY radarUpdated)
  Q_PROPERTY(QStringList  radarFrameURLs       READ getRadarFrameURLs       NOTIFY radarUpdated)
  Q_PROPERTY(QStringList  radarFrameLabels     READ getRadarFrameLabels     NOTIFY radarUpdated)
  Q_PROPERTY(QVariantList radarFrameIsForecast READ getRadarFrameIsForecast NOTIFY radarUpdated)
  Q_PROPERTY(QString      radarAttribution     READ getRadarAttribution     CONSTANT)
  Q_PROPERTY(int          radarFrameIntervalMs READ getRadarFrameIntervalMs CONSTANT)
  Q_PROPERTY(int          radarHoldIntervalMs  READ getRadarHoldIntervalMs  CONSTANT)
  Q_PROPERTY(QString      weatherAttribution   READ getWeatherAttribution   CONSTANT)

public:
  explicit WeatherReport(QString iniFileName, QObject *parent = nullptr);
  ~WeatherReport();

  QUrl getRadarBaseImageURL(void) const { return m_RadarBaseImageURL; }
  int getRadarFrameIntervalMs(void) const { return m_RadarFrameIntervalMs; }
  int getRadarHoldIntervalMs(void) const { return m_RadarHoldIntervalMs; }
  QStringList getRadarFrameURLs(void) const { return m_RadarFrameURLs; }
  QStringList getRadarFrameLabels(void) const { return m_RadarFrameLabels; }
  QVariantList getRadarFrameIsForecast(void) const { return m_RadarFrameIsForecast; }
  QString getRadarAttribution(void) const { return m_RadarAttribution; }
  QString getWeatherAttribution(void) const { return QStringLiteral("Open-Meteo.com"); }

signals:
  void weatherUpdated();
  void weatherFailed();
  void radarUpdated();

public slots:
  /**
   * @brief Requests new weather data and new radar images.
   */
  void updateReport();

  QString getApplicationPath();

  /**
   * @brief Current conditions. Items: "tmp", "flik", "t" (text), "icon",
   *        "lsup" (last update), "obst" (location), "bar.r", "hmid", "dewp",
   *        "uv.i", "uv.t", "wind.s", "wind.d", "wind.t"
   */
  QString getCurrentCondition(QString item);

  /**
   * @brief Units. Items: "ut" (temperature), "us" (speed), "up" (pressure),
   *        "ud" (distance), "ur" (rain)
   */
  QString getUnit(QString item);

  /**
   * @brief Daily forecast. Items: "dn" (day name), "dt" (date), "hi", "low",
   *        "sunr", "suns", and for day or night: "icon", "t" (text), "ppcp"
   *        (chance of precipitation in percent)
   */
  QString getForecast(unsigned int dayIndex, bool bNight, QString item);

private slots:
  void handleForecastReply();
  void handleRadarCapabilitiesReply();

private:
  struct PartOfDay {
    QString icon;
    QString conditionText;
    QString rainChance;
  };

  struct DayReport {
    QString dayName;
    QString date;
    QString maxTemperature;
    QString minTemperature;
    QString sunRise;
    QString sunSet;
    PartOfDay day;
    PartOfDay night;
  };

  struct CurrentCondition {
    QString lastUpdated;
    QString temperature;
    QString feelsLikeTemperature;
    QString conditionText;
    QString icon;
    QString windSpeed;
    QString windDirectionDegree;
    QString windDirectionText;
    QString pressure;
    QString humidity;
    QString dewPoint;
    QString uvIndex;
    QString uvText;
  };

  void loadSettings();
  void requestForecast();
  void requestRadar();
  void buildRadarFrames(const QList<QDateTime>& availableTimes);
  QString radarGetMapURL(const QString& layers, const QString& styles, const QDateTime& timeUtc) const;
  QString radarBaseCacheFileName(void) const;
  void updateRadarBaseImage(void);
  void requestNextRadarBaseLayer(void);
  void finishRadarBaseImage(void);

  static QList<QDateTime> parseTimeDimension(const QString& extent);
  static QString conditionText(int wmoCode);
  static QString iconName(int wmoCode, bool bIsDay);
  static QString uvText(double uvIndex);
  static QString compassDirection(double degree);
  static QString roundedString(double value);

  QNetworkAccessManager* m_pNetwork;
  QString m_IniFileName;

  // settings
  double  m_Latitude;
  double  m_Longitude;
  QString m_LocationName;
  int     m_ForecastDays;
  QString m_ForecastBaseURL;
  QString m_RadarWmsURL;
  QString m_RadarLayer;
  QString m_RadarBaseLayers;
  QString m_RadarBaseStyles;
  QString m_RadarBaseColors;
  QString m_RadarCapabilitiesURL;
  QString m_RadarAttribution;
  double  m_RadarRadiusKm;
  int     m_RadarImageWidth;
  int     m_RadarImageHeight;
  int     m_RadarPastMinutes;
  int     m_RadarFutureMinutes;
  int     m_RadarStepMinutes;
  int     m_RadarFrameIntervalMs;
  int     m_RadarHoldIntervalMs;

  // data
  CurrentCondition m_Current;
  DayReport m_DayReports[WR_MAX_DAYS];
  int m_DayCount;

  QUrl         m_RadarBaseImageURL;
  bool         m_RadarBaseLoading;
  QList<QImage> m_RadarBaseParts;
  QStringList  m_RadarFrameURLs;
  QStringList  m_RadarFrameLabels;
  QVariantList m_RadarFrameIsForecast;
};

#endif // WEATHERREPORT_H
