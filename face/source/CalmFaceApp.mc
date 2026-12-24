import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class CalmFaceApp extends Application.AppBase {
    private var _view as CalmFaceView?;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new CalmFaceView();
        _view = view;
        return [view, new CalmFaceDelegate(view)];
    }

    // Called when settings are changed from the phone.
    function onSettingsChanged() as Void {
        var view = _view;
        if (view != null) {
            view.loadSettings();
        }
        WatchUi.requestUpdate();
    }
}
