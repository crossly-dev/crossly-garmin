// Demo build only (monkey.demo.jungle): made-up numbers and orders instead of the network, so the screens can be
// looked at and photographed in the simulator without a Crossly account. Never ship a demo build.
import Toybox.Lang;
import Toybox.Time;

(:demo, :glance)
module Demo {

    function enabled() as Boolean {
        return true;
    }

    function today() as Dictionary {
        return { "r" => 4812.35d, "s" => 7, "u" => 3 } as Dictionary;
    }

}

(:demo)
module DemoOrders {

    function order(id as String, title as String or Null, sku as String, platform as String, price as Double or Null,
            buyer as String, shipTo as String, status as String, minutesAgo as Number) as Order {
        var now = Time.now().value();
        var item = new Order(id);
        item.title = title;
        item.sku = sku;
        item.platform = platform;
        item.price = price;
        item.buyer = buyer;
        item.shipTo = shipTo;
        item.status = status;
        item.reference = "114-" + id + "-7731";
        item.createdAt = now - minutesAgo * 60;
        item.shipByAt = now + 2 * 86400;
        return item;
    }

    function all() as Array<Order> {
        return [
            order("5021", "Vintage Levi's 501 jeans, 32x30", "LV-501-3230", "ebay", 64.0d, "Maya Torres", "Austin, TX", "needs_fulfillment", 42),
            order("5020", "Nike Air Max 90, size 10", "NK-AM90-10", "poshmark", 118.5d, "jordan_k", "Denver, CO", "label_purchased", 190),
            order("5019", "Pyrex mixing bowl set", "PX-BOWL-4", "etsy", 39.99d, "Sam Lee", "Portland, OR", "needs_fulfillment", 600),
            order("5018", null, "CD-1994-OASIS", "discogs", null, "vinylhead", "Chicago, IL", "late_shipment", 4400)
        ] as Array<Order>;
    }
}
