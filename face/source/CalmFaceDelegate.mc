import Toybox.Complications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Watch faces only receive touch-and-hold. One rule: hold to go, hold to return.
// While Weather is open, a hold anywhere returns to the time. Otherwise the
// screen is three full-width bands:
//   top    -> Tactical (Calm Tools app)
//   middle -> the heart: pulse timer, starts at once (Calm Tools app)
//   bottom -> Weather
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
        var y = clickEvent.getCoordinates()[1];
        var height = System.getDeviceSettings().screenHeight;
        if (_view.isWeatherOpen() || y > height * 0.65) {
            _view.toggleWeather();
        } else if (!openTool(y < height * 0.35 ? TACTICAL : HEALTH)) {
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
