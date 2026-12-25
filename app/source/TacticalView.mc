import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Sensor;
import Toybox.System;
import Toybox.WatchUi;

// Bearing and wind. The numbers stand in the ring: where you aim, and below it the speed
// of the wind in blue. The hands stand outside it: the white one is your aim and always
// at the top, the red one is north, and the blue one shows where the wind comes from. No
// wind, no blue hand. Each hand lights up the marks near it; the rest stays black.
// START marks the present direction in green. When you face it again, all marks and the
// ring turn green and the watch vibrates.
class TacticalView extends ToolView {
    private const WIND_COLOR = 0x00AAFF;
    private const MARK_COLOR = 0x00AA00;
    // On course within 3 degrees, lost again beyond 6, so that it does not flicker.
    private const ON_COURSE = 3;
    private const OFF_COURSE = 6;
    // The number and the hands move only when the direction has changed by this many
    // degrees, so they stand still when you do. They are never more than 1 off.
    private const STILL = 2;
    private const CALM = 0.5; // Meters per second, shown as 0.
    // How far the hands light up the marks, in degrees.
    private const AIM_REACH = 30;
    private const REACH = 14;
    private const WARM_UP_MS = 3000; // The compass may need a moment.
    private const READ_WIND_MS = 60000;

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
        var windFrom = _windFrom;
        if (heading != null) {
            drawMarks(dc, heading, windFrom);
            drawTarget(dc);
            if (isSeen(0, heading) && (windFrom == null || isSeen(0, windFrom))) {
                Dial.outerHand(dc, -heading, Graphics.COLOR_RED);
            }
            if (windFrom != null && isSeen(windFrom, heading)) {
                Dial.outerHand(dc, windFrom - heading, WIND_COLOR);
            }
            Dial.outerHand(dc, 0, Graphics.COLOR_WHITE);
        }
        var isOnCourse = Tools.mark != null && _onCourse;
        Dial.ring(dc, isOnCourse ? MARK_COLOR : Graphics.COLOR_DK_GRAY as Number,
            isOnCourse ? Dial.THICK : Dial.THIN);
        drawNumbers(dc, heading);
    }

    // A hand under another one would only leave a sliver. The marks above still say it.
    private function isSeen(below as Number, above as Number) as Boolean {
        return Dial.apart(below, above) > 3;
    }

    // Three digits, as bearings are spoken. Three dashes: the compass gives nothing.
    private function drawNumbers(dc as Dc, heading as Number?) as Void {
        var speed = _windSpeed;
        var y = speed == null ? 0.5 : Dial.UPPER;
        if (heading != null) {
            Dial.color(dc, Graphics.COLOR_WHITE);
            Dial.text(dc, 0.5, y, Dial.fitNumber(dc, "000", 0.42, Dial.UPPER_HEIGHT, Dial.REGULAR),
                heading.format("%03d"));
        } else if (System.getTimer() - _shownAt > WARM_UP_MS) {
            Dial.color(dc, Graphics.COLOR_LT_GRAY);
            Dial.text(dc, 0.5, y, Dial.fitText(dc, "---", 0.42, Dial.UPPER_HEIGHT, Dial.REGULAR), "---");
        }
        if (speed != null) {
            // In m/s, or mph on a watch set to miles. No unit: it never changes.
            var metric = System.getDeviceSettings().distanceUnits == System.UNIT_METRIC;
            var value = Math.round(metric ? speed : speed * 2.237).toNumber().toString();
            Dial.color(dc, WIND_COLOR);
            Dial.text(dc, 0.5, Dial.LOWER, Dial.fitNumber(dc, "00", 0.26, Dial.LOWER_HEIGHT, Dial.REGULAR), value);
        }
    }

    // A mark every 5 degrees, a long one every 30. They turn with you, and take the color
    // of the hand beside them. Above the white hand red still wins: that is how you see
    // north when you aim at it. On course all of them are green.
    private function drawMarks(dc as Dc, heading as Number, windFrom as Number?) as Void {
        var turn = turnToMark();
        for (var i = 0; i < 360; i += 5) {
            var angle = i - heading;
            if (turn != null && _onCourse) {
                Dial.color(dc, MARK_COLOR);
                Dial.bar(dc, angle, 0.44, 0.50, 0.020);
                continue;
            }
            if (turn != null && Dial.apart(angle, turn) < 12) {
                continue; // The marked direction stands here.
            }
            var toNorth = Dial.apart(i, 0);
            var toWind = windFrom == null ? 360 : Dial.apart(i, windFrom);
            var toAim = Dial.apart(i, heading);
            if (toNorth <= REACH && toNorth <= toWind) {
                Dial.light(dc, Dial.RED, toNorth, REACH);
            } else if (toWind <= REACH) {
                Dial.light(dc, Dial.BLUE, toWind, REACH);
            } else if (toAim <= AIM_REACH) {
                Dial.light(dc, Dial.WHITE, toAim, AIM_REACH);
            } else {
                continue;
            }
            Dial.mark(dc, angle, i % 30 == 0);
        }
    }

    // Five green marks where the marked direction is. Turn until the white hand is there.
    private function drawTarget(dc as Dc) as Void {
        var turn = turnToMark();
        if (turn == null || _onCourse) {
            return;
        }
        Dial.color(dc, MARK_COLOR);
        for (var i = -8; i <= 8; i += 4) {
            Dial.bar(dc, turn + i, 0.43, 0.50, 0.018);
        }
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
