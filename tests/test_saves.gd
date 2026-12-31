extends SceneTree
# Saves of every released version (tests/saves/<version>/) open in the game of today, with nothing lost, and the story
# goes on from there. Also: saves of a newer game are left alone, and things that no longer exist do no damage.
#   godot --headless --path . --script tests/test_saves.gd      DW_ONLY=v0.6.2 for one version, DW_ONLY=rules for the rules

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Steps = preload("res://scripts/data/save_steps.gd")
const DIR := "res://tests/saves"

var bad := 0
var n := 0
var main
var only := OS.get_environment("DW_ONLY")


func ok(v: bool, what: String) -> void:
	n += 1
	if not v:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	CompanyS.base = "user://test_old.json"      # never the real saves
	CompanyS.slot = 1
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var count := 0
	for v in DirAccess.get_directories_at(DIR):
		if only == "" or only == v:
			for f in DirAccess.get_files_at(DIR + "/" + v):
				if f.ends_with(".json"):
					count += 1
					await _open("%s/%s/%s" % [DIR, v, f])
	if only == "" or only == "rules":
		_rules()
	else:
		ok(count >= 5, "only %d saves of %s" % [count, only])
	_clean()
	print("%d checks, %d saves, " % [n, count] + ("ALL PASSED" if bad == 0 else "FAILED %d" % bad))
	quit(1 if bad > 0 else 0)


func _clean() -> void:
	CompanyS.delete_slot(1)


func _put(text: String, tail := "") -> void:
	var f := FileAccess.open(CompanyS.base + tail, FileAccess.WRITE)
	f.store_string(text)
	f.close()


####################################### Released saves #######################################

func _open(path: String) -> void:
	var at := path.trim_prefix(DIR + "/")
	var text := FileAccess.get_file_as_string(path)
	var d: Dictionary = JSON.parse_string(text)
	_clean()
	_put(text)
	ProjectSettings.set_setting("application/config/version", "99.0")      # as in a built game
	var co = CompanyS.load_saved()
	ok(co != null, at + ": does not open")
	if co == null:
		return
	# --- nothing is lost
	ok(co.gold == int(d.gold) and co.iron == int(d.iron) and co.stash == d.stash, at + ": gold, iron or bag")
	ok(co.party.members.size() == d.party.members.size() and co.party.reserve.size() == d.party.reserve.size(), at + ": somebody is missing")
	for i in d.party.members.size():
		var a = co.party.members[i]
		var b: Dictionary = d.party.members[i]
		if b.id == "yue" and b.cls == "monk":        # she was an ox then: the beadkeeper now, with every point given back
			ok(a.id == b.id and a.name == b.name and a.cls == "beadkeeper" and a.level == int(b.level) and a.xp == int(b.xp) and (a.hp > 0) == (int(b.hp) > 0) and a.points == (a.level - 1) * preload("res://scripts/data/growth.gd").POINTS, "%s: %s is not put right" % [at, b.name])
			continue
		ok(a.id == b.id and a.name == b.name and a.cls == b.cls and a.level == int(b.level) and a.xp == int(b.xp) and a.hp == mini(int(b.hp), a.max_hp()) and a.points == int(b.points), "%s: %s changed" % [at, b.name])
		for s in ["armour", "t1", "t2"]:
			ok(a.gear.get(s, "") == b.gear.get(s, ""), "%s: %s lost the %s" % [at, b.name, s])
	for k in d.party.supplies:
		ok(int(co.party.supplies[k]) == int(d.party.supplies[k]), "%s: supplies, %s" % [at, k])
	for k in d.flags:
		if k == "mended" and d.flags.mended is Array:      # has a name of its own now
			ok(co.flags.mend_words == d.flags.mended, at + ": the words of the ending")
			continue
		var was = d.flags[k]
		if k in ["lab_seen", "lab_bars"]:                  # the upper map of floor 1 is gone since 0.6.9.7
			was = was.filter(func(c): return int(c) >= Steps.Laby.FIRST)
		elif k == "lab" and was.get("on", false) and int(was.cell) < Steps.Laby.FIRST:
			was = was.duplicate(true)
			was.merge({"cell": Steps.Laby.START, "wander": []}, true)
			was.erase("safe")
			ok(co.flags.lab.keys().size() == was.size() and was.keys().all(func(x): return x == "cell" and int(co.flags.lab.cell) == int(was.cell) or JSON.stringify(co.flags.lab.get(x)) == JSON.stringify(was[x])), at + ": the bag and the torch at the stair")
			continue
		var now = co.flags.get(k)
		if k == "map_won" and co.flags.get("act1_won", false):      # the act was won before there was an Ashford: it counts as won, too
			ok("ashford" in now and "castle" in now, "%s: the act stays won" % at)
			now = now.filter(func(n): return n in was)
		ok(co.flags.has(k) and JSON.stringify(now) == JSON.stringify(was), "%s: the story, %s" % [at, k])
	ok(co.summary() != "", at + ": no line for the title screen")
	# --- the first save sets the old file aside, untouched
	ok(co.save() and FileAccess.get_file_as_string(CompanyS.base + ".old") == text, at + ": the old save was not set aside")
	ok(co.save() and FileAccess.get_file_as_string(CompanyS.base + ".old") == text, at + ": the second save must not replace it")
	var again = CompanyS.load_saved()
	ok(again != null and again.gold == co.gold and again.party.members.size() == co.party.members.size(), at + ": does not open twice")
	# --- the game goes on from there
	main.company = again
	main._resume()
	for i in 40:
		await process_frame
	ok(main.screen != null and is_instance_valid(main.screen), at + ": no screen")
	if not again.kept.is_empty():
		ok(again.gone_back() != null and again.gone_back().party.leader() != null, at + ": cannot go back in time")


########################################### Rules ############################################

func _some() -> Dictionary:
	var co = CompanyS.found({"name": "Wren", "cls": "archer", "sex": "f"})
	co.add_candidate("bertram")
	co.gold = 77
	co.flags["stage"] = "city"
	return JSON.parse_string(JSON.stringify(co.to_dict()))


# The way to every single value of a save.
func _spots(x, way: Array, out: Array) -> void:
	for k in (x.keys() if x is Dictionary else range(x.size())):
		out.append(way + [k])
		if x[k] is Dictionary or x[k] is Array:
			_spots(x[k], way + [k], out)


func _rules() -> void:
	_clean()
	# --- made by a newer game: not opened, not written over, and the title says why
	var d := _some()
	d.version = Cfg.SAVE_VERSION + 1
	_put(JSON.stringify(d))
	ok(CompanyS.load_saved() == null and "newer" in CompanyS.why_not(CompanyS.base), "a newer save is refused politely")
	var mine = CompanyS.found({"name": "Ash", "cls": "monk", "sex": "m"})
	ok(not mine.save() and int(CompanyS._read(CompanyS.base).version) == Cfg.SAVE_VERSION + 1, "a newer save is not written over")
	CompanyS.delete_slot(1)
	ok(mine.save(), "after giving it up twice, the slot is free")
	# --- from before the first release
	d = _some()
	d.version = 2
	ok(Steps.bring_up(d) == null, "too old to read")
	# --- things and people this game does not know
	d = _some()
	var m: Array = d.party.members
	m[0].gear.t1 = "lost_ring"
	m[0].injuries = {"tail": "untreated", "arm": "untreated"}
	m.append({"id": "x", "name": "Nobody", "cls": "juggler"})
	d.stash = ["lost_ring", "tooth"]
	d.flags.merge({"map_at": "moon", "map_goal": "moon", "map_won": ["moon", "bridge"], "street": 400, "contract": "moon",
		"bounties": [{"id": "moon", "got": {}}, {"id": "imps", "got": {}}], "lab": {"on": true, "cell": 9000, "gear": ["lost_ring"]}}, true)
	d.kept = {"when": "a day", "co": {"version": 3}}
	var good = Steps.bring_up(d)
	ok(good != null, "unknown things do not stop a save")
	var co = CompanyS.from_dict(good)
	ok(co.party.members.size() == 2 and co.party.leader().gear.t1 == "" and co.party.leader().injuries.keys() == ["arm"], "unknown people, things and wounds are gone")
	ok(co.stash == ["tooth"] and co.flags.map_won == ["bridge"] and co.flags.map_goal == "" and int(co.flags.street) == 0 and co.flags.contract == "", "unknown places and jobs are gone")
	ok(co.flags.bounties.size() == 1 and int(co.flags.lab.cell) == Steps.Laby.START and co.flags.lab.gear == [] and co.kept == {}, "bounties, the Abyss and a broken day")
	# --- damaged: every single value of a save in turn is the wrong kind of thing, or missing. It must open, or be refused.
	var co2: Dictionary = _some()
	co2.kept = {"when": "a day", "co": _some()}
	co2.flags.merge({"bounties": [{"id": "imps", "got": {"imp": 1}}], "map_won": ["bridge"], "lab": {"on": true, "cell": 66, "gear": ["tooth"], "done": [61]}, "met": ["edda"]}, true)
	var whole := JSON.stringify(co2)
	var spots: Array = []
	_spots(co2, [], spots)
	for s in spots:
		for wrong in [null, "moon", -5, [], {}, true, "gone"]:
			var x: Dictionary = JSON.parse_string(whole)
			var into = x
			for k in s.slice(0, -1):
				into = into[k]
			if wrong is String and wrong == "gone" and into is Dictionary:
				into.erase(s[-1])
			else:
				into[s[-1]] = wrong
			_put(JSON.stringify(x))
			var back = CompanyS.load_saved()
			ok(back == null or (back.summary() != "" and back.party.leader().max_hp() > 0 and not back.to_dict().is_empty()), "damaged: %s = %s" % [s, wrong])
			if back == null:
				ok(s in [["version"], ["party"], ["party", "members"], ["party", "members", 0]] or s[-1] in ["cls", "is_leader"], "refused for no good reason: %s = %s" % [s, wrong])
	# --- a save walks through every step, the day in it too
	Steps.STEPS = {3: func(x): x["gold"] = int(x.gold) + 1, 4: func(x): x["gold"] = int(x.gold) * 2}
	d = _some()
	d.version = 3
	d.kept = {"when": "a day", "co": _some()}
	d.kept.co.version = 4
	good = Steps.bring_up(d, 5)
	ok(good.gold == 156 and int(good.version) == 5 and good.kept.co.gold == 154 and int(good.kept.co.version) == 5, "3 to 4 to 5, one after the other")
	Steps.STEPS = {}
	# --- broken file, broken backup: the save from before the update is still there
	_clean()
	_put("{ half a sa")
	_put("{ half", ".bak")
	_put(JSON.stringify(_some()), ".old")
	co = CompanyS.load_saved()
	ok(co != null and co.gold == 77, "the one set aside helps out")
	CompanyS.delete_slot(1)
	ok(not FileAccess.file_exists(CompanyS.base + ".old"), "deleting takes that one too")
	# --- the folder of the saves never moves
	ok(ProjectSettings.get_setting("application/config/custom_user_dir_name") == "Godot/app_userdata/Demon War Prototype" and Cfg.SAVE_PATH == "user://save.json", "the saves would not be found any more")
