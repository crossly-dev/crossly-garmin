// These run against the simulator's real Application.Properties and Application.Storage: the same calls the watch
// makes when the seller pastes a token in the phone app.
import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

(:test)
function prefsReadTheTokenTheSellerPasted(logger as Logger) as Boolean {
    Application.Properties.setValue("token", "  Bearer crossly_pat_test123 \n");
    var ok = Check.eq(logger, "cleaned", Prefs.token(), "crossly_pat_test123");
    Application.Properties.setValue("token", "");
    ok = Check.eq(logger, "empty", Prefs.token(), "") && ok;
    return ok;
}

(:test)
function prefsDefaults(logger as Logger) as Boolean {
    Application.Properties.setValue("apiBase", "");
    Application.Properties.setValue("currencySymbol", " ");
    var ok = Check.eq(logger, "api base", Prefs.apiBase(), "https://crossly.net/api");
    ok = Check.eq(logger, "currency", Prefs.currencySymbol(), "$") && ok;
    Application.Properties.setValue("apiBase", "https://staging.crossly.net/api/");
    Application.Properties.setValue("currencySymbol", "CHF");
    ok = Check.eq(logger, "custom api base", Prefs.apiBase(), "https://staging.crossly.net/api") && ok;
    ok = Check.eq(logger, "custom currency", Prefs.currencySymbol(), "CHF") && ok;
    Application.Properties.setValue("apiBase", "https://crossly.net/api");
    Application.Properties.setValue("currencySymbol", "$");
    ok = Check.eq(logger, "unknown key", Prefs.read("doesNotExist"), "") && ok;
    return ok;
}

(:test)
function cacheRemembersARejectedToken(logger as Logger) as Boolean {
    Cache.clearRejected();
    var ok = Check.yes(logger, "not rejected at first", !Cache.isRejected("crossly_pat_old"));
    Cache.markRejected("crossly_pat_old");
    ok = Check.yes(logger, "rejected", Cache.isRejected("crossly_pat_old")) && ok;
    ok = Check.yes(logger, "a new token is not", !Cache.isRejected("crossly_pat_new")) && ok;
    Cache.clearRejected();
    ok = Check.yes(logger, "cleared", !Cache.isRejected("crossly_pat_old")) && ok;
    return ok;
}

(:test)
function cacheKeepsTodayPerToken(logger as Logger) as Boolean {
    Cache.saveToday("crossly_pat_one", { "r" => 4812.35d, "s" => 7, "f" => 2 } as Dictionary, 1798477509);
    var cached = Cache.today("crossly_pat_one");
    if (cached == null) {
        logger.error("nothing cached");
        return false;
    }
    var revenue = cached.get("r");
    var ok = Check.near(logger, "revenue", revenue instanceof Double ? revenue : null, 4812.35d);
    ok = Check.eq(logger, "to ship", cached.get("s") as Object or Null, 7) && ok;
    ok = Check.yes(logger, "unread was not loaded", !cached.hasKey("u")) && ok;
    ok = Check.eq(logger, "loaded at", cached.get("t") as Object or Null, 1798477509) && ok;
    ok = Check.eq(logger, "another token sees nothing", Cache.today("crossly_pat_two"), null) && ok;
    Cache.markRejected("crossly_pat_one");
    ok = Check.eq(logger, "a rejected token loses its numbers", Cache.today("crossly_pat_one"), null) && ok;
    Cache.clearRejected();
    return ok;
}

(:test)
function cachePersistStoresALoadForTheCurrentToken(logger as Logger) as Boolean {
    Application.Properties.setValue("token", "crossly_pat_persist");
    Cache.clearRejected();
    Cache.remove(Cache.KEY_TODAY);
    Cache.persist({ "f" => 8 } as Dictionary);
    var ok = Check.eq(logger, "a failed load stores nothing", Cache.today("crossly_pat_persist"), null);
    Cache.persist({ "s" => 3, "u" => 1 } as Dictionary);
    var cached = Cache.today("crossly_pat_persist");
    ok = Check.eq(logger, "to ship", cached == null ? null : cached.get("s") as Object or Null, 3) && ok;
    Cache.persist({ "a" => true, "f" => 1, "x" => true } as Dictionary);
    ok = Check.yes(logger, "a 401 marks the token", Cache.isRejected("crossly_pat_persist")) && ok;
    ok = Check.eq(logger, "and drops its numbers", Cache.today("crossly_pat_persist"), null) && ok;
    Cache.clearRejected();
    Application.Properties.setValue("token", "");
    return ok;
}
