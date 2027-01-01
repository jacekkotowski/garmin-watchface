import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// One question per screen: how long to run, then how long to walk.
//   UP, DOWN -> longer, shorter
//   START    -> the next question, then go
//   BACK     -> one step back, without changing anything
class SetView extends WatchUi.View {
    // Nobody there: close the app, or go back to the run that is going on.
    private const FORGOTTEN_MS = 600000;
    private const FORGOTTEN_IN_RUN_MS = 30000;

    private var _workout as Workout;
    private var _times as Array<Number>;
    private var _isTouched as Boolean = false;
    private var _walk as Boolean = false; // Which question is on the screen?
    private var _timer as Timer.Timer = new Timer.Timer();

    function initialize(workout as Workout) {
        View.initialize();
        _workout = workout;
        _times = workout.times.slice(0, null) as Array<Number>;
    }

    function onShow() as Void {
        waitForButton();
    }

    function onHide() as Void {
        _timer.stop();
    }

    function change(longer as Boolean) as Void {
        var which = _walk ? 1 : 0;
        _isTouched = true;
        _times[which] = Plan.step(_times[which], longer);
        waitForButton();
    }

    function next() as Void {
        if (_walk) {
            Plan.save(_times);
            _workout.begin(_times);
            openRun();
        } else {
            _walk = true;
            waitForButton();
        }
    }

    // False: there is nothing to go back to, so the app closes.
    function back() as Boolean {
        if (_walk) {
            _walk = false;
            waitForButton();
            return true;
        }
        if (_workout.isOpen()) {
            openRun();
            return true;
        }
        return false;
    }

    function onForgotten() as Void {
        if (_workout.isOpen()) {
            openRun();
        } else {
            System.exit();
        }
    }

    private function waitForButton() as Void {
        _timer.stop();
        _timer.start(method(:onForgotten), _workout.isOpen() ? FORGOTTEN_IN_RUN_MS : FORGOTTEN_MS, false);
        WatchUi.requestUpdate();
    }

    private function openRun() as Void {
        var view = new RunView(_workout);
        WatchUi.switchToView(view, new RunDelegate(view), WatchUi.SLIDE_IMMEDIATE);
    }

    function onUpdate(dc as Dc) as Void {
        Dial.clear(dc);
        // The plan of the phone may come while you look at the old times.
        if (!_isTouched && !_workout.isOpen()) {
            _times = _workout.times.slice(0, null) as Array<Number>;
        }
        var color = Screen.partColor(_walk);
        // The marks leave room for the signs beside the buttons.
        Dial.marks(dc, 78, 228, color);
        Dial.marks(dc, 288, 402, color);
        Screen.word(dc, Screen.partName(_walk), color);
        Dial.color(dc, Graphics.COLOR_WHITE);
        var time = Dial.duration(_times[_walk ? 1 : 0]);
        Dial.text(dc, 0.51, 0.475, Dial.fitNumber(dc, time, 0.56, 0.23, Dial.REGULAR), time);
        Signs.longer(dc);
        Signs.shorter(dc);
        // The next press starts the run: green as soon as the distance can be measured.
        if (_walk) {
            Dial.color(dc, _workout.located ? Screen.RUN : Screen.GRAY);
        }
        Signs.go(dc);
    }
}

class SetDelegate extends ButtonDelegate {
    private var _view as SetView;

    function initialize(view as SetView) {
        ButtonDelegate.initialize();
        _view = view;
    }

    function onButton(key as Key) as Boolean {
        switch (key) {
            case WatchUi.KEY_UP:
                _view.change(true);
                return true;
            case WatchUi.KEY_DOWN:
                _view.change(false);
                return true;
            case WatchUi.KEY_ENTER:
                _view.next();
                return true;
            case WatchUi.KEY_ESC:
                return _view.back();
            default:
                return false;
        }
    }
}
