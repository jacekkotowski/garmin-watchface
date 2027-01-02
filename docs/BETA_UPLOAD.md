# Put Calm Dial on your watch as a private beta

Only you can see a beta. For the standard **fēnix 7** (47 mm).

**No cable and no programming tools needed:** the watch gets the apps through your phone.

You need: a browser, your phone with the **Connect IQ** app, and your Garmin login.
Use the **same Garmin account** everywhere.

There are **four** uploads: **Calm Dial** (the watch face), **Calm Tools** (pulse,
breathing, compass, position and recording), **Calm Run** (running with walking breaks) and
**Calm Strength** (push-ups and squats). The face needs Calm Tools. Run and Strength work
alone: skip what you do not need.

---

## Part 1. Download the four upload files

[CalmTools.iq](../dist/beta/CalmTools.iq) · [CalmDial.iq](../dist/beta/CalmDial.iq) ·
[CalmStrength.iq](../dist/beta/CalmStrength.iq) · [CalmRun.iq](../dist/beta/CalmRun.iq)

They are all signed with the same key. Every later version must be signed with that key too.
To build them yourself, with your own key, see the end of this page.

---

## Part 2. Upload

**1.** Open https://apps.garmin.com/developer/dashboard and log in. The first time,
Garmin may ask you to accept its developer agreement.

**2.** Choose to upload or submit an app, and pick **CalmDial.iq**.

**3.** **Tick "Beta App".** This is what keeps it private. If you cannot find the
box, stop and do not submit.

**4.** Fill in the form with the text below. Pictures are in the project's **store**
folder. If Garmin wants another picture size, tell Claude which.

**5.** Submit. Then do it all again with **CalmTools.iq**, **CalmStrength.iq** and **CalmRun.iq**.

### Text for Calm Dial

Title: **Calm Dial (beta)** · Icon: `icon-calm-dial.png` · Pictures: `screen-time.png`, `screen-time-night.png`, `screen-weather.png`

> A calm watch face with the hands of a sport watch and one big numeral, the hour, white by day and black by
> night. Only what is near a hand is lit. The free part of the dial shows one thing: the sky
> and the temperature, or a warning of rain, snow, storm, nightfall or an empty battery. A
> third hand comes when your heart is fast: green up to your limit, red above. Hold the bottom
> for the weather of the next 12 hours. Hold the top for the compass, the centre for the pulse
> timer, the 3 to start a recording on your phone (these need Calm Tools).

### Text for Calm Tools

Title: **Calm Tools (beta)** · Icon: `icon-calm-tools.png` · Pictures: `screen-pulse.png`, `screen-tactical.png`, `screen-way.png`

> Companion to Calm Dial, in large print. A 60-second timer for another person's pulse that
> also works out the rate when you press START on every beat, and shows it in a heart that
> beats the same way. With UP it becomes a timer of 15 or 20 minutes. The rhythm for chest
> compressions, 110 a minute. Slow breathing with vibration. Your GPS position: save it, and
> an arrow leads you back. A compass with the wind, and an arrow back to a direction you marked.
> It can ask a recorder app on your own phone to start recording.
> It keeps time only and is not a medical device. Wind is an area forecast, not a
> measurement. The way back is a straight line, not a path.

### Text for Calm Run

Title: **Calm Run (beta)** · Icon: `icon-calm-run.png` · Pictures: `screen-run-set.png`, `screen-run.png`

> Running with walking breaks, in large print. Set the time to run and the time to
> walk with UP and DOWN, then START. Green means run, orange means walk, with a different
> vibration for each, so you do not have to look. The times can be changed during the run.
> Records the run with distance and heart rate, and a lap for every part.

### Text for Calm Strength

Title: **Calm Strength (beta)** · Icon: `icon-calm-strength.png` · Pictures: `screen-strength.png`, `screen-strength-rest.png`

> Push-ups and squats in large print, never more than 15 minutes. It tells you how many, you
> press START when they are done, the rest counts itself and calls you with a vibration. The
> numbers grow with you. Works alone, or with the app Prisoner 15 on your phone.

If the form asks about personal data: Calm Dial and Calm Tools show data on the watch
only. They send nothing, except that Calm Tools asks a recorder on your own phone to start or stop. Calm Tools keeps the one place you save, on the watch. Calm Run
records your position and heart rate as a run in your own Garmin Connect, like the watch's
own Run app. Calm Run and Calm Strength also tell Prisoner 15 on your own phone what you did,
if it is there, and nobody else.

---

## Part 3. Install

**1.** If you copied test files by USB before, connect the watch and delete
**CalmDial.prg**, **CalmTools.prg**, **CalmRun.prg** and **CalmStrength.prg** from **GARMIN / Apps**. Otherwise
you will have two of each. The names may have changed on the watch; if you do not see
them, remove the apps on the watch itself.

**2.** On your **phone**, open https://apps.garmin.com/developer/dashboard and log in.

**3.** Open **Calm Tools** and then its own page in the store. The phone passes you to the
Connect IQ app, or shows a button for it. Press **Install**.

**4.** Do the same with **Calm Dial**, **Calm Run** and **Calm Strength**.

**5.** Sync the watch and choose Calm Dial as your watch face.

A beta says **pending** forever. That is normal.

---

## Part 4. Check it

| Hold | You should see |
| --- | --- |
| Top | Tactical |
| Middle | Pulse, already counting |
| At the 3 | Record: a red light, if the recorder on the phone is ready |
| Bottom | Weather |

Then, in the tools, press DOWN: Pulse, CPR, Breathe, Position, Tactical. BACK returns to the time
(in CPR press it twice).

For Calm Run press START on the time screen and find it in the list. You should see
**Run 4:00**.

To choose the white or the black dial: hold UP > Watch Face > Calm Dial > settings.

To change the heart limit: Connect IQ app on the phone > Calm Dial > **Settings**.

---

## If something goes wrong

| Problem | Try this |
| --- | --- |
| No **Install** button | The phone's Connect IQ app must use the same Garmin account as the upload. |
| The link does not open the Connect IQ app | Email the link to yourself and open it from the email. If it starts with `apps-developer.garmin.com`, change that to `apps.garmin.com`. |
| Nothing happens when you hold | Touch is off. Hold **DOWN** and **START** together to switch it on. |
| Top and middle do not open | Install Calm Tools. It must be made with the **same key** as Calm Dial. |
| The export says a device is missing | SDK Manager > Devices > download fēnix 7. |
| **IQ!** on the watch | The app crashed. Tell Claude what you pressed or held. |

---

## Later: a new version

Download the new files, open each app in the dashboard and choose **Upload new version**.
Do not make a new app.

---

## Only if you want to build the files yourself

**1.** Install **Java 11 or newer**: https://adoptium.net

**2.** Install **Visual Studio Code**: https://code.visualstudio.com

**3.** Install Garmin's **SDK Manager**: https://developer.garmin.com/connect-iq/sdk

- Open it and log in with your Garmin account.
- Tab **SDK**: download the newest one, then choose **Use as SDK**.
- Tab **Devices**: download **fēnix 7**.

**4.** In Visual Studio Code open **View > Extensions**. Search **Monkey C**.
Install the one from **Garmin**, then restart Visual Studio Code.

**5.** Make your key. Press **Ctrl+Shift+P** (Mac: **Cmd+Shift+P**), type
**Generate a Developer Key**, press Enter, and choose a folder.

> **Keep this key.** Without it you can never update your app. Save a copy
> somewhere safe. Do not put it in the project folder and do not send it to anyone.

**6.** Download the project and unzip it:
https://github.com/jacekkotowski/garmin-watchface/archive/refs/heads/main.zip

---

### Make the four upload files

**1.** In Visual Studio Code: **File > Open Folder**. Open the folder **face**
(not the whole project).

**2.** Open **source > CalmFaceApp.mc**, so that Monkey C starts.

**3.** Press **Ctrl+Shift+P**, type **Export Project**, choose
**Monkey C: Export Project**, and pick a folder. You get a file ending in **.iq**.

**4.** Do the same with the folder **app** (open **source > CalmToolsApp.mc**).

**5.** And with the folders **run** (open **source > CalmRunApp.mc**) and **strength** (open
**source > StrengthApp.mc**).

Now you have four .iq files. The beta settings are already in the project.
