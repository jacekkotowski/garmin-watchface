import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// 60-second timer for counting another person's pulse or breaths by hand.
// It vibrates at 15, 30 and 60 seconds and shows the multiplier for each.
// It does not measure anything itself.
class HealthView extends WatchUi.View {
    private const YELLOW = 0xFFFF00;
    private const CUE_SECONDS = 2;
    private const MARKS = [15, 30, 60] as Array<Number>;

    private var _timer as Timer.Timer = new Timer.Timer();
    private var _startedAt as Number?;
    private var _elapsed as Number = 0; // milliseconds
    private var _nextMark as Number = 0;
    private var _lastSecond as Number = -1;
    private var _digitFont as Graphics.FontType = Graphics.FONT_NUMBER_MILD;

    private var _autoStart as Boolean;

    // autoStart: begin counting as soon as the screen appears.
    function initialize(autoStart as Boolean) {
        View.initialize();
        _autoStart = autoStart;
    }

    function onShow() as Void {
        if (_autoStart) {
            _autoStart = false;
            start();
        }
    }

    function onLayout(dc as Dc) as Void {
        _digitFont = Dial.fitNumber(dc, "00", 0.42, 0.25);
    }

    function onHide() as Void {
        _timer.stop();
        _startedAt = null;
    }

    function isRunning() as Boolean {
        return _startedAt != null;
    }

    function start() as Void {
        _timer.stop();
        _startedAt = System.getTimer();
        _elapsed = 0;
        _nextMark = 0;
        _lastSecond = -1;
        buzz(200);
        _timer.start(method(:onTick), 100, true);
        WatchUi.requestUpdate();
    }

    function onTick() as Void {
        var startedAt = _startedAt;
        if (startedAt == null) {
            return;
        }
        _elapsed = System.getTimer() - startedAt;
        if (_elapsed >= MARKS[_nextMark] * 1000) {
            _nextMark++;
            if (_nextMark == MARKS.size()) {
                _elapsed = 60000;
                _startedAt = null;
                _timer.stop();
                buzz(1200);
            } else {
                buzz(600);
            }
        }
        if (_elapsed / 1000 != _lastSecond) {
            _lastSecond = _elapsed / 1000;
            keepScreenOn();
        }
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        Dial.clear(dc);
        var seconds = _elapsed / 1000;
        var angle = _elapsed * 0.006;

        // Elapsed time fills the dial like a pie.
        Dial.color(dc, 0x0055AA);
        Dial.band(dc, 0, angle, 0.30, 0.50);

        Dial.color(dc, Graphics.COLOR_LT_GRAY);
        for (var i = 0; i < 12; i++) {
            Dial.bar(dc, i * 30, i % 3 == 0 ? 0.40 : 0.445, 0.50, i % 3 == 0 ? 0.04 : 0.03);
        }

        // Full-length second hand, reaching the marks.
        Dial.color(dc, YELLOW);
        Dial.bar(dc, angle, 0.28, 0.50, 0.05);

        // At each mark the middle lights up with the multiplier.
        var multiplier = currentMultiplier(seconds);
        var label = multiplier != null ? "x" + multiplier : (isRunning() ? "to " + MARKS[_nextMark] : "START");
        if (multiplier != null) {
            Dial.color(dc, YELLOW);
            dc.fillCircle(dc.getWidth() / 2, dc.getHeight() / 2, dc.getWidth() * 0.29);
            Dial.color(dc, Graphics.COLOR_BLACK);
        } else {
            Dial.color(dc, Graphics.COLOR_WHITE);
        }
        Dial.text(dc, 0.5, 0.44, _digitFont, seconds.toString());
        Dial.text(dc, 0.5, 0.68, Dial.fitText(dc, label, 0.30, 0.10), label);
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

    private function buzz(milliseconds as Number) as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(100, milliseconds)]);
        }
    }

    private function keepScreenOn() as Void {
        try {
            Attention.backlight(true);
        } catch (e) {
            // AMOLED watches refuse after about a minute. The count goes on.
            System.println("Backlight limit reached");
        }
    }
}

class HealthDelegate extends ToolDelegate {
    private var _view as HealthView;

    function initialize(view as HealthView) {
        ToolDelegate.initialize();
        _view = view;
    }

    // A touch starts the count but never restarts or closes it, so a sleeve or
    // wet screen cannot spoil a running count. The START button restarts.
    function onTap(clickEvent as ClickEvent) as Boolean {
        if (!_view.isRunning()) {
            _view.start();
        }
        return true;
    }

    function onHold(clickEvent as ClickEvent) as Boolean {
        return _view.isRunning() ? true : ToolDelegate.onHold(clickEvent);
    }

    function onSwipe(swipeEvent as SwipeEvent) as Boolean {
        return _view.isRunning() ? true : ToolDelegate.onSwipe(swipeEvent);
    }

    function onKey(keyEvent as KeyEvent) as Boolean {
        if (keyEvent.getKey() == WatchUi.KEY_ENTER) {
            _view.start();
            return true;
        }
        return _view.isRunning() && keyEvent.getKey() != WatchUi.KEY_ESC ? true : ToolDelegate.onKey(keyEvent);
    }

    function switchTool() as Void {
        WatchUi.switchToView(new TacticalView(), new TacticalDelegate(), WatchUi.SLIDE_IMMEDIATE);
    }
}
