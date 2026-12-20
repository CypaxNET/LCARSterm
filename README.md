# LCARS Terminal

Greetings, crew member, and welcome aboard the **LCARS Terminal!**

This is a touch screen application in the style of the LCARS computer interface
known from Star Trek, made for a **Raspberry Pi** running in your kitchen: music or movies while cooking and baking, timers for the cake in the oven, and a glance at the calendar and the weather. All without getting flour on your phone.

<p>
  <img src="docs/pictures/kitchen-pi.jpg" alt="LCARS Terminal in my kitchen" width="49%">
  <img src="docs/pictures/modern-lcars.jpg" alt="LCARS Terminal with 7-inch display" width="49%">
</p>

- [Installation guide](INSTALL.md)
- [The project's history on cypax.net](https://www.cypax.net/projects/kitchen_computer)

---

## Features

- **Music:** a client for the [Music Player Daemon (MPD)](https://www.musicpd.org/)
  with playlist, database browser, radio streams and album covers (missing
  covers are searched online, see below)
- **Kitchen timers:** up to three timers at once, with an alarm that cannot be
  missed and the next timer always visible on every page
- **Clock:** large time display with date and day of the week
- **Calendar:** month view and events of several calendars, from a CalDAV
  server (e.g. Nextcloud) or ICS files
- **Weather:** forecast for several days and a rain radar that shows any upcoming rain on its way to you, data by [Open-Meteo](https://open-meteo.com/)
- **Movies:** a video player for a folder or network share of movies, with options to play single files or whole folders in order or randomly
- **Bluetooth speaker:** the Pi plays music from a phone; new devices are
  paired only on request and with a confirmation on the screen, so the
  neighbours stay out of the kitchen
- **System status:** CPU temperature and load, memory, network traffic and the state of all subsystems, as any self-respecting engineering station should have

<p>
  <img src="docs/screenshots/menu.png" alt="Main menu" width="49%">
  <img src="docs/screenshots/status.png" alt="System status" width="49%">
</p>
<p>
  <img src="docs/screenshots/timer.png" alt="Kitchen timer" width="49%">
  <img src="docs/screenshots/clock.png" alt="Clock" width="49%">
</p>
<p>
  <img src="docs/screenshots/calendar.png" alt="Calendar" width="49%">
  <img src="docs/screenshots/mpd.png" alt="MPD client" width="49%">
</p>
<p>
  <img src="docs/screenshots/movies.jpg" alt="Movies" width="49%">
  <img src="docs/screenshots/weather.png" alt="Weather" width="49%">
</p>

## Hardware

The terminal is made for a Raspberry Pi with a touch screen:

- **Raspberry Pi 3 Model B** or newer with Raspberry Pi OS (Trixie, 64 bit),
  tested with 1 GB RAM
- **Display:** the official 7" touch display, or an HDMI monitor with a USB
  touch controller (tested with 800x480 and 1920x1080)
- **Sound:** the built-in audio output, HDMI audio or a USB sound card

Any **comparable clone of a Raspberry Pi** with a recent Debian and Qt 6.8 should do too, but are untested, and install.sh expects Raspberry Pi OS.

For development, the application also builds and runs on a **Windows PC**
with Qt 6.8. Or a **Linux PC**, of course.

## Installation

In short, on the Raspberry Pi:

```
sudo apt update && sudo apt install -y git
git clone https://github.com/CypaxNET/LCARSterm.git
cd LCARSterm
./install.sh
sudo reboot
```

The script installs the packages, builds the application, copies the
configuration templates and sets up autostart. The settings (MPD server,
calendars, location for the weather, movie folder and so on) are made in
plain INI files. Everything else, including the options of the script, is
explained in the [installation guide](INSTALL.md).

## How it all began

The first version in 2014 was a Raspberry Pi *Kitchen Computer* with a touch
screen cannibalized from a mobile DVD player. It was mainly intended for music and a kitchen timer and has been revised and adjusted from time to time. You can read the original story [on cypax.net](https://www.cypax.net/projects/kitchen_computer).

Version 3 is a new development with **Qt 6**, with new modules and a cleaned-up code base, which is also the version that finally made it to GitHub. While still based on the original code, it has undergone a fundamental (and heavily vibe coded) overhaul.

## Disclaimer

This is a non-commercial fan project. Star Trek and LCARS are trademarks of
CBS Studios / Paramount. This project is not affiliated with or endorsed by
them. The repository contains no original sounds or fonts from Star Trek:
the colors and shapes are recreated, and the sounds are synthesized. The
default cover image shows a Starfleet-style insignia; Starfleet insignia are
trademarks of CBS Studios / Paramount. All other images, sounds and fonts are
original or freely licensed.

## Third-party components

- **Qt 6** by The Qt Company, [LGPL v3](https://www.qt.io/licensing/)
- **libmpv** of the [mpv project](https://mpv.io/), GPL v2 or later
- **Font:** [Antonio](https://github.com/googlefonts/antonioFont) by The Antonio
  Project Authors, [SIL Open Font License 1.1](src/fonts/Antonio/OFL.txt),
  adjusted in size and renamed to "LCARS Antonio" (see `tools/make_lcars_font.py`)
- **Weather icons:** [Meteocons](https://meteocons.com) by Bas Milius,
  [MIT license](src/module_WeatherForecast/resources/weathericons/LICENSE.txt),
  recolored
- **SimpleCrypt** by Andre Somers, BSD-style license (see the header of
  `src/module_Calendar/code/SimpleCrypt.h`)
- **Weather data:** [Open-Meteo.com](https://open-meteo.com/),
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
- **Rain radar, rivers and borders:** data basis: Deutscher Wetterdienst
  ([DWD GeoServer](https://maps.dwd.de/geoserver/dwd/wms), layers
  `Niederschlagsradar`, `Gewaesser` and `Laender`), reproduced graphically
  with own colors, [dl-de/by-2-0](https://www.govdata.de/dl-de/by-2-0)

The weather data is fetched at runtime and not part of this repository.

**Online covers:** for songs without a cover of their own and for radio
streams, the terminal searches the cover at
[MusicBrainz](https://musicbrainz.org/) /
[Cover Art Archive](https://coverartarchive.org/) and the iTunes Search API
of Apple. For this, artist, album and title of the song are sent to these
services. The covers are kept in a local cache and are not part of this
repository. Switch it off with `OnlineCovers=false` in `mpdclient.ini`.

## License

Copyright (C) 2014–2026 Cypax

This program is free software: you can redistribute it and/or modify it under
the terms of the GNU General Public License as published by the Free Software
Foundation, either version 3 of the License, or (at your option) any later
version. See [LICENSE](LICENSE).

The licenses of the third-party components listed above remain unaffected.
