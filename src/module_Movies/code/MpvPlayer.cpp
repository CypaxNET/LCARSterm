/*!
 * @file   MpvPlayer.cpp
 * @brief  QML video player item based on libmpv, see MpvPlayer.h.
 */
#include "MpvPlayer.h"

#include <QByteArray>
#include <QDebug>
#include <QMetaObject>
#include <QOpenGLContext>
#include <QOpenGLFramebufferObject>
#include <QQuickOpenGLUtils>
#include <QtMath>

#include <mpv/render_gl.h>

#ifdef __GLIBC__
#include <malloc.h>
#endif

namespace
{
  // Returns memory that has been freed to the system. glibc keeps freed
  // memory in its heaps; the decoders of mpv allocate large frame buffers
  // (different for every movie), so the memory of the application would only
  // grow over many movies.
  void releaseFreedMemory()
  {
#ifdef __GLIBC__
    malloc_trim(0);
#endif
  }

  // IDs of the observed mpv properties
  enum E_Property : uint64_t
  {
    E_PROP_PAUSE = 1,
    E_PROP_TIME_POS,
    E_PROP_DURATION,
    E_PROP_VOLUME,
    E_PROP_IDLE,
    E_PROP_HWDEC_CURRENT,
    E_PROP_FRAME_DROPS,
    E_PROP_PATH,
    E_PROP_PLAYLIST_POS
  };

  /// Renders the frames of mpv into the framebuffer object of the item.
  /// Lives in the render thread of Qt Quick.
  class MpvRenderer : public QQuickFramebufferObject::Renderer
  {
  public:
    MpvRenderer(mpv_handle* pClient, std::shared_ptr<MpvUpdateTarget> pUpdateTarget)
      : m_pClient(pClient), m_pUpdateTarget(std::move(pUpdateTarget))
    {
    }

    ~MpvRenderer() override
    {
      if (nullptr != m_pRenderContext)
      {
        mpv_render_context_set_update_callback(m_pRenderContext, nullptr, nullptr);
        mpv_render_context_free(m_pRenderContext);
      }
      // own client handle of the mpv core: the core ends when the last
      // handle (this one or the one of the item) is destroyed
      mpv_destroy(m_pClient);
    }

    QOpenGLFramebufferObject* createFramebufferObject(const QSize& size) override
    {
      if ((nullptr == m_pRenderContext) && (nullptr != m_pClient))
      {
        mpv_opengl_init_params glInitParams{&MpvRenderer::getProcAddress, nullptr};
        mpv_render_param params[] = {
          {MPV_RENDER_PARAM_API_TYPE, const_cast<char*>(MPV_RENDER_API_TYPE_OPENGL)},
          {MPV_RENDER_PARAM_OPENGL_INIT_PARAMS, &glInitParams},
          {MPV_RENDER_PARAM_INVALID, nullptr}
        };
        const int result = mpv_render_context_create(&m_pRenderContext, m_pClient, params);
        if (result < 0)
        {
          qWarning() << "mpv: cannot create the OpenGL render context:" << mpv_error_string(result);
          m_pRenderContext = nullptr;
        }
        else
        {
          mpv_render_context_set_update_callback(m_pRenderContext, &MpvRenderer::onUpdate, m_pUpdateTarget.get());
        }
      }
      return new QOpenGLFramebufferObject(size);
    }

    void render() override
    {
      if (nullptr == m_pRenderContext)
      {
        return;
      }
      QOpenGLFramebufferObject* pFbo = framebufferObject();
      mpv_opengl_fbo mpvFbo{static_cast<int>(pFbo->handle()), pFbo->width(), pFbo->height(), 0};
      int flipY = 0;
      mpv_render_param params[] = {
        {MPV_RENDER_PARAM_OPENGL_FBO, &mpvFbo},
        {MPV_RENDER_PARAM_FLIP_Y, &flipY},
        {MPV_RENDER_PARAM_INVALID, nullptr}
      };
      mpv_render_context_render(m_pRenderContext, params);
      // mpv changes the OpenGL state, Qt Quick expects its own
      QQuickOpenGLUtils::resetOpenGLState();
    }

  private:
    static void* getProcAddress(void* pContext, const char* name)
    {
      Q_UNUSED(pContext)
      QOpenGLContext* pGlContext = QOpenGLContext::currentContext();
      if (nullptr == pGlContext)
      {
        return nullptr;
      }
      return reinterpret_cast<void*>(pGlContext->getProcAddress(QByteArray(name)));
    }

    // called by a thread of mpv when a new frame is to be drawn
    static void onUpdate(void* pContext)
    {
      MpvUpdateTarget* pTarget = static_cast<MpvUpdateTarget*>(pContext);
      std::lock_guard<std::mutex> lock(pTarget->mutex);
      if (nullptr != pTarget->pItem)
      {
        QMetaObject::invokeMethod(pTarget->pItem, "update", Qt::QueuedConnection);
      }
    }

    mpv_handle*                      m_pClient = nullptr;
    mpv_render_context*              m_pRenderContext = nullptr;
    std::shared_ptr<MpvUpdateTarget> m_pUpdateTarget;
  };
}


MpvPlayer::MpvPlayer(QQuickItem* pParent)
  : QQuickFramebufferObject(pParent),
    m_pUpdateTarget(std::make_shared<MpvUpdateTarget>())
{
  m_pUpdateTarget->pItem = this;

  // mpv requires the C locale for numbers (set in main.cpp)
  m_pMpv = mpv_create();
  if (nullptr == m_pMpv)
  {
    qWarning() << "mpv: cannot create the player";
    return;
  }

  mpv_set_option_string(m_pMpv, "vo", "libmpv");
  mpv_set_option_string(m_pMpv, "hwdec", m_Hwdec.toUtf8().constData());
  // by default mpv decodes only some codecs in hardware (e.g. not MPEG-4
  // Part 2 = DivX/XviD, which the Raspberry Pi can decode in hardware)
  mpv_set_option_string(m_pMpv, "hwdec-codecs", "all");
  mpv_set_option_string(m_pMpv, "idle", "yes");
  mpv_set_option_string(m_pMpv, "keep-open", "no");
  mpv_set_option_string(m_pMpv, "input-default-bindings", "no");
  mpv_set_option_string(m_pMpv, "ytdl", "no");
  mpv_set_option_string(m_pMpv, "sub-auto", "no");
  // Read-ahead cache: mpv treats files on network shares (CIFS) like network
  // streams and by default buffers up to 150 MiB ahead and 50 MiB back. Too
  // much for the 1 GB of a Raspberry Pi 3; a few MiB are enough for movies.
  mpv_set_option_string(m_pMpv, "demuxer-max-bytes", "32MiB");
  mpv_set_option_string(m_pMpv, "demuxer-max-back-bytes", "8MiB");
  mpv_set_option_string(m_pMpv, "volume", QByteArray::number(m_Volume).constData());
  mpv_request_log_messages(m_pMpv, "warn");

  const int result = mpv_initialize(m_pMpv);
  if (result < 0)
  {
    qWarning() << "mpv: cannot initialize the player:" << mpv_error_string(result);
    mpv_destroy(m_pMpv);
    m_pMpv = nullptr;
    return;
  }

  mpv_observe_property(m_pMpv, E_PROP_PAUSE,         "pause",            MPV_FORMAT_FLAG);
  mpv_observe_property(m_pMpv, E_PROP_TIME_POS,      "time-pos",         MPV_FORMAT_DOUBLE);
  mpv_observe_property(m_pMpv, E_PROP_DURATION,      "duration",         MPV_FORMAT_DOUBLE);
  mpv_observe_property(m_pMpv, E_PROP_VOLUME,        "volume",           MPV_FORMAT_DOUBLE);
  mpv_observe_property(m_pMpv, E_PROP_IDLE,          "idle-active",      MPV_FORMAT_FLAG);
  mpv_observe_property(m_pMpv, E_PROP_HWDEC_CURRENT, "hwdec-current",    MPV_FORMAT_STRING);
  mpv_observe_property(m_pMpv, E_PROP_FRAME_DROPS,   "frame-drop-count", MPV_FORMAT_INT64);
  mpv_observe_property(m_pMpv, E_PROP_PATH,          "path",             MPV_FORMAT_STRING);
  mpv_observe_property(m_pMpv, E_PROP_PLAYLIST_POS,  "playlist-pos",     MPV_FORMAT_INT64);

  mpv_set_wakeup_callback(m_pMpv, &MpvPlayer::onMpvWakeup, this);
}


MpvPlayer::~MpvPlayer()
{
  {
    std::lock_guard<std::mutex> lock(m_pUpdateTarget->mutex);
    m_pUpdateTarget->pItem = nullptr;
  }
  if (nullptr != m_pMpv)
  {
    mpv_set_wakeup_callback(m_pMpv, nullptr, nullptr);
    command({"stop"});
    // the renderer may still hold its own handle, then the core ends with it
    mpv_destroy(m_pMpv);
  }
}


QQuickFramebufferObject::Renderer* MpvPlayer::createRenderer() const
{
  // called in the render thread while the GUI thread is blocked
  mpv_handle* pClient = (nullptr != m_pMpv) ? mpv_create_client(m_pMpv, "renderer") : nullptr;
  return new MpvRenderer(pClient, m_pUpdateTarget);
}


void MpvPlayer::play(const QString& path, double startSeconds)
{
  playList(QStringList{path}, 0, startSeconds);
}


void MpvPlayer::playList(const QStringList& paths, int startIndex, double startSeconds)
{
  if (nullptr == m_pMpv)
  {
    emit errorOccurred("mpv not available");
    return;
  }
  if ((startIndex < 0) || (startIndex >= paths.size()))
  {
    emit errorOccurred("empty playlist");
    return;
  }
  if (m_Source != paths.at(startIndex))
  {
    m_Source = paths.at(startIndex);
    emit sourceChanged();
  }
  mpv_set_property_string(m_pMpv, "pause", "no");
  // start position of the first file ("none": from the beginning); it is
  // reset when the first file is loaded, the other files start at the beginning
  const QByteArray start = (startSeconds > 0.0) ? QByteArray::number(startSeconds, 'f', 1) : QByteArray("none");
  mpv_set_property_string(m_pMpv, "start", start.constData());
  m_bResetStart = (startSeconds > 0.0);
  command({"loadfile", paths.at(startIndex).toUtf8(), "replace"});
  for (int i = startIndex + 1; i < paths.size(); i++)
  {
    command({"loadfile", paths.at(i).toUtf8(), "append"});
  }
}


void MpvPlayer::stop()
{
  command({"stop"});
}


void MpvPlayer::togglePause()
{
  command({"cycle", "pause"});
}


void MpvPlayer::seek(double seconds)
{
  command({"seek", QByteArray::number(seconds), "relative"});
}


void MpvPlayer::seekTo(double seconds)
{
  command({"seek", QByteArray::number(qMax(0.0, seconds)), "absolute"});
}


void MpvPlayer::setPaused(bool paused)
{
  if (nullptr != m_pMpv)
  {
    mpv_set_property_string(m_pMpv, "pause", paused ? "yes" : "no");
  }
}


void MpvPlayer::setVolume(int volume)
{
  volume = qBound(0, volume, 100);
  if (nullptr != m_pMpv)
  {
    double value = volume;
    mpv_set_property(m_pMpv, "volume", MPV_FORMAT_DOUBLE, &value);
  }
}


void MpvPlayer::setHwdec(const QString& hwdec)
{
  if (m_Hwdec == hwdec)
  {
    return;
  }
  m_Hwdec = hwdec;
  if (nullptr != m_pMpv)
  {
    mpv_set_property_string(m_pMpv, "hwdec", m_Hwdec.toUtf8().constData());
  }
  emit hwdecChanged();
}


void MpvPlayer::setAudioOutput(const QString& audioOutput)
{
  if (m_AudioOutput == audioOutput)
  {
    return;
  }
  m_AudioOutput = audioOutput;
  if (nullptr != m_pMpv)
  {
    // empty: mpv chooses the audio output itself
    mpv_set_property_string(m_pMpv, "ao", m_AudioOutput.isEmpty() ? "" : m_AudioOutput.toUtf8().constData());
  }
  emit audioOutputChanged();
}


void MpvPlayer::command(const QList<QByteArray>& args)
{
  if (nullptr == m_pMpv)
  {
    return;
  }
  QList<const char*> argv;
  for (const QByteArray& arg : args)
  {
    argv.append(arg.constData());
  }
  argv.append(nullptr);
  // asynchronously: the GUI thread does not wait for mpv
  mpv_command_async(m_pMpv, 0, argv.data());
}


void MpvPlayer::onMpvWakeup(void* pContext)
{
  // called by a thread of mpv: handle the events in the GUI thread
  QMetaObject::invokeMethod(static_cast<MpvPlayer*>(pContext), "processMpvEvents", Qt::QueuedConnection);
}


void MpvPlayer::processMpvEvents()
{
  while (nullptr != m_pMpv)
  {
    mpv_event* pEvent = mpv_wait_event(m_pMpv, 0);
    if (MPV_EVENT_NONE == pEvent->event_id)
    {
      break;
    }

    switch (pEvent->event_id)
    {
      case MPV_EVENT_PROPERTY_CHANGE:
      {
        const mpv_event_property* pProp = static_cast<mpv_event_property*>(pEvent->data);
        const bool available = (MPV_FORMAT_NONE != pProp->format) && (nullptr != pProp->data);
        switch (pEvent->reply_userdata)
        {
          case E_PROP_PAUSE:
          {
            const bool paused = available && (0 != *static_cast<int*>(pProp->data));
            if (paused != m_bPaused) { m_bPaused = paused; emit pausedChanged(); }
            break;
          }
          case E_PROP_TIME_POS:
          {
            const double position = available ? *static_cast<double*>(pProp->data) : 0.0;
            // signal only once per second (or on jumps), not for every frame
            const bool changed = (qFloor(position) != qFloor(m_Position));
            m_Position = position;
            if (changed) { emit positionChanged(); }
            break;
          }
          case E_PROP_DURATION:
          {
            const double duration = available ? *static_cast<double*>(pProp->data) : 0.0;
            if (duration != m_Duration) { m_Duration = duration; emit durationChanged(); }
            break;
          }
          case E_PROP_VOLUME:
          {
            if (available)
            {
              const int volume = qRound(*static_cast<double*>(pProp->data));
              if (volume != m_Volume) { m_Volume = volume; emit volumeChanged(); }
            }
            break;
          }
          case E_PROP_IDLE:
          {
            const bool active = !(available && (0 != *static_cast<int*>(pProp->data)));
            if (active != m_bActive) { m_bActive = active; emit activeChanged(); }
            if (!active && (0.0 != m_Position))
            {
              m_Position = 0.0;
              emit positionChanged();
            }
            break;
          }
          case E_PROP_HWDEC_CURRENT:
          {
            const QString hwdecCurrent = available ? QString::fromUtf8(*static_cast<char**>(pProp->data)) : QString();
            if (hwdecCurrent != m_HwdecCurrent) { m_HwdecCurrent = hwdecCurrent; emit hwdecCurrentChanged(); }
            break;
          }
          case E_PROP_PATH:
          {
            const QString path = available ? QString::fromUtf8(*static_cast<char**>(pProp->data)) : QString();
            if (!path.isEmpty() && (path != m_Source)) { m_Source = path; emit sourceChanged(); }
            break;
          }
          case E_PROP_PLAYLIST_POS:
          {
            const int index = available ? static_cast<int>(*static_cast<int64_t*>(pProp->data)) : -1;
            if (index != m_PlaylistIndex) { m_PlaylistIndex = index; emit playlistIndexChanged(); }
            break;
          }
          case E_PROP_FRAME_DROPS:
          {
            const int drops = available ? static_cast<int>(*static_cast<int64_t*>(pProp->data)) : 0;
            if (drops != m_DroppedFrames) { m_DroppedFrames = drops; emit droppedFramesChanged(); }
            break;
          }
          default:
            break;
        }
        break;
      }

      case MPV_EVENT_FILE_LOADED:
      {
        if (m_bResetStart)
        {
          m_bResetStart = false;
          mpv_set_property_string(m_pMpv, "start", "none");
        }
        break;
      }

      case MPV_EVENT_END_FILE:
      {
        releaseFreedMemory();
        const mpv_event_end_file* pEnd = static_cast<mpv_event_end_file*>(pEvent->data);
        if (MPV_END_FILE_REASON_EOF == pEnd->reason)
        {
          emit endReached();
        }
        else if (MPV_END_FILE_REASON_ERROR == pEnd->reason)
        {
          qWarning() << "mpv: cannot play" << m_Source << ":" << mpv_error_string(pEnd->error);
          emit errorOccurred(QString::fromUtf8(mpv_error_string(pEnd->error)));
        }
        break;
      }

      case MPV_EVENT_LOG_MESSAGE:
      {
        const mpv_event_log_message* pMsg = static_cast<mpv_event_log_message*>(pEvent->data);
        qWarning().noquote() << "mpv:" << pMsg->prefix << QString::fromUtf8(pMsg->text).trimmed();
        break;
      }

      default:
        break;
    }
  }
}
