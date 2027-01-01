import Toybox.Activity;
import Toybox.ActivityRecording;
import Toybox.Lang;
import Toybox.Position;
import Toybox.Sensor;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// The clock that says when to run and when to walk, and the recording. The clock
// goes on without the screen, without satellites, and even without a recording.
class Workout {
    // A change fills the screen for three ticks of the clock.
    private const CHANGE_MS = 2900;
    // A pause that nobody ends is saved and closed after an hour.
    private const FORGOTTEN_MS = 3600000;
    // Anything shorter was a try or a mistake.
    private const WORTH_KEEPING_SECONDS = 60;

    // Prisoner 15 on the phone, when it is there: plans the run and keeps its result.
    var phone as Prisoner?;
    // Seconds of brisk walking before the first run. Only the plan of the phone has them.
    var warm as Number = 0;
    // [run, walk] in seconds.
    var times as Array<Number>;
    // Is there a position good enough to measure the distance?
    var located as Boolean = false;

    private var _session as ActivityRecording.Session?;
    private var _timer as Timer.Timer = new Timer.Timer();
    private var _counted as Number = 0; // milliseconds up to the last pause
    private var _resumedAt as Number?; // null while the clock stands still
    private var _warmUntil as Number = 0;
    private var _cycleFrom as Number = 0; // second in which this run and walk began
    private var _walking as Boolean = false;
    private var _changedAt as Number = 0;

    function initialize() {
        times = Plan.load();
        warm = Plan.warm();
        phone = new Prisoner(method(:onPlan));
    }

    // The phone says how to run and walk today. Not while a run goes on.
    function onPlan(plan as Dictionary) as Void {
        var run = plan["run"];
        var walk = plan["walk"];
        var first = plan["warm"];
        if (isOpen() || !(run instanceof Number) || !(walk instanceof Number) || run < 1 || walk < 1) {
            return;
        }
        times = [run, walk] as Array<Number>;
        warm = first instanceof Number ? first as Number : 0;
        Plan.save(times);
        Plan.saveWarm(warm);
        WatchUi.requestUpdate();
    }

    // Called as soon as the app opens: satellites need a while.
    function prepare() as Void {
        var link = phone;
        if (link != null) {
            link.sync();
        }
        // A chest strap and the sensor at the wrist.
        Sensor.setEnabledSensors([
            Sensor.SENSOR_HEARTRATE, Sensor.SENSOR_ONBOARD_HEARTRATE
        ] as Array<Sensor.SensorType>);
        var options = {:acquisitionType => Position.LOCATION_CONTINUOUS};
        // All satellite systems at once, for streets and forests.
        if (Position.hasConfigurationSupport(Position.CONFIGURATION_GPS_GLONASS_GALILEO_BEIDOU_L1)) {
            options[:configuration] = Position.CONFIGURATION_GPS_GLONASS_GALILEO_BEIDOU_L1;
        }
        Position.enableLocationEvents(options, method(:onPosition));
    }

    // Called when the app closes for any reason: a run that is still open is saved.
    function close() as Void {
        finish();
        Position.enableLocationEvents(Position.LOCATION_DISABLE, method(:onPosition));
    }

    function onPosition(info as Position.Info) as Void {
        if (!located && info.accuracy >= Position.QUALITY_USABLE) {
            located = true;
            if (!isOpen()) {
                Signals.buzz(1, 300);
            }
            WatchUi.requestUpdate();
        }
    }

    // Starts with running. In an open workout the new times count from now on.
    function begin(newTimes as Array<Number>) as Void {
        times = newTimes;
        if (_session == null) {
            _session = ActivityRecording.createSession({
                :name => "Run",
                :sport => Activity.SPORT_RUNNING,
                :subSport => Activity.SUB_SPORT_GENERIC
            });
            _warmUntil = warm;
            _cycleFrom = warm;
            startClock();
            show();
        } else {
            _warmUntil = 0;
            _cycleFrom = seconds();
            if (!isRunning()) {
                startClock();
            }
            enterPart();
        }
    }

    function pause() as Void {
        _counted = seconds() * 1000;
        _resumedAt = null;
        _timer.stop();
        _timer.start(method(:onForgotten), FORGOTTEN_MS, false);
        var session = _session;
        if (session != null) {
            session.stop();
        }
        Signals.buzz(1, 200);
        WatchUi.requestUpdate();
    }

    function resume() as Void {
        startClock();
        // The part may have ended at the very moment of the pause.
        if (isWalking() != _walking) {
            enterPart();
        } else {
            show();
        }
    }

    private function startClock() as Void {
        var session = _session;
        if (session != null) {
            session.start();
        }
        _resumedAt = System.getTimer();
        _timer.stop();
        _timer.start(method(:onTick), 1000, true);
    }

    // Saves the run. False: the watch could not save it. Null: too short to keep.
    function finish() as Boolean? {
        var session = _session;
        if (session == null) {
            return null;
        }
        _timer.stop();
        _session = null;
        if (session.isRecording()) {
            session.stop();
        }
        if (seconds() < WORTH_KEEPING_SECONDS) {
            session.discard();
            return null;
        }
        var link = phone;
        if (link != null) {
            link.keep("run", {
                "day" => Prisoner.today(), "secs" => seconds(), "run" => times[0], "walk" => times[1]
            } as Dictionary<String, String or Number>);
            link.sync();
        }
        return session.save();
    }

    function isOpen() as Boolean {
        return _session != null;
    }

    function isRunning() as Boolean {
        return _resumedAt != null;
    }

    // Seconds without pauses, rounded: a tick may come a little early or late.
    function seconds() as Number {
        var resumedAt = _resumedAt;
        return (_counted + (resumedAt == null ? 0 : System.getTimer() - resumedAt) + 500) / 1000;
    }

    function isWalking() as Boolean {
        return isWarming() || secondsInCycle() >= times[0];
    }

    private function isWarming() as Boolean {
        return seconds() < _warmUntil;
    }

    // Seconds of this part from its beginning to its end.
    function part() as Number {
        return isWarming() ? _warmUntil : times[isWalking() ? 1 : 0];
    }

    // Seconds left in this part.
    function left() as Number {
        if (isWarming()) {
            return _warmUntil - seconds();
        }
        var end = isWalking() ? times[0] + times[1] : times[0];
        return end - secondsInCycle();
    }

    // Did a part begin just now?
    function justChanged() as Boolean {
        return isRunning() && System.getTimer() - _changedAt < CHANGE_MS;
    }

    function onTick() as Void {
        if (isWalking() != _walking) {
            enterPart();
        }
        WatchUi.requestUpdate();
    }

    function onForgotten() as Void {
        System.exit();
    }

    private function secondsInCycle() as Number {
        return (seconds() - _cycleFrom) % (times[0] + times[1]);
    }

    // Every run and every walk becomes a lap of its own in Garmin Connect.
    private function enterPart() as Void {
        var session = _session;
        if (session != null) {
            session.addLap();
        }
        show();
    }

    private function show() as Void {
        _walking = isWalking();
        _changedAt = System.getTimer();
        Signals.change(_walking);
        WatchUi.requestUpdate();
    }
}
