extends RefCounted
# The rules of the turn-based battle (GDD 3.1 to 3.6), without any picture: who is next, who can
# be reached, what a blow does. battle.gd shows what happens here; tests run it on its own.
#
#   units      one Dictionary per fighter (see _hero, _foe). hp 0 = down.
#   order      turn order of this round, fastest first (Speed, with a little chance)
#   act(...)   does one command and returns what happened: [{on, dmg, miss, crit, heal, stun, ...}]

const Cfg = preload("res://scripts/core/cfg.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Skills = preload("res://scripts/data/skills.gd")

const DEFEND := 0.5                 # x damage while defending; shields do better
const DEFEND_SHIELD := 0.35
const GUARD_TAKEN := 0.58            # x damage for someone taking the blows for the others
const REST := 3                     # Stamina back every turn
const REST_DEFEND := 6              # more when defending
const WEAK := 0.65                  # x damage of someone weakened
const LONGER := 1                    # turns more for whatever a demon does to one of us (a stun is still one lost turn)
const LASTS := 2                     # turns: strength, softer blows, broken armour, the lantern light
const EDGE := 1.35                  # x damage of someone strengthened (or in a rage)
const SOAKED := 1.1               # x harm of the next blow on somebody who is wet through

var party                           # PartyState, for supplies and needs
var units: Array = []
var order: Array = []
var round_no := 0
var hold := 0                       # it is enough to last this many rounds (0 = beat them all)
var solo := false                   # a duel: only the leader fights
var mild := 0                       # the first fight: before this round the demons only strike, and leave nothing behind
var sure_flasks := false            # the first fight: whatever the alchemist throws hits, and burns
var opens := false                  # the lesson about ailments: the first sharp blow that lands on one of us leaves a cut
var doomed := false                 # nobody wins this one: it ends when the leader falls
var rng := RandomNumberGenerator.new()
var lit := false                    # a torch burns that can be put out (the Abyss)
var snuffed := false                # ... and somebody did
var eaten := 0                      # squares of light the moths have had from the torch
var prowlers: Array = []            # who may come out of the dark while no torch burns (the Abyss, never beside a boss)
var came: Array = []                # ... and who did
var joined: Array = []              # who came running just now (the battle takes them off this list)
var _made := {}                     # move -> the round somebody last did it in
var _size := 1.0                    # how tough this fight was made
var last_used := {}                 # the last blow a hero struck, for those who borrow it

# TRAITS: what only one class can do (Cfg.CLASSES "trait" says it in words; the numbers must agree).
const OATH := 0.9                   # oathsworn: x harm to everyone else while they stand
const FIRST_BOLT := 1.3             # arbalister: against somebody unhurt
const LAST_LIGHT := 1.3             # dawnpriest: mending somebody below half
const SHARP_EYE := 2.0              # archer: a critical hit (others: CRITICAL)
const CRITICAL := 1.5
const LAST_BLOW := 1.4              # runesmith: against somebody below half
const SHELL := 0.9                 # tidespear: x every blow
const UNSEEN := 0.45                # stalker: how often a demon that picked them really goes for them
const OX_BLOOD := 1.25              # monk: below half health
const OX_CALM := 0.5                # monk: x the stress of a heavy blow
const QUICK_FEET := 20.0            # ninja: more dodge
const BEADS := 5                    # beadkeeper: so many beads on the string
const LONG_THROW := 1.25            # slinger: against the back row
#   and in their places: alchemist (burns longer), arcanist (stun weakens), shieldbearer (no stun, and a friend's
#   panic does not reach them: _nerve), talisman (the first
#   blow tears a charm), beadkeeper (counts blows, _blow), druid and lamplighter (heal every turn), tidecaller (soaks)

const IN_THE_DARK := 0.88           # x accuracy of the party once its torch is out
const DARK_ROUND := 1               # without a torch: stress for everyone, each new round
const PROWL := 0.25                 # without a torch: how likely something joins the fight, each new round ...
const PROWL_MOST := 2               # ... this many in one fight at most
const BORROWED := 0.7               # a borrowed blow is a weaker one
const BEAT := 0.12                  # each drumbeat: this much more harm by the others ...
const BEATS := 3                    # ... this many times at most
const DREAM := 3                    # calm a bad dream takes every turn
const PACK := 4                     # there is room for so many monsters
const MURMUR := 3                   # every so many rounds the Unremembered speaks to everyone


######################################### Setup ##############################################

func begin(party_, foe_ids: Array, guests: Array, ease := 1.0, solo_ := false) -> void:   # ease: the demons' toughness (the war map: Skills.MAP_EASE)
	party = party_
	solo = solo_
	rng.randomize()
	var places := {}                    # a guest looks for room, too (a row of three is full)
	for g in guests:
		places[g] = Skills.GUESTS[g].row if solo else party.room(Skills.GUESTS[g].row)
	for row in ["front", "back"]:
		for g in guests:
			if row == places[g] and row == Skills.GUESTS[g].row:
				units.append(_guest(g))
		for c in party.in_row(row):
			if c.is_leader or not solo:
				units.append(_hero(c, row))
		for g in guests:                # sent over from the other row: behind those who like it here
			if row == places[g] and row != Skills.GUESTS[g].row:
				units.append(_guest(g).merged({"row": row}, true))
	units = units.slice(0, Cfg.PARTY_MAX + maxi(Cfg.STORY_SPOT, guests.size()))
	var k: float = Skills.SCALE[clampi(units.size() - guests.size(), 1, 5)] * ease
	_size = k
	for id in foe_ids:
		var f := _foe(id)
		f.turns = 0 if Skills.FOES[id].get("terror", false) else rng.randi() % 2      # not all in step
		if Skills.FOES[id].get("fixed", false):
			doomed = true
			units.append(f)
			continue
		f.max_hp = int(round(f.max_hp * k * float(Skills.FOES[id].get("more", {}).get(units.filter(func(u): return not u.foe).size() - guests.size(), 1.0))))
		f.hp = f.max_hp
		f.atk *= k * float(Skills.FOES[id].get("harder", {}).get(units.filter(func(u): return not u.foe).size() - guests.size(), 1.0))
		units.append(f)
	if foe_ids.any(func(id): return Skills.FOES[id].get("terror", false)):
		for u in living(false):
			_dread(u, Cfg.MIND_LOSS.terror)


func _hero(c, row: String) -> Dictionary:
	var d: Dictionary = c.class_def()
	var atk: float = c.power()
	if d.get("two_hand", false) and c.has_flag("no_two_hand"):
		atk *= 0.5
	var u := {"who": c, "id": c.id, "name": c.name, "cls": c.cls, "foe": false, "row": row, "reach": d.get("reach", false),
		"hp": c.hp, "max_hp": c.max_hp(), "pool": c.magic if c.magic_pool() != "" else c.stamina,
		"max_pool": int(c.max_magic() * party.need_mult("max_mana")) if c.magic_pool() != "" else int(c.max_stamina() * party.need_mult("max_stamina")),
		"mind": c.mind, "max_mind": c.max_mind(),
		"pool_name": c.magic_name() if c.magic_pool() != "" else "Stamina",
		"rest": 1.0 if c.magic_pool() != "" else float(Cfg.RACES[c.race].mods.get("stamina_regen", 1.0)),
		"atk": atk * party.need_mult("phys_dmg"), "def": c.defence(), "acc": c.accuracy() * party.need_mult("accuracy"),
		"eva": c.evasion() * party.need_mult("evasion"), "spd": c.speed() * party.need_mult("speed"),
		"crit": c.crit(), "skill": c.skill(), "grow": Growth.skill(c.level), "bark": clampi(2 + int((c.attr("end") - Cfg.ATTR_BASE) / 2.0), 2, 5), "mends": 1.0 + Cfg.MIGHT * (c.attr("int") - Cfg.ATTR_BASE), "firm": 1.0 + Cfg.MIGHT * (c.attr("wil") - Cfg.ATTR_BASE),
		"resist": clampf(Cfg.RESIST * c.attr("wil"), 0.0, Cfg.RESIST_MOST),
		"shield": d.get("shield", false) and not c.has_flag("no_shield")}.merged(_clean())
	u.pool = mini(u.pool, u.max_pool)
	if c.cls == "ninja":
		u.eva += QUICK_FEET
	if c.cls == "shieldbearer":
		u.safe = ["stun"]
	u.paper = c.cls == "talisman"
	u.out = c.hp <= 0                   # went down in an earlier wave, bandaged but not back up
	return u


func _guest(id: String) -> Dictionary:
	var g: Dictionary = Skills.GUESTS[id].duplicate()
	var all: Array = party.living()
	var level: float = all.reduce(func(n, c): return n + c.level, 0.0) / maxf(1.0, all.size())
	for k in g.get("grows", {}):
		g[k] = g[k] + g.grows[k] * (level - 1.0)
	g.hp = int(round(g.hp))
	g.stamina = int(round(g.stamina))
	return {"who": null, "id": id, "name": g.name, "cls": g.cls, "foe": false, "row": g.row, "reach": g.reach,
		"hp": g.hp, "max_hp": g.hp, "pool": g.stamina, "max_pool": g.stamina, "pool_name": "Stamina", "rest": 1.0, "mind": 40, "max_mind": 40,
		"atk": float(g.atk), "def": float(g.def), "acc": float(g.acc), "eva": float(g.eva), "spd": float(g.spd),
		"crit": 6.0, "skill": 2, "grow": Growth.skill(int(level)), "mends": 1.0, "firm": 1.05, "resist": 0.2, "shield": false}.merged(_clean())


func _foe(id: String) -> Dictionary:
	var g: Dictionary = Skills.FOES[id]
	return {"who": null, "id": id, "name": g.name, "cls": "", "foe": true, "row": g.row, "reach": g.reach,
		"hp": g.hp, "max_hp": g.hp, "pool": 0, "max_pool": 0, "pool_name": "", "rest": 0.0, "mind": 1, "max_mind": 1,
		"atk": float(g.atk), "def": float(g.def), "acc": float(g.acc), "eva": float(g.eva), "spd": float(g.spd),
		"crit": 4.0, "skill": 0, "grow": 1.0, "mends": 1.0, "firm": 1.0, "resist": float(Skills.STURDY.get(id, 0.0)), "shield": false}.merged(_clean())


func _clean() -> Dictionary:
	return {"defend": false, "guard": false, "covers": {}, "raised_one": false, "counter": 0.0, "stun": false, "poison": 0, "poison_t": 0, "ward": 0, "ward_t": 0, "lift": 1.0, "soak": 0,
		"weak_t": 0, "brittle": false, "edge_t": 0, "bare": 0, "bare_t": 0, "wounds": [], "bleed": BLEED, "dead": false, "out": false, "use": 0, "item": "medicine", "beat": 0, "raised": false,
		"turns": 0, "plan": "", "mark": {}, "blow": 0.0, "called": false, "cut": 0, "cut_t": 0, "burn": 0, "burn_t": 0, "dream_t": 0, "mute_t": 0, "shown_t": 0, "hunted_t": 0, "regrow": 0, "regrow_t": 0, "safe": [], "paper": false, "beads": 0, "again": 0}


######################################### Turns ##############################################

func living(foe: bool) -> Array:
	return units.filter(func(u): return u.foe == foe and u.hp > 0)


# "" while it goes on, else "won" or "lost". When the leader falls it is over, whoever else still stands.
func result() -> String:
	if units.any(func(u): return _leads(u) and u.hp <= 0):
		return "lost"
	if doomed:
		return ""
	if living(true).is_empty():
		return "won"
	if living(false).is_empty():
		return "lost"
	return "won" if hold > 0 and round_no >= hold and order.all(func(u): return u.hp <= 0) else ""


# The kinds of demon that were killed.
func slain() -> Array:
	return units.filter(func(u): return u.foe and u.hp <= 0).map(func(u): return u.id)


# On the war map and in the Abyss a companion on the ground bleeds: medicine gets
# them up again (weak: a third of what it mends), and nothing else does. But after BLEED new rounds it is too late. The leader does not bleed:
# falling is death (result). The people of the story never die this way, and nobody does in the prologue.
const BLEED := 3
const STUN_SKILL := 0.02           # each point of the attribute they strike with: this much more likely to stun
const OPEN := 1.25                  # x harm to somebody who is stunned
const FESTER := 6                  # poison in our own people grows by one a turn, up to this
const VENOM := 0.5                  # poison: more each turn for every such point
const LIFTED := 3
const SHOWN := 1.3                 # x harm to somebody who stands in the lantern light; and nobody misses them
const LIMBS := 3                   # what a lamplighter grows back every turn
var mortal := false
var gone: Array = []                    # who died just now (the battle takes them off this list)


func bleeds(u: Dictionary) -> bool:
	return mortal and u.who != null and not u.foe and not u.dead and not u.out and u.hp <= 0 and not _leads(u)


func _bleed_out() -> void:
	for u in units:
		if bleeds(u):
			u.bleed -= 1
			if u.bleed <= 0:
				u.dead = true
				gone.append(u)


# On the ground, but not beyond help. Nobody gets up again while the black knight stands there.
func helpable() -> Array:
	return [] if doomed else units.filter(func(u): return not u.foe and u.hp <= 0 and not u.dead)


func dead() -> Array:
	return units.filter(func(u): return u.dead)


# Our own who are on the ground, or were until the others helped them up.
var helped: Array = []
func fallen() -> Array:
	return helped if not helped.is_empty() else units.filter(func(u): return not u.foe and u.hp <= 0)


func _leads(u: Dictionary) -> bool:
	return u.who != null and u.who.is_leader


# The next one to act. Starts a new round when everyone has had a turn.
func next() -> Dictionary:
	while true:
		if order.is_empty():
			round_no += 1
			_bleed_out()
			var roll := {}
			for i in units.size():
				roll[i] = units[i].spd + rng.randf() * 3.0
			var idx: Array = range(units.size())
			idx.sort_custom(func(a, b): return roll[a] > roll[b])
			order = idx.map(func(i): return units[i])
			order += order.filter(func(x): return x.get("rage", false) and x.hp > 0)      # once more, at the end of the round
			if snuffed and round_no > 1:
				for x in living(false):
					_dread(x, DARK_ROUND)
			_prowl()
		var u: Dictionary = order.pop_front()
		if u.hp > 0:
			return u
	return {}


# No torch, and something in the dark has heard us. It acts from the next round on.
func _prowl() -> void:
	if prowlers.is_empty() or not snuffed or round_no < 2 or came.size() >= PROWL_MOST:
		return
	var there := living(true).size()
	if there == 0 or there >= PACK or rng.randf() >= PROWL:
		return
	came.append(prowlers[rng.randi() % prowlers.size()])
	_run_in(came[-1])


# One more demon, as tough as the others of this fight.
func _run_in(id: String) -> void:
	var f := _foe(id)
	f.max_hp = int(round(f.max_hp * _size))
	f.hp = f.max_hp
	f.atk *= _size
	units.append(f)
	joined.append(f)


# What happens as someone's turn starts: poison bites, guards drop, breath comes back.
# lose = true: they are stunned and do nothing.
func start_turn(u: Dictionary) -> Dictionary:
	var out := {"poison": 0, "lose": u.stun, "word": "stunned" if u.stun else ""}
	if u.stun:                                  # a stunned arm lets the blade sink
		u.raised = false
	u.stun = false
	u.defend = false
	u.guard = false
	u.covers = {}
	u.counter = 0.0
	if u.poison_t > 0:
		out.poison = _gnaw(u, u.poison)
		u.hp -= out.poison
		if u.foe:
			u.poison_t -= 1
		elif u.poison < FESTER:                 # in us it stays until somebody cures it, and it gets worse
			u.poison += 1
		if u.poison_t == 0:                     # the next poison starts afresh
			u.poison = 0
	if u.cut_t > 0 and u.hp > 0:
		u.cut_t -= 1
		out["cut"] = _gnaw(u, u.cut)
		u.hp -= out.cut
		if u.cut_t == 0:
			u.cut = 0
	if u.burn_t > 0 and u.hp > 0:
		u.burn_t -= 1
		out["burn"] = _gnaw(u, u.burn)
		u.hp -= out.burn
		if u.burn_t == 0:
			u.burn = 0
	if u.dream_t > 0 and u.hp > 0:
		u.dream_t -= 1
		_dread(u, DREAM)
		out["dream"] = true
	if u.ward_t > 0:
		u.ward_t -= 1
		if u.ward_t == 0:
			u.ward = 0
			u.lift = 1.0
	if u.bare_t > 0:
		u.bare_t -= 1
		if u.bare_t == 0:
			u.bare = 0
	if u.cls == "druid" and u.hp > 0:           # the living cloak
		u.hp = mini(u.max_hp, u.hp + roundi(u.bark * u.grow))
	if u.cls == "lamplighter" and u.hp > 0:     # axolotls heal while they walk
		u.hp = mini(u.max_hp, u.hp + roundi(LIMBS * u.grow))
	if u.regrow_t > 0 and u.hp > 0:
		u.regrow_t -= 1
		out["grown"] = mini(u.regrow, u.max_hp - u.hp)
		u.hp += out.grown
	if out.has("cut") and not u.foe and u.hp > 0:
		_dread(u, _loss("cut"))
	u.pool = mini(u.max_pool, u.pool + int(round(REST * u.rest * _breath(u))))
	if u.hp > 0 and not u.foe and not out.lose:
		_nerve(u, out)
	if u.foe:
		u.plan = "" if out.lose or u.hp <= 0 else _plan(u)
	return out


# What a cure ends (Skills.ITEMS "ends", a skill's "cures"). With keep they are safe from it for the rest of the fight.
func _cure(x: Dictionary, what: Array, keep := false) -> void:
	for e in what:
		if e == "stun":
			x.stun = false
		else:
			x[e + "_t"] = 0
			if e in ["poison", "cut", "burn"]:
				x[e] = 0
		if keep and not e in x.safe:
			x.safe.append(e)


func _spared(x: Dictionary, what: String, out: Dictionary) -> bool:
	if not what in x.safe:
		return false
	if not out.has("word"):
		out["word"] = "protected"
	return true


# Poison, a cut or fire: how much it takes. In the fight that cannot be won only the knight's sword ends it.
func _gnaw(u: Dictionary, n: int) -> int:
	return mini(u.hp - 1 if doomed else u.hp, n)


# How well strength comes back when hungry or thirsty.
func _breath(u: Dictionary) -> float:
	return 1.0 if u.foe else party.need_mult("stamina_regen" if u.pool_name == "Stamina" else "mana_regen")


# Weakness and strength wear off after their own turns.
# Retreat: everybody runs, or nobody. Faster people get away more easily, and every try makes the next one easier.
const RUN := 0.65                   # at the same speed as the foes
const RUN_SPEED := 0.05             # for every point of speed between us
const RUN_AGAIN := 0.2
var tries := 0

func run_chance() -> float:
	if doomed or units.any(func(u): return u.foe and Skills.FOES[u.id].get("kneels", false)):      # nobody outruns the black knight
		return 0.0
	var mean := func(them: Array) -> float: return them.reduce(func(n, u): return n + float(u.spd), 0.0) / maxi(1, them.size())
	return clampf(RUN + RUN_SPEED * (mean.call(living(false)) - mean.call(living(true))) + RUN_AGAIN * tries, 0.2, 0.95)


# They strike at our backs as we run: everybody standing is hurt, but nobody falls to it.
const BACKS := 0.15
func parting_blow() -> Array:
	var hit: Array = []
	for u in living(false):
		var n := mini(u.hp - 1, int(ceilf(u.max_hp * BACKS)))
		u.hp -= n
		hit.append([u, n])
	return hit


func run() -> bool:
	var away: bool = rng.randf() < run_chance()
	tries += 1
	return away


func end_turn(u: Dictionary) -> void:
	u.weak_t = maxi(0, u.weak_t - 1)
	u.edge_t = maxi(0, u.edge_t - 1)
	u.mute_t = maxi(0, u.mute_t - 1)
	u.shown_t = maxi(0, u.shown_t - 1)
	u.hunted_t = maxi(0, u.hunted_t - 1)
	u.again = 0


# Exhausted people may nod off; people at the end of their nerves panic, rage or find resolve.
func _nerve(u: Dictionary, out: Dictionary) -> void:
	if party.stage("tiredness") == 2 and rng.randf() < float(Cfg.NEED_EFFECTS.tiredness[2].lose_turn):
		out.lose = true
		out.word = "too tired"
		return
	if stress_stage(u) < 2 or rng.randf() >= Cfg.NERVE_CHANCE:
		return
	if mortal and not doomed and ran.is_empty() and u.who != null and not _leads(u) and rng.randf() < runs:
		out.lose = true
		out.word = "runs away"
		out["ran"] = units.find(u)
		ran.append(u)
		units.remove_at(out.ran)
		return
	var roll := rng.randf()
	if roll < 0.5:
		out.lose = true
		out.word = "panics"
		for y in living(false):
			if not is_same(y, u) and y.cls != "shieldbearer":
				_dread(y, _loss("panic"))
	elif roll < 0.85:
		out.word = "rages"
		out["rage"] = true
		u.edge_t = maxi(u.edge_t, 1)
	else:
		out.word = "finds resolve"
		u.mind = mini(u.max_mind, u.mind + int(u.max_mind * 0.4))
		u.pool = u.max_pool


func stress_stage(u: Dictionary) -> int:
	return party.stress_stage(1.0 - float(u.mind) / maxf(1.0, u.max_mind))


var gentle := false                 # the prologue: fewer things to be afraid of
var runs := Cfg.RUNS_AWAY           # how many of those who break run; the tests change it
var ran: Array = []                 # who lost their nerve and ran away; no longer among the units

func _loss(why: String) -> int:
	return int(Cfg.MIND_LOSS_SOFT[why] if gentle else Cfg.MIND_LOSS[why])


func _calm(u: Dictionary, amount: int) -> void:
	u.mind = mini(u.max_mind, u.mind + amount)


func _dread(u: Dictionary, amount: float) -> void:
	if u.id == "saintess":              # her goddess stands behind her
		return
	var m: float = 1.0 if u.who == null else u.who.fear()
	u.mind = maxi(0, u.mind - int(round(amount * (1.0 if gentle else Cfg.DREAD * war) * m * (1.0 - u.resist) * party.need_mult("stress"))))


######################################### Reach ##############################################

# Everything someone knows, and the one picked now (u.use).
func skills(u: Dictionary) -> Array:
	var all: Array = Skills.SKILLS.get(u.cls, [])
	if sure_flasks and u.cls == "alchemist":
		return all.map(func(s): return s if s.kind == "heal" else s.merged({"sure": true, "burn": 1.0} if s.has("burn") else {"sure": true}, true))
	return all


func skill(u: Dictionary) -> Dictionary:
	return {} if skills(u).is_empty() else skills(u)[u.use]


# Thirst makes spells dearer.
func cost(u: Dictionary, s: Dictionary) -> int:
	return int(ceil(s.cost * (1.0 if u.pool_name == "Stamina" else party.need_mult("spell_cost"))))


func can_skill(u: Dictionary) -> bool:
	return not skill(u).is_empty() and u.mute_t == 0 and ready(u, skill(u))


# Is there strength enough, are the beads full, and is there somebody to lead?
func ready(u: Dictionary, s: Dictionary) -> bool:
	return u.pool >= cost(u, s) and u.beads >= int(s.get("beads", 0)) and (s.kind not in ["lead", "cover"] or living(u.foe).size() > 1) and (s.kind != "raise" or (not u.raised_one and not helpable().is_empty()))


# How strong a skill is in these hands: full beads add to it.
static func power(u: Dictionary, s: Dictionary) -> float:
	return float(s.get("power", 1.0)) + float(s.get("bead", 0.0)) * u.beads


# All full beads of the party (battle.gd listens for the click of a new one).
func beads() -> int:
	return living(false).reduce(func(n, u): return n + u.beads, 0)


# Who a command can be aimed at. Short weapons reach the back row only when the front is gone.
func targets(u: Dictionary, command: String) -> Array:
	var s := skill(u) if command == "skill" else {}
	var kind: String = s.get("kind", "hit")
	if s.get("self", false):
		return [u]
	if command == "item" and u.item == "medicine":
		return living(u.foe) + ([] if u.foe else helpable())
	if kind == "raise":
		return helpable()
	if kind in ["lead", "cover"]:
		return living(u.foe).filter(func(x): return not is_same(x, u))
	if command == "item" or kind in ["heal", "ward", "edge"]:
		return living(u.foe)
	if command == "defend" or kind in ["guard", "healall", "wardall", "edgeall", "all", "calm"]:
		return []
	var list := living(not u.foe)
	if not (u.reach or s.get("anyrow", false)):
		var front := list.filter(func(x): return x.row == "front")
		if not front.is_empty():
			list = front
	return list


######################################### Acting #############################################

func act(u: Dictionary, command: String, target = null) -> Array:
	match command:
		"defend":
			u.defend = true
			u.burn_t = 0                         # rolls on the ground until the fire is out
			u.pool = mini(u.max_pool, u.pool + int(round(REST_DEFEND * u.rest)))
			return []
		"item":
			var it: Dictionary = Skills.ITEMS[u.item]
			party.supplies[u.item] = int(party.supplies[u.item]) - 1
			if it.has("need"):
				party.ease_need(it.need, it.eases)
			_cure(target, it.get("ends", []), it.get("keeps", false))
			if u.item == "medicine":             # it only slows poison
				target.poison = ceili(target.poison / 2.0)
			if it.has("calms"):
				target.mind = mini(target.max_mind, target.mind + int(it.calms))
			if it.has("pool"):
				var v := mini(int(it.pool), target.max_pool - target.pool)
				target.pool += v
				return [{"on": target, "pool": v}]
			if not it.has("heal"):
				return [{"on": target, "word": "cured"}]
			return [_mend(target, int(it.heal))]
		"skill":
			var s := skill(u)
			u.pool -= cost(u, s)
			if not u.foe and s.kind in ["hit", "row", "all"]:
				last_used = s
			match s.kind:
				"guard":
					u.guard = true
					u.counter = float(s.get("counter", 0.0))
					return []
				"cover":
					u.covers = target
					u.counter = float(s.get("counter", 0.0))
					return [{"on": target, "word": "protected"}]
				"raise":
					u.raised_one = true
					return [_mend(target, roundi(s.power * u.mends * u.grow) * (LIFTED if target.hp <= 0 else 1))]
				"heal":
					if s.get("seals", false):
						target.cut_t = 0
					_cure(target, s.get("cures", []))
					if s.has("again"):
						target.regrow = roundi(s.again * u.mends * u.grow)
						target.regrow_t = 2
					return [_mend(target, roundi(s.power * u.mends * u.grow * (LAST_LIGHT if u.cls == "dawnpriest" and target.hp < target.max_hp / 2.0 else 1.0)))]
				"show":
					target.shown_t = LASTS
					return [{"on": target, "word": "lit up"}]
				"healall":
					if s.has("again"):
						for x in living(u.foe):
							x.regrow = roundi(s.again * u.mends * u.grow)
							x.regrow_t = 2
					var much := roundi(power(u, s) * u.mends * u.grow)
					if s.has("calms"):
						for x in living(u.foe):
							x.mind = mini(x.max_mind, x.mind + roundi(s.calms * u.beads * u.firm))
					if s.has("beads"):
						u.beads = 0
					return living(u.foe).map(func(x): return _mend(x, much))
				"lead":
					u.beads -= int(s.beads)
					target.edge_t = maxi(target.edge_t, 1)
					target.again = 1
					order.push_front(target)
					return [{"on": target, "word": "goes again"}]
				"edgeall":
					for x in living(u.foe):
						x.edge_t = LASTS if not is_same(u, x) else LASTS + 1      # (this turn is nearly over)
						if s.has("calms"):
							x.mind = mini(x.max_mind, x.mind + roundi(s.calms * u.firm))
					return living(u.foe).map(func(x): return {"on": x, "word": "strengthened"})
				"wardall":
					for x in living(u.foe):
						x.ward = roundi(s.power * u.firm * u.grow)
						x.lift = float(s.get("lifts", 1.0))
						x.ward_t = LASTS
					return living(u.foe).map(func(x): return {"on": x, "ward": true})
				"edge":
					target.edge_t = LASTS if not is_same(u, target) else LASTS + 1
					return [{"on": target, "word": "strengthened"}] + ([_mend(target, roundi(s.mends * u.mends * u.grow))] if s.has("mends") else [])
				"calm":
					var eased: Array = []
					for x in living(u.foe):
						x.mind = mini(x.max_mind, x.mind + roundi(s.power * u.firm))
						eased.append({"on": x, "word": "calmer"})
					return eased
				"ward":
					target.ward = roundi(s.power * u.firm * u.grow)
					target.ward_t = LASTS
					u.guard = u.guard or s.get("guards", false)
					return [{"on": target, "ward": true}] + ([_mend(target, roundi(s.mends * u.mends * u.grow))] if s.has("mends") else [])
				"all":
					return living(not u.foe).map(func(x): return _blow(u, x, s))
				"row":
					var row: String = target.row
					return living(not u.foe).filter(func(x): return x.row == row).map(func(x): return _blow(u, x, s))
			var out: Array = []
			for i in int(s.get("hits", 1)):
				if target.hp > 0:
					out.append(_blow(u, target, s))
			return out
	if not u.foe:
		last_used = {}
	elif u.plan != "":
		return _do_move(u, target)
	elif drums(u):
		var others: Array = living(true).filter(func(x): return not is_same(x, u))
		for x in others:
			x.beat = mini(x.beat + 1, BEATS)
		for x in living(false):
			_dread(x, Cfg.MIND_LOSS.drum)
		return others.map(func(x): return {"on": x, "word": "fiercer"})
	elif winds_up(u):
		u.raised = true
		return [{"on": u, "word": "rears up" if Skills.FOES[u.id].has("rears") else Skills.FOES[u.id].get("winds", "blade raised")}]
	elif u.raised:
		u.raised = false
		return _strike(u, target, {"power": u.blow if u.blow > 0.0 else float(Skills.FOES[u.id].heavy)})
	elif murmurs(u):
		return living(false).map(func(x): return _blow(u, x, {"power": 0.45}))
	return _strike(u, target)


# Does it do something special this turn? "" = no, it strikes (or drums, rears up, murmurs).
func _plan(u: Dictionary) -> String:
	u.turns += 1
	if u.raised or murmurs(u) or _wounds(u):
		return ""
	var all: Dictionary = Skills.FOES[u.id].get("moves", {})
	for m in all:
		var d: Dictionary = Skills.FOE_MOVES[m]
		if u.turns < all[m][0] or (u.turns - int(all[m][0])) % int(all[m][1]) != 0 or _made.get(m, -1) == round_no:
			continue
		if d.kind == "call" and (u.called or u.hp > u.max_hp * float(d.get("below", 0.5)) or living(true).size() >= PACK):
			continue
		if d.kind == "rage" and (u.get("rage", false) or u.hp > u.max_hp * float(d.below)):
			continue
		if d.kind in ["front", "sweep"] and doomed and round_no < 2:
			continue
		if d.kind == "forget" and living(false).all(func(x): return x.mute_t > 0):
			continue
		u.mark = _marked(d)
		_made[m] = round_no
		return m
	return ""


# Who it has its eye on: the weakest, or anyone.
func _marked(d: Dictionary) -> Dictionary:
	var list := living(false)
	if d.kind == "wind":
		list.sort_custom(func(a, b): return a.hp < b.hp)
		return list[0]
	if d.kind == "forget":
		list = list.filter(func(x): return x.mute_t == 0)
	return list[rng.randi() % list.size()]


# Everyone in front, or the others when nobody stands there any more.
func front_row() -> Array:
	var list := living(false).filter(func(x): return x.row == "front")
	return living(false) if list.is_empty() else list


# Who a move is meant for (battle.gd shows it on them).
func move_at(u: Dictionary, target: Dictionary) -> Array:
	match Skills.FOE_MOVES[u.plan].kind:
		"hit":
			return [target]
		"front":
			return front_row()
		"scare", "sweep":
			return living(false)
		"taunt", "forget":
			return [u.mark]
		"edge", "shell", "rage":
			return [u]
		"edgeall":
			return living(true)
	return []


func _do_move(u: Dictionary, target) -> Array:
	var d: Dictionary = Skills.FOE_MOVES[u.plan]
	var at := move_at(u, target)
	u.plan = ""
	match d.kind:
		"hit":
			return _strike(u, target, d)
		"front", "sweep":
			return at.map(func(x): return _blow(u, x, d))
		"scare":
			var n: int = int(d.calm) + int(d.get("pack", 0)) * mini(3, living(true).filter(func(x): return x.id == u.id).size() - 1)
			for x in at:
				_dread(x, n)
			return at.map(func(x): return {"on": x, "word": "shaken", "bad": true})
		"taunt":
			_dread(u.mark, int(d.calm))
			return [{"on": u.mark, "word": "shaken", "bad": true}]
		"forget":
			var hit := _blow(u, u.mark, d)
			if u.mark.hp > 0 and not hit.get("miss", false):
				_dread(u.mark, int(d.calm))
				if not _spared(u.mark, "mute", hit):
					u.mark.mute_t = 1 + LONGER
					hit["word"] = "silenced"
			return [hit]
		"edge", "edgeall":
			for x in at:
				x.edge_t = LASTS + 1 if is_same(x, u) else LASTS
			for x in front_row() if d.kind == "edge" else living(false):
				_dread(x, int(d.calm))
			return at.map(func(x): return {"on": x, "word": "fiercer"})
		"shell":
			u.ward = int(d.power)
			u.ward_t = LASTS
			return [{"on": u, "word": "hardened"}]
		"rage":
			u["rage"] = true
			return [{"on": u, "word": "enraged"}]
		"wind":
			u.raised = true
			u.blow = float(d.power)
			return [{"on": u, "word": Skills.FOES[u.id].get("winds", "blade raised")}]
		"call":
			u.called = true
			for i in mini(int(d.many), PACK - living(true).size()):
				_run_in(d.who)
			return joined.map(func(x): return {"on": x, "word": "joins"})
	return []


# A drummer beats its drum as long as there is somebody left to drive on.
func drums(u: Dictionary) -> bool:
	return u.foe and Skills.FOES[u.id].get("drums", false) and living(true).size() > 1


# Does this one spend the turn raising its blade? The heavy blow comes on its next turn.
func winds_up(u: Dictionary) -> bool:
	return u.foe and Skills.FOES[u.id].has("heavy") and not u.raised


func murmurs(u: Dictionary) -> bool:
	return u.foe and Skills.FOES[u.id].get("murmurs", false) and round_no % MURMUR == 0


# What a borrowed face does with what it has just seen: the same blow, weaker. {} = nothing seen.
func borrowed(u: Dictionary) -> Dictionary:
	if not u.foe or not Skills.FOES[u.id].get("borrows", false) or last_used.is_empty():
		return {}
	return {"name": last_used.name, "power": minf(float(last_used.get("power", 1.0)), 1.6) * BORROWED, "weak": float(last_used.get("weak", 0.0)) * 0.5, "stun": float(last_used.get("stun", 0.0)) * 0.5}


# Who really takes a blow meant for x: whoever stands guard for everyone, or for x alone.
func shielded(x: Dictionary) -> Dictionary:
	var to := x
	for g in living(x.foe):
		if g.guard or (not g.covers.is_empty() and is_same(g.covers, x)):
			to = g
	return to


# Vorgath: is his skin iron now?
func iron(x: Dictionary) -> bool:
	return x.foe and Skills.FOES[x.id].has("iron") and living(true).size() > 1


# A plain attack. Someone standing guard takes it for the others, and a monk answers.
func _strike(u: Dictionary, target: Dictionary, s := {}) -> Array:
	target = shielded(target)
	var out := [_blow(u, target, borrowed(u) if s.is_empty() else s)]
	if target.counter > 0.0 and target.hp > 0 and not u.reach:
		var back := _blow(target, u, {"power": target.counter, "pierce": not target.covers.is_empty()})      # (he finds the gap in the armour)
		back["counter"] = true
		out.append(back)
	return out


func _blow(u: Dictionary, x: Dictionary, s: Dictionary) -> Dictionary:
	if not s.get("sure", false) and not (_wounds(u) and not x.foe) and rng.randf() * 100.0 >= chance(u, x):
		return {"on": x, "miss": true}
	var crit: bool = rng.randf() * 100.0 < u.crit
	var dmg := mini(x.hp, _damage(u, x, s, rng.randf_range(0.85, 1.15) * ((SHARP_EYE if u.cls == "archer" else CRITICAL) if crit else 1.0)))
	if x.paper:                                 # talisman: a charm tears instead
		x.paper = false
		return {"on": x, "dmg": 0, "crit": false, "word": "a charm tears"}
	x.hp -= dmg
	if u.foe and not x.foe:
		for y in living(false):
			if y.cls == "beadkeeper":
				y.beads = mini(BEADS, y.beads + 1)
	x.soak = 1 if s.get("soaks", false) else 0         # the water runs off with the blow
	if doomed and (x.foe or round_no < 2):     # he never falls, and nobody falls before their first round is over
		x.hp = maxi(x.hp, 1)
	var out := {"on": x, "dmg": dmg, "crit": crit}
	if u.foe and not x.foe:
		if Skills.FOES[u.id].has("fear"):
			_dread(x, int(Skills.FOES[u.id].fear))
		if lit and not snuffed and Skills.FOES[u.id].get("snuffs", false):
			snuffed = true
			out["word"] = "the torch is out"
		elif lit and not snuffed and Skills.FOES[u.id].has("gnaws"):
			eaten += int(Skills.FOES[u.id].gnaws)
			out["word"] = "eats the light"
		if x.hp > 0 and dmg >= x.max_hp * Cfg.HEAVY_HIT:
			_dread(x, _loss("heavy") * (OX_CALM if x.cls == "monk" else 1.0))
	if x.foe and x.hp <= 0 and not u.foe:       # one less of them
		_calm(u, Cfg.MIND_GAIN.kill)
		if int(Skills.FOES[x.id].get("fear", 0)) >= Cfg.BIG:
			for y in living(false):
				_calm(y, Cfg.MIND_GAIN.big)
	var more := LONGER if u.foe and not x.foe else 0
	if x.hp > 0:
		if rng.randf() < stun_chance(u, s) and not (doomed and x.foe and round_no > 5) and not _resists(x, out) and not _spared(x, "stun", out):      # nothing holds the black knight for long
			x.stun = true
			out["stun"] = true
			if u.cls == "arcanist":
				x.weak_t = maxi(x.weak_t, 1)
				x.brittle = false
		if rng.randf() < float(s.get("weak", 0.0)) and not _resists(x, out) and not _spared(x, "weak", out):
			x.weak_t = 2 + more
			x.brittle = s.get("brittle", false)
			out["word"] = "brittle" if x.brittle else "weakened"
		if s.has("cut") and not _resists(x, out) and not _spared(x, "cut", out):
			x.cut = int(s.cut)
			x.cut_t = 1 + more
			out["word"] = "bleeding"
		_after(u, x, s, crit, out)
		if s.has("dream") and not x.foe and not _resists(x, out) and not _spared(x, "dream", out):
			x.dream_t = int(s.dream) + more
			out["word"] = "bad dream"
		if s.has("bare"):
			x.bare = int(s.bare)
			x.bare_t = LASTS + more
			out["word"] = "armour broken"
		var bite := s
		if u.foe and s.is_empty() and rng.randf() < float(Skills.FOES[u.id].get("filthy", 0.0)):     # dirty claws
			bite = {"poison": 2}
		if bite.has("poison") and rng.randf() < _shrugs_off(x):
			out["word"] = "resisted"
		elif bite.has("poison") and not _resists(x, out) and not _spared(x, "poison", out):
			x.poison = maxi(x.poison, mini(x.poison + venom(u, bite), venom(u, bite) * 3))     # builds up, three times at most
			x.poison_t = 2
			out["poison"] = true
		if not x.foe and x.who != null and not doomed and dmg >= x.max_hp * Cfg.HEAVY_HIT and rng.randf() < Cfg.INJURY_CHANCE:
			_wound(x, out)
	elif not x.foe:                             # seeing a friend fall
		for y in living(false):
			_dread(y, _loss("ally_down"))
	if iron(x):
		out["iron"] = true
		if not out.has("word"):
			out["word"] = "iron skin"
	return out


# Chance to hit in percent, and the harm of a middling blow: used by the blow and by the cards.
func chance(u: Dictionary, x: Dictionary) -> float:
	if x.shown_t > 0:
		return 100.0
	return clampf(u.acc * (IN_THE_DARK if snuffed and not u.foe else 1.0) - x.eva - (0.0 if u.foe else Cfg.STRESS_MISS[stress_stage(u)]), 30.0, 97.0)


func _damage(u: Dictionary, x: Dictionary, s: Dictionary, luck: float) -> int:
	var v: float = u.atk * power(u, s) * luck * match_up(u, x, s)
	if u.weak_t > 0:
		v *= WEAK
	if u.edge_t > 0:
		v *= EDGE
	v *= u.lift * (SOAKED if x.soak > 0 else 1.0) * (SHOWN if x.shown_t > 0 else 1.0)
	if u.beat > 0 and living(true).any(func(x): return Skills.FOES[x.id].get("drums", false)):
		v *= 1.0 + BEAT * u.beat
	if not u.foe:
		v *= Cfg.STRESS_DMG[stress_stage(u)]
	v *= _trait(u, x)
	if not s.get("pierce", false):
		v -= x.def - x.bare if x.bare > 0 else maxf(0.0, x.def)      # broken armour: every blow finds the gap
	v -= x.ward
	if x.defend:
		v *= DEFEND_SHIELD if x.shield else DEFEND
	if x.stun:
		v *= OPEN
	if iron(x):
		v *= float(Skills.FOES[x.id].iron)
	if x.guard or not x.covers.is_empty():
		v *= GUARD_TAKEN * (0.75 if x.shield else 1.0)
	return maxi(1, int(round(v)))


# What the traits of both sides make of a blow.
func _trait(u: Dictionary, x: Dictionary) -> float:
	var v := 1.0
	match u.cls:
		"arbalister": v = FIRST_BOLT if x.hp >= x.max_hp else 1.0
		"runesmith": v = LAST_BLOW if x.hp < x.max_hp / 2.0 else 1.0
		"monk": v = OX_BLOOD if u.hp < u.max_hp / 2.0 else 1.0
		"slinger": v = LONG_THROW if x.row == "back" else 1.0
	if x.cls == "tidespear":
		v *= SHELL
	if not x.foe and living(false).any(func(y): return y.cls == "oathsworn" and not is_same(x, y)):
		v *= OATH
	return v


# The lesson about ailments: is it this demon that leaves the wound? One with claws or a blade; if none is left, whoever there is.
func _wounds(u: Dictionary) -> bool:
	return opens and u.foe and round_no >= mild and (u.id in Skills.SHARP or not living(true).any(func(y): return y.id in Skills.SHARP))


# What the blow leaves behind: an open cut, or fire (Skills.AFTER).
func _after(u: Dictionary, x: Dictionary, s: Dictionary, crit: bool, out: Dictionary) -> void:
	if u.foe and not x.foe and round_no < mild:
		return
	var sharp: bool = u.id in Skills.SHARP if u.foe else deals(u, s) in ["cut", "pierce"]
	if _wounds(u) and not x.foe:
		opens = false
		x.cut = 2
		x.cut_t = 3
		out["word"] = "bleeding"
	var fire: float = s.get("burn", Skills.FIERY.get(u.id if u.foe else u.cls, 0.0) if s.is_empty() else 0.0)
	for e in [["cut", 1.0 if crit and sharp else float(s.get("bleed", 0.0)), "bleeding"], ["burn", 1.0 if crit and fire > 0.0 else fire, "burning"]]:
		if rng.randf() >= e[1] or (e[0] == "cut" and body(x) in ["armour", "slime"]) or _resists(x, out) or _spared(x, e[0], out):
			continue
		x[e[0]] = maxi(x[e[0]], maxi(2, int(round(u.atk * Skills.AFTER[e[0]].part))))
		x[e[0] + "_t"] = Skills.AFTER[e[0]].turns + (1 if e[0] == "burn" and u.cls == "alchemist" else 0) + (LONGER if u.foe and not x.foe else 0)
		if not out.has("word"):
			out["word"] = e[2]
	if u.foe and not x.foe and s.is_empty() and rng.randf() < float(Skills.HUNTS.get(u.id, 0.0)) and not _resists(x, out) and not _spared(x, "hunted", out):
		for y in living(false):              # one at a time
			y.hunted_t = 0
		x.hunted_t = LASTS + LONGER
		out["word"] = "marked"
	if not crit or u.foe or not x.foe:
		return
	var how := deals(u, s)
	if how == "blunt" and body(x) == "armour":
		x.bare = Skills.CRACK.bare
		x.bare_t = Skills.CRACK.turns
		out["word"] = "armour cracked"
	elif how == "magic":
		x.weak_t = maxi(x.weak_t, Skills.SAP)
		x.brittle = false
		if not out.has("word"):
			out["word"] = "weakened"


# Will against a bad effect.
func _resists(x: Dictionary, out: Dictionary) -> bool:
	if rng.randf() >= x.resist:
		return false
	if not out.has("word"):
		out["word"] = "resisted"
	return true


func stun_chance(u: Dictionary, s: Dictionary) -> float:
	return minf(0.95, float(s.stun) + STUN_SKILL * u.skill) if float(s.get("stun", 0.0)) > 0.0 else 0.0


func venom(u: Dictionary, s: Dictionary) -> int:
	return maxi(1, roundi((int(s.poison) + VENOM * u.skill) * u.grow))


# Tideborn may shrug poison off.
func _shrugs_off(x: Dictionary) -> float:
	return 0.0 if x.who == null else float(Cfg.RACES[x.who.race].mods.get("poison_resist", 0.0))


func deals(u: Dictionary, s: Dictionary) -> String:
	return s.get("deals", Skills.DEALS.get(u.cls, "magic"))


# What an enemy is made of; armour that is cracked or eaten through is only flesh.
func body(x: Dictionary) -> String:
	var b: String = Skills.FOES[x.id].get("body", "flesh") if x.foe else ""
	return "flesh" if b == "armour" and x.bare > 0 else b


# x harm: does this kind of blow suit that body? Only the party's blows are measured like this.
func match_up(u: Dictionary, x: Dictionary, s: Dictionary) -> float:
	if u.foe or not x.foe:
		return 1.0
	return float(Skills.BODY[body(x)].get(deals(u, s), 1.0))


# {hit: percent, dmg: about how much, suits: x harm} for the target cards.
func preview(u: Dictionary, x: Dictionary, s: Dictionary) -> Dictionary:
	return {"hit": 100 if s.get("sure", false) else int(chance(u, x)), "dmg": _damage(u, x, s, 1.0) * int(s.get("hits", 1)), "suits": match_up(u, x, s)}


# A heavy blow can leave a wound (GDD 4.2). It counts at once and is written back in finish().
func _wound(x: Dictionary, out: Dictionary) -> void:
	var places: Array = Cfg.INJURY_LOCS.filter(func(l): return not l in x.wounds and not x.who.injuries.has(l) and (l != "meridian" or x.who.race == "beastfolk"))
	if places.is_empty() or not x.wounds.is_empty():       # one a fight is enough
		return
	var loc: String = places[rng.randi() % places.size()]
	x.wounds.append(loc)
	var e: Dictionary = Cfg.INJURY_EFFECTS[loc].untreated
	for k in {"phys_dmg": "atk", "accuracy": "acc", "evasion": "eva", "speed": "spd"}:
		if e.has(k):
			var stat: String = {"phys_dmg": "atk", "accuracy": "acc", "evasion": "eva", "speed": "spd"}[k]
			x[stat] *= float(e[k])
	if e.has("max_hp"):
		x.max_hp = int(x.max_hp * e.max_hp)
		x.hp = mini(x.hp, x.max_hp)
	if e.has("no_shield"):
		x.shield = false
	out["word"] = "%s wound" % Cfg.INJURY_NAMES[loc].to_lower()


func _mend(x: Dictionary, amount: int) -> Dictionary:
	var v := mini(amount if x.hp > 0 else maxi(1, amount / LIFTED), x.max_hp - x.hp)
	x.hp += v
	x.bleed = BLEED
	x.out = false
	return {"on": x, "heal": v}


# What a demon does: strike someone it can reach, a little more often whoever is weakest.
const HUNT := 0.75                  # how often a demon goes for somebody marked with blood, if it can reach them
const ON_LEADER := 0.4              # the black knight with his Aura out: how often he goes straight for the leader

func choose_foe(u: Dictionary) -> Dictionary:
	if u.raised and not u.mark.is_empty() and u.mark.hp > 0:      # the one it pointed at
		return u.mark
	var list := targets(u, "attack")
	if doomed:
		u.atk += float(Skills.FOES[u.id].grows) * (4.0 * (round_no - 6) if round_no > 6 else 1.0)     # a long duel ends quickly
		var guards := list.filter(func(x): return x.guard)      # whoever stands in his way, first
		if not guards.is_empty():
			return guards[0]
		if rng.randf() < ON_LEADER:
			return list.filter(func(x): return _leads(x))[0]
		return list[rng.randi() % list.size()]
	var marked := list.filter(func(x): return x.hunted_t > 0)
	if not marked.is_empty() and rng.randf() < HUNT:
		return marked[0]
	if list.size() > 1 and rng.randf() >= UNSEEN:       # gecko skin
		var seen := list.filter(func(x): return x.cls != "stalker")
		list = seen if not seen.is_empty() else list
	list.sort_custom(func(a, b): return a.hp < b.hp)
	return list[0] if rng.randf() < 0.3 else list[rng.randi() % list.size()]


# What a stun, poison or weakness is worth, counted in harm like the blow itself.
func _worth(u: Dictionary, y: Dictionary, s: Dictionary) -> float:
	var v := 0.0
	if not y.stun:
		v += stun_chance(u, s) * y.atk
	if y.weak_t == 0:
		v += float(s.get("weak", 0.0)) * y.atk * (1.0 - WEAK) * 2.0
	if s.has("poison"):
		v += minf(venom(u, s) * 2.0, y.hp)
	return v * (1.0 - y.resist)


# A sensible choice for a hero. Used by the tests to play whole battles.
const LEAD_CARE := 0.65             # below this much health the leader is mended first
const LEAD_LOW := 0.35              # and below this with whatever is at hand
func choose_hero(u: Dictionary) -> Array:
	var down := helpable()
	down.sort_custom(func(a, b): return a.bleed < b.bleed)
	for i in skills(u).size() if not down.is_empty() else 0:
		u.use = i
		if skill(u).kind == "raise" and can_skill(u):
			return ["skill", down[0]]
	if not down.is_empty():              # somebody is on the ground: that comes first
		if int(party.supplies.medicine) > 0:
			u.item = "medicine"
			return ["item", down[0]]
	var sick := living(false).filter(func(x): return x.poison_t > 0 and x.poison >= 4)
	if not sick.is_empty() and int(party.supplies.antidote) > 0:
		u.item = "antidote"
		return ["item", sick[0]]
	# The leader must not fall (result): mended sooner than the others, and before them.
	var hurt := living(false).filter(func(x): return x.hp < x.max_hp * (LEAD_CARE if _leads(x) else 0.5))
	hurt.sort_custom(func(a, b): return a.hp < b.hp if _leads(a) == _leads(b) else _leads(a))
	if not hurt.is_empty() and _leads(hurt[0]) and hurt[0].hp < hurt[0].max_hp * LEAD_LOW:
		var mends := range(skills(u).size()).any(func(i):
			u.use = i
			return can_skill(u) and skill(u).kind in ["heal", "healall"] and (not skill(u).get("self", false) or _leads(u)))
		if not mends and int(party.supplies.medicine) > 0:
			u.item = "medicine"
			return ["item", hurt[0]]
		if not mends and _leads(u) and living(false).size() > 1:
			return ["defend", null]
	var best := {}
	var most := 0.0
	var all: Array = range(skills(u).size())
	all.sort_custom(func(i, j): return skills(u)[i].kind == "heal" and skills(u)[j].kind != "heal")      # mending before hardening
	if hurt.size() >= 2:                 # several are hurt: what mends everyone comes first
		all.sort_custom(func(i, j): return skills(u)[i].kind == "healall" and skills(u)[j].kind != "healall")
	for i in all:
		u.use = i
		var s := skill(u)
		if not can_skill(u):
			continue
		if s.kind in ["heal", "ward"] and not hurt.is_empty():
			if not s.get("self", false):
				return ["skill", hurt[0]]
			if u in hurt:
				return ["skill", u]
		if s.kind == "cover":                # whoever a great blow is meant for, or who is badly hurt
			var meant := living(true).filter(func(x): return x.raised and not x.mark.is_empty() and x.mark.hp > 0).map(func(x): return x.mark)
			for x in meant + hurt:
				if u.hp > u.max_hp * 0.35 and not is_same(x, u):
					return ["skill", x]
			continue
		if s.kind == "lead":                 # whoever strikes hardest goes again
			var best_friend := targets(u, "skill").filter(func(x): return not x.stun)
			best_friend.sort_custom(func(a, b): return a.atk > b.atk)
			if not best_friend.is_empty() and hurt.size() < 2:
				return ["skill", best_friend[0]]
			continue
		if s.kind == "healall" and s.has("beads") and u.beads < 3:
			continue
		if s.kind == "healall" and hurt.size() >= 2:
			return ["skill", null]
		if s.kind == "wardall" and living(true).size() > 1 and living(false).all(func(x): return x.ward_t == 0):
			return ["skill", null]
		if s.kind == "edgeall" and living(false).size() > 2 and living(false).all(func(x): return x.edge_t == 0):
			return ["skill", null]
		if s.kind == "guard" and u.hp > u.max_hp * 0.5 and not hurt.is_empty():
			return ["skill", null]
		if s.kind == "calm" and (living(false).any(func(x): return stress_stage(x) == 2) or living(false).filter(func(x): return stress_stage(x) > 0).size() > 1):
			return ["skill", null]
		if s.kind == "show" and living(false).size() > 1:      # worth it only on somebody who will stand for a while
			var big := targets(u, "skill").filter(func(x): return x.shown_t == 0 and x.hp > u.atk * 3.0)
			big.sort_custom(func(a, b): return a.hp > b.hp)
			if not big.is_empty():
				return ["skill", big[0]]
		if s.kind in ["hit", "row", "all"]:
			for x in (living(true) if s.kind == "all" else targets(u, "skill")):
				var v := 0.0
				for y in living(true).filter(func(y): return s.kind == "all" or is_same(x, y) or (s.kind == "row" and y.row == x.row)):
					var p := preview(u, y, s)
					v += (minf(p.dmg, y.hp) + (_worth(u, y, s) if p.dmg < y.hp else 0.0)) * p.hit
				if v > most:
					most = v
					best = {"use": i, "on": null if s.kind == "all" else x}
	u.use = 0
	if not hurt.is_empty() and hurt[0].hp < hurt[0].max_hp * 0.3 and int(party.supplies.medicine) > 0:
		u.item = "medicine"
		return ["item", hurt[0]]
	if not best.is_empty():
		u.use = best.use
		return ["skill", best.on]
	var list := targets(u, "attack")
	list.sort_custom(func(a, b): return a.hp < b.hp)
	return ["attack", list[0]]


######################################### After ##############################################

# Write what is left back to the people. Whoever went down gets up again with 1 health, but only
# when the whole fight is over: with more = true another wave follows, and they stay down (0).
var war := 1.0                      # x stress: more on the war map (Cfg.WAR_DREAD)
var cheer: int = Cfg.MIND_GAIN.victory         # how much a won fight calms (less on the war map)
func finish(more := false) -> void:
	for u in ran:
		u.who.away = Cfg.AWAY + 1           # this fight counts as the first (party_state.battle_done)
	for u in units + ran:
		if u.who == null:
			continue
		if u.dead:
			u.who.die()
			continue
		for loc in u.wounds:
			u.who.injure(loc)
		u.who.hp = clampi(u.hp, 0 if more else 1, u.who.max_hp())
		u.who.mind = clampi(u.mind, 0, u.who.max_mind())
		u.who.gain_mind(cheer)
		if u.who.magic_pool() != "":
			u.who.magic = clampi(u.pool, 0, u.who.max_magic())      # a new wound may have lowered it
		else:
			u.who.stamina = clampi(u.pool, 0, u.who.max_stamina())
