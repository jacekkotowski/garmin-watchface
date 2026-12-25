import Toybox.Lang;
import Toybox.Time;
import Toybox.Weather;

// The weather of the present hour. Without the phone the watch keeps handing out
// the last report it got, however old, and an old report looks like a fresh one.
// So after two hours the stored forecast for the present hour takes over, and when
// that has run out as well, there is no weather: better none than a wrong one.
module WeatherNow {
    const FRESH_S = 2 * 3600;

    function read() as Weather.CurrentConditions or Weather.HourlyForecast or Null {
        var now = Time.now().value();
        var report = Weather.getCurrentConditions();
        if (report != null) {
            var seen = report.observationTime;
            if (seen == null || now - seen.value() < FRESH_S) {
                return report;
            }
        }
        var hours = Weather.getHourlyForecast();
        if (hours != null) {
            for (var i = 0; i < hours.size(); i++) {
                var at = hours[i].forecastTime;
                if (at != null && at.value() <= now && at.value() > now - 3600) {
                    return hours[i];
                }
            }
        }
        return null;
    }
}
