import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Push-ups and squats of Prisoner 15 without touching the phone. One number at a time.
//   START    -> the set is done; on the other screens: go on
//   UP, DOWN -> one more, one less than the number on the screen
//   BACK     -> End? BACK again ends and keeps what was done, START goes on
// The rests count themselves and call for the next set. A set never has a clock.
class StrengthView extends WatchUi.View {
    enum Screen { ASK_PUSH, ASK_SQUAT, READY, WORK, FEEL, DONE }

    private const PUSH_COLOR = 0x00FFFF;
    private const SQUAT_COLOR = 0xFFAA00;
    private const GREEN = 0x00FF00;
    private const GRAY = 0xAAAAAA;
    private const RED = 0xFF0000;
    private const FORGOTTEN_MS = 600000;
    private const DONE_MS = 3000;
    private const PHONE_MS = 12000; // Longer while the phone is taking the result.
    private const MOVES = ["Neck", "Arms", "Wrists", "Hips", "Knees", "Ankles", "Half squats"] as Array<String>;

    private var _screen as Screen = READY;
    private var _state as Rules.Numbers?;
    private var _session as Session?;
    private var _count as Number = 10; // The number that UP and DOWN change.
    private var _push as Number = 10;
    private var _isAsking as Boolean = false; // End?
    private var _move as Number = 0;
    private var _touchedAt as Number = 0;
    private var _timer as Timer.Timer = new Timer.Timer();
    private var _phone as Prisoner;

    function initialize() {
        View.initialize();
        _phone = new Prisoner(method(:onPlan));
        _state = Rules.load();
        if (_state == null) {
            _screen = ASK_PUSH;
        }
        _touchedAt = System.getTimer();
    }

    function onShow() as Void {
        _timer.start(method(:onTick), 500, true);
        _phone.sync();
    }

    function onHide() as Void {
        if (_session == null) {
            _timer.stop();
        }
    }

    // The numbers of the phone. They are for the next session, not for one that runs. While
    // it still has something to enter by itself, the numbers of the watch are newer.
    function onPlan(plan as Dictionary) as Void {
        if (_session != null || Rules.whole(plan as Rules.Numbers, "push") < 1 || Rules.whole(plan as Rules.Numbers, "waiting") > 0) {
            return;
        }
        var state = Rules.create(1, 1);
        var names = state.keys() as Array<String>;
        for (var i = 0; i < names.size(); i++) {
            var value = plan[names[i]];
            if (value instanceof Number) {
                state[names[i]] = value;
            }
        }
        _state = state;
        Rules.save(state);
        if (_screen == ASK_PUSH || _screen == ASK_SQUAT) {
            _screen = READY;
        }
        WatchUi.requestUpdate();
    }

    function start() as Void {
        _touchedAt = System.getTimer();
        var session = _session;
        switch (_screen) {
            case ASK_PUSH:
                _push = _count;
                _count = 15;
                _screen = ASK_SQUAT;
                break;
            case ASK_SQUAT:
                _state = Rules.create(_push, _count);
                Rules.save(_state as Rules.Numbers);
                _screen = READY;
                break;
            case READY:
                _session = new Session(_state as Rules.Numbers);
                _move = 0;
                _screen = WORK;
                Signals.buzz(1, 300);
                break;
            case WORK:
                if (session != null) {
                    if (_isAsking) {
                        _isAsking = false;
                        session.resume();
                    } else {
                        next(session);
                    }
                }
                break;
            case FEEL:
                finish("ok");
                break;
            default:
                System.exit();
        }
        WatchUi.requestUpdate();
    }

    function change(by as Number) as Void {
        _touchedAt = System.getTimer();
        var session = _session;
        if (_screen == FEEL) {
            finish(by > 0 ? "easy" : "hard");
        } else if (_screen == ASK_PUSH || _screen == ASK_SQUAT
                || (_screen == WORK && session != null && session.isSet() && !_isAsking)) {
            _count += by;
            if (_count < (_screen == WORK ? 0 : 1)) {
                _count -= by;
            }
        }
        WatchUi.requestUpdate();
    }

    // False: leave the app.
    function back() as Boolean {
        _touchedAt = System.getTimer();
        var session = _session;
        if (_screen == ASK_SQUAT) {
            _count = _push;
            _screen = ASK_PUSH;
        } else if (_screen == FEEL) {
            finish("ok");
        } else if (_screen == WORK && session != null) {
            if (_isAsking) {
                finish("ok");
            } else {
                _isAsking = true;
                session.pause();
            }
        } else {
            return false;
        }
        WatchUi.requestUpdate();
        return true;
    }

    private function next(session as Session) as Void {
        if (!session.next(_count)) {
            session.pause();
            _screen = FEEL;
            Signals.buzz(1, 1000);
        } else if (session.isSet()) {
            _count = session.goal();
            Signals.buzz(3, 200);
            Signals.light();
        } else {
            Signals.buzz(1, 600);
        }
    }

    private function finish(feel as String) as Void {
        var session = _session;
        var state = _state;
        _session = null;
        if (session == null || state == null) {
            return;
        }
        var result = session.finish(state, feel);
        if (result == null) {
            System.exit();
        } else {
            Rules.save(state);
            _phone.keep("strength", result);
            _phone.sync();
            _isAsking = false;
            _screen = DONE;
            _touchedAt = System.getTimer();
            Signals.buzz(1, 500);
        }
    }

    function close() as Void {
        finish("ok");
    }

    function onTick() as Void {
        var session = _session;
        var idle = System.getTimer() - _touchedAt;
        if (_screen == DONE && idle > (_phone.isBusy() ? PHONE_MS : DONE_MS)) {
            System.exit();
        } else if (_screen == WORK && session != null && !_isAsking) {
            if (session.time() >= Rules.LIMIT * 1000) {
                session.pause();
                _screen = FEEL;
                Signals.buzz(1, 1000);
            } else if (!session.isSet()) {
                if (session.left() <= 0) {
                    next(session);
                } else if (session.what() == Rules.WARM && move(session) != _move) {
                    _move = move(session);
                    Signals.buzz(1, 200);
                }
            }
        } else if (_screen != WORK && idle > FORGOTTEN_MS) {
            System.exit();
        } else if (_isAsking && idle > FORGOTTEN_MS) {
            finish("ok");
        }
        WatchUi.requestUpdate();
    }

    // Which joint is it now? All get the same share of the warm-up.
    private function move(session as Session) as Number {
        var all = session.steps[session.index][1] * 1000;
        var now = (all - session.left()) * MOVES.size() / all;
        return now < 0 ? 0 : (now >= MOVES.size() ? MOVES.size() - 1 : now);
    }

    function onUpdate(dc as Dc) as Void {
        Dial.clear(dc);
        var session = _session;
        switch (_screen) {
            case ASK_PUSH:
                drawQuestion(dc, Rules.PUSH);
                break;
            case ASK_SQUAT:
                drawQuestion(dc, Rules.SQUAT);
                break;
            case READY:
                drawReady(dc);
                break;
            case FEEL:
                drawFeel(dc);
                break;
            case DONE:
                Dial.done(dc);
                break;
            default:
                if (session != null) {
                    if (_isAsking) {
                        drawEnd(dc);
                    } else if (session.isSet()) {
                        drawSet(dc, session);
                    } else {
                        drawRest(dc, session);
                    }
                }
        }
    }

    private function colorOf(what as Number) as Number {
        return what == Rules.PUSH ? PUSH_COLOR : SQUAT_COLOR;
    }

    private function nameOf(what as Number) as String {
        return what == Rules.PUSH ? "Push" : "Squat";
    }

    // How many can you do in one clean set?
    private function drawQuestion(dc as Dc, what as Number) as Void {
        Dial.marks(dc, 78, 228, colorOf(what));
        Dial.marks(dc, 288, 402, colorOf(what));
        number(dc, 0.44, 0.26, _count.toString(), Graphics.COLOR_WHITE);
        word(dc, 0.70, nameOf(what) + " max", colorOf(what));
        Signs.longer(dc);
        Signs.shorter(dc);
        Dial.color(dc, GREEN);
        Signs.go(dc);
    }

    // The longest sets of today.
    private function drawReady(dc as Dc) as Void {
        var state = _state;
        if (state == null) {
            return;
        }
        var steps = Rules.session(state, Prisoner.today());
        var push = steps[steps.size() - 3][1];
        var squat = steps[steps.size() - 1][1];
        row(dc, 0.30, push, Rules.PUSH);
        row(dc, 0.53, squat, Rules.SQUAT);
        word(dc, 0.76, steps.size() / 4 + " rounds", GRAY);
        Dial.color(dc, GREEN);
        Signs.go(dc);
    }

    private function row(dc as Dc, y as Float, count as Number, what as Number) as Void {
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.32, y, Dial.fitNumber(dc, "000", 0.30, 0.17, Dial.BOLD), count.toString());
        Dial.color(dc, colorOf(what));
        Dial.text(dc, 0.64, y, Dial.fitText(dc, "Squat", 0.32, 0.12, Dial.BOLD), nameOf(what));
    }

    // The marks fill up from set to set.
    private function drawSet(dc as Dc, session as Session) as Void {
        var what = session.what();
        drawWay(dc, session, colorOf(what));
        number(dc, 0.43, 0.36, _count.toString(), _count == session.goal() ? Graphics.COLOR_WHITE : 0xFFFF00 as Number);
        word(dc, 0.74, nameOf(what), colorOf(what));
    }

    private function drawWay(dc as Dc, session as Session, color as Number) as Void {
        Dial.marks(dc, 0, 360 * (session.index + 1) / session.steps.size(), color);
    }

    // The marks are the time left.
    private function drawRest(dc as Dc, session as Session) as Void {
        var all = session.steps[session.index][1] * 1000;
        var left = session.left() < 0 ? 0 : session.left();
        var isWarm = session.what() == Rules.WARM;
        var ahead = session.upcoming();
        var color = isWarm ? GREEN : colorOf(ahead[0]);
        Dial.marks(dc, 360 * ((all - left) / 100) / (all / 100), 360, color);
        var seconds = Dial.duration((left + 999) / 1000);
        if (isWarm) {
            Dial.color(dc, Graphics.COLOR_WHITE);
            Dial.text(dc, 0.5, 0.45, Dial.fitText(dc, "Half squats", 0.76, 0.16, Dial.BOLD), MOVES[_move]);
            word(dc, 0.68, seconds, GRAY);
        } else {
            number(dc, 0.40, 0.24, seconds, Graphics.COLOR_WHITE);
            word(dc, 0.68, nameOf(ahead[0]) + " " + ahead[1], color);
        }
    }

    private function drawFeel(dc as Dc) as Void {
        var words = ["Easy", "OK", "Hard"] as Array<String>;
        var colors = [GREEN, Graphics.COLOR_WHITE as Number, RED] as Array<Number>;
        for (var i = 0; i < 3; i++) {
            Dial.color(dc, colors[i]);
            Dial.text(dc, 0.56, 0.27 + 0.23 * i, Dial.fitText(dc, "Hard", 0.44, 0.15, Dial.BOLD), words[i]);
        }
        var w = dc.getWidth();
        Dial.color(dc, GREEN);
        Dial.shape(dc, w * 0.23, w * 0.27, w * 0.13, [[0.0, -0.42], [0.5, 0.42], [-0.5, 0.42]] as Array<Array<Float> >);
        Dial.color(dc, RED);
        Dial.shape(dc, w * 0.23, w * 0.73, w * 0.13, [[0.0, 0.42], [0.5, -0.42], [-0.5, -0.42]] as Array<Array<Float> >);
    }

    private function drawEnd(dc as Dc) as Void {
        Dial.marks(dc, 138, 402, RED);
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.text(dc, 0.46, 0.5, Dial.fitText(dc, "End?", 0.52, 0.27, Dial.BOLD), "End?");
        Dial.color(dc, GREEN);
        Signs.go(dc);
        Dial.color(dc, RED);
        Signs.end(dc);
    }

    private function number(dc as Dc, y as Float, height as Float, value as String, color as Number) as Void {
        Dial.color(dc, color);
        Dial.text(dc, 0.5, y, Dial.fitNumber(dc, value, 0.66, height, Dial.WIDE), value);
    }

    private function word(dc as Dc, y as Float, value as String, color as Number) as Void {
        Dial.color(dc, color);
        Dial.text(dc, 0.5, y, Dial.fitText(dc, value, 0.56, 0.12, Dial.BOLD), value);
    }
}

class StrengthDelegate extends ButtonDelegate {
    private var _view as StrengthView;

    function initialize(view as StrengthView) {
        ButtonDelegate.initialize();
        _view = view;
    }

    function onButton(key as Key) as Boolean {
        switch (key) {
            case WatchUi.KEY_ENTER:
                _view.start();
                return true;
            case WatchUi.KEY_UP:
                _view.change(1);
                return true;
            case WatchUi.KEY_DOWN:
                _view.change(-1);
                return true;
            case WatchUi.KEY_ESC:
                return _view.back();
            default:
                return false;
        }
    }
}
