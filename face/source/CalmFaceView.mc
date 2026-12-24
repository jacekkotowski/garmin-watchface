import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

// Home screen: the hour and minute stand as big numbers where the hands of an
// analog watch would point. Heart rate is the third arrow, in the middle; its
// color is repeated by the ring of marks around the edge.
class CalmFaceView extends WatchUi.WatchFace {
    private const HOUR_COLOR = 0xFFFFFF;
    private const MINUTE_COLOR = 0xFFAA00;
    private const CALM_COLOR = 0x00FF55;
    private const HIGH_COLOR = 0xFF0000;

    // Closest the two numbers may get before they are pushed apart, in degrees.
    private const MIN_GAP = 52.0;
    private const WEATHER_MS = 60000;
    private const MESSAGE_MS = 5000;

    private var _limit as Number = 60;
    private var _asleep as Boolean = false;
    private var _burnInProtection as Boolean = false;
    private var _weatherSince as Number?;
    private var _missingSince as Number?;
    private var _numberFont as Graphics.FontDefinition = Graphics.FONT_NUMBER_MILD;
    private var _pressure as PressureTrend = new PressureTrend();
    private var _weather as WeatherPage = new WeatherPage(_pressure);

    function initialize() {
        WatchFace.initialize();
        var settings = System.getDeviceSettings();
        if (settings has :requiresBurnInProtection) {
            _burnInProtection = settings.requiresBurnInProtection;
        }
        loadSettings();
    }

    function loadSettings() as Void {
        var limit = Application.Properties.getValue("HeartLimit");
        if (limit instanceof Number) {
            _limit = limit;
        }
    }

    function onLayout(dc as Dc) as Void {
        _numberFont = Dial.fitFont(dc, Dial.numberFonts(), "00", 0.28, 0.34);
    }

    function toggleWeather() as Void {
        _weatherSince = _weatherSince == null ? System.getTimer() : null;
        WatchUi.requestUpdate();
    }

    function showToolsMissing() as Void {
        _missingSince = System.getTimer();
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        Dial.clear(dc);

        var since = _weatherSince;
        if (since != null && System.getTimer() - since > WEATHER_MS) {
            _weatherSince = null;
        }
        var missing = _missingSince;
        if (missing != null && System.getTimer() - missing > MESSAGE_MS) {
            _missingSince = null;
        }

        if (_asleep && _burnInProtection) {
            drawTime(dc, true);
        } else if (_missingSince != null) {
            drawToolsMissing(dc);
        } else if (_weatherSince != null) {
            _weather.draw(dc);
        } else {
            drawHeart(dc);
            drawTime(dc, false);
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

    private function drawTime(dc as Dc, dim as Boolean) as Void {
        var clock = System.getClockTime();
        var minuteAngle = clock.min * 6.0;
        var hourAngle = (clock.hour % 12) * 30.0 + clock.min * 0.5;

        // Signed distance from the minute to the hour hand, -180..180.
        var gap = hourAngle - minuteAngle;
        if (gap > 180) {
            gap -= 360;
        } else if (gap < -180) {
            gap += 360;
        }
        // Push the numbers apart when they would overlap. The rim marks below
        // always stay at the true hand positions.
        var push = 0.0;
        if (gap.abs() < MIN_GAP) {
            push = (MIN_GAP - gap.abs()) / 2 * (gap < 0 ? -1 : 1);
        }

        var hour = clock.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12 == 0 ? 12 : hour % 12;
        }

        // In always-on mode, wander slightly so no pixel stays lit for long.
        var radius = dim ? 0.24 + 0.03 * (clock.min % 4) : 0.315;
        var hourColor = dim ? Graphics.COLOR_LT_GRAY : HOUR_COLOR;
        var minuteColor = dim ? 0xAA5500 : MINUTE_COLOR;

        if (!dim) {
            Dial.color(dc, hourColor);
            Dial.bar(dc, hourAngle, 0.44, 0.5, 0.055);
            Dial.color(dc, minuteColor);
            Dial.bar(dc, minuteAngle, 0.44, 0.5, 0.035);
        }
        drawNumber(dc, hourAngle + push, radius, hourColor, hour.toString());
        drawNumber(dc, minuteAngle - push, radius, minuteColor, clock.min.format("%02d"));

        if (!dim) {
            drawTraveler(dc, minuteAngle + gap / 2 + 180);
        }
    }

    private function drawNumber(dc as Dc, angle as Float, radius as Float, color as Number, value as String) as Void {
        var p = Dial.point(dc, angle, radius);
        Dial.color(dc, color);
        dc.drawText(p[0], p[1], _numberFont, value, Dial.CENTERED);
    }

    // Green disc up to the limit, red above it. The pointer is the third hand:
    // straight up is the limit, leaning left is calmer, leaning right is faster.
    private function drawHeart(dc as Dc) as Void {
        var rate = currentHeartRate();
        if (rate == null) {
            Dial.color(dc, Graphics.COLOR_DK_GRAY);
            dc.fillCircle(dc.getWidth() / 2, dc.getHeight() / 2, dc.getWidth() * 0.05);
            return;
        }
        var high = rate > _limit;
        var angle = (rate - _limit) * 1.5;
        if (angle > 135) {
            angle = 135.0;
        } else if (angle < -135) {
            angle = -135.0;
        }
        Dial.color(dc, high ? HIGH_COLOR : CALM_COLOR);
        dc.fillCircle(dc.getWidth() / 2, dc.getHeight() / 2, dc.getWidth() * 0.14);
        Dial.wedge(dc, angle, 0.195, 0.13, 22);
        drawRing(dc, high);

        var value = rate.toString();
        Dial.color(dc, high ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK);
        Dial.text(dc, 0.5, 0.5, Dial.fitFont(dc, Dial.numberFonts(), value, 0.225, 0.24), value);
    }

    // The ring glows where the hands point and stays quiet elsewhere.
    private function drawRing(dc as Dc, high as Boolean) as Void {
        var clock = System.getClockTime();
        var minuteAngle = clock.min * 6.0;
        var hourAngle = (clock.hour % 12) * 30.0 + clock.min * 0.5;
        for (var i = 0; i < 60; i++) {
            var a = distance(i * 6.0, minuteAngle);
            var b = distance(i * 6.0, hourAngle);
            var near = a < b ? a : b;
            if (near <= 18) {
                Dial.color(dc, high ? HIGH_COLOR : CALM_COLOR);
            } else if (near <= 36) {
                Dial.color(dc, high ? 0xAA0000 : 0x00AA55);
            } else {
                Dial.color(dc, high ? 0x550000 : 0x005500);
            }
            Dial.bar(dc, i * 6, 0.47, 0.5, 0.022);
        }
    }

    // Shortest way between two clock angles, 0..180.
    private function distance(a as Float, b as Float) as Float {
        var d = (a - b).abs();
        return d > 180 ? 360 - d : d;
    }

    // Temperature and date travel to the empty half of the dial. When the
    // weather is turning, the pressure arrow takes their place.
    private function drawTraveler(dc as Dc, angle as Float) as Void {
        var p = Dial.point(dc, angle, 0.31);
        if (_pressure.isChanging()) {
            _pressure.drawArrow(dc, p[0], p[1], dc.getWidth() * 0.075);
            return;
        }
        var x = p[0] / dc.getWidth();
        var y = p[1] / dc.getHeight();
        var date = Time.Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var day = date.day_of_week.toString() + " " + date.day;
        var temperature = _weather.temperatureLabel();
        Dial.color(dc, Graphics.COLOR_LT_GRAY);
        if (temperature == null) {
            Dial.text(dc, x, y, Dial.fitFont(dc, Dial.textFonts(), day, 0.28, 0.2), day);
            return;
        }
        Dial.text(dc, x, y - 0.055, Dial.fitFont(dc, Dial.textFonts(), temperature, 0.28, 0.2), temperature);
        Dial.text(dc, x, y + 0.055, Dial.fitFont(dc, Dial.textFonts(), day, 0.28, 0.12), day);
    }

    private function drawToolsMissing(dc as Dc) as Void {
        var font = Dial.fitFont(dc, Dial.textFonts(), "Calm Tools", 0.8, 0.2);
        Dial.color(dc, MINUTE_COLOR);
        Dial.text(dc, 0.5, 0.40, font, "Install");
        Dial.text(dc, 0.5, 0.58, font, "Calm Tools");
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
