import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Position;
import Toybox.System;
import Toybox.WatchUi;

// Where am I, in large digits. GPS runs only until the first usable fix, which
// then stays on the screen; START measures again.
class PositionView extends WatchUi.View {
    private var _degrees as Array<Double>?;
    private var _fixedAt as String = "";

    function initialize() {
        View.initialize();
    }

    function onShow() as Void {
        if (_degrees == null) {
            measure();
        }
    }

    function onHide() as Void {
        stop();
    }

    function measure() as Void {
        _degrees = null;
        Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, method(:onPosition));
        WatchUi.requestUpdate();
    }

    private function stop() as Void {
        Position.enableLocationEvents(Position.LOCATION_DISABLE, method(:onPosition));
    }

    // Old and poor positions are passed over: better none than a wrong one.
    function onPosition(info as Position.Info) as Void {
        var location = info.position;
        if (_degrees != null || location == null || info.accuracy < Position.QUALITY_USABLE) {
            return;
        }
        stop();
        _degrees = location.toDegrees();
        var clock = System.getClockTime();
        _fixedAt = "GPS " + clock.hour + ":" + clock.min.format("%02d");
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        Dial.clear(dc);
        var degrees = _degrees;
        if (degrees == null) {
            Dial.color(dc, 0xFFAA00);
            Dial.text(dc, 0.5, 0.42, Dial.fitText(dc, "Searching", 0.80, 0.15), "Searching");
            Dial.color(dc, Graphics.COLOR_WHITE);
            Dial.text(dc, 0.5, 0.62, Dial.fitText(dc, "Open sky", 0.60, 0.11), "Open sky");
            return;
        }
        var font = Dial.fitText(dc, "100.0000° W", 0.86, 0.16);
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.5, 0.38, font, coordinate(degrees[0], "N", "S"));
        Dial.text(dc, 0.5, 0.58, font, coordinate(degrees[1], "E", "W"));
        Dial.color(dc, Graphics.COLOR_LT_GRAY);
        Dial.text(dc, 0.5, 0.78, Dial.fitText(dc, _fixedAt, 0.45, 0.09), _fixedAt);
    }

    // Four decimals are about 11 meters.
    private function coordinate(value as Double, positive as String, negative as String) as String {
        return value.abs().format("%.4f") + "° " + (value < 0 ? negative : positive);
    }
}

// BACK returns to Tactical, a hold to the watch face.
class PositionDelegate extends ToolDelegate {
    private var _view as PositionView;

    function initialize(view as PositionView) {
        ToolDelegate.initialize();
        _view = view;
    }

    function onKey(keyEvent as KeyEvent) as Boolean {
        if (keyEvent.getKey() == WatchUi.KEY_ENTER) {
            _view.measure();
            return true;
        }
        return ToolDelegate.onKey(keyEvent);
    }
}
