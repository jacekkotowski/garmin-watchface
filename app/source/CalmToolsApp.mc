import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class CalmToolsApp extends Application.AppBase {
    // Complication ids from resources/complications/complications.xml.
    private const TACTICAL_ID = 0;

    private var _openTactical as Boolean = false;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        if (state != null) {
            var id = state[:launchedFromComplication];
            if (id instanceof Number && id == TACTICAL_ID) {
                _openTactical = true;
            }
        }
    }

    // Opened from the app list, Health comes first: it is the urgent one.
    function getInitialView() as [Views] or [Views, InputDelegates] {
        if (_openTactical) {
            return [new TacticalView(), new TacticalDelegate()];
        }
        var health = new HealthView();
        return [health, new HealthDelegate(health)];
    }
}
