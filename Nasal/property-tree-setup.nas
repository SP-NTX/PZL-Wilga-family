var missing = [];
var node = func(path) {
	var n = props.globals.getNode(path);
	if (n == nil) append(missing, path);
	return n;
};

var Acconfig = {
	panelState: node("/systems/acconfig/panel-state"),
	autoconfigRunning: node("/systems/acconfig/autoconfig-running"),
	errorActive: node("/systems/acconfig/error-active"),
	errorReason: node("/systems/acconfig/error-reason"),
	variant: node("/systems/acconfig/variant"),
};
var Core = {
	initCount: node("/systems/core/init-count"),
	wow: node("/systems/core/wow-any"),
};
var Gear = {
	brakeParking: node("/controls/gear/brake-parking"),
	brakeLeft: node("/controls/gear/brake-left"),
	brakeRight: node("/controls/gear/brake-right"),
};
var Fcs = {
	flaps: node("/controls/flight/flaps"),
	elevatorTrim: node("/controls/flight/elevator-trim"),
};
var Engine = {
	throttle: node("/controls/engines/engine[0]/throttle"),
	mixture: node("/controls/engines/engine[0]/mixture"),
	propeller: node("/controls/engines/engine[0]/propeller-pitch"),
	magnetos: node("/controls/engines/engine[0]/magnetos"),
	carbHeat: node("/controls/engine/carb-heat"),
	shutters: node("/controls/engine/cowl-shutters"),
	oilShutter: node("/controls/engine/oil-shutter"),
	handTurn: node("/controls/engine/hand-turn"),
	oilGathered: node("/controls/engine/oil-gathered"),
	warmUntil: node("/controls/engine/warm-until"),
	running: node("/systems/engine/running"),
	rpm: node("/systems/engine/rpm"),
};
var Senses = {
	eye: node("/controls/senses/eye"),
	x: node("/systems/senses/eye-x-mm"),
	y: node("/systems/senses/eye-y-mm"),
	z: node("/systems/senses/eye-z-mm"),
};
var Start = {
	button: node("/controls/start/button"),
	airValve: node("/controls/start/air-valve"),
	circuit: node("/controls/start/switch"),
	handValve: node("/controls/start/hand-valve"),
	bottle: node("/controls/start/bottle-kgcm2"),
};
var Fuel = {
	cock: node("/controls/fuel/cock"),
	primer: node("/controls/fuel/primer"),
};
var Electric = {
	battery: node("/controls/electric/battery-switch"),
	charge: node("/controls/electric/battery-charge"),
	generator: node("/controls/electric/engine/generator"),
};
var Fail = {};
foreach (var k; ["engine", "oil-pressure", "fuel-pump", "generator", "magneto-left", "spark-plugs", "cylinder", "oil-leak"]) Fail[k] = node("/controls/failures/" ~ k);
var Switches = [];
foreach (var k; ["gyro-compass", "horizon", "turn-indicator", "radio", "adf", "wiper", "stall-warner", "oil-pressure", "fuel-pressure", "temperatures", "cabin-light", "ceiling-lamp", "panel-light", "uv-dimmer", "uv-dimmer[1]", "voltmeter-press"]) append(Switches, node("/sim/model/wilga/overhead/" ~ k));
foreach (var k; ["/controls/electric/external", "/controls/engine/drain", "/controls/engine/repair", "/controls/engine/extinguisher", "/controls/engine/upper-shutters", "/controls/clock/stopwatch", "/controls/tow/gliders", "/controls/tow/hook-up", "/controls/lighting/beacon", "/controls/lighting/nav-lights", "/controls/lighting/landing-lights", "/controls/anti-ice/pitot-heat", "/sim/model/wilga/cabin-heat", "/sim/model/wilga/red-handle", "/sim/model/wilga/door-p", "/sim/model/wilga/door-s"]) append(Switches, node(k));
var Airframe = {
	key: node("/systems/airframe/key"),
	name: node("/systems/airframe/name"),
	emptyKg: node("/systems/airframe/empty-kg"),
	emptyKgm: node("/systems/airframe/empty-kgm"),
	maxKg: node("/systems/airframe/max-kg"),
	fuelLimitL: node("/systems/airframe/fuel-limit-l"),
};
var Gyros = [node("/instrumentation/attitude-indicator/spin"), node("/instrumentation/heading-indicator/spin")];
var Load = {
	frontLeft: node("/controls/load/front-left-kg"),
	frontRight: node("/controls/load/front-right-kg"),
	rearLeft: node("/controls/load/rear-left-kg"),
	rearRight: node("/controls/load/rear-right-kg"),
	baggage: node("/controls/load/baggage-kg"),
	pocket: node("/controls/load/pocket-kg"),
	oil: node("/controls/load/oil-kg"),
};
var Equipment = {
	dualControls: node("/controls/equipment/dual-controls"),
	silencers: node("/controls/equipment/silencers"),
	skisFixed: node("/controls/equipment/skis-fixed"),
	skisRetractable: node("/controls/equipment/skis-retractable"),
	gb1: node("/controls/equipment/gb-1"),
	ark9: node("/controls/equipment/ark-9"),
};
var King = node("/controls/equipment/king-radios");
var Radio = {};
foreach (var k; ["com-mode", "com-b", "com-a-mhz", "com-a-step", "com-b-mhz", "com-b-step", "adf-mode", "adf-hundreds", "adf-tens", "adf-ones", "adf-card-deg"]) Radio[k] = node("/controls/radio/" ~ k);
var RadioShown = {};
foreach (var k; ["com-a", "com-b", "adf", "com-a-tenth", "com-a-quarter", "com-b-tenth", "com-b-quarter"]) RadioShown[k] = node("/systems/radio/" ~ k);
var Fitted = {};
foreach (var k; ["rs-6102", "arl-1601", "kr-85", "ky-195b", "r-860"]) Fitted[k] = node("/controls/equipment/" ~ k);
