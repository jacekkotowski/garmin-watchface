# Getting Calm Dial onto the watch: where we stopped

2 January 2027. Watch: fēnix 7, 47 mm. The apps are finished and built. Only the way onto the
watch is missing. Nothing has been tried on a real watch yet.

## What was tried

| Way | Result |
| --- | --- |
| USB cable | Does not work. Cause not known. |
| Garmin private beta | Uploaded, but Connect IQ on the phone does not offer **Install**. |
| Normal store app | Files ready, not submitted as far as this page knows. |

## Pick one when you come back

**A. Normal store app.** The surest way without a cable. Public, and the review can take from 3 days
to some weeks. Steps: [STORE_UPLOAD.md](STORE_UPLOAD.md).

**B. The beta again.**
1. On the computer, open the beta's page in https://apps.garmin.com/developer/dashboard.
   If there is a **Download** button, use it and then sync the watch.
2. If not, copy the page's address. If it starts with `apps-developer.garmin.com`, change that
   part to `apps.garmin.com`. Send it to the phone and tap it there.
3. Connect IQ must be logged in to the same Garmin account as the upload.

More: [BETA_UPLOAD.md](BETA_UPLOAD.md).

**C. The cable again.** On the watch: hold **UP > System > USB Mode > MTP**. Close Garmin Express.
Clean the contacts, and try another port and another cable. If the watch does not even charge, it
is the cable or the contacts. Then copy the four `.prg` files from [dist](../dist) to `GARMIN/Apps`.

## Once it is on the watch

1. Hold **UP > Watch Face > Calm Dial**.
2. On the phone, install the recorder and Prisoner 15, and open the recorder once after each
   phone restart:
   [Codec2 Recorder 2.18](https://github.com/jacekkotowski/apk-codec2-recorder/raw/main/dist/Codec2Recorder-2.18.apk),
   [Prisoner 15 1.5.0](https://github.com/jacekkotowski/apk-prisoner-15/releases/download/v1.5.0/Prisoner15-1.5.0.apk).
3. Hold the 3 on the dial. One buzz means the phone is recording.
