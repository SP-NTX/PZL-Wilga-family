var W = props.globals.getNode("/sim/model/wilga", 1);
var DLG = "/sim/gui/dialogs/wilga/";
var DIR = getprop("/sim/aircraft-dir");
var OWN = getprop("/sim/fg-home") ~ "/Export/PZL-104-Wilga";
var LAST = getprop("/sim/fg-home") ~ "/aircraft-data/PZL-104-Wilga-setup.xml";
var std = io.read_properties(DIR ~ "/Nasal/options.xml");
var SHEETS = ["fus", "wing", "tail", "parts", "panel", "over"];
var LIVERIES = DIR ~ "/Models/Liveries";
var warn = func(t) { print("Wilga setup: " ~ t); };
var label = func(g) { return std.getNode("gauges").getValue(g); };
var fits = {};
foreach (var s; std.getChildren("slot")) {
    var l = [];
    foreach (var g; s.getChildren("gauge")) append(l, g.getValue());
    fits[s.getValue("name")] = l;
}
var has = func(l, x) { foreach (var y; l) if (y == x) return 1; return 0; };

var scan = func(dir, suffix) {
    var l = [];
    var files = directory(dir);
    if (files == nil) return l;
    foreach (var f; files) {
        if (f == "." or f == "..") continue;
        var path = dir ~ "/" ~ f ~ suffix;
        var key = f;
        if (suffix == "") {
            if (size(f) < 5 or substr(f, size(f) - 4) != ".xml") continue;
            key = substr(f, 0, size(f) - 4);
        }
        var n = call(io.read_properties, [path], nil, nil, var err = []);
        if (size(err) or n == nil) { warn("cannot read " ~ path); continue; }
        append(l, [key, n.getValue("name") or key, n.getValue("sort") or 999, n]);
    }
    return sort(l, func(a, b) a[2] == b[2] ? cmp(a[1], b[1]) : a[2] - b[2]);
};
var variants = []; var liveries = [];
var rescan = func {
    variants = scan(DIR ~ "/Variants", "") ~ scan(OWN, "");
    liveries = scan(LIVERIES, "/livery.xml");
};
var find = func(l, key) { foreach (var e; l) if (e[0] == key) return e; return nil; };

var paint = func(key) {
    var e = find(liveries, key);
    if (e == nil) { warn("no livery " ~ key); return; }
    foreach (var s; SHEETS)
        foreach (var x; ["", "-orm", "-light"]) {
            var p = W.getNode("livery/" ~ s ~ x, 1);
            var f = e[3].getValue("textures/" ~ s ~ x);
            if (f != nil) p.setValue("Liveries/" ~ key ~ "/" ~ f);
            else p.setValue("");
        }
    W.getNode("livery-name", 1).setValue(key);
    show();
};

var apply = func(n) {
    foreach (var c; std.getNode("options").getChildren()) {
        var v = n.getNode("options/" ~ c.getName());
        W.getNode("options/" ~ c.getName(), 1).setBoolValue(v == nil ? c.getBoolValue() : v.getBoolValue());
    }
    foreach (var c; std.getNode("panel").getChildren()) {
        var s = c.getName(); var v = n.getValue("panel/" ~ s);
        if (v != nil and !has(fits[s], v)) { warn("slot " ~ s ~ " cannot hold " ~ v); v = nil; }
        W.getNode("panel/" ~ s, 1).setValue(v == nil ? c.getValue() : v);
    }
    paint(n.getValue("livery") or "SP-EBK");
};
var variant = func(key) {
    var e = find(variants, key);
    if (e == nil) { warn("no variant " ~ key); return; }
    apply(e[3]);
    show();
};
var current = func(name) {
    var n = props.Node.new({ "name": name, "livery": W.getValue("livery-name"), "options": {}, "panel": {} });
    foreach (var c; std.getNode("options").getChildren()) n.getNode("options/" ~ c.getName(), 1).setBoolValue(W.getNode("options/" ~ c.getName()).getBoolValue());
    foreach (var c; std.getNode("panel").getChildren()) n.getNode("panel/" ~ c.getName(), 1).setValue(W.getValue("panel/" ~ c.getName()));
    return n;
};

var show = func {
    var v = find(variants, W.getValue("variant") or ""); var l = find(liveries, W.getValue("livery-name") or "");
    setprop(DLG ~ "variant", v == nil ? "" : v[1]);
    setprop(DLG ~ "livery", l == nil ? "" : l[1]);
    foreach (var s; keys(fits)) setprop(DLG ~ "panel-" ~ s, label(W.getValue("panel/" ~ s)));
};
var from_dialog = func(what, s = nil) {
    if (what == "panel") {
        var t = getprop(DLG ~ "panel-" ~ s);
        foreach (var g; fits[s]) if (label(g) == t) W.getNode("panel/" ~ s).setValue(g);
        return;
    }
    var t = getprop(DLG ~ what);
    foreach (var e; what == "variant" ? variants : liveries)
        if (e[1] == t) { if (what == "variant") W.getNode("variant").setValue(e[0]); else paint(e[0]); return; }
};
var fill = func(n, name, l) {
    foreach (var c; n.getChildren()) {
        if (c.getName() == "combo" and c.getValue("name") == name) {
            c.removeChildren("value");
            forindex (var i; l) c.getNode("value[" ~ i ~ "]", 1).setValue(l[i][1]);
        }
        fill(c, name, l);
    }
};
var dialog = nil;
var lists = func {
    fill(dialog.prop, "variant", variants);
    fill(dialog.prop, "livery", liveries);
    fgcommand("dialog-new", dialog.prop);
};
var save_own = func {
    var name = getprop(DLG ~ "own") or "";
    var key = "";
    for (var i = 0; i < size(name); i += 1) {
        var c = name[i];
        key ~= (c >= `a` and c <= `z`) or (c >= `A` and c <= `Z`) or (c >= `0` and c <= `9`) ? chr(c) : "-";
    }
    if (key == "") { gui.popupTip("Give the variant a name first"); return; }
    key = "my-" ~ key;
    if (io.write_properties(OWN ~ "/" ~ key ~ ".xml", current(name)) == nil) { gui.popupTip("Could not save the variant"); return; }
    rescan();
    W.getNode("variant").setValue(key);
    var open = dialog.state;
    if (open) dialog.close();
    lists();
    if (open) dialog.open();
    gui.popupTip("Saved: " ~ name);
};

var started = 0;
var start = func {
    if (started) return;
    started = 1;
    rescan();
    dialog = gui.Dialog.new(DLG ~ "dialog", DIR ~ "/gui/dialogs/wilga.xml", "wilga");
    lists();
    var key = W.getValue("variant") or "";
    if (key != "") variant(key);
    else {
        var n = io.stat(LAST) == nil ? nil : io.read_properties(LAST);
        if (n != nil) { apply(n); if (find(variants, n.getValue("variant") or "") != nil) W.getNode("variant").setValue(n.getValue("variant")); }
        elsif (size(variants)) { W.getNode("variant").setValue(variants[0][0]); variant(variants[0][0]); }
    }
    setlistener(W.getNode("options/skis-down"), func(n) interpolate(W.getNode("skis-down", 1), n.getBoolValue() ? 1 : 0, 4), 1, 0);
    setlistener(W.getNode("variant"), func(n) variant(n.getValue()), 0, 0);
    setlistener("/sim/signals/exit", func { var n = current("last flight"); n.getNode("variant", 1).setValue(W.getValue("variant")); io.write_properties(LAST, n); });
};
setlistener("/sim/signals/fdm-initialized", start);
