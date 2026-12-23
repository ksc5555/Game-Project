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
# save() / load_saved() write and read Cfg.SAVE_PATH as JSON. The world map, hubs and Abyss
# state will join this file as those phases are built.

const Cfg = preload("res://scripts/core/cfg.gd")
const CharS = preload("res://scripts/data/character_data.gd")
const PartyS = preload("res://scripts/data/party_state.gd")
const Gear = preload("res://scripts/data/gear.gd")
const Growth = preload("res://scripts/data/growth.gd")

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


func save(path := Cfg.SAVE_PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "  "))
	return true


static func has_save(path := Cfg.SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


# The saved company, or null if there is none (or it is from the old real-time prologue).
static func load_saved(path := Cfg.SAVE_PATH):
	if not FileAccess.file_exists(path):
		return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (d is Dictionary) or int(d.get("version", 0)) != Cfg.SAVE_VERSION:
		return null
	return from_dict(d)
