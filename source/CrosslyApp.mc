// Crossly for Garmin: a read-only glance app for Crossly sellers.
// The same class starts in three modes: the app (getInitialView), the glance (getGlanceView) and the background
// refresh (getServiceDelegate). Only code marked (:glance) or (:background) is loaded in the last two.
import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

(:background, :glance)
class CrosslyApp extends Application.AppBase {

    //! How often the background refresh runs while a token is set. The system allows at most one run per 5 minutes.
    const REFRESH_SECONDS = 30 * 60;

    private var _model as Model or Null = null;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
    }

    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function getInitialView() as [Views] or [Views, InputDelegates] {
        scheduleRefresh();
        var model = new Model();
        _model = model;
        return [new MainView(model), new MainDelegate(model)];
    }

    (:typecheck(disableBackgroundCheck))
    function getGlanceView() as [GlanceView] or [GlanceView, GlanceViewDelegate] or Null {
        return [new TodayGlanceView()];
    }

    (:typecheck(disableGlanceCheck))
    function getServiceDelegate() as [System.ServiceDelegate] {
        return [new RefreshService()];
    }

    //! The background refresh finished (or finished while the app was closed, and it is starting now).
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function onBackgroundData(data as Application.PersistableType) as Void {
        if (data instanceof Dictionary) {
            Cache.persist(data as Dictionary);
        }
        var model = _model;
        if (model != null && model.todayState != State.LOADING) {
            model.loadCached();
        }
        WatchUi.requestUpdate();
    }

    //! The seller saved the settings on the phone while the app is open.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function onSettingsChanged() as Void {
        scheduleRefresh();
        var model = _model;
        if (model != null) {
            model.onSettingsChanged();
        }
        WatchUi.requestUpdate();
    }

    //! Keeps the background refresh registered while there is a usable token, and removes it otherwise.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function scheduleRefresh() as Void {
        try {
            var token = Prefs.token();
            if (token.length() > 0 && !Cache.isRejected(token)) {
                Background.registerForTemporalEvent(new Time.Duration(REFRESH_SECONDS));
            } else {
                Background.deleteTemporalEvent();
            }
        } catch (e) {
            // No background support, or the system refused: the glance then shows the last numbers the app loaded.
        }
    }
}
