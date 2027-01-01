import Toybox.Application;
import Toybox.Communications;
import Toybox.Cryptography;
import Toybox.Lang;
import Toybox.PersistedContent;

// Asks a program on the phone for something. A watch cannot start a program there, but
// Garmin Connect passes its requests on, also to the phone itself: a program that listens
// at its own number answers. Nothing goes to the internet. Without an answer the watch goes
// on alone.
module Phone {
    const RECORDER = 8917; // Codec2 Recorder
    const PRISONER = 8918; // Prisoner 15

    typedef Answer as Method(code as Number, data as Dictionary or String or PersistedContent.Iterator or Null) as Void;

    // The answer comes to the method: 200 and a dictionary, or a code that says why not.
    function ask(program as Number, what as String, details as Dictionary<Object, Object>?, answer as Answer) as Void {
        Communications.makeWebRequest("http://127.0.0.1:" + program + "/" + what, details, {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :headers => { "X-Watch" => key() },
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, answer);
    }

    // The recorder remembers the key of the first watch that asks and answers only to it, so
    // that no other program or web page can switch on the microphone.
    function key() as String {
        var key = Application.Storage.getValue("phoneKey");
        if (key instanceof String) {
            return key;
        }
        var bytes = Cryptography.randomBytes(16);
        var made = "";
        for (var i = 0; i < bytes.size(); i++) {
            made += bytes[i].format("%02x");
        }
        Application.Storage.setValue("phoneKey", made);
        return made;
    }
}
