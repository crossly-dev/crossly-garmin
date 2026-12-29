// The background refresh: loads the three Today numbers and hands them to the app (AppBase.onBackgroundData), which
// stores them for the glance. The system gives a background run little memory and 30 seconds; the three responses
// are small, and the order list is never loaded here.
import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;

(:background)
class RefreshService extends System.ServiceDelegate {
    private var _loader as TodayLoader or Null = null;

    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() as Void {
        var token = Prefs.token();
        if (token.length() == 0 || Cache.isRejected(token)) {
            Background.exit(null);
            return;
        }
        var loader = new TodayLoader(method(:onLoaded));
        _loader = loader;
        loader.start();
    }

    function onLoaded(result as Dictionary) as Void {
        _loader = null;
        try {
            Background.exit(result as Application.PersistableType);
        } catch (e) {
            Background.exit(null);
        }
    }
}
