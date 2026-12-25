import Toybox.Graphics;
import Toybox.Lang;

// What the screens of this app have in common: a ring of marks, one number, and a word
// or a sign only where the number could be something else.
module Screen {
    const RUN = 0x00FF00;
    const WALK = 0xFFAA00;
    const GRAY = 0xAAAAAA;
    const RED = 0xFF0000;

    function partColor(walk as Boolean) as Number {
        return walk ? WALK : RUN;
    }

    function partName(walk as Boolean) as String {
        return walk ? "Walk" : "Run";
    }

    // The marks at the edge between two clock angles, sixty all the way round. Every
    // fifth one is longer.
    function ring(dc as Dc, from as Number, to as Number, color as Number) as Void {
        Dial.color(dc, color);
        for (var i = (from + 5) / 6; i * 6 < to; i++) {
            if (i % 5 == 0) {
                Dial.bar(dc, i * 6, 0.43, 0.50, 0.022);
            } else {
                Dial.bar(dc, i * 6, 0.455, 0.50, 0.014);
            }
        }
    }

    function word(dc as Dc, value as String, color as Number) as Void {
        Dial.color(dc, color);
        Dial.text(dc, 0.5, 0.745, Dial.fitText(dc, "Walk", 0.36, 0.12, Dial.REGULAR), value);
    }

    // Your own heart, in the place of the word.
    function heart(dc as Dc, color as Number) as Void {
        var w = dc.getWidth();
        var x = w * 0.5;
        var y = dc.getHeight() * 0.745;
        var s = w * 0.15;
        Dial.color(dc, color);
        dc.fillCircle(x - 0.235 * s, y - 0.17 * s, 0.27 * s);
        dc.fillCircle(x + 0.235 * s, y - 0.17 * s, 0.27 * s);
        Dial.shape(dc, x, y, s, [
            [-0.3, -0.17], [0.3, -0.17], [0.465, -0.03], [0.0, 0.5], [-0.465, -0.03]
        ] as Array<Array<Float> >);
    }

    // The whole screen in one color with one black word: too big to miss.
    function shout(dc as Dc, value as String, sample as String, color as Number) as Void {
        Dial.color(dc, color);
        dc.fillCircle(dc.getWidth() / 2, dc.getHeight() / 2, dc.getWidth() / 2);
        Dial.color(dc, Graphics.COLOR_BLACK);
        Dial.text(dc, 0.5, 0.5, Dial.fitText(dc, sample, 0.72, 0.36, Dial.BOLD), value);
    }

    // 4:05, 12:30, and from one hour 1:02:30.
    function duration(seconds as Number) as String {
        var text = (seconds / 60 % 60).format(seconds < 3600 ? "%d" : "%02d") + ":" + (seconds % 60).format("%02d");
        return seconds < 3600 ? text : (seconds / 3600) + ":" + text;
    }
}
