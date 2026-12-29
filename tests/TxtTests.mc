import Toybox.Lang;
import Toybox.Test;

(:test)
function txtTrimRemovesOuterWhiteSpace(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "spaces", Txt.trim("  abc  "), "abc");
    ok = Check.eq(logger, "line breaks", Txt.trim("\n\tabc\r\n"), "abc") && ok;
    ok = Check.eq(logger, "inner space kept", Txt.trim(" a b "), "a b") && ok;
    ok = Check.eq(logger, "only spaces", Txt.trim("   "), "") && ok;
    ok = Check.eq(logger, "empty", Txt.trim(""), "") && ok;
    return ok;
}

(:test)
function txtStartsWith(logger as Logger) as Boolean {
    var ok = Check.yes(logger, "prefix", Txt.startsWith("https://crossly.net", "https://"));
    ok = Check.yes(logger, "not a prefix", !Txt.startsWith("xhttps://", "https://")) && ok;
    ok = Check.yes(logger, "longer prefix", !Txt.startsWith("ht", "https://")) && ok;
    return ok;
}

(:test)
function txtCleanTokenKeepsOnlyTheToken(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "plain", Txt.cleanToken("crossly_pat_abc123"), "crossly_pat_abc123");
    ok = Check.eq(logger, "spaces around", Txt.cleanToken("  crossly_pat_abc123 \n"), "crossly_pat_abc123") && ok;
    ok = Check.eq(logger, "Bearer prefix", Txt.cleanToken("Bearer crossly_pat_abc123"), "crossly_pat_abc123") && ok;
    ok = Check.eq(logger, "bearer lower case", Txt.cleanToken("bearer  crossly_pat_abc123"), "crossly_pat_abc123") && ok;
    ok = Check.eq(logger, "line break inside", Txt.cleanToken("crossly_pat_abc\n123"), "crossly_pat_abc123") && ok;
    ok = Check.eq(logger, "empty", Txt.cleanToken("   "), "") && ok;
    return ok;
}

(:test)
function txtCleanApiBase(logger as Logger) as Boolean {
    var fallback = "https://crossly.net/api";
    var ok = Check.eq(logger, "empty uses the default", Txt.cleanApiBase("", fallback), fallback);
    ok = Check.eq(logger, "spaces use the default", Txt.cleanApiBase("  ", fallback), fallback) && ok;
    ok = Check.eq(logger, "trailing slashes", Txt.cleanApiBase("https://staging.crossly.net/api//", fallback), "https://staging.crossly.net/api") && ok;
    ok = Check.eq(logger, "no scheme gets https", Txt.cleanApiBase("staging.crossly.net/api", fallback), "https://staging.crossly.net/api") && ok;
    ok = Check.eq(logger, "http is kept for the api to refuse", Txt.cleanApiBase("http://localhost:3001/api", fallback), "http://localhost:3001/api") && ok;
    return ok;
}

(:test)
function txtCapitalizeAndReplace(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "capitalize", Txt.capitalize("new shop"), "New shop");
    ok = Check.eq(logger, "capitalize empty", Txt.capitalize(""), "") && ok;
    ok = Check.eq(logger, "replace", Txt.replaceChar("tiktok_shop_uk", '_', ' '), "tiktok shop uk") && ok;
    return ok;
}

(:test)
function txtJoinPartsSkipsEmptyParts(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "both", Txt.joinParts(["Austin", "TX"] as Array<String or Null>, ", "), "Austin, TX");
    ok = Check.eq(logger, "one null", Txt.joinParts([null, "TX"] as Array<String or Null>, ", "), "TX") && ok;
    ok = Check.eq(logger, "one empty", Txt.joinParts(["Austin", ""] as Array<String or Null>, ", "), "Austin") && ok;
    ok = Check.eq(logger, "none", Txt.joinParts([null, null] as Array<String or Null>, ", "), null) && ok;
    return ok;
}
