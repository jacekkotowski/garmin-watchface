import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Sensor;
import Toybox.System;
import Toybox.WatchUi;

// Slow breathing, six breaths a minute: in for 4 seconds while the ring of light grows,
// out for 6 while it shrinks. Nothing else is on the screen. One vibration means in,
// two short ones mean out, so it also works without looking. Red above 120 beats per
// minute, green below: breathe until it is green. Gray without a pulse.
class BreatheView extends ToolView {
    private const IN_MS = 4000;
    private const BREATH_MS = 10000;
    private const HEART_LIMIT = 120;
    // Radius of the ring, empty and full.
    private const SMALL = 0.115;
    private const LARGE = 0.445;

    private var _startedAt as Number = 0;
    private var _in as Boolean = false;

    function initialize() {
        ToolView.initialize(100);
    }

    function onShow() as Void {
        if (Sensor has :enableSensorType) {
            Sensor.enableSensorType(Sensor.SENSOR_ONBOARD_HEARTRATE);
        }
        restart();
        ToolView.onShow();
    }

    // Begins with a breath in.
    function restart() as Void {
        _startedAt = System.getTimer();
        _in = false;
    }

    function tick() as Void {
        var isIn = elapsed() < IN_MS;
        if (isIn != _in) {
            _in = isIn;
            if (isIn) {
                Tools.buzz(75, 300);
            } else if (Attention has :vibrate) {
                Attention.vibrate([
                    new Attention.VibeProfile(50, 100),
                    new Attention.VibeProfile(0, 100),
                    new Attention.VibeProfile(50, 100)
                ]);
            }
        }
        WatchUi.requestUpdate();
    }

    // Milliseconds since this breath began.
    private function elapsed() as Number {
        return (System.getTimer() - _startedAt) % BREATH_MS;
    }

    function onUpdate(dc as Dc) as Void {
        Dial.clear(dc);
        var time = elapsed();
        // 0 = empty, 1 = full, slowing down at both ends like a real breath.
        var part = time < IN_MS ? time / IN_MS.toFloat() : 1 - (time - IN_MS) / (BREATH_MS - IN_MS).toFloat();
        var full = (1 - Math.cos(Math.PI * part)) / 2;
        var radius = (dc.getWidth() * (SMALL + (LARGE - SMALL) * full)).toFloat();
        var rate = Sensor.getInfo().heartRate;
        // A bright line with a dark one on both sides: it glows.
        drawCircle(dc, radius, 0.080, rate == null ? 0x555555 : (rate > HEART_LIMIT ? 0x550000 : 0x005500));
        drawCircle(dc, radius, 0.034, rate == null ? 0xAAAAAA : (rate > HEART_LIMIT ? 0xFF0000 : 0x00AA00));
    }

    private function drawCircle(dc as Dc, radius as Float, line as Float, color as Number) as Void {
        Dial.color(dc, color);
        dc.setPenWidth(Math.round(dc.getWidth() * line).toNumber());
        dc.drawCircle(dc.getWidth() / 2, dc.getHeight() / 2, radius);
        dc.setPenWidth(1);
    }
}

class BreatheDelegate extends ToolDelegate {
    private var _view as BreatheView;

    function initialize(view as BreatheView) {
        ToolDelegate.initialize(Tools.BREATHE);
        _view = view;
    }

    function act() as Void {
        _view.restart();
    }
}
