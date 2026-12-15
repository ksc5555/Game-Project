extends RefCounted
# The people on a run and what they carry (GDD 3.1, 5.1, 7.4, 10.2 PartyState).
#   members  up to Cfg.PARTY_MAX (leader + 5), each standing in the front or back row
#   reserve  up to Cfg.RESERVE_MAX waiting at the tavern
#   supplies rations, medicine, camp kits, torches
#   needs    hunger, thirst, tiredness for the whole party, as points (stages from Cfg.NEEDS)
#
# road() is one road on the war map: everyone eats a ration (fewer rations = the hungry go
# without), needs rise, stage-2 needs drain health. battle_done() and camp() are the other
# things that move needs. Every call returns a short list of what happened, for the war report.

const Cfg = preload("res://scripts/core/cfg.gd")
const CharS = preload("res://scripts/data/character_data.gd")

var members: Array = []      # CharacterData, in party order
var rows := {}               # member id -> "front" | "back"
var reserve: Array = []      # CharacterData waiting at the tavern
var supplies := {}
var needs := {}              # need -> points (float)


func _init() -> void:
	supplies = Cfg.START_SUPPLIES.duplicate()
	for n in Cfg.NEED_ORDER:
		needs[n] = 0.0


######################################### Roster #############################################

func can_add() -> bool:
	return members.size() < Cfg.PARTY_MAX


# Into the party at their class's default row; false if the party is full.
func add(c) -> bool:
	if not can_add():
		return false
	members.append(c)
	rows[c.id] = c.default_row()
	return true


# To the tavern reserve. Returns false if both reserve slots are taken (the GDD makes the
# player dismiss someone for good first).
func to_reserve(c) -> bool:
	if reserve.size() >= Cfg.RESERVE_MAX or c.is_leader:
		return false
	members.erase(c)
	rows.erase(c.id)
	reserve.append(c)
	return true


func from_reserve(c) -> bool:
	if not can_add() or not c in reserve:
		return false
	reserve.erase(c)
	return add(c)


# Gone for good (dismissed from the reserve, or turned to ash). The leader can never go.
func remove(c) -> bool:
	if c.is_leader:
		return false
	members.erase(c)
	reserve.erase(c)
	rows.erase(c.id)
	return true


func leader():
	for c in members:
		if c.is_leader:
			return c
	return null


func find(id: String):
	for c in members + reserve:
		if c.id == id:
			return c
	return null


func row_of(c) -> String:
	return rows.get(c.id, c.default_row())


func set_row(c, row: String) -> void:
	rows[c.id] = row


func toggle_row(c) -> void:
	rows[c.id] = "back" if row_of(c) == "front" else "front"


# Members in one row, in party order. Only the living fight.
func in_row(row: String, living_only := true) -> Array:
	var out: Array = []
	for c in members:
		if row_of(c) == row and (c.alive() or not living_only):
			out.append(c)
	return out


func living() -> Array:
	return members.filter(func(c): return c.alive())


func wiped() -> bool:
	return living().is_empty()


######################################### Needs ##############################################

# 0 normal, 1 first stage, 2 second stage.
func stage(need: String) -> int:
	var at: Array = Cfg.NEEDS[need].at
	var p: float = needs[need]
	if p >= float(at[1]):
		return 2
	if p >= float(at[0]):
		return 1
	return 0


func stage_name(need: String) -> String:
	return Cfg.NEEDS[need].stages[stage(need)]


# Product of the current need stages' multipliers for a stat (read by the battle).
func need_mult(stat: String) -> float:
	var m := 1.0
	for n in Cfg.NEED_ORDER:
		var e: Dictionary = Cfg.NEED_EFFECTS[n][stage(n)]
		m *= float(e.get(stat, 1.0))
	return m


# Rations the party eats on one road: 1 each, more for races that eat more (beastfolk).
func ration_cost() -> int:
	var total := 0.0
	for c in living():
		total += float(Cfg.RACES[c.race].mods.get("eat", 1.0))
	return int(ceil(total))


func _raise(add: Dictionary) -> void:
	for n in add:
		needs[n] = maxf(0.0, float(needs[n]) + float(add[n]))


# One road travelled. Returns lines for the report.
func road() -> Array:
	var notes: Array = []
	var before := _stages()
	_raise(Cfg.ROAD_NEEDS)
	var cost := ration_cost()
	if cost > 0:
		var eaten := mini(cost, int(supplies.rations))
		supplies.rations = int(supplies.rations) - eaten
		# Easing scales with how much of the party ate.
		var share := float(eaten) / float(cost)
		var eased := {}
		for n in Cfg.RATION_EASES:
			eased[n] = -float(Cfg.RATION_EASES[n]) * share
		_raise(eased)
		if eaten < cost:
			notes.append("Rations ran short: %d of %d ate." % [eaten, cost])
	_stage2_drain(notes)
	_report_stages(before, notes)
	return notes


# After a battle: thirst and tiredness rise.
func battle_done() -> Array:
	var notes: Array = []
	var before := _stages()
	_raise(Cfg.BATTLE_NEEDS)
	_report_stages(before, notes)
	return notes


# Camping (GDD 5.4): uses a camp kit and a ration each; meets basic needs and eases stress.
# It does not mend injuries. Returns false (and changes nothing) without a camp kit.
func camp() -> bool:
	if int(supplies.camp_kits) <= 0:
		return false
	supplies.camp_kits = int(supplies.camp_kits) - 1
	var cost := ration_cost()
	var eaten := mini(cost, int(supplies.rations))
	supplies.rations = int(supplies.rations) - eaten
	needs.tiredness = 0.0
	if eaten == cost:
		needs.hunger = 0.0
		needs.thirst = 0.0
	for c in living():
		c.gain_mind(Cfg.MIND_GAIN.camp)
	return true


# A hub: everyone fed, watered and rested (supplies are bought, not used, there).
func rest_at_hub() -> void:
	for n in Cfg.NEED_ORDER:
		needs[n] = 0.0
	for c in living():
		c.restore()


# Field treatment: one medicine per wounded person, until it runs out.
func treat_wounded() -> int:
	var n := 0
	for c in living():
		if int(supplies.medicine) <= 0:
			break
		if c.injuries.values().has("untreated"):
			c.treat()
			supplies.medicine = int(supplies.medicine) - 1
			n += 1
	return n


func _stages() -> Dictionary:
	var d := {}
	for n in Cfg.NEED_ORDER:
		d[n] = stage(n)
	return d


func _report_stages(before: Dictionary, notes: Array) -> void:
	for n in Cfg.NEED_ORDER:
		if stage(n) != before[n]:
			notes.append("The party is now %s." % stage_name(n).to_lower())


# Stage 2 hunger or thirst: health slowly drains, but never kills (5.1).
func _stage2_drain(notes: Array) -> void:
	if stage("hunger") < 2 and stage("thirst") < 2:
		return
	for c in living():
		var loss := maxi(1, int(c.max_hp() * Cfg.STAGE2_HP_DRAIN))
		c.hp = maxi(1, c.hp - loss)
	notes.append("Hunger and thirst wear the party down.")


######################################### Save ###############################################

func to_dict() -> Dictionary:
	return {
		"members": members.map(func(c): return c.to_dict()),
		"rows": rows.duplicate(),
		"reserve": reserve.map(func(c): return c.to_dict()),
		"supplies": supplies.duplicate(),
		"needs": needs.duplicate(),
	}


static func from_dict(d: Dictionary):
	var p = load("res://scripts/data/party_state.gd").new()
	for m in d.get("members", []):
		p.members.append(CharS.from_dict(m))
	for m in d.get("reserve", []):
		p.reserve.append(CharS.from_dict(m))
	p.rows = d.get("rows", {}).duplicate()
	for k in d.get("supplies", {}):
		p.supplies[k] = int(d.supplies[k])
	for k in d.get("needs", {}):
		p.needs[k] = float(d.needs[k])
	return p
