import Toybox.Lang;
import Toybox.Test;

module Fixtures {

    //! One row of GET /v1/orders with the fields the watch reads (a real row has about 95 fields).
    function row(id as String, createdAt as String) as Dictionary {
        return {
            "id" => id,
            "platform" => "ebay",
            "status" => "needs_fulfillment",
            "buyerUsername" => "maya_t",
            "buyerAddress" => { "name" => "Maya Torres", "line1" => "1 Main St", "city" => "Austin", "state" => "TX", "zip" => "78701", "country" => "US" },
            "buyerCompany" => null,
            "salePrice" => 64,
            "detailsPending" => false,
            "quantity" => 1,
            "orderNumber" => "114-5550192-7731",
            "platformOrderId" => "27-12345-67890",
            "sku" => "LV-501-3230",
            "itemTitle" => "Vintage Levi's 501 jeans",
            "listingId" => "0b0f6c1e-6a7b-4a53-9a51-0d4c5f5d7e10",
            "createdAt" => createdAt,
            "shipByAt" => "2026-12-30T22:00:00.000Z",
            "lineItems" => [],
            "trackingHistory" => null
        } as Dictionary;
    }

    function order(id as String, createdAt as Number) as Order {
        var item = new Order(id);
        item.createdAt = createdAt;
        return item;
    }

    function ids(orders as Array<Order>) as String {
        var out = "";
        for (var i = 0; i < orders.size(); i++) {
            out += (i == 0 ? "" : ",") + orders[i].id;
        }
        return out;
    }
}

(:test)
function ordersFromRowReadsTheFields(logger as Logger) as Boolean {
    var order = OrderData.fromRow(Fixtures.row("a1", "2026-12-28T17:05:09.123Z"));
    if (order == null) {
        logger.error("the row was dropped");
        return false;
    }
    var ok = Check.eq(logger, "id", order.id, "a1");
    ok = Check.eq(logger, "platform", order.platform, "ebay") && ok;
    ok = Check.eq(logger, "status", order.status, "needs_fulfillment") && ok;
    ok = Check.eq(logger, "buyer is the name on the parcel", order.buyer, "Maya Torres") && ok;
    ok = Check.eq(logger, "ship to", order.shipTo, "Austin, TX") && ok;
    ok = Check.near(logger, "price", order.price, 64.0d) && ok;
    ok = Check.eq(logger, "quantity", order.quantity, 1) && ok;
    ok = Check.eq(logger, "reference", order.reference, "114-5550192-7731") && ok;
    ok = Check.eq(logger, "sku", order.sku, "LV-501-3230") && ok;
    ok = Check.eq(logger, "title", order.title, "Vintage Levi's 501 jeans") && ok;
    ok = Check.eq(logger, "created", order.createdAt, 1798477509) && ok;
    ok = Check.yes(logger, "ship by", order.shipByAt > order.createdAt) && ok;
    return ok;
}

(:test)
function ordersBuyerPrecedence(logger as Logger) as Boolean {
    var row = Fixtures.row("a1", "2026-12-28T17:05:09Z");
    row.put("buyerCompany", { "id" => null, "name" => "Torres Vintage LLC" });
    var trade = OrderData.fromRow(row);
    var ok = Check.eq(logger, "a trade buyer's business first", trade == null ? null : trade.buyer, "Torres Vintage LLC");
    row.put("buyerCompany", null);
    row.put("buyerAddress", null);
    var plain = OrderData.fromRow(row);
    ok = Check.eq(logger, "username last", plain == null ? null : plain.buyer, "maya_t") && ok;
    ok = Check.eq(logger, "no address, no ship to", plain == null ? "x" : plain.shipTo, null) && ok;
    return ok;
}

(:test)
function ordersPendingDetailsHaveNoPrice(logger as Logger) as Boolean {
    var row = Fixtures.row("a1", "2026-12-28T17:05:09Z");
    row.put("detailsPending", true);
    row.put("quantity", 0);
    row.put("orderNumber", null);
    row.put("itemTitle", null);
    var order = OrderData.fromRow(row);
    if (order == null) {
        return false;
    }
    var ok = Check.eq(logger, "price", order.price, null);
    ok = Check.eq(logger, "quantity is at least 1", order.quantity, 1) && ok;
    ok = Check.eq(logger, "reference falls back to the marketplace id", order.reference, "27-12345-67890") && ok;
    ok = Check.eq(logger, "name falls back to the sku", OrderData.name(order), "LV-501-3230") && ok;
    order.sku = null;
    ok = Check.eq(logger, "no title and no sku", OrderData.name(order), null) && ok;
    return ok;
}

(:test)
function ordersRowWithoutIdIsDropped(logger as Logger) as Boolean {
    var row = Fixtures.row("a1", "2026-12-28T17:05:09Z");
    row.put("id", null);
    var ok = Check.eq(logger, "null id", OrderData.fromRow(row), null);
    ok = Check.eq(logger, "empty row", OrderData.fromRow({} as Dictionary), null) && ok;
    return ok;
}

(:test)
function ordersFromResponseSkipsJunk(logger as Logger) as Boolean {
    var body = {
        "data" => [Fixtures.row("a1", "2026-12-28T17:05:09Z"), "junk", null, { "platform" => "etsy" }, Fixtures.row("a2", "2026-12-27T10:00:00Z")],
        "pagination" => { "page" => 1, "limit" => 5 }
    } as Dictionary;
    var ok = Check.eq(logger, "two usable rows", Fixtures.ids(OrderData.fromResponse(body)), "a1,a2");
    ok = Check.eq(logger, "no data", OrderData.fromResponse({ "error" => {} } as Dictionary).size(), 0) && ok;
    ok = Check.eq(logger, "data is not a list", OrderData.fromResponse({ "data" => "x" } as Dictionary).size(), 0) && ok;
    return ok;
}

(:test)
function ordersMergeSortsNewestFirstWithoutDuplicates(logger as Logger) as Boolean {
    var first = [Fixtures.order("b", 200), Fixtures.order("d", 50)] as Array<Order>;
    var second = [Fixtures.order("a", 300), Fixtures.order("b", 200), Fixtures.order("c", 100)] as Array<Order>;
    var merged = OrderData.merge(first, second, 12);
    var ok = Check.eq(logger, "order", Fixtures.ids(merged), "a,b,c,d");
    ok = Check.eq(logger, "into empty", Fixtures.ids(OrderData.merge([] as Array<Order>, second, 12)), "a,b,c") && ok;
    ok = Check.eq(logger, "nothing new", Fixtures.ids(OrderData.merge(first, [] as Array<Order>, 12)), "b,d") && ok;
    return ok;
}

(:test)
function ordersMergeKeepsTheNewestWhenCapped(logger as Logger) as Boolean {
    var first = [Fixtures.order("b", 200), Fixtures.order("d", 50)] as Array<Order>;
    var second = [Fixtures.order("a", 300), Fixtures.order("c", 100)] as Array<Order>;
    var ok = Check.eq(logger, "cap 3", Fixtures.ids(OrderData.merge(first, second, 3)), "a,b,c");
    // Orders with the same time (or none) keep their arrival order.
    var same = [Fixtures.order("x", 0), Fixtures.order("y", 0)] as Array<Order>;
    ok = Check.eq(logger, "stable", Fixtures.ids(OrderData.merge(same, [Fixtures.order("z", 0)] as Array<Order>, 12)), "x,y,z") && ok;
    return ok;
}

(:test)
function ordersLimitsShrink(logger as Logger) as Boolean {
    var limits = OrderData.limits();
    var ok = Check.yes(logger, "at least two tries", limits.size() >= 2);
    for (var i = 1; i < limits.size(); i++) {
        ok = Check.yes(logger, "smaller each time", limits[i] < limits[i - 1]) && ok;
    }
    ok = Check.eq(logger, "ends at one row", limits[limits.size() - 1], 1) && ok;
    return ok;
}

(:test)
function planAsksOncePerStatus(logger as Logger) as Boolean {
    var plan = new OrdersPlan(TodayData.toShipStatuses(), [5, 2, 1] as Array<Number>);
    var ok = Check.eq(logger, "first status", plan.status(), "needs_fulfillment");
    ok = Check.eq(logger, "first limit", plan.limit(), 5) && ok;
    ok = Check.yes(logger, "more after 1", plan.advance(Api.OK)) && ok;
    ok = Check.eq(logger, "second status", plan.status(), "label_purchased") && ok;
    ok = Check.yes(logger, "more after 2", plan.advance(Api.OK)) && ok;
    ok = Check.eq(logger, "third status", plan.status(), "late_shipment") && ok;
    ok = Check.yes(logger, "done after 3", !plan.advance(Api.OK)) && ok;
    ok = Check.eq(logger, "succeeded", plan.succeeded, 3) && ok;
    ok = Check.eq(logger, "failed", plan.failed, 0) && ok;
    ok = Check.eq(logger, "no failure", plan.failure, Api.OK) && ok;
    return ok;
}

//! -402 / -403: the same status is asked again with fewer rows, and the smaller limit is kept.
(:test)
function planShrinksTheLimitWhenTooLarge(logger as Logger) as Boolean {
    var plan = new OrdersPlan(TodayData.toShipStatuses(), [5, 2, 1] as Array<Number>);
    var ok = Check.yes(logger, "retry", plan.advance(Api.TOO_LARGE));
    ok = Check.eq(logger, "same status", plan.status(), "needs_fulfillment") && ok;
    ok = Check.eq(logger, "smaller limit", plan.limit(), 2) && ok;
    ok = Check.eq(logger, "not a failure yet", plan.failed, 0) && ok;
    ok = Check.yes(logger, "next status", plan.advance(Api.OK)) && ok;
    ok = Check.eq(logger, "limit stays small", plan.limit(), 2) && ok;
    ok = Check.eq(logger, "second status", plan.status(), "label_purchased") && ok;
    return ok;
}

(:test)
function planGivesUpOnAStatusAtTheSmallestLimit(logger as Logger) as Boolean {
    var plan = new OrdersPlan(TodayData.toShipStatuses(), [5, 2, 1] as Array<Number>);
    plan.advance(Api.TOO_LARGE);
    plan.advance(Api.TOO_LARGE);
    var ok = Check.eq(logger, "one row", plan.limit(), 1);
    ok = Check.yes(logger, "moves on", plan.advance(Api.TOO_LARGE)) && ok;
    ok = Check.eq(logger, "counted as failed", plan.failed, 1) && ok;
    ok = Check.eq(logger, "failure kind", plan.failure, Api.TOO_LARGE) && ok;
    ok = Check.eq(logger, "next status", plan.status(), "label_purchased") && ok;
    ok = Check.yes(logger, "more", plan.advance(Api.OK)) && ok;
    ok = Check.yes(logger, "done", !plan.advance(Api.OK)) && ok;
    ok = Check.eq(logger, "partial result", plan.succeeded, 2) && ok;
    return ok;
}

(:test)
function planStopsOnDeadTokenMissingScopeOrNoPhone(logger as Logger) as Boolean {
    var statuses = TodayData.toShipStatuses();
    var limits = [5, 2, 1] as Array<Number>;
    var unauthorized = new OrdersPlan(statuses, limits);
    var ok = Check.yes(logger, "401 stops", !unauthorized.advance(Api.UNAUTHORIZED));
    ok = Check.eq(logger, "401 kind", unauthorized.failure, Api.UNAUTHORIZED) && ok;
    var forbidden = new OrdersPlan(statuses, limits);
    ok = Check.yes(logger, "403 stops", !forbidden.advance(Api.FORBIDDEN)) && ok;
    var phone = new OrdersPlan(statuses, limits);
    ok = Check.yes(logger, "ok first", phone.advance(Api.OK)) && ok;
    ok = Check.yes(logger, "no phone stops", !phone.advance(Api.PHONE)) && ok;
    ok = Check.eq(logger, "kept the first status", phone.succeeded, 1) && ok;
    return ok;
}

(:test)
function planContinuesAfterAServerError(logger as Logger) as Boolean {
    var plan = new OrdersPlan(TodayData.toShipStatuses(), [5, 2, 1] as Array<Number>);
    var ok = Check.yes(logger, "goes on", plan.advance(Api.SERVER));
    ok = Check.yes(logger, "goes on again", plan.advance(Api.NETWORK)) && ok;
    ok = Check.yes(logger, "done", !plan.advance(Api.OK)) && ok;
    ok = Check.eq(logger, "the first failure is kept", plan.failure, Api.SERVER) && ok;
    ok = Check.eq(logger, "failed", plan.failed, 2) && ok;
    ok = Check.eq(logger, "succeeded", plan.succeeded, 1) && ok;
    return ok;
}
