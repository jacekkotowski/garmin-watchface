import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

// Drawing helpers shared by the watch face and the apps.
// Angles are clock angles: degrees clockwise from 12 o'clock.
// Radii are fractions of the screen width.
module Dial {
    const CENTERED = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    function point(dc as Dc, angle as Numeric, radius as Float) as [Float, Float] {
        var a = Math.toRadians(angle);
        var w = dc.getWidth();
        return [
            (w * (0.5 + radius * Math.sin(a))).toFloat(),
            (dc.getHeight() * 0.5 - w * radius * Math.cos(a)).toFloat()
        ];
    }

    // Straight bar along a clock angle, used for the marks at the edge.
    function bar(dc as Dc, angle as Numeric, inner as Float, outer as Float, width as Float) as Void {
        var a = Math.toRadians(angle);
        var half = dc.getWidth() * width / 2;
        var ox = half * Math.cos(a);
        var oy = half * Math.sin(a);
        var p = point(dc, angle, inner);
        var q = point(dc, angle, outer);
        dc.fillPolygon([
            [p[0] - ox, p[1] - oy], [q[0] - ox, q[1] - oy],
            [q[0] + ox, q[1] + oy], [p[0] + ox, p[1] + oy]
        ] as Array<Graphics.Point2D>);
    }

    // Hands of a sport watch are given as [length of the stem, whole length, half the
    // greatest width]. They widen from the middle to the shoulder, this far out, and
    // end in a sharp point.
    const SHOULDER = 0.63;

    // Gray stem and colored blade. A black edge keeps them apart from what they cover.
    function hand(dc as Dc, angle as Numeric, form as Array<Float>, value as Number) as Void {
        var root = [0.0, halfWidth(form, 0.0)] as Array<Float>;
        var neck = [form[0], halfWidth(form, form[0])] as Array<Float>;
        var stemEnd = [form[0] + 0.01, halfWidth(form, form[0] + 0.01)] as Array<Float>;
        var shoulder = [form[1] * SHOULDER, form[2]] as Array<Float>;
        var tip = [form[1], 0.0] as Array<Float>;
        color(dc, Graphics.COLOR_BLACK);
        along(dc, angle, [root, neck, shoulder, tip] as Array<Array<Float> >, 0.01);
        color(dc, Graphics.COLOR_DK_GRAY);
        along(dc, angle, [root, stemEnd] as Array<Array<Float> >, 0.0);
        color(dc, value);
        along(dc, angle, [neck, shoulder, tip] as Array<Array<Float> >, 0.0);
    }

    // Half the width of a hand at a distance from the middle.
    function halfWidth(form as Array<Float>, radius as Float) as Float {
        var shoulder = form[1] * SHOULDER;
        return form[2] * (radius < shoulder ? 0.55 + 0.45 * radius / shoulder
            : (form[1] - radius) / (form[1] - shoulder));
    }

    // The ring in the middle that holds the hands.
    function hub(dc as Dc, value as Number) as Void {
        var w = dc.getWidth();
        var y = dc.getHeight() / 2;
        color(dc, Graphics.COLOR_BLACK);
        dc.fillCircle(w / 2, y, w * 0.048);
        color(dc, value);
        dc.fillCircle(w / 2, y, w * 0.036);
        color(dc, Graphics.COLOR_BLACK);
        dc.fillCircle(w / 2, y, w * 0.02);
    }

    // Numbers stand inside a thin ring around the middle; hands and marks stay outside
    // it, so nothing ever covers a number. One number stands in the middle of the ring,
    // two of them at these heights, the big one above the small one.
    const RING = 0.26;
    const UPPER = 0.432;
    const LOWER = 0.618;
    const UPPER_HEIGHT = 0.19;
    const LOWER_HEIGHT = 0.12;
    // Width of the ring: quiet, and when its color says something.
    const THIN = 0.012;
    const THICK = 0.021;

    // Drawn after the hands, because it covers their roots.
    function ring(dc as Dc, value as Number, width as Float) as Void {
        var w = dc.getWidth();
        var y = dc.getHeight() / 2;
        color(dc, Graphics.COLOR_BLACK);
        dc.fillCircle(w / 2, y, w * (RING + width / 2 + 0.004));
        color(dc, value);
        dc.setPenWidth(Math.round(w * width).toNumber());
        dc.drawCircle(w / 2, y, w * RING);
        dc.setPenWidth(1);
    }

    // What the ring leaves to see of a hand: the end of its stem and the blade.
    function outerHand(dc as Dc, angle as Numeric, value as Number) as Void {
        color(dc, Graphics.COLOR_BLACK);
        along(dc, angle, [[0.25, 0.022], [0.36, 0.036], [0.43, 0.0]] as Array<Array<Float> >, 0.011);
        color(dc, Graphics.COLOR_DK_GRAY);
        along(dc, angle, [[0.25, 0.022], [0.305, 0.026]] as Array<Array<Float> >, 0.0);
        color(dc, value);
        along(dc, angle, [[0.298, 0.025], [0.36, 0.036], [0.43, 0.0]] as Array<Array<Float> >, 0.0);
    }

    // Marks at the edge: long ones for the hours and every five minutes, short ones
    // between them.
    function mark(dc as Dc, angle as Numeric, isLong as Boolean) as Void {
        if (isLong) {
            bar(dc, angle, 0.44, 0.50, 0.020);
        } else {
            bar(dc, angle, 0.465, 0.50, 0.010);
        }
    }

    // Sixty marks, bolder than the others: something that runs out, or all is well. Drawn
    // between two clock angles.
    function marks(dc as Dc, from as Number, to as Number, value as Number) as Void {
        color(dc, value);
        for (var i = (from + 5) / 6; i * 6 < to; i++) {
            if (i % 5 == 0) {
                bar(dc, i * 6, 0.43, 0.50, 0.022);
            } else {
                bar(dc, i * 6, 0.455, 0.50, 0.014);
            }
        }
    }

    // Light on the marks: bright, half as bright, dark.
    const WHITE = [0xFFFFFF, 0xAAAAAA, 0x555555] as Array<Number>;
    const ORANGE = [0xFFAA00, 0xAA5500, 0x555555] as Array<Number>;
    const YELLOW = [0xFFFF00, 0xAAAA00, 0x555500] as Array<Number>;
    const RED = [0xFF0000, 0xAA0000, 0x550000] as Array<Number>;
    const BLUE = [0x00AAFF, 0x0055AA, 0x000055] as Array<Number>;

    // It fades with the distance from where it comes from, up to its reach.
    function light(dc as Dc, shades as Array<Number>, away as Numeric, reach as Number) as Void {
        color(dc, shades[away * 3 <= reach ? 0 : (away * 3 <= reach * 2 ? 1 : 2)]);
    }

    // Shortest way between two clock angles, 0..180.
    function apart(a as Numeric, b as Numeric) as Float {
        var d = (a - b).abs().toFloat();
        while (d > 360) {
            d -= 360;
        }
        return d > 180 ? 360 - d : d;
    }

    // Shape mirrored along a clock angle, made of pairs [radius, half width], and wider
    // by a margin.
    function along(dc as Dc, angle as Numeric, outline as Array<Array<Float> >, margin as Float) as Void {
        var a = Math.toRadians(angle);
        var n = outline.size();
        var points = new Array<Graphics.Point2D>[n * 2];
        for (var i = 0; i < n; i++) {
            var p = point(dc, angle, outline[i][0]);
            var half = (outline[i][1] + margin) * dc.getWidth();
            var x = half * Math.cos(a);
            var y = half * Math.sin(a);
            points[i] = [p[0] - x, p[1] - y];
            points[n * 2 - 1 - i] = [p[0] + x, p[1] + y];
        }
        dc.fillPolygon(points);
    }

    // Outline of a heart around its middle: two arcs and two straight sides. Sizes and
    // the width of the line are parts of the screen width.
    function heart(dc as Dc, x as Float, y as Float, size as Float, line as Float) as Void {
        var w = dc.getWidth();
        var pen = Math.round(w * line);
        var h = w * size;
        var cx = w * x;
        var cy = dc.getHeight() * y;
        dc.setPenWidth(pen.toNumber());
        dc.drawArc(cx + 0.235 * h, cy - 0.17 * h, 0.27 * h, Graphics.ARC_CLOCKWISE, 150, 318);
        dc.drawArc(cx - 0.235 * h, cy - 0.17 * h, 0.27 * h, Graphics.ARC_CLOCKWISE, 222, 30);
        dc.setPenWidth(1);
        dc.fillCircle(cx, cy - 0.303 * h, pen / 2);
        // The sides leave the arcs here, and meet at the tip.
        var sideX = 0.4366 * h;
        var sideY = cy + 0.0095 * h;
        var tip = cy + 0.5 * h;
        var a = 0.3735 * pen;
        var b = 0.3325 * pen;
        dc.fillPolygon([
            [cx + sideX + a, sideY + b], [cx, tip + 0.752 * pen], [cx - sideX - a, sideY + b],
            [cx - sideX + a, sideY - b], [cx, tip - 0.752 * pen], [cx + sideX - a, sideY - b]
        ] as Array<Graphics.Point2D>);
    }

    // The same heart, filled.
    function fullHeart(dc as Dc, x as Float, y as Float, size as Float) as Void {
        var h = dc.getWidth() * size;
        var cx = dc.getWidth() * x;
        var cy = dc.getHeight() * y;
        dc.fillCircle(cx - 0.235 * h, cy - 0.17 * h, 0.27 * h);
        dc.fillCircle(cx + 0.235 * h, cy - 0.17 * h, 0.27 * h);
        shape(dc, cx, cy, h, [
            [-0.3, -0.17], [0.3, -0.17], [0.4366, 0.0095], [0.0, 0.5], [-0.4366, 0.0095]
        ] as Array<Array<Float> >);
    }

    // Any other shape. x, y and size are in pixels, the outline in parts of the
    // size, measured from the middle.
    function shape(dc as Dc, x as Float, y as Float, size as Float, outline as Array<Array<Float> >) as Void {
        var points = new Array<Graphics.Point2D>[outline.size()];
        for (var i = 0; i < outline.size(); i++) {
            points[i] = [x + outline[i][0] * size, y + outline[i][1] * size];
        }
        dc.fillPolygon(points);
    }

    // The whole screen in one color with one black word: too big to miss. The sample keeps
    // the size the same for every word.
    function shout(dc as Dc, value as String, sample as String, width as Float, background as Number) as Void {
        color(dc, background);
        dc.fillCircle(dc.getWidth() / 2, dc.getHeight() / 2, dc.getWidth() / 2);
        color(dc, Graphics.COLOR_BLACK);
        text(dc, 0.5, 0.5, fitText(dc, sample, width, 0.36, BOLD), value);
    }

    // All green and a tick: done.
    function done(dc as Dc) as Void {
        marks(dc, 0, 360, 0x00AA00);
        ring(dc, 0x00AA00, THICK);
        color(dc, 0x00FF00);
        shape(dc, dc.getWidth() * 0.5, dc.getHeight() * 0.525, dc.getWidth() * 0.30, [
            [-0.5, 0.02], [-0.36, -0.12], [-0.12, 0.12], [0.36, -0.38], [0.5, -0.24], [-0.12, 0.4]
        ] as Array<Array<Float> >);
    }

    // The time of day comes for a moment when BACK is pressed while something runs.
    const CLOCK_MS = 5900;

    // As on the watch face: twelve hours, white hour, orange minutes.
    function clock(dc as Dc) as Void {
        var now = System.getClockTime();
        var hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
        var left = hour + ":";
        var right = now.min.format("%02d");
        var font = fitNumber(dc, "00:00", 0.62, 0.26, REGULAR);
        var width = dc.getWidth().toFloat();
        var leftWidth = dc.getTextWidthInPixels(left, font) / width;
        var rightWidth = dc.getTextWidthInPixels(right, font) / width;
        color(dc, Graphics.COLOR_WHITE);
        text(dc, 0.5 - rightWidth / 2, 0.5, font, left);
        color(dc, 0xFFAA00);
        text(dc, 0.5 + leftWidth / 2, 0.5, font, right);
    }

    // 4:05, 12:30, and from one hour 1:02:30.
    function duration(seconds as Number) as String {
        var text = (seconds / 60 % 60).format(seconds < 3600 ? "%d" : "%02d") + ":" + (seconds % 60).format("%02d");
        return seconds < 3600 ? text : (seconds / 3600) + ":" + text;
    }

    // Largest font in which the sample fits: width and capital height are
    // fractions of the screen. Watches with scalable fonts get the exact size,
    // others the nearest smaller built-in font.
    function fitText(dc as Dc, sample as String, width as Float, capHeight as Float,
            weight as Weight) as Graphics.FontType {
        var font = scaled(dc, sample, width, capHeight, weight);
        return font != null ? font : builtIn(dc, [
            Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY
        ] as Array<Graphics.FontDefinition>, sample, width, capHeight);
    }

    // Same, for digits only: the built-in number fonts have no letters.
    function fitNumber(dc as Dc, sample as String, width as Float, capHeight as Float,
            weight as Weight) as Graphics.FontType {
        var font = scaled(dc, sample, width, capHeight, weight);
        return font != null ? font : builtIn(dc, [
            Graphics.FONT_NUMBER_THAI_HOT, Graphics.FONT_NUMBER_HOT,
            Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_NUMBER_MILD,
            Graphics.FONT_LARGE, Graphics.FONT_MEDIUM
        ] as Array<Graphics.FontDefinition>, sample, width, capHeight);
    }

    // For an eye that is out of focus the regular weight is easier to read than
    // bold: the holes in 0, 6, 8 and 9 stay open. Bold is for the hour, which comes
    // first and which its hand shows as well, and for black on a bright background.
    // Wide is for the numerals of the dial: upright and broad, like on a dashboard.
    enum Weight { REGULAR, BOLD, WIDE }

    // By weight. The watch takes the first one it has.
    const FACES = [
        ["RobotoCondensedRegular", "RobotoRegular"],
        ["RobotoCondensedBold", "RobotoRegular"],
        ["Swiss721Bold", "RobotoCondensedBold", "RobotoRegular"]
    ] as Array<Array<String> >;

    const REFERENCE_SIZE = 100;
    const CAP_RATIO = 0.71; // Capital height of both weights relative to their size.

    // Loading a font is slow, so every size is loaded once.
    var fonts as Dictionary<Number, Graphics.VectorFont> = {} as Dictionary<Number, Graphics.VectorFont>;

    function scaled(dc as Dc, sample as String, width as Float, capHeight as Float,
            weight as Weight) as Graphics.VectorFont? {
        var reference = load(REFERENCE_SIZE, weight);
        if (reference == null) {
            return null;
        }
        var byWidth = dc.getWidth() * width * REFERENCE_SIZE / dc.getTextWidthInPixels(sample, reference);
        var byHeight = dc.getHeight() * capHeight / CAP_RATIO;
        var size = (byWidth < byHeight ? byWidth : byHeight).toNumber();
        return load(size - size % 2, weight);
    }

    function load(size as Number, weight as Weight) as Graphics.VectorFont? {
        if (!(Graphics has :getVectorFont)) {
            return null;
        }
        var key = size * 3 + (weight as Number);
        var font = fonts[key];
        if (font == null) {
            font = Graphics.getVectorFont({
                :face => FACES[weight as Number],
                :size => size
            });
            if (font != null) {
                fonts[key] = font;
            }
        }
        return font;
    }

    function builtIn(dc as Dc, candidates as Array<Graphics.FontDefinition>, sample as String,
            width as Float, capHeight as Float) as Graphics.FontDefinition {
        for (var i = 0; i < candidates.size(); i++) {
            var size = dc.getTextDimensions(sample, candidates[i]);
            // Built-in fonts carry padding: capitals fill about 60% of the height.
            if (size[0] <= dc.getWidth() * width && size[1] * 0.6 <= dc.getHeight() * capHeight) {
                return candidates[i];
            }
        }
        return candidates[candidates.size() - 1];
    }

    function text(dc as Dc, x as Float, y as Float, font as Graphics.FontType, value as String) as Void {
        dc.drawText(dc.getWidth() * x, dc.getHeight() * y, font, value, CENTERED);
    }

    // By day the watch face is black on white. Everything is drawn in the colors of the
    // night, and this turns them around. The apps never switch it on: they stay black.
    var day as Boolean = false;

    function color(dc as Dc, value as Number) as Void {
        dc.setColor(day ? byDay(value) : value, Graphics.COLOR_TRANSPARENT);
    }

    // Black and white change places. Of the colors, those that vanish on white get darker,
    // and the darkest shades, which only hint at something, get lighter.
    function byDay(value as Number) as Number {
        switch (value) {
            case 0x000000: return 0xFFFFFF;
            case 0xFFFFFF: return 0x000000;
            case 0xAAAAAA: return 0x555555;
            case 0x555555: return 0xAAAAAA;
            case 0x00FFFF: return 0x0055AA; // teal
            case 0x00AAAA: return 0x00AAAA;
            case 0x005555: return 0xAAFFFF;
            case 0xAAFF00: return 0x00AA00; // lime
            case 0x55AA00: return 0x55AA55;
            case 0x555500: return 0xAAFFAA;
            case 0xFFAA00: return 0xFF5500; // orange
            case 0xAA5500: return 0xFFAA55;
            case 0xFF55FF: return 0xAA00AA; // purple
            case 0xAA00FF: return 0xAA55FF;
            case 0x5500AA: return 0xFFAAFF;
            case 0xAA0000: return 0xFF5555; // red
            case 0x550000: return 0xFFAAAA;
            case 0x00AAFF: return 0x0055FF; // blue
            case 0x0055AA: return 0x55AAFF;
            default: return value;
        }
    }

    function clear(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, day ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
    }
}
