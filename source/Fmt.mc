// Display helpers shared by the screens and the glance: money, counts, marketplace names, ages. Pure functions.
import Toybox.Lang;

(:glance)
module Fmt {

    const UNIT_NOW = 0;
    const UNIT_MINUTES = 1;
    const UNIT_HOURS = 2;
    const UNIT_DAYS = 3;

    //! "1234567" -> "1,234,567".
    function group(digits as String) as String {
        var length = digits.length();
        var out = "";
        for (var i = 0; i < length; i++) {
            out += Txt.slice(digits, i, i + 1);
            var left = length - i - 1;
            if (left > 0 && left % 3 == 0) {
                out += ",";
            }
        }
        return out;
    }

    //! "$1,234.50", or "$1,235" without cents. Rounds half up.
    function money(amount as Double, symbol as String, withCents as Boolean) as String {
        var negative = amount < 0.0d;
        var value = negative ? -amount : amount;
        var whole = 0l;
        var cents = 0;
        if (withCents) {
            var totalCents = (value * 100.0d + 0.5d).toLong();
            whole = totalCents / 100l;
            cents = (totalCents % 100l).toNumber();
        } else {
            whole = (value + 0.5d).toLong();
        }
        var text = symbol + group(whole.toString());
        if (withCents) {
            text += "." + cents.format("%02d");
        }
        if (negative && (whole > 0l || cents > 0)) {
            text = "-" + text;
        }
        return text;
    }

    //! Revenue for a small screen: cents below 10,000, whole units from there up.
    function revenue(amount as Double, symbol as String) as String {
        var magnitude = amount < 0.0d ? -amount : amount;
        return money(amount, symbol, magnitude < 10000.0d);
    }

    function count(value as Number or Null, unknown as String) as String {
        return value == null ? unknown : group(value.toString());
    }

    //! Display names of the marketplaces a seller is likely to see. An id that is not here is shown as written,
    //! with underscores as spaces and a capital first letter, so a new platform still reads sensibly.
    function platformName(id as String) as String {
        var names = {
            "ebay" => "eBay",
            "etsy" => "Etsy",
            "shopify" => "Shopify",
            "woocommerce" => "WooCommerce",
            "stockx" => "StockX",
            "tiktok_shop" => "TikTok Shop",
            "instagram_shop" => "Instagram Shop",
            "reverb" => "Reverb",
            "bonanza" => "Bonanza",
            "bigcommerce" => "BigCommerce",
            "wix" => "Wix Stores",
            "discogs" => "Discogs",
            "tcgplayer" => "TCGplayer",
            "square" => "Square",
            "squarespace" => "Squarespace",
            "amazon" => "Amazon",
            "walmart" => "Walmart",
            "poshmark" => "Poshmark",
            "mercari" => "Mercari",
            "facebook" => "Facebook",
            "depop" => "Depop",
            "grailed" => "Grailed",
            "vinted" => "Vinted",
            "whatnot" => "Whatnot",
            "vestiaire" => "Vestiaire",
            "offerup" => "OfferUp",
            "curtsy" => "Curtsy",
            "crossly" => "Crossly"
        } as Dictionary<String, String>;
        var name = names.get(id);
        if (name != null) {
            return name;
        }
        return Txt.capitalize(Txt.replaceChar(id, '_', ' '));
    }

    //! How long ago `then` was, as [unit, amount] (UNIT_*). A time in the future counts as now.
    function age(now as Number, then as Number) as Array<Number> {
        var seconds = now - then;
        if (seconds < 60) {
            return [UNIT_NOW, 0] as Array<Number>;
        }
        if (seconds < 3600) {
            return [UNIT_MINUTES, seconds / 60] as Array<Number>;
        }
        if (seconds < 86400) {
            return [UNIT_HOURS, seconds / 3600] as Array<Number>;
        }
        return [UNIT_DAYS, seconds / 86400] as Array<Number>;
    }

    //! "5:07 PM" or "17:07".
    function clock(hour as Number, minute as Number, is24Hour as Boolean) as String {
        if (is24Hour) {
            return hour.format("%02d") + ":" + minute.format("%02d");
        }
        var displayHour = hour % 12;
        if (displayHour == 0) {
            displayHour = 12;
        }
        return displayHour.format("%d") + ":" + minute.format("%02d") + (hour < 12 ? " AM" : " PM");
    }
}
