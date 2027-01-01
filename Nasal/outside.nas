var G = "/controls/ground/"; var W = "/systems/water/"; var told = {};
var once = func(key, text) { if (contains(told, key)) return; told[key] = 1; care.say(text); };
var pulse = func(name, seconds) { setprop(G ~ name, 1); settimer(func setprop(G ~ name, 0), seconds); };
var put = func(name, yes) { if ((getprop(G ~ name) or 0) != yes) { setprop(G ~ name, yes); sounds.pulse(name == "chocks" or name == "ropes" ? "wood" : "cloth", 1); } };
var KIND = {"chocks": ["chock-left", "chock-right"], "ropes": ["rope-left", "rope-right", "rope-tail"], "clamps": ["clamp-left", "clamp-right", "clamp-elevator", "clamp-rudder"]};
foreach (var kind; keys(KIND)) (func(kind) { setlistener(G ~ kind, func(n) { var v = n.getValue() or 0; if (v == 0 or v == 1) foreach (var k; KIND[kind]) if ((getprop(G ~ k) or 0) != v) setprop(G ~ k, v); }, 1, 0); })(kind);
var piece = func(kind, name) {
	if (!care.standing()) return;
	var v = !getprop(G ~ name); setprop(G ~ name, v); sounds.pulse(kind == "clamps" ? "cloth" : "wood", 1); var s = 0; foreach (var k; KIND[kind]) s += getprop(G ~ k) ? 1 : 0; setprop(G ~ kind, s / size(KIND[kind]));
};
var hand = func(axis, clamps) {
	if (!care.standing() or !stopped()) return;
	foreach (var k; clamps) if (getprop(G ~ k)) { sounds.pulse("cloth", 1); return; }
	if (getprop("/systems/damage/controls")) return;
	var p = "/controls/flight/" ~ axis; var auto = getprop("/controls/flight/auto-coordination"); setprop("/controls/flight/auto-coordination", 0); sounds.pulse("lever", 1);
	interpolate(p, 1, 0.8, 1, 0.3, -1, 1.6, -1, 0.3, 0, 0.8); settimer(func setprop("/controls/flight/auto-coordination", auto or 0), 4);
};
var toggle = func(name) {
	if (!care.standing()) return;
	var v = !getprop(G ~ name); put(name, v);
};
var stopped = func { if (!getprop("/systems/engine/running")) return 1; care.say("Engine is running"); return 0; };

var jarTimer = maketimer(12, func foreach (var k; ["left", "right", "filter"]) setprop("/systems/outside/jar-" ~ k, 0)); jarTimer.singleShot = 1;
var drainFuel = func(name, tank) {
	if (!care.standing() or !stopped()) return;
	var n = W ~ (name == "filter" ? "filter-l" : name ~ "-l"); var before = getprop(n) or 0;
	pulse("drain-" ~ name, 2); sounds.pulse("lever", 1);
	if (tank != nil) { var l = "/consumables/fuel/tank[" ~ tank ~ "]/level-lbs"; setprop(l, math.max(0, getprop(l) - 0.25 * 0.7179 * 2.20462)); }
	foreach (var k; ["left", "right", "filter"]) setprop("/systems/outside/jar-" ~ k, k == name); setprop("/systems/outside/jar-water", math.max(0, math.min(1, before / 0.25))); jarTimer.restart(12);
	if (!spots.gear) care.say(before > 0.004 ? sprintf("%d ml of water", math.min(0.25, before) * 1000) : "Clean");
};
var fill = func(tank, l20 = 20) {
	if (!care.standing() or !stopped()) return;
	if (getprop("/controls/engines/engine[0]/magnetos") or getprop("/controls/electric/battery-switch")) { care.say("Battery and magnetos off first"); return; }
	var l = "/consumables/fuel/tank[" ~ tank ~ "]/level-lbs"; var top = (getprop("/systems/airframe/fuel-limit-l") or 195) / 2 * 0.7179 * 2.20462; var now = getprop(l);
	if (l20 > 0 and now >= top - 0.1) return;
	setprop(l, math.max(0, math.min(top, now + l20 * 0.7179 * 2.20462))); if (l20 > 0) pulse("refuelled", 1);
};
var leg = func(i, what) {
	if (!care.standing()) return;
	var name = ["leg-left", "leg-right", "leg-tail"][i];
	if (getprop("/systems/damage/" ~ name)) return;
	var c = (getprop("/fdm/jsbsim/gear/unit[" ~ i ~ "]/compression-ft") or 0) * 304.8;
	care.say(sprintf("%s: %d mm down", what, c));
};
var OIL = 0.89;
var oilLitres = func { return (getprop("/systems/engine/oil-kg") or 0) / OIL; };
var oilPut = func(name, v, t) interpolate(G ~ "oil-" ~ name, v, t);
var oilPart = func(name, t) {
	if (!care.standing() or !stopped()) return;
	var out = (getprop(G ~ "oil-" ~ name) or 0) < 0.5; if (name == "stick" and out) setprop(G ~ "oil-wet-l", math.min(16, oilLitres()));
	oilPut(name, out, t); sounds.pulse("lever", 1);
};
var oilHatch = func {
	if (!care.standing() or !stopped()) return;
	if ((getprop(G ~ "oil-hatch") or 0) < 0.5) { oilPut("hatch", 1, 0.8); sounds.pulse("lever", 1); } else oilShut();
};
var oilShut = func {
	if (!getprop(G ~ "oil-hatch")) return;
	var wait = 0; foreach (var k; ["stick", "cap"]) if (getprop(G ~ "oil-" ~ k)) { oilPut(k, 0, 0.6); wait = 0.7; }
	settimer(func { oilPut("hatch", 0, 0.6); settimer(func sounds.pulse("door", 1), 0.6); }, wait);
};
var oilPour = func {
	if (!care.standing() or !stopped() or (getprop(G ~ "oil-cap") or 0) < 0.9) return;
	var more = math.min(1, 16 - oilLitres()); if (more < 0.05) return;
	setprop("/controls/load/oil-kg", getprop("/controls/load/oil-kg") + more * OIL); sounds.pulse("pour", 1);
};
var acts = {
	chocks: func toggle("chocks"),
	ropes: func toggle("ropes"),
	clamps: func toggle("clamps"),
	chockLeft: func piece("chocks", "chock-left"), chockRight: func piece("chocks", "chock-right"),
	ropeLeft: func piece("ropes", "rope-left"), ropeRight: func piece("ropes", "rope-right"), ropeTail: func piece("ropes", "rope-tail"),
	clampLeft: func piece("clamps", "clamp-left"), clampRight: func piece("clamps", "clamp-right"), clampElevator: func piece("clamps", "clamp-elevator"), clampRudder: func piece("clamps", "clamp-rudder"),
	moveAileron: func hand("aileron", ["clamp-left", "clamp-right"]), moveElevator: func hand("elevator", ["clamp-elevator"]), moveRudder: func hand("rudder", ["clamp-rudder"]),
	pitotCover: func toggle("pitot-cover"),
	canvas: func { if (stopped()) toggle("canvas"); },
	drainLeft: func drainFuel("left", 0), drainRight: func drainFuel("right", 1), drainFilter: func drainFuel("filter", nil),
	drainAir: func { if (!care.standing()) return; var ice = getprop(W ~ "air-frozen"); if (ice) { care.say("Frozen: warm the engine first"); return; } var l = getprop(W ~ "air-l") or 0; pulse("drain-air", 2); sounds.pulse("lever", 1); care.say(l > 0.003 ? sprintf("%d ml of water", l * 1000) : "Dry"); },
	fuelLeft: func(l = 20) fill(0, l), fuelRight: func(l = 20) fill(1, l),
	oilHatch: func oilHatch(), oilStick: func oilPart("stick", 0.9), oilCap: func oilPart("cap", 1.2), oilPour: func oilPour(),
	oil: func { if (!care.standing() or !stopped()) return; var kg = getprop("/systems/engine/oil-kg"); if (kg < 11.5) { setprop("/controls/load/oil-kg", getprop("/controls/load/oil-kg") + 12 - kg); care.say(sprintf("Oil: %.1f kg, filled to 12", kg)); } else care.say(sprintf("Oil: %.1f kg", kg)); },
	turn: func care.turn(4), plugs: func care.drain(), heater: func care.preheat(),
	legLeft: func leg(0, "Left leg"), legRight: func leg(1, "Right leg"), legTail: func leg(2, "Tail wheel"),
	battery: func { if (!care.standing()) return; var v = !getprop("/controls/electric/external"); setprop("/controls/electric/external", v); sounds.pulse("lever", 1); if (!spots.gear) care.say(v ? "Ground battery on" : "Ground battery off"); },
	sweep: func { if (!care.standing() or !stopped()) return; pulse("sweep", 2); sounds.pulse("cloth", 1); },
	doorLeft: func acconfig.door("p"), doorRight: func acconfig.door("s"),
	wayLeft: func walker("p"), wayRight: func walker("s"), wipe: func wipe(),
};
var HINT = {chockLeft: "Chocks", chockRight: "Chocks", ropeLeft: "Tie-down", ropeRight: "Tie-down", ropeTail: "Tie-down", clampLeft: "Clamp", clampRight: "Clamp", clampElevator: "Clamp", clampRudder: "Clamp", pitotCover: "Pitot cover",
	drainLeft: "Drain, left tank", drainRight: "Drain, right tank", drainFilter: "Drain, fuel filter", drainAir: "Drain, air bottles", oil: "Oil", oilStick: "Dipstick", oilCap: "Oil cap", oilPour: "Add oil", plugs: "Lower plugs", heater: "Heater", battery: "Ground battery"};
var litres = func(i) int((getprop("/consumables/fuel/tank[" ~ i ~ "]/level-lbs") or 0) / 0.7179 / 2.20462 + 0.5);
var hint = func(k) k == "fuelLeft" ? sprintf("Left tank, %d l", litres(0)) : k == "fuelRight" ? sprintf("Right tank, %d l", litres(1)) : HINT[k];
var use = func(id) { foreach (var s; spots.list) if (s[0] == id) { acts[s[1]](); return 1; } return 0; };

var secure = func {
	if (!spots.gear) return 0;
	if (!care.standing() or !stopped()) return 0;
	foreach (var k; ["chocks", "ropes", "clamps", "pitot-cover", "canvas"]) put(k, 1); save(); return 1;
};
var ready = func(quiet = 0) {
	oilShut();
	foreach (var k; ["ropes", "clamps", "pitot-cover", "canvas"]) put(k, 0);
	foreach (var k; ["drain-left", "drain-right", "drain-filter", "drain-air", "sweep"]) pulse(k, 3);
};
var repair = func { if (!care.standing() and !getprop("/systems/damage/any")) return; setprop("/controls/flight/flaps", 0); pulse("repair", 2); told = {}; care.repair(); };

var save = func {
	var n = io.stat(care.FILE) == nil ? nil : call(io.read_properties, [care.FILE], nil, nil, var err = []); if (n == nil) n = props.Node.new({"oil-left": getprop("/controls/engine/oil-left")});
	foreach (var k; [["water-left", W ~ "left-l"], ["water-right", W ~ "right-l"], ["air-water", W ~ "air-l"], ["secured", G ~ "ropes"]]) n.getNode(k[0], 1).setValue(getprop(k[1]) or 0);
	io.write_properties(care.FILE, n);
};
var watchTimer = maketimer(0.5, func look());
var morningTimer = maketimer(3, func morning()); morningTimer.singleShot = 1;
var reset = func {
	told = {}; watchTimer.stop(); morningTimer.stop();
	foreach (var k; ["ropes", "clamps", "pitot-cover", "canvas", "drain-left", "drain-right", "drain-filter", "drain-air", "sweep", "wipe", "repair", "frosted", "refuelled", "water-left-l", "water-right-l", "air-water-l"]) setprop(G ~ k, 0);
	foreach (var k; ["oil-hatch", "oil-stick", "oil-cap", "oil-wet-l"]) setprop(G ~ k, 0);
	setprop(G ~ "chocks", spots.gear); watchTimer.start(); morningTimer.start();
};
var morning = func {
	if (!getprop("/systems/core/wow-any") or getprop("/systems/engine/running") or getprop("/systems/acconfig/panel-state") != "cold-dark") return;
	var n = io.stat(care.FILE) == nil ? nil : call(io.read_properties, [care.FILE], nil, nil, var err = []); var old = func(k) n == nil ? 0 : num(n.getValue(k)) or 0;
	var t = getprop("/environment/temperature-degc"); if (t == nil) t = 15; var damp = (getprop("/environment/relative-humidity") or 50) / 100;
	foreach (var x; [["water-left-l", "water-left", 0], ["water-right-l", "water-right", 1]]) {
		var full = (getprop("/consumables/fuel/tank[" ~ x[2] ~ "]/level-lbs") or 0) / (97.5 * 0.7179 * 2.20462);
		setprop(G ~ x[0], math.min(1.5, old(x[1]) + 0.13 * damp * math.max(0, 1 - full) + 0.05 * (getprop("/environment/rain-norm") or 0)));
	}
	setprop(G ~ "air-water-l", old("air-water"));
	if (spots.gear and old("secured") > 0.9) foreach (var k; ["ropes", "clamps", "pitot-cover", "canvas"]) setprop(G ~ k, 1);
	if (t < -1) pulse("frosted", 2);
};
setlistener("/systems/engine/running", func(n) { if (n.getValue()) oilShut(); if (!n.getValue() and getprop("/systems/core/wow-any") and (getprop("/systems/engine/rpm") or 0) > 60) settimer(save, 1); }, 0, 0);

var SHARE = {"overcast": 1, "broken": 0.7, "scattered": 0.35, "few": 0.15};
var clouds = func {
	var h = getprop("/position/altitude-ft") or 0; var most = 0;
	foreach (var l; props.globals.getNode("/environment/clouds", 1).getChildren("layer")) {
		var c = l.getValue("coverage"); var base = l.getValue("elevation-ft"); var thick = l.getValue("thickness-ft");
		if (c != nil and base != nil and contains(SHARE, c) and h > base and h < base + math.max(800, thick or 0)) most = math.max(most, SHARE[c]);
	}
	return most;
};
var look = func {
	setprop("/systems/outside/in-cloud", clouds());
	var rolls = (getprop("/systems/engine/rpm") or 0) > 1500 and (getprop("/velocities/groundspeed-kt") or 0) < 1 and getprop("/systems/core/wow-any");
	if (rolls and getprop(G ~ "chocks")) once("chocks", "The chocks are on");
	if (rolls and getprop(G ~ "ropes")) once("ropes", "Still tied down");
	if (getprop(G ~ "clamps") and abs(getprop("/controls/flight/elevator") or 0) > 0.5) once("clamps", "The clamps are on");
	if (getprop(W ~ "air-frozen") and getprop("/controls/start/button")) once("frozen", "Air system frozen");
	if ((getprop("/systems/ice/wing-mm") or 0) > 0.8) once("ice", "Ice on the wing");
	walkerLook();
};

var broke = func(name, text, sound = "crunch") setlistener("/systems/damage/" ~ name, func(n) { if ((n.getValue() or 0) > 0.5) { sounds.pulse(sound, 1); once(name, text); } }, 0, 0);
broke("leg-left", "Left leg broken"); broke("leg-right", "Right leg broken"); broke("leg-tail", "Tail wheel broken");
broke("propeller", "Propeller strike"); broke("flaps", "Flaps torn off"); broke("controls", "Controls damaged"); broke("wing", "Wing broken", "crash"); broke("crashed", "Crash", "crash");
setlistener("/systems/damage/strain", func(n) { if ((n.getValue() or 0) > 0.02) once("strain", "Wing bent"); }, 0, 0);

var near = ""; var lastStep = 0;
var place = func {
	var R = 6378138.12 * math.pi / 180; var la = getprop("/position/latitude-deg"); var a = (getprop("/orientation/heading-deg") or 0) * math.pi / 180;
	var n = (getprop("/sim/walker/latitude-deg") - la) * R; var e = (getprop("/sim/walker/longitude-deg") - getprop("/position/longitude-deg")) * R * math.cos(la * math.pi / 180);
	return [-(n * math.cos(a) + e * math.sin(a)), -n * math.sin(a) + e * math.cos(a)];
};
var nearest = func {
	var p = place(); var best = nil; var d = 1.5;
	foreach (var s; spots.list) { var q = math.sqrt((p[0] - s[3]) * (p[0] - s[3]) + (p[1] - s[4]) * (p[1] - s[4])); if (q < d) { d = q; best = s; } }
	return best;
};
var walkerLook = func {
	if (!getprop("/sim/walker/outside")) { near = ""; return; }
	var now = getprop("/sim/time/elapsed-sec") or 0;
	if (getprop("/sim/walker/walking-momentum") and !getprop("/sim/walker/airborne") and now - lastStep > 0.45) { lastStep = now; sounds.pulse("step", 1); }
	var s = getprop("/systems/core/wow-any") ? nearest() : nil; var id = s == nil ? "" : s[0];
	if (id != near) { near = id; setprop("/systems/outside/near", id); }
};
var walker = func(side = nil) {
	if (getprop("/sim/walker/outside") and getprop("/sim/current-view/view-number") == 0) { }
	elsif (getprop("/sim/walker/outside")) {
		var p = place(); if (side == nil and getprop("/systems/core/wow-any") and (math.abs(p[1]) > 2.6 or p[0] < 0.8 or p[0] > 5)) { care.say("Go to a door"); return; }
	} elsif (!getprop("/systems/core/wow-any")) care.say("Key j opens the parachute");
	elsif ((getprop("/velocities/groundspeed-kt") or 0) > 1) { care.say("Only while standing"); return; }
	else { if (side == nil and !getprop("/sim/model/wilga/door-p")) acconfig.door("p"); setprop("/sim/model/map/default_exit/y-offset-m", side == "s" ? 1.5 : -1.5); }
	if (!getprop("/sim/walker/outside")) setprop("/sim/current-view/view-number", 0);
	setprop("/sim/walker/key-triggers/outside-toggle", !getprop("/sim/walker/key-triggers/outside-toggle"));
	if (getprop("/sim/walker/outside") and getprop("/systems/core/wow-any")) foreach (var k; ["lat", "lon", "z-mps"]) setprop("/sim/walker/starting-trajectory-" ~ k, 0);
};
var wipe = func { sounds.pulse("cloth"); pulse("wipe", 0.6); };
var key = func {
	if (!getprop("/sim/walker/outside")) { wipe(); return; }
	var s = nearest(); if (s == nil) care.say("Nothing here"); else use(s[0]);
};
