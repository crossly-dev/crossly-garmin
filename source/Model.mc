// The state behind every screen: whether the watch is connected, the Today numbers and the orders to ship.
// One instance for the app, so the order detail reads the list the Orders screen loaded and going back costs
// no request.
import Toybox.Lang;
import Toybox.Time;
import Toybox.WatchUi;

typedef Listener as Method() as Void;

//! Shared state constants.
module State {
    // connection()
    const NO_TOKEN = 0;
    const REJECTED = 1;
    const CONNECTED = 2;

    // todayState, ordersState
    const IDLE = 0;
    const LOADING = 1;
    const READY = 2;
    const FAILED = 3;

    //! Loaded numbers older than this are reloaded when their screen is shown again.
    const STALE_AFTER_SECONDS = 60;
}

class Model {
    var todayState as Number = State.IDLE;
    var todayFailure as Number = Api.SERVER;
    var revenue as Double or Null = null;
    var toShip as Number or Null = null;
    var unread as Number or Null = null;
    //! True once numbers are on screen (from the cache or from the api).
    var hasToday as Boolean = false;
    private var _todayAt as Number = 0;

    var ordersState as Number = State.IDLE;
    var ordersFailure as Number = Api.SERVER;
    var orders as Array<Order>;
    //! True when some of the to-ship statuses could not be loaded, so the list may be incomplete.
    var ordersPartial as Boolean = false;
    private var _ordersAt as Number = 0;

    private var _token as String = "";
    private var _todayLoader as TodayLoader or Null = null;
    private var _ordersLoader as OrdersLoader or Null = null;
    private var _ordersListener as Listener or Null = null;

    function initialize() {
        orders = [] as Array<Order>;
        _token = Prefs.token();
        loadCached();
    }

    function connection() as Number {
        if (Demo.enabled()) {
            return State.CONNECTED;
        }
        var token = Prefs.token();
        if (token.length() == 0) {
            return State.NO_TOKEN;
        }
        return Cache.isRejected(token) ? State.REJECTED : State.CONNECTED;
    }

    //! Shows the numbers of the last successful load (this run's, or a background refresh's) until fresh ones arrive.
    function loadCached() as Void {
        var cached = Cache.today(Prefs.token());
        if (cached != null) {
            showToday(cached);
        }
    }

    private function showToday(result as Dictionary) as Void {
        var r = result.get("r");
        revenue = r instanceof Double ? r : null;
        var s = result.get("s");
        toShip = s instanceof Number ? s : null;
        var u = result.get("u");
        unread = u instanceof Number ? u : null;
        hasToday = true;
    }

    private function forget() as Void {
        revenue = null;
        toShip = null;
        unread = null;
        hasToday = false;
        todayState = State.IDLE;
        _todayAt = 0;
        orders = [] as Array<Order>;
        ordersPartial = false;
        ordersState = State.IDLE;
        _ordersAt = 0;
        // A response still on its way belongs to the old token: its loader is dropped, and its result is ignored.
        _todayLoader = null;
        _ordersLoader = null;
    }

    //! The seller changed the settings on the phone. A new token (first connect, another account) starts clean.
    function onSettingsChanged() as Void {
        var token = Prefs.token();
        if (!token.equals(_token)) {
            _token = token;
            Cache.clearRejected();
            Cache.remove(Cache.KEY_TODAY);
            forget();
        }
        refreshToday();
        WatchUi.requestUpdate();
    }

    private function isStale(loadedAt as Number) as Boolean {
        return loadedAt == 0 || Time.now().value() - loadedAt > State.STALE_AFTER_SECONDS;
    }

    function refreshTodayIfStale() as Void {
        if (todayState != State.LOADING && isStale(_todayAt)) {
            refreshToday();
        }
    }

    function refreshToday() as Void {
        if (connection() != State.CONNECTED || todayState == State.LOADING) {
            return;
        }
        if (Demo.enabled()) {
            showToday(Demo.today());
            todayState = State.READY;
            _todayAt = Time.now().value();
            WatchUi.requestUpdate();
            return;
        }
        todayState = State.LOADING;
        var loader = new TodayLoader(method(:onTodayLoaded));
        _todayLoader = loader;
        loader.start();
        WatchUi.requestUpdate();
    }

    function onTodayLoaded(result as Dictionary) as Void {
        if (_todayLoader == null) {
            return;
        }
        _todayLoader = null;
        Cache.persist(result);
        if (TodayData.isUnauthorized(result)) {
            // Cache.persist marked the token as rejected: the screen goes back to Not connected.
            forget();
        } else if (TodayData.hasAny(result)) {
            // One number failing (say, a token without the inbox scope) shows as "--", not as a failed screen.
            showToday(result);
            todayState = State.READY;
            _todayAt = Time.now().value();
        } else {
            todayState = State.FAILED;
            todayFailure = TodayData.failure(result);
        }
        WatchUi.requestUpdate();
    }

    function setOrdersListener(listener as Listener or Null) as Void {
        _ordersListener = listener;
    }

    function ordersFresh() as Boolean {
        return ordersState == State.READY && !isStale(_ordersAt);
    }

    function refreshOrders() as Void {
        if (connection() != State.CONNECTED || ordersState == State.LOADING) {
            return;
        }
        if (Demo.enabled()) {
            orders = DemoOrders.all();
            ordersPartial = false;
            ordersState = State.READY;
            _ordersAt = Time.now().value();
            return;
        }
        ordersState = State.LOADING;
        var loader = new OrdersLoader(method(:onOrdersLoaded));
        _ordersLoader = loader;
        loader.start();
    }

    function onOrdersLoaded(loaded as Array<Order>, plan as OrdersPlan) as Void {
        if (_ordersLoader == null) {
            return;
        }
        _ordersLoader = null;
        if (plan.failure == Api.UNAUTHORIZED) {
            Cache.markRejected(Prefs.token());
            forget();
        } else if (plan.succeeded > 0) {
            orders = loaded;
            ordersPartial = plan.failed > 0;
            ordersState = State.READY;
            _ordersAt = Time.now().value();
        } else {
            ordersState = State.FAILED;
            ordersFailure = plan.failure;
        }
        var listener = _ordersListener;
        if (listener != null) {
            listener.invoke();
        }
        WatchUi.requestUpdate();
    }
}
