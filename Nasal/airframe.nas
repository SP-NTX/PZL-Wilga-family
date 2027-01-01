var DIR = getprop("/sim/aircraft-dir") ~ "/Airframes";
var LOOK = "/sim/model/wilga/";
var KG_PER_L = 140 / 195;
var LBS = 2.20462262;
var DLG = "/sim/gui/dialogs/airframe/";
var list = [];
var problem = "";

var scan = func {
	list = [];
	var files = directory(DIR);
	if (files == nil) return;
	foreach (var f; files) {
		if (size(f) < 5 or substr(f, size(f) - 4) != ".xml") continue;
		var key = substr(f, 0, size(f) - 4);
		var n = call(io.read_properties, [DIR ~ "/" ~ f], nil, nil, var err = []);
		if (size(err) or n == nil) { print("Wilga: cannot read the airframe file " ~ f); continue; }
		var ok = 1;
		foreach (var k; ["empty-kg", "empty-kgm", "max-kg", "fuel-limit-l"]) if ((n.getValue(k) or 0) <= 0) { print("Wilga: airframe file " ~ f ~ " has no " ~ k); ok = 0; }
		if (ok) append(list, [key, n.getValue("name") or key, n.getValue("sort") or 999, n]);
	}
	list = sort(list, func(a, b) a[2] == b[2] ? cmp(a[1], b[1]) : a[2] - b[2]);
};
var find = func(key) { foreach (var e; list) if (e[0] == key) return e; return nil; };

var masses = func {
	var e = find(pts.Airframe.key.getValue());
	if (e == nil) return;
	pts.Airframe.name.setValue(e[1]);
	pts.Acconfig.variant.setValue(e[1]);
	pts.Airframe.emptyKg.setValue(e[3].getValue("empty-kg"));
	pts.Airframe.emptyKgm.setValue(e[3].getValue("empty-kgm"));
	pts.Airframe.maxKg.setValue(e[3].getValue("max-kg"));
	pts.Airframe.fuelLimitL.setValue(e[3].getValue("fuel-limit-l"));
	foreach (var k; keys(pts.Fitted)) pts.Fitted[k].setValue(e[3].getValue("equipment/" ~ k) ? 1 : 0);
	if (pts.King.getValue()) { foreach (var k; ["ky-195b", "kr-85"]) pts.Fitted[k].setValue(1); foreach (var k; ["rs-6102", "arl-1601", "r-860"]) pts.Fitted[k].setValue(0); }
	setprop(DLG ~ "airframe", e[1]);
};
var fuel = func(l) {
	l = math.max(0, math.min(l, pts.Airframe.fuelLimitL.getValue()));
	foreach (var i; [0, 1]) setprop("/consumables/fuel/tank[" ~ i ~ "]/level-lbs", l * KG_PER_L * LBS / 2);
};
var load = func {
	foreach (var k; keys(pts.Load)) pts.Load[k].setValue(0);
	pts.Load.frontLeft.setValue(77.5);
	pts.Load.oil.setValue(12);
	fuel(pts.Airframe.fuelLimitL.getValue());
};
var reset = func { masses(); load(); };

var select = func(key) {
	var e = find(key);
	if (e == nil) { print("Wilga: no airframe " ~ key); return 0; }
	if (!pts.Core.wow.getValue() or (getprop("/velocities/groundspeed-kt") or 0) > 1) { gui.popupTip("Only while standing"); return 0; }
	pts.Airframe.key.setValue(key);
	setprop(LOOK ~ "variant", e[3].getValue("look") or "standard");
	reset();
	return 1;
};

var dialog = nil;
var chosen = func { var t = getprop(DLG ~ "airframe"); foreach (var e; list) if (e[1] == t) { if (!select(e[0])) masses(); return; } };
var window = func {
	dialog = gui.Dialog.new(DLG ~ "dialog", getprop("/sim/aircraft-dir") ~ "/gui/dialogs/airframe.xml", "airframe");
	foreach (var g; dialog.prop.getChildren("group")) foreach (var c; g.getChildren("combo"))
		if (c.getValue("name") == "airframe") { c.removeChildren("value"); forindex (var i; list) c.getNode("value[" ~ i ~ "]", 1).setValue(list[i][1]); }
	fgcommand("dialog-new", dialog.prop);
};

scan();
if (!size(list)) problem = "no usable file in Airframes/";
else {
	if (find(pts.Airframe.key.getValue()) == nil) { print("Wilga: no airframe " ~ pts.Airframe.key.getValue() ~ ", taking " ~ list[0][0]); pts.Airframe.key.setValue(list[0][0]); }
	if ((getprop(LOOK ~ "variant") or "") == "") setprop(LOOK ~ "variant", find(pts.Airframe.key.getValue())[3].getValue("look") or "standard");
}

setlistener(pts.King, func masses(), 0, 0);

var follow = func(path, node, value = nil) setlistener(LOOK ~ path, func(n) node.setValue(value == nil ? (n.getValue() ? 1 : 0) : n.getValue() == value), 1, 0);
follow("options/dual-controls", pts.Equipment.dualControls);
follow("options/silencers", pts.Equipment.silencers);
follow("options/skis-fixed", pts.Equipment.skisFixed);
follow("options/skis-retractable", pts.Equipment.skisRetractable);
follow("panel/gyro", pts.Equipment.gb1, "gb1");
follow("panel/nav", pts.Equipment.ark9, "ark9");
