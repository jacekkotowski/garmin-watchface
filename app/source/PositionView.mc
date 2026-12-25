import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Position;
import Toybox.System;
import Toybox.WatchUi;

// Where am I: two numbers to read out over the phone. GPS runs only until the first
// usable fix. START measures again.
class PositionView extends ToolView {
    private const GRAY = 0xAAAAAA;
    private const ORANGE = 0xFFAA00;
    private const FRESH_MS = 120000;
    // While GPS is searching, a hand goes round like the beam of a radar, from mark to mark.
    private const STEP_MS = 200;
    private const MARKS = 60;

    private var _searching as Boolean = false;
    private var _step as Number = 0;
    private var _quality as Number = 0; // 0 = nothing, 4 = good

    function initialize() {
        ToolView.initialize(STEP_MS);
    }

    function onShow() as Void {
        ToolView.onShow();
        // An old position could be from somewhere else.
        if (Tools.position == null || System.getTimer() - Tools.measuredAt > FRESH_MS) {
            measure();
        }
    }

    function onHide() as Void {
        ToolView.onHide();
        stop();
    }

    // The numbers stand still.
    function tick() as Void {
        if (_searching) {
            _step = (_step + 1) % MARKS;
            WatchUi.requestUpdate();
        }
    }

    function measure() as Void {
        Tools.position = null;
        _quality = 0;
        _searching = true;
        Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, method(:onPosition));
        WatchUi.requestUpdate();
    }

    private function stop() as Void {
        _searching = false;
        Position.enableLocationEvents(Position.LOCATION_DISABLE, method(:onPosition));
    }

    // Old and poor positions are passed over: better none than a wrong one.
    function onPosition(info as Position.Info) as Void {
        var location = info.position;
        _quality = info.accuracy as Number;
        if (!_searching || location == null || info.accuracy < Position.QUALITY_USABLE) {
            return;
        }
        stop();
        Tools.position = location.toDegrees();
        Tools.measuredAt = System.getTimer();
        Tools.buzz(100, 300);
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        Dial.clear(dc);
        var degrees = Tools.position;
        if (degrees == null) {
            drawSearch(dc);
            return;
        }
        var latitude = degrees[0].abs().format("%.4f");
        var longitude = degrees[1].abs().format("%.4f");
        // Letters where the round screen is narrow, digits where it is wide.
        var letters = Dial.fitText(dc, "W", 0.30, 0.11, Dial.REGULAR);
        Dial.color(dc, GRAY);
        Dial.text(dc, 0.5, 0.175, letters, degrees[0] < 0 ? "S" : "N");
        Dial.text(dc, 0.5, 0.825, letters, degrees[1] < 0 ? "W" : "E");
        // Four decimals are about 11 meters.
        Dial.color(dc, Graphics.COLOR_WHITE);
        var longer = longitude.length() > latitude.length() ? longitude : latitude;
        var digits = Dial.fitText(dc, longer, 0.78, 0.155, Dial.REGULAR);
        Dial.text(dc, 0.5, 0.385, digits, latitude);
        Dial.text(dc, 0.5, 0.615, digits, longitude);
    }

    // The hand moves as long as GPS is working. The better the signal, the longer the light
    // on the marks behind it.
    private function drawSearch(dc as Dc) as Void {
        var trail = 5 + _quality * 10;
        for (var i = 0; i < MARKS; i++) {
            var behind = (_step - i + MARKS) % MARKS;
            if (behind <= trail) {
                Dial.light(dc, Dial.ORANGE, behind, trail);
                Dial.mark(dc, i * 6, i % 5 == 0);
            }
        }
        Dial.outerHand(dc, _step * 6, ORANGE);
        Dial.ring(dc, Graphics.COLOR_DK_GRAY, Dial.THIN);
        Dial.color(dc, ORANGE);
        Dial.text(dc, 0.5, 0.5, Dial.fitText(dc, "GPS", 0.38, 0.16, Dial.REGULAR), "GPS");
    }
}

class PositionDelegate extends ToolDelegate {
    private var _view as PositionView;

    function initialize(view as PositionView) {
        ToolDelegate.initialize(Tools.POSITION);
        _view = view;
    }

    function act() as Void {
        _view.measure();
    }
}
