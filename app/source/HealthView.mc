import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

// Counts another person's pulse or breaths. Two ways, without choosing one:
// - Count in your head. The watch vibrates and turns yellow at 15, 30 and 60
//   seconds, with the number to multiply by. Until then it shows no number: one that
//   counts seconds gets in the way of the one in your head.
// - Press START on every beat. After four presses the rate itself appears, in a
//   heart that beats in the rhythm of the presses: compare it with the pulse under
//   your finger. It is yellow, like everything about the other person; your own heart
//   is green or red.
// UP makes it a timer of 15 or 20 minutes, for example until the next look at a wound.
// The number and the marks at the edge are the time left.
class HealthView extends ToolView {
    private const YELLOW = Countdown.YELLOW;
    private const DIM_YELLOW = 0xAAAA00;
    private const DARK_YELLOW = 0x555500;
    private const SECONDS_HAND = [0.11, 0.44, 0.045] as Array<Float>; // See Dial.hand().
    private const TRAIL = 15; // The light behind the hand fades over this many seconds.
    private const CUE_SECONDS = 2;
    private const MARKS = [15, 30, 60] as Array<Number>;
    // Gaps between two beats that can be real: 240 to 6 per minute.
    private const MIN_GAP_MS = 250;
    private const MAX_GAP_MS = 10000;
    private const BEATS_KEPT = 8;
    private const BEATS_NEEDED = 4;
    private const SLOWEST_HEART = 40; // Per minute. Anything slower is breathing.
    // UP takes the next length as long as its sign is there. Later a first press brings the
    // sign back, so that a sleeve cannot end what is running.
    private const CHOOSE_MS = 15000;
    // During a long timer the rate makes room for the time left again.
    private const RATE_KEPT_MS = 30000;

    private var _length as Number = Countdown.MINUTE; // Seconds, of the next start.
    private var _choosingSince as Number?;
    // The pulse count. The long timer is in Countdown.
    private var _startedAt as Number?;
    private var _elapsed as Number = 0; // milliseconds
    private var _nextMark as Number = 0;
    private var _lastSecond as Number = -1;
    private var _beats as Array<Number> = [] as Array<Number>;
    private var _rate as Number?;
    private var _gap as Number = MAX_GAP_MS;
    private var _beating as Boolean = false;

    private var _autoStart as Boolean;

    // autoStart: begin counting as soon as the screen appears.
    function initialize(autoStart as Boolean) {
        ToolView.initialize(50);
        _autoStart = autoStart;
        if (Countdown.length > 0) {
            _length = Countdown.length;
        }
    }

    function onShow() as Void {
        ToolView.onShow();
        if (_autoStart) {
            _autoStart = false;
            start();
        }
    }

    // Another tool takes over. The long timer goes on.
    function stop() as Void {
        _startedAt = null;
        if (Countdown.isOver()) {
            Countdown.stop();
        }
    }

    function isRunning() as Boolean {
        return _startedAt != null || Countdown.isRunning();
    }

    // The screen that waits for a start.
    function isIdle() as Boolean {
        return !isRunning() && !Countdown.isOver() && _elapsed == 0 && _beats.size() == 0;
    }

    // Counts the pulse, or starts the long timer again.
    function start() as Void {
        begin(_length);
    }

    private function begin(seconds as Number) as Void {
        var now = System.getTimer();
        _length = seconds;
        _choosingSince = now;
        Tools.usedAt = now;
        _elapsed = 0;
        _nextMark = 0;
        _lastSecond = -1;
        forgetBeats();
        if (seconds == Countdown.MINUTE) {
            Countdown.stop();
            _startedAt = now;
        } else {
            _startedAt = null;
            Countdown.start(seconds);
        }
        // One buzz for 1 minute, two for 15, three for 20: you need not look.
        Tools.buzzes(Countdown.LENGTHS.indexOf(seconds) + 1, 200);
        Tools.light();
        WatchUi.requestUpdate();
    }

    // UP: the next length, which starts at once.
    function chooseLength() as Void {
        if (Countdown.isOver()) {
            Countdown.stop();
            forgetBeats();
            WatchUi.requestUpdate();
        } else if (isRunning() && !isChoosing()) {
            _choosingSince = System.getTimer();
            WatchUi.requestUpdate();
        } else {
            var lengths = Countdown.LENGTHS;
            begin(lengths[(lengths.indexOf(_length) + 1) % lengths.size()]);
        }
    }

    private function isChoosing() as Boolean {
        var since = _choosingSince;
        return since != null && System.getTimer() - since < CHOOSE_MS;
    }

    // START: a beat while counting, also when the time runs out in between. Otherwise a
    // new start, also after the long timer.
    function press() as Void {
        var last = _beats.size() - 1;
        var isBeat = last >= 0 && System.getTimer() - _beats[last] < MAX_GAP_MS;
        if (isRunning() || isBeat) {
            if (Countdown.isOver()) {
                Countdown.stop();
            }
            addBeat();
        } else {
            start();
        }
    }

    private function forgetBeats() as Void {
        _beats = [] as Array<Number>;
        _rate = null;
        _beating = false;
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
                forgetBeats();
            }
        }
        _beats.add(now);
        if (_beats.size() > BEATS_KEPT) {
            _beats = _beats.slice(1, null) as Array<Number>;
        }
        if (_beats.size() >= BEATS_NEEDED) {
            var gap = middleGap();
            _gap = gap.toNumber();
            _rate = Math.round(60000.0 / gap).toNumber();
        }
        _beating = isBeating();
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

    // Their heart beats from the last press on, a third of the time, as a real one
    // does. It stands still as soon as a press would no longer count as the next beat:
    // it must not look as if the watch still felt it.
    private function isBeating() as Boolean {
        var rate = _rate;
        if (rate == null || rate < SLOWEST_HEART) {
            return false;
        }
        var since = System.getTimer() - _beats[_beats.size() - 1];
        return since < MAX_GAP_MS && since % _gap * 3 < _gap;
    }

    // Redraws only for a new second or a beat, which leaves the watch free to notice
    // each press at the right moment.
    function tick() as Void {
        var now = System.getTimer();
        var beating = isBeating();
        if (beating != _beating) {
            _beating = beating;
            WatchUi.requestUpdate();
        }
        var startedAt = _startedAt;
        if (startedAt != null) {
            count(now - startedAt);
            return;
        }
        // Old presses make room for the time left. A rate stays if nothing else runs.
        var last = _beats.size() - 1;
        if (last >= 0 && now - _beats[last] > RATE_KEPT_MS && (_rate == null || Countdown.isRunning())) {
            forgetBeats();
            WatchUi.requestUpdate();
        }
        if (Countdown.length > 0 && Countdown.left() != _lastSecond) {
            _lastSecond = Countdown.left();
            WatchUi.requestUpdate();
        }
    }

    // It is over here, whoever was on the screen.
    function timeUp() as Void {
        leaveClock();
        Countdown.call();
    }

    private function count(elapsed as Number) as Void {
        _elapsed = elapsed;
        var late = _elapsed - MARKS[_nextMark] * 1000;
        if (late >= 0) {
            _nextMark++;
            var last = _nextMark == MARKS.size();
            // Whoever has the rate already needs no signal to multiply. And a late one,
            // after something else had the screen, would give a wrong count: better
            // none, and at the end the sign for "start" again.
            var known = _rate != null;
            var onTime = late < 500;
            if (onTime && !known) {
                Tools.buzz(100, last ? 1200 : 600);
            }
            if (last) {
                _elapsed = onTime || known ? 60000 : 0;
                _startedAt = null;
            }
        }
        if (_elapsed / 1000 != _lastSecond) {
            _lastSecond = _elapsed / 1000;
            Tools.light();
            WatchUi.requestUpdate();
        }
    }

    function draw(dc as Dc) as Void {
        var seconds = _elapsed / 1000;
        var rate = _rate;
        var multiplier = currentMultiplier(seconds);
        var hasSign = isRunning() && isChoosing();

        if (Countdown.isOver()) {
            Dial.shout(dc, Dial.duration(_length), "00:00", 0.80, YELLOW);
            return;
        }
        Countdown.drawLeft(dc, hasSign);
        if (rate != null) {
            drawRate(dc, rate);
        } else if (multiplier != null) {
            Dial.shout(dc, "x" + multiplier, "x4", 0.70, YELLOW);
            return;
        } else if (isIdle()) {
            drawWaiting(dc);
        } else if (_startedAt == null && _elapsed == 0) {
            // The long timer, or presses that go on after its end.
            Dial.color(dc, Graphics.COLOR_WHITE);
            Dial.text(dc, 0.5, 0.5, Dial.fitNumber(dc, "00:00", 0.66, 0.28, Dial.REGULAR),
                Dial.duration(Countdown.left()));
            drawBeats(dc, _beats.size(), 0.75);
        } else {
            drawSeconds(dc, seconds, hasSign);
            // On the side where the hand is not.
            drawBeats(dc, _beats.size(), seconds < 15 || seconds >= 45 ? 0.68 : 0.32);
        }
        if (hasSign) {
            Dial.color(dc, Graphics.COLOR_WHITE);
            Signs.longer(dc);
        }
    }

    // What START starts, and the signs beside both buttons.
    private function drawWaiting(dc as Dc) as Void {
        Dial.ring(dc, Graphics.COLOR_DK_GRAY, Dial.THIN);
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.5, 0.5, Dial.fitNumber(dc, "00:00", 0.42, Dial.UPPER_HEIGHT, Dial.REGULAR),
            Dial.duration(_length));
        Signs.go(dc);
        Signs.longer(dc);
    }

    private function drawRate(dc as Dc, rate as Number) as Void {
        if (rate < SLOWEST_HEART) {
            Dial.ring(dc, YELLOW, Dial.THIN);
            Dial.color(dc, YELLOW);
            Dial.text(dc, 0.5, 0.5, Dial.fitNumber(dc, "00", 0.40, 0.22, Dial.REGULAR), rate.toString());
            return;
        }
        // A thin line, and with every beat a bright one that glows.
        if (_beating) {
            Dial.color(dc, DARK_YELLOW);
            Dial.heart(dc, 0.5, 0.52, 0.72, 0.075);
        }
        Dial.color(dc, _beating ? YELLOW : DIM_YELLOW);
        Dial.heart(dc, 0.5, 0.52, 0.72, _beating ? 0.036 : 0.022);
        Dial.color(dc, YELLOW);
        if (rate < 100) {
            Dial.text(dc, 0.5, 0.465, Dial.fitNumber(dc, "00", 0.42, 0.26, Dial.REGULAR), rate.toString());
        } else {
            Dial.text(dc, 0.5, 0.455, Dial.fitNumber(dc, "000", 0.47, 0.215, Dial.REGULAR), rate.toString());
        }
    }

    // The hand leaves a trail of light on the seconds that are over. The three thick marks
    // are where the yellow signals come.
    private function drawSeconds(dc as Dc, seconds as Number, hasSign as Boolean) as Void {
        for (var i = 1; i <= seconds; i++) {
            if (hasSign && Dial.apart(i * 6, Signs.UP) < 13) {
                continue; // The sign beside UP stands here.
            }
            Dial.light(dc, Dial.YELLOW, seconds - i, TRAIL);
            if (i % 5 == 0) {
                Dial.bar(dc, i * 6, 0.43, 0.50, 0.026);
            } else {
                Dial.bar(dc, i * 6, 0.45, 0.50, 0.020);
            }
        }
        Dial.color(dc, DIM_YELLOW);
        for (var i = 0; i < 3; i++) {
            Dial.bar(dc, i * 90, 0.42, 0.50, 0.045);
        }
        Dial.hand(dc, seconds * 6, SECONDS_HAND, YELLOW);
        Dial.hub(dc, YELLOW);
    }

    // Three lamps, one lit for each press noticed so far. The fourth press brings the
    // rate. They come with the first press.
    private function drawBeats(dc as Dc, beats as Number, height as Float) as Void {
        if (beats == 0) {
            return;
        }
        var w = dc.getWidth();
        var y = dc.getHeight() * height;
        for (var i = 0; i < 3; i++) {
            var x = w * (0.37 + i * 0.13);
            var isLit = i < beats;
            Dial.color(dc, isLit ? Graphics.COLOR_WHITE : Graphics.COLOR_DK_GRAY);
            dc.fillCircle(x, y, w * 0.048);
            if (!isLit) {
                Dial.color(dc, Graphics.COLOR_BLACK);
                dc.fillCircle(x, y, w * 0.034);
            }
        }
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
}

// Touch only starts the first count. After that rain or a sleeve must not add a
// beat, wipe the result or close a running count: that takes a button, which
// you can feel.
class HealthDelegate extends ToolDelegate {
    private var _view as HealthView;

    function initialize(view as HealthView) {
        ToolDelegate.initialize(Tools.PULSE, view);
        _view = view;
    }

    function act() as Void {
        _view.press();
    }

    function up() as Void {
        _view.chooseLength();
    }

    // After the end of the long timer: back to where you were.
    function back() as Boolean {
        if (ToolDelegate.back()) {
            return true;
        }
        _view.stop();
        return Tools.resume();
    }

    function step(by as Number) as Void {
        _view.stop();
        ToolDelegate.step(by);
    }

    function onTap(clickEvent as ClickEvent) as Boolean {
        if (_view.isIdle()) {
            _view.start();
        }
        return true;
    }

    function onSwipe(swipeEvent as SwipeEvent) as Boolean {
        return _view.isIdle() ? ToolDelegate.onSwipe(swipeEvent) : true;
    }
}
