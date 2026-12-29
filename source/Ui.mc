// Drawing and text helpers shared by the screens. Everything is sized from the screen (dc) and the device's own
// fonts, so one set of screens fits round and rectangular watches from 218 to 480 pixels.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

module Ui {

    const ACCENT = 0x22C58B;     // the green of the Crossly mark, light enough for a black screen
    const MUTED = 0xAAAAAA;

    function text(id as ResourceId) as String {
        return WatchUi.loadResource(id) as String;
    }

    function isRound() as Boolean {
        return System.getDeviceSettings().screenShape != System.SCREEN_SHAPE_RECTANGLE;
    }

    //! The sentence shown for a failed load.
    function failureText(kind as Number) as String {
        switch (kind) {
            case Api.PHONE:
                return text(Rez.Strings.ErrorPhone);
            case Api.NETWORK:
                return text(Rez.Strings.ErrorNetwork);
            case Api.FORBIDDEN:
                return text(Rez.Strings.ErrorForbidden);
            case Api.TOO_LARGE:
                return text(Rez.Strings.ErrorTooLarge);
            case Api.BUSY:
                return text(Rez.Strings.ErrorBusy);
            case Api.INSECURE:
                return text(Rez.Strings.ErrorInsecure);
            default:
                return text(Rez.Strings.ErrorServer);
        }
    }

    //! The label of a status the watch lists; any other status is shown as the api wrote it.
    function statusText(status as String) as String {
        if (status.equals("needs_fulfillment")) {
            return text(Rez.Strings.StatusNeedsFulfillment);
        }
        if (status.equals("label_purchased")) {
            return text(Rez.Strings.StatusLabelPurchased);
        }
        if (status.equals("late_shipment")) {
            return text(Rez.Strings.StatusLateShipment);
        }
        return Txt.capitalize(Txt.replaceChar(status, '_', ' '));
    }

    //! "5 min ago" for a Unix time.
    function ageText(then as Number) as String {
        var age = Fmt.age(Time.now().value(), then);
        var id = Rez.Strings.AgoNow;
        if (age[0] == Fmt.UNIT_MINUTES) {
            id = Rez.Strings.AgoMinutes;
        } else if (age[0] == Fmt.UNIT_HOURS) {
            id = Rez.Strings.AgoHours;
        } else if (age[0] == Fmt.UNIT_DAYS) {
            id = Rez.Strings.AgoDays;
        }
        return Lang.format(text(id), [age[1]]);
    }

    //! "Dec 28, 5:00 PM" for a Unix time, in the watch's time zone and clock style.
    function dateTimeText(epoch as Number) as String {
        var info = Gregorian.info(new Time.Moment(epoch), Time.FORMAT_MEDIUM);
        var clock = Fmt.clock(info.hour, info.min, System.getDeviceSettings().is24Hour);
        return Lang.format("$1$ $2$, $3$", [info.month, info.day, clock]);
    }

    function priceText(order as Order) as String {
        var price = order.price;
        if (price == null) {
            return text(Rez.Strings.OrderPricePending);
        }
        return Fmt.money(price, Prefs.currencySymbol(), true);
    }

    //! The first font of the list in which the text is at most maxWidth wide (the last one when none fits).
    function fit(dc as Dc, value as String, fonts as Array<FontDefinition>, maxWidth as Number) as FontDefinition {
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getTextWidthInPixels(value, fonts[i]) <= maxWidth) {
                return fonts[i];
            }
        }
        return fonts[fonts.size() - 1];
    }

    function clear(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
    }
}

//! A title and a wrapped paragraph in the middle of the screen: Not connected, loading and error states.
class MessagePanel {
    private var _area as WatchUi.TextArea or Null = null;
    private var _body as String = "";

    function initialize() {
    }

    function draw(dc as Dc, title as String, body as String) as Void {
        var width = dc.getWidth();
        var height = dc.getHeight();
        Ui.clear(dc);
        dc.setColor(Ui.ACCENT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(width / 2, height * 13 / 100, Graphics.FONT_SMALL, title, Graphics.TEXT_JUSTIFY_CENTER);

        var area = _area;
        if (area == null || !_body.equals(body)) {
            // A round screen is narrow at the top and bottom: the paragraph gets the middle band.
            area = new WatchUi.TextArea({
                :text => body,
                :color => Graphics.COLOR_WHITE,
                :font => [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY],
                :justification => Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER,
                :locX => WatchUi.LAYOUT_HALIGN_CENTER,
                :locY => height * 29 / 100,
                :width => width * (Ui.isRound() ? 74 : 88) / 100,
                :height => height * 54 / 100
            });
            _area = area;
            _body = body;
        }
        area.draw(dc);
    }
}
