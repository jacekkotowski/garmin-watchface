# Calm Dial

A Garmin watch face for people who want to relax and need everything **big**,
plus a small companion app, Calm Tools, that it opens for you.

![Preview](docs/preview.png)

*Drawn preview, not simulator screenshots, in the font a fēnix 7 uses. Open `docs/preview.html` in a browser to try it.*

## Time (home)

- White number = hour, orange number = minutes. Each stands where that hand of
  an analog watch would point; the marks on the edge show the exact position.
- Middle circle, arrow and edge ring = heart rate. **Green** up to 60, **red** above.
  The ring glows where the hands point and stays dim elsewhere.
  Arrow straight up = the limit, left = calmer, right = faster.
- Temperature and date, in quiet grey, travel to whichever side is empty.
- When pressure changes by 3 hPa or more in 3 hours, an arrow takes their place:
  blue down = falling, yellow up = rising.

**Press and hold** the watch face (Garmin does not pass on short taps):

| Where | Role | What you get |
| --- | --- | --- |
| Top third | Weather | Next 12 hours as color blocks, next change, pressure trend. Hold again to close; closes itself after a minute. |
| Lower left | Tactical | Live compass, wind direction and speed |
| Lower right | Health | 60-second timer for counting someone's pulse or breaths |

### Health timer

Touch or press START, then count beats. The watch vibrates and the middle turns
yellow at 15 s (**x4**), 30 s (**x2**) and 60 s (**x1**): multiply your count by the
number shown. While counting, touch is ignored so a sleeve or wet screen
cannot spoil it; the START button restarts.

This is only a timer, not a medical device. You do the counting.

### Limits to know about

- **The compass cannot be on the watch face itself.** Garmin switches the sensor
  off there and the last reading freezes, so it lives in the app.
- **Pressure also changes with height**, about 1 hPa per 8 m. After climbing or
  descending, the arrow may be about the hill and not the weather.
- Weather and wind come from the phone. Wind is a forecast for the area, not a
  measurement where you stand.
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

## Layout of the code

- `face/` – watch face: time, heart rate, Weather
- `app/` – Calm Tools: Tactical, Health
- `shared/` – drawing helpers used by both
