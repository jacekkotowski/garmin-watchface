import Toybox.Application;
import Toybox.Lang;
import Toybox.System;

// White by day, black by night, and the color of the marks.
module Theme {
    const AUTO = 0;
    const DAY = 1;

    // When the watch does not know the sun.
    const MORNING = 7 * 3600;
    const EVENING = 19 * 3600;

    function mode() as Number {
        return read("Mode");
    }

    function accent() as Number {
        return read("Accent");
    }

    function isDay(mode as Number) as Boolean {
        if (mode != AUTO) {
            return mode == DAY;
        }
        var clock = System.getClockTime();
        var now = clock.hour * 3600 + clock.min * 60;
        var sunrise = Daylight.sunrise();
        var sunset = Daylight.sunset();
        return now >= (sunrise == null ? MORNING : sunrise) && now < (sunset == null ? EVENING : sunset);
    }

    function read(key as String) as Number {
        var value = Application.Properties.getValue(key);
        return value instanceof Number && value >= 0 ? value : 0;
    }
}
