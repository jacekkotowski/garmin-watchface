import Toybox.Attention;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The four tools, in the order in which UP and DOWN walk through them, and what
// they remember while the app is open.
module Tools {
    enum Tool { PULSE, BREATHE, TACTICAL, POSITION }
    const COUNT = 4;

    // Direction marked in Tactical, in degrees.
    var mark as Number? = null;
    // Last GPS position as [latitude, longitude], and when it was measured.
    var position as Array<Double>? = null;
    var measuredAt as Number = 0;

    // A tool that nobody uses returns to the watch face, so that a forgotten
    // compass cannot empty the battery. With a direction marked, someone may be
    // walking there without touching anything.
    const FORGOTTEN_MS = 600000;
    const FORGOTTEN_WITH_MARK_MS = 3600000;
    var usedAt as Number = 0;

    function closeIfForgotten() as Void {
        var limit = mark == null ? FORGOTTEN_MS : FORGOTTEN_WITH_MARK_MS;
        if (System.getTimer() - usedAt > limit) {
            System.exit();
        }
    }

    // count: begin to count the pulse as soon as the screen appears.
    function open(tool as Tool, count as Boolean) as [Views, InputDelegates] {
        switch (tool) {
            case BREATHE:
                var breathe = new BreatheView();
                return [breathe, new BreatheDelegate(breathe)];
            case TACTICAL:
                var tactical = new TacticalView();
                return [tactical, new TacticalDelegate(tactical)];
            case POSITION:
                var here = new PositionView();
                return [here, new PositionDelegate(here)];
            default:
                var health = new HealthView(count);
                return [health, new HealthDelegate(health)];
        }
    }

    function step(from as Tool, by as Number) as Void {
        var index = ((from as Number) + by + COUNT) % COUNT;
        var next = open(index as Tool, false);
        WatchUi.switchToView(next[0], next[1], WatchUi.SLIDE_IMMEDIATE);
    }

    function buzz(strength as Number, milliseconds as Number) as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(strength, milliseconds)]);
        }
    }
}
