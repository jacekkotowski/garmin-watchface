import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Sensor;
import Toybox.System;
import Toybox.WatchUi;

// A direction to turn to: what Tactical and the way back have in common. The white hand is
// where the watch points, always at the top, and the marks turn with you. Off course a big
// arrow leads the shorter way round, the half of the ring on its side lights up, and five
// green marks show how far it is. On course everything is green, and the watch vibrates.
class CompassView extends ToolView {
    protected const GREEN = 0x00AA00;
    private const BRIGHT_GREEN = 0x00FF00;
    // The number and the hands move only when the direction has changed by this many
    // degrees, so they stand still when you do. They are never more than 1 off.
    private const STILL = 2;
    private const AIM_REACH = 30; // How far the white hand lights up the marks, in degrees.
    // Nearly behind you both ways are equally long. The arrow keeps its side there.
    private const BEHIND = 160;
    // Whoever walks swings the watch. Only a real turn back is worth a vibration.
    private const REALLY_OFF_MS = 2000;

    // On course within so many degrees, lost again beyond so many: no flicker.
    private var _within as Number;
    private var _beyond as Number;
    protected var _heading as Number?; // Measured.
    protected var _shown as Number?; // Steady.
    private var _isOnCourse as Boolean = false;
    private var _offSince as Number = 0;
    private var _toRight as Boolean = true;

    function initialize(within as Number, beyond as Number) {
        ToolView.initialize(200);
        _within = within;
        _beyond = beyond;
    }

    // The direction to turn to, in degrees, or null.
    function target() as Number? {
        return null;
    }

    // What stands small below the arrow.
    function number() as String? {
        return null;
    }

    // The same number large, and what belongs to it, when there is no arrow.
    function drawNumbers(dc as Dc) as Void {
    }

    // The hands below the white one.
    function drawHands(dc as Dc, heading as Number) as Void {
    }

    function onShow() as Void {
        _heading = readHeading();
        _shown = _heading;
        ToolView.onShow();
    }

    function tick() as Void {
        look();
        WatchUi.requestUpdate();
    }

    private function look() as Void {
        var heading = readHeading();
        var shown = _shown;
        _heading = heading;
        if (heading == null || shown == null || difference(heading, shown).abs() >= STILL) {
            _shown = heading;
        }
        var turn = turn();
        if (turn == null) {
            return;
        }
        var now = System.getTimer();
        if (!_isOnCourse && turn.abs() <= _within) {
            _isOnCourse = true;
            if (now - _offSince > REALLY_OFF_MS) {
                Tools.buzz(100, 200);
            }
        } else if (_isOnCourse && turn.abs() > _beyond) {
            _isOnCourse = false;
            _offSince = now;
        }
        if (turn.abs() < BEHIND) {
            _toRight = turn > 0;
        }
    }

    // The present direction was marked.
    protected function startOnCourse() as Void {
        _isOnCourse = true;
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

    // Degrees from here to the target, to the right or (negative) to the left.
    private function turn() as Number? {
        var target = target();
        var heading = _heading;
        return target == null || heading == null ? null : difference(target, heading);
    }

    // The shorter way from one direction to another: -180..179.
    private function difference(to as Number, from as Number) as Number {
        return (to - from + 540) % 360 - 180;
    }

    function draw(dc as Dc) as Void {
        var heading = _shown;
        var turn = turn();
        var isOnCourse = turn != null && _isOnCourse;
        if (heading != null) {
            drawMarks(dc, heading, turn, isOnCourse);
            drawHands(dc, heading);
            Dial.outerHand(dc, 0, Graphics.COLOR_WHITE);
        }
        Dial.ring(dc, isOnCourse ? GREEN : Graphics.COLOR_DK_GRAY as Number,
            isOnCourse ? Dial.THICK : Dial.THIN);
        if (turn != null && !isOnCourse) {
            drawArrow(dc);
        } else {
            drawNumbers(dc);
        }
    }

    // A mark every 5 degrees, a long one every 30. On course all of them are green. Off
    // course five green ones stand where the target is: turn until the white hand is there.
    private function drawMarks(dc as Dc, heading as Number, turn as Number?, isOnCourse as Boolean) as Void {
        for (var i = 0; i < 360; i += 5) {
            if (isOnCourse) {
                Dial.color(dc, GREEN);
                Dial.bar(dc, i - heading, 0.44, 0.50, 0.020);
            } else if (turn == null || Dial.apart(i - heading, turn) >= 12) {
                drawMark(dc, i, heading);
            }
        }
        if (turn != null && !isOnCourse) {
            Dial.color(dc, GREEN);
            for (var i = -8; i <= 8; i += 4) {
                Dial.bar(dc, turn + i, 0.43, 0.50, 0.018);
            }
        }
    }

    // The mark of one direction, if a hand is near enough to light it up.
    function drawMark(dc as Dc, direction as Number, heading as Number) as Void {
        var away = Dial.apart(direction, heading);
        if (away <= AIM_REACH) {
            Dial.light(dc, Dial.WHITE, away, AIM_REACH);
            Dial.mark(dc, direction - heading, direction % 30 == 0);
        }
    }

    private function drawArrow(dc as Dc) as Void {
        var w = dc.getWidth();
        Dial.color(dc, GREEN);
        dc.setPenWidth(Math.round(w * 0.034).toNumber());
        dc.drawArc(w / 2, dc.getHeight() / 2, w * Dial.RING, Graphics.ARC_CLOCKWISE,
            _toRight ? 90 : 270, _toRight ? 270 : 90);
        dc.setPenWidth(1);
        Dial.color(dc, BRIGHT_GREEN);
        Signs.arrow(dc, 0.5, 0.42, 0.34, _toRight);
        var number = number();
        if (number != null) {
            Dial.color(dc, Graphics.COLOR_WHITE);
            Dial.text(dc, 0.5, 0.63, Dial.fitNumber(dc, number.length() > 3 ? number : "000", 0.30,
                Dial.LOWER_HEIGHT, Dial.REGULAR), number);
        }
    }
}
