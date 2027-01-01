import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// The settings on the watch itself: a press of START changes a line to its next value.
// A face that was copied to the watch by cable has no settings on the phone.
module Look {
    const MODES = [Rez.Strings.ModeAuto, Rez.Strings.ModeDay, Rez.Strings.ModeNight] as Array<ResourceId>;
    const ACCENTS = [Rez.Strings.Teal, Rez.Strings.Lime, Rez.Strings.Orange, Rez.Strings.Purple]
        as Array<ResourceId>;

    function namesOf(key as String) as Array<ResourceId> {
        return key.equals("Mode") ? MODES : ACCENTS;
    }

    function nameOf(key as String) as ResourceId {
        var names = namesOf(key);
        return names[Theme.read(key) % names.size()];
    }
}

class LookMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({:title => Rez.Strings.AppName});
        addItem(new WatchUi.MenuItem(Rez.Strings.ModeTitle, Look.nameOf("Mode"), "Mode", null));
        addItem(new WatchUi.MenuItem(Rez.Strings.AccentTitle, Look.nameOf("Accent"), "Accent", null));
    }
}

class LookMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _app as CalmFaceApp;

    function initialize(app as CalmFaceApp) {
        Menu2InputDelegate.initialize();
        _app = app;
    }

    function onSelect(item as MenuItem) as Void {
        var key = item.getId() as String;
        Application.Properties.setValue(key, (Theme.read(key) + 1) % Look.namesOf(key).size());
        item.setSubLabel(Look.nameOf(key));
        _app.onSettingsChanged();
    }
}
