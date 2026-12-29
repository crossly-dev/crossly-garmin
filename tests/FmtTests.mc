import Toybox.Lang;
import Toybox.Test;

(:test)
function fmtGroupsThousands(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "1 digit", Fmt.group("7"), "7");
    ok = Check.eq(logger, "3 digits", Fmt.group("999"), "999") && ok;
    ok = Check.eq(logger, "4 digits", Fmt.group("1000"), "1,000") && ok;
    ok = Check.eq(logger, "7 digits", Fmt.group("1234567"), "1,234,567") && ok;
    return ok;
}

(:test)
function fmtMoneyWithCents(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "plain", Fmt.money(64.0d, "$", true), "$64.00");
    ok = Check.eq(logger, "thousands", Fmt.money(1234.5d, "$", true), "$1,234.50") && ok;
    ok = Check.eq(logger, "19.99 stays 19.99", Fmt.money(19.99d, "$", true), "$19.99") && ok;
    ok = Check.eq(logger, "rounds half up", Fmt.money(0.005d, "$", true), "$0.01") && ok;
    ok = Check.eq(logger, "rounds down", Fmt.money(2.004d, "$", true), "$2.00") && ok;
    ok = Check.eq(logger, "zero", Fmt.money(0.0d, "$", true), "$0.00") && ok;
    ok = Check.eq(logger, "negative", Fmt.money(-12.3d, "$", true), "-$12.30") && ok;
    ok = Check.eq(logger, "tiny negative is zero", Fmt.money(-0.001d, "$", true), "$0.00") && ok;
    ok = Check.eq(logger, "other symbol", Fmt.money(8.5d, "EUR ", true), "EUR 8.50") && ok;
    return ok;
}

(:test)
function fmtMoneyWithoutCents(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "rounds up", Fmt.money(12345.5d, "$", false), "$12,346");
    ok = Check.eq(logger, "rounds down", Fmt.money(12345.49d, "$", false), "$12,345") && ok;
    return ok;
}

(:test)
function fmtRevenueDropsCentsFromTenThousand(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "below", Fmt.revenue(9999.99d, "$"), "$9,999.99");
    ok = Check.eq(logger, "at", Fmt.revenue(10000.0d, "$"), "$10,000") && ok;
    ok = Check.eq(logger, "large", Fmt.revenue(1250000.4d, "$"), "$1,250,000") && ok;
    ok = Check.eq(logger, "negative", Fmt.revenue(-25.0d, "$"), "-$25.00") && ok;
    return ok;
}

(:test)
function fmtCountShowsUnknownForNull(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "null", Fmt.count(null, "--"), "--");
    ok = Check.eq(logger, "zero", Fmt.count(0, "--"), "0") && ok;
    ok = Check.eq(logger, "grouped", Fmt.count(1200, "--"), "1,200") && ok;
    return ok;
}

(:test)
function fmtPlatformNames(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "ebay", Fmt.platformName("ebay"), "eBay");
    ok = Check.eq(logger, "tiktok", Fmt.platformName("tiktok_shop"), "TikTok Shop") && ok;
    ok = Check.eq(logger, "unknown id reads sensibly", Fmt.platformName("new_market_place"), "New market place") && ok;
    return ok;
}

(:test)
function fmtAgeUnits(logger as Logger) as Boolean {
    var now = 1798477509;
    var ok = Check.eq(logger, "seconds ago", Fmt.age(now, now - 30)[0], Fmt.UNIT_NOW);
    ok = Check.eq(logger, "future", Fmt.age(now, now + 500)[0], Fmt.UNIT_NOW) && ok;
    ok = Check.eq(logger, "minutes unit", Fmt.age(now, now - 300)[0], Fmt.UNIT_MINUTES) && ok;
    ok = Check.eq(logger, "minutes", Fmt.age(now, now - 300)[1], 5) && ok;
    ok = Check.eq(logger, "hours unit", Fmt.age(now, now - 7300)[0], Fmt.UNIT_HOURS) && ok;
    ok = Check.eq(logger, "hours", Fmt.age(now, now - 7300)[1], 2) && ok;
    ok = Check.eq(logger, "days unit", Fmt.age(now, now - 3 * 86400 - 5)[0], Fmt.UNIT_DAYS) && ok;
    ok = Check.eq(logger, "days", Fmt.age(now, now - 3 * 86400 - 5)[1], 3) && ok;
    return ok;
}

(:test)
function fmtClock(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "24 hour", Fmt.clock(17, 5, true), "17:05");
    ok = Check.eq(logger, "24 hour midnight", Fmt.clock(0, 0, true), "00:00") && ok;
    ok = Check.eq(logger, "pm", Fmt.clock(17, 5, false), "5:05 PM") && ok;
    ok = Check.eq(logger, "noon", Fmt.clock(12, 0, false), "12:00 PM") && ok;
    ok = Check.eq(logger, "midnight", Fmt.clock(0, 30, false), "12:30 AM") && ok;
    return ok;
}

(:test)
function isoTimeReadsInstants(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "epoch", IsoTime.toEpoch("1970-01-01T00:00:00Z"), 0);
    ok = Check.eq(logger, "2000", IsoTime.toEpoch("2000-01-01T00:00:00Z"), 946684800) && ok;
    ok = Check.eq(logger, "with milliseconds", IsoTime.toEpoch("2026-12-28T17:05:09.123Z"), 1798477509) && ok;
    ok = Check.eq(logger, "leap day", IsoTime.toEpoch("2024-02-29T00:00:00Z"), 1709164800) && ok;
    ok = Check.eq(logger, "no zone letter", IsoTime.toEpoch("2000-01-01T00:00:00"), 946684800) && ok;
    return ok;
}

(:test)
function isoTimeAppliesOffsets(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "ahead of UTC", IsoTime.toEpoch("2026-12-28T17:05:09+02:00"), 1798470309);
    ok = Check.eq(logger, "behind UTC", IsoTime.toEpoch("2026-03-01T08:30:00-05:00"), 1772371800) && ok;
    return ok;
}

(:test)
function isoTimeRejectsGarbage(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "null", IsoTime.toEpoch(null), 0);
    ok = Check.eq(logger, "empty", IsoTime.toEpoch(""), 0) && ok;
    ok = Check.eq(logger, "date only", IsoTime.toEpoch("2026-12-28"), 0) && ok;
    ok = Check.eq(logger, "words", IsoTime.toEpoch("yesterday at five o'clock"), 0) && ok;
    ok = Check.eq(logger, "month 13", IsoTime.toEpoch("2026-13-28T17:05:09Z"), 0) && ok;
    ok = Check.eq(logger, "letters in the year", IsoTime.toEpoch("20x6-12-28T17:05:09Z"), 0) && ok;
    return ok;
}
