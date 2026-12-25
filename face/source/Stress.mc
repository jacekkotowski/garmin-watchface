import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;

// Has the body been under strain for a while? The watch works it out from the heart all
// day, from 0 to 100, and Garmin calls it high above 75. It measures nothing while you
// move, so a run or a climb brings no sign.
class Stress {
    private const COMES = 76;
    private const GOES = 60; // Lower, so that the sign does not come and go.
    private const PERIOD_S = 900;
    private const FRESH_S = 600;
    private const ENOUGH = 3; // One or two high values say nothing yet.
    private const REFRESH_MS = 300000;

    private var _readAt as Number?;
    private var _isHigh as Boolean = false;

    function initialize() {
    }

    // On average over the last 15 minutes.
    function isHigh() as Boolean {
        var readAt = _readAt;
        if (readAt == null || System.getTimer() - readAt > REFRESH_MS) {
            _readAt = System.getTimer();
            var average = read();
            _isHigh = average != null && average >= (_isHigh ? GOES : COMES);
        }
        return _isHigh;
    }

    private function read() as Float? {
        if (!(Toybox has :SensorHistory) || !(SensorHistory has :getStressHistory)) {
            return null;
        }
        var samples = SensorHistory.getStressHistory({
            :period => new Time.Duration(PERIOD_S), :order => SensorHistory.ORDER_NEWEST_FIRST
        });
        var now = Time.now().value();
        var sum = 0.0;
        var count = 0;
        var sample = samples.next();
        while (sample != null) {
            var value = sample.data;
            if (value != null && value > 0) {
                var age = now - sample.when.value();
                if (age > (count == 0 ? FRESH_S : PERIOD_S)) {
                    break;
                }
                sum += value;
                count++;
            }
            sample = samples.next();
        }
        return count < ENOUGH ? null : sum / count;
    }
}
