/*!
 * @file   MpvPlayer.h
 * @brief  QML video player item based on libmpv.
 *
 * libmpv decodes the video (with hardware decoding if available) and draws
 * the frames into the framebuffer object of this item (mpv render API,
 * OpenGL). Sound is played by libmpv itself (on the Raspberry Pi directly via
 * ALSA, no sound server needed).
 *
 * Requires the OpenGL backend of Qt Quick (see main.cpp).
 *
 * Usage in QML (import LCARSterm):
 *   MpvPlayer { id: player; anchors.fill: parent }
 *   player.play("/mnt/movies/film.avi"); player.togglePause(); player.seek(-10)
 */
#ifndef MPVPLAYER_H
#define MPVPLAYER_H

#include <QQuickFramebufferObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

#include <memory>
#include <mutex>

#include <mpv/client.h>

class MpvPlayer;

/// Target of the update callback of the mpv render context. The callback is
/// called by a thread of mpv; the item may be deleted meanwhile, so the
/// pointer is protected by a mutex and reset by the destructor of the item.
struct MpvUpdateTarget
{
  std::mutex mutex;
  MpvPlayer* pItem = nullptr;
};

class MpvPlayer : public QQuickFramebufferObject
{
  Q_OBJECT
  QML_NAMED_ELEMENT(MpvPlayer)

  /// path of the file being played (empty if none); changes with the playlist
  Q_PROPERTY(QString source READ source NOTIFY sourceChanged)
  /// index of the file being played in the playlist (see playList())
  Q_PROPERTY(int playlistIndex READ playlistIndex NOTIFY playlistIndexChanged)
  /// a file is loaded (playing or paused)
  Q_PROPERTY(bool active READ active NOTIFY activeChanged)
  Q_PROPERTY(bool paused READ paused WRITE setPaused NOTIFY pausedChanged)
  /// playback position and duration in seconds
  Q_PROPERTY(double position READ position NOTIFY positionChanged)
  Q_PROPERTY(double duration READ duration NOTIFY durationChanged)
  /// volume 0..100
  Q_PROPERTY(int volume READ volume WRITE setVolume NOTIFY volumeChanged)
  /// hardware decoding mode (mpv option "hwdec", e.g. "auto-copy", "no")
  Q_PROPERTY(QString hwdec READ hwdec WRITE setHwdec NOTIFY hwdecChanged)
  /// audio output (mpv option "ao", e.g. "alsa"; empty: automatic)
  Q_PROPERTY(QString audioOutput READ audioOutput WRITE setAudioOutput NOTIFY audioOutputChanged)
  /// hardware decoder actually in use (empty: software decoding)
  Q_PROPERTY(QString hwdecCurrent READ hwdecCurrent NOTIFY hwdecCurrentChanged)
  /// number of frames dropped (for diagnosis)
  Q_PROPERTY(int droppedFrames READ droppedFrames NOTIFY droppedFramesChanged)

public:
  explicit MpvPlayer(QQuickItem* pParent = nullptr);
  ~MpvPlayer() override;

  Renderer* createRenderer() const override;

  /// plays a file, optionally from the given position in seconds
  Q_INVOKABLE void play(const QString& path, double startSeconds = 0.0);
  /// plays the files one after the other, beginning with the file at
  /// startIndex (optionally from the given position in seconds); the files
  /// before startIndex are not part of the playlist of mpv
  Q_INVOKABLE void playList(const QStringList& paths, int startIndex = 0, double startSeconds = 0.0);
  Q_INVOKABLE void stop();
  Q_INVOKABLE void togglePause();
  /// jumps relatively by the given number of seconds (negative: back)
  Q_INVOKABLE void seek(double seconds);
  /// jumps to the given position in seconds
  Q_INVOKABLE void seekTo(double seconds);

  QString source() const        { return m_Source; }
  int     playlistIndex() const { return m_PlaylistIndex; }
  bool    active() const        { return m_bActive; }
  bool    paused() const        { return m_bPaused; }
  double  position() const      { return m_Position; }
  double  duration() const      { return m_Duration; }
  int     volume() const        { return m_Volume; }
  QString hwdec() const         { return m_Hwdec; }
  QString audioOutput() const   { return m_AudioOutput; }
  QString hwdecCurrent() const  { return m_HwdecCurrent; }
  int     droppedFrames() const { return m_DroppedFrames; }

  void setPaused(bool paused);
  void setVolume(int volume);
  void setHwdec(const QString& hwdec);
  void setAudioOutput(const QString& audioOutput);

signals:
  void sourceChanged();
  void playlistIndexChanged();
  void activeChanged();
  void pausedChanged();
  void positionChanged();
  void durationChanged();
  void volumeChanged();
  void hwdecChanged();
  void audioOutputChanged();
  void hwdecCurrentChanged();
  void droppedFramesChanged();
  /// the file has been played to the end
  void endReached();
  /// the file could not be played
  void errorOccurred(const QString& message);

private slots:
  void processMpvEvents();

private:
  void command(const QList<QByteArray>& args);
  static void onMpvWakeup(void* pContext);

  mpv_handle* m_pMpv = nullptr;
  std::shared_ptr<MpvUpdateTarget> m_pUpdateTarget;

  QString m_Source;
  int     m_PlaylistIndex = -1;
  bool    m_bResetStart = false;  ///< the start position applies to the first file only
  bool    m_bActive = false;
  bool    m_bPaused = false;
  double  m_Position = 0.0;
  double  m_Duration = 0.0;
  int     m_Volume = 100;
  QString m_Hwdec = "auto-copy";
  QString m_AudioOutput;
  QString m_HwdecCurrent;
  int     m_DroppedFrames = 0;
};

#endif // MPVPLAYER_H
