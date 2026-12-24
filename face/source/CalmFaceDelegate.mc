import Toybox.Complications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Watch faces only receive touch-and-hold. One rule: hold to go, hold to return.
// While Weather is open, a hold anywhere returns to the time. Otherwise:
//   top third    -> Weather
//   lower left   -> Tactical: compass and wind (Calm Tools app)
//   lower right  -> Health: pulse timer (Calm Tools app)
class CalmFaceDelegate extends WatchUi.WatchFaceDelegate {
    // Must match the longLabel strings of the Calm Tools complications.
    private const TACTICAL = "Calm Tactical";
    private const HEALTH = "Calm Health";

    private var _view as CalmFaceView;

    function initialize(view as CalmFaceView) {
        WatchFaceDelegate.initialize();
        _view = view;
    }

    function onPress(clickEvent as ClickEvent) as Boolean {
        var at = clickEvent.getCoordinates();
        var screen = System.getDeviceSettings();
        if (_view.isWeatherOpen() || at[1] < screen.screenHeight / 3) {
            _view.toggleWeather();
        } else if (!openTool(at[0] < screen.screenWidth / 2 ? TACTICAL : HEALTH)) {
            _view.showToolsMissing();
        }
        return true;
    }

    private function openTool(label as String) as Boolean {
        try {
            var all = Complications.getComplications();
            var item = all.next();
            while (item != null) {
                var id = item.complicationId;
                if (id != null && label.equals(item.longLabel)) {
                    Complications.exitTo(id);
                    return true;
                }
                item = all.next();
            }
        } catch (e) {
            System.println("Cannot open " + label + ": " + e.getErrorMessage());
        }
        return false;
    }
}
