import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// The run. The ring is the time left in this part, green to run, orange to walk, and
// the number says it exactly. The word comes at every change, over the whole screen.
//   UP, DOWN -> another number in the middle; the ring stays
//   START    -> pause, and go on
//   BACK     -> the time of day for a moment. In a pause: end, after a question
//   hold UP  -> set the times again
class RunView extends WatchUi.View {
    private enum Page { LEFT, DISTANCE, HEART, TOTAL }
    private const PAGES = 4;
    private const CLOCK_MS = 5900;
    private const RESULT_MS = 3000;
    private const METERS_PER_MILE = 1609.344;
    private const HEART_LIMIT = 120; // As in Breathe: red above, green below.

    private var _workout as Workout;
    private var _page as Number = LEFT;
    private var _clockSince as Number?;
    private var _asked as Boolean = false; // Is the question "End?" on the screen?
    private var _saved as Boolean?;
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
        System.exit();
    }

    private function isClock() as Boolean {
        var since = _clockSince;
        return since != null && System.getTimer() - since < CLOCK_MS;
    }

    function onUpdate(dc as Dc) as Void {
        Dial.clear(dc);
        var walk = _workout.isWalking();
        if (isOver()) {
            drawResult(dc);
        } else if (_asked) {
            Screen.shout(dc, "End?", "End?", 0.45, 0.64, 0xFF0000);
            Signs.go(dc);
            Signs.end(dc);
        } else if (!_workout.isRunning()) {
            drawPause(dc);
        } else if (_workout.justChanged()) {
            Screen.shout(dc, Screen.partName(walk), "Walk", 0.5, 0.80, Screen.partColor(walk));
        } else {
            var part = _workout.times[walk ? 1 : 0];
            Screen.ring(dc, 360 * (part - _workout.left()) / part, 360, Screen.partColor(walk));
            if (isClock()) {
                drawClock(dc);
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
                Screen.heart(dc, rate == null ? Screen.GRAY : (rate > HEART_LIMIT ? 0xFF0000 : 0x00AA00));
                break;
            case TOTAL:
                drawNumber(dc, Screen.duration(_workout.seconds()));
                Screen.word(dc, "total", Screen.GRAY);
                break;
            default:
                // The ring has said already whether this is running or walking.
                var left = Screen.duration(_workout.left());
                Dial.color(dc, Graphics.COLOR_WHITE);
                Dial.text(dc, 0.5, 0.5, Dial.fitNumber(dc, left, 0.76, 0.38, Dial.REGULAR), left);
        }
    }

    private function drawNumber(dc as Dc, value as String) as Void {
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.5, 0.46, Dial.fitNumber(dc, value, 0.70, 0.32, Dial.REGULAR), value);
    }

    // As on the watch face: white hour, orange minutes.
    private function drawClock(dc as Dc) as Void {
        var now = System.getClockTime();
        var hour = System.getDeviceSettings().is24Hour ? now.hour : (now.hour + 11) % 12 + 1;
        var left = hour + ":";
        var right = now.min.format("%02d");
        var font = Dial.fitNumber(dc, "00:00", 0.74, 0.32, Dial.REGULAR);
        var width = dc.getWidth().toFloat();
        var leftWidth = dc.getTextWidthInPixels(left, font) / width;
        var rightWidth = dc.getTextWidthInPixels(right, font) / width;
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.5 - rightWidth / 2, 0.5, font, left);
        Dial.color(dc, Screen.WALK);
        Dial.text(dc, 0.5 + leftWidth / 2, 0.5, font, right);
    }

    // How far and how long, and what the two buttons do now.
    private function drawPause(dc as Dc) as Void {
        var far = distance(Activity.getActivityInfo());
        var time = Screen.duration(_workout.seconds());
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.45, 0.36, Dial.fitNumber(dc, far, 0.62, 0.21, Dial.REGULAR), far);
        Dial.text(dc, 0.45, 0.64, Dial.fitNumber(dc, time, 0.62, 0.21, Dial.REGULAR), time);
        Dial.color(dc, Screen.RUN);
        Signs.go(dc);
        Dial.color(dc, 0xFF0000);
        Signs.end(dc);
    }

    private function drawResult(dc as Dc) as Void {
        if (_saved == false) {
            Screen.shout(dc, "Not saved", "Not saved", 0.5, 0.84, 0xFF0000);
            return;
        }
        // A tick.
        Screen.fill(dc, Screen.RUN);
        Dial.shape(dc, dc.getWidth() * 0.5, dc.getHeight() * 0.52, dc.getWidth() * 0.6, [
            [-0.5, 0.02], [-0.36, -0.12], [-0.12, 0.12], [0.36, -0.38], [0.5, -0.24], [-0.12, 0.4]
        ] as Array<Array<Float> >);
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
