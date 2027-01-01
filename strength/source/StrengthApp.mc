import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class StrengthApp extends Application.AppBase {
    private var _view as StrengthView?;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new StrengthView();
        _view = view;
        return [view, new StrengthDelegate(view)];
    }

    // Closed in the middle of a session for any reason: what was done counts.
    function onStop(state as Dictionary?) as Void {
        var view = _view;
        if (view != null) {
            view.close();
        }
    }

    function onInactive(state as Dictionary?) as Void {
        Signals.allowed = false;
    }

    function onActive(state as Dictionary?) as Void {
        Signals.allowed = true;
    }
}
