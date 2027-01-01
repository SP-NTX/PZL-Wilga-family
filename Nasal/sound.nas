var ready = 0;
var pulse = func(name, everywhere = 0) {
	if (!ready or (!everywhere and !getprop("/sim/current-view/internal"))) return;
	var p = "/systems/sound/event-" ~ name;
	setprop(p, 0); setprop(p, 1);
	settimer(func setprop(p, 0), 0.12, 1);
};
var watch = func(path, name) { setlistener(path, func pulse(name), 0, 0); };
foreach (var k; ["gyro-compass", "horizon", "turn-indicator", "radio", "adf", "wiper", "stall-warner", "oil-pressure", "fuel-pressure", "temperatures", "cabin-light", "ceiling-lamp", "panel-light", "voltmeter-press"]) watch("/sim/model/wilga/overhead/" ~ k, "click");
foreach (var k; ["/controls/clock/stopwatch", "/systems/tow/attached", "/controls/electric/battery-switch", "/controls/electric/engine/generator", "/controls/start/switch", "/controls/start/button", "/controls/engines/engine[0]/magnetos", "/controls/lighting/beacon", "/controls/lighting/nav-lights", "/controls/lighting/landing-lights", "/controls/anti-ice/pitot-heat"]) watch(k, "click");
foreach (var k; ["/controls/fuel/cock", "/controls/start/air-valve", "/controls/flight/flaps", "/controls/gear/brake-parking"]) watch(k, "lever");
foreach (var k; keys(pts.Radio)) if (k != "adf-card-deg") watch("/controls/radio/" ~ k, "click");
setlistener("/controls/fuel/primer", func(n) { if (n.getValue() < 0.5) pulse("primer"); }, 0, 0);
foreach (var s; ["p", "s"]) (func(s) { var was = 0; setlistener("/sim/model/wilga/door-" ~ s, func(n) { var v = n.getValue(); if (v == 0 and was > 0) pulse("door", 1); was = v; }, 0, 0); })(s);
(func {
	var up = 0; var last = 0;
	foreach (var i; [0, 1]) setlistener("/gear/gear[" ~ i ~ "]/wow", func(n) {
		var now = getprop("/sim/time/elapsed-sec");
		if (!n.getBoolValue()) { up = now; return; }
		var quiet = now - last; last = now;
		if (now - up < 0.4 or quiet < 1.5 or (getprop("/velocities/groundspeed-kt") or 0) < 15) return;
		var sink = getprop("/fdm/jsbsim/systems/damage/sink-late") or 0;
		setprop("/systems/sound/touch-level", math.max(0.06, math.min(1, 0.05 + 0.32 * sink)));
		pulse("touch", 1);
	}, 0, 0);
})();
setlistener("/systems/engine/running", func(n) { if (n.getValue() < 0.5 and (getprop("/systems/engine/cht-degc") or 0) > 110) settimer(func pulse("cooling", 1), 9, 1); }, 0, 0);
