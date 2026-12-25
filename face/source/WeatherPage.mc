import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Weather;

// The next 12 hours around the edge, each between its mark on the clock and the next,
// and two numbers: the temperature and the air pressure. Dry hours are a thin line,
// so rain, snow, a storm or fog stands out. A thin line in the color of rain: perhaps.
// No words: colors can be read without glasses. The numbers are also what a ballistic
// app asks for.
class WeatherPage {
    private enum Sky { CLEAR, CLOUD, RAIN, SNOW, STORM, FOG }

    private const NIGHT_COLOR = 0x555555;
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
        if (now == null || temperature == null) {
            // Nothing usable from the phone. The barometer still works.
            Dial.color(dc, Graphics.COLOR_LT_GRAY);
            Dial.text(dc, 0.5, 0.38, Dial.fitText(dc, "No phone", 0.76, 0.15, Dial.REGULAR), "No phone");
        } else {
            drawHours(dc, now);
            drawTemperature(dc, temperature);
        }
        drawPressure(dc);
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
                var symbol = sky == STORM ? Symbols.STORM : (sky == SNOW ? Symbols.SNOW : Symbols.RAIN);
                return [symbol, at.value() - now] as [Symbols.Symbol, Number];
            }
        }
        return null;
    }

    // The real pressure at this spot, as needed for ballistics, not the value
    // corrected to sea level. The arrow shows where it has gone in three hours.
    private function drawPressure(dc as Dc) as Void {
        var pascals = stationPressure();
        if (pascals == null) {
            return;
        }
        var label = (pascals / 100).format("%.0f");
        var font = Dial.fitNumber(dc, label, 0.40, 0.16, Dial.REGULAR);
        var change = _pressure.delta();
        var moving = change != null && change.abs() >= _pressure.STEADY_HPA;
        // Quiet until it changes fast enough to change the weather.
        Dial.color(dc, _pressure.isChanging() ? Graphics.COLOR_WHITE : Graphics.COLOR_LT_GRAY);
        Dial.text(dc, moving ? 0.58 : 0.5, 0.71, font, label);
        if (moving) {
            var w = dc.getWidth();
            _pressure.drawArrow(dc, w * 0.49 - dc.getTextWidthInPixels(label, font) / 2,
                dc.getHeight() * 0.71, w * 0.14);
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
    private function isWet(weather as Weather.CurrentConditions or Weather.HourlyForecast) as Boolean {
        var sky = skyOf(weather.condition);
        if (sky != RAIN && sky != SNOW && sky != STORM) {
            return false;
        }
        // What is there now is certain, and a forecast without a number is taken at its
        // word. So is one with a 0, which would contradict itself.
        var chance = weather instanceof Weather.HourlyForecast ? weather.precipitationChance : null;
        return chance == null || chance == 0 || chance >= (sky == STORM ? STORM_LIKELY : LIKELY);
    }

    // Forecast for each clock position (0 = 12 o'clock) over exactly 12 hours,
    // so that no position is used twice.
    private function hourForecasts() as Array<Weather.HourlyForecast?> {
        var now = Time.now().value();
        var places = new Array<Weather.HourlyForecast?>[12];
        var hours = Weather.getHourlyForecast();
        if (hours != null) {
            for (var i = 0; i < hours.size(); i++) {
                var at = hours[i].forecastTime;
                if (at != null && at.value() > now - 3600 && at.value() <= now + 11 * 3600) {
                    places[Time.Gregorian.info(at, Time.FORMAT_SHORT).hour % 12] = hours[i];
                }
            }
        }
        return places;
    }

    // Rounded, in the unit set on the watch.
    private function localDegrees(celsius as Numeric) as Number {
        var value = celsius.toFloat();
        if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
            value = value * 1.8 + 32;
        }
        return (value + (value < 0 ? -0.5 : 0.5)).toNumber();
    }

    // The white light is now: it stands where the hour has it on the time screen, and
    // what is still to come lies ahead of it. Dry hours after dark are dark gray, so the
    // edge also shows how long the daylight lasts.
    private function drawHours(dc as Dc, present as Weather.CurrentConditions or Weather.HourlyForecast) as Void {
        var forecasts = hourForecasts();
        var clock = System.getClockTime();
        var hour = clock.hour;
        var sunrise = Daylight.sunrise();
        var sunset = Daylight.sunset();
        for (var i = 0; i < 12; i++) {
            var at = (hour + i) % 24;
            var angle = at % 12 * 30;
            var weather = i == 0 ? present : forecasts[at % 12];
            if (weather == null) {
                continue;
            }
            var sky = skyOf(weather.condition);
            var middle = at * 3600 + 1800;
            var dark = sunrise != null && sunset != null && (middle < sunrise || middle > sunset);
            var dry = sky == CLEAR || sky == CLOUD;
            Dial.color(dc, dark && dry ? NIGHT_COLOR : colorOf(sky));
            Dial.band(dc, angle + 2, angle + 28, sky == FOG || isWet(weather) ? 0.41 : 0.47, 0.50);
            if (sky == FOG) {
                // Hollow, like something you cannot quite see.
                Dial.color(dc, Graphics.COLOR_BLACK);
                Dial.band(dc, angle + 2, angle + 28, 0.435, 0.475);
            }
        }
        var now = hour % 12 * 30 + clock.min / 2.0;
        Dial.color(dc, Graphics.COLOR_BLACK);
        Dial.bar(dc, now, 0.38, 0.50, 0.075);
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.bar(dc, now, 0.40, 0.50, 0.045);
    }

    // The degree and minus signs are drawn by hand because number fonts are
    // not guaranteed to contain them.
    private function drawTemperature(dc as Dc, celsius as Numeric) as Void {
        var degrees = localDegrees(celsius);
        var label = degrees.abs().toString();
        var font = Dial.fitNumber(dc, label, 0.50, 0.31, Dial.REGULAR);
        var w = dc.getWidth();
        var half = dc.getTextWidthInPixels(label, font) / 2;
        var y = dc.getHeight() * 0.39;

        Dial.color(dc, Graphics.COLOR_WHITE);
        dc.drawText(w / 2, y, font, label, Dial.CENTERED);
        dc.setPenWidth(w / 60);
        dc.drawCircle(w / 2 + half + w * 0.045, y - w * 0.115, w * 0.028);
        dc.setPenWidth(1);
        if (degrees < 0) {
            dc.fillRectangle(w / 2 - half - w * 0.10, y - w * 0.015, w * 0.08, w * 0.03);
        }
    }

    private function colorOf(sky as Sky) as Number {
        switch (sky) {
            case CLEAR: return 0xFFAA00;
            case RAIN: return 0x00AAFF;
            case SNOW: return 0xFFFFFF;
            case STORM: return 0xFF00AA;
            default: return 0xAAAAAA;
        }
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
