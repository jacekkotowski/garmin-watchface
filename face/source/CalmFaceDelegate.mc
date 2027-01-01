import Toybox.Complications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Watch faces only receive touch-and-hold. One rule: hold to go, hold to return.
// While Weather is open, a hold anywhere returns to the time. Otherwise:
//   top          -> Tactical (Calm Tools app)
//   middle       -> pulse timer, starts at once (Calm Tools app)
//   middle right -> the phone records, like its widget (Calm Tools app)
//   bottom       -> Weather
class CalmFaceDelegate extends WatchUi.WatchFaceDelegate {
    // Must match the longLabel strings of the Calm Tools complications.
    private const TACTICAL = "Calm Tactical";
    private const HEALTH = "Calm Health";
    private const RECORD = "Calm Record";

    private var _view as CalmFaceView;

    function initialize(view as CalmFaceView) {
        WatchFaceDelegate.initialize();
        _view = view;
    }

    function onPress(clickEvent as ClickEvent) as Boolean {
        var at = clickEvent.getCoordinates();
        var y = at[1];
        var settings = System.getDeviceSettings();
        var height = settings.screenHeight;
        if (_view.isWeatherOpen() || y > height * 0.65) {
            _view.toggleWeather();
        } else if (!openTool(y < height * 0.35 ? TACTICAL
                : (at[0] > settings.screenWidth * 0.68 ? RECORD : HEALTH))) {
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
