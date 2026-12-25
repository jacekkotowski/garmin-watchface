import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// Small pictures for the note on the time screen. A symbol is recognized by its
// shape and color long before a word of the same size can be read.
// x and y are the center in pixels, s is the height in pixels.
module Symbols {
    enum Symbol { RAIN, SNOW, STORM, DUSK, BREATH, BATTERY }

    function draw(dc as Dc, symbol as Symbol, x as Float, y as Float, s as Float) as Void {
        switch (symbol) {
            case RAIN:
                Dial.color(dc, 0x00AAFF);
                dc.fillCircle(x, y + 0.17 * s, 0.33 * s);
                Dial.shape(dc, x, y, s, [[0.0, -0.5], [0.31, 0.06], [-0.31, 0.06]] as Array<Array<Float> >);
                break;
            case SNOW:
                Dial.color(dc, Graphics.COLOR_WHITE);
                dc.setPenWidth((0.14 * s).toNumber());
                for (var i = 0; i < 3; i++) {
                    var dx = 0.45 * s * Math.sin(i * Math.PI / 3);
                    var dy = 0.45 * s * Math.cos(i * Math.PI / 3);
                    dc.drawLine(x - dx, y - dy, x + dx, y + dy);
                }
                dc.setPenWidth(1);
                break;
            case STORM:
                Dial.color(dc, 0xFF00AA);
                Dial.shape(dc, x, y, s, [[0.12, -0.5], [-0.34, 0.1], [-0.03, 0.1], [-0.12, 0.5], [0.34, -0.1],
                    [0.03, -0.1]] as Array<Array<Float> >);
                break;
            case DUSK:
                Dial.color(dc, Graphics.COLOR_LT_GRAY);
                dc.fillCircle(x, y, 0.46 * s);
                Dial.color(dc, Graphics.COLOR_BLACK);
                dc.fillCircle(x + 0.2 * s, y - 0.1 * s, 0.38 * s);
                break;
            case BREATH:
                // The ring of Breathe.
                Dial.color(dc, 0x005500);
                dc.setPenWidth(Math.round(0.26 * s).toNumber());
                dc.drawCircle(x, y, 0.38 * s);
                Dial.color(dc, 0x00AA00);
                dc.setPenWidth(Math.round(0.12 * s).toNumber());
                dc.drawCircle(x, y, 0.38 * s);
                dc.setPenWidth(1);
                break;
            default:
                Dial.color(dc, 0xFF0000);
                dc.fillRectangle(x - 0.44 * s, y - 0.28 * s, 0.8 * s, 0.56 * s);
                dc.fillRectangle(x + 0.36 * s, y - 0.12 * s, 0.1 * s, 0.24 * s);
                Dial.color(dc, Graphics.COLOR_BLACK);
                dc.fillRectangle(x - 0.24 * s, y - 0.18 * s, 0.5 * s, 0.36 * s);
        }
    }
}
