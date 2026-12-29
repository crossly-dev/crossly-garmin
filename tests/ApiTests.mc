import Toybox.Lang;
import Toybox.Test;

(:test)
function apiClassifyHttpStatuses(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "200", Api.classify(200), Api.OK);
    ok = Check.eq(logger, "204", Api.classify(204), Api.OK) && ok;
    ok = Check.eq(logger, "401", Api.classify(401), Api.UNAUTHORIZED) && ok;
    ok = Check.eq(logger, "403", Api.classify(403), Api.FORBIDDEN) && ok;
    ok = Check.eq(logger, "429", Api.classify(429), Api.BUSY) && ok;
    ok = Check.eq(logger, "400", Api.classify(400), Api.SERVER) && ok;
    ok = Check.eq(logger, "404", Api.classify(404), Api.SERVER) && ok;
    ok = Check.eq(logger, "500", Api.classify(500), Api.SERVER) && ok;
    ok = Check.eq(logger, "503", Api.classify(503), Api.SERVER) && ok;
    ok = Check.eq(logger, "302", Api.classify(302), Api.SERVER) && ok;
    return ok;
}

(:test)
function apiClassifyPhoneErrors(logger as Logger) as Boolean {
    var codes = [-1, -2, -5, -103, -104] as Array<Number>;
    var ok = true;
    for (var i = 0; i < codes.size(); i++) {
        ok = Check.eq(logger, codes[i].toString(), Api.classify(codes[i]), Api.PHONE) && ok;
    }
    return ok;
}

(:test)
function apiClassifyNetworkErrors(logger as Logger) as Boolean {
    var codes = [-3, -4, -300, -1003, -1004] as Array<Number>;
    var ok = true;
    for (var i = 0; i < codes.size(); i++) {
        ok = Check.eq(logger, codes[i].toString(), Api.classify(codes[i]), Api.NETWORK) && ok;
    }
    return ok;
}

(:test)
function apiClassifyTooLargeAndOutOfMemory(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "-402 response too large", Api.classify(-402), Api.TOO_LARGE);
    ok = Check.eq(logger, "-403 out of memory", Api.classify(-403), Api.TOO_LARGE) && ok;
    return ok;
}

(:test)
function apiClassifyOtherGarminErrors(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "-101 queue full", Api.classify(-101), Api.BUSY);
    ok = Check.eq(logger, "-1001 https required", Api.classify(-1001), Api.INSECURE) && ok;
    var server = [0, -102, -200, -201, -202, -400, -401, -1000, -1002, -1005, -1006, -1007, -9999] as Array<Number>;
    for (var i = 0; i < server.size(); i++) {
        ok = Check.eq(logger, server[i].toString(), Api.classify(server[i]), Api.SERVER) && ok;
    }
    return ok;
}

//! Every code the Communications module documents maps to a failure, never to OK.
(:test)
function apiClassifyNeverTreatsAnErrorAsOk(logger as Logger) as Boolean {
    var codes = [0, -1, -2, -3, -4, -5, -101, -102, -103, -104, -200, -201, -202, -300, -400, -401, -402, -403,
        -1000, -1001, -1002, -1003, -1004, -1005, -1006, -1007, 100, 199, 300, 400, 401, 403, 404, 429, 500] as Array<Number>;
    var ok = true;
    for (var i = 0; i < codes.size(); i++) {
        var kind = Api.classify(codes[i]);
        ok = Check.yes(logger, codes[i].toString() + " is a failure", kind != Api.OK && kind >= Api.UNAUTHORIZED && kind <= Api.SERVER) && ok;
    }
    return ok;
}

(:test)
function apiFatalKindsEndABatch(logger as Logger) as Boolean {
    var ok = Check.yes(logger, "401", Api.isFatal(Api.UNAUTHORIZED));
    ok = Check.yes(logger, "no phone", Api.isFatal(Api.PHONE)) && ok;
    ok = Check.yes(logger, "not https", Api.isFatal(Api.INSECURE)) && ok;
    ok = Check.yes(logger, "403 is per call", !Api.isFatal(Api.FORBIDDEN)) && ok;
    ok = Check.yes(logger, "server error is per call", !Api.isFatal(Api.SERVER)) && ok;
    ok = Check.yes(logger, "too large is per call", !Api.isFatal(Api.TOO_LARGE)) && ok;
    return ok;
}
