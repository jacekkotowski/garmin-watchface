import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Weather;

// Temperature now, the next change in the sky, and the pressure trend. Around
// them the next 12 hours as colored blocks, each at its own place on the clock.
class WeatherPage {
    private enum Sky { CLEAR, CLOUD, RAIN, SNOW, STORM, FOG }

    private var _pressure as PressureTrend;

    function initialize(pressure as PressureTrend) {
        _pressure = pressure;
    }

    function draw(dc as Dc) as Void {
        drawHours(dc);

        var now = Weather.getCurrentConditions();
        var temperature = now == null ? null : now.temperature;
        if (now == null || temperature == null) {
            Dial.color(dc, Graphics.COLOR_WHITE);
            Dial.text(dc, 0.5, 0.42, Dial.fitText(dc, "No weather", 0.70, 0.10), "No weather");
            Dial.text(dc, 0.5, 0.58, Dial.fitText(dc, "Open phone app", 0.70, 0.10), "Open phone app");
            return;
        }

        var sky = skyOf(now.condition);
        drawTemperature(dc, temperature);
        drawNextChange(dc, sky);
        drawPressure(dc);
    }

    // Rain, snow or a storm that starts within three hours, as text and color
    // for the time screen. Null when there is nothing to warn about.
    function warning() as [String, Number]? {
        var conditions = Weather.getCurrentConditions();
        var hours = Weather.getHourlyForecast();
        if (conditions == null || hours == null) {
            return null;
        }
        var current = skyOf(conditions.condition);
        var wet = current == RAIN || current == SNOW || current == STORM;
        var now = Time.now().value();
        for (var i = 0; i < hours.size(); i++) {
            var at = hours[i].forecastTime;
            if (at == null || at.value() <= now || at.value() > now + 3 * 3600) {
                continue;
            }
            var sky = skyOf(hours[i].condition);
            // Already wet: only a coming storm is news.
            if ((sky == STORM && current != STORM) || (!wet && (sky == RAIN || sky == SNOW))) {
                var hour = Time.Gregorian.info(at, Time.FORMAT_SHORT).hour;
                return [nameOf(sky) + " " + hourLabel(hour), colorOf(sky)] as [String, Number];
            }
        }
        return null;
    }

    // For example "Rain 13h": the first hour that differs from now.
    private function drawNextChange(dc as Dc, current as Sky) as Void {
        var label = "No change";
        var color = Graphics.COLOR_WHITE as Number;
        var hours = Weather.getHourlyForecast();
        if (hours == null) {
            return;
        }
        var now = Time.now().value();
        for (var i = 0; i < hours.size(); i++) {
            var at = hours[i].forecastTime;
            var sky = skyOf(hours[i].condition);
            if (at != null && at.value() > now && at.value() <= now + 11 * 3600 && sky != current) {
                label = nameOf(sky) + " " + hourLabel(Time.Gregorian.info(at, Time.FORMAT_SHORT).hour);
                color = colorOf(sky);
                break;
            }
        }
        Dial.color(dc, color);
        Dial.text(dc, 0.5, 0.615, Dial.fitText(dc, label, 0.70, 0.11), label);
    }

    private function hourLabel(hour as Number) as String {
        if (System.getDeviceSettings().is24Hour) {
            return hour + "h";
        }
        return (hour % 12 == 0 ? 12 : hour % 12) + (hour < 12 ? "am" : "pm");
    }

    private function drawPressure(dc as Dc) as Void {
        var change = _pressure.delta();
        var font = Dial.fitText(dc, "10 hPa", 0.42, 0.095);
        Dial.color(dc, Graphics.COLOR_WHITE);
        if (change == null) {
            Dial.text(dc, 0.5, 0.77, font, "-- hPa");
        } else if (change.abs() < _pressure.STEADY_HPA) {
            Dial.text(dc, 0.5, 0.77, font, "Steady");
        } else {
            Dial.text(dc, 0.56, 0.77, font, change.abs().format("%.0f") + " hPa");
            _pressure.drawArrow(dc, dc.getWidth() * 0.34, dc.getHeight() * 0.77, dc.getWidth() * 0.05);
        }
    }

    // Forecast for each clock position (0 = 12 o'clock) over exactly 12 hours,
    // so that no position is used twice.
    private function hourSkies() as Array<Sky?> {
        var now = Time.now().value();
        var skies = new Array<Sky?>[12];
        var hours = Weather.getHourlyForecast();
        if (hours != null) {
            for (var i = 0; i < hours.size(); i++) {
                var at = hours[i].forecastTime;
                if (at != null && at.value() > now - 3600 && at.value() <= now + 11 * 3600) {
                    skies[Time.Gregorian.info(at, Time.FORMAT_SHORT).hour % 12] = skyOf(hours[i].condition);
                }
            }
        }
        return skies;
    }

    // Rounded, in the unit set on the watch.
    private function localDegrees(celsius as Numeric) as Number {
        var value = celsius.toFloat();
        if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
            value = value * 1.8 + 32;
        }
        return (value + (value < 0 ? -0.5 : 0.5)).toNumber();
    }

    private function drawHours(dc as Dc) as Void {
        var skies = hourSkies();
        for (var i = 0; i < 12; i++) {
            var sky = skies[i];
            if (sky != null) {
                Dial.color(dc, colorOf(sky));
                Dial.band(dc, i * 30 - 13, i * 30 + 13, 0.43, 0.50);
            }
        }
        // White pointer: the hour it is now.
        var clock = System.getClockTime();
        Dial.color(dc, Graphics.COLOR_WHITE);
        Dial.wedge(dc, (clock.hour % 12) * 30 + clock.min * 0.5, 0.42, 0.36, 6);
    }

    // The degree and minus signs are drawn by hand because number fonts are
    // not guaranteed to contain them.
    private function drawTemperature(dc as Dc, celsius as Numeric) as Void {
        var degrees = localDegrees(celsius);
        var label = degrees.abs().toString();
        var font = Dial.fitNumber(dc, label, 0.54, 0.26);
        var w = dc.getWidth();
        var half = dc.getTextWidthInPixels(label, font) / 2;
        var y = dc.getHeight() * 0.36;

        Dial.color(dc, Graphics.COLOR_WHITE);
        dc.drawText(w / 2, y, font, label, Dial.CENTERED);
        dc.setPenWidth(w / 60);
        dc.drawCircle(w / 2 + half + w * 0.045, y - w * 0.10, w * 0.028);
        dc.setPenWidth(1);
        if (degrees < 0) {
            dc.fillRectangle(w / 2 - half - w * 0.10, y - w * 0.015, w * 0.08, w * 0.03);
        }
    }

    private function nameOf(sky as Sky) as String {
        switch (sky) {
            case CLEAR: return "Clear";
            case RAIN: return "Rain";
            case SNOW: return "Snow";
            case STORM: return "Storm";
            case FOG: return "Fog";
            default: return "Cloud";
        }
    }

    private function colorOf(sky as Sky) as Number {
        switch (sky) {
            case CLEAR: return 0xFFAA00;
            case RAIN: return 0x00AAFF;
            case SNOW: return 0xFFFFFF;
            case STORM: return 0xFF00AA;
            case FOG: return 0x555555;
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
