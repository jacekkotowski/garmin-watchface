# Calm Dial

A Garmin watch face for people who want to relax and need everything **big**,
plus a small companion app, Calm Tools, that it opens for you.

![Preview](docs/preview.png)

*Drawn preview, not simulator screenshots, in the font a fēnix 7 uses. Open `docs/preview.html` in a browser to try it.*

## Time (home)

- White number = hour, orange number = minutes. Each stands where that hand of
  an analog watch would point; the marks on the edge show the exact position.
- The third hand = heart rate. It makes two laps, one beat per minute mark: a
  **dark green** lap from 60 (top) through 90 (bottom) to 120 (top), then a **red** lap from
  120 through 150 (bottom) to 180 (top). The numbers always stay in front of it.
- Edge marks: long every 5 minutes, short every minute. They glow only
  where the hands point; the rest of the edge is dark.
- The free space says one thing at a time: **rain, snow or a storm** starting within 3 hours
  ("Rain 15h"), else an arrow when **pressure** changes by 3 hPa or more in 3 hours (blue
  down = falling, yellow up = rising), else the date in quiet grey.

One rule: **hold to go, hold to return.** From the time, hold the part of the screen
you want. From anywhere else, hold anywhere (or press BACK) to return to the time.

| Where | Role | What you get |
| --- | --- | --- |
| Top | Tactical | Bearing, and wind relative to your aim. START: temperature, air pressure, position |
| Middle | Health | 60-second pulse timer, starts at once |
| Bottom | Weather | Next 12 hours as color blocks, next change, pressure trend. Closes itself after a minute. |

### Tactical

Hold the watch flat with the white mark (12 o'clock) towards the target. The large number is
your bearing. The blue arrow points outward, to where the wind comes from **relative to the
target** (at 3 o'clock: full wind from the right). The red mark is north.

- Pressure is measured by the watch and is the real pressure where you stand
  (station pressure), not the sea-level value from weather reports. Tell your
  ballistic app so.
- **Wind and temperature are an area forecast from the phone, not measurements.** For a
  real shot use a wind meter. Weather services give the direction wind comes *from*;
  Garmin does not document it, so check it outdoors once.
- Heading is relative to true north. Calibrate the compass and keep the watch away from
  the rifle and other steel.

Press **START** for what you look up once: temperature, pressure and GPS position, in
large print. GPS runs until the first usable fix, then switches off; under open sky it
can take a minute or so. START measures again, and so does opening the page when the
position is over 2 minutes old. BACK returns to Tactical.

### Health timer

Get your fingers on the pulse, hold the middle of the screen, and count beats from
the first vibration (START begins again). The watch vibrates and the middle turns
yellow at 15 s (**x4**), 30 s (**x2**) and 60 s (**x1**): multiply your count by the
number shown. While counting, touch is ignored so a sleeve or wet screen
cannot spoil it. START restarts, BACK leaves. UP or DOWN switches between Health
and Tactical.

This is only a timer, not a medical device. You do the counting.

### Limits to know about

- **The compass cannot be on the watch face itself.** Garmin switches the sensor
  off there and the last reading freezes, so it lives in the app.
- **Pressure also changes with height**, about 1 hPa per 8 m. After climbing or
  descending, the arrow may be about the hill and not the weather.
- Forerunner 255/255S have no touch screen: open Calm Tools from the app list.
  vívoactive 5 reports no pressure history.

## Build and install

Install the [Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/), and with
it an SDK and the files for your watch. Make a developer key (VS Code, Monkey C
extension: *Generate a Developer Key*) and keep it out of git.

Build **both** projects with the **same key**, or the face cannot open the tools:

```sh
(cd face && monkeyc -f monkey.jungle -d fenix7 -y /path/to/developer_key -o ../bin/CalmDial.prg)
(cd app  && monkeyc -f monkey.jungle -d fenix7 -y /path/to/developer_key -o ../bin/CalmTools.prg)
```

For another watch replace `fenix7` (IDs are in `face/manifest.xml`; the 7S, 7X and Pro
models have their own). Connect it by USB and
copy both files to `GARMIN/Apps/`.

The heart limit is a phone setting. If a copied-over face does not show its
settings, change `HeartLimit` in `face/resources/settings/properties.xml` and rebuild.

To install from the phone without a cable, as a private beta, follow
[docs/BETA_UPLOAD.md](docs/BETA_UPLOAD.md). `beta.jungle` and `manifest-beta.xml` in both
projects are for that: separate app ids, fēnix 7 only. VS Code uses them by default
(`.vscode/settings.json`).

## Layout of the code

- `face/` – watch face: time, heart rate, Weather
- `app/` – Calm Tools: Tactical, Health
- `shared/` – drawing helpers used by both
