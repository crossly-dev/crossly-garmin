// The Orders list and the Order detail. Both are system menus (Menu2): they scroll with the buttons, the touch
// screen or the crown, and already fit every screen shape. While the list loads, or when it failed, a plain view
// with a message stands in for it.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

module Screens {

    //! Opens the orders: the list when it is loaded and fresh, else the loading view that turns into the list.
    function openOrders(model as Model) as Void {
        if (!model.ordersFresh()) {
            model.refreshOrders();
        }
        if (model.ordersState == State.READY) {
            WatchUi.pushView(ordersMenu(model), new OrdersMenuDelegate(model), WatchUi.SLIDE_UP);
        } else {
            WatchUi.pushView(new OrdersLoadingView(model), new OrdersLoadingDelegate(model), WatchUi.SLIDE_UP);
        }
    }

    //! The Refresh row: loads again, in place.
    function reloadOrders(model as Model) as Void {
        model.refreshOrders();
        if (model.ordersState == State.READY) {
            WatchUi.switchToView(ordersMenu(model), new OrdersMenuDelegate(model), WatchUi.SLIDE_IMMEDIATE);
        } else {
            WatchUi.switchToView(new OrdersLoadingView(model), new OrdersLoadingDelegate(model), WatchUi.SLIDE_IMMEDIATE);
        }
    }

    function showOrdersMenu(model as Model) as Void {
        WatchUi.switchToView(ordersMenu(model), new OrdersMenuDelegate(model), WatchUi.SLIDE_IMMEDIATE);
    }

    function orderLabel(order as Order) as String {
        var name = OrderData.name(order);
        if (name != null) {
            return name;
        }
        var reference = order.reference;
        if (reference != null) {
            return Lang.format(Ui.text(Rez.Strings.OrderUntitled), [reference]);
        }
        return Ui.text(Rez.Strings.OrderTitle);
    }

    //! "$64.00 eBay, Maya Torres".
    function orderSummary(order as Order) as String {
        var line = Ui.priceText(order);
        if (order.platform.length() > 0) {
            line += " " + Fmt.platformName(order.platform);
        }
        var buyer = order.buyer;
        if (buyer != null) {
            line += ", " + buyer;
        }
        return line;
    }

    function ordersMenu(model as Model) as WatchUi.Menu2 {
        var menu = new WatchUi.Menu2({ :title => Ui.text(Rez.Strings.OrdersTitle) });
        var orders = model.orders;
        for (var i = 0; i < orders.size(); i++) {
            menu.addItem(new WatchUi.MenuItem(orderLabel(orders[i]), orderSummary(orders[i]), i, null));
        }
        if (orders.size() == 0) {
            menu.addItem(new WatchUi.MenuItem(Ui.text(Rez.Strings.OrdersEmpty), null, :none, null));
        }
        if (model.ordersPartial) {
            menu.addItem(new WatchUi.MenuItem(Ui.text(Rez.Strings.OrdersPartial), Ui.failureText(model.ordersFailure), :none, null));
        }
        menu.addItem(new WatchUi.MenuItem(Ui.text(Rez.Strings.Refresh), null, :refresh, null));
        return menu;
    }

    function addFact(menu as WatchUi.Menu2, value as String or Null, label as ResourceId) as Void {
        if (value != null && value.length() > 0) {
            // The value is the large line (it scrolls when long); what it is goes underneath.
            menu.addItem(new WatchUi.MenuItem(value, Ui.text(label), :none, null));
        }
    }

    //! The order's facts, all from the loaded list: opening it costs no request.
    function openDetail(order as Order) as Void {
        var menu = new WatchUi.Menu2({ :title => Ui.text(Rez.Strings.OrderTitle) });
        addFact(menu, OrderData.name(order), Rez.Strings.DetailItem);
        addFact(menu, Ui.priceText(order), Rez.Strings.DetailPrice);
        if (order.platform.length() > 0) {
            addFact(menu, Fmt.platformName(order.platform), Rez.Strings.DetailMarketplace);
        }
        addFact(menu, order.buyer, Rez.Strings.DetailBuyer);
        addFact(menu, order.shipTo, Rez.Strings.DetailShipTo);
        if (order.quantity > 1) {
            addFact(menu, order.quantity.toString(), Rez.Strings.DetailQuantity);
        }
        addFact(menu, order.reference, Rez.Strings.DetailOrderNumber);
        if (order.status.length() > 0) {
            addFact(menu, Ui.statusText(order.status), Rez.Strings.DetailStatus);
        }
        if (order.createdAt > 0) {
            addFact(menu, Ui.ageText(order.createdAt), Rez.Strings.DetailSold);
        }
        if (order.shipByAt > 0) {
            addFact(menu, Ui.dateTimeText(order.shipByAt), Rez.Strings.DetailShipBy);
        }
        WatchUi.pushView(menu, new DetailMenuDelegate(), WatchUi.SLIDE_LEFT);
    }
}

class OrdersMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _model as Model;

    function initialize(model as Model) {
        Menu2InputDelegate.initialize();
        _model = model;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id instanceof Number) {
            var orders = _model.orders;
            if (id >= 0 && id < orders.size()) {
                Screens.openDetail(orders[id]);
            }
        } else if (id instanceof Symbol && id == :refresh) {
            Screens.reloadOrders(_model);
        }
    }
}

//! Read only: selecting a fact does nothing, Back returns to the list.
class DetailMenuDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
    }
}

class OrdersLoadingView extends WatchUi.View {
    private var _model as Model;
    private var _panel as MessagePanel;
    private var _visible as Boolean = false;

    function initialize(model as Model) {
        View.initialize();
        _model = model;
        _panel = new MessagePanel();
    }

    function onShow() as Void {
        _visible = true;
        _model.setOrdersListener(method(:onOrdersChanged));
    }

    function onHide() as Void {
        _visible = false;
        _model.setOrdersListener(null);
    }

    //! The load finished. When the seller already went back, the list simply waits in the model for the next visit.
    function onOrdersChanged() as Void {
        if (!_visible) {
            return;
        }
        if (_model.ordersState == State.READY) {
            Screens.showOrdersMenu(_model);
        } else {
            WatchUi.requestUpdate();
        }
    }

    function onUpdate(dc as Dc) as Void {
        var title = Ui.text(Rez.Strings.OrdersTitle);
        if (_model.connection() != State.CONNECTED) {
            _panel.draw(dc, Ui.text(Rez.Strings.NotConnectedTitle), Ui.text(Rez.Strings.RejectedBody));
        } else if (_model.ordersState == State.FAILED) {
            _panel.draw(dc, title, Ui.failureText(_model.ordersFailure) + "\n" + Ui.text(Rez.Strings.RetryHint));
        } else {
            _panel.draw(dc, title, Ui.text(Rez.Strings.Loading));
        }
    }
}

class OrdersLoadingDelegate extends WatchUi.BehaviorDelegate {
    private var _model as Model;

    function initialize(model as Model) {
        BehaviorDelegate.initialize();
        _model = model;
    }

    //! Select or a tap after a failure: try again.
    function onSelect() as Boolean {
        if (_model.ordersState == State.FAILED) {
            _model.refreshOrders();
            WatchUi.requestUpdate();
        }
        return true;
    }
}
