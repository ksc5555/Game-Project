extends SceneTree
# The button masher: random keys and clicks from a random place in the game, with a random hero,
# quitting and loading again at random moments, and a look after every press for things that
# must never happen. Prints every problem once.
#   DW_SEED=1 DW_SECS=50 HOME=<a scratch folder> godot --headless --fixed-fps 30 --path . --script tests/monkey.gd

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Growth = preload("res://scripts/data/growth.gd")
const KEYS := [KEY_E, KEY_E, KEY_E, KEY_ENTER, KEY_ENTER, KEY_SPACE, KEY_SPACE, KEY_1, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_A, KEY_D, KEY_W, KEY_S, KEY_I, KEY_F, KEY_Q, KEY_G, KEY_C, KEY_H, KEY_M, KEY_L, KEY_R, KEY_T, KEY_TAB, KEY_ESCAPE, KEY_BACKSPACE]
const STAGES := ["forest", "warning", "raid", "stand", "black", "again", "trek", "city", "act1", "act1", "act1", "map", "map", "laby", "laby", "laby2", "shop", "shop", "smith", "board"]
const INDOORS := ["map", "laby", "laby2", "shop", "smith", "board"]      # begin somewhere special in Act 1
const City = preload("res://scripts/data/city.gd")

var main
var rng := RandomNumberGenerator.new()
var said := {}
var presses := 0
var loads := 0
var fights := 0
var last_fight := 0
var way: int = KEY_RIGHT                 # it mostly walks one way for a while
var same := 0
var before := ""
var screens := {}
var kept: Array = []                # the last keys


func _init() -> void:
	_go()


func bad(what: String) -> void:
	if not said.has(what):
		said[what] = true
		print("PROBLEM after %d presses, %d loads: %s | %s" % [presses, loads, what, where() + " keys %s" % [kept]])


func where() -> String:
	var s = main.screen if main.screen != null and is_instance_valid(main.screen) else null
	var f: Dictionary = main.company.flags if main.company != null else {}
	return "screen %s, stage %s, street %s, map %s, lab %s, menu %s" % [s.get_script().resource_path.get_file() if s != null and s.get_script() != null else "none", f.get("stage"), f.get("street"), f.get("map_at"), f.get("lab", {}).get("cell"), main.menu.is_open]


func _go() -> void:
	await process_frame
	rng.seed = int(OS.get_environment("DW_SEED"))
	main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await create_timer(0.3).timeout
	var stage: String = STAGES[rng.seed % STAGES.size()]
	_found(stage)
	print("start ", stage, " ", main.company.party.leader().class_title())
	_load()
	var t := Time.get_ticks_msec()
	var next_load := rng.randi_range(150, 500)
	var first := 0
	while Time.get_ticks_msec() - t < float(OS.get_environment("DW_SECS")) * 1000.0:
		_press()
		for i in rng.randi_range(1, 7):
			await process_frame
		_look()
		if presses == 300:
			first = Performance.get_monitor(Performance.OBJECT_COUNT)
		if presses >= next_load:            # quit and come back
			next_load += rng.randi_range(150, 500)
			if FileAccess.file_exists("user://company.json") or CompanyS.load_saved() != null:
				_load()
	var now := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	if first > 0 and now > first * 3:
		bad("objects grew from %d to %d" % [first, now])
	print("MONKEY DONE seed %d: %d presses, %d loads, %d fights, screens %s, %d problems, last %s" % [rng.seed if false else int(OS.get_environment("DW_SEED")), presses, loads, fights, screens.keys(), said.size(), where()])
	quit(0 if said.is_empty() else 1)


func _found(stage: String) -> void:
	var cls: String = Cfg.CLASSES.keys()[rng.randi() % Cfg.CLASSES.size()]
	var co = CompanyS.found({"name": "Masher", "cls": cls, "sex": ["m", "f"][rng.randi() % 2]})
	for d in Cfg.CANDIDATES.slice(0, rng.randi_range(0, 4)):
		co.add_candidate(d.id)
	co.gold = rng.randi_range(0, 400)
	co.flags.merge({"stage": stage if not stage in INDOORS else "act1", "met": [], "beaten": []}, true)
	if stage == "act1" or stage in INDOORS:
		co.flags["queen"] = true
		var level := rng.randi_range(2, 9) if stage != "laby2" else 9
		for c in co.party.members:
			Growth.catch_up(c, level)
			Growth.auto(c)
			c.restore()
	main.company = co
	if stage == "map":
		main._map()
	elif stage in ["laby", "laby2"]:
		co.party.supplies.merge({"torches": 9}, true)
		main._streets(7, 1, 330.0)
	elif stage == "shop":
		main._streets([City.NELL, City.DALISAY, City.HOB][rng.randi() % 3], 1)
	elif stage == "smith":
		main._streets(City.PEOPLE["brunna"].part, 1, City.PEOPLE["brunna"].x)
	elif stage == "board":
		main._streets(City.GUILD, 1)
	co.save()


func _load() -> void:
	loads += 1
	var co = CompanyS.load_saved()
	if co == null:
		bad("the save cannot be read")
		return
	main.menu.hide()
	main.menu.is_open = false
	paused = false
	main.company = co
	main.quest = {}
	if co.flags.get("stage", "") == "":     # wandered off to a new game: somewhere else, then
		_found(STAGES[rng.randi() % STAGES.size()])
	main._resume()


func _press() -> void:
	presses += 1
	if rng.randf() < 0.12:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.position = Vector2(rng.randf_range(0, 640), rng.randf_range(0, 360))
		b.global_position = b.position
		b.pressed = true
		Input.parse_input_event(b)
		b = b.duplicate()
		b.pressed = false
		Input.parse_input_event(b)
		return
	var k: int = KEYS[rng.randi() % KEYS.size()]
	if rng.randf() < 0.02:
		way = [KEY_LEFT, KEY_RIGHT, KEY_RIGHT][rng.randi() % 3]
	if k in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D] and rng.randf() < 0.8:
		k = way
	var hold: int = rng.randi_range(4, 60) if k in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D] else 1
	_key(k, true)
	for i in hold:
		await process_frame
	_key(k, false)
	kept.append(OS.get_keycode_string(k))
	kept = kept.slice(-12)


func _key(k: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func _look() -> void:
	if main.company == null:
		return
	var co = main.company
	var s = main.screen if main.screen != null and is_instance_valid(main.screen) else null
	if s != null and s.get_script() != null:
		var n: String = s.get_script().resource_path.get_file()
		if n == "battle.gd" and last_fight != s.get_instance_id():
			last_fight = s.get_instance_id()
			fights += 1
		screens[n] = true
	if co.gold < 0:
		bad("gold %d" % co.gold)
	for k in co.party.supplies:
		if co.party.supplies[k] < 0:
			bad("%s below zero" % k)
	if co.party.members.size() > Cfg.PARTY_MAX:
		bad("party of %d" % co.party.members.size())
	if co.party.leader() == null:
		bad("no leader")
	var ids := {}
	for c in co.party.members + co.party.reserve:
		if ids.has(c.id):
			bad("%s is there twice" % c.id)
		ids[c.id] = true
		if is_nan(float(c.hp)) or c.hp > c.max_hp():
			bad("%s has %s of %s health" % [c.id, c.hp, c.max_hp()])
	# --- nothing at all happens for a long time
	var x := 0
	if s != null and s.get("me") != null:
		x = int(s.me.position.x)
	var talk = s.get("talk") if s != null else null
	var now := "%s %s %d %s %s" % [s.get_instance_id() if s != null else 0, main.menu.is_open, x, talk.page + 100 * hash(talk.pages) if talk != null and talk.talking else 0, s.rules.acted if s != null and s.get("rules") != null and s.rules.get("acted") != null else ""]
	if s != null and s.get("rules") != null:
		for u in s.rules.units:
			var who: String = str(u.get("name", u.id))
			if u.hp < 0 or u.hp > u.max_hp:
				bad("%s has %s of %s health in a fight" % [who, u.hp, u.max_hp])
			if u.poison_t > 2 or u.cut_t > 2 or u.burn_t > 2 or u.poison > 60:
				bad("%s: poison %d for %d, cut %d, fire %d turns" % [who, u.poison, u.poison_t, u.cut_t, u.burn_t])
			if u.poison_t == 0 and u.poison != 0:
				bad("%s remembers old poison" % who)
			if u.cut_t > 0 and s.rules.body(u) == "slime":
				bad("%s is slime and bleeds" % who)
		now += str(s.rules.round_no) + str(s.rules.units.map(func(u): return u.hp))
	same = same + 1 if now == before else 0
	before = now
	if same == 700:
		bad("nothing has moved for 700 presses")
