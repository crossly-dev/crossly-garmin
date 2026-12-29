// What survives between launches (Application.Storage): the last Today numbers, for the glance and for an instant
// first screen, and a mark for a token the api rejected. The token itself is never copied here: only its hash code,
// to tell "the same token as before" from a new one.
import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;

(:background, :glance)
module Cache {

    const KEY_TODAY = "today";
    const KEY_REJECTED = "rejected";

    function read(key as String) as Object or Null {
        try {
            return Application.Storage.getValue(key) as Object or Null;
        } catch (e) {
            return null;
        }
    }

    function write(key as String, value as Application.PropertyValueType) as Void {
        try {
            Application.Storage.setValue(key, value);
        } catch (e) {
            // Storage full or not writable from this process: the cache is only a convenience.
        }
    }

    function remove(key as String) as Void {
        try {
            Application.Storage.deleteValue(key);
        } catch (e) {
        }
    }

    //! True when the api answered 401 to exactly this token.
    function isRejected(token as String) as Boolean {
        var mark = read(KEY_REJECTED);
        if (mark instanceof Number) {
            return mark == token.hashCode();
        }
        return false;
    }

    function markRejected(token as String) as Void {
        write(KEY_REJECTED, token.hashCode());
        remove(KEY_TODAY);
    }

    function clearRejected() as Void {
        remove(KEY_REJECTED);
    }

    //! The cached numbers of this token: {"r" revenue, "s" to ship, "u" unread, "t" loaded at}, each optional.
    function today(token as String) as Dictionary or Null {
        var record = read(KEY_TODAY);
        if (record instanceof Dictionary) {
            var owner = record.get("k");
            if (owner instanceof Number && owner == token.hashCode()) {
                return record;
            }
        }
        return null;
    }

    function saveToday(token as String, result as Dictionary, now as Number) as Void {
        var record = { "k" => token.hashCode(), "t" => now } as Dictionary<String, Number or Double>;
        var revenue = result.get("r");
        if (revenue instanceof Double) {
            record.put("r", revenue);
        }
        var toShip = result.get("s");
        if (toShip instanceof Number) {
            record.put("s", toShip);
        }
        var unread = result.get("u");
        if (unread instanceof Number) {
            record.put("u", unread);
        }
        write(KEY_TODAY, record as Application.PropertyValueType);
    }

    //! Stores the outcome of a Today load (see TodayData.apply for the result's keys).
    function persist(result as Dictionary) as Void {
        var token = Prefs.token();
        if (token.length() == 0) {
            return;
        }
        var unauthorized = result.get("a");
        if (unauthorized instanceof Boolean && unauthorized) {
            markRejected(token);
        } else if (result.hasKey("r") || result.hasKey("s") || result.hasKey("u")) {
            saveToday(token, result, Time.now().value());
        }
    }
}
