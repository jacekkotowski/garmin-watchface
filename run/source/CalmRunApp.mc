import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class CalmRunApp extends Application.AppBase {
    private var _workout as Workout;

    function initialize() {
        AppBase.initialize();
        _workout = new Workout();
    }

    function onStart(state as Dictionary?) as Void {
        _workout.prepare();
    }

    function onStop(state as Dictionary?) as Void {
        _workout.close();
    }

    // Something else has the screen. A recording and its clock go on.
    function onInactive(state as Dictionary?) as Void {
        Signals.allowed = false;
    }

    function onActive(state as Dictionary?) as Void {
        Signals.allowed = true;
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new SetView(_workout);
        return [view, new SetDelegate(view)];
    }
}
