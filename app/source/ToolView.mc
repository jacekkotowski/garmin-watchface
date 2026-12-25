import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

// Redraws itself, and closes the app when it is forgotten.
class ToolView extends WatchUi.View {
    private var _timer as Timer.Timer = new Timer.Timer();
    private var _period as Number;

    // Milliseconds between two ticks.
    function initialize(period as Number) {
        View.initialize();
        _period = period;
    }

    function onShow() as Void {
        _timer.stop();
        _timer.start(method(:onTick), _period, true);
    }

    function onHide() as Void {
        _timer.stop();
    }

    function onTick() as Void {
        Tools.closeIfForgotten();
        tick();
    }

    function tick() as Void {
        WatchUi.requestUpdate();
    }
}
