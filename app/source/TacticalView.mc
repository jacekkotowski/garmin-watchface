import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Sensor;
import Toybox.System;
import Toybox.Timer;
import Toybox.Weather;
import Toybox.WatchUi;

// Conditions for shooting. The top of the watch is the direction you aim at.
// and has a fixed white mark. The blue arrow points outward, to where the wind
// comes from relative to that aim. The red mark is north.
class TacticalView extends WatchUi.View {
    private const WIND_COLOR = 0x00AAFF;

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
        var now = Weather.getCurrentConditions();
        var radians = Sensor.getInfo().heading;

        Dial.color(dc, Graphics.COLOR_WHITE);
        if (radians == null) {
            Dial.text(dc, 0.5, 0.27, Dial.fitText(dc, "No compass", 0.38, 0.09), "No compass");
        } else {
            var heading = Math.round(Math.toDegrees(radians)).toNumber() % 360;
            if (heading < 0) {
                heading += 360;
            }
            Dial.text(dc, 0.5, 0.26, Dial.fitText(dc, "360°", 0.34, 0.09), heading + "°");
            drawMarks(dc, heading, now == null ? null : now.windBearing);
        }

        drawWindSpeed(dc, now == null ? null : now.windSpeed);
        drawAir(dc, now == null ? null : now.temperature);
    }

    // The white mark is narrower than the red one, so both show when aiming north.
    private function drawMarks(dc as Dc, heading as Number, windFrom as Number?) as Void {
        Dial.color(dc, Graphics.COLOR_RED);
        Dial.wedge(dc, -heading, 0.50, 0.435, 12);
        if (windFrom != null) {
            Dial.color(dc, WIND_COLOR);
            // Arrowhead with a notched back, so that it reads in one direction only.
            var angle = windFrom - heading;
            dc.fillPolygon([
                Dial.point(dc, angle, 0.49),
                Dial.point(dc, angle + 13, 0.335),
                Dial.point(dc, angle, 0.375),
                Dial.point(dc, angle - 13, 0.335)
            ] as Array<Graphics.Point2D>);
        }
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.wedge(dc, 0, 0.50, 0.435, 6);
    }

    private function drawWindSpeed(dc as Dc, speed as Float?) as Void {
        Dial.color(dc, WIND_COLOR);
        if (speed == null) {
            Dial.text(dc, 0.5, 0.45, Dial.fitText(dc, "No wind data", 0.52, 0.10), "No wind data");
            return;
        }
        var metric = System.getDeviceSettings().distanceUnits == System.UNIT_METRIC;
        var value = Math.round(metric ? speed : speed * 2.237).toNumber().toString();
        var unit = metric ? "m/s" : "mph";
        var valueFont = Dial.fitNumber(dc, value, 0.32, 0.19);
        var unitFont = Dial.fitText(dc, "mph", 0.18, 0.075);

        // Number and unit side by side, centered as one.
        var gap = dc.getWidth() * 0.02;
        var valueWidth = dc.getTextWidthInPixels(value, valueFont);
        var left = (dc.getWidth() - valueWidth - gap - dc.getTextWidthInPixels(unit, unitFont)) / 2;
        var justify = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.drawText(left, dc.getHeight() * 0.45, valueFont, value, justify);
        dc.drawText(left + valueWidth + gap, dc.getHeight() * 0.49, unitFont, unit, justify);
    }

    // Temperature from the weather service, because the sensor in the watch
    // is warmed by the wrist. Pressure is the real pressure at this spot, as
    // needed for ballistics, not the value corrected to sea level.
    private function drawAir(dc as Dc, celsius as Numeric?) as Void {
        var font = Dial.fitText(dc, "1000 hPa", 0.40, 0.095);
        var temperature = "--";
        if (celsius != null) {
            var fahrenheit = System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE;
            var value = celsius.toFloat();
            if (fahrenheit) {
                value = value * 1.8 + 32;
            }
            temperature = Math.round(value).toNumber() + (fahrenheit ? "°F" : "°C");
        }
        var pascals = stationPressure();
        var pressure = "-- hPa";
        if (pascals != null) {
            pressure = (pascals / 100).format("%.0f") + " hPa";
        }

        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.5, 0.62, font, temperature);
        Dial.text(dc, 0.5, 0.74, font, pressure);
    }

    // Pascals, null without a barometer.
    private function stationPressure() as Float? {
        var activity = Activity.getActivityInfo();
        if (activity == null) {
            return null;
        }
        return activity.ambientPressure;
    }
}

class TacticalDelegate extends ToolDelegate {
    // Kept, so that a position measured once is still there next time.
    private var _position as PositionView = new PositionView();

    function initialize() {
        ToolDelegate.initialize();
    }

    // START shows the GPS position.
    function onKey(keyEvent as KeyEvent) as Boolean {
        if (keyEvent.getKey() == WatchUi.KEY_ENTER) {
            WatchUi.pushView(_position, new PositionDelegate(_position), WatchUi.SLIDE_IMMEDIATE);
            return true;
        }
        return ToolDelegate.onKey(keyEvent);
    }

    function switchTool() as Void {
        var health = new HealthView(false);
        WatchUi.switchToView(health, new HealthDelegate(health), WatchUi.SLIDE_IMMEDIATE);
    }
}
