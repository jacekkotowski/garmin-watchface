import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class ArcFaceApp extends Application.AppBase {
    private var _view as ArcFaceView?;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new ArcFaceView();
        _view = view;
        return [view];
    }

    // Called when settings are changed from Garmin Connect / Connect IQ.
    function onSettingsChanged() as Void {
        var view = _view;
        if (view != null) {
            view.loadSettings();
        }
        WatchUi.requestUpdate();
    }
}
