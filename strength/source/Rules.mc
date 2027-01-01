import Toybox.Application;
import Toybox.Lang;
import Toybox.Math;

// The training rules of Prisoner 15 (app/assets/engine.js there), for a normal day with
// normal push-ups and squats: what to do today, and how the numbers move. The phone has the
// last word; these rules are for the days without it. Keep them in step with the engine.
module Rules {
    typedef Numbers as Dictionary<String, Number>;

    enum Step { WARM, PUSH, SQUAT, REST }

    const KEY = "state";
    const WARM_ROUNDS = 2;
    const SHORT_ROUNDS = 2;
    // Double, because the phone counts so: 0.7 of 45 is 31 there, not 32.
    const WARM_FACTOR = 0.6d;
    const MODERATE_FACTOR = 0.7d;
    const BUDGET = 810; // Seconds, a little below the limit.
    const LIMIT = 900;
    const BREAK_DAYS = 3;
    const RAISE_AFTER = 3;

    // By name, as the phone sends it. push, squat: clean repetitions in one set. okp, oks,
    // hp, hs: points towards more and towards less. from: the day of the last session or of
    // new numbers. pace: how long a session really takes, in percent of the estimate. last, hard: days of the last session and of the last hard one. 0: none.
    function load() as Numbers? {
        var state = Application.Storage.getValue(KEY);
        return state instanceof Dictionary ? state as Numbers : null;
    }

    function save(state as Numbers) as Void {
        Application.Storage.setValue(KEY, state as Dictionary<Application.Storage.KeyType, Application.Storage.ValueType>);
    }

    function create(push as Number, squat as Number) as Numbers {
        return {
            "push" => push, "squat" => squat, "okp" => 0, "oks" => 0, "hp" => 0, "hs" => 0,
            "rounds" => 4, "pace" => 115, "from" => 0, "last" => 0, "hard" => 0
        } as Numbers;
    }

    function whole(state as Numbers, name as String) as Number {
        var value = state[name];
        return value instanceof Number ? value : 0;
    }

    // Sunday is easy; a hard day is followed by a light one.
    function kind(state as Numbers, day as Number) as String {
        if (Prisoner.weekday(day) == 0) {
            return "recovery";
        }
        var hard = whole(state, "hard");
        return hard > 0 && day - hard >= 0 && day - hard <= 1 ? "light" : "moderate";
    }

    // Three days off or more: a short session to come back.
    function isBack(state as Numbers, day as Number) as Boolean {
        var last = whole(state, "last");
        return last > 0 && day - last > BREAK_DAYS;
    }

    // Share of the numbers to come back with.
    function ease(state as Numbers, day as Number) as Double {
        var away = whole(state, "last") > 0 ? day - whole(state, "from") : 0;
        return away >= 56 ? 0.6d : (away >= 28 ? 0.7d : (away >= 14 ? 0.8d : (away >= 7 ? 0.9d : 1.0d)));
    }

    // Today's steps, [what, seconds or repetitions], so many that they fit in 15 minutes.
    function session(state as Numbers, day as Number) as Array<Array<Number> > {
        var isShort = isBack(state, day) || Prisoner.weekday(day) == 0;
        var rounds = isShort ? SHORT_ROUNDS : whole(state, "rounds");
        var factor = kind(state, day).equals("moderate") ? MODERATE_FACTOR : WARM_FACTOR;
        var share = ease(state, day);
        var rest = 30;
        var warm = 90;
        while (true) {
            var steps = [[WARM, warm]] as Array<Array<Number> >;
            for (var round = 1; round <= rounds; round++) {
                var part = round <= WARM_ROUNDS ? WARM_FACTOR : factor;
                if (round > 1) {
                    steps.add([REST, round > WARM_ROUNDS ? 30 : rest] as Array<Number>);
                }
                steps.add([PUSH, atLeastOne(whole(state, "push") * share * part)] as Array<Number>);
                steps.add([REST, round > WARM_ROUNDS ? 30 : rest] as Array<Number>);
                steps.add([SQUAT, atLeastOne(whole(state, "squat") * share * part)] as Array<Number>);
            }
            if (estimate(steps) * whole(state, "pace") / 100 <= BUDGET) {
                return steps;
            }
            if (warm > 60) {
                warm = 60;
            } else if (rest > 20) {
                rest = 20;
            } else if (rounds > SHORT_ROUNDS) {
                rounds--;
                rest = 30;
                warm = 90;
            } else if (share > 0.05) {
                share *= 0.9d;
            } else {
                return steps;
            }
        }
        return [] as Array<Array<Number> >;
    }

    function atLeastOne(value as Double) as Number {
        var count = Math.floor(value + 0.5d).toNumber();
        return count < 1 ? 1 : count;
    }

    function estimate(steps as Array<Array<Number> >) as Float {
        var seconds = 0.0;
        for (var i = 0; i < steps.size(); i++) {
            var what = steps[i][0];
            seconds += steps[i][1] * (what == PUSH ? 2.0 : (what == SQUAT ? 2.5 : 1.0));
        }
        return seconds;
    }

    // A set that fell short lowers the later ones of the same kind. goals, done:
    // repetitions of the sets so far, in their order.
    function target(steps as Array<Array<Number> >, index as Number,
            goals as Array<Number>, done as Array<Number>) as Number {
        var goal = steps[index][1];
        var set = 0;
        for (var i = 0; i < index && set < done.size(); i++) {
            var what = steps[i][0];
            if (what == PUSH || what == SQUAT) {
                if (what == steps[index][0] && done[set] > 0 && done[set] < goals[set] && done[set] < goal) {
                    goal = done[set];
                }
                set++;
            }
        }
        return goal;
    }

    // Moves the numbers after a session. feel: "easy", "ok" or "hard".
    function finish(state as Numbers, steps as Array<Array<Number> >,
            goals as Array<Number>, done as Array<Number>, day as Number, feel as String) as Void {
        var type = kind(state, day);
        var counts = !isBack(state, day) && !type.equals("recovery");
        var share = ease(state, day);
        if (share < 1.0d) {
            state["push"] = atLeastOne(whole(state, "push") * share);
            state["squat"] = atLeastOne(whole(state, "squat") * share);
            state["okp"] = 0;
            state["oks"] = 0;
            state["hp"] = 0;
            state["hs"] = 0;
        }
        if (counts) {
            move(state, steps, goals, done, PUSH, type.equals("moderate"), feel);
            move(state, steps, goals, done, SQUAT, type.equals("moderate"), feel);
            if (type.equals("moderate")) {
                state["hard"] = day;
            }
        }
        state["last"] = day;
        state["from"] = day;
    }

    function move(state as Numbers, steps as Array<Array<Number> >,
            goals as Array<Number>, done as Array<Number>, what as Step, isModerate as Boolean, feel as String) as Void {
        var name = what == PUSH ? "push" : "squat";
        var good = what == PUSH ? "okp" : "oks";
        var bad = what == PUSH ? "hp" : "hs";
        var planned = 0;
        var made = 0;
        var clean = true;
        var fellShort = false;
        var sets = 0;
        for (var i = 0; i < steps.size(); i++) {
            var type = steps[i][0];
            if (type != PUSH && type != SQUAT) {
                continue;
            }
            if (type == what) {
                planned++;
                if (sets < done.size()) {
                    made++;
                    var count = done[sets];
                    var goal = goals[sets];
                    clean = clean && count >= goal;
                    fellShort = fellShort || (count > 0 && goal - count >= 2 && count < goal * 0.85);
                }
            }
            sets++;
        }
        if (made == 0) {
            return;
        }
        var most = whole(state, name);
        if (feel.equals("hard") || (fellShort && done.size() == sets && !feel.equals("easy"))) {
            state[good] = 0;
            state[bad] = whole(state, bad) + 1;
            if (whole(state, bad) >= 2) {
                state[name] = atLeastOne(most * 0.9d);
                state[bad] = 0;
            }
        } else if (clean && made == planned) {
            state[bad] = 0;
            if (isModerate) {
                state[good] = whole(state, good) + (feel.equals("easy") ? 2 : 1);
                if (whole(state, good) >= RAISE_AFTER) {
                    state[name] = most + atLeastOne(most * 0.05d);
                    state[good] = 0;
                }
            }
        } else {
            state[good] = 0;
        }
    }
}
