extends SceneTree
# Plays every mission of the war map by itself, both ways, and prints how often a sensible
# player wins it and how much health is left:
# at the level of the place and with the gear people have by then; the Raid Captain also
# unprepared, which must not work.
#   DW_SIZE=2..5  DW_EASE=0.7 (default Skills.MAP_EASE)  DW_LEVEL=-2 (levels below the place)  DW_ONLY=captain  godot --headless --path . --script tests/test_missions.gd

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const Skills = preload("res://scripts/data/skills.gd")
const M = preload("res://scripts/data/missions.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Gear = preload("res://scripts/data/gear.gd")
const FRIENDS := ["anselm", "isolde", "jun", "maren"]
var RUNS := int(OS.get_environment("DW_RUNS")) if OS.has_environment("DW_RUNS") else 4

const MORE := 16                    # extra fights for each class when a place looks too hard
var bad := 0


func _init() -> void:
	var size := int(OS.get_environment("DW_SIZE")) if OS.has_environment("DW_SIZE") else 4
	var ease_ := float(OS.get_environment("DW_EASE")) if OS.has_environment("DW_EASE") else Skills.MAP_EASE
	_data()
	var line := "party %d ease %.2f " % [size, ease_]
	var off := int(OS.get_environment("DW_LEVEL"))
	for id in M.TALES:
		if OS.has_environment("DW_ONLY") and id != OS.get_environment("DW_ONLY"):
			continue
		for way in M.TALES[id].ways.size():
			var won := 0
			var left := 0.0
			var low := RUNS
			_dead = 0
			_turns = [0, 0, 0]
			_ran = 0
			_shaken = 0.0
			_heads = 0
			for cls in Cfg.CLASSES:
				var w := 0
				for i in RUNS:
					var l := _play(cls, size, id, way, ease_, maxi(1, M.level(id) + off))
					left += maxf(l, 0.0)
					w += 1 if l > 0.0 else 0
				won += w
				low = mini(low, w)
				if OS.has_environment("DW_CLASSES"):
					print("%s: %d%%" % [cls, 100 * w / RUNS])
			var n: int = Cfg.CLASSES.size() * RUNS
			var goal := 0.42 if id == M.BOSS else 0.75
			if off == 0 and won < n * goal:            # few fights, so it may be bad luck: play many more before saying so
				for cls in Cfg.CLASSES:
					for i in MORE:
						var l := _play(cls, size, id, way, ease_, M.level(id))
						left += maxf(l, 0.0)
						won += 1 if l > 0.0 else 0
				n += Cfg.CLASSES.size() * MORE
			line += "\n  %s %d: won %d%% (worst class %d/%d), health left %d%%, calm lost %d%%, dead per 100: %d, turns shaken %d%% breaking %d%%, ran per 100: %d" % [id, way, 100 * won / n, low, RUNS, 100 * left / maxi(1, won), 100 * _shaken / maxi(1, _heads), 100 * _dead / n, 100 * _turns[1] / maxi(1, _turns[0] + _turns[1] + _turns[2]), 100 * _turns[2] / maxi(1, _turns[0] + _turns[1] + _turns[2]), 100 * _ran / n]
			if off == 0 and won < n * goal:      # the boss with four people: about 0.6
				bad += 1
				line += "  TOO HARD"
	print(line)
	if off == 0 and not OS.has_environment("DW_ONLY"):
		for lvl in [3, 5]:              # too early for the Raid Captain
			var w := 0
			for cls in Cfg.CLASSES:
				for i in 6:                 # with only a few fights luck decides
					w += 1 if _play(cls, size, M.BOSS, 0, ease_, lvl) > 0.0 else 0
			print("the Raid Captain at level %d: won %d of %d" % [lvl, w, Cfg.CLASSES.size() * 6])
			if w > Cfg.CLASSES.size() * 6 * (0.1 if lvl == 3 else 0.35):      # measured: about 0 and 0.25
				bad += 1
				print("FAIL too easy at level ", lvl)
	print("ALL PASSED" if bad == 0 else "FAILED: %d" % bad)
	quit(0 if bad == 0 else 1)


# Every place has a picture, a light, a road, and foes that exist.
func _data() -> void:
	for id in M.NODES:
		var n: Dictionary = M.NODES[id]
		var good: bool = Cfg.BATTLE_SCENES.has(n.place) and ResourceLoader.exists("res://assets/sprites/warmap/places/%s.png" % n.place) \
			and M.ROADS.any(func(r): return id in [r[0], r[1]]) and n.get("foes", []).all(func(f): return Skills.FOES.has(f)) and (id == M.START or M.TALES.has(id))
		if not good:
			bad += 1
			print("FAIL place ", id)
	# Everybody on the road can be met once, and what they give or take is booked.
	const Meet = preload("res://scripts/data/meetings.gd")
	for id in Meet.MEETS:
		for w in Meet.MEETS[id].ways.size():
			var co = CompanyS.found({"name": "T", "cls": "monk", "sex": "m", "gift": ""})
			co.gold = 50
			var rations := int(co.party.supplies.rations)
			co.flags["way"] = w
			var sc: Dictionary = Meet.scene(co, id, M.PARTY)
			var way: Dictionary = Meet.MEETS[id].ways[w]
			Meet.settle(co, id)
			var due := rations + int(way.get("gain", {}).get("rations", 0)) - int(way.get("cost", {}).get("rations", 0))
			if co.gold != 50 + int(way.get("gold", 0)) or int(co.party.supplies.rations) != due or not id in co.flags.met or not Cfg.BATTLE_SCENES.has(sc.place):
				bad += 1
				print("FAIL meeting ", id, " ", w)


# Somebody of this level, with what is usual to wear by the time one is of the other.
func _grown(c, lvl: int, dress: int) -> void:
	Growth.catch_up(c, lvl)
	Growth.auto(c)
	var rank := 2 if dress >= 7 else (1 if dress >= 4 else (0 if dress >= 2 else -1))
	if rank >= 0:
		c.gear.armour = {"light": ["quilted", "lining", "vestment"], "medium": ["leather", "brigandine", "frontier"], "heavy": ["mail", "plate", "siege"]}[c.armour][rank]
	var main: String = c.class_def().main[0]
	if dress >= 3:
		c.gear.t1 = {"str": "tusks", "end": "ox_heart", "dex": "feather", "int": "lens", "wil": "beads"}[main]
	if dress >= 5:
		c.gear.t2 = "string"
	if dress >= 8:
		c.gear.t1 = {"str": "drumskin", "end": "drumskin", "dex": "arrowhead", "int": "starglass", "wil": "starglass"}[main]
	c.gear.weapon = 2 if dress >= 7 else (1 if dress >= 4 else 0)
	c.restore()


var _dead := 0
var _turns := [0, 0, 0]                # turns taken Steady, Shaken, Breaking
var _ran := 0                          # who ran away
var _shaken := 0.0                     # calm lost, and by how many people
var _heads := 0
# Health left (0..1), or -1 when lost. Between two fights they catch their breath, as in the game.
func _play(cls: String, size: int, id: String, way: int, ease_: float, lvl: int) -> float:
	var co = CompanyS.found({"name": "T", "cls": cls, "sex": "m", "gift": ""})
	for k in size - 1:
		co.add_candidate(FRIENDS[k])
	for c in co.party.members:
		_grown(c, lvl, int(OS.get_environment("DW_GEAR")) if OS.has_environment("DW_GEAR") else lvl)
	co.flags["map_won"] = ["depot", "fort"]
	if OS.has_environment("DW_CALM"):        # they come from another place, and nobody has slept
		for c in co.party.members:
			c.mind = int(c.max_mind() * float(OS.get_environment("DW_CALM")))
	var first := true
	var waves: Array = M.fights(co, id, way)
	var guest_hp := -1
	for wave in waves.size():
		var foes: Array = waves[wave]
		if foes.is_empty():              # nobody fights here
			return 1.0
		var r = Rules.new()
		r.begin(co.party, foes, ([M.HELP[id]] if M.HELP.has(id) else []) + (["godwin"] if M.LORD in foes else []), ease_ * Growth.toughness(M.level(id)) * (float(OS.get_environment("DW_FIERCE")) if OS.has_environment("DW_FIERCE") else M.fierce(id, foes, true)))
		for u in r.living(true):
			u.hp -= int(u.max_hp * float(M.TALES[id].ways[way].get("hurt", 0.0)) * (1.0 if first else 0.0))
		first = false
		for u in r.units:
			if u.who == null and u.id == M.HELP.get(id, "") and guest_hp >= 0:
				u.hp = guest_hp
		r.mortal = true
		r.cheer = Cfg.MIND_GAIN.war_victory
		r.war = Cfg.WAR_DREAD
		var turns := 0
		while r.result() == "" and turns < 600:
			turns += 1
			var u: Dictionary = r.next()
			if not u.foe and u.who != null:
				_turns[r.stress_stage(u)] += 1
			if r.start_turn(u).lose or u.hp <= 0:
				continue
			var a: Array = ["attack", r.choose_foe(u)] if u.foe else r.choose_hero(u)
			r.act(u, a[0], a[1])
			r.end_turn(u)
		if r.result() != "won":
			return -1.0
		_ran += r.ran.size()
		r.finish(wave < waves.size() - 1)
		co.party.battle_done()
		co.party.ease_need("thirst", 9.0)
		co.party.ease_need("tiredness", 9.0)
		for c in co.party.runaways():       # as main._welcome
			if c.away == c.READY:
				c.come_back()
		for u in r.units:
			if u.who == null and u.id == M.HELP.get(id, ""):
				guest_hp = u.hp + int(ceil((u.max_hp - u.hp) * M.REST_BOSS)) if u.hp > 0 else 0
		for c in co.party.members:           # as main._breathe
			if c.hp <= 0:
				continue
			c.heal(int(ceil((c.max_hp() - c.hp) * (M.REST_BOSS if id == M.BOSS else M.REST))))
			c.stamina += int(ceil((c.max_stamina() - c.stamina) * 0.6))
			c.magic += int(ceil((c.max_magic() - c.magic) * 0.6))
	_dead += co.party.the_dead().size()
	for m in co.party.members:
		_shaken += 1.0 - float(m.mind) / m.max_mind()
		_heads += 1
	var h := 0.0
	for m in co.party.members:
		h += float(m.hp) / m.max_hp() / co.party.members.size()
	return h
