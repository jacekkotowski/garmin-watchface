import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

class ArcFaceView extends WatchUi.WatchFace {
    private const CENTERED = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    // Each side arc spans this many degrees, centered on 9 and 3 o'clock.
    private const ARC_SPAN = 90;

    private var _accent as Number = 0x00AAFF;
    private var _showSeconds as Boolean = true;
    private var _asleep as Boolean = false;
    private var _burnInProtection as Boolean = false;
    private var _timeFont as Graphics.FontDefinition = Graphics.FONT_NUMBER_MILD;

    function initialize() {
        WatchFace.initialize();
        var settings = System.getDeviceSettings();
        if (settings has :requiresBurnInProtection) {
            _burnInProtection = settings.requiresBurnInProtection;
        }
        loadSettings();
    }

    function loadSettings() as Void {
        var accent = Application.Properties.getValue("AccentColor");
        if (accent instanceof Number) {
            _accent = accent;
        }
        var showSeconds = Application.Properties.getValue("ShowSeconds");
        if (showSeconds instanceof Boolean) {
            _showSeconds = showSeconds;
        }
    }

    function onLayout(dc as Dc) as Void {
        // Pick the largest number font that leaves room for the arcs and rows.
        var fonts = [
            Graphics.FONT_NUMBER_THAI_HOT,
            Graphics.FONT_NUMBER_HOT,
            Graphics.FONT_NUMBER_MEDIUM,
            Graphics.FONT_NUMBER_MILD
        ] as Array<Graphics.FontDefinition>;
        for (var i = 0; i < fonts.size(); i++) {
            _timeFont = fonts[i];
            var size = dc.getTextDimensions("00:00", _timeFont);
            if (size[0] <= dc.getWidth() * 0.76 && size[1] <= dc.getHeight() * 0.42) {
                break;
            }
        }
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }

        if (_asleep && _burnInProtection) {
            drawAlwaysOn(dc);
        } else {
            drawFull(dc);
        }
    }

    function onEnterSleep() as Void {
        _asleep = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _asleep = false;
        WatchUi.requestUpdate();
    }

    private function drawFull(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;

        var battery = System.getSystemStats().battery;
        var batteryColor = battery <= 15 ? Graphics.COLOR_RED : 0x00FF55;
        drawGauge(dc, battery / 100.0, batteryColor, true);

        var info = ActivityMonitor.getInfo();
        var steps = info.steps;
        var goal = info.stepGoal;
        var progress = 0.0;
        if (steps != null && goal != null && goal > 0) {
            progress = steps.toFloat() / goal;
        }
        drawGauge(dc, progress, _accent, false);

        dc.setColor(batteryColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.11, Graphics.FONT_XTINY, battery.format("%d") + "%", CENTERED);

        var date = Time.Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.23, Graphics.FONT_TINY,
            Lang.format("$1$ $2$ $3$", [date.day_of_week, date.day, date.month]), CENTERED);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.46, _timeFont, timeString(), CENTERED);

        var heartRate = currentHeartRate();
        drawMetric(dc, w * 0.35, heartRate == null ? "--" : heartRate.toString(), "BPM");
        drawMetric(dc, w * 0.65, steps == null ? "--" : steps.toString(), "STEPS");

        // Outside high-power mode the screen refreshes once a minute, so
        // seconds would be stale.
        if (_showSeconds && !_asleep) {
            dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, h * 0.91, Graphics.FONT_TINY,
                System.getClockTime().sec.format("%02d"), CENTERED);
        }
    }

    // AMOLED always-on mode: few lit pixels, moved every minute to avoid burn-in.
    private function drawAlwaysOn(dc as Dc) as Void {
        var step = dc.getHeight() / 12;
        var minute = System.getClockTime().min;
        var dx = (minute % 3 - 1) * (step / 2);
        var dy = (minute % 5 - 2) * step;
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2 + dx, dc.getHeight() / 2 + dy,
            Graphics.FONT_NUMBER_MILD, timeString(), CENTERED);
    }

    // Side gauge filling from bottom to top. fraction is clamped to 0..1.
    private function drawGauge(dc as Dc, fraction as Float, color as Number, left as Boolean) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;
        var pen = dc.getWidth() / 32;
        var radius = cx - pen;
        var direction = left ? Graphics.ARC_CLOCKWISE : Graphics.ARC_COUNTER_CLOCKWISE;
        var start = left ? 180 + ARC_SPAN / 2 : 360 - ARC_SPAN / 2;
        var sign = left ? -1 : 1;

        dc.setPenWidth(pen);
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, cy, radius, direction, start, (start + sign * ARC_SPAN) % 360);

        if (fraction > 1.0) {
            fraction = 1.0;
        }
        // Equal start and end angles draw a full circle, so skip empty gauges.
        var sweep = (fraction * ARC_SPAN).toNumber();
        if (sweep > 0) {
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, radius, direction, start, (start + sign * sweep) % 360);
        }
        dc.setPenWidth(1);
    }

    private function drawMetric(dc as Dc, x as Float, value as String, label as String) as Void {
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, h * 0.70, Graphics.FONT_TINY, value, CENTERED);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, h * 0.79, Graphics.FONT_XTINY, label, CENTERED);
    }

    private function timeString() as String {
        var clock = System.getClockTime();
        var hour = clock.hour;
        if (System.getDeviceSettings().is24Hour) {
            return hour.format("%02d") + ":" + clock.min.format("%02d");
        }
        hour = hour % 12;
        if (hour == 0) {
            hour = 12;
        }
        return hour.toString() + ":" + clock.min.format("%02d");
    }

    private function currentHeartRate() as Number? {
        var activity = Activity.getActivityInfo();
        if (activity != null && activity.currentHeartRate != null) {
            return activity.currentHeartRate;
        }
        // Fall back to the most recent recorded sample.
        var sample = ActivityMonitor.getHeartRateHistory(1, true).next();
        if (sample != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
            return sample.heartRate;
        }
        return null;
    }
}
