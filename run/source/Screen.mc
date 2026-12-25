import Toybox.Graphics;
import Toybox.Lang;

// What the screens of this app have in common: two colors, one number, and a word or a
// sign only where the number could be something else.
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

    function word(dc as Dc, value as String, color as Number) as Void {
        Dial.color(dc, color);
        Dial.text(dc, 0.5, 0.745, Dial.fitText(dc, "Walk", 0.36, 0.12, Dial.REGULAR), value);
    }

    // Your own heart, in the place of the word.
    function heart(dc as Dc, color as Number) as Void {
        Dial.color(dc, color);
        Dial.fullHeart(dc, 0.5, 0.745, 0.15);
    }
}
