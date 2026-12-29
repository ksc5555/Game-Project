extends SceneTree
# Damages healthy saves at random (missing parts, wrong kinds, absurd numbers, doubles, a file cut in half) and opens them.
# A damaged save may be refused, but one that opens must be playable. tests/test_saves.gd opens the healthy ones.
#   godot --headless --path . --script tests/test_damaged.gd      DW_SEED=1 DW_SECS=20

const CompanyS = preload("res://scripts/data/company.gd")
const Steps = preload("res://scripts/data/save_steps.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const ODD := [null, -1, 0, 99999999, -99999999, 0.5, "", "x", "leader", [], {}, true, [null], ["x"], [1.5], {"x": 1}]
const PATH := "user://dam.json"      # never the real saves
var rng := RandomNumberGenerator.new()
var said := {}
var opened := 0
var refused := 0
var played := 0
var note := ""

func bad(w: String) -> void:
	if not said.has(w): said[w] = note; print("FAIL ", w, " | ", note)

func ok(v: bool, what: String) -> void:
	if not v: bad(what)

func _clean() -> void:
	for e in ["", ".bak", ".old", ".new"]:
		if FileAccess.file_exists(PATH + e): DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + e))

func _init() -> void: _go.call_deferred()

func _damage(d) -> String:      # walks down to a random place and breaks it
	var x = d; var path := ""
	for depth in 12:
		var keys: Array = x.keys() if x is Dictionary else range(x.size())
		if keys.is_empty(): return path + " (empty)"
		var k = keys[rng.randi() % keys.size()]; path += "/" + str(k)
		if (x[k] is Dictionary or x[k] is Array) and rng.randf() < 0.85: x = x[k]; continue
		match rng.randi() % 5:
			0:
				if x is Dictionary: x.erase(k)
				else: x.remove_at(k)
				return path + " gone"
			1:
				if x is Array: x.append(x[k].duplicate(true) if x[k] is Dictionary or x[k] is Array else x[k]); return path + " twice"
		var v = ODD[rng.randi() % ODD.size()]; x[k] = v.duplicate(true) if v is Array or v is Dictionary else v
		return "%s = %s" % [path, JSON.stringify(v)]
	return path

func _go() -> void:
	rng.seed = int(OS.get_environment("DW_SEED")) if OS.has_environment("DW_SEED") else 1; var files := []
	for v in DirAccess.get_directories_at("res://tests/saves"):
		for f in DirAccess.get_files_at("res://tests/saves/" + v):
			if f.ends_with(".json"): files.append("res://tests/saves/%s/%s" % [v, f])
	CompanyS.base = PATH; CompanyS.slot = 1
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	var secs := float(OS.get_environment("DW_SECS")) if OS.has_environment("DW_SECS") else 20.0
	var t := Time.get_ticks_msec(); var n := 0
	while Time.get_ticks_msec() - t < secs * 1000.0:
		n += 1; var f: String = files[rng.randi() % files.size()]
		var text := FileAccess.get_file_as_string(f); note = f.get_file() + ": "
		if rng.randf() < 0.04: text = text.left(rng.randi() % text.length()); note += "cut to %d" % text.length()
		else:
			var d = JSON.parse_string(text)
			for i in rng.randi_range(1, 3): note += _damage(d) + "; "
			text = JSON.stringify(d)
		_clean()
		var w := FileAccess.open(PATH, FileAccess.WRITE); w.store_string(text); w.close()
		CompanyS.why_not(PATH); var co = CompanyS.load_saved()
		if co == null: refused += 1; continue
		opened += 1; _check(co); co.summary()
		var again = CompanyS.from_dict(JSON.parse_string(JSON.stringify(co.to_dict())))
		if JSON.parse_string(JSON.stringify(again.to_dict())) != JSON.parse_string(JSON.stringify(co.to_dict())): bad("saved again it is not the same")
		if n % 6 == 0:      # really go on playing
			main.menu.hide(); main.menu.is_open = false; paused = false; main.company = co; main.quest = {}; played += 1
			if co.flags.get("stage", "") != "": main._resume()
			for i in 12: await process_frame
			if main.company != null: _check(main.company); main.company.save()
	_clean()
	ok(n > 100 and opened > n / 3 and played > 10, "too few saves were tried: %d, %d opened, %d played" % [n, opened, played])
	ok(ProjectSettings.get_setting("display/window/stretch/aspect") == "keep_width", "on a very wide screen one must not see what waits beside the picture")
	var big: Font = load("res://assets/fonts/unclaimed_gothic.ttf")
	ok(big.fallbacks.size() > 0, "the big letters have no accents of their own and need the other font")
	print("%d damaged saves: %d opened, %d refused, %d played, " % [n, opened, refused, played] + ("ALL PASSED" if said.is_empty() else "FAILED %d" % said.size()))
	quit(0 if said.is_empty() else 1)

func _check(co) -> void:
	if co.party.leader() == null: bad("no leader"); return
	if co.gold < 0: bad("gold below zero")
	if co.iron < 0: bad("iron below zero")
	if co.party.members.size() > Cfg.PARTY_MAX: bad("party too big")
	for k in co.party.supplies:
		if co.party.supplies[k] < 0: bad("supply below zero: " + str(k))
	var ids := {}; var lead := 0
	for c in co.party.members + co.party.reserve:
		if ids.has(c.id): bad("somebody twice")
		ids[c.id] = 1; lead += 1 if c.is_leader else 0
		if c.level < 1 or c.level > 10: bad("impossible level")
		if c.hp > c.max_hp() or c.hp < 0: bad("impossible health")
		if c.points < 0: bad("points below zero")
		if c.max_hp() < 1: bad("no health at all")
	if lead != 1: bad("%d leaders" % lead)
