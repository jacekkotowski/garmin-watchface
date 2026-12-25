import Toybox.Application;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

// Where you are, where you want to come back to, and the way between them. A place is
// [latitude, longitude] in degrees.
module Place {
    const KEY = "place";
    const DEGREE = 111195.0d; // Meters from one degree of latitude to the next.
    const FRESH_MS = 10000;

    // The last position, when it was measured, and whether the signal was good.
    var here as Array<Double>? = null;
    var measuredAt as Number = 0;
    var isGood as Boolean = false;

    function measured(position as Array<Double>, withGoodSignal as Boolean) as Void {
        here = position;
        measuredAt = System.getTimer();
        isGood = withGoodSignal;
    }

    // An older one could be from somewhere else.
    function isFresh() as Boolean {
        return here != null && System.getTimer() - measuredAt < FRESH_MS;
    }

    // The saved place outlives the app. It never leaves the watch.
    function saved() as Array<Double>? {
        var place = Application.Storage.getValue(KEY);
        return place instanceof Array && place.size() == 2 ? place as Array<Double> : null;
    }

    function save(place as Array<Double>) as Void {
        Application.Storage.setValue(KEY, place as Array<Application.Storage.ValueType>);
    }

    // Meters, and the direction in degrees. As on a flat map: exact enough for a way on foot.
    function way(from as Array<Double>, to as Array<Double>) as [Number, Number] {
        var north = (to[0] - from[0]) * DEGREE;
        var east = to[1] - from[1];
        // The shorter way across the line where the date changes.
        if (east > 180) {
            east -= 360;
        } else if (east < -180) {
            east += 360;
        }
        east = east * DEGREE * Math.cos(Math.toRadians((from[0] + to[0]) / 2));
        var direction = Math.round(Math.toDegrees(Math.atan2(east, north))).toNumber();
        return [
            Math.round(Math.sqrt(north * north + east * east)).toNumber(),
            (direction + 360) % 360
        ];
    }
}
