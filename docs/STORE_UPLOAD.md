# Calm Dial as a normal app in Garmin's store

No cable, and no beta. Garmin reviews the app, then you find it by searching in **Connect IQ**.

**Everybody can then see and install it.** These files are made only for the fēnix 7 (47 mm),
so only those watches can get them.

Garmin says a review takes up to 3 days. In autumn 2026 many people waited two or three weeks.

## Upload

Files: [CalmDial.iq](../dist/store/CalmDial.iq) · [CalmTools.iq](../dist/store/CalmTools.iq) ·
[CalmStrength.iq](../dist/store/CalmStrength.iq) · [CalmRun.iq](../dist/store/CalmRun.iq)

**1.** Open https://apps.garmin.com/developer/dashboard and log in.

**2.** Submit a **new** app and pick **CalmDial.iq** from this page, not the beta file.

**3.** Leave **"Beta App" empty**.

**4.** Fill in the form with the text below. Pictures are in the **store** folder. Price: free.

**5.** Submit. Do the same with **CalmTools.iq**, then the other two if you want them.

## Install

Wait for Garmin's email. On the phone, open **Connect IQ**, search for **Calm Dial**, and press
**Install**. Do the same for **Calm Tools**.

### Text for Calm Dial

Title: **Calm Dial** · Icon: `icon-calm-dial.png` · Pictures: `screen-time.png`, `screen-time-night.png`, `screen-weather.png`

> A calm watch face with the hands of a sport watch and one big numeral, the hour, white by day and black by
> night. Only what is near a hand is lit. The free part of the dial shows one thing: the sky
> and the temperature, or a warning of rain, snow, storm, nightfall or an empty battery. A
> third hand comes when your heart is fast: green up to your limit, red above. Hold the bottom
> for the weather of the next 12 hours. Hold the top for the compass, the centre for the pulse
> timer, the 3 to start a recording on your phone (these need Calm Tools).

### Text for Calm Tools

Title: **Calm Tools** · Icon: `icon-calm-tools.png` · Pictures: `screen-pulse.png`, `screen-tactical.png`, `screen-way.png`

> Companion to Calm Dial, in large print. A 60-second timer for another person's pulse that
> also works out the rate when you press START on every beat, and shows it in a heart that
> beats the same way. With UP it becomes a timer of 15 or 20 minutes. The rhythm for chest
> compressions, 110 a minute. Slow breathing with vibration. Your GPS position: save it, and
> an arrow leads you back. A compass with the wind, and an arrow back to a direction you marked.
> It can ask a recorder app on your own phone to start recording.
> It keeps time only and is not a medical device. Wind is an area forecast, not a
> measurement. The way back is a straight line, not a path.

### Text for Calm Run

Title: **Calm Run** · Icon: `icon-calm-run.png` · Pictures: `screen-run-set.png`, `screen-run.png`

> Running with walking breaks, in large print. Set the time to run and the time to
> walk with UP and DOWN, then START. Green means run, orange means walk, with a different
> vibration for each, so you do not have to look. The times can be changed during the run.
> Records the run with distance and heart rate, and a lap for every part.

### Text for Calm Strength

Title: **Calm Strength** · Icon: `icon-calm-strength.png` · Pictures: `screen-strength.png`, `screen-strength-rest.png`

> Push-ups and squats in large print, never more than 15 minutes. It tells you how many, you
> press START when they are done, the rest counts itself and calls you with a vibration. The
> numbers grow with you. Works alone, or with the app Prisoner 15 on your phone.

If the form asks about personal data: Calm Dial and Calm Tools show data on the watch
only. They send nothing, except that Calm Tools asks a recorder on your own phone to start or stop. Calm Tools keeps the one place you save, on the watch. Calm Run
records your position and heart rate as a run in your own Garmin Connect, like the watch's
own Run app. Calm Run and Calm Strength also tell Prisoner 15 on your own phone what you did,
if it is there, and nobody else.

## For the next build

`store.jungle` in each project uses `manifest-store.xml`: the app id of `manifest.xml`, for the
fēnix 7 only. Export it like the beta, with the same signing key, and choose **Upload new version**.
