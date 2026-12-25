import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The same rules in every tool, all of them possible with gloves:
//   UP, DOWN -> previous and next tool. Pulse and Position use UP themselves.
//   START    -> does what this tool is for
//   BACK     -> back to the watch face, like holding the screen
class ToolDelegate extends WatchUi.BehaviorDelegate {
    // The hold that opened the app may still be going on when it starts.
    private const IGNORE_HOLD_MS = 1500;

    private var _tool as Tools.Tool;
    private var _view as ToolView;
    private var _openedAt as Number;

    function initialize(tool as Tools.Tool, view as ToolView) {
        BehaviorDelegate.initialize();
        _tool = tool;
        _view = view;
        _openedAt = System.getTimer();
        Tools.usedAt = _openedAt;
    }

    // What START does.
    function act() as Void {
    }

    function up() as Void {
        step(-1);
    }

    function down() as Void {
        step(1);
    }

    // False: leave the app.
    function back() as Boolean {
        return _view.back();
    }

    // Another tool takes over.
    function step(by as Number) as Void {
        Tools.step(_tool, by);
    }

    function onKey(keyEvent as KeyEvent) as Boolean {
        Tools.usedAt = System.getTimer();
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_ESC) {
            return back();
        }
        if (key == WatchUi.KEY_ENTER) {
            _view.leaveClock();
            act();
            return true;
        }
        if (key == WatchUi.KEY_UP || key == WatchUi.KEY_DOWN) {
            // The first press only takes the time of day away.
            if (!_view.leaveClock()) {
                if (key == WatchUi.KEY_UP) {
                    up();
                } else {
                    down();
                }
            }
            return true;
        }
        return false;
    }

    function onHold(clickEvent as ClickEvent) as Boolean {
        if (!_view.isRunning() && System.getTimer() - _openedAt > IGNORE_HOLD_MS) {
            System.exit();
        }
        return true;
    }

    // Swipes do nothing, so that a sleeve cannot change the page. To the right means BACK,
    // but not while you count on the tool.
    function onSwipe(swipeEvent as SwipeEvent) as Boolean {
        return _view.isRunning() || _view.staysOpen() || swipeEvent.getDirection() != WatchUi.SWIPE_RIGHT;
    }
}
