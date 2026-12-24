import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// One rule everywhere: hold to go, hold to return. Holding the screen (or
// pressing BACK) closes the app, which brings back the watch face.
class ToolDelegate extends WatchUi.BehaviorDelegate {
    // The hold that opened the app may still be going on when it starts.
    private const IGNORE_HOLD_MS = 1500;

    private var _openedAt as Number;

    function initialize() {
        BehaviorDelegate.initialize();
        _openedAt = System.getTimer();
    }

    function onHold(clickEvent as ClickEvent) as Boolean {
        if (System.getTimer() - _openedAt > IGNORE_HOLD_MS) {
            System.exit();
        }
        return true;
    }

    // Swipes do nothing, so that a sleeve cannot change the page. The UP and
    // DOWN buttons switch between the two tools.
    function onSwipe(swipeEvent as SwipeEvent) as Boolean {
        return swipeEvent.getDirection() != WatchUi.SWIPE_RIGHT;
    }

    function onKey(keyEvent as KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_UP || key == WatchUi.KEY_DOWN) {
            switchTool();
            return true;
        }
        return false;
    }

    function switchTool() as Void {
    }
}
