import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Sensor;
import Toybox.System;
import Toybox.WatchUi;

// Bearing and wind. The top of the watch is the direction you aim at, and has a
// fixed white pointer. The blue arrow points outward, to where the wind comes from
// relative to that aim; the blue number is its speed. No wind, no arrow. The red
// pointer is north. Only the compass marks near the aim are lit.
// START marks the present direction in green. When you face it again, the whole
// edge turns green and the watch vibrates.
class TacticalView extends ToolView {
    private const WIND_COLOR = 0x00AAFF;
    private const MARK_COLOR = 0x00AA00;
    // On course within 3 degrees, lost again beyond 6, so that it does not flicker.
    private const ON_COURSE = 3;
    private const OFF_COURSE = 6;
    // The number and the arrows move only when the direction has changed by this many
    // degrees, so they stand still when you do. They are never more than 1 off.
    private const STILL = 2;
    private const CALM = 0.5; // Meters per second, shown as 0.
    private const LIT = 33; // Degrees to both sides of the aim with compass marks.
    private const WARM_UP_MS = 3000; // The compass may need a moment.
    private const READ_WIND_MS = 60000;
    // Pointers from the inside out, as pairs [radius, half width]. The red one is the
    // longest, so that it still shows below the white one when you aim north.
    private const AIM = [[0.38, 0.019], [0.426, 0.034], [0.50, 0.0]] as Array<Array<Float> >;
    private const NORTH = [[0.33, 0.025], [0.395, 0.045], [0.50, 0.0]] as Array<Array<Float> >;
    // With a notched back, so that it reads in one direction only.
    private const WIND = [[0.375, 0.0], [0.326, 0.075], [0.49, 0.0]] as Array<Array<Float> >;

    private var _shownAt as Number = 0;
    private var _heading as Number?;
    private var _shown as Number?;
    private var _onCourse as Boolean = false;
    private var _windReadAt as Number = 0;
    private var _windFrom as Number?;
    private var _windSpeed as Float?;

    function initialize() {
        ToolView.initialize(200);
    }

    function onShow() as Void {
        _shownAt = System.getTimer();
        _heading = readHeading();
        _shown = _heading;
        readWind();
        ToolView.onShow();
    }

    function toggleMark() as Void {
        if (Tools.mark == null && _heading == null) {
            return; // No direction to mark yet.
        }
        Tools.mark = Tools.mark == null ? _heading : null;
        _onCourse = true;
        Tools.buzz(100, 100);
        WatchUi.requestUpdate();
    }

    private function readWind() as Void {
        _windReadAt = System.getTimer();
        var now = WeatherNow.read();
        var speed = now == null ? null : now.windSpeed;
        _windSpeed = speed;
        _windFrom = now == null || (speed != null && speed < CALM) ? null : now.windBearing;
    }

    function tick() as Void {
        if (System.getTimer() - _windReadAt > READ_WIND_MS) {
            readWind();
        }
        var heading = readHeading();
        var shown = _shown;
        _heading = heading;
        if (heading == null || shown == null || difference(heading, shown).abs() >= STILL) {
            _shown = heading;
        }
        var turn = turnToMark();
        if (turn != null) {
            if (!_onCourse && turn.abs() <= ON_COURSE) {
                _onCourse = true;
                Tools.buzz(100, 200);
            } else if (turn.abs() > OFF_COURSE) {
                _onCourse = false;
            }
        }
        WatchUi.requestUpdate();
    }

    // 0..359, null without a compass.
    private function readHeading() as Number? {
        var radians = Sensor.getInfo().heading;
        if (radians == null) {
            return null;
        }
        var heading = Math.round(Math.toDegrees(radians)).toNumber() % 360;
        return heading < 0 ? heading + 360 : heading;
    }

    // Degrees from the aim to the marked direction: -180..179, null without a mark.
    private function turnToMark() as Number? {
        var mark = Tools.mark;
        var heading = _heading;
        return mark == null || heading == null ? null : difference(mark, heading);
    }

    // The shorter way from one direction to another: -180..179.
    private function difference(to as Number, from as Number) as Number {
        return (to - from + 540) % 360 - 180;
    }

    function onUpdate(dc as Dc) as Void {
        Dial.clear(dc);
        var heading = _shown;
        if (heading != null) {
            drawRose(dc, heading);
            drawMark(dc);
            // Three digits, as bearings are spoken.
            Dial.color(dc, Graphics.COLOR_WHITE);
            Dial.text(dc, 0.5, 0.46, Dial.fitNumber(dc, "000", 0.56, 0.25, Dial.REGULAR), heading.format("%03d"));
            drawPointer(dc, -heading, NORTH, Graphics.COLOR_RED);
            var windFrom = _windFrom;
            if (windFrom != null) {
                drawPointer(dc, windFrom - heading, WIND, WIND_COLOR);
            }
            drawPointer(dc, 0, AIM, Graphics.COLOR_WHITE);
        } else if (System.getTimer() - _shownAt > WARM_UP_MS) {
            Dial.color(dc, Graphics.COLOR_LT_GRAY);
            Dial.text(dc, 0.5, 0.46, Dial.fitText(dc, "No compass", 0.80, 0.16, Dial.REGULAR), "No compass");
        }
        drawWindSpeed(dc);
    }

    // Thin marks every 5 degrees, thick ones every 30, brighter the nearer to the aim.
    // On course the green edge says it all.
    private function drawRose(dc as Dc, heading as Number) as Void {
        if (Tools.mark != null && _onCourse) {
            return;
        }
        var rest = heading % 5;
        for (var i = -30; i <= 35; i += 5) {
            var turn = i - rest;
            var away = turn.abs();
            if (away > LIT) {
                continue;
            }
            Dial.color(dc, away <= 15 ? Graphics.COLOR_WHITE
                : (away <= 30 ? Graphics.COLOR_LT_GRAY : Graphics.COLOR_DK_GRAY));
            if ((heading + turn) % 30 == 0) {
                Dial.bar(dc, turn, 0.44, 0.50, 0.022);
            } else {
                Dial.bar(dc, turn, 0.47, 0.50, 0.010);
            }
        }
    }

    private function drawMark(dc as Dc) as Void {
        var turn = turnToMark();
        if (turn == null) {
            return;
        }
        Dial.color(dc, MARK_COLOR);
        if (_onCourse) {
            Dial.band(dc, 0, 360, 0.45, 0.50);
        } else {
            Dial.band(dc, turn - 9, turn + 9, 0.42, 0.50);
        }
    }

    // On a black edge, so that two pointers never run together.
    private function drawPointer(dc as Dc, angle as Number, outline as Array<Array<Float> >, color as Number) as Void {
        Dial.color(dc, Graphics.COLOR_BLACK);
        Dial.along(dc, angle, outline, 0.012);
        Dial.color(dc, color);
        Dial.along(dc, angle, outline, 0.0);
    }

    // In m/s, or mph on a watch set to miles. No unit: it never changes.
    private function drawWindSpeed(dc as Dc) as Void {
        var speed = _windSpeed;
        if (speed == null) {
            return;
        }
        var metric = System.getDeviceSettings().distanceUnits == System.UNIT_METRIC;
        var value = Math.round(metric ? speed : speed * 2.237).toNumber().toString();
        Dial.color(dc, WIND_COLOR);
        Dial.text(dc, 0.5, 0.73, Dial.fitNumber(dc, "00", 0.26, 0.17, Dial.REGULAR), value);
    }
}

class TacticalDelegate extends ToolDelegate {
    private var _view as TacticalView;

    function initialize(view as TacticalView) {
        ToolDelegate.initialize(Tools.TACTICAL);
        _view = view;
    }

    function act() as Void {
        _view.toggleMark();
    }
}
