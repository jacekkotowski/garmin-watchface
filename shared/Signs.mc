import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// Signs right beside the buttons: what a press does now. And the arrow, which is also
// drawn large in the middle.
module Signs {
    typedef Outline as Array<Array<Float> >;

    // Where the buttons are, as clock angles.
    const UP = 270;
    const DOWN = 240;
    const START = 60;
    const BACK = 120;

    // Points to the right. It is as high above its middle as below it.
    const ARROW = [
        [-0.5, -0.12], [-0.02, -0.12], [-0.02, -0.34], [0.5, 0.0], [-0.02, 0.34], [-0.02, 0.12], [-0.5, 0.12]
    ] as Outline;
    const ARROW_UP = [
        [-0.12, 0.5], [-0.12, 0.02], [-0.34, 0.02], [0.0, -0.5], [0.34, 0.02], [0.12, 0.02], [0.12, 0.5]
    ] as Outline;
    const PLUS = [
        [-0.14, -0.5], [0.14, -0.5], [0.14, -0.14], [0.5, -0.14], [0.5, 0.14], [0.14, 0.14],
        [0.14, 0.5], [-0.14, 0.5], [-0.14, 0.14], [-0.5, 0.14], [-0.5, -0.14], [-0.14, -0.14]
    ] as Outline;

    function longer(dc as Dc) as Void {
        draw(dc, UP, 0.43, 0.11, [[0.0, -0.42], [0.5, 0.42], [-0.5, 0.42]] as Outline);
    }

    function shorter(dc as Dc) as Void {
        draw(dc, DOWN, 0.43, 0.11, [[0.0, 0.42], [0.5, -0.42], [-0.5, -0.42]] as Outline);
    }

    function go(dc as Dc) as Void {
        draw(dc, START, 0.43, 0.12, [[-0.4, -0.5], [0.5, 0.0], [-0.4, 0.5]] as Outline);
    }

    function end(dc as Dc) as Void {
        draw(dc, BACK, 0.43, 0.10, [[-0.5, -0.5], [0.5, -0.5], [0.5, 0.5], [-0.5, 0.5]] as Outline);
    }

    // At a clock angle and a distance from the middle. Sizes are parts of the screen width.
    function draw(dc as Dc, angle as Number, radius as Float, size as Float, outline as Outline) as Void {
        var middle = Dial.point(dc, angle, radius);
        Dial.shape(dc, middle[0], middle[1], dc.getWidth() * size, outline);
    }

    // The large arrow, to the right or to the left.
    function arrow(dc as Dc, x as Float, y as Float, size as Float, toRight as Boolean) as Void {
        var length = dc.getWidth() * size;
        Dial.shape(dc, dc.getWidth() * x, dc.getHeight() * y, toRight ? length : -length, ARROW);
    }

    // A phone with a cross on its screen: it does not answer.
    function noPhone(dc as Dc, height as Float) as Void {
        var w = dc.getWidth();
        var x = w * 0.5;
        var y = dc.getHeight() * height;
        Dial.color(dc, Graphics.COLOR_LT_GRAY);
        dc.fillRoundedRectangle(x - w * 0.063, y - w * 0.098, w * 0.126, w * 0.196, w * 0.028);
        Dial.color(dc, Graphics.COLOR_BLACK);
        dc.fillRoundedRectangle(x - w * 0.047, y - w * 0.082, w * 0.094, w * 0.164, w * 0.014);
        Dial.color(dc, Graphics.COLOR_LT_GRAY);
        dc.setPenWidth(Math.round(w * 0.016).toNumber());
        var arm = w * 0.024;
        dc.drawLine(x - arm, y - arm, x + arm, y + arm);
        dc.drawLine(x - arm, y + arm, x + arm, y - arm);
        dc.setPenWidth(1);
    }
}
