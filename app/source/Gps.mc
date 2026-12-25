import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Position;
import Toybox.WatchUi;

// GPS works for one view at a time, and only as long as that view needs it.
module Gps {
    const ORANGE = 0xFFAA00;
    // While it is searching, a hand goes round like the beam of a radar, from mark to mark.
    const STEP_MS = 200;
    const MARKS = 60;

    var user as WatchUi.View? = null;

    function start(view as WatchUi.View, callback as Method(info as Position.Info) as Void) as Void {
        user = view;
        Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, callback);
    }

    function stop(view as WatchUi.View, callback as Method(info as Position.Info) as Void) as Void {
        if (user == view) {
            user = null;
            Position.enableLocationEvents(Position.LOCATION_DISABLE, callback);
        }
    }

    // The hand moves as long as GPS is searching. The better the signal (0 = nothing, 4 =
    // good), the longer the light on the marks behind it.
    function drawSearch(dc as Dc, step as Number, quality as Number) as Void {
        var trail = 5 + quality * 10;
        for (var i = 0; i < MARKS; i++) {
            var behind = (step - i + MARKS) % MARKS;
            if (behind <= trail) {
                Dial.light(dc, Dial.ORANGE, behind, trail);
                Dial.mark(dc, i * 6, i % 5 == 0);
            }
        }
        Dial.outerHand(dc, step * 6, ORANGE);
        Dial.ring(dc, Graphics.COLOR_DK_GRAY, Dial.THIN);
        Dial.color(dc, ORANGE);
        Dial.text(dc, 0.5, 0.5, Dial.fitText(dc, "GPS", 0.38, 0.16, Dial.REGULAR), "GPS");
    }
}
