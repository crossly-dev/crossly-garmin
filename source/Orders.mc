// The orders waiting to ship.
//   GET /v1/orders?status=<s>&limit=<n>   { data: [order row], pagination }   scope orders:read, newest first
// The list filter takes one status, so there is one call per to-ship status. A row is large (about 95 fields), so
// the watch asks for few rows per call, keeps a dozen small Order objects and drops each response right away.
import Toybox.Lang;

class Order {
    var id as String;
    var platform as String = "";
    var status as String = "";
    //! A trade buyer's business, else the name on the parcel, else the marketplace username.
    var buyer as String or Null = null;
    //! "City, State".
    var shipTo as String or Null = null;
    //! In the seller's currency; null while the sale's details are still pending.
    var price as Double or Null = null;
    var quantity as Number = 1;
    //! The number the seller and buyer know the order by (orderNumber, else platformOrderId).
    var reference as String or Null = null;
    var sku as String or Null = null;
    //! The title of the listing that sold; null when no listing is linked.
    var title as String or Null = null;
    //! Unix seconds, 0 when unknown.
    var createdAt as Number = 0;
    var shipByAt as Number = 0;

    function initialize(orderId as String) {
        id = orderId;
    }
}

module OrderData {

    //! How many orders the watch keeps and lists.
    const MAX_ORDERS = 12;

    //! Rows asked per status. After a "response too large" answer the next smaller limit is tried.
    function limits() as Array<Number> {
        return [5, 2, 1] as Array<Number>;
    }

    //! An order row of GET /v1/orders, or null when it has no id (nothing to key the list by).
    function fromRow(row as Dictionary) as Order or Null {
        var id = Json.str(row, "id");
        if (id == null) {
            return null;
        }
        var order = new Order(id);
        var platform = Json.str(row, "platform");
        order.platform = platform == null ? "" : platform;
        var status = Json.str(row, "status");
        order.status = status == null ? "" : status;

        var address = Json.obj(row, "buyerAddress");
        var company = Json.obj(row, "buyerCompany");
        var buyer = company == null ? null : Json.str(company, "name");
        if (buyer == null && address != null) {
            buyer = Json.str(address, "name");
        }
        if (buyer == null) {
            buyer = Json.str(row, "buyerUsername");
        }
        order.buyer = buyer;
        if (address != null) {
            order.shipTo = Txt.joinParts([Json.str(address, "city"), Json.str(address, "state")] as Array<String or Null>, ", ");
        }

        var pending = Json.bool(row, "detailsPending");
        order.price = (pending != null && pending) ? null : Json.num(row, "salePrice");
        var quantity = Json.int(row, "quantity");
        order.quantity = (quantity == null || quantity < 1) ? 1 : quantity;

        var reference = Json.str(row, "orderNumber");
        order.reference = reference == null ? Json.str(row, "platformOrderId") : reference;
        order.sku = Json.str(row, "sku");
        order.title = Json.str(row, "itemTitle");
        order.createdAt = IsoTime.toEpoch(Json.str(row, "createdAt"));
        order.shipByAt = IsoTime.toEpoch(Json.str(row, "shipByAt"));
        return order;
    }

    //! The usable rows of a GET /v1/orders response.
    function fromResponse(body as Dictionary) as Array<Order> {
        var rows = Json.arr(body, "data");
        var orders = [] as Array<Order>;
        for (var i = 0; i < rows.size(); i++) {
            var row = rows[i];
            if (row instanceof Dictionary) {
                var order = fromRow(row);
                if (order != null) {
                    orders.add(order);
                }
            }
        }
        return orders;
    }

    //! `list` plus the orders of `incoming` it does not hold yet, newest first, at most `max`.
    function merge(list as Array<Order>, incoming as Array<Order>, max as Number) as Array<Order> {
        var merged = [] as Array<Order>;
        for (var pass = 0; pass < 2; pass++) {
            var source = pass == 0 ? list : incoming;
            for (var i = 0; i < source.size(); i++) {
                var order = source[i];
                var at = merged.size();
                var known = false;
                for (var j = 0; j < merged.size(); j++) {
                    if (merged[j].id.equals(order.id)) {
                        known = true;
                        break;
                    }
                    // Stable: an order goes after the ones of the same time.
                    if (at == merged.size() && merged[j].createdAt < order.createdAt) {
                        at = j;
                    }
                }
                if (!known) {
                    merged = insert(merged, at, order);
                }
            }
        }
        if (merged.size() > max) {
            return merged.slice(0, max) as Array<Order>;
        }
        return merged;
    }

    function insert(list as Array<Order>, at as Number, order as Order) as Array<Order> {
        var out = [] as Array<Order>;
        for (var i = 0; i < list.size(); i++) {
            if (i == at) {
                out.add(order);
            }
            out.add(list[i]);
        }
        if (at >= list.size()) {
            out.add(order);
        }
        return out;
    }

    //! What names the order in the list: the item title, else the SKU. Null when it has neither.
    function name(order as Order) as String or Null {
        return order.title != null ? order.title : order.sku;
    }
}

//! The sequence of order calls: one per to-ship status, with a smaller limit after a "too large" answer.
//! Pure state (no requests), so the retry and stop rules are unit tested.
class OrdersPlan {
    var statusIndex as Number = 0;
    var limitIndex as Number = 0;
    var succeeded as Number = 0;
    var failed as Number = 0;
    //! The first failure kind (Api.*), or Api.OK when no call failed.
    var failure as Number = 0;
    private var _statuses as Array<String>;
    private var _limits as Array<Number>;

    function initialize(statuses as Array<String>, limits as Array<Number>) {
        _statuses = statuses;
        _limits = limits;
    }

    function status() as String {
        return _statuses[statusIndex];
    }

    function limit() as Number {
        return _limits[limitIndex];
    }

    //! Records the outcome of the current call. Returns true when another call should be made.
    function advance(kind as Number) as Boolean {
        if (kind == Api.OK) {
            succeeded++;
        } else if (kind == Api.TOO_LARGE && limitIndex < _limits.size() - 1) {
            // The same status again with fewer rows; later statuses keep the smaller limit.
            limitIndex++;
            return true;
        } else {
            failed++;
            if (failure == Api.OK) {
                failure = kind;
            }
            // A missing scope fails every status the same way; no phone or a dead token ends the batch too.
            if (Api.isFatal(kind) || kind == Api.FORBIDDEN) {
                return false;
            }
        }
        statusIndex++;
        return statusIndex < _statuses.size();
    }
}

class OrdersLoader {
    private var _done as Method(orders as Array<Order>, plan as OrdersPlan) as Void;
    private var _plan as OrdersPlan;
    private var _orders as Array<Order>;

    function initialize(done as Method(orders as Array<Order>, plan as OrdersPlan) as Void) {
        _done = done;
        _plan = new OrdersPlan(TodayData.toShipStatuses(), OrderData.limits());
        _orders = [] as Array<Order>;
    }

    function start() as Void {
        request();
    }

    private function request() as Void {
        var params = { "status" => _plan.status(), "limit" => _plan.limit().toString() } as Dictionary<Object, Object>;
        Api.get("/v1/orders", params, method(:onReceive));
    }

    function onReceive(responseCode as Number, data as ResponseData) as Void {
        var kind = Api.classify(responseCode);
        if (kind == Api.OK) {
            if (data instanceof Dictionary) {
                _orders = OrderData.merge(_orders, OrderData.fromResponse(data), OrderData.MAX_ORDERS);
            } else {
                kind = Api.SERVER;
            }
        }
        // Let go of the parsed response before the next one arrives.
        data = null;
        if (_plan.advance(kind)) {
            request();
        } else {
            _done.invoke(_orders, _plan);
        }
    }
}
