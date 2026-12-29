// The three numbers of the Today screen and how each is read from its response.
//   GET /v1/analytics/summary?days=30   { netSalesCents, revenue (dollars), ... }   scope analytics:read
//   GET /v1/orders/counts               { all, <status>: count, ... }               scope orders:read
//   GET /v1/inbox/counts                { unread: { conversations, offers, total } } scope inbox:read
// A call that fails (say, a token without that scope) leaves its number out, and the screen shows "--" for it.
import Toybox.Lang;

(:background)
module TodayData {

    const STEP_REVENUE = 0;
    const STEP_TO_SHIP = 1;
    const STEP_UNREAD = 2;
    const STEPS = 3;

    const REVENUE_DAYS = "30";

    //! The statuses where shipping is still the seller's job.
    function toShipStatuses() as Array<String> {
        return ["needs_fulfillment", "label_purchased", "late_shipment"] as Array<String>;
    }

    function path(step as Number) as String {
        if (step == STEP_REVENUE) {
            return "/v1/analytics/summary";
        }
        return step == STEP_TO_SHIP ? "/v1/orders/counts" : "/v1/inbox/counts";
    }

    function params(step as Number) as Dictionary<Object, Object> or Null {
        if (step == STEP_REVENUE) {
            return { "days" => REVENUE_DAYS } as Dictionary<Object, Object>;
        }
        return null;
    }

    //! Net sales of the period in dollars.
    function revenue(body as Dictionary) as Double or Null {
        var cents = Json.num(body, "netSalesCents");
        if (cents != null) {
            return cents / 100.0d;
        }
        return Json.num(body, "revenue");
    }

    //! How many orders wait on the seller to ship: the sum of the to-ship statuses (a status with no orders is absent).
    function toShipCount(body as Dictionary) as Number or Null {
        var statuses = toShipStatuses();
        var total = 0;
        for (var i = 0; i < statuses.size(); i++) {
            var count = Json.int(body, statuses[i]);
            if (count != null && count > 0) {
                total += count;
            }
        }
        return total;
    }

    //! Unread conversations plus unread offers: the number on the dashboard's inbox badge.
    function unreadCount(body as Dictionary) as Number or Null {
        var unread = Json.obj(body, "unread");
        if (unread == null) {
            return null;
        }
        var total = Json.int(unread, "total");
        if (total != null) {
            return total;
        }
        var conversations = Json.int(unread, "conversations");
        var offers = Json.int(unread, "offers");
        if (conversations == null && offers == null) {
            return null;
        }
        return (conversations == null ? 0 : conversations) + (offers == null ? 0 : offers);
    }

    //! Folds one response into the result of a Today load. Result keys: "r" revenue (Double), "s" to ship (Number),
    //! "u" unread (Number), "f" the first failure kind (Api.*), "a" true when the token was rejected,
    //! "x" true when the rest of the batch is pointless (no phone, rejected token).
    function apply(result as Dictionary, step as Number, code as Number, data as ResponseData) as Void {
        var kind = Api.classify(code);
        if (kind == Api.OK) {
            if (data instanceof Dictionary) {
                var value = null;
                var key = "r";
                if (step == STEP_REVENUE) {
                    value = revenue(data);
                } else if (step == STEP_TO_SHIP) {
                    key = "s";
                    value = toShipCount(data);
                } else {
                    key = "u";
                    value = unreadCount(data);
                }
                if (value != null) {
                    result.put(key, value);
                    return;
                }
            }
            // A 200 without the expected body.
            kind = Api.SERVER;
        }
        if (!result.hasKey("f")) {
            result.put("f", kind);
        }
        if (kind == Api.UNAUTHORIZED) {
            result.put("a", true);
        }
        if (Api.isFatal(kind)) {
            result.put("x", true);
        }
    }

    function flag(result as Dictionary, key as String) as Boolean {
        var value = result.get(key);
        if (value instanceof Boolean) {
            return value;
        }
        return false;
    }

    function shouldStop(result as Dictionary) as Boolean {
        return flag(result, "x");
    }

    function isUnauthorized(result as Dictionary) as Boolean {
        return flag(result, "a");
    }

    function hasAny(result as Dictionary) as Boolean {
        return result.hasKey("r") || result.hasKey("s") || result.hasKey("u");
    }

    function failure(result as Dictionary) as Number {
        var kind = result.get("f");
        return kind instanceof Number ? kind : Api.SERVER;
    }
}

//! Runs the three Today calls one after the other (a watch has one slow radio link: no parallel requests).
(:background)
class TodayLoader {
    private var _done as Method(result as Dictionary) as Void;
    private var _result as Dictionary;
    private var _step as Number;

    function initialize(done as Method(result as Dictionary) as Void) {
        _done = done;
        _result = {} as Dictionary;
        _step = 0;
    }

    function start() as Void {
        _step = 0;
        request();
    }

    private function request() as Void {
        Api.get(TodayData.path(_step), TodayData.params(_step), method(:onReceive));
    }

    function onReceive(responseCode as Number, data as ResponseData) as Void {
        TodayData.apply(_result, _step, responseCode, data);
        _step++;
        if (_step >= TodayData.STEPS || TodayData.shouldStop(_result)) {
            _done.invoke(_result);
        } else {
            request();
        }
    }
}
