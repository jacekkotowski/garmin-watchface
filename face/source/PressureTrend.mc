import Toybox.Graphics;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;

// Air pressure change over the last three hours, in hPa. Falling pressure
// usually means worsening weather. Climbing also lowers pressure, by roughly
// 1 hPa per 8 m, so the trend is only meaningful at a constant altitude.
class PressureTrend {
    const CHANGE_HPA = 3.0; // From here on, tell the wearer.
    const STEADY_HPA = 1.0; // Below this there is no arrow at all.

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

    // Down for falling, up for rising. Gray for a slow change; blue like rain or
    // orange like the sun when it is fast enough to change the weather.
    function drawArrow(dc as Dc, x as Float, y as Float, size as Float) as Void {
        var change = delta();
        if (change == null) {
            return;
        }
        var s = change < 0 ? size : -size;
        Dial.color(dc, !isChanging() ? Graphics.COLOR_LT_GRAY as Number : (change < 0 ? 0x00AAFF : 0xFFAA00));
        dc.fillPolygon([
            [x - size * 0.5, y - s * 0.4], [x + size * 0.5, y - s * 0.4], [x, y + s * 0.45]
        ] as Array<Graphics.Point2D>);
    }

    private function read() as Float? {
        if (!(Toybox has :SensorHistory) || !(SensorHistory has :getPressureHistory)) {
            return null;
        }
        var newest = firstSample(SensorHistory.ORDER_NEWEST_FIRST);
        var oldest = firstSample(SensorHistory.ORDER_OLDEST_FIRST);
        if (newest == null || oldest == null) {
            return null;
        }
        var span = newest[0] - oldest[0];
        if (span < MIN_SPAN_S) {
            return null;
        }
        // Pascal to hPa, scaled to exactly three hours.
        return ((newest[1] - oldest[1]) / 100.0 * PERIOD_S / span).toFloat();
    }

    // [seconds, pascals] of the first valid sample.
    private function firstSample(order as SensorHistory.Order) as [Number, Float]? {
        var samples = SensorHistory.getPressureHistory({
            :period => new Time.Duration(PERIOD_S),
            :order => order
        });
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
