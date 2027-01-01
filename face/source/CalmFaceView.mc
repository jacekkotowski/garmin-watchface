import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

// Home screen: the dial of a sport watch that is there only where its hands are. Near a
// hand the big numeral and the marks light up; the rest of the dial is not needed to read
// the time, so it is free for something else: the sky and the temperature, or whatever is
// more urgent. The third hand, the heart, comes only when it has something to say.
class CalmFaceView extends WatchUi.WatchFace {
    private const CALM_COLOR = 0x00AA00;
    private const HIGH_COLOR = 0xFF0000;

    // Sizes and distances are fractions of the screen. Hands: see Dial.hand().
    private const HOUR_HAND = [0.07, 0.275, 0.052] as Array<Float>;
    private const MINUTE_HAND = [0.07, 0.425, 0.043] as Array<Float>;
    private const HEART_HAND = [0.098, 0.30, 0.044] as Array<Float>;
    private const NUMERAL_HEIGHT = 0.15;
    private const NOTE_HEIGHT = 0.15;
    // Everything written stays inside this radius, so that the marks at the edge stay free.
    private const EDGE = 0.415;
    // How far a hand lights up the dial, in degrees. With a numeral at every quarter each
    // hand always has one beside it.
    private const REACH = 46;
    // Colors of the marks, by the number in the settings.
    private const ACCENTS = [
        [0x00FFFF, 0x00AAAA, 0x005555], // teal
        [0xAAFF00, 0x55AA00, 0x555500], // lime
        [0xFFAA00, 0xAA5500, 0x555555], // orange
        [0xFF55FF, 0xAA00FF, 0x5500AA] // purple
    ] as Array<Array<Number> >;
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
    private var _mode as Number = Theme.AUTO;
    private var _accent as Array<Number> = ACCENTS[0];
    private var _numeralFont as Graphics.FontType = Graphics.FONT_NUMBER_MILD;
    // What is lit is worked out once a minute: the numerals as [x, y, width, height, number].
    private var _layoutKey as Number = -1;
    private var _numerals as Array<Array<Float> > = [] as Array<Array<Float> >;
    // Points along both hands that the note keeps away from: [x, y, room around it].
    private var _hands as Array<Array<Float> > = [] as Array<Array<Float> >;
    // One note in the free part of the dial: a symbol, most of them with a short number, or
    // the pressure arrow (no symbol). No size: nothing to say. It stands at this clock angle.
    private var _noteSize as [Float, Float]? = null;
    private var _noteAngle as Number? = null;
    private var _noteSymbol as Symbols.Symbol? = null;
    private var _noteText as String? = null;
    private var _noteFont as Graphics.FontType = Graphics.FONT_SMALL;
    private var _pressure as PressureTrend = new PressureTrend();
    private var _stress as Stress = new Stress();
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
        _mode = Theme.mode();
        _accent = ACCENTS[Theme.accent() % ACCENTS.size()];
        _layoutKey = -1;
    }

    function onLayout(dc as Dc) as Void {
        _numeralFont = Dial.fitNumber(dc, "12", 0.28, NUMERAL_HEIGHT, Dial.WIDE);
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
        var isDim = _asleep && _burnInProtection;
        Dial.day = !isDim && Theme.isDay(_mode);
        Dial.clear(dc);

        var since = _weatherSince;
        if (since != null && System.getTimer() - since > WEATHER_MS) {
            _weatherSince = null;
        }
        var missing = _missingSince;
        if (missing != null && System.getTimer() - missing > MESSAGE_MS) {
            _missingSince = null;
        }

        if (isDim) {
            drawDim(dc);
        } else if (_missingSince != null) {
            drawToolsMissing(dc);
        } else if (_weatherSince != null) {
            _weather.draw(dc);
        } else {
            drawTime(dc);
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

    private function drawTime(dc as Dc) as Void {
        var clock = System.getClockTime();
        var minuteAngle = clock.min * 6.0;
        var hourAngle = (clock.hour % 12) * 30.0 + clock.min * 0.5;
        var rate = raisedHeartRate();

        var key = clock.hour * 60 + clock.min;
        if (key != _layoutKey) {
            _layoutKey = key;
            _hands = [] as Array<Array<Float> >;
            keepAway(hourAngle, HOUR_HAND);
            keepAway(minuteAngle, MINUTE_HAND);
            lightNumerals(dc, hourAngle, minuteAngle);
            _noteSize = chooseNote(dc);
            placeNote(rate == null ? null : handAngle(rate));
        }

        var high = rate != null && rate > _limit;
        drawRim(dc, hourAngle, minuteAngle, high);
        if (rate != null) {
            drawHeartHand(dc, handAngle(rate), high);
        }
        drawNote(dc, rate != null);
        Dial.hand(dc, hourAngle, HOUR_HAND, Graphics.COLOR_WHITE);
        Dial.hand(dc, minuteAngle, MINUTE_HAND, Graphics.COLOR_WHITE);
        for (var i = 0; i < _numerals.size(); i++) {
            drawNumeral(dc, _numerals[i], minuteAngle);
        }
        Dial.hub(dc, rate == null ? _accent[0] : (high ? HIGH_COLOR : CALM_COLOR));
    }

    // A hand passes behind it, with a dark edge between them: the numeral stays readable, and
    // the tip of the minute hand comes out beyond it.
    private function drawNumeral(dc as Dc, numeral as Array<Float>, minuteAngle as Float) as Void {
        var at = [numeral[0], numeral[1]] as [Float, Float];
        var size = [numeral[2], numeral[3]] as [Float, Float];
        var value = numeral[4].toNumber().toString();
        if (Dial.apart(numeral[4] * 30, minuteAngle) < 10) {
            cover(dc, at, size); // Right behind it: nothing may shine through its holes.
        } else if (isHit(at, size)) {
            Dial.color(dc, Graphics.COLOR_BLACK);
            for (var i = 0; i < 8; i++) {
                var a = i * Math.PI / 4;
                Dial.text(dc, (at[0] + 0.016 * Math.sin(a)).toFloat(), (at[1] + 0.016 * Math.cos(a)).toFloat(),
                    _numeralFont, value);
            }
        }
        drawNumber(dc, at, Graphics.COLOR_WHITE, _numeralFont, value);
    }

    // 12, 3, 6 and 9 stand upright at their places, but only those near a hand are there.
    private function lightNumerals(dc as Dc, hourAngle as Float, minuteAngle as Float) as Void {
        _numerals = [] as Array<Array<Float> >;
        for (var i = 0; i < 4; i++) {
            var angle = i * 90;
            if (Dial.apart(angle, hourAngle) > REACH && Dial.apart(angle, minuteAngle) > REACH) {
                continue;
            }
            var number = i == 0 ? 12 : i * 3;
            var size = [widthOf(dc, number.toString(), _numeralFont), NUMERAL_HEIGHT] as [Float, Float];
            var at = place(angle, size);
            _numerals.add([at[0], at[1], size[0], size[1], number.toFloat()] as Array<Float>);
        }
    }

    // Empty below whatever is written, so that a hand passes behind it.
    private function cover(dc as Dc, at as [Float, Float], size as [Float, Float]) as Void {
        var w = dc.getWidth();
        Dial.color(dc, Graphics.COLOR_BLACK);
        dc.fillRectangle((at[0] - size[0] / 2 - 0.004) * w, (at[1] - size[1] / 2 - 0.01) * w,
            (size[0] + 0.008) * w, (size[1] + 0.02) * w);
    }

    // Decides what the free space says, the most urgent first. Returns its size, or
    // null when there is nothing to say.
    private function chooseNote(dc as Dc) as [Float, Float]? {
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
        if (_stress.isHigh()) {
            _noteSymbol = Symbols.BREATH; // Breathe.
            return [0.16, 0.16] as [Float, Float];
        }
        // Nothing to warn about: the sky and the temperature.
        var sky = _weather.present();
        return sky == null ? null : symbolNote(dc, sky[0], sky[1]);
    }

    private function symbolNote(dc as Dc, symbol as Symbols.Symbol, text as String) as [Float, Float] {
        _noteSymbol = symbol;
        _noteText = text;
        _noteFont = Dial.fitText(dc, text, 0.22, NOTE_HEIGHT, Dial.BOLD);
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
        var at = place(angle, size);
        if (handOut) {
            cover(dc, at, size);
        }
        var w = dc.getWidth();
        var y = at[1] * dc.getHeight();
        var symbol = _noteSymbol;
        var text = _noteText;
        if (symbol == null) {
            _pressure.drawArrow(dc, at[0] * w, y, size[1] * w * 1.2);
            return;
        }
        if (text == null) {
            Symbols.draw(dc, symbol, at[0] * w, y, size[1] * w);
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

    // Notes five points of a hand, from the tip inwards, and the room it needs there.
    // Only its sharp point may come close to a number.
    private function keepAway(angle as Float, form as Array<Float>) as Void {
        var a = Math.toRadians(angle);
        for (var i = 5; i > 0; i--) {
            var r = form[1] * i / 5;
            _hands.add([(0.5 + r * Math.sin(a)).toFloat(), (0.5 - r * Math.cos(a)).toFloat(),
                i == 5 ? 0.012 : Dial.halfWidth(form, r) + 0.02] as Array<Float>);
        }
    }

    // Does one of the two hands run into the box?
    private function isHit(at as [Float, Float], size as [Float, Float]) as Boolean {
        for (var i = 0; i < _hands.size(); i++) {
            var point = _hands[i];
            if ((point[0] - at[0]).abs() < size[0] / 2 + point[2]
                    && (point[1] - at[1]).abs() < size[1] / 2 + point[2]) {
                return true;
            }
        }
        return false;
    }

    // The note stays where it is as long as that place is free. Then it takes the free
    // place farthest from the hands and from the numerals.
    private function placeNote(heartAngle as Float?) as Void {
        var old = _noteAngle;
        var size = _noteSize;
        if (size != null && old != null && isFree(place(old, size), size)) {
            return;
        }
        _noteAngle = null;
        if (size == null) {
            return;
        }
        var best = 0.0;
        for (var angle = 0; angle < 360; angle += 10) {
            var at = place(angle, size);
            if (!isFree(at, size)) {
                continue;
            }
            var nearest = 9.0;
            for (var i = 0; i < _hands.size(); i++) {
                var toHand = squaredDistance(at, _hands[i]) * 2;
                nearest = toHand < nearest ? toHand : nearest;
            }
            for (var i = 0; i < _numerals.size(); i++) {
                var toNumeral = squaredDistance(at, _numerals[i]);
                nearest = toNumeral < nearest ? toNumeral : nearest;
            }
            if (heartAngle != null) {
                var toHeart = squaredDistanceToHand(at, heartAngle) * 3;
                nearest = toHeart < nearest ? toHeart : nearest;
            }
            if (nearest > best) {
                best = nearest;
                _noteAngle = angle;
            }
        }
    }

    // Is there room for the note, away from the lit numerals and both hands?
    private function isFree(at as [Float, Float], size as [Float, Float]) as Boolean {
        for (var i = 0; i < _numerals.size(); i++) {
            var numeral = _numerals[i];
            if ((at[0] - numeral[0]).abs() < (size[0] + numeral[2]) / 2 + 0.02
                    && (at[1] - numeral[1]).abs() < (size[1] + numeral[3]) / 2 + 0.014) {
                return false;
            }
        }
        return !isHit(at, size);
    }

    // Farthest center along a clock angle at which the box stays inside the edge.
    private function place(angle as Numeric, size as [Float, Float]) as [Float, Float] {
        var a = Math.toRadians(angle);
        var x = Math.sin(a);
        var y = -Math.cos(a);
        // The far corner lies on the circle: r^2 + 2br + c = 0.
        var b = x.abs() * size[0] / 2 + y.abs() * size[1] / 2;
        var c = (size[0] * size[0] + size[1] * size[1]) / 4 - EDGE * EDGE;
        var r = Math.sqrt(b * b - c) - b;
        return [(0.5 + r * x).toFloat(), (0.5 + r * y).toFloat()] as [Float, Float];
    }

    private function squaredDistance(a as Array<Float>, b as Array<Float>) as Float {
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
        } else if (along > HEART_HAND[1]) {
            along = HEART_HAND[1];
        }
        return squaredDistance(at, [(0.5 + along * x).toFloat(), (0.5 + along * y).toFloat()] as [Float, Float]);
    }

    private function drawNumber(dc as Dc, at as [Float, Float], color as Number, font as Graphics.FontType,
            value as String) as Void {
        Dial.color(dc, color);
        Dial.text(dc, at[0], at[1], font, value);
    }

    // Always-on mode of a bright screen: only the time in thin gray digits. They wander, so
    // that no pixel stays lit for long.
    private function drawDim(dc as Dc) as Void {
        var clock = System.getClockTime();
        var hour = clock.hour % 12 == 0 ? 12 : clock.hour % 12;
        var font = Dial.fitNumber(dc, "00:00", 0.60, 0.20, Dial.REGULAR);
        drawNumber(dc, [0.5 + (clock.min % 3 - 1) * 0.04, 0.5 + (clock.min / 3 % 5 - 2) * 0.06] as [Float, Float],
            Graphics.COLOR_LT_GRAY, font, hour + ":" + clock.min.format("%02d"));
    }

    // Heart rate is the third hand. One minute mark is one beat and the limit is at the
    // top: with the default limit it comes at 100, dark green, and climbs on the left to
    // 120. Then it makes a red lap from 120 to 180. Faster than that, it waits at the top.
    private function handAngle(rate as Number) as Float {
        var angle = (rate - _limit) * 6.0;
        return angle > 360 ? 360.0 : angle;
    }

    private function drawHeartHand(dc as Dc, angle as Float, high as Boolean) as Void {
        Dial.hand(dc, angle, HEART_HAND, high ? HIGH_COLOR : CALM_COLOR);
        if (!high) {
            // The screen has no green between these two: a very dark blade with a lighter
            // edge looks darker but stays visible.
            Dial.color(dc, 0x005500);
            Dial.along(dc, angle, [[0.11, 0.02], [0.19, 0.031], [0.268, 0.0]] as Array<Array<Float> >, 0.0);
        }
    }

    // Long white marks every five minutes, short colored ones every minute, only around
    // the hands and brighter the nearer they are. With a high heart rate all of them are red.
    private function drawRim(dc as Dc, hourAngle as Float, minuteAngle as Float, high as Boolean) as Void {
        for (var i = 0; i < 60; i++) {
            var angle = i * 6;
            var toMinute = Dial.apart(angle, minuteAngle);
            var toHour = Dial.apart(angle, hourAngle);
            var near = toMinute < toHour ? toMinute : toHour;
            if (near > REACH) {
                continue;
            }
            var isLong = i % 5 == 0;
            Dial.light(dc, high ? Dial.RED : (isLong ? Dial.WHITE : _accent), near, REACH);
            if (isLong) {
                Dial.bar(dc, angle, 0.43, 0.50, 0.024);
            } else {
                Dial.bar(dc, angle, 0.45, 0.50, 0.013);
            }
        }
    }

    private function drawToolsMissing(dc as Dc) as Void {
        var font = Dial.fitText(dc, "Calm Tools", 0.80, 0.14, Dial.REGULAR);
        Dial.color(dc, _accent[0]);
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
