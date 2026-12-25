import Toybox.Complications;
import Toybox.Lang;
import Toybox.System;

// Sunrise and sunset as the watch works them out for itself, in seconds since
// midnight. Reading them this way needs no permission to know where you are.
module Daylight {
    function sunrise() as Number? {
        return read(Complications.COMPLICATION_TYPE_SUNRISE);
    }

    function sunset() as Number? {
        return read(Complications.COMPLICATION_TYPE_SUNSET);
    }

    // Seconds until sunset, null when it is unknown or already dark.
    function left() as Number? {
        var end = sunset();
        if (end == null) {
            return null;
        }
        var clock = System.getClockTime();
        var seconds = end - (clock.hour * 3600 + clock.min * 60 + clock.sec);
        return seconds > 0 ? seconds : null;
    }

    function read(type as Complications.Type) as Number? {
        try {
            var value = Complications.getComplication(new Complications.Id(type)).value;
            return value instanceof Number ? value : null;
        } catch (e) {
            // Not every watch offers them.
            return null;
        }
    }
}
