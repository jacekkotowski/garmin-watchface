import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// A tool on the screen. It closes when it is forgotten, and gives way to Pulse when the
// long timer is over.
class ToolView extends WatchUi.View {
    // A tool that nobody uses returns to the watch face, so that a forgotten compass
    // cannot empty the battery. Some are used for long without touching anything.
    private const FORGOTTEN_MS = 600000;
    private const STAYING_MS = 3600000;

    private var _period as Number;
    private var _isShown as Boolean = false;
    private var _clockSince as Number?; // The time of day is in front since then.

    // Milliseconds between two ticks.
    function initialize(period as Number) {
        View.initialize();
        _period = period;
    }

    // What the tool shows, on a black screen.
    function draw(dc as Dc) as Void {
    }

    function tick() as Void {
        WatchUi.requestUpdate();
    }

    // Something counts: it goes on behind a message, and touch cannot end it.
    function isRunning() as Boolean {
        return Countdown.isRunning();
    }

    // Something runs that one press of BACK must not end.
    function isGuarded() as Boolean {
        return Countdown.isRunning();
    }

    // Used for up to an hour without touching the watch.
    function staysOpen() as Boolean {
        return Tools.mark != null;
    }

    // The long timer is over, called with every tick. Pulse says so, whatever was here.
    function timeUp() as Void {
        Countdown.call();
        if (_isShown) {
            Tools.interrupted = Tools.current;
            Tools.show(Tools.PULSE);
        }
    }

    function onShow() as Void {
        _isShown = true;
        Tools.tickFor(self, _period);
    }

    function onHide() as Void {
        _isShown = false;
        if (!isRunning()) {
            Tools.rest(self);
        }
    }

    function onTick() as Void {
        if (_clockSince != null && !isClock()) {
            leaveClock();
        }
        if (Countdown.isOver()) {
            timeUp();
        }
        var limit = staysOpen() ? STAYING_MS : FORGOTTEN_MS;
        if (!Countdown.isRunning() && System.getTimer() - Tools.usedAt > limit) {
            System.exit();
        }
        tick();
    }

    function onUpdate(dc as Dc) as Void {
        Dial.clear(dc);
        if (isClock()) {
            Countdown.drawLeft(dc, false);
            Dial.clock(dc);
        } else {
            draw(dc);
        }
    }

    // BACK. While something runs the time of day comes first, for a moment. False: leave.
    function back() as Boolean {
        if (isClock() || !isGuarded()) {
            return false;
        }
        _clockSince = System.getTimer();
        WatchUi.requestUpdate();
        return true;
    }

    // True: the time of day was in front.
    function leaveClock() as Boolean {
        if (_clockSince == null) {
            return false;
        }
        _clockSince = null;
        WatchUi.requestUpdate();
        return true;
    }

    private function isClock() as Boolean {
        var since = _clockSince;
        return since != null && System.getTimer() - since < Dial.CLOCK_MS;
    }
}
