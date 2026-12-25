import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

// Home screen: a sport watch that shows only what its hands point at. The hour and the
// minute stand as numbers at the tips of their hands, and a few marks light up beside
// them; the rest of the dial stays black. When all is well that is all. The heart hand
// and one note come only when they have something to say.
class CalmFaceView extends WatchUi.WatchFace {
    private const HOUR_COLOR = 0xFFFFFF;
    private const MINUTE_COLOR = 0xFFAA00;
    private const CALM_COLOR = 0x00AA00;
    private const HIGH_COLOR = 0xFF0000;

    // Sizes and distances are fractions of the screen.
    private const HOUR_HAND = 0.18;
    private const MINUTE_HAND = 0.235;
    // The largest numbers that leave room for the hands at every minute of the day.
    private const ONE_DIGIT_HOUR = 0.265;
    private const TWO_DIGIT_HOUR = 0.23;
    private const MINUTE_HEIGHT = 0.165;
    private const NOTE_HEIGHT = 0.14;
    // Numbers stay inside this radius, the note inside the other.
    private const EDGE = 0.485;
    private const NOTE_EDGE = 0.47;
    // Farthest that a number moves away from its hand, and the steps, in degrees.
    private const FARTHEST = 48;
    private const STEP = 4;
    // The heart hand comes this many beats below the limit. It goes a little
    // lower, so that it does not come and go all the time.
    private const HAND_COMES = 20;
    private const HAND_GOES = 25;
    private const HEART_FRESH_S = 300;
    private const WEATHER_MS = 60000;
    private const MESSAGE_MS = 5000;
    private const LOW_BATTERY = 10; // Percent; below it one digit is enough, so it can be big.

    private var _limit as Number = 120;
    private var _asleep as Boolean = false;
    private var _burnInProtection as Boolean = false;
    private var _handOut as Boolean = false;
    private var _weatherSince as Number?;
    private var _missingSince as Number?;
    private var _hourFont as Graphics.FontType = Graphics.FONT_NUMBER_MILD;
    private var _minuteFont as Graphics.FontType = Graphics.FONT_NUMBER_MILD;
    // Centers and sizes [width, height] of the numbers, worked out once a minute.
    private var _layoutKey as Number = -1;
    private var _edge as Float = EDGE;
    private var _hourAt as [Float, Float] = [0.5, 0.5] as [Float, Float];
    private var _hourSize as [Float, Float] = [0.0, 0.0] as [Float, Float];
    private var _minuteAt as [Float, Float] = [0.5, 0.5] as [Float, Float];
    private var _minuteSize as [Float, Float] = [0.0, 0.0] as [Float, Float];
    // One note in the free space: a symbol with a short number, or the pressure
    // arrow (no text). No size: nothing to say. It stands at this clock angle.
    private var _noteSize as [Float, Float]? = null;
    private var _noteAngle as Number? = null;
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
        var rate = dim ? null : raisedHeartRate();

        var key = clock.hour * 60 + clock.min + (dim ? 1440 : 0);
        if (key != _layoutKey) {
            _layoutKey = key;
            var height = hour < 10 ? ONE_DIGIT_HOUR : TWO_DIGIT_HOUR;
            _hourFont = Dial.fitNumber(dc, hour < 10 ? "0" : "00", 0.45, height, Dial.BOLD);
            _hourSize = [widthOf(dc, hourText, _hourFont), height] as [Float, Float];
            _minuteSize = [widthOf(dc, minuteText, _minuteFont), MINUTE_HEIGHT] as [Float, Float];
            // Dim numbers need room to wander.
            _edge = dim ? EDGE - 0.035 : EDGE;
            arrange(hourAngle, minuteAngle);
            if (!dim) {
                _noteSize = chooseNote(dc);
                placeNote(hourAngle, minuteAngle, rate == null ? null : handAngle(rate));
            }
        }

        if (dim) {
            drawDim(dc, _minuteAt, 0xAA5500, _minuteFont, minuteText);
            drawDim(dc, _hourAt, Graphics.COLOR_LT_GRAY, _hourFont, hourText);
            return;
        }

        var high = rate != null && rate > _limit;
        drawRim(dc, hourAngle, minuteAngle, high);
        if (rate != null) {
            drawHeartHand(dc, handAngle(rate), high);
        }
        Dial.hand(dc, hourAngle, 0.055, HOUR_HAND, 0.032, HOUR_COLOR);
        Dial.hand(dc, minuteAngle, 0.065, MINUTE_HAND, 0.027, MINUTE_COLOR);
        Dial.hub(dc, rate == null ? Graphics.COLOR_LT_GRAY : (high ? HIGH_COLOR : CALM_COLOR));
        drawNote(dc, rate != null);
        if (rate != null) {
            cover(dc, _minuteAt, _minuteSize);
            cover(dc, _hourAt, _hourSize);
        }
        drawNumber(dc, _minuteAt, MINUTE_COLOR, _minuteFont, minuteText);
        drawNumber(dc, _hourAt, HOUR_COLOR, _hourFont, hourText);
    }

    // Black below whatever is written, so that the heart hand passes behind it.
    private function cover(dc as Dc, at as [Float, Float], size as [Float, Float]) as Void {
        var w = dc.getWidth();
        Dial.color(dc, Graphics.COLOR_BLACK);
        dc.fillRectangle((at[0] - size[0] / 2 - 0.004) * w, (at[1] - size[1] / 2 - 0.01) * w,
            (size[0] + 0.008) * w, (size[1] + 0.02) * w);
    }

    // Decides what the free space says, the most urgent first. Returns its size, or
    // null when there is nothing to say.
    private function chooseNote(dc as Dc) as [Float, Float]? {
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
        return _pressure.isChanging() ? [0.20, 0.17] as [Float, Float] : null;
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

    private function drawNote(dc as Dc, handOut as Boolean) as Void {
        var size = _noteSize;
        var angle = _noteAngle;
        if (size == null || angle == null) {
            return;
        }
        var at = place(angle, size, NOTE_EDGE);
        if (handOut) {
            cover(dc, at, size);
        }
        var w = dc.getWidth();
        var y = at[1] * dc.getHeight();
        var symbol = _noteSymbol;
        var text = _noteText;
        if (symbol == null || text == null) {
            _pressure.drawArrow(dc, at[0] * w, y, size[1] * w * 1.2);
            return;
        }
        // The symbol fills a square on the left, the number the rest.
        Symbols.draw(dc, symbol, (at[0] - size[0] / 2 + NOTE_HEIGHT / 2) * w, y, NOTE_HEIGHT * w);
        var right = at[0] + size[0] / 2 - widthOf(dc, text, _noteFont) / 2;
        drawNumber(dc, [right, at[1]] as [Float, Float], Graphics.COLOR_WHITE, _noteFont, text);
    }

    private function widthOf(dc as Dc, value as String, font as Graphics.FontType) as Float {
        return dc.getTextWidthInPixels(value, font) / dc.getWidth().toFloat();
    }

    // Each number stands at the edge, at the tip of its hand. Where a hand or the other
    // number needs the room, both move along the edge, together as little as possible.
    private function arrange(hourAngle as Float, minuteAngle as Float) as Void {
        var hours = placesNear(hourAngle, _hourSize, hourAngle, minuteAngle);
        var minutes = placesNear(minuteAngle, _minuteSize, hourAngle, minuteAngle);
        var best = null as Float?;
        for (var i = 0; i < hours.size(); i++) {
            var hour = hours[i];
            for (var j = 0; j < minutes.size(); j++) {
                var minute = minutes[j];
                var cost = hour[2] + minute[2];
                if ((best == null || cost < best) && !overlap(hour, _hourSize, minute, _minuteSize)) {
                    best = cost;
                    _hourAt = [hour[0], hour[1]] as [Float, Float];
                    _minuteAt = [minute[0], minute[1]] as [Float, Float];
                }
            }
        }
    }

    // Places for a number near the tip of its hand, the nearest first: [x, y, cost]. The
    // cost grows with the way from the tip. To touch a hand costs more than any way.
    private function placesNear(tip as Float, size as [Float, Float], hourAngle as Float,
            minuteAngle as Float) as Array<Array<Float> > {
        var places = [] as Array<Array<Float> >;
        for (var way = 0; way <= FARTHEST; way += STEP) {
            for (var side = way == 0 ? 1 : -1; side <= 1; side += 2) {
                var at = place(tip + side * way, size, _edge);
                var cost = (way * way).toFloat();
                if (isHit(at, size, hourAngle, HOUR_HAND)) {
                    cost += 9999;
                }
                if (isHit(at, size, minuteAngle, MINUTE_HAND)) {
                    cost += 9999;
                }
                places.add([at[0], at[1], cost] as Array<Float>);
            }
        }
        return places;
    }

    // Does a hand run into the box? Tries five points of it, from the tip inwards.
    private function isHit(at as [Float, Float], size as [Float, Float], angle as Float, length as Float) as Boolean {
        var a = Math.toRadians(angle);
        var x = (length - 0.014) * Math.sin(a);
        var y = (length - 0.014) * -Math.cos(a);
        for (var part = 1.0; part > 0.1; part -= 0.2) {
            if ((0.5 + part * x - at[0]).abs() < size[0] / 2 + 0.022
                    && (0.5 + part * y - at[1]).abs() < size[1] / 2 + 0.022) {
                return true;
            }
        }
        return false;
    }

    // The note stays where it is as long as that place is free. Then it takes the free
    // place farthest from both numbers and from the heart hand. Height counts more:
    // in one line with the hour it could be taken for a part of the time.
    private function placeNote(hourAngle as Float, minuteAngle as Float, heartAngle as Float?) as Void {
        var old = _noteAngle;
        var size = _noteSize;
        if (size != null && old != null && isFree(old, size, hourAngle, minuteAngle)) {
            return;
        }
        _noteAngle = null;
        if (size == null) {
            return;
        }
        var best = 0.0;
        for (var angle = 0; angle < 360; angle += 5) {
            if (!isFree(angle, size, hourAngle, minuteAngle)) {
                continue;
            }
            var at = place(angle, size, NOTE_EDGE);
            var toHour = squaredDistance(at, _hourAt);
            var toMinute = squaredDistance(at, _minuteAt);
            var nearest = toHour < toMinute ? toHour : toMinute;
            if (heartAngle != null) {
                var toHand = squaredDistanceToHand(at, heartAngle) * 3;
                nearest = toHand < nearest ? toHand : nearest;
            }
            if (nearest > best) {
                best = nearest;
                _noteAngle = angle;
            }
        }
    }

    // Is there room for the note, away from both numbers, their hands and their lights?
    private function isFree(angle as Number, size as [Float, Float], hourAngle as Float,
            minuteAngle as Float) as Boolean {
        var at = place(angle, size, NOTE_EDGE);
        return distance(angle.toFloat(), hourAngle) > 35 && distance(angle.toFloat(), minuteAngle) > 35
            && !overlap(at, size, _hourAt, _hourSize) && !overlap(at, size, _minuteAt, _minuteSize)
            && !isHit(at, size, hourAngle, HOUR_HAND) && !isHit(at, size, minuteAngle, MINUTE_HAND);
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

    private function overlap(a as Array<Float>, sizeA as [Float, Float],
            b as Array<Float>, sizeB as [Float, Float]) as Boolean {
        return (a[0] - b[0]).abs() < (sizeA[0] + sizeB[0]) / 2 + 0.02
            && (a[1] - b[1]).abs() < (sizeA[1] + sizeB[1]) / 2 + 0.014;
    }

    private function squaredDistance(a as [Float, Float], b as [Float, Float]) as Float {
        var x = a[0] - b[0];
        var y = a[1] - b[1];
        return x * x + 2.5 * y * y;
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

    private function drawNumber(dc as Dc, at as [Float, Float], color as Number, font as Graphics.FontType,
            value as String) as Void {
        Dial.color(dc, color);
        Dial.text(dc, at[0], at[1], font, value);
    }

    // Always-on mode: the numbers wander, so that no pixel stays lit for long.
    private function drawDim(dc as Dc, at as [Float, Float], color as Number, font as Graphics.FontType,
            value as String) as Void {
        var minute = System.getClockTime().min;
        drawNumber(dc, [at[0] + (minute % 3 - 1) * 0.025, at[1] + (minute / 3 % 3 - 1) * 0.025] as [Float, Float],
            color, font, value);
    }

    // Heart rate is the third hand. One minute mark is one beat and the limit is at the
    // top: with the default limit it comes at 100, dark green, and climbs on the left to
    // 120. Then it makes a red lap from 120 to 180. Faster than that, it waits at the top.
    private function handAngle(rate as Number) as Float {
        var angle = (rate - _limit) * 6.0;
        return angle > 360 ? 360.0 : angle;
    }

    private function drawHeartHand(dc as Dc, angle as Float, high as Boolean) as Void {
        Dial.hand(dc, angle, 0.09, 0.42, 0.044, high ? HIGH_COLOR : CALM_COLOR);
        if (!high) {
            // The screen has no green between these two: a very dark blade with a lighter
            // edge looks darker but stays visible.
            Dial.color(dc, 0x005500);
            Dial.along(dc, angle, [[0.102, 0.016], [0.23, 0.03], [0.37, 0.0]] as Array<Array<Float> >, 0.0);
        }
    }

    // Long marks every five minutes, short ones every minute, only beside the hands and
    // brighter the nearer they are: white for the hour, orange for the minute. With a
    // high heart rate all of them are red, because a number may hide the heart hand.
    private function drawRim(dc as Dc, hourAngle as Float, minuteAngle as Float, high as Boolean) as Void {
        for (var i = 0; i < 60; i++) {
            var angle = i * 6.0;
            var toMinute = distance(angle, minuteAngle);
            var toHour = distance(angle, hourAngle);
            var near = toMinute < toHour ? toMinute : toHour;
            var five = i % 5 == 0;
            var inner = five ? 0.44 : 0.47;
            if (near > 27 || isWritten(angle, inner + 0.01) || isWritten(angle, 0.49)) {
                continue;
            }
            var shades = high ? [HIGH_COLOR, 0xAA0000, 0x550000]
                : (toMinute <= toHour ? [MINUTE_COLOR, 0xAA5500, 0x555555] : [HOUR_COLOR, 0xAAAAAA, 0x555555]);
            Dial.color(dc, shades[near <= 9 ? 0 : (near <= 18 ? 1 : 2)]);
            Dial.bar(dc, angle, inner, 0.5, five ? 0.022 : 0.010);
        }
    }

    // Does one of the numbers cover this point? A mark there would only disturb it.
    private function isWritten(angle as Float, radius as Float) as Boolean {
        var a = Math.toRadians(angle);
        var x = (0.5 + radius * Math.sin(a)).toFloat();
        var y = (0.5 - radius * Math.cos(a)).toFloat();
        return isInside(x, y, _hourAt, _hourSize) || isInside(x, y, _minuteAt, _minuteSize);
    }

    private function isInside(x as Float, y as Float, at as [Float, Float], size as [Float, Float]) as Boolean {
        return (x - at[0]).abs() < size[0] / 2 + 0.012 && (y - at[1]).abs() < size[1] / 2 + 0.022;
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

    // The heart rate when it is high enough to be worth a look, otherwise null.
    private function raisedHeartRate() as Number? {
        var rate = currentHeartRate();
        _handOut = rate != null && rate >= _limit - (_handOut ? HAND_GOES : HAND_COMES);
        return _handOut ? rate : null;
    }

    private function currentHeartRate() as Number? {
        var activity = Activity.getActivityInfo();
        if (activity != null && activity.currentHeartRate != null) {
            return activity.currentHeartRate;
        }
        // Fall back to the most recent recorded sample, but not to an old one: a watch
        // on the table has no heart rate.
        var sample = ActivityMonitor.getHeartRateHistory(1, true).next();
        if (sample == null || sample.heartRate == ActivityMonitor.INVALID_HR_SAMPLE) {
            return null;
        }
        var when = sample.when;
        return when != null && Time.now().value() - when.value() < HEART_FRESH_S ? sample.heartRate : null;
    }
}
