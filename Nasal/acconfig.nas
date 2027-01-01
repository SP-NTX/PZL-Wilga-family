var setError = func(reason) {
	var old = pts.Acconfig.errorReason.getValue();
	pts.Acconfig.errorReason.setValue(old == "" ? reason : old ~ "; " ~ reason);
	pts.Acconfig.errorActive.setBoolValue(1);
};

var coldDark = func {
	pts.Acconfig.autoconfigRunning.setBoolValue(1);
	core.systemsInit();
	pts.Acconfig.panelState.setValue("cold-dark");
	pts.Acconfig.autoconfigRunning.setBoolValue(0);
};

var step = 0; var need = 3; var strokes = 0; var waited = 0;
var gauges = func(v) foreach (var k; ["gyro-compass", "horizon", "turn-indicator", "radio", "stall-warner", "oil-pressure", "fuel-pressure", "temperatures"]) setprop("/sim/model/wilga/overhead/" ~ k, v);
var finish = func(text, state) {
	timer.stop(); step = 0;
	pts.Start.button.setValue(0); pts.Fuel.primer.setValue(0);
	pts.Acconfig.panelState.setValue(state);
	pts.Acconfig.autoconfigRunning.setBoolValue(0);
	if (text != "") gui.popupTip(text);
};
var warm = func { pts.Engine.oilGathered.setValue(0); pts.Engine.warmUntil.setValue((getprop("/fdm/jsbsim/simulation/sim-time-sec") or 0) + 4); };
var tick = func {
	waited += 0.25;
	if (step == 1 and (getprop("/systems/engine/outside-degc") or 15) < 5 and care.preheat()) { step = 0.5; waited = 0; }
	elsif (step == 0.5) { if (!getprop("/controls/engine/preheat") or waited > 120) step = 1; }
	elsif (step == 1) {
		pts.Electric.battery.setValue(1); pts.Fuel.cock.setValue(2); pts.Engine.mixture.setValue(1); pts.Engine.propeller.setValue(1); pts.Engine.magnetos.setValue(0); pts.Engine.throttle.setValue(0.36);
		var n = getprop("/fdm/jsbsim/systems/fuel/strokes-needed"); if (n == nil) n = 3; need = n <= 0 ? 0 : math.min(5, math.max(2, math.ceil(n)));
		if (getprop("/systems/cylinders/locked")) care.drain();
		strokes = 0; waited = 0; step = (getprop("/systems/cylinders/liquid") or 0) > 0.1 and care.turn(4) ? 1.5 : 2;
	} elsif (step == 1.5) {
		if (waited > 4.5) step = 2;
	} elsif (step == 2) {
		if (need == 0) { step = 3; return; }
		var out = pts.Fuel.primer.getValue() > 0.5;
		pts.Fuel.primer.setValue(out ? 0 : 1);
		if (out) strokes += 1;
		if (strokes >= need) step = 3;
	} elsif (step == 3) {
		pts.Start.airValve.setValue(1); pts.Electric.generator.setValue(1); pts.Start.circuit.setValue(1); gauges(1);
		step = 4;
	} elsif (step == 4) { pts.Start.button.setValue(1); waited = 0; step = 5; }
	elsif (step == 5) {
		if (waited >= 1) pts.Engine.magnetos.setValue(3);
		if (waited > 1.5 and pts.Engine.running.getValue() and pts.Engine.rpm.getValue() > 600) { warm(); waited = 0; step = 6; }
		elsif (waited > 10) { pts.Engine.magnetos.setValue(0); finish("No start", "cold-dark"); }
	} elsif (step == 6) {
		if (!pts.Engine.running.getValue()) finish("No start", "cold-dark");
		elsif (waited >= 4.5) finish("", "ready");
	}
};
var timer = maketimer(0.25, tick);
var autostart = func {
	if (pts.Engine.running.getValue() or step) return;
	pts.Acconfig.autoconfigRunning.setBoolValue(1);
	pts.Acconfig.panelState.setValue("starting");
	outside.ready(1); setprop("/controls/ground/chocks", 0); waited = 0; step = 1; timer.start();
};
var shutdown = func {
	if (step) finish("", "cold-dark");
	foreach (var n; [pts.Engine.magnetos, pts.Fuel.cock, pts.Start.airValve, pts.Start.circuit, pts.Electric.generator]) n.setValue(0);
	gauges(0); pts.Electric.battery.setValue(0);
	pts.Engine.throttle.setValue(1); settimer(func pts.Engine.throttle.setValue(0), 4);
	pts.Acconfig.panelState.setValue("cold-dark");
};
var flying = func {
	foreach (var x; [[pts.Electric.battery, 1], [pts.Electric.generator, 1], [pts.Fuel.cock, 2], [pts.Engine.magnetos, 3], [pts.Engine.throttle, 0.6], [pts.Engine.propeller, 0.7], [pts.Start.circuit, 1], [pts.Start.airValve, 1], [pts.Gear.brakeParking, 0]]) x[0].setValue(x[1]);
	gauges(1); setprop("/controls/ground/chocks", 0);
	warm();
	foreach (var n; pts.Gyros) n.setValue(1);
	setprop("/fdm/jsbsim/propulsion/set-running", 0);
	pts.Acconfig.panelState.setValue("ready");
};
var begin = func {
	step = 0; timer.stop();
	coldDark();
	if (!pts.Core.wow.getValue() and (getprop("/position/altitude-agl-ft") or 0) > 60) flying();
};

var door = func(side) {
	var n = props.globals.getNode("/sim/model/wilga/door-" ~ side);
	if (n.getValue() < 0.5 and (getprop("/velocities/groundspeed-kt") or 0) > 15) { gui.popupTip("Too fast to open a door"); return; }
	var up = n.getValue() < 0.5; interpolate(n, up, 1); settimer(func sounds.pulse("lever", 1), up ? 0.97 : 0);
};

controls.startEngine = func(v = 1) pts.Start.button.setValue(v ? 1 : 0);

var start = func {
	if (size(pts.missing)) {
		foreach (var m; pts.missing) print("Wilga: ERROR property not declared: " ~ m);
		if (pts.Acconfig.errorReason != nil and pts.Acconfig.errorActive != nil) setError("undeclared properties: " ~ size(pts.missing));
		return;
	}
	if (airframe.problem != "") setError(airframe.problem);
	begin();
	settimer(func { sounds.ready = 1; }, 3, 1);
	airframe.window();
	print("Wilga: ready, cold and dark, " ~ pts.Airframe.name.getValue());
};
