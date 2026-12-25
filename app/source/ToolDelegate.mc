import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The same rules in every tool, all of them possible with gloves:
//   UP, DOWN -> previous and next tool
//   START    -> does what this tool is for
//   BACK     -> back to the watch face, like holding the screen
class ToolDelegate extends WatchUi.BehaviorDelegate {
    // The hold that opened the app may still be going on when it starts.
    private const IGNORE_HOLD_MS = 1500;

    private var _tool as Tools.Tool;
    private var _openedAt as Number;

    function initialize(tool as Tools.Tool) {
        BehaviorDelegate.initialize();
        _tool = tool;
        _openedAt = System.getTimer();
        Tools.usedAt = _openedAt;
    }

    // What START does.
    function act() as Void {
    }

    // Called before another tool takes over.
    function leave() as Void {
    }

    function onKey(keyEvent as KeyEvent) as Boolean {
        Tools.usedAt = System.getTimer();
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_ENTER) {
            act();
            return true;
        }
        if (key == WatchUi.KEY_UP || key == WatchUi.KEY_DOWN) {
            leave();
            Tools.step(_tool, key == WatchUi.KEY_UP ? -1 : 1);
            return true;
        }
        return false;
    }

    function onHold(clickEvent as ClickEvent) as Boolean {
        if (System.getTimer() - _openedAt > IGNORE_HOLD_MS) {
            System.exit();
        }
        return true;
    }

    // Swipes do nothing, so that a sleeve cannot change the page.
    function onSwipe(swipeEvent as SwipeEvent) as Boolean {
        return swipeEvent.getDirection() != WatchUi.SWIPE_RIGHT;
    }
}
