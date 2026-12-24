import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class CalmToolsApp extends Application.AppBase {
    // Complication ids from resources/complications/complications.xml.
    private const COMPASS_ID = 0;

    private var _openCompass as Boolean = false;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        if (state != null) {
            var id = state[:launchedFromComplication];
            if (id instanceof Number && id == COMPASS_ID) {
                _openCompass = true;
            }
        }
    }

    // Opened from the app list, the pulse timer comes first: it is the urgent one.
    function getInitialView() as [Views] or [Views, InputDelegates] {
        if (_openCompass) {
            return [new CompassView(), new CompassDelegate()];
        }
        var pulse = new PulseView();
        return [pulse, new PulseDelegate(pulse)];
    }
}
