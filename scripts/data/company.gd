extends RefCounted
# The whole company: everything that persists between runs and between both campaigns
# (GDD 1.5, 6.1, 10.1). One object, one save file.
#   party     PartyState: members, rows, reserve, supplies, needs
#   gold      the one shared treasury (GDD 6.2: no envelopes)
#   materials Reclamation Materials
#   rewinds   the leader's Time Rewinds left (GDD 4.5)
#   flags     story flags: prologue choices now (PrologueFlags), war and Abyss milestones later
#   fallen    the dead whose bodies were not brought home, for the record
#
# save() / load_saved() write and read JSON. There are Cfg.SAVE_SLOTS slots; CompanyS.slot is the one in play.

const Cfg = preload("res://scripts/core/cfg.gd")
const CharS = preload("res://scripts/data/character_data.gd")
const PartyS = preload("res://scripts/data/party_state.gd")
const Gear = preload("res://scripts/data/gear.gd")
const Growth = preload("res://scripts/data/growth.gd")

signal saved(good: bool)            # after every save of the game itself

var party
var gold := Cfg.START_GOLD
var materials := Cfg.START_MATERIALS
var iron := 0                       # demon iron, for the smithy
var stash: Array = []               # equipment nobody wears (item ids, scripts/data/gear.gd)
var rewinds := Cfg.REWINDS
var flags := {}
var fallen: Array = []


func _init() -> void:
	party = PartyS.new()


######################################## Founding ############################################

# A new company around the leader from character creation.
#   hero = {name, cls, sex, gift}
static func found(hero: Dictionary):
	var co = load("res://scripts/data/company.gd").new()
	var c = CharS.make("leader", hero.name, hero.cls, hero.sex, hero.get("gift", ""))
	c.is_leader = true
	c.origin = "Villager"
	co.party.add(c)
	return co


# A founding companion from Cfg.CANDIDATES joins the party (the prologue's chosen villagers).
# wait = true: they join, but stay at the guild until somebody makes room.
func add_candidate(id: String, wait := false) -> bool:
	if party.find(id) != null or party.the_dead().any(func(c): return c.id == id):      # nobody joins twice
		return false
	for d in Cfg.CANDIDATES:
		if d.id == id:
			var c = CharS.make(d.id, d.name, d.cls, d.sex)
			c.origin = d.origin
			if party.leader() != null:
				Growth.catch_up(c, party.leader().level - 1)
			if wait:
				party.reserve.append(c)
				return true
			return party.add(c)
	return false


# From the guild into the party. While they waited they trained in the yard, so they are never
# more than one level behind the leader.
func call_in(c) -> bool:
	if not party.from_reserve(c):
		return false
	Growth.catch_up(c, party.leader().level - 1)
	return true


################################### The Cathedral's Rite #####################################

# What it costs to call someone back, and how sure it is (percent). Both get worse each time.
func rite_cost(c) -> int:
	return Cfg.RITE_GOLD + Cfg.RITE_MORE * c.debts


func rite_odds(c) -> int:
	return Cfg.RITE_ODDS[mini(c.debts, Cfg.RITE_ODDS.size() - 1)]


# roll: 0 to 100. True = they are back. False = ash: gone for good, only their things are left.
func rite(c, roll: float) -> bool:
	gold -= rite_cost(c)
	if roll < rite_odds(c):
		c.call_back()
		return true
	c.state = "ash"
	for slot in ["armour", "t1", "t2"]:
		if Gear.ITEMS.has(c.gear[slot]):
			stash.append(c.gear[slot])
	fallen.append({"id": c.id, "name": c.name, "cls": c.cls})
	party.remove(c)
	return false


func is_ash(id: String) -> bool:
	return fallen.any(func(f): return f.id == id)


######################################### Save ###############################################

func to_dict() -> Dictionary:
	return {
		"version": Cfg.SAVE_VERSION,
		"party": party.to_dict(),
		"gold": gold,
		"materials": materials,
		"iron": iron,
		"stash": stash.duplicate(),
		"rewinds": rewinds,
		"flags": flags.duplicate(true),
		"fallen": fallen.duplicate(true),
	}


static func from_dict(d: Dictionary):
	var co = load("res://scripts/data/company.gd").new()
	co.party = PartyS.from_dict(d.get("party", {}))
	co.gold = int(d.get("gold", Cfg.START_GOLD))
	co.materials = int(d.get("materials", 0))
	co.iron = int(d.get("iron", 0))
	co.stash = d.get("stash", [])
	co.rewinds = int(d.get("rewinds", Cfg.REWINDS))
	co.flags = d.get("flags", {})
	co.fallen = d.get("fallen", [])
	return co


# Which of the save slots this game is played in, and its file.
static var slot := 1
static var base := Cfg.SAVE_PATH      # tests point this somewhere else

static func slot_path(n: int) -> String:
	return base if n == 1 else base.replace(".json", "_%d.json" % n)


# No path = the slot being played. Written to a new file first and swapped in when it is complete, so a
# crash can never leave half a save. The save before it stays next to it as .bak.
func save(path := "") -> bool:
	var to := path if path != "" else slot_path(slot)
	var good := _write(to)
	if path == "":
		saved.emit(good)
	return good


func _write(to: String) -> bool:
	var f := FileAccess.open(to + ".new", FileAccess.WRITE)
	if f == null:
		return false
	var whole := f.store_string(JSON.stringify(to_dict(), "  "))
	f.close()
	if not whole:
		return false
	if _read(to) != null:                # never keep a broken file as the backup
		DirAccess.copy_absolute(ProjectSettings.globalize_path(to), ProjectSettings.globalize_path(to + ".bak"))
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(to + ".new"), ProjectSettings.globalize_path(to)) == OK


static func has_save(path := "") -> bool:
	return FileAccess.file_exists(path if path != "" else slot_path(slot))


# The saved company, or null if there is none (or it is from the old real-time prologue).
# A save that cannot be read is replaced by its backup.
static func load_saved(path := ""):
	var from := path if path != "" else slot_path(slot)
	if not FileAccess.file_exists(from):
		return null
	var d = _read(from)
	if d == null:
		d = _read(from + ".bak")
	if d == null or int(d.get("version", 0)) != Cfg.SAVE_VERSION:
		return null
	return from_dict(d)


# The file as a Dictionary, or null if it is missing or broken.
static func _read(path: String):
	if not FileAccess.file_exists(path):
		return null
	var j := JSON.new()                  # quiet: a broken file is no reason for an error message
	return j.data if j.parse(FileAccess.get_file_as_string(path)) == OK and j.data is Dictionary and j.data.has("party") else null


# Slots that hold something, the one played last first.
static func used_slots() -> Array:
	var list: Array = range(1, Cfg.SAVE_SLOTS + 1).filter(func(n): return has_save(slot_path(n)))
	list.sort_custom(func(a, b): return FileAccess.get_modified_time(slot_path(a)) > FileAccess.get_modified_time(slot_path(b)))
	return list


# One line for the title screen: who leads this company, and where they are.
func summary() -> String:
	var c = party.leader()
	return "%s, %s, level %d  -  %s" % [c.name, c.class_title(), c.level, _where()]


func _where() -> String:
	match flags.get("stage", ""):
		"village":
			return "The village"
		"forest":
			return "The forest"
		"warning", "raid", "stand", "black", "again":
			return "The raid"
		"trek":
			return "The road to Morrowgard"
	if flags.get("lab", {}).get("on", false):
		return "The Abyss"
	return "The war map" if flags.get("on_map", false) else "Morrowgard"
