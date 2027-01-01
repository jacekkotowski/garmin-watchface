import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// The run. The marks at the edge are the time left in this part, green to run, orange to
// walk, and the number says it exactly. The word comes at every change, over the whole
// screen.
//   UP, DOWN -> another number in the middle; the marks stay
//   START    -> pause, and go on
//   BACK     -> the time of day for a moment. In a pause: end, after a question
//   hold UP  -> set the times again
class RunView extends WatchUi.View {
    private enum Page { LEFT, DISTANCE, HEART, TOTAL }
    private const PAGES = 4;
    private const RESULT_MS = 3000;
    private const METERS_PER_MILE = 1609.344;
    private const HEART_LIMIT = 120; // As in Breathe: red above, green below.

    private var _workout as Workout;
    private var _page as Number = LEFT;
    private var _clockSince as Number?;
    private var _asked as Boolean = false; // Is the question "End?" on the screen?
    private var _saved as Boolean?;
    private var _waits as Number = 0;
    private var _closing as Timer.Timer = new Timer.Timer();

    function initialize(workout as Workout) {
        View.initialize();
        _workout = workout;
    }

    function start() as Void {
        _asked = false;
        _clockSince = null;
        if (_workout.isRunning()) {
            _workout.pause();
        } else {
            _workout.resume();
        }
    }

    function back() as Void {
        if (_workout.isRunning()) {
            _clockSince = System.getTimer();
        } else if (_asked) {
            end();
        } else {
            _asked = true;
        }
        WatchUi.requestUpdate();
    }

    function turn(by as Number) as Void {
        if (_workout.isRunning()) {
            // The first press leaves the clock.
            if (!isClock()) {
                _page = (_page + by + PAGES) % PAGES;
            }
            _clockSince = null;
        }
        _asked = false;
        WatchUi.requestUpdate();
    }

    function setTimes() as Void {
        var view = new SetView(_workout);
        WatchUi.switchToView(view, new SetDelegate(view), WatchUi.SLIDE_IMMEDIATE);
    }

    // The run is saved or thrown away; the next press closes the app.
    function isOver() as Boolean {
        return !_workout.isOpen();
    }

    private function end() as Void {
        _saved = _workout.finish();
        if (_saved == null) {
            System.exit();
        } else {
            Signals.buzz(1, 500);
            _closing.start(method(:onClosing), RESULT_MS, false);
        }
    }

    function onClosing() as Void {
        var phone = _workout.phone;
        _waits++;
        if (phone != null && phone.isBusy() && _waits < 4) {
            _closing.start(method(:onClosing), RESULT_MS, false); // It is taking the result.
            return;
        }
        System.exit();
    }

    private function isClock() as Boolean {
        var since = _clockSince;
        return since != null && System.getTimer() - since < Dial.CLOCK_MS;
    }

    function onUpdate(dc as Dc) as Void {
        Dial.clear(dc);
        var walk = _workout.isWalking();
        if (isOver()) {
            drawResult(dc);
        } else if (_asked) {
            drawQuestion(dc);
        } else if (!_workout.isRunning()) {
            drawPause(dc);
        } else if (_workout.justChanged()) {
            Dial.shout(dc, Screen.partName(walk), "Walk", 0.72, Screen.partColor(walk));
        } else {
            var part = _workout.part();
            Dial.marks(dc, 360 * (part - _workout.left()) / part, 360, Screen.partColor(walk));
            if (isClock()) {
                Dial.clock(dc);
            } else {
                drawPage(dc);
            }
        }
    }

    private function drawPage(dc as Dc) as Void {
        var info = Activity.getActivityInfo();
        switch (_page) {
            case DISTANCE:
                drawNumber(dc, distance(info));
                Screen.word(dc, isMetric() ? "km" : "mi", Screen.GRAY);
                break;
            case HEART:
                var rate = info != null ? info.currentHeartRate : null;
                drawNumber(dc, rate == null ? "--" : rate.toString());
                Screen.heart(dc, rate == null ? Screen.GRAY : (rate > HEART_LIMIT ? Screen.RED : 0x00AA00));
                break;
            case TOTAL:
                drawNumber(dc, Dial.duration(_workout.seconds()));
                Screen.word(dc, "total", Screen.GRAY);
                break;
            default:
                // The color has said already whether this is running or walking.
                var left = Dial.duration(_workout.left());
                Dial.color(dc, Graphics.COLOR_WHITE);
                Dial.text(dc, 0.5, 0.5, Dial.fitNumber(dc, left, 0.66, 0.30, Dial.REGULAR), left);
        }
    }

    private function drawNumber(dc as Dc, value as String) as Void {
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.5, 0.46, Dial.fitNumber(dc, value, 0.62, 0.26, Dial.REGULAR), value);
    }

    // How far and how long, and what the two buttons do now.
    private function drawPause(dc as Dc) as Void {
        var far = distance(Activity.getActivityInfo());
        var time = Dial.duration(_workout.seconds());
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.46, 0.385, Dial.fitNumber(dc, far, 0.56, 0.17, Dial.REGULAR), far);
        Dial.text(dc, 0.46, 0.615, Dial.fitNumber(dc, time, 0.56, 0.17, Dial.REGULAR), time);
        drawSigns(dc);
    }

    // The marks leave room for the signs beside the buttons.
    private function drawQuestion(dc as Dc) as Void {
        Dial.marks(dc, 138, 402, Screen.RED);
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.46, 0.5, Dial.fitText(dc, "End?", 0.52, 0.27, Dial.REGULAR), "End?");
        drawSigns(dc);
    }

    private function drawSigns(dc as Dc) as Void {
        Dial.color(dc, Screen.RUN);
        Signs.go(dc);
        Dial.color(dc, Screen.RED);
        Signs.end(dc);
    }

    // A tick in the ring, or the bad news.
    private function drawResult(dc as Dc) as Void {
        if (_saved == false) {
            Dial.marks(dc, 0, 360, Screen.RED);
            Dial.color(dc, Graphics.COLOR_WHITE);
            Dial.text(dc, 0.5, 0.5, Dial.fitText(dc, "Not saved", 0.74, 0.20, Dial.REGULAR), "Not saved");
            return;
        }
        Dial.done(dc);
    }

    private function distance(info as Activity.Info?) as String {
        var meters = info != null ? info.elapsedDistance : null;
        if (meters == null) {
            meters = 0.0;
        }
        var value = (meters as Float) / (isMetric() ? 1000.0 : METERS_PER_MILE);
        return value.format(value < 10 ? "%.2f" : "%.1f");
    }

    private function isMetric() as Boolean {
        return System.getDeviceSettings().distanceUnits == System.UNIT_METRIC;
    }
}

class RunDelegate extends ButtonDelegate {
    private var _view as RunView;

    function initialize(view as RunView) {
        ButtonDelegate.initialize();
        _view = view;
    }

    function onButton(key as Key) as Boolean {
        if (_view.isOver()) {
            System.exit();
        } else if (key == WatchUi.KEY_ENTER) {
            _view.start();
        } else if (key == WatchUi.KEY_ESC) {
            _view.back();
        } else if (key == WatchUi.KEY_UP) {
            _view.turn(-1);
        } else if (key == WatchUi.KEY_DOWN) {
            _view.turn(1);
        } else {
            return false;
        }
        return true;
    }

    // Hold UP.
    function onMenu() as Boolean {
        if (!_view.isOver()) {
            _view.setTimes();
        }
        return true;
    }
}
