import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.System;
import Toybox.Weather;
import Toybox.WatchUi;

// What you look up once: temperature, pressure and position, in large print.
// GPS runs only until the first usable fix. START measures again.
class PositionView extends WatchUi.View {
    private var _degrees as Array<Double>?;
    private var _fixedAt as Number = 0;
    private const FRESH_MS = 120000;

    function initialize() {
        View.initialize();
    }

    function onShow() as Void {
        // An old position could be from somewhere else.
        if (_degrees == null || System.getTimer() - _fixedAt > FRESH_MS) {
            measure();
        }
    }

    function onHide() as Void {
        stop();
    }

    function measure() as Void {
        _degrees = null;
        Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, method(:onPosition));
        WatchUi.requestUpdate();
    }

    private function stop() as Void {
        Position.enableLocationEvents(Position.LOCATION_DISABLE, method(:onPosition));
    }

    // Old and poor positions are passed over: better none than a wrong one.
    function onPosition(info as Position.Info) as Void {
        var location = info.position;
        if (_degrees != null || location == null || info.accuracy < Position.QUALITY_USABLE) {
            return;
        }
        stop();
        _degrees = location.toDegrees();
        _fixedAt = System.getTimer();
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        Dial.clear(dc);
        drawAir(dc);
        var degrees = _degrees;
        if (degrees == null) {
            Dial.color(dc, 0xFFAA00);
            Dial.text(dc, 0.5, 0.65, Dial.fitText(dc, "GPS search", 0.72, 0.13), "GPS search");
            return;
        }
        var font = Dial.fitText(dc, "100.0000° W", 0.78, 0.13);
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.5, 0.58, font, coordinate(degrees[0], "N", "S"));
        Dial.text(dc, 0.5, 0.74, font, coordinate(degrees[1], "E", "W"));
    }

    // Temperature from the weather service, because the sensor in the watch
    // is warmed by the wrist. Pressure is the real pressure at this spot, as
    // needed for ballistics, not the value corrected to sea level.
    private function drawAir(dc as Dc) as Void {
        var conditions = Weather.getCurrentConditions();
        var celsius = conditions == null ? null : conditions.temperature;
        var font = Dial.fitText(dc, "1000 hPa", 0.60, 0.13);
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

        Dial.color(dc, Graphics.COLOR_LT_GRAY);
        Dial.text(dc, 0.5, 0.21, font, temperature);
        Dial.text(dc, 0.5, 0.37, font, pressure);
    }

    // Pascals, null without a barometer.
    private function stationPressure() as Float? {
        var activity = Activity.getActivityInfo();
        if (activity == null) {
            return null;
        }
        return activity.ambientPressure;
    }

    // Four decimals are about 11 meters.
    private function coordinate(value as Double, positive as String, negative as String) as String {
        return value.abs().format("%.4f") + "° " + (value < 0 ? negative : positive);
    }
}

// BACK returns to Tactical, a hold to the watch face.
class PositionDelegate extends ToolDelegate {
    private var _view as PositionView;

    function initialize(view as PositionView) {
        ToolDelegate.initialize();
        _view = view;
    }

    function onKey(keyEvent as KeyEvent) as Boolean {
        if (keyEvent.getKey() == WatchUi.KEY_ENTER) {
            _view.measure();
            return true;
        }
        return ToolDelegate.onKey(keyEvent);
    }
}
