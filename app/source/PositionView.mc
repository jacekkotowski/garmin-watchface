import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Position;
import Toybox.System;
import Toybox.WatchUi;

// Where am I: two numbers to read out over the phone. GPS runs only until it has found you.
// START saves this place, UP leads back to it. The signs beside the buttons say so: a plus,
// and an arrow as soon as there is a place.
class PositionView extends ToolView {
    private const GRAY = 0xAAAAAA;
    private const GREEN = 0x00AA00;
    private const BRIGHT_GREEN = 0x00FF00;
    // A place to come back to is worth waiting for a good signal. After this time a
    // usable one is taken.
    private const PATIENCE_MS = 20000;
    private const ASK_MS = 10000;
    private const DONE_MS = 2500;

    private var _place as Array<Double>?;
    private var _isNew as Boolean = true;
    private var _searching as Boolean = false;
    private var _step as Number = 0;
    private var _quality as Number = 0;
    private var _saving as Boolean = false; // Save the next position that is good enough.
    private var _savingSince as Number = 0;
    private var _askedAt as Number?; // Is the question "New?" on the screen?
    private var _savedAt as Number?; // Is the tick on the screen?

    function initialize() {
        ToolView.initialize(Gps.STEP_MS);
    }

    function onShow() as Void {
        ToolView.onShow();
        _place = Place.saved();
        // Not after a message: someone may be reading the numbers out.
        if (Place.here == null || (_isNew && !Place.isFresh())) {
            measure();
        }
        _isNew = false;
    }

    function onHide() as Void {
        ToolView.onHide();
        stop();
    }

    // START. A press by accident must not cost the old place.
    function save() as Void {
        if (_saving) {
            return; // As soon as GPS has found you.
        }
        if (_place != null && _askedAt == null) {
            _askedAt = System.getTimer();
        } else {
            _askedAt = null;
            _savedAt = null;
            _saving = true;
            _savingSince = System.getTimer();
            if (!_searching) {
                if (Place.isFresh() && Place.isGood) {
                    keep();
                } else {
                    measure();
                }
            }
        }
        WatchUi.requestUpdate();
    }

    // Any other button means no. True: there was a question.
    function refuse() as Boolean {
        if (_askedAt == null) {
            return false;
        }
        _askedAt = null;
        WatchUi.requestUpdate();
        return true;
    }

    // Is there a place that UP can lead to?
    function hasPlace() as Boolean {
        return _place != null;
    }

    // The numbers stand still.
    function tick() as Void {
        var now = System.getTimer();
        var askedAt = _askedAt;
        var savedAt = _savedAt;
        if (_searching) {
            _step = (_step + 1) % Gps.MARKS;
            WatchUi.requestUpdate();
        }
        if (askedAt != null && now - askedAt > ASK_MS) {
            refuse();
        }
        if (savedAt != null && now - savedAt > DONE_MS) {
            _savedAt = null;
            WatchUi.requestUpdate();
        }
    }

    private function measure() as Void {
        Place.here = null;
        _quality = 0;
        _searching = true;
        Gps.start(self, method(:onPosition));
        WatchUi.requestUpdate();
    }

    private function stop() as Void {
        _searching = false;
        Gps.stop(self, method(:onPosition));
    }

    // Old and poor positions are passed over: better none than a wrong one.
    function onPosition(info as Position.Info) as Void {
        var location = info.position;
        var isGood = info.accuracy >= Position.QUALITY_GOOD;
        _quality = info.accuracy as Number;
        if (!_searching || location == null || info.accuracy < Position.QUALITY_USABLE) {
            return;
        }
        if (_saving && !isGood && System.getTimer() - _savingSince < PATIENCE_MS) {
            return;
        }
        stop();
        Place.measured(location.toDegrees(), isGood);
        if (_saving) {
            keep();
        } else {
            Tools.buzz(100, 300);
        }
        WatchUi.requestUpdate();
    }

    private function keep() as Void {
        var here = Place.here;
        _saving = false;
        if (here != null) {
            Place.save(here);
            _place = here;
            _savedAt = System.getTimer();
            Tools.buzz(100, 600);
        }
    }

    function draw(dc as Dc) as Void {
        var here = Place.here;
        if (_askedAt != null) {
            drawQuestion(dc);
        } else if (_savedAt != null) {
            Dial.done(dc);
        } else if (_searching || here == null) {
            Gps.drawSearch(dc, _step, _quality);
            // The hand and its light pass behind the signs.
            Dial.color(dc, Graphics.COLOR_BLACK);
            cover(dc, 50, 0.448, 0.065);
            if (_place != null) {
                cover(dc, Signs.UP, 0.427, 0.080);
            }
            drawSigns(dc);
        } else {
            drawPosition(dc, here);
            drawSigns(dc);
        }
    }

    private function drawPosition(dc as Dc, here as Array<Double>) as Void {
        var latitude = here[0].abs().format("%.4f");
        var longitude = here[1].abs().format("%.4f");
        // Letters where the round screen is narrow, digits where it is wide.
        var letters = Dial.fitText(dc, "W", 0.30, 0.11, Dial.REGULAR);
        Dial.color(dc, GRAY);
        Dial.text(dc, 0.5, 0.175, letters, here[0] < 0 ? "S" : "N");
        Dial.text(dc, 0.5, 0.825, letters, here[1] < 0 ? "W" : "E");
        // Four decimals are about 11 meters.
        Dial.color(dc, Graphics.COLOR_WHITE);
        var longer = longitude.length() > latitude.length() ? longitude : latitude;
        var digits = Dial.fitText(dc, longer, 0.78, 0.155, Dial.REGULAR);
        Dial.text(dc, 0.5, 0.385, digits, latitude);
        Dial.text(dc, 0.5, 0.615, digits, longitude);
    }

    // The plus turns green when a place is going to be saved as soon as GPS finds it.
    private function drawSigns(dc as Dc) as Void {
        Dial.color(dc, _saving ? BRIGHT_GREEN : Graphics.COLOR_WHITE as Number);
        Signs.draw(dc, 50, 0.448, 0.095, Signs.PLUS);
        if (_place != null) {
            Dial.color(dc, BRIGHT_GREEN);
            Signs.draw(dc, Signs.UP, 0.427, 0.135, Signs.ARROW_UP);
        }
    }

    private function cover(dc as Dc, angle as Number, radius as Float, size as Float) as Void {
        var middle = Dial.point(dc, angle, radius);
        dc.fillCircle(middle[0], middle[1], dc.getWidth() * size);
    }

    // The old place would be lost.
    private function drawQuestion(dc as Dc) as Void {
        Dial.marks(dc, 78, 402, GREEN);
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.48, 0.5, Dial.fitText(dc, "New?", 0.56, 0.27, Dial.REGULAR), "New?");
        Dial.color(dc, BRIGHT_GREEN);
        Signs.draw(dc, Signs.START, 0.42, 0.13, Signs.PLUS);
    }
}

class PositionDelegate extends ToolDelegate {
    private var _view as PositionView;

    function initialize(view as PositionView) {
        ToolDelegate.initialize(Tools.POSITION, view);
        _view = view;
    }

    function act() as Void {
        _view.save();
    }

    function up() as Void {
        if (!_view.refuse() && _view.hasPlace()) {
            Tools.show(Tools.WAY);
        }
    }

    function down() as Void {
        if (!_view.refuse()) {
            step(1);
        }
    }

    function back() as Boolean {
        return _view.refuse() || ToolDelegate.back();
    }
}
