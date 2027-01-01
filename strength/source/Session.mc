import Toybox.Activity;
import Toybox.ActivityRecording;
import Toybox.Lang;
import Toybox.Sensor;
import Toybox.System;

// One training from the warm-up to the last set, and its recording.
class Session {
    var steps as Array<Array<Number> >;
    var index as Number = 0;
    var goals as Array<Number> = [] as Array<Number>; // Of the sets so far.
    var done as Array<Number> = [] as Array<Number>;

    private var _day as Number;
    private var _counted as Number = 0; // Milliseconds up to the last pause.
    private var _resumedAt as Number?;
    private var _stepFrom as Number = 0; // When this step began, on the same clock.
    private var _recording as ActivityRecording.Session?;

    function initialize(state as Rules.Numbers) {
        _day = Prisoner.today();
        steps = Rules.session(state, _day);
        Sensor.setEnabledSensors([Sensor.SENSOR_ONBOARD_HEARTRATE] as Array<Sensor.SensorType>);
        _recording = ActivityRecording.createSession({
            :name => "Strength",
            :sport => Activity.SPORT_TRAINING,
            :subSport => Activity.SUB_SPORT_STRENGTH_TRAINING
        });
        resume();
    }

    function resume() as Void {
        _resumedAt = System.getTimer();
        var recording = _recording;
        if (recording != null) {
            recording.start();
        }
    }

    function pause() as Void {
        _counted = time();
        _resumedAt = null;
        var recording = _recording;
        if (recording != null) {
            recording.stop();
        }
    }

    // Milliseconds without pauses.
    function time() as Number {
        var since = _resumedAt;
        return _counted + (since == null ? 0 : System.getTimer() - since);
    }

    function what() as Number {
        return steps[index][0];
    }

    function isSet() as Boolean {
        return what() == Rules.PUSH || what() == Rules.SQUAT;
    }

    function goal() as Number {
        return Rules.target(steps, index, goals, done);
    }

    // Milliseconds left of the warm-up or of a rest.
    function left() as Number {
        return steps[index][1] * 1000 - (time() - _stepFrom);
    }

    // count: repetitions of the set that ends. False: that was the last step.
    function next(count as Number) as Boolean {
        if (isSet()) {
            goals.add(goal());
            done.add(count);
        }
        if (index + 1 >= steps.size()) {
            return false;
        }
        index++;
        _stepFrom = time();
        return true;
    }

    // The set after this rest.
    function upcoming() as Array<Number> {
        for (var i = index; i < steps.size(); i++) {
            if (steps[i][0] == Rules.PUSH || steps[i][0] == Rules.SQUAT) {
                return [steps[i][0], Rules.target(steps, i, goals, done)] as Array<Number>;
            }
        }
        return [Rules.PUSH, 0] as Array<Number>;
    }

    // Moves the numbers, and gives what the phone wants to know. Null: nothing was done.
    function finish(state as Rules.Numbers, feel as String) as Dictionary<String, String or Number>? {
        var recording = _recording;
        _recording = null;
        if (recording != null) {
            if (recording.isRecording()) {
                recording.stop();
            }
            if (done.size() > 0) {
                recording.save();
            } else {
                recording.discard();
            }
        }
        if (done.size() == 0) {
            return null;
        }
        var plan = "";
        var letters = ["w", "p", "s", "r"] as Array<String>;
        for (var i = 0; i < steps.size(); i++) {
            plan += (i > 0 ? "_" : "") + letters[steps[i][0]] + steps[i][1];
        }
        var made = "";
        for (var i = 0; i < done.size(); i++) {
            made += (i > 0 ? "_" : "") + goals[i] + "." + done[i];
        }
        var result = {
            "day" => _day, "secs" => time() / 1000, "feel" => feel, "type" => Rules.kind(state, _day),
            "back" => Rules.isBack(state, _day) ? 1 : 0, "ease" => (Rules.ease(state, _day) * 100 + 0.5).toNumber(),
            "plan" => plan, "made" => made
        } as Dictionary<String, String or Number>;
        Rules.finish(state, steps, goals, done, _day, feel);
        return result;
    }
}
