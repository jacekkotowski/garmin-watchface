import Toybox.Attention;
import Toybox.Lang;
import Toybox.System;

// What you feel and hear. The three patterns are easy to tell apart while running.
module Signals {
    // Only the app on the screen may use the motor, the speaker and the light.
    var allowed as Boolean = true;

    // Run: three short ones, high tone. Walk: a long one, low tone.
    function change(walk as Boolean) as Void {
        if (walk) {
            buzz(1, 1000);
        } else {
            buzz(3, 200);
        }
        light();
        // Silent on a watch whose tones are switched off.
        if (allowed && Attention has :playTone && System.getDeviceSettings().tonesOn) {
            Attention.playTone(walk ? Attention.TONE_ALERT_LO : Attention.TONE_ALERT_HI);
        }
    }

    function buzz(count as Number, milliseconds as Number) as Void {
        if (!allowed || !(Attention has :vibrate)) {
            return;
        }
        var pattern = [] as Array<Attention.VibeProfile>;
        for (var i = 0; i < count; i++) {
            if (i > 0) {
                pattern.add(new Attention.VibeProfile(0, 150));
            }
            pattern.add(new Attention.VibeProfile(100, milliseconds));
        }
        Attention.vibrate(pattern);
    }

    function light() as Void {
        if (!allowed || !(Attention has :backlight)) {
            return;
        }
        try {
            Attention.backlight(true);
        } catch (e) {
            // AMOLED watches refuse when the screen was on for too long.
            System.println("Backlight limit reached");
        }
    }
}
