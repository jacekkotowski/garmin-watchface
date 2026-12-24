import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Sensor;
import Toybox.System;
import Toybox.Timer;
import Toybox.Weather;
import Toybox.WatchUi;

// Compass rose that turns with the wrist. The blue arrow sits where the wind
// comes from and points the way it blows; the blue number is its speed.
class CompassView extends WatchUi.View {
    private const WIND_COLOR = 0x00AAFF;
    private const NAMES = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"] as Array<String>;

    private var _timer as Timer.Timer = new Timer.Timer();

    function initialize() {
        View.initialize();
    }

    function onShow() as Void {
        _timer.start(method(:onTick), 200, true);
    }

    function onHide() as Void {
        _timer.stop();
    }

    function onTick() as Void {
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        Dial.clear(dc);
        var radians = Sensor.getInfo().heading;
        if (radians == null) {
            Dial.color(dc, Graphics.COLOR_WHITE);
            Dial.text(dc, 0.5, 0.5, Dial.fitText(dc, "No compass", 0.75, 0.12), "No compass");
            return;
        }
        var heading = Math.toDegrees(radians).toFloat();
        if (heading < 0) {
            heading += 360;
        }

        var letters = Dial.fitText(dc, "N", 0.16, 0.105);
        for (var i = 0; i < 8; i++) {
            var angle = i * 45 - heading;
            if (i % 2 == 0) {
                Dial.color(dc, i == 0 ? Graphics.COLOR_RED : Graphics.COLOR_WHITE);
                var p = Dial.point(dc, angle, 0.425);
                dc.drawText(p[0], p[1], letters, NAMES[i], Dial.CENTERED);
            } else {
                Dial.color(dc, Graphics.COLOR_LT_GRAY);
                Dial.bar(dc, angle, 0.43, 0.50, 0.03);
            }
        }

        var name = NAMES[((heading + 22.5) / 45).toNumber() % 8];
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.5, 0.34, Dial.fitText(dc, "NW", 0.30, 0.10), name);

        drawWind(dc, heading);
    }

    private function drawWind(dc as Dc, heading as Float) as Void {
        var now = Weather.getCurrentConditions();
        var speed = now == null ? null : now.windSpeed;
        var bearing = now == null ? null : now.windBearing;
        Dial.color(dc, WIND_COLOR);
        if (bearing != null) {
            Dial.wedge(dc, bearing - heading, 0.24, 0.345, 14);
        }

        var metric = System.getDeviceSettings().distanceUnits == System.UNIT_METRIC;
        if (speed == null) {
            Dial.text(dc, 0.5, 0.50, Dial.fitText(dc, "No wind", 0.38, 0.09), "No wind");
            Dial.text(dc, 0.5, 0.62, Dial.fitText(dc, "No wind", 0.38, 0.09), "data");
            return;
        }
        var value = Math.round(speed * (metric ? 3.6 : 2.237)).toNumber().toString();
        Dial.text(dc, 0.5, 0.505, Dial.fitNumber(dc, value, 0.36, 0.16), value);
        Dial.text(dc, 0.5, 0.665, Dial.fitText(dc, "km/h", 0.30, 0.08), metric ? "km/h" : "mph");
    }
}

class CompassDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onNextPage() as Boolean {
        return openPulse();
    }

    function onPreviousPage() as Boolean {
        return openPulse();
    }

    private function openPulse() as Boolean {
        var pulse = new PulseView();
        WatchUi.switchToView(pulse, new PulseDelegate(pulse), WatchUi.SLIDE_IMMEDIATE);
        return true;
    }
}
