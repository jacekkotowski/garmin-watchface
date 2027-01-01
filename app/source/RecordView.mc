import Toybox.Graphics;
import Toybox.Lang;
import Toybox.PersistedContent;
import Toybox.System;
import Toybox.WatchUi;

// Codec2 Recorder on the phone, started like with its widget: opening this screen is all it
// takes. The red light comes on only when the phone says that it records, with one
// vibration, and then the time of day returns by itself. Opened again while it records, the
// screen stays and START stops the recording: two vibrations.
class RecordView extends ToolView {
    enum State { ASKING, ON, STOPPED, SILENT, STRANGER }

    private const LEAVE_MS = 4000; // How long good news stays.
    private const CLOSE_MS = 60000; // And everything else, when nothing is pressed.
    private const CHECK_MS = 5000;
    private const TRIES = 3;

    private var _state as State = ASKING;
    private var _wish as String = "start";
    private var _tries as Number = 0;
    private var _waiting as Boolean = false;
    private var _askedAt as Number = 0;
    private var _changedAt as Number = 0;
    // The recording began at this moment of the watch's own timer.
    private var _startedAt as Number = 0;
    private var _leaves as Boolean = false;

    function initialize() {
        ToolView.initialize(250);
        _changedAt = System.getTimer();
        wish("start");
    }

    // START: stops what runs, otherwise asks for a recording again.
    function press() as Void {
        if (_state == ASKING) {
            return;
        }
        var stop = _state == ON;
        change(ASKING);
        wish(stop ? "stop" : "start");
    }

    private function wish(what as String) as Void {
        _wish = what;
        _tries = 0;
        ask();
    }

    private function ask() as Void {
        _tries++;
        _waiting = true;
        _askedAt = System.getTimer();
        Phone.ask(Phone.RECORDER, "record/" + _wish, null, method(:onAnswer));
    }

    // {"on": does it record, "secs": for how long, "began": was it this request}
    function onAnswer(code as Number,
            data as Dictionary or String or PersistedContent.Iterator or Null) as Void {
        _waiting = false;
        if (code == 200 && data instanceof Dictionary) {
            understand(data);
        } else if (code == 403) {
            change(STRANGER);
        } else if (_tries >= TRIES) {
            change(SILENT);
        } else {
            return; // onTick asks again.
        }
        WatchUi.requestUpdate();
    }

    private function understand(data as Dictionary) as Void {
        var secs = data["secs"];
        _tries = 0;
        var on = data["on"];
        if (on instanceof Boolean && on) {
            _startedAt = System.getTimer() - (secs instanceof Number ? secs * 1000 : 0);
            // Only a recording that began just now needs no second look.
            if (_wish.equals("start")) {
                var began = data["began"];
                _leaves = began instanceof Boolean ? began as Boolean : false;
            }
            change(ON);
        } else {
            change(_wish.equals("start") ? SILENT : STOPPED);
        }
        _wish = "status";
    }

    private function change(state as State) as Void {
        if (state == _state) {
            return;
        }
        _state = state;
        _changedAt = System.getTimer();
        switch (state) {
            case ON:
                Tools.buzzes(1, 400);
                break;
            case STOPPED:
                _leaves = true;
                Tools.buzzes(2, 200);
                break;
            case SILENT:
            case STRANGER:
                _leaves = false;
                Tools.buzzes(4, 100);
                break;
            default:
                _leaves = false;
        }
    }

    function tick() as Void {
        var now = System.getTimer();
        if (now - _changedAt > (_leaves ? LEAVE_MS : CLOSE_MS) && _state != ASKING) {
            System.exit();
        }
        if (!_waiting && (_state == ASKING ? now - _askedAt > 500 : _state == ON && now - _askedAt > CHECK_MS)) {
            ask();
        }
        WatchUi.requestUpdate();
    }

    function draw(dc as Dc) as Void {
        switch (_state) {
            case ASKING:
                light(dc, 0.5, Graphics.COLOR_DK_GRAY, Graphics.COLOR_BLACK);
                break;
            case ON:
                light(dc, 0.42, Graphics.COLOR_RED, Graphics.COLOR_RED);
                write(dc, 0.64, Dial.duration((System.getTimer() - _startedAt) / 1000));
                break;
            case STOPPED:
                var w = dc.getWidth();
                Dial.color(dc, Graphics.COLOR_WHITE);
                dc.fillRectangle(w * 0.43, dc.getHeight() / 2 - w * 0.07, w * 0.14, w * 0.14);
                break;
            case STRANGER:
                Signs.noPhone(dc, 0.34);
                write(dc, 0.60, "Pair again");
                break;
            default:
                Signs.noPhone(dc, 0.34);
                write(dc, 0.60, "Recorder");
                write(dc, 0.75, "ready?");
        }
    }

    // The round light of a recorder. Small: you feel that it records, others need not see it.
    private function light(dc as Dc, height as Float, edge as Number, inside as Number) as Void {
        var w = dc.getWidth();
        var y = dc.getHeight() * height;
        Dial.color(dc, edge);
        dc.fillCircle(w / 2, y, w * 0.085);
        Dial.color(dc, inside);
        dc.fillCircle(w / 2, y, w * 0.065);
    }

    private function write(dc as Dc, height as Float, value as String) as Void {
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.5, height, Dial.fitText(dc, "Pair again", 0.66, 0.11, Dial.BOLD), value);
    }
}

class RecordDelegate extends ToolDelegate {
    private var _view as RecordView;

    function initialize(view as RecordView) {
        ToolDelegate.initialize(Tools.RECORD, view);
        _view = view;
    }

    function act() as Void {
        _view.press();
    }

    // Not in the row of the tools.
    function step(by as Number) as Void {
    }
}
