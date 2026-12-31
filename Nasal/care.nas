var E = "/controls/engine/"; var C = "/systems/cylinders/"; var told = {}; var left = 0;
var say = func(text) gui.popupTip(text, 3);
var once = func(key, text) { if (contains(told, key)) return; told[key] = 1; say(text); };
var reset = func { told = {}; left = 0; turning.stop(); heating.stop(); setprop(E ~ "hand-turn", 0); setprop(E ~ "preheat", 0); };
var standing = func(what = nil) {
	if ((getprop("/velocities/groundspeed-kt") or 0) < 1 and getprop("/systems/core/wow-any")) return 1;
	say("Only while standing"); return 0;
};
var pulse = func(name, seconds) { setprop(E ~ name, 1); settimer(func setprop(E ~ name, 0), seconds); };

var turning = maketimer(0.25, func {
	left -= 0.25;
	if (getprop(C ~ "locked")) {
		left = 0; turning.stop(); setprop(E ~ "hand-turn", 0);
		say("Stops hard: liquid in a lower cylinder");
	} elsif (left <= 0) { turning.stop(); setprop(E ~ "hand-turn", 0); }
});
var turn = func(turns = 4) {
	if (!standing("Turning the propeller by hand") or left > 0) return 0;
	if (getprop("/systems/engine/running")) { say("The engine is running"); return 0; }
	if (getprop("/controls/engines/engine[0]/magnetos")) { say("Magnetos to 0 first"); return 0; }
	if ((getprop("/systems/engine/cht-degc") or 0) > 70) { say("Engine too hot"); return 0; }
	left = turns; setprop(E ~ "hand-turn", 1); turning.start(); return 1;
};
var drain = func {
	if (!standing("Draining the cylinders")) return;
	if (getprop("/systems/engine/running")) { say("Stop the engine first"); return; }
	var wet = getprop(C ~ "liquid") or 0;
	pulse("drain", 2); say(wet > 0.1 ? "Liquid drained" : "Dry");
};
var heating = maketimer(1, func {
	if ((getprop("/systems/engine/cht-degc") or 0) < 25 and !getprop("/systems/engine/running")) return;
	heating.stop(); setprop(E ~ "preheat", 0); say("Engine is warm");
});
var preheat = func {
	if (!standing("Heating the engine")) return 0;
	if (getprop("/systems/engine/running")) { say("The engine is running"); return 0; }
	if ((getprop("/systems/engine/cht-degc") or 0) >= 25) { say("Already warm"); return 0; }
	setprop(E ~ "preheat", 1); heating.start(); return 1;
};
var FILE = getprop("/sim/fg-home") ~ "/aircraft-data/PZL-104-Wilga-engine.xml";
var overnight = func {
	var n = io.stat(FILE) == nil ? nil : call(io.read_properties, [FILE], nil, nil, var err = []);
	var v = n == nil ? nil : num(n.getValue("oil-left"));
	if (v != nil) setprop(E ~ "oil-left", math.max(0, math.min(1.2, v)));
	return getprop(E ~ "oil-left");
};
setlistener("/systems/engine/running", func(n) {
	if (!n.getValue() and getprop("/systems/core/wow-any") and (getprop("/systems/engine/rpm") or 0) > 60)
	{
		setprop(E ~ "oil-left", getprop("/systems/engine/left-oil"));
		var n = io.stat(FILE) == nil ? nil : call(io.read_properties, [FILE], nil, nil, var err = []); if (n == nil) n = props.Node.new({});
		n.getNode("oil-left", 1).setValue(getprop(E ~ "oil-left")); io.write_properties(FILE, n);
	}
}, 0, 0);
var extinguish = func { if (standing("The extinguisher")) { pulse("extinguisher", 2); } };
var repair = func { if (standing("Repair")) { pulse("repair", 2); foreach (var k; keys(pts.Fail)) pts.Fail[k].setValue(0); told = {}; } };

var watch = func(path, limit, key, text) setlistener(path, func(n) { if ((n.getValue() or 0) > limit) once(key, text); }, 0, 0);
watch("/systems/engine/fire", 0.15, "fire", "Fire in the carburettor! Magnetos to 0, leave the throttle, keep the starter turning");
watch(C ~ "seized", 0.5, "seized", "The engine has seized");
watch("/systems/engine/wear", 0.5, "worn", "Metal noise from the engine: it is damaged, land and stop it");
setlistener("/systems/engine/backfire", func(n) { if ((n.getValue() or 0) > 0.5) sounds.pulse("bang", 1); }, 0, 0);
