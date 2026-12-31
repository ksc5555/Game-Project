extends RefCounted
# Brings an old save up to the game of today, so that a new version never costs anybody their company.
# company.gd calls bring_up() for every save it reads.
#
# HOW TO CHANGE WHAT A SAVE LOOKS LIKE (please read before touching a to_dict()):
#   something new        give it a default where it is read (d.get("new", 0)). Nothing else to do.
#   renamed, moved, or   raise Cfg.SAVE_VERSION by one and add a step to STEPS below: {the old number: a function that changes
#   it means another     the Dictionary}. Never change a step that is already released: old saves walk through all of them, one
#   thing now            after the other (3 -> 4 -> 5).
#   something is gone    (an item, a job, a place) tidy() takes it out of the save, or puts something close in its place.
# tests/saves/ holds real saves of every released version, and tests/test_saves.gd opens them all. Add some at each release.

const Cfg = preload("res://scripts/core/cfg.gd")
const Gear = preload("res://scripts/data/gear.gd")
const City = preload("res://scripts/data/city.gd")
const Missions = preload("res://scripts/data/missions.gd")
const Bounties = preload("res://scripts/data/bounties.gd")
const Guild = preload("res://scripts/data/guild.gd")
const Laby = preload("res://scripts/data/labyrinth.gd")

const CharS = preload("res://scripts/data/character_data.gd")
const Growth = preload("res://scripts/data/growth.gd")

# What kind of thing each story note is. A damaged one (a word where a list belongs) is dropped, as if it never happened.
const NOTES := {
	"": ["stage", "contract", "follow", "map_at", "map_from", "map_goal"],
	"[]": ["met", "lessons", "beaten", "bounties", "bounties_done", "bounties_known", "contracts_done", "deeds", "fallen", "farewells", "guild",
		"guild_on", "lab_bars", "lab_heard", "lab_seen", "map_seen", "map_won", "mend_words", "owed", "run_seen", "told_kin", "walked"],
	"{}": ["lab", "told"],
	"0": ["alert", "deaths", "edge", "ending", "guest_hp", "guest_max", "mend_first", "prep", "street", "village", "way", "knight", "left_out"],
}
const LAB := {"cell": 0, "torch": 0, "bag": 0, "since": 0, "done": [], "opened": [], "gear": []}
const NUMBERS := ["lab_bars", "lab_seen", "done", "opened"]      # lists of squares; every other list holds words (or bounties and debts)
const OLDEST := 3                   # the oldest number we can read: the first released game (0.6)
static var STEPS := {}              # number -> func(d: Dictionary) -> void; every released game so far writes 3


######################################## Reading #############################################

# Made by a newer game than this one? Then this one must keep its hands off.
static func too_new(d: Dictionary) -> bool:
	return _like(d.get("version"), 0) and int(d.version) > Cfg.SAVE_VERSION


# The save as this game writes it, or null if it cannot be read. The Dictionary itself is changed.
static func bring_up(d, now := Cfg.SAVE_VERSION):
	if not d is Dictionary or not d.get("party") is Dictionary:
		return null
	var v := int(d.version) if _like(d.get("version"), 0) else 0
	if v < OLDEST or v > now:
		return null
	while v < now:
		if STEPS.has(v):
			STEPS[v].call(d)
		v += 1
		d["version"] = v
	if not tidy(d):
		return null
	var day: Dictionary = d.kept           # the day one can go back to is a whole save of its own
	if day.has("co"):
		day.co = bring_up(day.co, now)
	if day.get("co") == null or not day.get("when") is String:
		d["kept"] = {}
	return d


####################################### What is gone #########################################

# The same kind of thing? Whole and broken numbers are one kind.
static func _like(a, b) -> bool:
	var num := [TYPE_INT, TYPE_FLOAT]
	return typeof(a) == typeof(b) or (typeof(a) in num and typeof(b) in num)


# Every value in d that is missing or of the wrong kind is taken from a healthy one.
static func _mend(d: Dictionary, healthy: Dictionary) -> void:
	for k in healthy:
		if not d.has(k) or not _like(d[k], healthy[k]):
			var v = healthy[k]
			d[k] = v.duplicate(true) if v is Dictionary or v is Array else v


static func _only(list: Array, kinds: Array) -> Array:
	return list.filter(func(x): return typeof(x) in kinds)


# One person of the company. False = this is nobody.
static func _person(c) -> bool:
	if not c is Dictionary or not c.get("cls") is String or not Cfg.CLASSES.has(c.cls):
		return false
	var well: Dictionary = CharS.make("nobody", "Nobody", c.cls, "m").to_dict()
	_mend(c, well)
	var may := {"sex": ["m", "f"], "armour": Cfg.ARMOUR.keys(), "state": ["alive", "dead", "ash"]}
	for k in may:
		if not c[k] in may[k]:
			c[k] = well[k]
	for k in c.attrs.keys():             # attributes keep their old names: character_data.gd turns them into new ones
		if not _like(c.attrs[k], 0):
			c.attrs[k] = well.attrs.get(k, Cfg.ATTR_BASE)
	if not c.attrs.has("vit"):
		for k in well.attrs:
			if k != "spd" and not c.attrs.has(k):
				c.attrs[k] = well.attrs[k]
	_mend(c.gear, well.gear)
	return true


static func _notes(f: Dictionary) -> void:
	for kind in NOTES:
		for k in NOTES[kind]:
			if f.has(k) and not _like(f[k], {"": "", "[]": [], "{}": {}, "0": 0}[kind]):
				f.erase(k)
			elif f.has(k) and kind == "[]":
				f[k] = _only(f[k], [TYPE_INT, TYPE_FLOAT] if k in NUMBERS else ([TYPE_DICTIONARY] if k in ["bounties", "owed"] else [TYPE_STRING]))


# Takes out what this game no longer knows, and mends what is damaged. False = nobody is left to lead the company.
static func tidy(d: Dictionary) -> bool:
	var p: Dictionary = d.party
	_mend(p, {"members": [], "reserve": [], "rows": {}, "supplies": {}, "needs": {}})
	for list in ["members", "reserve"]:
		p[list] = p[list].filter(_person)
	if not p.members.any(func(c): return c.is_leader):
		return false
	for list in [p.supplies, p.needs]:
		for k in list.keys():
			if not _like(list[k], 0):
				list.erase(k)
	for k in p.rows.keys():
		if not p.rows[k] is String or not p.rows[k] in ["front", "back"]:
			p.rows.erase(k)
	for k in p.supplies:                   # nobody owns less than nothing
		p.supplies[k] = maxi(0, int(p.supplies[k]))
	_mend(d, {"gold": 0, "iron": 0, "stash": [], "fallen": [], "flags": {}, "kept": {}})
	for k in ["gold", "iron"]:
		d[k] = maxi(0, int(d[k]))
	d.fallen = d.fallen.filter(func(x): return x is Dictionary and x.get("id") is String and x.get("name") is String)
	for c in p.members + p.reserve:
		c["race"] = Cfg.CLASSES[c.cls].race
		c["level"] = clampi(int(c.level), 1, Growth.MAX)
		c["points"] = maxi(0, int(c.points))
		var hurt: Dictionary = c.injuries
		for loc in hurt.keys():
			if not Cfg.INJURY_EFFECTS.has(loc) or not Cfg.INJURY_EFFECTS[loc].has(hurt[loc]):
				hurt.erase(loc)
		var worn: Dictionary = c.gear
		for s in ["armour", "t1", "t2"]:
			if worn[s] != "" and not Gear.ITEMS.has(worn[s]):
				worn[s] = ""
	d["stash"] = _only(d.stash, [TYPE_STRING]).filter(func(i): return Gear.ITEMS.has(i))
	var f: Dictionary = d.flags
	_notes(f)
	if f.get("mended") is Array:            # until 0.6.5 the end of Act 1 kept its words here, where the bishop keeps whether he has healed us
		f["mend_words"] = f.mended
		f["mended"] = true
	for k in ["map_at", "map_from"]:
		if f.has(k) and not Missions.NODES.has(f[k]):
			f[k] = Missions.START
	if f.get("map_goal", "") != "" and not Missions.NODES.has(f.map_goal):
		f["map_goal"] = ""
	for k in ["map_won", "map_seen"]:
		if f.has(k):
			f[k] = f[k].filter(func(n): return Missions.NODES.has(n))
	if f.get("act1_won", false) and "captain" in f.get("map_won", []):      # until 0.6.9.7 the act ended with the Raid Captain
		for n in ["ashford", "castle"]:
			if not n in f.map_won:
				f.map_won.append(n)
	if int(f.get("street", 0)) >= City.PARTS.size():
		f["street"] = 0
	if f.get("contract", "") != "" and not City.CONTRACTS.has(f.contract):
		f["contract"] = ""
	for k in ["guild", "guild_on"]:
		if f.has(k):
			f[k] = f[k].filter(func(q): return Guild.QUESTS.has(q))
	if f.has("owed"):
		f["owed"] = f.owed.filter(func(o): return o.get("id") is String and o.get("name") is String and _like(o.get("gold"), 0) and _like(o.get("xp"), 0))
	if f.has("bounties"):
		f["bounties"] = f.bounties.filter(func(b): return b.get("got") is Dictionary and Bounties.LIST.has(b.get("id")) and b.got.values().all(func(v): return _like(v, 0)))
	for k in ["lab_seen", "lab_bars"]:       # squares of the map that is gone (0.6.9.6 and before)
		if f.has(k):
			f[k] = f[k].filter(func(c): return Laby.ROOMS.has(Laby.letter(int(c))))
	f.erase("lab_bar")
	var lab: Dictionary = f.get("lab", {})
	if lab.get("on", false):
		_mend(lab, LAB)
		for k in ["done", "opened"]:
			lab[k] = _only(lab[k], [TYPE_INT, TYPE_FLOAT])
		lab["gear"] = _only(lab.gear, [TYPE_STRING]).filter(func(i): return Gear.ITEMS.has(i))
		if not Laby.ROOMS.has(Laby.letter(int(lab.get("cell", -1)))):      # the room is not there any more: back to the stair
			lab["cell"] = Laby.START
			lab["wander"] = []                # whoever had found them there does not wait at the stair
		var safe = lab.get("safe", [])
		if not safe is Array or safe.size() != 3 or not safe.all(func(v): return _like(v, 0)) or not Laby.ROOMS.has(Laby.letter(int(safe[0]))):
			lab.erase("safe")
	return true
