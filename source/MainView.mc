// The first screen: Today (revenue of the last 30 days, orders to ship, unread messages), or Not connected, or a
// loading or error message.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class MainView extends WatchUi.View {
    private var _model as Model;
    private var _panel as MessagePanel;

    function initialize(model as Model) {
        View.initialize();
        _model = model;
        _panel = new MessagePanel();
    }

    function onShow() as Void {
        _model.refreshTodayIfStale();
    }

    function onUpdate(dc as Dc) as Void {
        var connection = _model.connection();
        if (connection == State.NO_TOKEN) {
            _panel.draw(dc, Ui.text(Rez.Strings.NotConnectedTitle), Ui.text(Rez.Strings.NotConnectedBody));
        } else if (connection == State.REJECTED) {
            _panel.draw(dc, Ui.text(Rez.Strings.NotConnectedTitle), Ui.text(Rez.Strings.RejectedBody));
        } else if (_model.hasToday) {
            drawToday(dc);
        } else if (_model.todayState == State.FAILED) {
            _panel.draw(dc, Ui.text(Rez.Strings.AppName), Ui.failureText(_model.todayFailure) + "\n" + Ui.text(Rez.Strings.RetryHint));
        } else {
            _panel.draw(dc, Ui.text(Rez.Strings.AppName), Ui.text(Rez.Strings.Loading));
        }
    }

    private function drawToday(dc as Dc) as Void {
        var width = dc.getWidth();
        var height = dc.getHeight();
        var centerX = width / 2;
        var unknown = Ui.text(Rez.Strings.ValueUnknown);

        var revenue = _model.revenue;
        var revenueText = revenue == null ? unknown : Fmt.revenue(revenue, Prefs.currencySymbol());
        var revenueFont = Ui.fit(dc, revenueText, [Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL], width * 78 / 100);
        var labelFont = Graphics.FONT_XTINY;
        var countFont = Graphics.FONT_MEDIUM;

        var labelHeight = dc.getFontHeight(labelFont);
        var revenueHeight = dc.getFontHeight(revenueFont);
        var countHeight = dc.getFontHeight(countFont);
        var gap = height / 36;
        var total = labelHeight + revenueHeight + labelHeight + gap + countHeight + labelHeight;
        var y = (height - total) / 2;

        Ui.clear(dc);

        // The header doubles as the status line: a failed or running refresh never hides numbers already shown.
        var header = Ui.text(Rez.Strings.TodayTitle);
        if (_model.todayState == State.LOADING) {
            header = Ui.text(Rez.Strings.Updating);
        } else if (_model.todayState == State.FAILED) {
            header = Ui.text(Rez.Strings.NotUpdated);
        }
        dc.setColor(Ui.ACCENT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, y, labelFont, header, Graphics.TEXT_JUSTIFY_CENTER);
        y += labelHeight;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, y, revenueFont, revenueText, Graphics.TEXT_JUSTIFY_CENTER);
        y += revenueHeight;

        dc.setColor(Ui.MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, y, labelFont, Ui.text(Rez.Strings.TodayRevenueLabel), Graphics.TEXT_JUSTIFY_CENTER);
        y += labelHeight + gap;

        var leftX = width * 30 / 100;
        var rightX = width * 70 / 100;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(leftX, y, countFont, Fmt.count(_model.toShip, unknown), Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(rightX, y, countFont, Fmt.count(_model.unread, unknown), Graphics.TEXT_JUSTIFY_CENTER);
        y += countHeight;

        dc.setColor(Ui.MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(leftX, y, labelFont, Ui.text(Rez.Strings.TodayToShipLabel), Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(rightX, y, labelFont, Ui.text(Rez.Strings.TodayUnreadLabel), Graphics.TEXT_JUSTIFY_CENTER);

        // A small chevron at the bottom: the orders are one step down (Select, tap or swipe up).
        var size = width / 28;
        var chevronY = height - height / 14 - size;
        dc.setPenWidth(width >= 320 ? 3 : 2);
        dc.setColor(Ui.ACCENT, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(centerX - size, chevronY, centerX, chevronY + size);
        dc.drawLine(centerX, chevronY + size, centerX + size, chevronY);
        dc.setPenWidth(1);
    }
}

class MainDelegate extends WatchUi.BehaviorDelegate {
    private var _model as Model;

    function initialize(model as Model) {
        BehaviorDelegate.initialize();
        _model = model;
    }

    //! Select or a tap: the orders when connected, another try after a failure.
    function onSelect() as Boolean {
        forward();
        return true;
    }

    //! Swipe up or the Down button.
    function onNextPage() as Boolean {
        forward();
        return true;
    }

    //! Swipe down (pull to refresh) or the Up button.
    function onPreviousPage() as Boolean {
        _model.refreshToday();
        return true;
    }

    function onMenu() as Boolean {
        _model.refreshToday();
        return true;
    }

    private function forward() as Void {
        if (_model.connection() != State.CONNECTED) {
            // Nothing to open yet. Redraw in case the token was just pasted on the phone.
            WatchUi.requestUpdate();
        } else if (!_model.hasToday && _model.todayState == State.FAILED) {
            _model.refreshToday();
        } else {
            Screens.openOrders(_model);
        }
    }
}
