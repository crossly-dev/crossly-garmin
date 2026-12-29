// The glance: the last loaded Today numbers in the watch's glance list. It reads the cache only (the app and the
// background refresh fill it), so it costs no request and fits the small glance memory.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

(:glance)
class TodayGlanceView extends WatchUi.GlanceView {

    function initialize() {
        GlanceView.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        var title = WatchUi.loadResource(Rez.Strings.GlanceTitle) as String;
        var line = WatchUi.loadResource(Rez.Strings.GlanceOpen) as String;
        var token = Prefs.token();
        if (!Demo.enabled() && (token.length() == 0 || Cache.isRejected(token))) {
            line = WatchUi.loadResource(Rez.Strings.GlanceNotConnected) as String;
        } else {
            var today = Demo.enabled() ? Demo.today() : Cache.today(token);
            if (today != null) {
                var unknown = WatchUi.loadResource(Rez.Strings.GlanceUnknown) as String;
                var revenue = today.get("r");
                var toShip = today.get("s");
                var unread = today.get("u");
                if (revenue instanceof Double) {
                    title = title + "  " + Fmt.revenue(revenue, Prefs.currencySymbol());
                }
                line = Lang.format(WatchUi.loadResource(Rez.Strings.GlanceCounts) as String, [
                    Fmt.count(toShip instanceof Number ? toShip : null, unknown),
                    Fmt.count(unread instanceof Number ? unread : null, unknown)
                ]);
            }
        }

        var height = dc.getHeight();
        var font = Graphics.FONT_TINY;
        if (dc.getFontHeight(font) * 2 > height) {
            font = Graphics.FONT_XTINY;
        }
        var lineHeight = dc.getFontHeight(font);
        var top = (height - 2 * lineHeight) / 2;
        dc.setColor(0x01BC89, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, top, font, title, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, top + lineHeight, font, line, Graphics.TEXT_JUSTIFY_LEFT);
    }
}
