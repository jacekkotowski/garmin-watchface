import Toybox.Lang;
import Toybox.WatchUi;

// Buttons only. Sweat, rain or a sleeve must not change a time or stop a run.
class ButtonDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    // True if the press was used. BACK closes the app if it was not.
    function onButton(key as Key) as Boolean {
        return false;
    }

    function onKey(keyEvent as KeyEvent) as Boolean {
        return onButton(keyEvent.getKey());
    }

    function onTap(clickEvent as ClickEvent) as Boolean {
        return true;
    }

    function onHold(clickEvent as ClickEvent) as Boolean {
        return true;
    }

    function onSwipe(swipeEvent as SwipeEvent) as Boolean {
        return true;
    }
}
