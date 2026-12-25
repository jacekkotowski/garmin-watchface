import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// Drawing helpers shared by the watch face and both apps.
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

    // Band from inner to outer radius, clockwise between two clock angles.
    function band(dc as Dc, from as Numeric, to as Numeric, inner as Float, outer as Float) as Void {
        // Equal start and end angles would draw a full circle.
        if (to - from < 1) {
            return;
        }
        var w = dc.getWidth();
        dc.setPenWidth((w * (outer - inner)).toNumber());
        var r = w * (inner + outer) / 2;
        // A full turn gives equal angles, which draws the full circle we want.
        dc.drawArc(w / 2, dc.getHeight() / 2, r, Graphics.ARC_CLOCKWISE,
            garminAngle(from), garminAngle(to));
        dc.setPenWidth(1);
    }

    // Straight radial bar, used for ticks and hands.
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

    // The white pointer at the edge: where you aim, or the present hour. From the inside
    // out, as pairs [radius, half width].
    const HERE = [[0.38, 0.022], [0.43, 0.04], [0.50, 0.0]] as Array<Array<Float> >;

    // Pointer on a black edge, so that it never runs together with what it covers.
    function pointer(dc as Dc, angle as Numeric, outline as Array<Array<Float> >, value as Number) as Void {
        color(dc, Graphics.COLOR_BLACK);
        along(dc, angle, outline, 0.012);
        color(dc, value);
        along(dc, angle, outline, 0.0);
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

    // Any other shape. x, y and size are in pixels, the outline in parts of the
    // size, measured from the middle.
    function shape(dc as Dc, x as Float, y as Float, size as Float, outline as Array<Array<Float> >) as Void {
        var points = new Array<Graphics.Point2D>[outline.size()];
        for (var i = 0; i < outline.size(); i++) {
            points[i] = [x + outline[i][0] * size, y + outline[i][1] * size];
        }
        dc.fillPolygon(points);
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
    enum Weight { REGULAR, BOLD }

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
        var key = size * 2 + (weight == BOLD ? 1 : 0);
        var font = fonts[key];
        if (font == null) {
            font = Graphics.getVectorFont({
                :face => weight == BOLD ? "RobotoCondensedBold" : "RobotoCondensedRegular",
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

    function color(dc as Dc, value as Number) as Void {
        dc.setColor(value, Graphics.COLOR_TRANSPARENT);
    }

    function clear(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
    }

    function garminAngle(clockAngle as Numeric) as Number {
        var a = (90 - clockAngle).toNumber() % 360;
        return a < 0 ? a + 360 : a;
    }
}
