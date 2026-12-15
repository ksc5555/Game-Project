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

var party
var gold := Cfg.START_GOLD
var materials := Cfg.START_MATERIALS
var rewinds := Cfg.REWINDS
var flags := {}
var fallen: Array = []


func _init() -> void:
	party = PartyS.new()


######################################## Founding ############################################

# A new company around the leader from character creation.
#   hero = {name, race, cls, kit, sex, preset, gift}
static func found(hero: Dictionary):
	var co = load("res://scripts/data/company.gd").new()
	var c = CharS.make("leader", hero.name, hero.get("race", "human"), hero.cls, hero.get("kit", ""),
		hero.sex, hero.preset, hero.get("gift", ""))
	c.is_leader = true
	c.origin = "Villager"
	co.party.add(c)
	return co


# A founding companion from Cfg.CANDIDATES joins the party (the prologue's chosen villagers).
func add_candidate(id: String) -> bool:
	for d in Cfg.CANDIDATES:
		if d.id == id:
			var c = CharS.make(d.id, d.name, "human", d.cls, d.kit, d.sex, d.preset)
			c.origin = d.origin
			return party.add(c)
	return false


######################################### Save ###############################################

func to_dict() -> Dictionary:
	return {
		"version": Cfg.SAVE_VERSION,
		"party": party.to_dict(),
		"gold": gold,
		"materials": materials,
		"rewinds": rewinds,
		"flags": flags.duplicate(true),
		"fallen": fallen.duplicate(true),
	}


static func from_dict(d: Dictionary):
	var co = load("res://scripts/data/company.gd").new()
	co.party = PartyS.from_dict(d.get("party", {}))
	co.gold = int(d.get("gold", Cfg.START_GOLD))
	co.materials = int(d.get("materials", 0))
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
