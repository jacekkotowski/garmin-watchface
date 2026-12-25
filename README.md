# Calm Dial

A calm Garmin watch face with the hands of a sport watch, made for weak eyes,
plus two small apps: **Calm Tools**, which it opens for you, and **Calm Run**, for
running with walking breaks.

![Preview](docs/preview.png)

*Drawn preview, not simulator screenshots, in the font a fēnix 7 uses. Open `docs/preview.html` in a browser to try it.*

**One thing leads. Everything else waits until it has something to say.** When all is well
you see only the time.

**The edge says where or when. The middle says how much.** On the time screen each number
stands beside its hand. On the others the numbers stand in the middle, mostly inside one thin
ring, and hands and marks stay outside it: nothing ever covers a number. Only the marks near
a hand are lit, and the ring takes a color when something happens.

## The rules

For the time and the tools. [Run](#run) has its own.

| | |
| --- | --- |
| **Hold the screen** | From the time: top = Tactical, middle = Pulse, bottom = Weather. Anywhere else: back to the time, but not while something is counting. |
| **UP / DOWN** | In the tools: previous and next tool, and around again. |
| **START** | Does what the tool is for. |
| **BACK** | Back to the time. While a long timer or CPR runs, the first press shows the time of day for a few seconds, the second one leaves. |

The tools in their order, and what their buttons do:

| | UP | START | DOWN |
| --- | --- | --- | --- |
| [Pulse](#pulse) | **15, 20, 1 minute** | a beat | CPR |
| [CPR](#cpr) | Pulse | 2 minutes again | Breathe |
| [Breathe](#breathe) | CPR | breathe in | Position |
| [Position](#position) | **leads you back** | **saves this place** | Tactical |
| [Tactical](#tactical) | Position | marks a direction | Pulse |

You never have to close anything: Weather closes itself after a minute, a tool after
ten minutes without a button. While a direction is marked, on the way back and in CPR it
stays for an hour, and as long as the timer runs.

**Nothing happens when you hold?** Then touch is switched off on the watch. Hold DOWN and
START together to [switch it on or off](https://www8.garmin.com/manuals/webhelp/GUID-C001C335-A8EC-4A41-AB0E-BAC434259F92/EN-US/GUID-61B722DC-5449-4A15-9C9C-BF80B5A8AE8D.html),
or hold UP > *System* > *Touch*.

**With gloves or wet hands**, without touching the screen: put Calm Tools, the
yellow heart, on top of the watch's own app list (hold UP > *Activities & Apps* > Calm Tools >
*Reorder*). Then START, START opens it and the pulse count runs. Hot keys cannot open added
apps.

## Time

White = hour, orange = minutes. The hands lead, and they are those of a sport watch: a
short one for the hour, a long one that reaches the marks. Beside each stands its number,
small, on a clock of 12 hours. Only the marks near the hands are lit, long ones every 5
minutes and short ones every minute; the rest stays black.

No hand ever covers a number. The minutes stand ahead of their hand. About ten minutes
before the hands pass each other they change to the free side, and after that back again.

When all is well, that is all. Two things come only when you need them:

**The heart hand** is the third one, and passes behind the time. It comes when your heart
reaches 100 and leaves when it is calm again, below 95. One beat is one minute mark. It
climbs on the left, **green**, to 120 at the top. Above 120 it is **red**, and so are the
marks on the edge: 150 is at the bottom, 180 at the top again.

**One sign**, the most urgent. *2h* is hours, a bare number is minutes:

| You see | It means |
| --- | --- |
| Red battery, 8% | Charge the watch (below 10%) |
| Drop, snow star or lightning, 2h | Rain, snow or a storm is likely in 2 hours (warns 3 hours ahead) |
| Moon, 35 | Dark in 35 minutes (shown for the last hour before sunset) |
| Arrow | Air pressure changed by 3 hPa or more in 3 hours. Blue down: falling, bad weather is likely. Orange up: rising |
| Green ring | Your stress was high for the last quarter of an hour, by the value the watch takes all day. [Breathe](#breathe): hold the middle, DOWN, DOWN |
| Nothing | Nothing to report |

## Weather

The white hand is now, where the hour hand is on the time screen. Ahead of it lie the next 12
hours, each between its long mark and the next. What comes soon is bright, what comes later
is dimmer.

- **Thick marks are wet:** blue rain, white snow, pink storm, each with its symbol. Broken
  marks: fog.
- **Thin orange marks: sun.** They end where it gets dark.
- **Nothing: clouds or night.** Only near the hand a few marks are lit.
- **Very thin blue, white or pink: perhaps.** Rain or snow below 50%, a storm below 30%.
  These give no sign on the time screen.
- **No marks at all, not even the long ones:** the forecast ends there.

In the ring: temperature, and below it the air pressure. **Blue temperature: frost**, now or in
one of these hours. The ring says when the weather will change:

| The ring | It means |
| --- | --- |
| Grey | Steady. A small grey arrow at its edge: a slow change |
| **Blue**, arrow down | Falling by 3 hPa or more in 3 hours: bad weather is likely |
| **Orange**, arrow up | Rising by 3 hPa or more |

The pressure is measured by the watch and is the real pressure where you stand (station
pressure), not the sea-level value from weather reports. Tell your ballistic app so.

## Tactical

Hold the watch flat with the white hand (12 o'clock) towards the target.

| | |
| --- | --- |
| **White** | Your aim. The large number is its bearing. |
| **Blue** | The hand points outward, to where the wind comes from **relative to the target** (at 3 o'clock: full wind from the right). The number is its speed in m/s (mph on a watch set to miles). A 0 without a hand: no wind. |
| **Red** | North. When you aim at it, the marks above the white hand are red. |
| **Green** | The direction you marked. |

Each hand lights up the marks near it, short ones every 5 degrees and long ones every 30; the
rest stays black. Everything stands still until you have turned by 2 degrees, so it does not
flicker.

**START marks the direction you face.** When you turn away, a big green arrow says to which
side to turn, the shorter way round. The ring lights up on that side, and five green marks
show how far it is. When the ring and all marks are green you are back, within 3 degrees. The
watch also vibrates, so you can do it without looking. START again removes the mark.

- **The arrow leads back to the direction, not to your old line.** After a detour you walk
  beside it. To come back to a place, use [Position](#position).
- **Wind and temperature are an area forecast from the phone, not measurements.** For a
  real shot use a wind meter. Weather services give the direction wind comes *from*;
  Garmin does not document it, so check it outdoors once.
- **You never see an old value as if it were new.** Without the phone the watch goes on with
  the forecast it already has. When that runs out, the blue hand disappears and Weather
  shows a crossed-out phone instead of the temperature.
- Heading is relative to true north. Calibrate the compass and keep the watch away from
  the rifle and other steel.

## Position

Latitude on top, longitude below, to read out over the phone. While GPS is searching, an
orange hand goes round, and the light behind it gets longer with the signal; a vibration
tells you when it is done. Then GPS switches off, and the numbers stand still while you read
them. When you open the page again it measures again.

**Save a place and come back to it.** The signs beside the buttons say what they do:

- **START (+): save this place.** A tick and a long vibration: saved. If there is an old place,
  the watch asks *New?*. START again takes the new one, any other button keeps the old one.
  You can press START while GPS is still searching: the + turns green, and the place is saved
  as soon as it is found.
- **UP (green arrow): the way back.** The number is how far it is. The arrow and the green
  marks are the same as in Tactical. All green: straight on. A tick and a long vibration: you
  are there, within 15 m. START or UP shows the two numbers again.

The place stays saved when you close the app, and it never leaves the watch.

- **It is a straight line, not a path.** Water, fences and cliffs are up to you.
- GPS is off by 5 to 10 m, more under trees and between walls. Without a signal for 15
  seconds the searching hand comes back instead of an old distance.

## Pulse

For **another person**. Get your fingers on their pulse and hold the middle of the screen.
Two ways, without choosing one:

- **Count in your head.** The watch vibrates and turns yellow at 15 s (**x4**), 30 s (**x2**)
  and 60 s (**x1**): multiply your count by that number. Until then it shows no number that
  could mix with yours. A long yellow hand counts the seconds and leaves a trail of light;
  the three thick marks are where the signals come.
- **Press START on every beat** (or every breath). Each press lights a lamp. The fourth one
  brings **their heart**, big and yellow, and in it their beats in one minute. No counting, no
  arithmetic, and no more signals. It uses the middle one of the last gaps, so one missed
  press does not spoil it.

**Their heart beats the way you pressed.** Compare it with the pulse under your fingers: if
both stay together, the number is right. If not, press on, and it follows you. Ten seconds
after the last press it stands still, because the watch does not feel their heart: a still
heart is only what you measured before. Breaths (below 40 a minute) are a number in a plain
ring, without a heart.

Yellow is always the other person. Your own heart is green or red.

While counting, touch is ignored: rain or a sleeve cannot add a beat or close it. The
count also goes on behind a message from the phone. This is only a timer, not a medical
device.

**UP makes it a longer timer**, for example until you look at a wound again. It always opens
with 1 minute, already counting. UP: 15 minutes. Again: 20. Again: 1. Each press starts at
once, and you feel which one it is: one, two or three vibrations for 1, 15 or 20 minutes.

- The digits are the time left, and so are the yellow marks at the edge.
- It goes on while you use the other tools. START on every beat still brings their heart; half
  a minute later the time left is back.
- At the end the whole screen is yellow, with three long vibrations, and the same again after 10
  and 20 seconds. START: the same length again. BACK: back to where you were.
- The sign ▲ beside UP is there for 15 seconds. After that the first press of UP only brings
  it back, so that a sleeve cannot end what is running.

## CPR

One press of DOWN from Pulse, and it runs. The watch taps your wrist 110 times a minute, a
yellow heart beats with it, and it beeps if the sounds of the watch are on. The guidelines ask
for [100 to 120](https://www.resus.org.uk/professional-library/2025-resuscitation-guidelines/adult-basic-life-support-guidelines).

The marks at the edge are what is left of **2 minutes**. Then a long vibration and two arrows:
change over, if there is someone. The guidelines suggest it
[about every 2 minutes](https://cpr.heart.org/en/resuscitation-science/cpr-and-ecc-guidelines/adult-basic-life-support).
The beat goes on. START begins the 2 minutes again.

It only keeps the rhythm. It is not a medical device and does not tell you what to do: call for
help first, and follow the defibrillator when it is there.

## Breathe

For yourself. There is only a ring of light. In while it grows, out while it shrinks: 4
seconds in, 6 out, six breaths a minute. One vibration means in, two short ones mean out, so
your eyes are free. The ring is **red while your heart is above 120 and green below** (grey:
no pulse reading yet). START begins with a breath in.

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

At every change the whole screen has that color for three seconds. After that the marks at
the edge are the time left in this part, and the number tells it exactly.

| | |
| --- | --- |
| **UP / DOWN** | Another number: time left, distance, your heart (with a heart sign, red above 120), total time. The marks stay. |
| **START** | Pause, and go on. |
| **BACK** | The time of day for a few seconds. In a pause: end. The red *End?* wants BACK once more, then the run is saved and you see a tick. |
| **Hold UP** | Set new times, also in the middle of a run. They count from that moment, running first. |

The run is saved in Garmin Connect, with a lap for every run and every walk. Less than a
minute is not kept. If you forget to end it, a pause of one hour saves the run and closes
the app. Touch does nothing here: sweat, rain or a sleeve cannot change anything.

## Made for weak eyes

Every screen was tested through simulated optical blur, at reading distance:

- **One big thing on each screen**, and no running numbers where you have to count, aim or
  breathe.
- **No words where a color, a shape or one number will do.** On a fēnix 7 the number that
  leads is 5 to 10 mm high (on the time screen 4 to 5 mm, with the hands), the one below it 4 mm,
  and the smallest letters 3.3 mm.
- **Thin digits beat bold ones.** When blurred, the holes in bold 0, 6, 8 and 9 close up.
  Regular weight kept them 3 to 18% easier to tell apart at the same size. Only
  the hour is bold: it should be seen first, and its hand says the same.
- **The hands say it first, the numbers exactly.** The hands are so long and bright that
  they show the time even when the numbers are too blurred to read. The same shape is north,
  the wind and the present hour on the other screens.
- **What matters most is an area, not a sign:** the whole screen turns yellow, the
  whole edge and the ring turn green. The arrow that leads you is 11 mm wide.

## Limits to know about

- **The compass cannot be on the watch face itself.** Garmin switches the sensor
  off there and the last reading freezes, so it lives in the app.
- **Pressure also changes with height**, about 1 hPa per 8 m. The watch takes away whatever
  your climb or descent could explain, so that a hill is not taken for a storm. On a hilly
  day the arrow therefore comes late or not at all.
- During a recorded activity the watch shows that app's screens, not a watch face.
- Garmin's own Run app can also [remind you to walk](https://www8.garmin.com/manuals/webhelp/GUID-C001C335-A8EC-4A41-AB0E-BAC434259F92/EN-US/GUID-E9B4413D-28EB-4054-8622-5CCD3F4571D2.html).
  Calm Run is for reading it without glasses and changing the times in a few presses.
- It is unclear whether Garmin counts a run recorded by an added app for VO2 max and
  training status.
- **The timer runs only while Calm Tools is open.** An added app cannot count when it is
  closed. The watch's own timer can.
- The limit of 120 on the time screen is a setting. The heart hand comes 20 beats below it.
  In Breathe and Run it is fixed.
- There is no date on the time screen.
- Forerunner 255/255S have no touch screen: open Calm Tools from the app list.
  vívoactive 5 reports no pressure history. The green ring needs a watch that measures stress.
  Calm Run needs the UP and DOWN buttons, so there is no version for Venu and vívoactive.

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
- `app/` – Calm Tools: Pulse, CPR, Breathe, Position, Tactical
- `run/` – Calm Run: running with walking breaks
- `shared/` – drawing helpers and weather used by more than one of them
