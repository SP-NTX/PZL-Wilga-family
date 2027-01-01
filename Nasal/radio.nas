var COM = "/instrumentation/comm/frequencies/";
var ADF = "/instrumentation/adf/";
var MODES = ["off", "adf", "ant", "bfo"];
var busy = 0;
var val = func(k) pts.Radio[k].getValue() or 0;
var near = func(a, b, d) a != nil and math.abs(a - b) < d;
var mhz = func(c) val("com-" ~ c ~ "-mhz") + 0.025 * val("com-" ~ c ~ "-step");
var khz = func 100 * val("adf-hundreds") + 10 * val("adf-tens") + val("adf-ones");

var send = func {
	if (busy) return;
	busy = 1;
	foreach (var c; ["a", "b"]) {
		var step = math.round(val("com-" ~ c ~ "-step"));
		pts.RadioShown["com-" ~ c].setValue(mhz(c));
		pts.RadioShown["com-" ~ c ~ "-tenth"].setValue(int(step / 4));
		pts.RadioShown["com-" ~ c ~ "-quarter"].setValue(step - 4 * int(step / 4));
	}
	pts.RadioShown["adf"].setValue(khz());
	if (pts.King.getValue()) {
		var b = val("com-b") > 0.5;
		setprop(COM ~ "selected-mhz", mhz(b ? "b" : "a"));
		setprop(COM ~ "standby-mhz", mhz(b ? "a" : "b"));
		setprop(ADF ~ "frequencies/selected-khz", khz());
		setprop(ADF ~ "mode", MODES[math.max(0, math.min(3, int(val("adf-mode") + 0.5)))]);
		setprop(ADF ~ "ident-audible", 1);
	}
	busy = 0;
};
var set_com = func(c, f) {
	if (f == nil or f < 117.99 or f > 136 or near(f, mhz(c), 0.006)) return;
	var n = math.min(719, math.max(0, int((f - 118) / 0.025 + 0.5)));
	pts.Radio["com-" ~ c ~ "-mhz"].setValue(118 + int(n / 40));
	pts.Radio["com-" ~ c ~ "-step"].setValue(n - 40 * int(n / 40));
};
var set_adf = func(f) {
	if (f == nil or f < 200 or f >= 1800 or near(f, khz(), 0.5)) return;
	var n = int(f + 0.5);
	pts.Radio["adf-hundreds"].setValue(int(n / 100));
	pts.Radio["adf-tens"].setValue(int((n - 100 * int(n / 100)) / 10));
	pts.Radio["adf-ones"].setValue(n - 10 * int(n / 10));
};
var take = func {
	if (busy or !pts.King.getValue()) return;
	busy = 1;
	var b = val("com-b") > 0.5;
	set_com(b ? "b" : "a", getprop(COM ~ "selected-mhz"));
	set_com(b ? "a" : "b", getprop(COM ~ "standby-mhz"));
	set_adf(getprop(ADF ~ "frequencies/selected-khz"));
	busy = 0;
	send();
};
var fitted = func {
	if (pts.King.getValue()) return take();
	setprop(ADF ~ "mode", "adf");
};
foreach (var v; [["/instrumentation/comm/volume", 0.7], [ADF ~ "volume-norm", 0.5]]) if ((getprop(v[0]) or 0) == 0) setprop(v[0], v[1]);
fitted(); send();
foreach (var k; keys(pts.Radio)) if (k != "adf-card-deg") setlistener(pts.Radio[k], send, 0, 0);
foreach (var p; [COM ~ "selected-mhz", COM ~ "standby-mhz", ADF ~ "frequencies/selected-khz"]) setlistener(p, take, 0, 0);
setlistener(pts.King, fitted, 0, 0);
