var initDone = 0;

var systemsInit = func {
	pts.Gear.brakeParking.setValue(1);
	foreach (var n; [pts.Gear.brakeLeft, pts.Gear.brakeRight, pts.Fcs.flaps, pts.Fcs.elevatorTrim, pts.Engine.throttle]) n.setValue(0);
	foreach (var n; [pts.Engine.mixture, pts.Engine.propeller, pts.Electric.charge]) n.setValue(n == pts.Electric.charge ? 0.95 : 1);
	foreach (var n; [pts.Engine.magnetos, pts.Engine.carbHeat, pts.Start.button, pts.Start.airValve, pts.Start.circuit, pts.Start.handValve, pts.Fuel.cock, pts.Fuel.primer, pts.Electric.battery, pts.Electric.generator]) n.setValue(0);
	foreach (var n; [pts.Engine.shutters, pts.Engine.oilShutter]) n.setValue(0.5);
	pts.Start.bottle.setValue(42);
	pts.Engine.warmUntil.setValue(0); pts.Engine.oilGathered.setValue(care.overnight());
	foreach (var n; pts.Gyros) n.setValue(0);
	care.reset(); outside.reset();
	foreach (var k; keys(pts.Fail)) pts.Fail[k].setValue(0);
	foreach (var n; pts.Switches) n.setValue(0);
	airframe.reset();
	pts.Core.initCount.setValue(pts.Core.initCount.getValue() + 1);
};

setlistener("/sim/signals/fdm-initialized", func(n) {
	if (!n.getBoolValue() or initDone) return;
	initDone = 1;
	senses.start();
	acconfig.start();
});
setlistener("/sim/signals/reinit", func(n) {
	if (!n.getBoolValue() and initDone) acconfig.begin();
});
