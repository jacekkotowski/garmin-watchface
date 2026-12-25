import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The rhythm of chest compressions: a tap on the wrist, and a beep if the sounds of the
// watch are on, 110 times a minute. The guidelines say 100 to 120. Every two minutes a long
// vibration and two arrows: change over. The marks at the edge are what is left until then.
// START begins the two minutes again. It keeps time and does nothing else.
class CprView extends ToolView {
    private const YELLOW = 0xFFFF00;
    private const DIM_YELLOW = 0xAAAA00;
    // Five ticks are one beat. So the taps come evenly.
    private const TICK_MS = 109;
    private const BEAT_MS = 545;
    private const ROUND_SECONDS = 120;
    private const CHANGE_MS = 3000;
    private const LONG_BUZZ_MS = 1000;
    private const TIME_UP_MS = 5000;

    private var _roundAt as Number?;
    private var _beatAt as Number = 0;
    private var _nextBeat as Number = 0;
    private var _isBeat as Boolean = false;
    private var _longBuzzAt as Number?; // No taps during the long vibration.
    private var _changedAt as Number?;
    private var _timeUpAt as Number?;

    function initialize() {
        ToolView.initialize(TICK_MS);
    }

    function isRunning() as Boolean {
        return true;
    }

    function isGuarded() as Boolean {
        return true;
    }

    function staysOpen() as Boolean {
        return true;
    }

    function onShow() as Void {
        ToolView.onShow();
        if (_roundAt == null) {
            _nextBeat = System.getTimer() + TICK_MS; // With the first tick.
            restart();
        }
    }

    // The beat goes on, only the two minutes begin again.
    function restart() as Void {
        _roundAt = System.getTimer();
        _changedAt = null;
        Tools.light();
        WatchUi.requestUpdate();
    }

    // The long timer says so here too, but the rhythm must not stop for it.
    function timeUp() as Void {
        if (_timeUpAt == null) {
            leaveClock();
            _timeUpAt = System.getTimer();
            Countdown.silence();
            longBuzz();
        }
    }

    function tick() as Void {
        var now = System.getTimer();
        var roundAt = _roundAt;
        if (roundAt != null && now - roundAt >= ROUND_SECONDS * 1000) {
            _roundAt = roundAt + ROUND_SECONDS * 1000;
            _changedAt = now;
            longBuzz();
        }
        // On the tick next to the beat: even, and right on average whatever the watch makes
        // of the ticks.
        if (now - _nextBeat >= -TICK_MS / 2) {
            _beatAt = now;
            _nextBeat += BEAT_MS;
            if (_nextBeat <= now) {
                _nextBeat = now + BEAT_MS; // Something held the watch up.
            }
            tap(now);
        }
        var isBeat = now - _beatAt < TICK_MS * 3 / 2;
        if (isBeat != _isBeat) {
            _isBeat = isBeat;
            WatchUi.requestUpdate();
        }
    }

    private function tap(now as Number) as Void {
        var longBuzzAt = _longBuzzAt;
        if (longBuzzAt != null && now - longBuzzAt < LONG_BUZZ_MS) {
            return;
        }
        Tools.buzz(100, 100);
        if (Attention has :playTone && System.getDeviceSettings().tonesOn) {
            Attention.playTone(Attention.TONE_KEY);
        }
    }

    private function longBuzz() as Void {
        _longBuzzAt = System.getTimer();
        Tools.buzz(100, LONG_BUZZ_MS);
        Tools.light();
        WatchUi.requestUpdate();
    }

    private function isRecent(since as Number?, milliseconds as Number) as Boolean {
        return since != null && System.getTimer() - since < milliseconds;
    }

    function draw(dc as Dc) as Void {
        if (isRecent(_timeUpAt, TIME_UP_MS)) {
            Dial.shout(dc, Dial.duration(Countdown.length), "00:00", 0.80, YELLOW);
        } else if (isRecent(_changedAt, CHANGE_MS)) {
            Dial.color(dc, YELLOW);
            dc.fillCircle(dc.getWidth() / 2, dc.getHeight() / 2, dc.getWidth() / 2);
            Dial.color(dc, Graphics.COLOR_BLACK);
            Signs.arrow(dc, 0.54, 0.36, 0.52, true);
            Signs.arrow(dc, 0.46, 0.64, 0.52, false);
        } else {
            var roundAt = _roundAt;
            var seconds = roundAt == null ? 0 : (System.getTimer() - roundAt) / 1000;
            Dial.marks(dc, 360 * seconds / ROUND_SECONDS, 360, YELLOW);
            Dial.color(dc, _isBeat ? YELLOW : DIM_YELLOW);
            Dial.heart(dc, 0.5, 0.52, 0.62, 0.022);
            if (_isBeat) {
                Dial.fullHeart(dc, 0.5, 0.52, 0.62);
            }
        }
    }
}

class CprDelegate extends ToolDelegate {
    private var _view as CprView;

    function initialize(view as CprView) {
        ToolDelegate.initialize(Tools.CPR, view);
        _view = view;
    }

    function act() as Void {
        _view.restart();
    }

    function down() as Void {
        if (Countdown.isOver()) {
            Countdown.stop(); // It was said here.
        }
        step(1);
    }
}
