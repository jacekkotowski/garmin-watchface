import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Position;
import Toybox.System;

// The way back to the saved place, in a straight line: how far it is, and the arrow of
// CompassView. All green: straight on. A tick: you are there.
class WayView extends CompassView {
    // GPS says where you are to about 10 meters.
    private const THERE = 15;
    private const GONE = 30;
    private const LOST_MS = 15000; // Without a new position the old way is wrong soon.
    private const FEET = 3.28084;
    private const FEET_PER_MILE = 5280.0;

    private var _place as Array<Double>;
    private var _way as [Number, Number]?; // Meters and direction, null while searching.
    private var _isThere as Boolean = false;
    private var _step as Number = 0;
    private var _quality as Number = 0;

    function initialize(place as Array<Double>) {
        // Whoever walks need not aim.
        CompassView.initialize(8, 15);
        _place = place;
    }

    function staysOpen() as Boolean {
        return true;
    }

    function onShow() as Void {
        if (Place.isFresh()) {
            find();
        }
        CompassView.onShow();
        Gps.start(self, method(:onPosition));
    }

    function onHide() as Void {
        CompassView.onHide();
        Gps.stop(self, method(:onPosition));
    }

    function onPosition(info as Position.Info) as Void {
        var location = info.position;
        _quality = info.accuracy as Number;
        if (location != null && info.accuracy >= Position.QUALITY_USABLE) {
            Place.measured(location.toDegrees(), info.accuracy >= Position.QUALITY_GOOD);
            find();
        }
    }

    private function find() as Void {
        var here = Place.here;
        if (here == null) {
            return;
        }
        var way = Place.way(here, _place);
        _way = way;
        if (!_isThere && way[0] <= THERE) {
            _isThere = true;
            Tools.buzz(100, 1200);
        } else if (way[0] > GONE) {
            _isThere = false;
        }
    }

    function target() as Number? {
        var way = _way;
        return way == null || _isThere ? null : way[1];
    }

    function tick() as Void {
        _step = (_step + 1) % Gps.MARKS;
        if (System.getTimer() - Place.measuredAt > LOST_MS) {
            _way = null;
        }
        CompassView.tick();
    }

    function draw(dc as Dc) as Void {
        if (_isThere) {
            Dial.done(dc);
        } else if (_way == null) {
            Gps.drawSearch(dc, _step, _quality);
        } else {
            CompassView.draw(dc);
        }
    }

    // In steps that GPS can really tell apart, so that the number stands still when you do.
    // A point in it means kilometers or miles.
    function number() as String? {
        var way = _way;
        if (way == null) {
            return null;
        }
        var length = isMetric() ? way[0] : (way[0] * FEET).toNumber();
        if (length < 1000) {
            var step = length < 100 ? 5 : 10;
            return ((length + step / 2) / step * step).toString();
        }
        return (length / (isMetric() ? 1000.0 : FEET_PER_MILE)).format("%.1f");
    }

    function drawNumbers(dc as Dc) as Void {
        var length = number();
        if (length == null) {
            return;
        }
        var isFar = length.find(".") != null;
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.5, Dial.UPPER, Dial.fitNumber(dc, length.length() > 3 ? length : "000", 0.42,
            Dial.UPPER_HEIGHT, Dial.REGULAR), length);
        Dial.color(dc, Graphics.COLOR_LT_GRAY);
        Dial.text(dc, 0.5, Dial.LOWER, Dial.fitText(dc, "km", 0.30, 0.10, Dial.REGULAR),
            isMetric() ? (isFar ? "km" : "m") : (isFar ? "mi" : "ft"));
    }

    private function isMetric() as Boolean {
        return System.getDeviceSettings().distanceUnits == System.UNIT_METRIC;
    }
}

// UP and START: the two numbers of your position again.
class WayDelegate extends ToolDelegate {
    function initialize(view as WayView) {
        ToolDelegate.initialize(Tools.POSITION, view);
    }

    function act() as Void {
        up();
    }

    function up() as Void {
        step(0);
    }
}
