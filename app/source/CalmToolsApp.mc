import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class CalmToolsApp extends Application.AppBase {
    // Complication ids from resources/complications/complications.xml. The other
    // one opens the pulse count, which is also what every other way in does.
    private const TACTICAL_ID = 0;

    private var _tool as Tools.Tool = Tools.PULSE;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        if (state != null) {
            var id = state[:launchedFromComplication];
            if (id instanceof Number && id == TACTICAL_ID) {
                _tool = Tools.TACTICAL;
            }
        }
    }

    // The pulse count comes first and starts at once: it is the urgent one, and with
    // Calm Tools on top of the app list two presses of START are enough.
    function getInitialView() as [Views] or [Views, InputDelegates] {
        return Tools.open(_tool, true);
    }
}
