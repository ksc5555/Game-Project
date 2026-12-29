extends RefCounted
# The people on a run and what they carry (GDD 2.1, 4.1, 5.1).
#   members  up to Cfg.PARTY_MAX (leader + 4), each standing in the front or back row
#   reserve  up to Cfg.RESERVE_MAX waiting at the guild, with their level and their things
#   supplies rations, medicine, camp kits, torches
#   needs    hunger, thirst, tiredness for the whole party, as points (stages from Cfg.NEEDS)
#
# road() is one road on the war map: everyone eats a ration (fewer rations = the hungry go
# without), needs rise, stage-2 needs drain health. battle_done() and camp() are the other
# things that move needs. Every call returns a short list of what happened, for the war report.

const Cfg = preload("res://scripts/core/cfg.gd")
const Skills = preload("res://scripts/data/skills.gd")
const CharS = preload("res://scripts/data/character_data.gd")

var members: Array = []      # CharacterData, in party order
var rows := {}               # member id -> "front" | "back"
var reserve: Array = []      # CharacterData waiting at the guild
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
	rows[c.id] = room(c.default_row())
	members.append(c)
	return true


# To wait at the guild. False if there is no place left.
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


# Where somebody new stands: in the row they like, or in the other one if theirs is full and that has more room.
func room(row: String) -> String:
	var other := "back" if row == "front" else "front"
	return other if in_row(row).size() >= Cfg.ROW_FULL and in_row(other).size() < in_row(row).size() else row


func toggle_row(c) -> void:
	rows[c.id] = "back" if row_of(c) == "front" else "front"


# Members in one row, in party order. Only the living fight.
func in_row(row: String, living_only := true) -> Array:
	var out: Array = []
	for c in members:
		if row_of(c) == row and ((c.alive() and c.away == 0) or not living_only):
			out.append(c)
	return out


# Who is with us, and alive.
func living() -> Array:
	return members.filter(func(c): return c.alive() and c.away == 0)


# Who ran away from a fight; and everybody is back again (their names).
func runaways() -> Array:
	return members.filter(func(c): return c.alive() and c.away != 0)


func all_back() -> Array:
	var names: Array = runaways().map(func(c): return c.name)
	for c in runaways():
		c.come_back()
	return names


func the_dead() -> Array:
	return members.filter(func(c): return c.state == "dead")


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


# One screen of a road walked for the first time ("forest" or "trek"). Nobody eats by
# themselves here: the player opens the pack.
func walked(road_kind: String) -> Array:
	var notes: Array = []
	var before := _stages()
	_raise(Cfg.WALK_NEEDS[road_kind])
	_stage2_drain(notes)
	_report_stages(before, notes)
	return notes


# A meal for everyone: one ration each. With too few, nobody eats.
func eat() -> bool:
	if int(supplies.rations) < ration_cost() or float(needs.hunger) <= 0.0:
		return false
	supplies.rations = int(supplies.rations) - ration_cost()
	_raise({"hunger": -Cfg.MEAL_EASES})
	return true


# One waterskin passed round.
func drink() -> bool:
	if int(supplies.water) <= 0 or float(needs.thirst) <= 0.0:
		return false
	supplies.water = int(supplies.water) - 1
	_raise({"thirst": -Cfg.DRINK_EASES})
	return true


func ease_need(need: String, amount: float) -> void:
	_raise({need: -amount})


# 0..1, how much is gone of someone's Mind; and of whoever is worst off.
static func stress_of(c) -> float:
	return 1.0 - float(c.mind) / maxf(1.0, c.max_mind())


func stress() -> float:
	var v := 0.0
	for c in living():
		v = maxf(v, stress_of(c))
	return v


static func stress_stage(v: float) -> int:
	return 2 if v >= Cfg.STRESS_AT[1] else (1 if v >= Cfg.STRESS_AT[0] else 0)


func wounded() -> Array:
	return living().filter(func(c): return c.injuries.values().has("untreated"))


# After a battle: thirst and tiredness rise.
func battle_done() -> Array:
	var notes: Array = []
	var before := _stages()
	_raise(Cfg.BATTLE_NEEDS)
	for c in runaways():
		c.away = c.away - 1 if c.away > 1 else c.READY
	_report_stages(before, notes)
	return notes


# A hub: everyone fed, watered and rested (supplies are bought, not used, there).
func rest_at_hub() -> void:
	all_back()
	for n in Cfg.NEED_ORDER:
		needs[n] = 0.0
	for c in living():
		c.restore()


# Back inside the walls: soup and water at the gate, but no bed (that is the tavern's).
func rest_from_road() -> void:
	needs.hunger = 0.0
	needs.thirst = 0.0


# Would a bottle of medicine help them? Whoever ran away can't be given one.
func needs_medicine(c) -> bool:
	return c.alive() and c.away == 0 and (c.hp < c.max_hp() or c.injuries.values().has("untreated"))


# One bottle, outside a fight: it heals as much as in one, and binds their wounds. Returns the health they got back.
func use_medicine(c) -> int:
	if int(supplies.medicine) <= 0 or not needs_medicine(c):
		return 0
	supplies.medicine = int(supplies.medicine) - 1
	var before: int = c.hp
	c.treat()                           # first: a bound wound takes less from the most they can have
	c.heal(int(Skills.ITEMS.medicine.heal))
	return c.hp - before


func _stages() -> Dictionary:
	var d := {}
	for n in Cfg.NEED_ORDER:
		d[n] = stage(n)
	return d


func _report_stages(before: Dictionary, notes: Array) -> void:
	for n in Cfg.NEED_ORDER:
		if stage(n) != before[n]:
			var e := effects(n, stage(n))
			notes.append("The party is now %s%s." % [stage_name(n).to_lower(), "" if e.is_empty() else ": " + ", ".join(e)])


# What a stage of a need does to everybody, in words, straight from the rules (Cfg.NEED_EFFECTS).
static func effects(n: String, st: int) -> Array:
	var e: Dictionary = Cfg.NEED_EFFECTS[n][st]
	var w: Array = []
	for k in [["phys_dmg", "%d%% less damage"], ["max_stamina", "%d%% less Stamina"], ["max_mana", "%d%% less Mana, Faith and Qi"], ["speed", "%d%% less Speed"],
			["accuracy", "%d%% less Accuracy"], ["evasion", "%d%% less Dodge"], ["stamina_regen", "%d%% slower recovery" if e.has("mana_regen") else "%d%% slower Stamina recovery"]]:
		if e.has(k[0]):
			w.append(k[1] % roundi((1.0 - float(e[k[0]])) * 100.0))
	if e.has("spell_cost"):
		w.append("magic costs %d%% more" % roundi((float(e.spell_cost) - 1.0) * 100.0))
	if e.has("lose_turn"):
		w.append("%d%% chance to lose a turn" % roundi(float(e.lose_turn) * 100.0))
	if e.has("stress"):
		w.append("%d%% more stress" % roundi((float(e.stress) - 1.0) * 100.0))
	return w


# What a need (or "stress") does to the party now: "Hungry: 15% less damage, ...", or "" while all is well.
func burden(n: String) -> String:
	if n == "stress":
		var k := stress_stage(stress())
		return "" if k == 0 else "%s: %d%% less damage, and %s." % [Cfg.STRESS_STAGES[k], roundi((1.0 - Cfg.STRESS_DMG[k]) * 100.0), "may panic or run away" if k == 2 else "misses more often"]
	return "" if stage(n) == 0 else "%s: %s." % [stage_name(n), ", ".join(effects(n, stage(n)))]


# Stage 2 hunger or thirst: health slowly drains, but never kills (GDD 4.1).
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
	var seen := []                      # a damaged save may hold somebody twice: the first one counts
	for list in [p.members, p.reserve]:
		for c in list.duplicate():
			if c.id in seen:
				list.remove_at(list.rfind(c))
			else:
				seen.append(c.id)
	p.rows = d.get("rows", {}).duplicate()
	for k in d.get("supplies", {}):
		p.supplies[k] = int(d.supplies[k])
	for k in d.get("needs", {}):
		p.needs[k] = float(d.needs[k])
	return p
