#include <QPainter>
#include <QtConcurrent>
#include "imageextractor.h"
#include "LCARS_PreviewImage.h"
#include "CoverArtFetcher.h"

lcars_PreviewImage::lcars_PreviewImage(QQuickPaintedItem *parent) :
    QQuickPaintedItem(parent)
{
    m_source = "";
    m_pWatcher = new QFutureWatcher<QImage>(this);
    connect(m_pWatcher, &QFutureWatcher<QImage>::finished, this, [this]() {
        m_image = m_pWatcher->result();
        update();
        if (m_image.isNull() && !m_bLoadingCachedFile)
        {
            // no cover in or next to the file
            useOnlineCover();
        }
    });

    connect(CoverArtFetcher::instance(), &CoverArtFetcher::coverFinished, this,
            [this](const QString& key, const QString& filePath) {
        if ((key == m_coverKey) && !filePath.isEmpty() && m_image.isNull())
        {
            loadCachedFile(filePath);
        }
    });
}


QString lcars_PreviewImage::source() const
{
    return m_source;
}

void lcars_PreviewImage::setSource(const QString source)
{
    load(source, QString(), QString(), QString());
}

void lcars_PreviewImage::load(const QString& source, const QString& artist, const QString& album, const QString& title)
{
    const QString key = CoverArtFetcher::coverKey(artist, album, title);
    if ((source == m_source) && (key == m_coverKey))
    {
        return;
    }
    m_source   = source;
    m_artist   = artist;
    m_album    = album;
    m_title    = title;
    m_coverKey = key;

    // load in a worker thread; setFuture() drops the result of a load that
    // is still running for the previous source. Without a file (e.g. a
    // stream) the result is an empty image, then the online cover is used.
    m_bLoadingCachedFile = false;
    m_pWatcher->setFuture(QtConcurrent::run(&ImageExtractor::loadCoverImage, source, 600));
}

void lcars_PreviewImage::useOnlineCover()
{
    if (m_coverKey.isEmpty())
    {
        return;
    }
    const QString cached = CoverArtFetcher::instance()->cachedFile(m_coverKey);
    if (!cached.isEmpty())
    {
        loadCachedFile(cached);
    }
    else
    {
        // the default image stays until coverFinished()
        CoverArtFetcher::instance()->request(m_artist, m_album, m_title);
    }
}

void lcars_PreviewImage::loadCachedFile(const QString& filePath)
{
    m_bLoadingCachedFile = true;
    m_pWatcher->setFuture(QtConcurrent::run([filePath]() { return QImage(filePath); }));
}

void lcars_PreviewImage::paint(QPainter* painter)
{
    static const QImage defaultImage(":/resources/default.png");
    const QImage& image = m_image.isNull() ? defaultImage : m_image;

    painter->setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform, true);
    painter->drawImage(boundingRect(), image, image.rect());
}
