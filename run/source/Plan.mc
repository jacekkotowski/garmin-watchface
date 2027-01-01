import Toybox.Application;
import Toybox.Lang;

// How long to run and how long to walk. The watch remembers the last plan.
module Plan {
    const KEY = "times";
    // Seconds. Close together where a runner needs it, further apart later on, so
    // that every time is a few presses away.
    const STEPS = [
        10, 15, 20, 30, 45, 60, 75, 90, 120, 150, 180, 210, 240, 270, 300,
        360, 420, 480, 540, 600, 720, 900, 1200, 1500, 1800
    ] as Array<Number>;

    // [run, walk] in seconds.
    function load() as Array<Number> {
        var saved = Application.Storage.getValue(KEY);
        if (saved instanceof Array && saved.size() == 2) {
            return saved as Array<Number>;
        }
        return [240, 60] as Array<Number>;
    }

    function save(times as Array<Number>) as Void {
        Application.Storage.setValue(KEY, times as Array<Application.Storage.ValueType>);
    }

    // The walk before the first run, in seconds.
    function warm() as Number {
        var saved = Application.Storage.getValue("warm");
        return saved instanceof Number ? saved : 0;
    }

    function saveWarm(seconds as Number) as Void {
        Application.Storage.setValue("warm", seconds);
    }

    // The next longer or the next shorter time. Stops at both ends.
    function step(seconds as Number, longer as Boolean) as Number {
        for (var i = 0; i < STEPS.size(); i++) {
            var candidate = STEPS[longer ? i : STEPS.size() - 1 - i];
            if (longer ? candidate > seconds : candidate < seconds) {
                return candidate;
            }
        }
        return seconds;
    }
}
