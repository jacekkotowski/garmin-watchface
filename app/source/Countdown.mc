import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// The long timer. It goes on while other tools are open, and at its end it calls until a
// button is pressed. It ends when the app is closed.
module Countdown {
    const YELLOW = 0xFFFF00;
    // Seconds. The first length is the pulse count, which Pulse does itself.
    const MINUTE = 60;
    const LENGTHS = [MINUTE, 900, 1200] as Array<Number>;
    const CALLS = 3;
    const CALL_EVERY_MS = 10000;

    var length as Number = 0; // 0: there is none.
    var startedAt as Number = 0;
    var calls as Number = 0;

    function start(seconds as Number) as Void {
        length = seconds;
        startedAt = System.getTimer();
        calls = 0;
    }

    function stop() as Void {
        length = 0;
    }

    // Seconds, rounded up: it is over when 0 appears.
    function left() as Number {
        var milliseconds = length * 1000 - (System.getTimer() - startedAt);
        return length > 0 && milliseconds > 0 ? (milliseconds + 999) / 1000 : 0;
    }

    function isRunning() as Boolean {
        return left() > 0;
    }

    function isOver() as Boolean {
        return length > 0 && left() == 0;
    }

    // Three long buzzes and light, and the same again after 10 and 20 seconds.
    function call() as Void {
        if (calls < CALLS && System.getTimer() - startedAt - length * 1000 >= calls * CALL_EVERY_MS) {
            if (calls == 0) {
                keepOpen();
            }
            calls++;
            Tools.buzzes(3, 800);
            Tools.light();
        }
    }

    // Someone else says it is over.
    function silence() as Void {
        calls = CALLS;
        keepOpen();
    }

    // Nobody had to touch the watch until now. Without this it would look forgotten.
    function keepOpen() as Void {
        Tools.usedAt = System.getTimer();
    }

    // The marks at the edge are the time left. With a sign beside UP they leave it room.
    function drawLeft(dc as Dc, withSign as Boolean) as Void {
        if (!isRunning()) {
            return;
        }
        var from = 360 * (length - left()) / length;
        if (withSign) {
            Dial.marks(dc, from, Signs.UP - 12, YELLOW);
            Dial.marks(dc, from > Signs.UP + 13 ? from : Signs.UP + 13, 360, YELLOW);
        } else {
            Dial.marks(dc, from, 360, YELLOW);
        }
    }
}
