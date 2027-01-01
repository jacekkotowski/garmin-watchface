import Toybox.Attention;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// The tools, in the order in which UP and DOWN walk through them, and what they
// remember while the app is open. The way back is behind Position and the
// recorder behind its own place on the watch face; they are not in the row.
module Tools {
    enum Tool { PULSE, CPR, BREATHE, POSITION, TACTICAL, WAY, RECORD }
    const COUNT = 5;

    var current as Tool = PULSE;
    // Where you were when the long timer was over and Pulse came to the front.
    var interrupted as Tool? = null;

    // Direction marked in Tactical, in degrees.
    var mark as Number? = null;
    // When a button was pressed last.
    var usedAt as Number = 0;

    // One timer for all tools, because what counts goes on behind a message from the
    // phone and behind another tool. It belongs to the view that was shown last.
    var timer as Timer.Timer? = null;
    var ticking as ToolView? = null;

    function tickFor(view as ToolView, period as Number) as Void {
        var shared = timer;
        if (shared == null) {
            shared = new Timer.Timer();
            timer = shared;
        }
        shared.stop();
        shared.start(view.method(:onTick), period, true);
        ticking = view;
    }

    function rest(view as ToolView) as Void {
        var shared = timer;
        if (shared != null && ticking == view) {
            shared.stop();
        }
    }

    // count: begin to count the pulse as soon as the screen appears.
    function open(tool as Tool, count as Boolean) as [Views, InputDelegates] {
        current = tool;
        switch (tool) {
            case CPR:
                var cpr = new CprView();
                return [cpr, new CprDelegate(cpr)];
            case BREATHE:
                var breathe = new BreatheView();
                return [breathe, new BreatheDelegate(breathe)];
            case POSITION:
                var here = new PositionView();
                return [here, new PositionDelegate(here)];
            case TACTICAL:
                var tactical = new TacticalView();
                return [tactical, new TacticalDelegate(tactical)];
            case WAY:
                var place = Place.saved();
                if (place == null) {
                    return open(POSITION, false);
                }
                var way = new WayView(place);
                return [way, new WayDelegate(way)];
            case RECORD:
                var record = new RecordView();
                return [record, new RecordDelegate(record)];
            default:
                var health = new HealthView(count);
                return [health, new HealthDelegate(health)];
        }
    }

    function show(tool as Tool) as Void {
        var opened = open(tool, false);
        WatchUi.switchToView(opened[0], opened[1], WatchUi.SLIDE_IMMEDIATE);
    }

    function step(from as Tool, by as Number) as Void {
        interrupted = null;
        show((((from as Number) + by + COUNT) % COUNT) as Tool);
    }

    // Back to where you were. False: nothing was interrupted.
    function resume() as Boolean {
        var before = interrupted;
        if (before == null) {
            return false;
        }
        interrupted = null;
        show(before);
        return true;
    }

    function buzz(strength as Number, milliseconds as Number) as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(strength, milliseconds)]);
        }
    }

    // Several in a row, up to four.
    function buzzes(times as Number, milliseconds as Number) as Void {
        if (Attention has :vibrate) {
            var pattern = [new Attention.VibeProfile(100, milliseconds)] as Array<Attention.VibeProfile>;
            for (var i = 1; i < times; i++) {
                pattern.add(new Attention.VibeProfile(0, 150));
                pattern.add(new Attention.VibeProfile(100, milliseconds));
            }
            Attention.vibrate(pattern);
        }
    }

    function light() as Void {
        try {
            Attention.backlight(true);
        } catch (e) {
            // AMOLED watches refuse when the screen was on for too long.
            System.println("Backlight limit reached");
        }
    }
}
