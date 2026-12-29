// The app settings the seller edits in the Connect IQ app on the phone (resources/settings).
import Toybox.Application;
import Toybox.Lang;

(:background, :glance)
module Prefs {

    const DEFAULT_API_BASE = "https://crossly.net/api";
    const DEFAULT_CURRENCY_SYMBOL = "$";

    function read(key as String) as String {
        try {
            var value = Application.Properties.getValue(key);
            if (value instanceof String) {
                return value;
            }
        } catch (e) {
            // A key that does not exist: treated as empty.
        }
        return "";
    }

    //! The Personal Access Token, or "" when the seller has not pasted one yet.
    function token() as String {
        return Txt.cleanToken(read("token"));
    }

    function apiBase() as String {
        return Txt.cleanApiBase(read("apiBase"), DEFAULT_API_BASE);
    }

    function currencySymbol() as String {
        var symbol = Txt.trim(read("currencySymbol"));
        return symbol.length() == 0 ? DEFAULT_CURRENCY_SYMBOL : symbol;
    }
}
