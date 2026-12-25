import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

// Home screen: the hour and minute stand as big numbers where the hands of an
// analog watch would point. Heart rate is a real third hand that runs behind
// them; its color is repeated by the marks around the edge.
class CalmFaceView extends WatchUi.WatchFace {
    private const HOUR_COLOR = 0xFFFFFF;
    private const MINUTE_COLOR = 0xFFAA00;
    private const CALM_COLOR = 0x00AA00;
    private const HIGH_COLOR = 0xFF0000;
    private const STEM_COLOR = 0x555555;

    // Sizes and distances are fractions of the screen.
    private const ONE_DIGIT_HOUR = 0.34;
    private const TWO_DIGIT_HOUR = 0.28;
    private const MINUTE_HEIGHT = 0.20;
    // Largest note that finds a free place at every minute of the day.
    private const NOTE_HEIGHT = 0.14;
    private const DATE_HEIGHT = 0.15;
    private const NUMBER_EDGE = 0.45; // Numbers stay inside this radius.
    private const GAP = 0.02;
    private const WEATHER_MS = 60000;
    private const MESSAGE_MS = 5000;
    private const LOW_BATTERY = 10; // Percent; below it one digit is enough, so it can be big.

    private var _limit as Number = 120;
    private var _asleep as Boolean = false;
    private var _burnInProtection as Boolean = false;
    private var _weatherSince as Number?;
    private var _missingSince as Number?;
    private var _hourFont as Graphics.FontType = Graphics.FONT_NUMBER_MILD;
    private var _minuteFont as Graphics.FontType = Graphics.FONT_NUMBER_MILD;
    // Centers of the numbers, worked out once a minute.
    private var _layoutKey as Number = -1;
    private var _hourAt as [Float, Float] = [0.5, 0.5] as [Float, Float];
    private var _minuteAt as [Float, Float] = [0.5, 0.5] as [Float, Float];
    // One quiet message in the free space: a symbol with a short number, the date
    // (no symbol) or the pressure arrow (no text).
    private var _noteAt as [Float, Float]? = null;
    private var _noteSize as [Float, Float] = [0.0, 0.0] as [Float, Float];
    private var _noteSymbol as Symbols.Symbol? = null;
    private var _noteText as String? = null;
    private var _noteFont as Graphics.FontType = Graphics.FONT_SMALL;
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
        _minuteFont = Dial.fitNumber(dc, "00", 0.30, MINUTE_HEIGHT, Dial.REGULAR);
    }

    function isWeatherOpen() as Boolean {
        return _weatherSince != null;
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
        var hour = clock.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12 == 0 ? 12 : hour % 12;
        }
        var hourText = hour.toString();
        var minuteText = clock.min.format("%02d");
        var rate = dim ? null : currentHeartRate();

        var key = clock.hour * 60 + clock.min;
        if (key != _layoutKey) {
            _layoutKey = key;
            var height = hour < 10 ? ONE_DIGIT_HOUR : TWO_DIGIT_HOUR;
            _hourFont = Dial.fitNumber(dc, hour < 10 ? "0" : "00", 0.42, height, Dial.BOLD);
            _noteSize = chooseNote(dc);
            arrange(hourAngle, minuteAngle, rate == null ? null : handAngle(rate),
                [widthOf(dc, hourText, _hourFont), height] as [Float, Float],
                [widthOf(dc, minuteText, _minuteFont), MINUTE_HEIGHT] as [Float, Float]);
        }

        if (dim) {
            drawNumber(dc, _minuteAt, true, 0xAA5500, _minuteFont, minuteText);
            drawNumber(dc, _hourAt, true, Graphics.COLOR_LT_GRAY, _hourFont, hourText);
            return;
        }

        drawRim(dc, hourAngle, minuteAngle, rate);
        // True hand positions, even when the numbers had to move apart.
        Dial.color(dc, HOUR_COLOR);
        Dial.bar(dc, hourAngle, 0.45, 0.5, 0.06);
        Dial.color(dc, MINUTE_COLOR);
        Dial.bar(dc, minuteAngle, 0.45, 0.5, 0.04);
        if (rate != null) {
            drawHeartHand(dc, rate);
        }

        var noteAt = _noteAt;
        if (noteAt != null) {
            drawNote(dc, noteAt);
        }
        drawNumber(dc, _minuteAt, false, MINUTE_COLOR, _minuteFont, minuteText);
        drawNumber(dc, _hourAt, false, HOUR_COLOR, _hourFont, hourText);
    }

    // Decides what the free space says, the most urgent first. Returns its size.
    private function chooseNote(dc as Dc) as [Float, Float] {
        _noteSymbol = null;
        _noteText = null;
        var stats = System.getSystemStats();
        if (stats.battery < LOW_BATTERY && !stats.charging) {
            return symbolNote(dc, Symbols.BATTERY, stats.battery.toNumber() + "%");
        }
        var warning = _weather.warning();
        if (warning != null) {
            return symbolNote(dc, warning[0], timeLeft(warning[1]));
        }
        var daylight = Daylight.left();
        if (daylight != null && daylight <= 3600) {
            return symbolNote(dc, Symbols.DUSK, timeLeft(daylight));
        }
        if (_pressure.isChanging()) {
            return [0.20, 0.17] as [Float, Float];
        }
        var day = Time.Gregorian.info(Time.now(), Time.FORMAT_SHORT).day.toString();
        _noteText = day;
        _noteFont = Dial.fitNumber(dc, "00", 0.22, DATE_HEIGHT, Dial.REGULAR);
        return [widthOf(dc, day, _noteFont), DATE_HEIGHT] as [Float, Float];
    }

    private function symbolNote(dc as Dc, symbol as Symbols.Symbol, text as String) as [Float, Float] {
        _noteSymbol = symbol;
        _noteText = text;
        _noteFont = Dial.fitText(dc, text, 0.20, NOTE_HEIGHT, Dial.REGULAR);
        return [NOTE_HEIGHT + 0.01 + widthOf(dc, text, _noteFont), NOTE_HEIGHT] as [Float, Float];
    }

    // "2h" is hours. A number alone is minutes, in steps of five.
    private function timeLeft(seconds as Number) as String {
        return seconds >= 3600 ? (seconds + 1800) / 3600 + "h" : ((seconds + 299) / 300 * 5).toString();
    }

    private function drawNote(dc as Dc, at as [Float, Float]) as Void {
        var w = dc.getWidth();
        var y = at[1] * dc.getHeight();
        var text = _noteText;
        if (text == null) {
            _pressure.drawArrow(dc, at[0] * w, y, _noteSize[1] * w * 1.2);
            return;
        }
        var symbol = _noteSymbol;
        if (symbol == null) {
            drawNumber(dc, at, false, Graphics.COLOR_LT_GRAY, _noteFont, text);
            return;
        }
        // The symbol fills a square on the left, the number the rest.
        var x = (at[0] - _noteSize[0] / 2 + NOTE_HEIGHT / 2) * w;
        Dial.color(dc, Graphics.COLOR_BLACK);
        dc.fillCircle(x, y, NOTE_HEIGHT * 0.62 * w);
        Symbols.draw(dc, symbol, x, y, NOTE_HEIGHT * w);
        var right = at[0] + _noteSize[0] / 2 - widthOf(dc, text, _noteFont) / 2;
        drawNumber(dc, [right, at[1]] as [Float, Float], false, Graphics.COLOR_WHITE, _noteFont, text);
    }

    private function widthOf(dc as Dc, value as String, font as Graphics.FontType) as Float {
        return dc.getTextWidthInPixels(value, font) / dc.getWidth().toFloat();
    }

    // Puts each number as far out along its hand as it fits. When they would
    // overlap, both slide around the dial until they do not. The note takes the
    // free place farthest from both and from the heart hand.
    // Sizes are [width, height].
    private function arrange(hourAngle as Float, minuteAngle as Float, heartAngle as Float?,
            hourSize as [Float, Float], minuteSize as [Float, Float]) as Void {
        var noteSize = _noteSize;
        var gap = minuteAngle - hourAngle;
        if (gap > 180) {
            gap -= 360;
        } else if (gap <= -180) {
            gap += 360;
        }
        var side = gap < 0 ? -1 : 1;
        for (var push = 0; push < 126; push += 3) {
            _hourAt = place(hourAngle - side * push * 0.4, hourSize, NUMBER_EDGE);
            _minuteAt = place(minuteAngle + side * push * 0.6, minuteSize, NUMBER_EDGE);
            if (!overlap(_hourAt, hourSize, _minuteAt, minuteSize)) {
                break;
            }
        }

        _noteAt = null;
        var best = 0.0;
        for (var angle = 0; angle < 360; angle += 10) {
            var at = place(angle, noteSize, 0.43);
            if (overlap(at, noteSize, _hourAt, hourSize) || overlap(at, noteSize, _minuteAt, minuteSize)) {
                continue;
            }
            var toHour = squaredDistance(at, _hourAt);
            var toMinute = squaredDistance(at, _minuteAt);
            var nearest = toHour < toMinute ? toHour : toMinute;
            if (heartAngle != null) {
                var toHand = squaredDistanceToHand(at, heartAngle);
                nearest = toHand < nearest ? toHand : nearest;
            }
            if (nearest > best) {
                best = nearest;
                _noteAt = at;
            }
        }
    }

    // Farthest center along a clock angle at which the box stays inside a radius.
    private function place(angle as Numeric, size as [Float, Float], edge as Float) as [Float, Float] {
        var a = Math.toRadians(angle);
        var x = Math.sin(a);
        var y = -Math.cos(a);
        // The far corner lies on the circle: r^2 + 2br + c = 0.
        var b = x.abs() * size[0] / 2 + y.abs() * size[1] / 2;
        var c = (size[0] * size[0] + size[1] * size[1]) / 4 - edge * edge;
        var r = Math.sqrt(b * b - c) - b;
        return [(0.5 + r * x).toFloat(), (0.5 + r * y).toFloat()] as [Float, Float];
    }

    private function overlap(a as [Float, Float], sizeA as [Float, Float],
            b as [Float, Float], sizeB as [Float, Float]) as Boolean {
        return (a[0] - b[0]).abs() < (sizeA[0] + sizeB[0]) / 2 + GAP
            && (a[1] - b[1]).abs() < (sizeA[1] + sizeB[1]) / 2 + GAP;
    }

    private function squaredDistance(a as [Float, Float], b as [Float, Float]) as Float {
        var x = a[0] - b[0];
        var y = a[1] - b[1];
        return x * x + y * y;
    }

    // The hand is a line from the center outwards.
    private function squaredDistanceToHand(at as [Float, Float], angle as Float) as Float {
        var a = Math.toRadians(angle);
        var x = Math.sin(a);
        var y = -Math.cos(a);
        var along = (at[0] - 0.5) * x + (at[1] - 0.5) * y;
        if (along < 0) {
            along = 0.0;
        } else if (along > 0.49) {
            along = 0.49;
        }
        return squaredDistance(at, [(0.5 + along * x).toFloat(), (0.5 + along * y).toFloat()] as [Float, Float]);
    }

    private function drawNumber(dc as Dc, at as [Float, Float], dim as Boolean, color as Number,
            font as Graphics.FontType, value as String) as Void {
        var w = dc.getWidth();
        var x = at[0] * w;
        var y = at[1] * dc.getHeight();
        if (dim) {
            // Always-on mode: wander so that no pixel stays lit for long.
            var minute = System.getClockTime().min;
            x += (minute % 3 - 1) * w * 0.025;
            y += (minute / 3 % 3 - 1) * w * 0.025;
        } else {
            // Black outline, so that the hand passes behind the number.
            Dial.color(dc, Graphics.COLOR_BLACK);
            var edge = w * 0.016;
            for (var i = 0; i < 8; i++) {
                var a = i * Math.PI / 4;
                dc.drawText(x + edge * Math.cos(a), y + edge * Math.sin(a), font, value, Dial.CENTERED);
            }
        }
        Dial.color(dc, color);
        dc.drawText(x, y, font, value, Dial.CENTERED);
    }

    // Heart rate is the third hand. It makes two laps, 60 bpm each, so one minute
    // mark is one beat: with the default limit a dark green lap from 60 to 120 and a
    // red lap from 120 to 180. Slower or faster than that, it waits at the top.
    private function handAngle(rate as Number) as Float {
        var angle = (rate - _limit) * 6.0;
        return angle > 360 ? 360.0 : (angle < -360 ? -360.0 : angle);
    }

    private function drawHeartHand(dc as Dc, rate as Number) as Void {
        var angle = handAngle(rate);
        // Sport watch hand: gray stem, colored blade with a shoulder and a sharp
        // point, and a ring at the hub. Each pair is [radius, half width].
        var stem = [[0.0, 0.026], [0.16, 0.032]] as Array<Array<Float> >;
        var blade = [[0.15, 0.032], [0.31, 0.056], [0.49, 0.0]] as Array<Array<Float> >;
        var w = dc.getWidth();
        Dial.color(dc, Graphics.COLOR_BLACK);
        drawShape(dc, angle, stem, 0.012);
        drawShape(dc, angle, blade, 0.012);
        Dial.color(dc, STEM_COLOR);
        drawShape(dc, angle, stem, 0.0);
        dc.fillCircle(w / 2, w / 2, w * 0.045);
        Dial.color(dc, rate > _limit ? HIGH_COLOR : CALM_COLOR);
        drawShape(dc, angle, blade, 0.0);
        if (rate <= _limit) {
            // The screen has no green between these two: a very dark blade with
            // a lighter edge looks darker but stays visible.
            Dial.color(dc, 0x005500);
            drawShape(dc, angle, [[0.165, 0.018], [0.31, 0.040], [0.45, 0.0]] as Array<Array<Float> >, 0.0);
        }
        Dial.color(dc, Graphics.COLOR_BLACK);
        dc.fillCircle(w / 2, w / 2, w * 0.02);
    }

    // Shape mirrored along a clock angle, optionally wider by a margin.
    private function drawShape(dc as Dc, angle as Float, outline as Array<Array<Float> >, margin as Float) as Void {
        var a = Math.toRadians(angle);
        var n = outline.size();
        var points = new Array<Graphics.Point2D>[n * 2];
        for (var i = 0; i < n; i++) {
            var p = Dial.point(dc, angle, outline[i][0]);
            var half = (outline[i][1] + margin) * dc.getWidth();
            var x = half * Math.cos(a);
            var y = half * Math.sin(a);
            points[i] = [p[0] - x, p[1] - y];
            points[n * 2 - 1 - i] = [p[0] + x, p[1] + y];
        }
        dc.fillPolygon(points);
    }

    // Long marks every five minutes, short ones every minute. They glow only
    // where the hands point; the rest of the edge is dark. Gray without a pulse.
    private function drawRim(dc as Dc, hourAngle as Float, minuteAngle as Float, rate as Number?) as Void {
        var bright = Graphics.COLOR_LT_GRAY as Number;
        var soft = Graphics.COLOR_DK_GRAY as Number;
        if (rate != null) {
            bright = rate > _limit ? HIGH_COLOR : CALM_COLOR;
            soft = rate > _limit ? 0xAA0000 : 0x005500;
        }
        for (var i = 0; i < 60; i++) {
            var a = distance(i * 6.0, minuteAngle);
            var b = distance(i * 6.0, hourAngle);
            var near = a < b ? a : b;
            if (near > 36) {
                continue;
            }
            Dial.color(dc, near <= 18 ? bright : soft);
            if (i % 5 == 0) {
                Dial.bar(dc, i * 6, 0.455, 0.5, 0.035);
            } else {
                Dial.bar(dc, i * 6, 0.478, 0.5, 0.014);
            }
        }
    }

    // Shortest way between two clock angles, 0..180.
    private function distance(a as Float, b as Float) as Float {
        var d = (a - b).abs();
        return d > 180 ? 360 - d : d;
    }

    private function drawToolsMissing(dc as Dc) as Void {
        var font = Dial.fitText(dc, "Calm Tools", 0.80, 0.14, Dial.REGULAR);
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
