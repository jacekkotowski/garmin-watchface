import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Weather;

// The next 12 hours around the edge, each between its mark on the clock and the next, and
// in the ring two numbers: the temperature and the air pressure. The white hand is now,
// and the light goes ahead of it: what comes soon is bright, what comes later is dimmer.
// Only what matters lights up. Clouds and the night stay black, the sun is a thin line of
// marks, and rain, snow or a storm a thick one with its symbol. A very thin line in the
// color of rain: perhaps.
// No words: colors can be read without glasses. The numbers are also what a ballistic
// app asks for.
class WeatherPage {
    private enum Sky { CLEAR, CLOUD, RAIN, SNOW, STORM, FOG }
    typedef Conditions as Weather.CurrentConditions or Weather.HourlyForecast;

    private const HOURS_BRIGHT = 6; // What comes later is dimmer.
    private const MARK = 6; // Degrees between two marks: five in every hour.
    // How near a symbol may come to the hand, and to the symbol before it, in degrees.
    private const FROM_HAND = 22;
    private const FROM_SYMBOL = 20;
    // Rain and snow count from an even chance on, in percent. A storm is dangerous
    // and counts earlier.
    private const LIKELY = 50;
    private const STORM_LIKELY = 30;

    private var _pressure as PressureTrend;

    function initialize(pressure as PressureTrend) {
        _pressure = pressure;
    }

    function draw(dc as Dc) as Void {
        var now = WeatherNow.read();
        var temperature = now == null ? null : now.temperature;
        var hours = now == null || temperature == null ? new Array<Conditions?>[12] : nextHours(now);
        drawHours(dc, hours);
        drawSymbols(dc, hours);
        Dial.outerHand(dc, handAngle(), Graphics.COLOR_WHITE);
        // The ring lights up when the pressure changes fast enough to change the weather.
        var isChanging = _pressure.isChanging();
        Dial.ring(dc, isChanging ? _pressure.color() : Graphics.COLOR_DK_GRAY as Number,
            isChanging ? Dial.THICK : Dial.THIN);
        var pascals = stationPressure();
        var y = pascals == null ? 0.5 : Dial.UPPER;
        if (temperature == null) {
            drawNoPhone(dc, y);
        } else {
            drawTemperature(dc, temperature, y, freezes(hours));
        }
        if (pascals != null) {
            drawPressure(dc, pascals);
        }
    }

    // Rain, snow or a storm that starts within three hours: its symbol and the
    // seconds until then. Null when there is nothing to warn about.
    function warning() as [Symbols.Symbol, Number]? {
        var hours = Weather.getHourlyForecast();
        if (hours == null) {
            return null;
        }
        var present = WeatherNow.read();
        var current = present == null ? CLOUD : skyOf(present.condition);
        var wet = present != null && isWet(present);
        var now = Time.now().value();
        for (var i = 0; i < hours.size(); i++) {
            var at = hours[i].forecastTime;
            if (at == null || at.value() <= now || at.value() > now + 3 * 3600) {
                continue;
            }
            var sky = skyOf(hours[i].condition);
            // Already wet: only a coming storm is news.
            if (isWet(hours[i]) && (!wet || (sky == STORM && current != STORM))) {
                return [symbolOf(sky), at.value() - now] as [Symbols.Symbol, Number];
            }
        }
        return null;
    }

    // The real pressure at this spot, as needed for ballistics, not the value
    // corrected to sea level. The arrow at the ring shows where it has gone in three hours.
    private function drawPressure(dc as Dc, pascals as Float) as Void {
        var label = (pascals / 100).format("%.0f");
        Dial.color(dc, _pressure.isChanging() ? Graphics.COLOR_WHITE : Graphics.COLOR_LT_GRAY);
        Dial.text(dc, 0.5, Dial.LOWER, Dial.fitNumber(dc, label, 0.35, Dial.LOWER_HEIGHT, Dial.REGULAR), label);
        var change = _pressure.delta();
        if (change != null && change.abs() >= _pressure.STEADY_HPA) {
            var w = dc.getWidth();
            var y = dc.getHeight() / 2;
            var out = change < 0 ? w : -w;
            Dial.color(dc, _pressure.color());
            dc.fillPolygon([
                [w * 0.455, y + out * 0.195], [w * 0.545, y + out * 0.195], [w * 0.5, y + out * 0.243]
            ] as Array<Graphics.Point2D>);
        }
    }

    // Pascals, null without a barometer.
    private function stationPressure() as Float? {
        var activity = Activity.getActivityInfo();
        if (activity != null && activity.ambientPressure != null) {
            return activity.ambientPressure;
        }
        return null;
    }

    // Rain, snow or a storm that is there or likely enough to count.
    private function isWet(weather as Conditions) as Boolean {
        var sky = skyOf(weather.condition);
        if (sky != RAIN && sky != SNOW && sky != STORM) {
            return false;
        }
        // What is there now is certain, and a forecast without a number is taken at its
        // word. So is one with a 0, which would contradict itself.
        var chance = weather instanceof Weather.HourlyForecast ? weather.precipitationChance : null;
        return chance == null || chance == 0 || chance >= (sky == STORM ? STORM_LIKELY : LIKELY);
    }

    // What is now and what comes in the next eleven hours, as far as it is known. No more
    // than that, so that no place on the dial is used twice.
    private function nextHours(present as Conditions) as Array<Conditions?> {
        var now = Time.now().value();
        var hour = System.getClockTime().hour;
        var next = new Array<Conditions?>[12];
        var forecasts = Weather.getHourlyForecast();
        if (forecasts != null) {
            for (var i = 0; i < forecasts.size(); i++) {
                var at = forecasts[i].forecastTime;
                if (at != null && at.value() > now - 3600 && at.value() <= now + 11 * 3600) {
                    var its = Time.Gregorian.info(at, Time.FORMAT_SHORT).hour as Number;
                    next[(its - hour + 24) % 12] = forecasts[i];
                }
            }
        }
        next[0] = present;
        return next;
    }

    // Now or in one of the hours on the dial? From the number 0 on.
    private function freezes(hours as Array<Conditions?>) as Boolean {
        for (var i = 0; i < hours.size(); i++) {
            var hour = hours[i];
            var temperature = hour == null ? null : hour.temperature;
            if (temperature != null && temperature < 0.5) {
                return true;
            }
        }
        return false;
    }

    // Rounded, in the unit set on the watch.
    private function localDegrees(celsius as Numeric) as Number {
        var value = celsius.toFloat();
        if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
            value = value * 1.8 + 32;
        }
        return (value + (value < 0 ? -0.5 : 0.5)).toNumber();
    }

    private function drawHours(dc as Dc, hours as Array<Conditions?>) as Void {
        var present = System.getClockTime().hour;
        var sunrise = Daylight.sunrise();
        var sunset = Daylight.sunset();
        for (var i = 0; i < hours.size(); i++) {
            var hour = (present + i) % 24;
            var middle = hour * 3600 + 1800;
            var isDark = sunrise != null && sunset != null && (middle < sunrise || middle > sunset);
            drawHour(dc, i, hour % 12 * 30, hours[i], isDark);
        }
    }

    // One hour of the dial, some hours ahead (0 = now): its long mark, brighter the sooner
    // it comes, and four short ones for the weather. An hour that is not known stays black.
    // Only the light of the hand falls on the marks beside it, whatever is known.
    private function drawHour(dc as Dc, ahead as Number, angle as Number, weather as Conditions?,
            isDark as Boolean) as Void {
        if (weather == null && ahead > 1) {
            return;
        }
        Dial.color(dc, Dial.WHITE[ahead <= 2 ? 0 : (ahead <= 6 ? 1 : 2)]);
        Dial.mark(dc, angle, true);

        var sky = weather == null ? CLOUD : skyOf(weather.condition);
        if (weather == null || sky == CLOUD || (sky == CLEAR && isDark)) {
            // Nothing to say.
            if (ahead < 2) {
                Dial.color(dc, Dial.WHITE[ahead + 1]);
                for (var i = 1; i < 5; i++) {
                    Dial.mark(dc, angle + i * MARK, false);
                }
            }
            return;
        }
        var isWet = isWet(weather);
        Dial.color(dc, shadesOf(sky)[ahead < HOURS_BRIGHT ? 0 : 1]);
        for (var i = 1; i < 5; i++) {
            drawWeather(dc, angle + i * MARK, sky, isWet);
        }
    }

    // One symbol for every rain, snow or storm: in the middle of it, but never under the
    // hand or on another symbol.
    private function drawSymbols(dc as Dc, hours as Array<Conditions?>) as Void {
        var clock = System.getClockTime();
        var last = -360.0;
        var most = 360.0 - FROM_HAND;
        var end = 0;
        while (end < hours.size()) {
            var start = end;
            var sky = wetSky(hours[start]);
            do {
                end++;
            } while (end < hours.size() && wetSky(hours[end]) == sky);
            // Degrees ahead of the hand.
            var ahead = (start + end) * 15 - clock.min / 2.0;
            if (ahead.abs() < FROM_HAND) {
                ahead = ahead < 0 ? -FROM_HAND : FROM_HAND;
            }
            if (ahead < last + FROM_SYMBOL) {
                ahead = last + FROM_SYMBOL;
            }
            if (ahead > most) {
                ahead = most;
            }
            if (sky != null && ahead >= last + FROM_SYMBOL) {
                if (ahead < 0) {
                    most = 360.0 + ahead - FROM_SYMBOL; // The circle ends where it began.
                }
                last = ahead.toFloat();
                var place = Dial.point(dc, handAngle() + ahead, 0.355);
                Symbols.draw(dc, symbolOf(sky), place[0], place[1], dc.getWidth() * 0.11);
            }
        }
    }

    // Rain, snow or storm, null for anything dry, unlikely or not known.
    private function wetSky(weather as Conditions?) as Sky? {
        return weather != null && isWet(weather) ? skyOf(weather.condition) : null;
    }

    private function handAngle() as Float {
        var clock = System.getClockTime();
        return clock.hour % 12 * 30 + clock.min / 2.0;
    }

    // One mark of the weather. Fog is hollow, like something you cannot quite see.
    private function drawWeather(dc as Dc, angle as Number, sky as Sky, isWet as Boolean) as Void {
        if (sky == FOG) {
            Dial.bar(dc, angle, 0.43, 0.445, 0.026);
            Dial.bar(dc, angle, 0.485, 0.50, 0.026);
        } else if (isWet) {
            Dial.bar(dc, angle, 0.43, 0.50, 0.026);
        } else if (sky == CLEAR) {
            Dial.bar(dc, angle, 0.455, 0.50, 0.014);
        } else {
            Dial.mark(dc, angle, false);
        }
    }

    // A phone with a cross on its screen: the weather comes from there.
    private function drawNoPhone(dc as Dc, y as Float) as Void {
        var w = dc.getWidth();
        var x = w * 0.5;
        var middle = dc.getHeight() * y;
        Dial.color(dc, Graphics.COLOR_LT_GRAY);
        dc.fillRoundedRectangle(x - w * 0.063, middle - w * 0.098, w * 0.126, w * 0.196, w * 0.028);
        Dial.color(dc, Graphics.COLOR_BLACK);
        dc.fillRoundedRectangle(x - w * 0.047, middle - w * 0.082, w * 0.094, w * 0.164, w * 0.014);
        Dial.color(dc, Graphics.COLOR_LT_GRAY);
        dc.setPenWidth(Math.round(w * 0.016).toNumber());
        var arm = w * 0.024;
        dc.drawLine(x - arm, middle - arm, x + arm, middle + arm);
        dc.drawLine(x - arm, middle + arm, x + arm, middle - arm);
        dc.setPenWidth(1);
    }

    // Digits, and the signs around them. Those are drawn by hand, because number fonts are
    // not guaranteed to contain them. All of it together stands in the middle. Blue is frost.
    private function drawTemperature(dc as Dc, celsius as Numeric, y as Float, isFrosty as Boolean) as Void {
        var degrees = localDegrees(celsius);
        var label = degrees.abs().toString();
        var isNegative = degrees < 0;
        var font = Dial.fitNumber(dc, label, isNegative ? 0.24 : 0.30, Dial.UPPER_HEIGHT, Dial.REGULAR);
        var w = dc.getWidth();
        var half = dc.getTextWidthInPixels(label, font) / 2;
        var x = w * (isNegative ? 0.505 : 0.475);
        var middle = dc.getHeight() * y;

        Dial.color(dc, isFrosty ? 0x00AAFF : Graphics.COLOR_WHITE as Number);
        dc.drawText(x, middle, font, label, Dial.CENTERED);
        dc.setPenWidth(Math.round(w * 0.012).toNumber());
        dc.drawCircle(x + half + w * 0.028, middle - w * 0.073, w * 0.019);
        dc.setPenWidth(1);
        if (isNegative) {
            dc.fillRectangle(x - half - w * 0.064, middle - w * 0.009, w * 0.05, w * 0.018);
        }
    }

    // Bright and dim.
    private function shadesOf(sky as Sky) as Array<Number> {
        switch (sky) {
            case CLEAR: return Dial.ORANGE;
            case RAIN: return Dial.BLUE;
            case STORM: return [0xFF00AA, 0xAA0055] as Array<Number>;
            case SNOW: return Dial.WHITE;
            default: return [0xAAAAAA, 0x555555] as Array<Number>;
        }
    }

    private function symbolOf(sky as Sky) as Symbols.Symbol {
        return sky == STORM ? Symbols.STORM : (sky == SNOW ? Symbols.SNOW : Symbols.RAIN);
    }

    private function skyOf(condition as Number?) as Sky {
        if (condition == null) {
            return CLOUD;
        }
        switch (condition) {
            case Weather.CONDITION_CLEAR:
            case Weather.CONDITION_PARTLY_CLOUDY:
            case Weather.CONDITION_PARTLY_CLEAR:
            case Weather.CONDITION_MOSTLY_CLEAR:
            case Weather.CONDITION_FAIR:
            case Weather.CONDITION_THIN_CLOUDS:
                return CLEAR;
            case Weather.CONDITION_RAIN:
            case Weather.CONDITION_LIGHT_RAIN:
            case Weather.CONDITION_HEAVY_RAIN:
            case Weather.CONDITION_DRIZZLE:
            case Weather.CONDITION_SCATTERED_SHOWERS:
            case Weather.CONDITION_LIGHT_SHOWERS:
            case Weather.CONDITION_SHOWERS:
            case Weather.CONDITION_HEAVY_SHOWERS:
            case Weather.CONDITION_CHANCE_OF_SHOWERS:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN:
            case Weather.CONDITION_UNKNOWN_PRECIPITATION:
            case Weather.CONDITION_FREEZING_RAIN:
                return RAIN;
            case Weather.CONDITION_SNOW:
            case Weather.CONDITION_LIGHT_SNOW:
            case Weather.CONDITION_HEAVY_SNOW:
            case Weather.CONDITION_WINTRY_MIX:
            case Weather.CONDITION_LIGHT_RAIN_SNOW:
            case Weather.CONDITION_HEAVY_RAIN_SNOW:
            case Weather.CONDITION_RAIN_SNOW:
            case Weather.CONDITION_CHANCE_OF_SNOW:
            case Weather.CONDITION_CHANCE_OF_RAIN_SNOW:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_SNOW:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN_SNOW:
            case Weather.CONDITION_FLURRIES:
            case Weather.CONDITION_SLEET:
            case Weather.CONDITION_ICE:
            case Weather.CONDITION_ICE_SNOW:
                return SNOW;
            case Weather.CONDITION_THUNDERSTORMS:
            case Weather.CONDITION_SCATTERED_THUNDERSTORMS:
            case Weather.CONDITION_CHANCE_OF_THUNDERSTORMS:
            case Weather.CONDITION_HAIL:
            case Weather.CONDITION_SQUALL:
            case Weather.CONDITION_TORNADO:
            case Weather.CONDITION_HURRICANE:
            case Weather.CONDITION_TROPICAL_STORM:
                return STORM;
            case Weather.CONDITION_FOG:
            case Weather.CONDITION_MIST:
            case Weather.CONDITION_HAZE:
            case Weather.CONDITION_HAZY:
            case Weather.CONDITION_SMOKE:
            case Weather.CONDITION_DUST:
            case Weather.CONDITION_SAND:
            case Weather.CONDITION_SANDSTORM:
            case Weather.CONDITION_VOLCANIC_ASH:
                return FOG;
            default:
                return CLOUD;
        }
    }
}
