# Installing the LCARS terminal

This guide covers the installation on a **Raspberry Pi** (the intended target)
and, briefly, building on a desktop PC for development.

## 1. Requirements

**Hardware**

- Raspberry Pi 3 or newer (tested with the Raspberry Pi 3 Model B, 1 GB RAM)
- Display: the official touch display (DSI) or an HDMI monitor, ideally
  with a USB touch controller
- Sound: the built-in audio output, HDMI audio or a USB sound card
- Network: Ethernet or WLAN (weather, calendars, MPD server, network shares)

**Software**

- **Raspberry Pi OS Lite, Debian 13 "trixie"** (without desktop). The
  application runs directly on the display via `eglfs`, no desktop is needed.
- Qt 6.8 (part of trixie), libmpv, sox

Prepare the SD card with the [Raspberry Pi Imager](https://www.raspberrypi.com/software/):
choose *Raspberry Pi OS Lite*, and in the settings set the user name and
password, the WLAN, the time zone and the keyboard layout, and enable SSH.

## 2. Quick installation

Log in on the Raspberry Pi (e.g. via SSH) as the user the terminal shall run as:

```sh
sudo apt update && sudo apt install -y git
git clone https://github.com/CypaxNET/LCARSterm.git
cd LCARSterm
./install.sh
sudo reboot
```

After the reboot the terminal starts automatically. Then edit the
configuration files (section 4) and restart it:

```sh
sudo systemctl restart lcarsterm
```

### Options of install.sh

| Option             | Meaning                                                                                |
| ------------------ | -------------------------------------------------------------------------------------- |
| *(none)*           | install packages, build, install the configuration templates and the autostart service |
| `--update`         | only update: `git pull`, build, restart the service                                    |
| `--with-mpd`       | also install the Music Player Daemon on this computer (see section 7)                  |
| `--with-bluetooth` | make this computer a Bluetooth speaker (see section 7)                                 |
| `--resolution WxH` | fix the HDMI resolution, e.g. `1280x720` (see section 6)                               |
| `--no-service`     | do not install the autostart service                                                   |
| `--jobs N`         | parallel build jobs (default 2; each needs about 600 MB of memory incl. swap)          |
| `--force`          | continue on other systems than Debian 13 "trixie"                                      |

The script can be run again at any time. It never overwrites existing
configuration files.

## 3. What install.sh does

You can do these steps by hand as well:

1. **Packages**
   
   ```sh
   sudo apt-get install build-essential cmake git pkg-config \
       qt6-base-dev qt6-base-dev-tools \
       qt6-declarative-dev qt6-declarative-dev-tools \
       qt6-multimedia-dev qt6-scxml-dev libmpv-dev \
       qt6-qpa-plugins qml6-module-qtqml qml6-module-qtqml-workerscript \
       qml6-module-qtquick qml6-module-qtquick-window \
       qml6-module-qtquick-controls qml6-module-qtquick-templates \
       sox cifs-utils
   ```

2. **Groups:** the user is added to `video`, `render`, `input` and `audio`
   (display, touch, sound).

   **Shutdown:** the button "SELF DESTRUCT" of the menu runs `sudo shutdown -h now`. Newer
   images do not allow `sudo` without password, so only the shutdown is
   allowed without password:

   ```sh
   echo "$USER ALL=(root) NOPASSWD: /usr/sbin/shutdown" | sudo tee /etc/sudoers.d/020_lcarsterm-shutdown
   sudo chmod 440 /etc/sudoers.d/020_lcarsterm-shutdown
   sudo visudo -c
   ```

3. **Build**
   
   ```sh
   cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
   cmake --build build -j2
   ```

4. **Configuration:** the templates `config/*.ini.example` are copied to
   `build/*.ini`, if these do not exist yet.

5. **Boot settings** (`/boot/firmware/cmdline.txt`): `consoleblank=0`, so the
   text console does not blank the screen; optionally the HDMI resolution.

6. **Autostart:** the systemd service `/etc/systemd/system/lcarsterm.service`.
   The script fills in the user who runs it and the path of the repository;
   the example shows the user `pi` with the repository in `/home/pi/LCARSterm`:
   
   ```ini
   [Unit]
   Description=LCARS terminal
   After=network-online.target sound.target
   Wants=network-online.target
   
   [Service]
   User=pi
   WorkingDirectory=/home/pi/LCARSterm/build
   Environment=QT_QPA_PLATFORM=eglfs
   Environment=QT_QPA_EGLFS_HIDECURSOR=1
   Environment=MALLOC_ARENA_MAX=2
   ExecStart=/home/pi/LCARSterm/build/LCARS_terminal
   Restart=on-failure
   RestartSec=5
   
   [Install]
   WantedBy=multi-user.target
   ```

## 4. Configuration

The configuration files are in the directory of the executable (`build/`).
Templates with comments are in `config/`. Files marked *auto* are created by
the application itself.

| File                 | Content                                                                             |
| -------------------- | ----------------------------------------------------------------------------------- |
| `LCARS_terminal.ini` | general settings: full screen, shutdown command, optional LCARS colors              |
| `mpdclient.ini`      | MPD server (host, port), its music directory for the covers, online cover search    |
| `calendar.ini`       | calendars: CalDAV servers (e.g. Nextcloud) and iCalendar files                      |
| `calendar.key`       | *automatically generated* key for the encrypted calendar passwords, keep it private |
| `weather.ini`        | location of the weather forecast (Open-Meteo) and the radar (DWD, Germany only)     |
| `sound.ini`          | how the sounds are played and the volume of the touch button sounds                 |
| `movies.ini`         | movie folder, hardware decoding, audio output and volume of the video player        |
| `timers.ini`         | *auto* running kitchen timers, kept over a restart                                  |
| `bluetooth.ini`      | *auto* Bluetooth on or off (page BLUETOOTH)                                         |

The `*.ini` and `*.key` files are excluded from Git (`.gitignore`): they hold
passwords and the location.

The application may rewrite some files (e.g. the volume); comments in them
are lost then.

## 5. Network shares (music, movies)

Mount shares via `/etc/fstab`. Keep the credentials in a separate file that
only root can read:

```sh
sudo tee /root/.smbcredentials >/dev/null <<'CRED'
username=USER
password=SECRET
CRED
sudo chmod 600 /root/.smbcredentials
sudo mkdir -p /mnt/movies
```

Line in `/etc/fstab` (one line; `uid` is the user of the terminal, replace
`pi` with your user name):

```
//SERVER/share/movies  /mnt/movies  cifs  credentials=/root/.smbcredentials,vers=2.1,uid=pi,gid=audio,iocharset=utf8,ro,_netdev,nofail,x-systemd.automount  0  0
```

Activate it with `sudo systemctl daemon-reload` and check with `ls /mnt/movies`.
For the music of a local MPD use `/var/lib/mpd/music` as mount point and
`uid=mpd`.

## 6. Display and touch

- **Graphics driver:** `/boot/firmware/config.txt` needs
  `dtoverlay=vc4-kms-v3d` (the default of trixie). 
- **Resolution:** with an HDMI monitor the resolution is taken from the
  monitor. On large monitors (e.g. 1920x1080) a Raspberry Pi 3 has a lot to
  draw; a lower output resolution makes the GUI smoother:
  `./install.sh --resolution 1280x720` (the monitor scales it up).
- **Touch:** USB touch controllers (HID) and the official display work
  without calibration. If the touch points are rotated or mirrored, set e.g.
  `Environment=QT_QPA_EVDEV_TOUCHSCREEN_PARAMETERS=rotate=180` in the service
  (also `invertx`, `inverty`, `swapxy`).

## 7. Sound

- **Key sounds:** Raspberry Pi OS Lite has no sound server, so the sounds are
  played by `play` of sox (`sound.ini`, see the template).

- **Movies:** `AudioOutput=alsa` in `movies.ini`.

- **USB sound card as default:** find the name of the card with
  `cat /proc/asound/cards` (the name in brackets, e.g. `U0x41e0x30d3` for a
  Sound Blaster Play!) and make it the default ALSA device. `dmix` lets MPD and
  the key sounds play at the same time:
  
  ```sh
  sudo tee /etc/asound.conf >/dev/null <<'ALSA'
  pcm.!default {
      type plug
      slave.pcm "dmix:CARD=U0x41e0x30d3"
  }
  ctl.!default {
      type hw
      card "U0x41e0x30d3"
  }
  ALSA
  ```
  
  The card is chosen by its name, because its number can change after a
  reboot. Without the card plugged in there is no sound then.

- **MPD on this computer** (`--with-mpd`): set the music directory and the
  audio output in `/etc/mpd.conf`, e.g.
  
  ```
  music_directory "/var/lib/mpd/music"
  audio_output {
      type   "alsa"
      name   "USB sound card"
      device "default"
  }
  ```
  
  then `sudo systemctl restart mpd`, and `Host=localhost` in `mpdclient.ini`.
  install.sh enables the MPD service; without the script:
  `sudo systemctl enable --now mpd`.

### Bluetooth speaker

With `--with-bluetooth`, phones and tablets can play their music on the
terminal (page BLUETOOTH under ENTERTAINMENT). The script installs BlueZ and
BlueALSA (`bluez`, `bluez-alsa-utils`), unblocks Bluetooth (`rfkill`),
enables the services `bluetooth`, `bluealsa` and `bluealsa-aplay` and adds
the user to the group `bluetooth`. The audio is played on the default ALSA
device, together with MPD and the touch sounds (see "USB sound card as
default" above).

On the page:

- **02 BLUETOOTH** switches Bluetooth on and off (kept in `bluetooth.ini`;
  off by default).
- **03 PAIR NEW DEVICE** makes the terminal visible for 2 minutes. A pairing
  shows the six digit code, accept it if the device shows the same code. Only
  then the device is trusted; pairings outside these 2 minutes are rejected.
- A paired device that is not trusted (e.g. paired with `bluetoothctl`) has to
  be accepted once when it connects.
- The paired devices are listed below, select one to remove it.
- MPD pauses when a device starts to play.

The name the devices see is the host name. Without the script:

```sh
sudo apt install bluez bluez-alsa-utils
sudo rfkill unblock bluetooth
sudo usermod -aG bluetooth $USER    # then log in again / reboot
```

On a Raspberry Pi 3, WLAN and Bluetooth share one radio: with a lot of WLAN
traffic the Bluetooth audio may stutter; a network cable helps.

## 8. Updating

```sh
cd ~/LCARSterm
./install.sh --update
```

## 9. Troubleshooting

| Problem                                    | Remedy                                                                                          |
| ------------------------------------------ | ----------------------------------------------------------------------------------------------- |
| Logs                                       | `journalctl -u lcarsterm -f`                                                                    |
| `qt.qpa.xcb: could not connect to display` | `QT_QPA_PLATFORM=eglfs` is missing (the service sets it; when starting by hand put it in front) |
| Black screen, eglfs errors                 | `dtoverlay=vc4-kms-v3d` in `config.txt`, user in the groups `video` and `render`, reboot        |
| No touch                                   | user in the group `input`; `cat /proc/bus/input/devices` shows the controller                   |
| No key sounds                              | `sox` installed? `play /usr/share/sounds/alsa/Front_Center.wav` (package `alsa-utils`)          |
| No movie sound                             | `AudioOutput=alsa` in `movies.ini`, default ALSA card (section 7)                               |
| App closes on SELF DESTRUCT, the Pi keeps running | log shows "a password is required": sudoers rule for `shutdown` missing (section 3)        |
| Build aborts (out of memory)               | `./install.sh --jobs 1` or more swap                                                            |
| Start manually for testing                 | `sudo systemctl stop lcarsterm`, then in `build/`: `QT_QPA_PLATFORM=eglfs ./LCARS_terminal`     |

## 10. Development on a PC

The application also runs on Windows and desktop Linux (in a window).

- **Windows:** Qt 6.8 with MinGW (Qt Online Installer, components *Qt
  Multimedia*, *Qt State Machine*), Qt Creator or CMake. libmpv: the
  development package `mpv-dev-x86_64-*.7z` (not `-v3-`) from the
  shinchiro/mpv-winbuild-cmake releases, unpacked to `C:/libs/mpv` (or
  `cmake -DMPV_DIR=<path>`). The build copies `libmpv-2.dll` next to the
  executable.
- **Linux:** the packages of section 3, then build as there; start without
  `QT_QPA_PLATFORM`.
- Option `-swogl` (Windows): software OpenGL for graphic problems.
