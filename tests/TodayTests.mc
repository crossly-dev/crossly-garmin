import Toybox.Lang;
import Toybox.Test;

(:test)
function todayRevenuePrefersCents(logger as Logger) as Boolean {
    var ok = Check.near(logger, "cents", TodayData.revenue({ "netSalesCents" => 481235, "revenue" => 1.0d } as Dictionary), 4812.35d);
    ok = Check.near(logger, "dollars fallback", TodayData.revenue({ "revenue" => 99.5d } as Dictionary), 99.5d) && ok;
    ok = Check.near(logger, "zero", TodayData.revenue({ "netSalesCents" => 0 } as Dictionary), 0.0d) && ok;
    ok = Check.eq(logger, "neither", TodayData.revenue({ "days" => 30 } as Dictionary), null) && ok;
    return ok;
}

(:test)
function todayToShipSumsOnlyTheToShipStatuses(logger as Logger) as Boolean {
    var counts = { "all" => 140, "needs_fulfillment" => 4, "label_purchased" => 2, "late_shipment" => 1, "shipped" => 90, "delivered" => 43 } as Dictionary;
    var ok = Check.eq(logger, "sum", TodayData.toShipCount(counts), 7);
    ok = Check.eq(logger, "absent statuses count as zero", TodayData.toShipCount({ "all" => 3, "shipped" => 3 } as Dictionary), 0) && ok;
    ok = Check.eq(logger, "one status", TodayData.toShipCount({ "late_shipment" => 2 } as Dictionary), 2) && ok;
    return ok;
}

(:test)
function todayUnreadUsesTotalOrTheParts(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "total", TodayData.unreadCount({ "unread" => { "conversations" => 2, "offers" => 1, "total" => 3 } } as Dictionary), 3);
    ok = Check.eq(logger, "parts", TodayData.unreadCount({ "unread" => { "conversations" => 2, "offers" => 4 } } as Dictionary), 6) && ok;
    ok = Check.eq(logger, "one part", TodayData.unreadCount({ "unread" => { "offers" => 4 } } as Dictionary), 4) && ok;
    ok = Check.eq(logger, "empty unread", TodayData.unreadCount({ "unread" => {} } as Dictionary), null) && ok;
    ok = Check.eq(logger, "no unread", TodayData.unreadCount({ "needsReply" => {} } as Dictionary), null) && ok;
    return ok;
}

(:test)
function todayPathsAndParams(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "revenue path", TodayData.path(TodayData.STEP_REVENUE), "/v1/analytics/summary");
    ok = Check.eq(logger, "counts path", TodayData.path(TodayData.STEP_TO_SHIP), "/v1/orders/counts") && ok;
    ok = Check.eq(logger, "inbox path", TodayData.path(TodayData.STEP_UNREAD), "/v1/inbox/counts") && ok;
    var params = TodayData.params(TodayData.STEP_REVENUE);
    ok = Check.eq(logger, "days", params == null ? null : params.get("days"), "30") && ok;
    ok = Check.eq(logger, "no params", TodayData.params(TodayData.STEP_TO_SHIP), null) && ok;
    ok = Check.eq(logger, "statuses", TodayData.toShipStatuses().size(), 3) && ok;
    return ok;
}

(:test)
function todayApplyCollectsTheThreeNumbers(logger as Logger) as Boolean {
    var result = {} as Dictionary;
    TodayData.apply(result, TodayData.STEP_REVENUE, 200, { "netSalesCents" => 123456 } as Dictionary);
    TodayData.apply(result, TodayData.STEP_TO_SHIP, 200, { "needs_fulfillment" => 5 } as Dictionary);
    TodayData.apply(result, TodayData.STEP_UNREAD, 200, { "unread" => { "total" => 2 } } as Dictionary);
    var revenue = result.get("r");
    var ok = Check.near(logger, "revenue", revenue instanceof Double ? revenue : null, 1234.56d);
    ok = Check.eq(logger, "to ship", result.get("s") as Object or Null, 5) && ok;
    ok = Check.eq(logger, "unread", result.get("u") as Object or Null, 2) && ok;
    ok = Check.yes(logger, "has numbers", TodayData.hasAny(result)) && ok;
    ok = Check.yes(logger, "no failure noted", !result.hasKey("f")) && ok;
    ok = Check.yes(logger, "keeps going", !TodayData.shouldStop(result)) && ok;
    return ok;
}

//! A token without one scope: that number is left out (the screen shows "--"), the others still load.
(:test)
function todayApplyMissingScopeDegrades(logger as Logger) as Boolean {
    var result = {} as Dictionary;
    TodayData.apply(result, TodayData.STEP_REVENUE, 403, { "error" => { "code" => "forbidden" } } as Dictionary);
    var ok = Check.yes(logger, "revenue left out", !result.hasKey("r"));
    ok = Check.yes(logger, "the batch goes on", !TodayData.shouldStop(result)) && ok;
    TodayData.apply(result, TodayData.STEP_TO_SHIP, 200, { "needs_fulfillment" => 1 } as Dictionary);
    TodayData.apply(result, TodayData.STEP_UNREAD, 500, null);
    ok = Check.eq(logger, "to ship loaded", result.get("s") as Object or Null, 1) && ok;
    ok = Check.yes(logger, "has numbers", TodayData.hasAny(result)) && ok;
    ok = Check.eq(logger, "first failure is kept", TodayData.failure(result), Api.FORBIDDEN) && ok;
    ok = Check.yes(logger, "not unauthorized", !TodayData.isUnauthorized(result)) && ok;
    return ok;
}

(:test)
function todayApplyUnauthorizedStopsTheBatch(logger as Logger) as Boolean {
    var result = {} as Dictionary;
    TodayData.apply(result, TodayData.STEP_REVENUE, 401, { "error" => { "code" => "unauthorized" } } as Dictionary);
    var ok = Check.yes(logger, "unauthorized", TodayData.isUnauthorized(result));
    ok = Check.yes(logger, "stops", TodayData.shouldStop(result)) && ok;
    ok = Check.yes(logger, "no numbers", !TodayData.hasAny(result)) && ok;
    ok = Check.eq(logger, "failure", TodayData.failure(result), Api.UNAUTHORIZED) && ok;
    return ok;
}

(:test)
function todayApplyNoPhoneStopsTheBatch(logger as Logger) as Boolean {
    var result = {} as Dictionary;
    TodayData.apply(result, TodayData.STEP_REVENUE, -104, null);
    var ok = Check.yes(logger, "stops", TodayData.shouldStop(result));
    ok = Check.yes(logger, "token is not blamed", !TodayData.isUnauthorized(result)) && ok;
    ok = Check.eq(logger, "failure", TodayData.failure(result), Api.PHONE) && ok;
    return ok;
}

(:test)
function todayApplyUnexpectedBodyIsAServerFailure(logger as Logger) as Boolean {
    var result = {} as Dictionary;
    TodayData.apply(result, TodayData.STEP_REVENUE, 200, "<html>Sign in to the network</html>");
    TodayData.apply(result, TodayData.STEP_UNREAD, 200, { "needsReply" => {} } as Dictionary);
    TodayData.apply(result, TodayData.STEP_TO_SHIP, 200, null);
    var ok = Check.yes(logger, "no numbers", !TodayData.hasAny(result));
    ok = Check.eq(logger, "failure", TodayData.failure(result), Api.SERVER) && ok;
    ok = Check.eq(logger, "default failure", TodayData.failure({} as Dictionary), Api.SERVER) && ok;
    return ok;
}
