var AXES = ["x", "y", "z"];
var _off = []; var _base = []; var _want = [];
var _shift = [0, 0, 0];
var _wrote = [nil, nil, nil];
var _away = nil;
var _view = 0;
var _generic = {};

var _quiet = func(on) {
	foreach (var p; ["/sim/rendering/redout/enabled", "/sim/rendering/headshake/enabled"]) {
		if (on and !contains(_generic, p)) { _generic[p] = getprop(p) or 0; setprop(p, 0); }
		elsif (!on and contains(_generic, p)) { setprop(p, _generic[p]); delete(_generic, p); }
	}
};

var step = func() {
	if (_view != 0) return;
	var on = pts.Senses.eye.getValue();
	forindex (var i; AXES) {
		var now = _off[i].getValue() or 0;
		if (_wrote[i] != nil and now != _wrote[i] and math.abs(now - _base[i]) < 1e-9) _shift[i] = 0;
		var to = on ? (_want[i].getValue() or 0) / 1000 : 0;
		if (math.abs(to - _shift[i]) < 0.00001 and (to != 0 or _shift[i] == 0)) { _wrote[i] = now; continue; }
		_off[i].setValue(now - _shift[i] + to);
		_wrote[i] = _off[i].getValue();
		_shift[i] = to;
	}
};
var _loop = maketimer(0, step);

var _viewChanged = func(n) {
	var v = n.getValue() or 0;
	if (_view == 0 and v != 0) { _away = _shift; _shift = [0, 0, 0]; _wrote = [nil, nil, nil]; }
	elsif (_view != 0 and v == 0 and _away != nil) {
		forindex (var i; AXES) { var now = _off[i].getValue() or 0; if (math.abs(now - _base[i]) > 1e-9) _off[i].setValue(now - _away[i]); }
		_away = nil;
	}
	_view = v;
};

var start = func() {
	if (size(_off)) return;
	foreach (var a; AXES) {
		append(_off, props.globals.getNode("/sim/current-view/" ~ a ~ "-offset-m", 1));
		append(_base, getprop("/sim/view[0]/config/" ~ a ~ "-offset-m") or 0);
		append(_want, pts.Senses[a]);
	}
	_view = getprop("/sim/current-view/view-number") or 0;
	setlistener("/sim/current-view/view-number", _viewChanged, 0, 0);
	setlistener("/sim/signals/exit", func _quiet(0), 0, 0);
	_quiet(1);
	_loop.start();
};
