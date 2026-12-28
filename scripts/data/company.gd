extends RefCounted
# The whole company: everything that persists between runs and between both campaigns
# (GDD 2.1, 9.2). One object, one save file.
#   party     PartyState: members, rows, reserve, supplies, needs
#   gold      the one shared treasury (GDD 5.1)
#   flags     story flags: the choices made, the war and the Abyss
#   fallen    the dead whose bodies were not brought home, for the record
#
# Saves of older versions are brought up to date by save_steps.gd. Before the first save after an update, the old
# file is set aside as .old.
# save() / load_saved() write and read JSON. There are Cfg.SAVE_SLOTS slots; CompanyS.slot is the one in play.

const Cfg = preload("res://scripts/core/cfg.gd")
const CharS = preload("res://scripts/data/character_data.gd")
const PartyS = preload("res://scripts/data/party_state.gd")
const Gear = preload("res://scripts/data/gear.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Deaths = preload("res://scripts/data/deaths.gd")
const Steps = preload("res://scripts/data/save_steps.gd")

signal saved(good: bool)            # after every save of the game itself

var party
var gold := Cfg.START_GOLD
var iron := 0                       # demon iron, for the smithy
var stash: Array = []               # equipment nobody wears (item ids, scripts/data/gear.gd)
var flags := {}
var fallen: Array = []
var kept := {}                      # the day one can go back to: {when: what it is called, co: the company as it was (to_dict)}
var risen := {}                     # who just reached a new level: id -> the level before (the level-up screen opens; not saved)


func _init() -> void:
	party = PartyS.new()


######################################## Founding ############################################

# How many points the player's own hero starts with.
static func start_points(cls: String) -> int:
	return Cfg.START_POINTS + (Cfg.FREE_POINT if Cfg.RACES[Cfg.CLASSES[cls].race].get("free", false) else 0)


# A new company around the leader from character creation.
#   hero = {name, cls, sex, gift} or, from the creation screen, {name, cls, sex, put {attribute: points}}
static func found(hero: Dictionary):
	var co = load("res://scripts/data/company.gd").new()
	var c = CharS.make("leader", hero.name, hero.cls, hero.sex, hero.get("gift", ""))
	c.is_leader = true
	c.origin = "Villager"
	for d in Cfg.CANDIDATES:             # the same class as somebody in the village: then that is who you are
		if d.at == "village" and d.cls == hero.cls:
			c.origin = d.origin
	if hero.has("put"):                  # what is not spent can be spent later, with L
		c.points = start_points(hero.cls)
		for k in hero.put:
			for i in int(hero.put[k]):
				Growth.spend(c, k)
	co.party.add(c)
	return co


# A founding companion from Cfg.CANDIDATES joins the party (the prologue's chosen villagers).
# Everybody starts at level 1, whenever they join.
# wait = true: they join, but stay at the guild until somebody makes room.
const Doubles = preload("res://scripts/data/doubles.gd")
const FIXED := ["bertram", "jun", "isolde", "anselm", "feldor"]      # the villagers are the hero then (village.gd); nobody can be a lamplighter

# Man or woman: never the same as a hero of the same class, so that no two people look alike.
func sex_of(id: String) -> String:
	for d in Cfg.CANDIDATES:
		if d.id == id:
			var l = party.leader()
			if id in FIXED or l == null or l.cls != d.cls or l.sex != d.sex:
				return d.sex
			return "m" if d.sex == "f" else "f"
	return ""


# The picture that goes with it.
func look_of(id: String, file: String) -> String:
	for d in Cfg.CANDIDATES:
		if d.id == id and sex_of(id) != d.sex:
			return file.replace("_%s.png" % d.sex, "_%s.png" % sex_of(id))
	return file


func add_candidate(id: String, wait := false) -> bool:
	if party.find(id) != null or party.the_dead().any(func(c): return c.id == id):      # nobody joins twice
		return false
	for d in Cfg.CANDIDATES:
		if d.id == id:
			var c = CharS.make(d.id, Doubles.name_of(self, id), d.cls, sex_of(id))
			c.origin = d.origin
			if wait:
				party.reserve.append(c)
				return true
			return party.add(c)
	return false


# From the guild into the party. Nobody learns while waiting: only fights and quests teach.
func call_in(c) -> bool:
	return party.from_reserve(c)


################################### The Cathedral's Rite #####################################

# What it costs to call someone back, and how sure it is (percent). Both get worse each time.
func rite_cost(c) -> int:
	return Cfg.RITE_GOLD + Cfg.RITE_MORE * c.debts


func rite_odds(c) -> int:
	return Cfg.RITE_ODDS[mini(c.debts, Cfg.RITE_ODDS.size() - 1)]


# roll: 0 to 100. True = they are back, and it is paid. False = ash: gone for good, only their things are
# left, and the cathedral takes nothing.
func rite(c, roll: float) -> bool:
	if c.state != "dead":
		return true
	if roll < rite_odds(c):
		gold -= rite_cost(c)
		c.call_back()
		return true
	bury(c)
	return false


# Gone for good: the ones the rite could not bring back, and the dead we let go. Their things stay with us.
func bury(c) -> void:
	c.state = "ash"
	for slot in ["armour", "t1", "t2"]:
		if Gear.ITEMS.has(c.gear[slot]):
			stash.append(c.gear[slot])
	fallen.append({"id": c.id, "name": c.name, "cls": c.cls})
	party.remove(c)


func is_ash(id: String) -> bool:
	return fallen.any(func(f): return f.id == id)


######################################### Save ###############################################

func to_dict() -> Dictionary:
	return {
		"version": Cfg.SAVE_VERSION,
		"game": game(),
		"party": party.to_dict(),
		"gold": gold,
		"iron": iron,
		"stash": stash.duplicate(),
		"flags": flags.duplicate(true),
		"fallen": fallen.duplicate(true),
		"kept": kept,
	}


# The version of the game itself ("0.6.5"); "" inside Godot, where none is built yet.
static func game() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


static func from_dict(d: Dictionary):
	var co = load("res://scripts/data/company.gd").new()
	co.party = PartyS.from_dict(d.get("party", {}))
	co.gold = int(d.get("gold", Cfg.START_GOLD))
	co.iron = int(d.get("iron", 0))
	co.stash = d.get("stash", [])
	co.flags = d.get("flags", {})
	co.fallen = d.get("fallen", [])
	co.kept = d.get("kept", {})
	for c in co.party.members + co.party.reserve:      # saves from when somebody could be just like the hero
		if Doubles.NAMES.has(c.id) and co.party.leader() != null:
			c.name = Doubles.name_of(co, c.id)
			c.sex = co.sex_of(c.id)
	return co


# A day that is remembered: from now on, going back in time leads here.
func keep(when: String) -> void:
	kept = {}
	kept = {"when": when, "co": JSON.parse_string(JSON.stringify(to_dict()))}


# The company on that day. Nothing since then has happened, but the deaths stay counted.
func gone_back():
	var co = from_dict(kept.co.duplicate(true))
	co.kept = kept
	co.flags["deaths"] = Deaths.count(self)
	if flags.has("lessons"):            # what the player learned stays learned
		co.flags["lessons"] = flags.lessons.duplicate()
	return co


# One more death. It is written into the saved game at once, so that nobody can look away from it.
func count_death() -> int:
	flags["deaths"] = Deaths.count(self) + 1
	var d = _read(slot_path(slot))
	if d != null:
		d.flags["deaths"] = flags.deaths
		_write(slot_path(slot), d)
	return flags.deaths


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


func _write(to: String, what := {}) -> bool:
	var f := FileAccess.open(to + ".new", FileAccess.WRITE)
	if f == null:
		return false
	var whole := f.store_string(JSON.stringify(to_dict() if what.is_empty() else what, "  "))
	f.close()
	if not whole:
		return false
	var last = _read(to)
	if last != null and Steps.too_new(last):      # made by a newer game: not ours to write over
		return false
	if last != null and str(last.get("game", "")) != game():      # the first save after an update: the old one is set aside
		DirAccess.copy_absolute(ProjectSettings.globalize_path(to), ProjectSettings.globalize_path(to + ".old"))
	if last != null:                     # never keep a broken file as the backup
		DirAccess.copy_absolute(ProjectSettings.globalize_path(to), ProjectSettings.globalize_path(to + ".bak"))
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(to + ".new"), ProjectSettings.globalize_path(to)) == OK


static func has_save(path := "") -> bool:
	return FileAccess.file_exists(path if path != "" else slot_path(slot))


# The saved company, or null if there is none. A save of an older version is brought up to date first; one that cannot be
# read is replaced by its backup.
static func load_saved(path := ""):
	var from := path if path != "" else slot_path(slot)
	if not FileAccess.file_exists(from):
		return null
	var first = _read(from)
	if first != null and Steps.too_new(first):
		return null
	for d in [first, _read(from + ".bak"), _read(from + ".old")]:
		var good = Steps.bring_up(d)
		if good != null:
			return from_dict(good)
	return null


# Why a slot cannot be opened, for the title screen.
static func why_not(path: String) -> String:
	var d = _read(path)
	return "Made by a newer version of the game. Please update." if d != null and Steps.too_new(d) else "This save cannot be read."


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


# Gone for good, with its backup.
static func delete_slot(n: int) -> void:
	for x in ["", ".bak", ".new", ".old"]:
		if FileAccess.file_exists(slot_path(n) + x):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(n) + x))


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
