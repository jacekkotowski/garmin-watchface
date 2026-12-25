import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

// Bearing and wind. The numbers stand in the ring: where you aim, and below it the speed
// of the wind in blue. The hands stand outside it: the white one is your aim, the red one
// is north, and the blue one shows where the wind comes from. No wind, no blue hand. Each
// hand lights up the marks near it; the rest stays black.
// START marks the present direction. CompassView leads back to it.
class TacticalView extends CompassView {
    private const WIND_COLOR = 0x00AAFF;
    private const CALM = 0.5; // Meters per second, shown as 0.
    private const REACH = 14; // How far the red and the blue hand light up the marks.
    private const WARM_UP_MS = 3000; // The compass may need a moment.
    private const READ_WIND_MS = 60000;

    private var _shownAt as Number = 0;
    private var _windReadAt as Number = 0;
    private var _windFrom as Number?;
    private var _windSpeed as Float?;

    function initialize() {
        CompassView.initialize(3, 6);
    }

    function onShow() as Void {
        _shownAt = System.getTimer();
        readWind();
        CompassView.onShow();
    }

    function toggleMark() as Void {
        if (Tools.mark == null && _heading == null) {
            return; // No direction to mark yet.
        }
        Tools.mark = Tools.mark == null ? _heading : null;
        startOnCourse();
        Tools.buzz(100, 100);
        WatchUi.requestUpdate();
    }

    function target() as Number? {
        return Tools.mark;
    }

    function tick() as Void {
        if (System.getTimer() - _windReadAt > READ_WIND_MS) {
            readWind();
        }
        CompassView.tick();
    }

    private function readWind() as Void {
        _windReadAt = System.getTimer();
        var now = WeatherNow.read();
        var speed = now == null ? null : now.windSpeed;
        _windSpeed = speed;
        _windFrom = now == null || (speed != null && speed < CALM) ? null : now.windBearing;
    }

    function drawHands(dc as Dc, heading as Number) as Void {
        var windFrom = _windFrom;
        if (isSeen(0, heading) && (windFrom == null || isSeen(0, windFrom))) {
            Dial.outerHand(dc, -heading, Graphics.COLOR_RED);
        }
        if (windFrom != null && isSeen(windFrom, heading)) {
            Dial.outerHand(dc, windFrom - heading, WIND_COLOR);
        }
    }

    // A hand under another one would only leave a sliver. The marks above still say it.
    private function isSeen(below as Number, above as Number) as Boolean {
        return Dial.apart(below, above) > 3;
    }

    // Marks take the color of the hand beside them. Above the white hand red still wins:
    // that is how you see north when you aim at it.
    function drawMark(dc as Dc, direction as Number, heading as Number) as Void {
        var windFrom = _windFrom;
        var toNorth = Dial.apart(direction, 0);
        var toWind = windFrom == null ? 360 : Dial.apart(direction, windFrom);
        if (toNorth <= REACH && toNorth <= toWind) {
            Dial.light(dc, Dial.RED, toNorth, REACH);
        } else if (toWind <= REACH) {
            Dial.light(dc, Dial.BLUE, toWind, REACH);
        } else {
            CompassView.drawMark(dc, direction, heading);
            return;
        }
        Dial.mark(dc, direction - heading, direction % 30 == 0);
    }

    // Three digits, as bearings are spoken.
    function number() as String? {
        var heading = _shown;
        return heading == null ? null : heading.format("%03d");
    }

    // Three dashes: the compass gives nothing.
    function drawNumbers(dc as Dc) as Void {
        var bearing = number();
        var speed = _windSpeed;
        var y = speed == null ? 0.5 : Dial.UPPER;
        if (bearing != null) {
            Dial.color(dc, Graphics.COLOR_WHITE);
            Dial.text(dc, 0.5, y, Dial.fitNumber(dc, "000", 0.42, Dial.UPPER_HEIGHT, Dial.REGULAR), bearing);
        } else if (System.getTimer() - _shownAt > WARM_UP_MS) {
            Dial.color(dc, Graphics.COLOR_LT_GRAY);
            Dial.text(dc, 0.5, y, Dial.fitText(dc, "---", 0.42, Dial.UPPER_HEIGHT, Dial.REGULAR), "---");
        }
        if (speed != null) {
            // In m/s, or mph on a watch set to miles. No unit: it never changes.
            var metric = System.getDeviceSettings().distanceUnits == System.UNIT_METRIC;
            var value = Math.round(metric ? speed : speed * 2.237).toNumber().toString();
            Dial.color(dc, WIND_COLOR);
            Dial.text(dc, 0.5, Dial.LOWER, Dial.fitNumber(dc, "00", 0.26, Dial.LOWER_HEIGHT, Dial.REGULAR), value);
        }
    }
}

class TacticalDelegate extends ToolDelegate {
    private var _view as TacticalView;

    function initialize(view as TacticalView) {
        ToolDelegate.initialize(Tools.TACTICAL, view);
        _view = view;
    }

    function act() as Void {
        _view.toggleMark();
    }
}
