import Toybox.Graphics;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;

// Air pressure change over the last three hours, in hPa, as far as it comes from the
// weather. Falling pressure usually means worsening weather. But a climb lowers it as
// well, so whatever the change in height could explain is taken away: better no arrow
// than a hill taken for a storm.
class PressureTrend {
    const CHANGE_HPA = 3.0; // From here on, tell the wearer.
    const STEADY_HPA = 1.0; // Below this there is no arrow at all.

    // One meter is 0.12 hPa at sea level and less higher up. A little more than that,
    // to be on the safe side.
    private const HPA_PER_METER = 0.13;
    private const PERIOD_S = 3 * 3600;
    private const MIN_SPAN_S = 2 * 3600;
    private const REFRESH_MS = 300000;

    private var _readAt as Number?;
    private var _delta as Float?;

    function initialize() {
    }

    // Null when the watch has no barometer or not enough history yet.
    function delta() as Float? {
        var readAt = _readAt;
        if (readAt == null || System.getTimer() - readAt > REFRESH_MS) {
            _readAt = System.getTimer();
            _delta = read();
        }
        return _delta;
    }

    function isChanging() as Boolean {
        var change = delta();
        return change != null && change.abs() >= CHANGE_HPA;
    }

    // Gray for a slow change; blue like rain or orange like the sun when it is fast
    // enough to change the weather.
    function color() as Number {
        var change = delta();
        return change == null || !isChanging() ? Graphics.COLOR_LT_GRAY as Number
            : (change < 0 ? 0x00AAFF : 0xFFAA00);
    }

    // Down for falling, up for rising.
    function drawArrow(dc as Dc, x as Float, y as Float, size as Float) as Void {
        var change = delta();
        if (change == null) {
            return;
        }
        var s = change < 0 ? size : -size;
        Dial.color(dc, color());
        dc.fillPolygon([
            [x - size * 0.5, y - s * 0.4], [x + size * 0.5, y - s * 0.4], [x, y + s * 0.45]
        ] as Array<Graphics.Point2D>);
    }

    private function read() as Float? {
        if (!(Toybox has :SensorHistory) || !(SensorHistory has :getPressureHistory)) {
            return null;
        }
        var period = new Time.Duration(PERIOD_S);
        var pressure = change(
            SensorHistory.getPressureHistory({ :period => period, :order => SensorHistory.ORDER_NEWEST_FIRST }),
            SensorHistory.getPressureHistory({ :period => period, :order => SensorHistory.ORDER_OLDEST_FIRST }));
        if (pressure == null || pressure[1] < MIN_SPAN_S) {
            return null;
        }
        var total = pressure[0] / 100; // Pascal to hPa.
        var rest = total.abs();
        if (SensorHistory has :getElevationHistory) {
            var height = change(
                SensorHistory.getElevationHistory({ :period => period, :order => SensorHistory.ORDER_NEWEST_FIRST }),
                SensorHistory.getElevationHistory({ :period => period, :order => SensorHistory.ORDER_OLDEST_FIRST }));
            if (height != null) {
                // Garmin does not say whether the pressure record is already corrected for
                // height. Taking the height away without its sign is right in both cases.
                rest -= height[0].abs() * HPA_PER_METER;
            }
        }
        if (rest <= 0) {
            return 0.0;
        }
        // Scaled to exactly three hours.
        return (total < 0 ? -rest : rest) * PERIOD_S / pressure[1];
    }

    // Newest minus oldest value, and the seconds between them.
    private function change(newestFirst as SensorHistory.SensorHistoryIterator,
            oldestFirst as SensorHistory.SensorHistoryIterator) as [Float, Number]? {
        var newest = firstSample(newestFirst);
        var oldest = firstSample(oldestFirst);
        if (newest == null || oldest == null) {
            return null;
        }
        return [newest[1] - oldest[1], newest[0] - oldest[0]];
    }

    // [seconds, value] of the first valid sample.
    private function firstSample(samples as SensorHistory.SensorHistoryIterator) as [Number, Float]? {
        var sample = samples.next();
        while (sample != null) {
            var data = sample.data;
            if (data != null) {
                return [sample.when.value(), data.toFloat()];
            }
            sample = samples.next();
        }
        return null;
    }
}
