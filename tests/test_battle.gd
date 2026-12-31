extends SceneTree
const Gear = preload("res://scripts/data/gear.gd")
# Plays the prologue's battles by themselves, hundreds of times, and checks the rules:
#   godot --headless --path . --script tests/test_battle.gd
# Prints how often a sensible player wins, so the numbers in data/skills.gd can be tuned.

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Growth = preload("res://scripts/data/growth.gd")
const RUNS := 30
var EASE := float(OS.get_environment("DW_EASE")) if OS.has_environment("DW_EASE") else Skills.PROLOGUE_EASE

var left := 0.0                      # health left after a fight, summed
var bad := 0
var checks := 0


func ok(v: bool, what: String) -> void:
	checks += 1
	if not v:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	for c in Cfg.CLASSES:
		ok(Skills.SKILLS.has(c) and Skills.SKILLS[c].size() == 3, "three skills for " + c)
		for k in Skills.SKILLS[c]:
			ok(ResourceLoader.exists("res://assets/sprites/ui/icons/%s.png" % k.icon), "icon " + k.icon)
	_reach()
	_knight()
	_effects()
	_war_clan()
	_moves()
	_bodies()
	_after()
	_sixth()
	_bleeding()
	_stats()
	# DW_WHO=bertram,anselm picks one party, so parties can be tested side by side.
	var asked := OS.get_environment("DW_WHO")
	for who in [Array(asked.split(",", false))]:
		var fights := {"deep": ["hound", "imp"], "dead": ["goblin", "hound", "thrall"], "raid 1": ["goblin", "goblin", "hound", "imp"], "raid 2": ["orc", "goblin", "thrall", "imp"], "ogre": ["ogre", "goblin", "thrall"], "raid 3": ["orc", "hound", "goblin", "imp"], "pass": ["hound", "hound", "imp"]}
		for f in fights:
			var line := ""
			left = 0.0
			var low := 1.0
			for cls in Cfg.CLASSES:
				var won := 0
				for i in RUNS:
					if _play(cls, who, fights[f], ["niamh"] if f.begins_with("raid") or f in ["pass", "ogre"] else []):
						won += 1
				low = minf(low, float(won) / RUNS)
				line += " %s %d" % [cls.substr(0, 6), 100 * won / RUNS]
			print("%-7s party of %d  health left %d%%  lowest win rate %d%%" % [f, who.size() + 1, 100 * left / (RUNS * Cfg.CLASSES.size()), 100 * low])

			ok(low >= 0.6, "%s is too hard" % f)
	_night(Array(OS.get_environment("DW_WHO").split(",", false)))
	print("ALL PASSED (%d checks)" % checks if bad == 0 else "%d FAILED" % bad)
	quit(0 if bad == 0 else 1)


# The three waves one after another, wounds and all, as main.gd plays them.
func _night(who: Array) -> void:
	var tries := 0
	var through := 0
	var falls := 0
	for cls in Cfg.CLASSES:
		for i in 12:
			tries += 1
			var co = _company(cls, who)
			var hp: int = Skills.GUESTS.niamh.hp
			var ok_ := true
			for foes in [["goblin", "goblin", "hound", "imp"], ["orc", "goblin", "thrall", "imp"], ["ogre", "goblin", "thrall"]]:
				var r = Rules.new()
				r.begin(co.party, foes.slice(0, foes.size() - 1) if who.is_empty() else foes, ["niamh"], EASE)
				var n: Dictionary = r.units.filter(func(u): return u.id == "niamh")[0]
				n.hp = hp
				var last: bool = foes[0] == "ogre"
				while r.result() == "" and r.round_no < 60:
					var u: Dictionary = r.next()
					if r.start_turn(u).lose or u.hp <= 0:
						continue
					var a: Array = ["attack", r.choose_foe(u)] if u.foe else r.choose_hero(u)
					r.act(u, a[0], a[1])
					r.end_turn(u)
				if r.result() != "won":
					ok_ = false
					break
				falls += r.fallen().size()
				hp = n.hp + int(ceil((n.max_hp - n.hp) * 0.5)) if n.hp > 0 else 0      # down is down until morning
				r.finish(not last)
				for c in co.party.members:
					if c.hp <= 0:
						continue
					c.heal(int(ceil((c.max_hp() - c.hp) * 0.5)))
					c.stamina += int(ceil((c.max_stamina() - c.stamina) * 0.6))
					c.magic += int(ceil((c.max_magic() - c.magic) * 0.6))
			through += int(ok_)
	print("the night  party of %d  all three waves won at the first try %d%%  knocked down per night %.1f" % [who.size() + 1, 100 * through / tries, float(falls) / tries])


func _company(cls: String, who: Array):
	var co = CompanyS.found({"name": "T", "cls": cls, "sex": "m", "gift": ""})
	for id in who:
		co.add_candidate(id)
	return co


# As in the game: someone alone meets one demon fewer in the raids.
func _play(cls: String, who: Array, foes: Array, guests: Array) -> bool:
	var co = _company(cls, who)
	var r = Rules.new()
	r.begin(co.party, foes.slice(0, 3) if who.is_empty() else foes, guests, EASE)
	var turns := 0
	while r.result() == "" and turns < 600:
		turns += 1
		var u: Dictionary = r.next()
		var s: Dictionary = r.start_turn(u)
		if u.hp <= 0 or s.lose:
			continue
		var a: Array = ["attack", r.choose_foe(u)] if u.foe else r.choose_hero(u)
		r.act(u, a[0], a[1])
		r.end_turn(u)
		for x in r.units:
			if x.hp < 0 or x.hp > x.max_hp or x.pool < 0:
				ok(false, "numbers out of range")
	if turns >= 600:
		ok(false, "a battle never ended")
	if r.result() == "won":
		r.finish()
		for m in co.party.members:
			left += float(m.hp) / m.max_hp() / co.party.members.size()
		for m in co.party.members:
			if m.hp < 1 or m.hp > m.max_hp():
				ok(false, "health after battle")
	return r.result() == "won"


func _reach() -> void:
	var co = _company("oathsworn", ["isolde"])
	var r = Rules.new()
	r.begin(co.party, ["goblin", "imp"], [])
	var me = r.units.filter(func(u): return u.cls == "oathsworn")[0]
	var far = r.units.filter(func(u): return u.cls == "alchemist")[0]
	ok(r.targets(me, "attack").size() == 1, "sword reaches only the front row")
	ok(r.targets(far, "attack").size() == 2, "flask reaches both rows")
	r.units.filter(func(u): return u.id == "goblin")[0].hp = 0
	ok(r.targets(me, "attack").size() == 1 and r.targets(me, "attack")[0].id == "imp", "front gone: back row reachable")
	r.act(me, "skill")
	ok(me.guard, "guarding")
	var imp = r.units.filter(func(u): return u.id == "imp")[0]
	var before: int = far.hp
	for i in 20:
		me.hp = me.max_hp
		r.act(imp, "attack", far)
	ok(far.hp == before, "the guard takes the blows")


# With his Aura the black knight always wins, but never at once, and never drags on.
func _knight() -> void:
	var low := 99
	var high := 0
	for cls in Cfg.CLASSES:
		for who in [[], ["bertram", "anselm", "isolde"], ["jun"]]:
			for i in 5:
				var r = Rules.new()
				r.begin(_company(cls, who).party, ["knight_aura"], ["niamh"])
				while r.result() == "" and r.round_no < 40:
					var u: Dictionary = r.next()
					if r.start_turn(u).lose or u.hp <= 0:
						continue
					var a: Array = ["attack", r.choose_foe(u)] if u.foe else r.choose_hero(u)
					r.act(u, a[0], a[1])
				ok(r.result() == "lost", "the knight must win against " + cls)
				low = mini(low, r.round_no)
				high = maxi(high, r.round_no)
	var won := 0
	for cls in Cfg.CLASSES:
		for i in 4:
			var r = Rules.new()
			r.begin(_company(cls, ["bertram", "anselm", "isolde"]).party, ["knight"], ["niamh"], Skills.PROLOGUE_EASE)
			while r.result() == "" and r.round_no < 40:
				var u: Dictionary = r.next()
				if r.start_turn(u).lose or u.hp <= 0:
					continue
				var a: Array = ["attack", r.choose_foe(u)] if u.foe else r.choose_hero(u)
				r.act(u, a[0], a[1])
			won += 1 if r.result() == "won" else 0
	var brute := 0                          # who only attacks should not get past him
	for cls in Cfg.CLASSES:
		for i in 4:
			var r = Rules.new()
			r.begin(_company(cls, ["bertram", "anselm", "isolde"]).party, ["knight"], ["niamh"], Skills.PROLOGUE_EASE)
			while r.result() == "" and r.round_no < 40:
				var u: Dictionary = r.next()
				if r.start_turn(u).lose or u.hp <= 0:
					continue
				r.act(u, "attack", r.choose_foe(u) if u.foe else r.targets(u, "attack")[0])
			brute += 1 if r.result() == "won" else 0
	print("black knight, round one: %d of %d with skill, %d by only attacking" % [won, Cfg.CLASSES.size() * 4, brute])
	ok(brute < Cfg.CLASSES.size(), "only attacking is not enough for the black knight: %d" % brute)
	ok(won > Cfg.CLASSES.size() * 2.5, "the first round of the black knight can be won: %d of %d" % [won, Cfg.CLASSES.size() * 4])
	print("black knight: the leader falls in round %d to %d" % [low, high])
	ok(low >= 2 and high <= 14, "knight fight length")


# Wounds, stress, food and water in a fight.
func _effects() -> void:
	var co = _company("arbalister", ["isolde"])
	var r = Rules.new()
	r.begin(co.party, ["orc", "imp"], [])
	var me = r.units.filter(func(u): return u.cls == "arbalister")[0]
	var orc = r.units.filter(func(u): return u.id == "orc")[0]
	var plain: int = r.preview(orc, me, {}).dmg
	orc.weak_t = 2
	ok(r.preview(orc, me, {}).dmg < plain, "a weakened demon strikes more softly")
	var water: int = co.party.supplies.water
	co.party.needs.thirst = 2.0
	me.pool = 0
	me.item = "water"
	r.act(me, "item", me)
	ok(me.pool > 0 and co.party.supplies.water == water - 1 and co.party.stage("thirst") == 0, "water in a fight")
	var other = r.units.filter(func(u): return u.cls == "alchemist")[0]
	var mind: int = other.mind
	for i in 60:
		if me.hp > 0:
			r.act(orc, "attack", me)
	ok(me.hp == 0 and other.mind < mind, "seeing a friend fall costs Mind")
	ok(me.wounds.size() <= 1, "one wound a fight")
	other.mind = 0
	var words := {}
	for i in 200:
		other.mind = 0
		words[r.start_turn(other).word] = true
	ok(words.has("panics") and words.has("rages") and words.has("finds resolve"), "all three reactions")
	me.wounds = ["arm"]
	r.finish()
	ok(co.party.leader().injuries.has("arm") and co.party.leader().hp == 1, "wounds are written back")
	co.party.needs.hunger = 3.0
	ok(co.party.eat() and co.party.stage("hunger") == 0, "a meal")
	co.party.supplies.water = 0
	co.party.needs.thirst = 3.0
	ok(not co.party.drink(), "no water, no drink")


# Open cuts and fire: who gets them, what they do, and what ends them.
func _after() -> void:
	var r = Rules.new()
	r.begin(_company("ninja", ["bertram"]).party, ["goblin", "ironclad", "dreg"], [])
	var foe := {}
	for x in r.living(true):
		foe[x.id] = x
		x.max_hp = 9000
		x.hp = 9000
		x.resist = 0.0
	var hero: Dictionary = r.living(false)[0]
	hero.crit = 1000.0
	for id in foe:
		r._blow(hero, foe[id], {"sure": true})
	ok(foe.goblin.cut_t == 2 and foe.goblin.cut >= 2, "a critical cut bleeds")
	ok(foe.ironclad.cut_t == 0 and foe.dreg.cut_t == 0, "iron and slime do not bleed")
	r._blow(hero, foe.ironclad, {"sure": true, "burn": 1.0, "deals": "magic"})
	ok(foe.ironclad.burn_t == 2, "fire goes through iron")
	for i in 2:
		var hp: int = foe.ironclad.hp
		var st: Dictionary = r.start_turn(foe.ironclad)
		ok(st.get("burn", 0) >= 2 and foe.ironclad.hp == hp - st.burn, "the fire bites twice")
	ok(foe.ironclad.burn_t == 0 and r.start_turn(foe.ironclad).get("burn", 0) == 0, "and burns out")
	r._blow(hero, foe.goblin, {"sure": true, "poison": 5})
	ok(foe.goblin.poison_t == 2, "poison works for two turns")
	r.start_turn(foe.goblin)
	r.start_turn(foe.goblin)
	ok(foe.goblin.poison_t == 0 and foe.goblin.poison == 0, "and is forgotten")
	var took := 0
	var race: String = hero.who.race
	hero.who.race = "tideborn"
	hero.hp = 9000
	for i in 200:
		hero.poison_t = 0
		r._blow(foe.goblin, hero, {"sure": true, "power": 0.1, "poison": 1})
		took += int(hero.poison_t > 0)
	ok(took > 60 and took < 140, "Tideborn shrug off half of it: %d of 200" % took)
	hero.who.race = race
	hero.poison = 0
	hero.poison_t = 0
	hero.cut_t = 0
	foe.goblin.crit = 1000.0
	hero.hp = 500
	hero.max_hp = 500
	hero.resist = 0.0
	r._blow(foe.goblin, hero, {"sure": true})
	ok(hero.cut_t == 3, "their blades cut us too, a turn longer")
	hero.burn = 4
	hero.burn_t = 2
	r.act(hero, "defend")
	ok(hero.burn_t == 0 and hero.cut_t == 3, "defending puts the fire out, not the bleeding")
	for w in [["water", 3, 0], ["medicine", 0, 0]]:
		hero.burn_t = 2
		hero.item = w[0]
		r.party.supplies[w[0]] = 1
		r.act(hero, "item", hero)
		ok(hero.cut_t == w[1] and hero.burn_t == w[2], w[0] + " cures the right things")
	_cures()
	_retreat()


# Every ailment has a cure; it ends it, and keeps it away for the rest of the fight.
func _retreat() -> void:
	var r = Rules.new()
	r.begin(_company("oathsworn", ["bertram"]).party, ["orc", "goblin"], [])
	r.doomed = true
	ok(r.run_chance() == 0.0, "nobody outruns the black knight, and the card says so")
	r.doomed = false
	var first: float = r.run_chance()
	ok(first >= 0.2 and first <= 0.95, "a fair chance to run: %.2f" % first)
	for u in r.living(false):
		u.spd += 4
	ok(r.run_chance() > first, "faster people get away more easily")
	for u in r.living(false):
		u.spd -= 4
	r.run()
	ok(r.run_chance() > first, "and the second try is easier")
	r.living(false)[0].hp = 3
	var was: Array = r.living(false).map(func(u): return u.hp)
	r.parting_blow()
	ok(r.living(false).size() == was.size() and r.living(false)[0].hp == 1 and r.living(false)[1].hp < was[1], "running hurts, but nobody falls to it")
	var away := 0
	for i in 2000:
		r.tries = 0
		away += int(r.run())
	ok(absf(away / 2000.0 - first) < 0.05, "the card tells the truth: %.2f, %.2f" % [away / 2000.0, first])


func _cures() -> void:
	var r = Rules.new()
	r.begin(_company("oathsworn", ["bertram"]).party, ["rat", "goblin"], [])
	var rat: Dictionary = r.living(true)[0]
	var h: Dictionary = r.living(false)[0]
	h.merge({"resist": 0.0, "hp": 900, "max_hp": 900}, true)
	var give := func(k: String) -> void:
		h.item = k
		r.party.supplies[k] = 1
		r.act(h, "item", h)
	r._blow(rat, h, {"sure": true, "poison": 2})
	var bites: Array = []
	for i in 7:
		bites.append(r.start_turn(h).poison)
	ok(bites == [2, 3, 4, 5, 6, 6, 6] and h.poison_t > 0, "poison stays in us and gets worse: %s" % [bites])
	give.call("medicine")
	ok(h.poison == 3 and h.poison_t > 0, "medicine only slows poison")
	var all: Array = []
	for k in Cfg.CURES:
		all += Skills.ITEMS[k].ends
		for e in Skills.ITEMS[k].ends:
			if e == "stun":
				h.stun = true
			else:
				h[e + "_t"] = 2
		give.call(k)
		for e in Skills.ITEMS[k].ends:
			ok(not h.stun if e == "stun" else h[e + "_t"] == 0, "%s ends %s" % [k, e])
		ok(int(r.party.supplies[k]) == 0, k + " is used up")
	for e in ["poison", "cut", "stun", "mute", "weak", "dream"]:
		ok(e in all, "no cure for " + e)
	for i in 40:
		r._blow(rat, h, {"sure": true, "poison": 2, "stun": 1.0, "weak": 1.0, "dream": 3, "cut": 3, "bleed": 1.0})
	ok(h.poison_t + h.cut_t + h.weak_t + h.dream_t == 0 and not h.stun, "and keeps it away in this fight")
	h.poison = 5
	h.poison_t = 2
	r._cure(h, Skills.SKILLS.alchemist.filter(func(x): return x.name == "Healing draught")[0].cures)
	ok(h.poison == 0, "the draught ends poison")


# Swords for flesh, hammers for iron, points for hide, magic and heavy blows for slime (Skills.DEALS, BODY).
func _bodies() -> void:
	for id in Skills.FOES:
		ok(Skills.BODY.has(Skills.FOES[id].get("body", "flesh")), "no such body: " + id)
	var r = Rules.new()
	r.begin(_company("oathsworn", ["bertram"]).party, ["ironclad", "goblin", "orc", "dreg"], [])
	var foe := {}
	for x in r.living(true):
		foe[x.id] = x
	var hero: Dictionary = r.living(false)[0]
	for w in [["oathsworn", "goblin", 1.25], ["oathsworn", "ironclad", 0.75], ["runesmith", "ironclad", 1.25], ["runesmith", "orc", 0.75], ["slinger", "ironclad", 0.75], ["slinger", "goblin", 1.25], ["slinger", "dreg", 1.25], ["runesmith", "dreg", 1.25], ["talisman", "orc", 1.25], ["forgepriest", "orc", 1.25], ["forgepriest", "dreg", 1.0],
			["archer", "orc", 1.25], ["archer", "dreg", 0.75], ["arcanist", "dreg", 1.25], ["arcanist", "ironclad", 1.0]]:
		hero.cls = w[0]
		ok(is_equal_approx(r.match_up(hero, foe[w[1]], {}), w[2]), "%s against %s" % [w[0], w[1]])
	hero.cls = "oathsworn"
	ok(is_equal_approx(r.match_up(hero, foe.ironclad, {"deals": "blunt"}), 1.25), "a shield bash crushes, whoever does it")
	ok(r.match_up(foe.goblin, hero, {}) == 1.0, "only the party's blows are measured")
	hero.crit = 1000.0
	foe.ironclad.hp = 9000
	foe.dreg.hp = 9000
	r._blow(hero, foe.ironclad, {"sure": true, "deals": "blunt"})
	ok(foe.ironclad.bare == 4 and foe.ironclad.bare_t == 1, "a heavy critical blow cracks iron")
	r.start_turn(foe.ironclad)
	ok(foe.ironclad.bare == 0, "for one turn only")
	r._blow(hero, foe.dreg, {"sure": true, "deals": "magic"})
	ok(foe.dreg.weak_t == 1, "a magic critical blow weakens")
	var closed: int = r.preview(hero, foe.ironclad, {}).dmg
	foe.ironclad.bare = 6
	ok(r.body(foe.ironclad) == "flesh" and r.preview(hero, foe.ironclad, {}).dmg > closed * 1.5, "cracked iron is only flesh, and a sword bites again")


# The drummer drives the others on until it falls; the cleaver needs a turn to raise its blade.
# The skills of the monsters (Skills.FOE_MOVES).
func _moves() -> void:
	for id in Skills.FOES:
		var many: int = Skills.FOES[id].get("moves", {}).size() + ["heavy", "murmurs", "drums", "borrows", "snuffs", "gnaws"].filter(func(k): return Skills.FOES[id].has(k)).size()
		ok(id == "yue" or many == (4 if id == "vorgath" else 3 if id.begins_with("knight") else 2 if id in ["captain", "mother", "unremembered", "swallower"] else 1), "one skill each, two for a boss, three for the knight, four for the last boss: %s has %d" % [id, many])
	var r = Rules.new()
	r.begin(_company("oathsworn", ["bertram", "anselm"]).party, ["hound", "hound", "hound"], [])
	var hounds: Array = r.living(true)
	r.round_no = 1
	for h in hounds:
		h.turns = 1
		r.start_turn(h)
	ok(hounds.filter(func(h): return h.plan == "howl").size() == 1, "only one hound howls in a round")
	var hero: Dictionary = r.living(false)[0]
	var mind: int = hero.mind
	r.act(hounds[0], "attack", hero)
	ok(hero.mind < mind and hounds[0].plan == "", "the howl takes calm")
	# a dirty cut bleeds for two turns, and medicine closes it
	var got := false
	for i in 60:
		hero.hp = hero.max_hp
		hounds[0].plan = "dirty_cut"
		hounds[0].acc = 200.0
		r.act(hounds[0], "attack", hero)
		got = got or hero.cut_t == 2
	ok(got, "a dirty cut bleeds")
	hero.hp = 20
	hero.cut_t = 2
	hero.cut = 3
	r.start_turn(hero)
	ok(hero.hp == 17 and hero.cut_t == 1, "it bleeds on")
	hero.item = "medicine"
	r.party.supplies["medicine"] = 1
	r.act(hero, "item", hero)
	ok(hero.cut_t == 0, "medicine closes a cut")
	# forgetting lasts one turn of their own
	hero.pool = hero.max_pool
	hero.mute_t = 1
	ok(not r.can_skill(hero), "no skill while forgetting")
	r.end_turn(hero)
	ok(r.can_skill(hero), "it comes back")
	# the captain points at the weakest, and a guard can take the blow
	r = Rules.new()
	r.begin(_company("oathsworn", ["bertram", "anselm"]).party, ["captain"], [])
	var cap: Dictionary = r.living(true)[0]
	var us: Array = r.living(false)
	us[2].hp = 5
	cap.turns = 3
	r.round_no = 4
	r.start_turn(cap)
	ok(cap.plan == "execute" and is_same(cap.mark, us[2]), "he marks the weakest")
	r.act(cap, "attack", us[0])
	ok(cap.raised and us[2].hp == 5, "first the warning")
	r.start_turn(cap)
	ok(cap.plan == "" and is_same(r.choose_foe(cap), us[2]), "then at the one he marked")
	us[0].guard = true
	cap.acc = 200.0
	var struck := false
	for i in 20:
		us[0].max_hp = 9999
		us[0].hp = 9999
		cap.raised = true
		r.act(cap, "attack", r.choose_foe(cap))
		struck = struck or us[0].hp < 9999
	ok(us[2].hp == 5 and struck, "a guard takes it for them")
	# her young come once, when half her health is gone
	r = Rules.new()
	r.begin(_company("oathsworn", ["bertram", "anselm"]).party, ["mother", "rat", "rat"], [])
	var her: Dictionary = r.living(true)[0]
	r.start_turn(her)
	ok(her.plan == "", "not while she is well")
	her.hp = her.max_hp / 3
	r.start_turn(her)
	ok(her.plan == "brood", "she calls them")
	r.act(her, "attack", r.living(false)[0])
	ok(r.living(true).size() == Rules.PACK, "there is room for four")
	r.start_turn(her)
	ok(her.plan == "", "only once")


func _war_clan() -> void:
	var r = Rules.new()
	r.begin(_company("oathsworn", ["bertram"]).party, ["cleaver", "goblin", "drummer"], [])
	var foes: Array = r.living(true)
	var hero: Dictionary = r.living(false)[0]
	var before: int = r.preview(foes[1], hero, {}).dmg
	for i in 5:
		ok(r.drums(foes[2]), "it drums while others stand")
		r.act(foes[2], "attack", hero)
	ok(foes[1].beat == Rules.BEATS and r.preview(foes[1], hero, {}).dmg > before, "the drum makes them hit harder")
	foes[2].hp = 0
	ok(r.preview(foes[1], hero, {}).dmg == before, "it stops with the drummer")
	var hp: int = hero.hp
	r.act(foes[0], "attack", hero)
	ok(foes[0].raised and hero.hp == hp, "first it raises the blade")
	foes[0].stun = true
	r.start_turn(foes[0])
	ok(not foes[0].raised, "a stun lowers the blade")
	r.act(foes[0], "attack", hero)
	hero.max_hp = 999
	hero.hp = 999
	for i in 12:
		foes[0].raised = true
		r.act(foes[0], "attack", hero)
	ok(not foes[0].raised and hero.hp < 999, "then it falls")
	foes[0].hp = 0
	foes[1].hp = 0
	foes[2].hp = 10
	ok(not r.drums(foes[2]), "alone, the drummer fights")
	for id in Skills.FOES:
		for f in Skills.FOES[id].get("looks", [Skills.FOES[id].file]):
			ok(ResourceLoader.exists((f if f.begins_with("res://") else Cfg.BATTLE_FOE_DIR + f + ".png")) and ResourceLoader.exists("res://assets/sprites/characters/portraits/%s.png" % f.get_file().get_basename()), "picture of " + f)
	for place in ["village_burning", "forest_deep", "old_mine"]:
		var l: Array = Skills.looks(["goblin", "goblin", "hound", "hound"], place)
		ok(l[0] != l[1] and l[2] != l[3], "no twins at " + place)


# A story character stands beside a full party of five: nobody has to step back for them.
func _sixth() -> void:
	for level in [1, 5, 10]:                # Niamh keeps up with the company
		var co = _company("oathsworn", ["anselm", "isolde"])
		for c in co.party.members:
			Growth.catch_up(c, level)
		var r = Rules.new()
		r.begin(co.party, ["orc"], ["niamh"])
		var n = r.living(false).filter(func(u): return u.id == "niamh")[0]
		ok(absi(n.max_hp - (48 + 6 * (level - 1))) <= 1, "Niamh at level %d: %d" % [level, n.max_hp])
	ok(not Cfg.BATTLE_SCENES.forest_portal.has("portal") and not Cfg.BATTLE_SCENES.captains_camp.has("portal"), "the war camp has summoning stones, no portal")
	for g in Skills.GUESTS:
		var r = Rules.new()
		r.begin(_company("oathsworn", ["bertram", "anselm", "isolde", "jun"]).party, ["orc", "goblin"], [g])
		var ours: Array = r.living(false)
		ok(ours.size() == Cfg.PARTY_MAX + Cfg.STORY_SPOT and ours.filter(func(u): return u.who != null).size() == Cfg.PARTY_MAX, "a sixth spot for " + g)
	var six: Array = load("res://scripts/battle/battle_scene.gd").six_spots(range(6).map(func(i): return {"file": Cfg.look(["shieldbearer", "oathsworn", "monk", "dawnpriest", "archer", "talisman"][i], "m"), "back": i > 2}))
	ok(six.size() == Cfg.PARTY_MAX + Cfg.STORY_SPOT and range(5).all(func(i): return six[i] - six[i + 1] > 40.0) and six[0] < Cfg.BATTLE_FOE_X[0], "a place to stand for all six: %s" % [six])


# On the ground on the war map: help comes in time, or it does not.
func _bleeding() -> void:
	var co = _company("oathsworn", ["bertram", "anselm"])
	var r = Rules.new()
	r.begin(co.party, ["ogre"], ["niamh"])
	var by := {}
	for u in r.units:
		by[u.id] = u
	by.bertram.hp = 0
	ok(not r.bleeds(by.bertram), "nobody bleeds to death in the prologue")
	r.mortal = true
	by.leader.hp = 0
	by.niamh.hp = 0
	ok(r.bleeds(by.bertram) and not r.bleeds(by.leader) and not r.bleeds(by.niamh), "only companions bleed")
	by.anselm.item = "medicine"
	ok(r.targets(by.anselm, "item").has(by.bertram) and not r.targets(by.anselm, "attack").has(by.bertram), "medicine reaches those on the ground")
	r._bleed_out()
	r.act(by.anselm, "item", by.bertram)
	ok(by.bertram.hp > 0 and by.bertram.bleed == Rules.BLEED, "back on their feet")
	by.bertram.hp = 0
	for i in Rules.BLEED:
		r._bleed_out()
	ok(by.bertram.dead and r.gone.size() == 1 and not r.helpable().has(by.bertram) and not by.leader.dead, "too late for one, the leader holds on")
	r.finish()
	ok(not co.party.find("bertram").alive() and co.party.leader().hp == 1, "dead after the battle, and the leader is up")
	ok(co.party.living().size() == 2 and co.party.the_dead().size() == 1, "the body comes along")
	# --- several waves: whoever is down stays down until the last one is over
	r = Rules.new()
	r.begin(co.party, ["goblin"], [])
	r.living(false).filter(func(u): return u.id == "anselm")[0].hp = 0
	r.finish(true)
	var an = co.party.find("anselm")
	Growth.reward(co, 500)
	ok(an.hp == 0 and an.alive(), "still down after the first wave, even with a new level")
	co.party.supplies.medicine = 1
	r = Rules.new()
	r.begin(co.party, ["goblin"], [])
	r.mortal = true
	var lying: Dictionary = r.units.filter(func(u): return u.id == "anselm")[0]
	ok(lying.hp <= 0 and not r.bleeds(lying) and r.living(false).size() == 1, "the second wave begins without them, and they are bandaged")
	for i in Rules.BLEED + 1:
		r._bleed_out()
	ok(not lying.dead and r.helpable().has(lying), "they do not die of it")
	r.living(false)[0].item = "medicine"
	r.act(r.living(false)[0], "item", lying)
	ok(lying.hp > 0 and not lying.out, "medicine still lifts them")
	lying.hp = 0
	r.finish()
	ok(an.hp == 1, "up again when it is over")


# What the attributes do, in numbers.
func _stats() -> void:
	var who := func(cls: String, k: String, v: int) -> Dictionary:
		var c = CompanyS.found({"name": "T", "cls": cls, "sex": "m"})
		c.party.leader().attrs[k] = v
		c.party.leader().restore()
		var r = Rules.new()
		r.rng.seed = 5
		r.begin(c.party, ["ogre", "thrall"], [])
		return {"r": r, "me": r.units.filter(func(u): return not u.foe)[0], "ogre": r.units.filter(func(u): return u.foe)[0]}
	for pair in [["oathsworn", "str"], ["archer", "dex"], ["arcanist", "int"]]:
		var low: Dictionary = who.call(pair[0], pair[1], 5)
		var high: Dictionary = who.call(pair[0], pair[1], 15)
		ok(is_equal_approx(high.me.atk, low.me.atk * 1.5), "ten points are half as much harm again: " + pair[0])
	var priest: Dictionary = who.call("dawnpriest", "int", 15)
	ok(preload("res://scripts/battle/tells.gd").facts(priest.me, Skills.SKILLS.dawnpriest[0]).begins_with("Heals"), "the card says how much it heals")
	ok(is_equal_approx(priest.me.mends, 1.5), "Intellect mends")
	var weak: Dictionary = who.call("stalker", "dex", 5)
	var deft: Dictionary = who.call("stalker", "dex", 15)
	ok(weak.r.venom(weak.me, {"poison": 5}) == 5 and deft.r.venom(deft.me, {"poison": 5}) == 10, "poison grows with Dexterity")
	ok(is_equal_approx(weak.r.stun_chance(weak.me, {"stun": 0.5}), 0.5) and is_equal_approx(deft.r.stun_chance(deft.me, {"stun": 0.5}), 0.7), "so does the chance to stun")
	ok(weak.r.stun_chance(deft.me, {}) == 0.0, "no stun out of nothing")
	var calm: Dictionary = who.call("oathsworn", "wil", 30)
	ok(calm.me.resist == Cfg.RESIST_MOST and calm.ogre.resist == 0.1, "resisting has a limit")
	var n := 0
	for i in 2000:
		n += int(calm.r._resists(calm.me, {}))
	ok(n > 900 and n < 1100, "half of it is resisted: %d" % n)
	var before: int = weak.r.preview(weak.me, weak.ogre, {}).dmg
	weak.ogre.stun = true
	ok(weak.r.preview(weak.me, weak.ogre, {}).dmg > before, "a stunned enemy is open")
	var quick := {}
	for cls in Cfg.CLASSES:
		quick[cls] = CompanyS.found({"name": "T", "cls": cls, "sex": "m"}).party.leader().speed()
	ok(quick.values().max() == quick.ninja and quick.shieldbearer == quick.values().min(), "the ninja is first, the wall is last")
	for id in Gear.ITEMS:
		var sum := 0
		for k in Cfg.ATTRS:
			sum += int(Gear.ITEMS[id].get(k, 0))
			ok(int(Gear.ITEMS[id].get(k, 0)) <= 2, "gear adds little: " + id)
		ok(sum <= 2 or id == "ring", "gear adds little in all: " + id)
