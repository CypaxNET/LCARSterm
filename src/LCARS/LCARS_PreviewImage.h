/*********************************************//*!@addtogroup file Files*//*@{*/
/*!
 *******************************************************************************
 *
 * @author        Cypax
 *
 * @brief         Class declaration header file of class lcars_PreviewImage.
 */
/************************************************************************//*@}*/

#ifndef LCARS_PREVIEWIMAGE_H
#define LCARS_PREVIEWIMAGE_H

/******************************************************************************/
/* Library includes                                                           */
/******************************************************************************/
#include <QObject>
#include <QImage>
#include <QFutureWatcher>
#include <QQuickPaintedItem>
#include <QtQml/qqmlregistration.h>

/******************************************************************************/
/* Own includes                                                               */
/******************************************************************************/

/******************************************************************************/
/* Constants (#define)                                                        */
/***************************************//*!@addtogroup define Constants*//*@{*/
/***** End of: define Constants *****************************************//*@}*/

/******************************************************************************/
/* Class                                                                      */
/******************************************//*!@addtogroup class Classes*//*@{*/
/**
* @brief Cover of a song: embedded picture of the MP3 file, cover.jpg or
* folder.jpg next to it, otherwise searched online (CoverArtFetcher) by
* artist and album or title, if load() was given them.
**/
class lcars_PreviewImage : public QQuickPaintedItem
{
  Q_OBJECT
  QML_NAMED_ELEMENT(LcarsPreviewImage)

/******************************************************************************/
/* Types (typedef)                                                            */
/******************************************//*!@addtogroup typedef Types*//*@{*/
public:

/***** End of: typedef Types ********************************************//*@}*/

/******************************************************************************/
/* Properties (Q_PROPERTY)                                                    */
/**********************************//*!@addtogroup Q_PROPERTY Properties*//*@{*/
  Q_PROPERTY(QString source      READ source      WRITE setSource)
/***** End of: Q_PROPERTY Properties ************************************//*@}*/

/******************************************************************************/
/* Constructors                                                               */
/******************************************************************************/
public:
  explicit lcars_PreviewImage(QQuickPaintedItem *parent = 0);

/******************************************************************************/
/* Destructor                                                                 */
/******************************************************************************/
public:

/******************************************************************************/
/* Operators                                                                  */
/******************************************************************************/
public:

/******************************************************************************/
/* Public function prototypes                                                 */
/******************************************************************************/
public:
  QString source() const;
  void setSource(const QString source);

  /**
   * @brief Show the cover of a song.
   * @param source Path of the song file (empty for a stream)
   * @param artist, album, title Used for the online search if the file has
   *        no cover; the title only if there is no album (e.g. radio)
   */
  Q_INVOKABLE void load(const QString& source, const QString& artist, const QString& album, const QString& title);

  void paint(QPainter * painter);

/******************************************************************************/
/* Protected function prototypes                                              */
/******************************************************************************/
protected:

/******************************************************************************/
/* Private function prototypes                                                */
/******************************************************************************/
private:
  void useOnlineCover();
  void loadCachedFile(const QString& filePath);

/******************************************************************************/
/* Signals                                                                    */
/******************************************************************************/
signals:

/******************************************************************************/
/* Public slots                                                               */
/******************************************************************************/
public slots:

/******************************************************************************/
/* Protected slots                                                            */
/******************************************************************************/
protected slots:

/******************************************************************************/
/* Private slots                                                              */
/******************************************************************************/
private slots:

/******************************************************************************/
/* Protected attributes                                                       */
/******************************************************************************/
protected:
    QString m_source;
    QImage  m_image;                        //!< cover image, loaded in a worker thread
    QFutureWatcher<QImage>* m_pWatcher;     //!< watches the loading of m_image
    QString m_artist;                       //!< search terms for the online cover
    QString m_album;
    QString m_title;
    QString m_coverKey;                     //!< CoverArtFetcher key of the current song
    bool    m_bLoadingCachedFile = false;   //!< m_pWatcher loads a cached cover (not the song file)

/******************************************************************************/
/* Private attributes                                                         */
/******************************************************************************/
private:

};

/***** End of: Classes **************************************************//*@}*/

#endif // LCARS_PREVIEWIMAGE_H
/**** Last line of source code                                             ****/
