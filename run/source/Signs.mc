import Toybox.Graphics;
import Toybox.Lang;

// Signs right beside the buttons: what a press does now.
module Signs {
    typedef Outline as Array<Array<Float> >;

    // Where the buttons are, as clock angles.
    const UP = 270;
    const DOWN = 240;
    const START = 60;
    const BACK = 120;

    function longer(dc as Dc) as Void {
        draw(dc, UP, 0.11, [[0.0, -0.42], [0.5, 0.42], [-0.5, 0.42]] as Outline);
    }

    function shorter(dc as Dc) as Void {
        draw(dc, DOWN, 0.11, [[0.0, 0.42], [0.5, -0.42], [-0.5, -0.42]] as Outline);
    }

    function go(dc as Dc) as Void {
        draw(dc, START, 0.12, [[-0.4, -0.5], [0.5, 0.0], [-0.4, 0.5]] as Outline);
    }

    function end(dc as Dc) as Void {
        draw(dc, BACK, 0.10, [[-0.5, -0.5], [0.5, -0.5], [0.5, 0.5], [-0.5, 0.5]] as Outline);
    }

    function draw(dc as Dc, button as Number, size as Float, outline as Outline) as Void {
        var middle = Dial.point(dc, button, 0.43);
        Dial.shape(dc, middle[0], middle[1], dc.getWidth() * size, outline);
    }
}
