import Toybox.Application;
import Toybox.Lang;
import Toybox.PersistedContent;
import Toybox.System;
import Toybox.Time;

// Prisoner 15 on the phone: it knows the plan and keeps the history. The watch works
// without it. What was done waits here until the phone has taken it, one thing after the
// other, and then the phone says how the plan goes on.
class Prisoner {
    private const QUEUE = "done";
    private const MOST = 30; // Older ones are given up.

    private var _onPlan as Method(plan as Dictionary) as Void;
    private var _busy as Boolean = false;

    function initialize(onPlan as Method(plan as Dictionary) as Void) {
        _onPlan = onPlan;
    }

    // Days since 1970 on the clock of the watch. 0 = Sunday in weekday().
    static function today() as Number {
        return (Time.now().value() + System.getClockTime().timeZoneOffset) / 86400;
    }

    static function weekday(day as Number) as Number {
        return (day + 4) % 7;
    }

    // Remembers what was done: "strength" or "run" and its details.
    function keep(kind as String, details as Dictionary<String, String or Number>) as Void {
        details["kind"] = kind;
        details["id"] = Time.now().value();
        var queue = load();
        queue.add(details);
        while (queue.size() > MOST) {
            queue = queue.slice(1, null);
        }
        Application.Storage.setValue(QUEUE, queue as Array<Application.Storage.ValueType>);
    }

    function sync() as Void {
        if (_busy) {
            return;
        }
        _busy = true;
        var queue = load();
        if (queue.size() > 0) {
            Phone.ask(Phone.PRISONER, "done", queue[0] as Dictionary<Object, Object>, method(:onTaken));
        } else {
            Phone.ask(Phone.PRISONER, "plan", null, method(:onAnswer));
        }
    }

    function onTaken(code as Number, data as Dictionary or String or PersistedContent.Iterator or Null) as Void {
        _busy = false;
        if (code == 200) {
            Application.Storage.setValue(QUEUE, load().slice(1, null) as Array<Application.Storage.ValueType>);
            sync();
        }
    }

    function onAnswer(code as Number, data as Dictionary or String or PersistedContent.Iterator or Null) as Void {
        _busy = false;
        if (load().size() > 0) {
            // Something was done in the meantime: this plan does not know it yet.
            if (code == 200) {
                sync();
            }
        } else if (code == 200 && data instanceof Dictionary) {
            _onPlan.invoke(data);
        }
    }

    // Is a request on its way? It ends when the app closes, and what was done waits for
    // the next time.
    function isBusy() as Boolean {
        return _busy;
    }

    private function load() as Array<Dictionary> {
        var queue = Application.Storage.getValue(QUEUE);
        return queue instanceof Array ? queue as Array<Dictionary> : [] as Array<Dictionary>;
    }
}
