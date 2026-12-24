# Arc Face – a Garmin Connect IQ watch face

Digital watch face for round Garmin watches: large time, date, heart rate,
steps, seconds, and two side arcs (battery on the left, step goal on the right).
On AMOLED watches, always-on mode shows only a dim time that moves each minute.

![Layout mock-up](docs/preview.png)

*Layout mock-up, not a simulator screenshot. Garmin's own fonts will look different.*

Supported: epix 2, fēnix 7/7S/7X, Forerunner 255/255S/265/265S/955/965,
Venu 2/2S/3/3S, vívoactive 5. Add others in `manifest.xml`.

## Build and run

1. Install the [Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/),
   then use it to download an SDK and the device files for your watch.
2. In VS Code, install Garmin's **Monkey C** extension, open this folder, and run
   *Monkey C: Generate a Developer Key*. Keep the key out of git.
3. Press **F5** to run it in the simulator.

From the command line:

```sh
monkeyc -f monkey.jungle -d fenix7 -y /path/to/developer_key -o bin/ArcFace.prg
connectiq && monkeydo bin/ArcFace.prg fenix7
```

To install on a watch, build for its exact device ID, connect it by USB and copy
the `.prg` to `GARMIN/Apps/`.

## Settings

Accent color and show seconds. Defaults are in `resources/settings/properties.xml`.
A sideloaded face may not show its settings in the phone app; in that case change the defaults
and rebuild.
