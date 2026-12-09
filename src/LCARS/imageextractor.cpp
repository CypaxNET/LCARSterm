#include <QFile>
#include <QFileInfo>
#include <QStringDecoder>
#include "imageextractor.h"

ImageExtractor::ImageExtractor(QObject *parent) :
    QObject(parent)
{
}

// big endian integer from n bytes; syncsafe: only 7 bits per byte (ID3v2.4)
static quint32 readInt(const QByteArray& b, qsizetype pos, int n, bool syncsafe = false)
{
    quint32 v = 0;
    for (int i = 0; i < n; i++)
    {
        const quint8 byte = static_cast<quint8>(b.at(pos + i));
        v = syncsafe ? ((v << 7) | (byte & 0x7F)) : ((v << 8) | byte);
    }
    return v;
}

// remove ID3 "unsynchronisation": every 0xFF 0x00 becomes 0xFF
static QByteArray removeUnsync(const QByteArray& in)
{
    QByteArray out;
    out.reserve(in.size());
    for (qsizetype i = 0; i < in.size(); i++)
    {
        out.append(in.at(i));
        if ((static_cast<quint8>(in.at(i)) == 0xFF) && (i + 1 < in.size()) && (in.at(i + 1) == 0))
        {
            i++;
        }
    }
    return out;
}

// position after a 0-terminated string in the given text encoding
static qsizetype skipString(const QByteArray& b, qsizetype pos, qsizetype end, quint8 encoding)
{
    if ((encoding == 1) || (encoding == 2))
    {
        // UTF-16: terminated by two 0 bytes on an even position
        while (pos + 1 < end)
        {
            if ((b.at(pos) == 0) && (b.at(pos + 1) == 0))
            {
                return pos + 2;
            }
            pos += 2;
        }
        return -1;
    }
    while (pos < end)
    {
        if (b.at(pos) == 0)
        {
            return pos + 1;
        }
        pos++;
    }
    return -1;
}

// picture data of the first APIC/PIC frame in the ID3v2 tag of the file
static QByteArray embeddedPicture(const QString& filePath)
{
    QFile file(filePath);
    if (!file.open(QIODevice::ReadOnly))
    {
        return QByteArray();
    }
    const QByteArray header = file.read(10);
    if ((header.size() < 10) || !header.startsWith("ID3"))
    {
        return QByteArray();
    }
    const quint8 version = static_cast<quint8>(header.at(3));
    const quint8 flags = static_cast<quint8>(header.at(5));
    if ((version < 2) || (version > 4))
    {
        return QByteArray();
    }
    const quint32 tagSize = readInt(header, 6, 4, true);
    if (tagSize > 32 * 1024 * 1024)
    {
        return QByteArray(); // implausible
    }
    QByteArray tag = file.read(tagSize);   // only the tag, not the audio data
    file.close();

    if ((version < 4) && (flags & 0x80))
    {
        tag = removeUnsync(tag);           // ID3v2.2/2.3: whole tag unsynchronised
    }

    qsizetype pos = 0;
    if ((version >= 3) && (flags & 0x40) && (tag.size() >= 4))
    {
        // skip the extended header
        pos = (version == 4) ? readInt(tag, 0, 4, true) : (readInt(tag, 0, 4) + 4);
    }

    const int idLen = (version == 2) ? 3 : 4;
    const int hdrLen = (version == 2) ? 6 : 10;
    while (pos + hdrLen <= tag.size())
    {
        const QByteArray id = tag.mid(pos, idLen);
        if (id.at(0) == 0)
        {
            break;                         // padding
        }
        const quint32 size = (version == 2) ? readInt(tag, pos + 3, 3)
                                            : readInt(tag, pos + 4, 4, version == 4);
        const qsizetype body = pos + hdrLen;
        const qsizetype end = body + size;
        if ((size == 0) || (end > tag.size()))
        {
            break;
        }
        if ((id == "APIC") || (id == "PIC"))
        {
            const quint8 encoding = static_cast<quint8>(tag.at(body));
            qsizetype p = body + 1;
            if (version == 2)
            {
                p += 3;                    // image format, e.g. "JPG"
            }
            else
            {
                p = skipString(tag, p, end, 0);   // MIME type, always Latin-1
            }
            if (p < 0)
            {
                break;
            }
            p += 1;                        // picture type
            p = skipString(tag, p, end, encoding);   // description
            if ((p < 0) || (p >= end))
            {
                break;
            }
            return tag.mid(p, end - p);
        }
        pos = end;
    }
    return QByteArray();
}

QImage ImageExtractor::loadCoverImage(const QString& mp3FilePath, int maxSize)
{
    QImage image;
    if (mp3FilePath.isEmpty())
    {
        return image;
    }

    const QByteArray picture = embeddedPicture(mp3FilePath);
    if (!picture.isEmpty())
    {
        image.loadFromData(picture);
    }
    if (image.isNull())
    {
        const QString dir = QFileInfo(mp3FilePath).path();
        for (const char* name : {"cover.jpg", "folder.jpg"})
        {
            if (image.load(dir + "/" + name))
            {
                break;
            }
        }
    }
    if (!image.isNull() && (maxSize > 0) && ((image.width() > maxSize) || (image.height() > maxSize)))
    {
        image = image.scaled(maxSize, maxSize, Qt::KeepAspectRatio, Qt::SmoothTransformation);
    }
    return image;
}
