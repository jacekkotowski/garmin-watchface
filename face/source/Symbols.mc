import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// Small pictures for the note on the time screen. A symbol is recognized by its
// shape and color long before a word of the same size can be read.
// x and y are the center in pixels, s is the height in pixels.
module Symbols {
    enum Symbol { RAIN, SNOW, STORM, DUSK, BATTERY }

    function draw(dc as Dc, symbol as Symbol, x as Float, y as Float, s as Float) as Void {
        switch (symbol) {
            case RAIN:
                Dial.color(dc, 0x00AAFF);
                dc.fillCircle(x, y + 0.17 * s, 0.33 * s);
                shape(dc, x, y, s, [[0.0, -0.5], [0.31, 0.06], [-0.31, 0.06]] as Array<Array<Float> >);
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
                shape(dc, x, y, s, [[0.12, -0.5], [-0.34, 0.1], [-0.03, 0.1], [-0.12, 0.5], [0.34, -0.1],
                    [0.03, -0.1]] as Array<Array<Float> >);
                break;
            case DUSK:
                Dial.color(dc, Graphics.COLOR_LT_GRAY);
                dc.fillCircle(x, y, 0.46 * s);
                Dial.color(dc, Graphics.COLOR_BLACK);
                dc.fillCircle(x + 0.2 * s, y - 0.1 * s, 0.38 * s);
                break;
            default:
                Dial.color(dc, 0xFF0000);
                dc.fillRectangle(x - 0.44 * s, y - 0.28 * s, 0.8 * s, 0.56 * s);
                dc.fillRectangle(x + 0.36 * s, y - 0.12 * s, 0.1 * s, 0.24 * s);
                Dial.color(dc, Graphics.COLOR_BLACK);
                dc.fillRectangle(x - 0.24 * s, y - 0.18 * s, 0.5 * s, 0.36 * s);
        }
    }

    function shape(dc as Dc, x as Float, y as Float, s as Float, outline as Array<Array<Float> >) as Void {
        var points = new Array<Graphics.Point2D>[outline.size()];
        for (var i = 0; i < outline.size(); i++) {
            points[i] = [x + outline[i][0] * s, y + outline[i][1] * s];
        }
        dc.fillPolygon(points);
    }
}
