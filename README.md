# Calm Dial

A Garmin watch face for people who want to relax and need everything **big**,
plus two small apps: **Calm Tools**, which it opens for you, and **Calm Run**, for
running with walking breaks.

![Preview](docs/preview.png)

*Drawn preview, not simulator screenshots, in the font a fēnix 7 uses. Open `docs/preview.html` in a browser to try it.*

**The edge says where or when. The middle says how much.** Every screen follows that.

## The rules

For the time and the tools. [Run](#run) has its own.

| | |
| --- | --- |
| **Hold the screen** | From the time: top = Tactical, middle = Pulse, bottom = Weather. Anywhere else: back to the time. |
| **UP / DOWN** | In the tools: next tool. Pulse, Breathe, Tactical, Position, and around again. |
| **START** | Does what the tool is for. |
| **BACK** | Back to the time. |

You never have to close anything: Weather closes itself after a minute, a tool after
ten minutes without a button (after an hour while a direction is marked).

**Nothing happens when you hold?** Then touch is switched off on the watch. Hold DOWN and
START together to [switch it on or off](https://www8.garmin.com/manuals/webhelp/GUID-C001C335-A8EC-4A41-AB0E-BAC434259F92/EN-US/GUID-61B722DC-5449-4A15-9C9C-BF80B5A8AE8D.html),
or hold UP > *System* > *Touch*.

**With gloves or wet hands**, without touching the screen: put Calm Tools on top of the
watch's own app list (hold UP > *Activities & Apps* > Calm Tools > *Reorder*). Then START,
START opens it and the pulse count runs. Hot keys cannot open added apps.

## Time

- White number = hour, orange number = minutes. Each stands where that hand of
  an analog watch would point; the marks on the edge show the exact position.
- The third hand = heart rate. It makes two laps, one beat per minute mark: a
  **dark green** lap from 60 (top) through 90 (bottom) to 120 (top), then a **red** lap from
  120 through 150 (bottom) to 180 (top). The numbers always stay in front of it.
- Edge marks: long every 5 minutes, short every minute. They glow only
  where the hands point; the rest of the edge is dark.
- The free space says **one thing**, the most urgent. Next to a symbol, *2h* is hours and a
  bare number is minutes:

| You see | It means |
| --- | --- |
| Red battery, 8% | Charge the watch (below 10%) |
| Drop, snow star or lightning, 2h | Rain, snow or a storm starts in 2 hours (warns 3 hours ahead) |
| Moon, 35 | Dark in 35 minutes (shown for the last hour before sunset) |
| Arrow | Air pressure changed by 3 hPa or more in 3 hours. Blue down: falling, bad weather is likely. Orange up: rising |
| Grey number | Nothing to report. This is the date |

## Weather

The edge is the next 12 hours, each at its own place on the clock. The wide block is now.
Blue: rain. White: snow. Pink: storm. Orange: sun. Light grey: cloud. Hollow: fog.
**Dark grey: dark outside**, so you also see how long the daylight lasts.

In the middle: temperature, and air pressure with an arrow when it is changing. The
pressure is measured by the watch and is the real pressure where you stand (station
pressure), not the sea-level value from weather reports. Tell your ballistic app so.

## Tactical

Hold the watch flat with the white mark (12 o'clock) towards the target. The large number is
your bearing. The blue arrow points outward, to where the wind comes from **relative to the
target** (at 3 o'clock: full wind from the right); the blue number is its speed in m/s (mph
on a watch set to miles). The red mark is north.

**START marks the direction you face**, in green. Walk around something, then turn until the
whole edge is green: you are back on it, within 3 degrees. The watch also vibrates, so you
can do it without looking. START again removes the mark.

- **Wind and temperature are an area forecast from the phone, not measurements.** For a
  real shot use a wind meter. Weather services give the direction wind comes *from*;
  Garmin does not document it, so check it outdoors once.
- **You never see an old value as if it were new.** Without the phone the watch goes on with
  the forecast it already has. When that runs out, the blue arrow disappears and Weather
  says *No phone*.
- Heading is relative to true north. Calibrate the compass and keep the watch away from
  the rifle and other steel.

## Position

Latitude on top, longitude below, in the largest digits that fit, to read out over the
phone. While GPS is searching, an orange arc moves along the edge and grows with the
signal; a vibration tells you when it is done. Then GPS switches off. START measures
again, and so does opening the page when the position is over 2 minutes old.

## Pulse

Get your fingers on the pulse and hold the middle of the screen. Two ways, without
choosing one:

- **Count in your head.** The watch vibrates and turns yellow at 15 s (**x4**), 30 s (**x2**)
  and 60 s (**x1**): multiply your count by that number.
- **Press START on every beat** (or every breath). After four presses the rate itself
  appears. No counting, no arithmetic. It uses the middle one of the last gaps, so one
  missed press does not spoil it.

While counting, touch is ignored: rain or a sleeve cannot add a beat or close it. The
count also goes on behind a message from the phone. This is only a timer, not a medical
device.

## Breathe

For yourself. In while the circle grows, out while it shrinks: 4 seconds in, 6 out, six
breaths a minute. One vibration means in, two short ones mean out, so your eyes are free.
The circle is **red while your heart is above 120 and green below** (grey: no pulse reading
yet). START begins with a breath in.

Why not box breathing (4-4-4-4)? In a [study of 40 students](https://pmc.ncbi.nlm.nih.gov/articles/PMC12622787/)
after hard intervals, box breathing left the pulse about 10 beats higher than six breaths a
minute. Recovery time was the same.

## Run

Run a while, walk a while, and again: the Galloway way. A separate app, **Calm Run**. Open
it with START from the watch's own app list, where you can move it up like Calm Tools.

1. **Run 4:00.** UP: longer. DOWN: shorter. START.
2. **Walk 1:00.** The same. START, and you are off.

The watch remembers both times: next time START, START is enough. The ▶ on the second
screen turns green, with a vibration, when the satellites are found. You can go before
that, but the first part of the distance may be missing.

| You see | You feel | It means |
| --- | --- | --- |
| Green | Three short vibrations | Run |
| Orange | One long vibration | Walk |

At every change the whole screen has that color for three seconds. After that the ring is
the time left in this part, and the number tells it exactly.

| | |
| --- | --- |
| **UP / DOWN** | Another number: time left, distance, heart rate, total time. The ring stays. |
| **START** | Pause, and go on. |
| **BACK** | The time of day for a few seconds. In a pause: end. The red *End?* wants BACK once more, then the run is saved and you see a tick. |
| **Hold UP** | Set new times, also in the middle of a run. They count from that moment, running first. |

The run is saved in Garmin Connect, with a lap for every run and every walk. Less than a
minute is not kept. If you forget to end it, a pause of one hour saves the run and closes
the app. Touch does nothing here: sweat, rain or a sleeve cannot change anything.

## Made for weak eyes

Every screen was tested through simulated optical blur, at reading distance:

- **No words where a color, a shape or one number will do.** The smallest letters are 4.2 mm
  high on a fēnix 7; most numbers are 5 to 14 mm.
- **Thin digits beat bold ones.** When blurred, the holes in bold 0, 6, 8 and 9 close up.
  Regular weight kept them 3 to 18% easier to tell apart at the same size. Only
  the hour is bold: it is big enough, and it should be seen first.
- **What matters most is an area, not a sign:** the whole screen turns yellow, the
  whole edge turns green.

## Limits to know about

- **The compass cannot be on the watch face itself.** Garmin switches the sensor
  off there and the last reading freezes, so it lives in the app.
- **Pressure also changes with height**, about 1 hPa per 8 m. After climbing or
  descending, the arrow may be about the hill and not the weather.
- During a recorded activity the watch shows that app's screens, not a watch face.
- Garmin's own Run app can also [remind you to walk](https://www8.garmin.com/manuals/webhelp/GUID-C001C335-A8EC-4A41-AB0E-BAC434259F92/EN-US/GUID-E9B4413D-28EB-4054-8622-5CCD3F4571D2.html).
  Calm Run is for reading it without glasses and changing the times in a few presses.
- It is unclear whether Garmin counts a run recorded by an added app for VO2 max and
  training status.
- The limit of 120 on the time screen is a setting; in Breathe it is fixed.
- Forerunner 255/255S have no touch screen: open Calm Tools from the app list.
  vívoactive 5 reports no pressure history. Calm Run needs the UP and DOWN buttons, so
  there is no version for Venu and vívoactive.

## Build and install

Install the [Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/), and with
it an SDK and the files for your watch. Make a developer key (VS Code, Monkey C
extension: *Generate a Developer Key*) and keep it out of git.

Build all projects with the **same key**, or the face cannot open the tools:

```sh
(cd face && monkeyc -f monkey.jungle -d fenix7 -y /path/to/developer_key -o ../bin/CalmDial.prg)
(cd app  && monkeyc -f monkey.jungle -d fenix7 -y /path/to/developer_key -o ../bin/CalmTools.prg)
(cd run  && monkeyc -f monkey.jungle -d fenix7 -y /path/to/developer_key -o ../bin/CalmRun.prg)
```

For another watch replace `fenix7` (IDs are in each `manifest.xml`; the 7S, 7X and Pro
models have their own). Connect it by USB and copy the files to `GARMIN/Apps/`.

The heart limit is a phone setting. If a copied-over face does not show its
settings, change `HeartLimit` in `face/resources/settings/properties.xml` and rebuild.

To install from the phone without a cable, as a private beta, follow
[docs/BETA_UPLOAD.md](docs/BETA_UPLOAD.md). `beta.jungle` and `manifest-beta.xml` in each
project are for that: separate app ids, fēnix 7 only. VS Code uses them by default
(`.vscode/settings.json`).

## Layout of the code

- `face/` – watch face: time, heart rate, Weather
- `app/` – Calm Tools: Pulse, Breathe, Tactical, Position
- `run/` – Calm Run: running with walking breaks
- `shared/` – drawing helpers and weather used by more than one of them
