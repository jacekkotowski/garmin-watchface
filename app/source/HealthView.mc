import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

// Counts another person's pulse or breaths. Two ways, without choosing one:
// - Count in your head. The watch vibrates and turns yellow at 15, 30 and 60
//   seconds, with the number to multiply by.
// - Press START on every beat. After four presses the rate itself appears.
class HealthView extends ToolView {
    private const YELLOW = 0xFFFF00;
    private const CUE_SECONDS = 2;
    private const MARKS = [15, 30, 60] as Array<Number>;
    // Gaps between two beats that can be real: 240 to 6 per minute.
    private const MIN_GAP_MS = 250;
    private const MAX_GAP_MS = 10000;
    private const BEATS_KEPT = 8;
    private const BEATS_NEEDED = 4;

    private var _startedAt as Number?;
    private var _elapsed as Number = 0; // milliseconds
    private var _nextMark as Number = 0;
    private var _lastSecond as Number = -1;
    private var _beats as Array<Number> = [] as Array<Number>;
    private var _rate as Number?;

    private var _autoStart as Boolean;

    // autoStart: begin counting as soon as the screen appears.
    function initialize(autoStart as Boolean) {
        ToolView.initialize(100);
        _autoStart = autoStart;
    }

    function onShow() as Void {
        ToolView.onShow();
        if (_autoStart) {
            _autoStart = false;
            start();
        }
    }

    // A message from the phone may cover the screen. The count goes on behind it.
    function onHide() as Void {
        if (!isRunning()) {
            ToolView.onHide();
        }
    }

    function stop() as Void {
        _startedAt = null;
        ToolView.onHide();
    }

    function isRunning() as Boolean {
        return _startedAt != null;
    }

    // Nothing counted yet.
    function isIdle() as Boolean {
        return _startedAt == null && _elapsed == 0;
    }

    function start() as Void {
        _startedAt = System.getTimer();
        Tools.usedAt = System.getTimer();
        _elapsed = 0;
        _nextMark = 0;
        _lastSecond = -1;
        _beats = [] as Array<Number>;
        _rate = null;
        Tools.buzz(100, 200);
        WatchUi.requestUpdate();
    }

    // START: a beat while counting, also when the minute runs out in between.
    // Otherwise a new count.
    function press() as Void {
        var last = _beats.size() - 1;
        if (isRunning() || (last >= 0 && System.getTimer() - _beats[last] < MAX_GAP_MS)) {
            addBeat();
        } else {
            start();
        }
    }

    private function addBeat() as Void {
        var now = System.getTimer();
        var last = _beats.size() - 1;
        if (last >= 0) {
            var gap = now - _beats[last];
            if (gap < MIN_GAP_MS) {
                return;
            }
            if (gap > MAX_GAP_MS) {
                // A new series, perhaps another person: the old rate must go.
                _beats = [] as Array<Number>;
                _rate = null;
            }
        }
        _beats.add(now);
        if (_beats.size() > BEATS_KEPT) {
            _beats = _beats.slice(1, null) as Array<Number>;
        }
        if (_beats.size() >= BEATS_NEEDED) {
            _rate = Math.round(60000.0 / middleGap()).toNumber();
        }
        WatchUi.requestUpdate();
    }

    // Median of the gaps between the last beats: one missed or late press does
    // not change it, as it would an average.
    private function middleGap() as Float {
        var gaps = [] as Array<Number>;
        for (var i = 1; i < _beats.size(); i++) {
            var gap = _beats[i] - _beats[i - 1];
            var at = 0;
            while (at < gaps.size() && gaps[at] < gap) {
                at++;
            }
            var longer = gaps.slice(at, null) as Array<Number>;
            gaps = gaps.slice(0, at) as Array<Number>;
            gaps.add(gap);
            gaps.addAll(longer);
        }
        var n = gaps.size();
        return (gaps[(n - 1) / 2] + gaps[n / 2]) / 2.0;
    }

    // Redraws only once a second, which leaves the watch free to notice each press
    // at the right moment.
    function tick() as Void {
        var startedAt = _startedAt;
        if (startedAt == null) {
            return;
        }
        _elapsed = System.getTimer() - startedAt;
        var late = _elapsed - MARKS[_nextMark] * 1000;
        if (late >= 0) {
            _nextMark++;
            var last = _nextMark == MARKS.size();
            // A late signal, after something else had the screen, would give a wrong
            // count: better none, and at the end the sign for "start" again.
            var onTime = late < 500;
            if (onTime) {
                Tools.buzz(100, last ? 1200 : 600);
            }
            if (last) {
                _elapsed = onTime ? 60000 : 0;
                _startedAt = null;
            }
        }
        if (_elapsed / 1000 != _lastSecond) {
            _lastSecond = _elapsed / 1000;
            keepLightOn();
            WatchUi.requestUpdate();
        }
    }

    function onUpdate(dc as Dc) as Void {
        Dial.clear(dc);
        var seconds = _elapsed / 1000;
        var rate = _rate;
        var multiplier = currentMultiplier(seconds);

        if (multiplier != null && rate == null) {
            // Too big to miss from the corner of the eye.
            Dial.color(dc, YELLOW);
            dc.fillCircle(dc.getWidth() / 2, dc.getHeight() / 2, dc.getWidth() / 2);
            Dial.color(dc, Graphics.COLOR_BLACK);
            Dial.text(dc, 0.5, 0.5, Dial.fitText(dc, "x4", 0.80, 0.42, Dial.BOLD), "x" + multiplier);
            return;
        }

        drawSeconds(dc, seconds * 6);
        Dial.color(dc, Graphics.COLOR_WHITE);
        if (rate != null) {
            Dial.text(dc, 0.5, 0.44, Dial.fitNumber(dc, "000", 0.60, 0.30, Dial.REGULAR), rate.toString());
            Dial.color(dc, Graphics.COLOR_LT_GRAY);
            Dial.text(dc, 0.5, 0.70, Dial.fitText(dc, "/min", 0.36, 0.13, Dial.REGULAR), "/min");
        } else if (isIdle()) {
            // The sign for "start".
            var w = dc.getWidth();
            dc.fillPolygon([[w * 0.377, w * 0.33], [w * 0.69, w * 0.5], [w * 0.377, w * 0.67]] as Array<Graphics.Point2D>);
        } else {
            var beats = _beats.size();
            Dial.text(dc, 0.5, beats == 0 ? 0.5 : 0.46, Dial.fitNumber(dc, "00", 0.56, 0.34, Dial.REGULAR),
                seconds.toString());
            // One dot for each beat noticed so far.
            for (var i = 0; i < beats; i++) {
                dc.fillCircle(dc.getWidth() * (0.41 + i * 0.09), dc.getHeight() * 0.74, dc.getWidth() * 0.032);
            }
        }
    }

    // Elapsed time fills the edge like a pie, with a second hand in front.
    private function drawSeconds(dc as Dc, angle as Number) as Void {
        Dial.color(dc, 0x0055AA);
        Dial.band(dc, 0, angle, 0.40, 0.50);
        Dial.color(dc, Graphics.COLOR_LT_GRAY);
        for (var i = 0; i < 12; i++) {
            Dial.bar(dc, i * 30, i % 3 == 0 ? 0.42 : 0.45, 0.50, i % 3 == 0 ? 0.04 : 0.025);
        }
        Dial.color(dc, YELLOW);
        Dial.bar(dc, angle, 0.38, 0.50, 0.05);
    }

    // Only shown right at the mark; afterwards the multiplier would be wrong.
    private function currentMultiplier(seconds as Number) as Number? {
        for (var i = 0; i < _nextMark; i++) {
            if (seconds >= MARKS[i] && seconds < MARKS[i] + CUE_SECONDS) {
                return 60 / MARKS[i];
            }
        }
        return null;
    }

    private function keepLightOn() as Void {
        try {
            Attention.backlight(true);
        } catch (e) {
            // AMOLED watches refuse after about a minute. The count goes on.
            System.println("Backlight limit reached");
        }
    }
}

// Touch only starts the first count. After that rain or a sleeve must not add a
// beat, wipe the result or close a running count: that takes a button, which
// you can feel.
class HealthDelegate extends ToolDelegate {
    private var _view as HealthView;

    function initialize(view as HealthView) {
        ToolDelegate.initialize(Tools.PULSE);
        _view = view;
    }

    function act() as Void {
        _view.press();
    }

    function leave() as Void {
        _view.stop();
    }

    function onTap(clickEvent as ClickEvent) as Boolean {
        if (_view.isIdle()) {
            _view.start();
        }
        return true;
    }

    function onHold(clickEvent as ClickEvent) as Boolean {
        return _view.isRunning() ? true : ToolDelegate.onHold(clickEvent);
    }

    function onSwipe(swipeEvent as SwipeEvent) as Boolean {
        return _view.isIdle() ? ToolDelegate.onSwipe(swipeEvent) : true;
    }
}
