var parseVersion = func(s) {
    if (s == nil) return nil;
    var base = split("-", s)[0];
    var parts = split(".", base);
    if (size(parts) < 3) return nil;
    var maj = num(parts[0]);
    var min = num(parts[1]);
    var pat = num(parts[2]);
    if (maj == nil or min == nil or pat == nil) return nil;
    return [maj, min, pat];
};

var isBelow2024_1_9 = func(v) {
    if (v == nil) return 0;
    if (v[0] != 2024) return v[0] < 2024;
    if (v[1] != 1)    return v[1] < 1;
    return v[2] < 9;
};

var fgVer = parseVersion(getprop("/sim/version/flightgear"));
var enableFix = isBelow2024_1_9(fgVer) ? 1 : 0;
setprop("/sim/rendering/pbr-als-fix", enableFix);

if (enableFix) {
    logprint(LOG_INFO, "pbr-als-fix: enabled for FlightGear " ~ (getprop("/sim/version/flightgear") or "unknown"));
} else {
    logprint(LOG_INFO, "pbr-als-fix: disabled (FlightGear >= 2024.1.9)");
}
