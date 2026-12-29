import Toybox.Lang;
import Toybox.Test;

(:test)
function jsonNumReadsEveryNumberType(logger as Logger) as Boolean {
    var body = { "n" => 12, "l" => 5000000000l, "f" => 1.5f, "d" => 2.25d, "s" => "19.99", "bad" => "abc", "null" => null, "b" => true } as Dictionary;
    var ok = Check.near(logger, "Number", Json.num(body, "n"), 12.0d);
    ok = Check.near(logger, "Long", Json.num(body, "l"), 5000000000.0d) && ok;
    ok = Check.near(logger, "Float", Json.num(body, "f"), 1.5d) && ok;
    ok = Check.near(logger, "Double", Json.num(body, "d"), 2.25d) && ok;
    ok = Check.near(logger, "numeric string", Json.num(body, "s"), 19.99d) && ok;
    ok = Check.eq(logger, "text", Json.num(body, "bad"), null) && ok;
    ok = Check.eq(logger, "null", Json.num(body, "null"), null) && ok;
    ok = Check.eq(logger, "boolean", Json.num(body, "b"), null) && ok;
    ok = Check.eq(logger, "missing", Json.num(body, "nope"), null) && ok;
    return ok;
}

(:test)
function jsonIntTruncates(logger as Logger) as Boolean {
    var body = { "a" => 7, "b" => 7.9d, "c" => "3" } as Dictionary;
    var ok = Check.eq(logger, "Number", Json.int(body, "a"), 7);
    ok = Check.eq(logger, "Double", Json.int(body, "b"), 7) && ok;
    ok = Check.eq(logger, "string", Json.int(body, "c"), 3) && ok;
    ok = Check.eq(logger, "missing", Json.int(body, "d"), null) && ok;
    return ok;
}

(:test)
function jsonStrTrimsAndDropsEmpty(logger as Logger) as Boolean {
    var body = { "a" => " eBay ", "b" => "   ", "c" => 5, "d" => null } as Dictionary;
    var ok = Check.eq(logger, "trimmed", Json.str(body, "a"), "eBay");
    ok = Check.eq(logger, "blank", Json.str(body, "b"), null) && ok;
    ok = Check.eq(logger, "number", Json.str(body, "c"), null) && ok;
    ok = Check.eq(logger, "null", Json.str(body, "d"), null) && ok;
    return ok;
}

(:test)
function jsonBoolObjArr(logger as Logger) as Boolean {
    var body = { "t" => true, "o" => { "name" => "x" }, "a" => [1, 2], "s" => "true" } as Dictionary;
    var ok = Check.eq(logger, "bool", Json.bool(body, "t"), true);
    ok = Check.eq(logger, "string is not a bool", Json.bool(body, "s"), null) && ok;
    ok = Check.yes(logger, "obj", Json.obj(body, "o") != null) && ok;
    ok = Check.eq(logger, "array is not an obj", Json.obj(body, "a"), null) && ok;
    ok = Check.eq(logger, "arr size", Json.arr(body, "a").size(), 2) && ok;
    ok = Check.eq(logger, "missing arr is empty", Json.arr(body, "nope").size(), 0) && ok;
    ok = Check.eq(logger, "obj is not an arr", Json.arr(body, "o").size(), 0) && ok;
    return ok;
}
