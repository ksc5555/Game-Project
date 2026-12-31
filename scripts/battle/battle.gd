extends "res://scripts/battle/battle_scene.gd"
# A playable turn-based battle: shows rules.gd on the painted scene and asks the player what
# each of their people does. Below the scene lies one panel: while something happens it shows the
# whole party, and on a turn it shows whose turn it is and a row of cards to choose from.
#
#   1-5, Left / Right + Enter, or tap    choose a card (or tap the one to hit)      Esc  back
# Cards: Attack, Skills (three), Pack (medicine, ration, water), Defend; then whom, with the
# chance to hit and the harm. Top: the party's needs, and who is next (demons framed in red).
# ended("won" / "lost" / "fled") comes when it is over; a win or a retreat is written back to the party.

const Growth = preload("res://scripts/data/growth.gd")
signal ended(result: String)

const Effects = preload("res://scripts/battle/effects.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const Tells = preload("res://scripts/battle/tells.gd")
const Ailments = preload("res://scripts/battle/ailments.gd")
const Skills = preload("res://scripts/data/skills.gd")
const CardsS = preload("res://scripts/ui/cards.gd")
const Settings = preload("res://scripts/core/settings.gd")
const RiseS = preload("res://scripts/battle/rise_light.gd")
const NeedsS = preload("res://scripts/ui/needs_bar.gd")
const EnemyCard = preload("res://scripts/battle/enemy_card.gd")
const PANEL_Y := 282.0              # the panel lies from here to the bottom
const LIFT := 58.0                  # the scene moves up this far, so the feet stay in view
const DARK := Color(0.42, 0.42, 0.5)    # the scene without a torch
const DIMS := 0.4                   # so much of the way there it has sunk when the torch is nearly out
const STRIP := 10                    # faces in the turn order
const HIT_COL := Color(0.95, 0.72, 0.5)
const DREAM_COL := Color(0.72, 0.6, 0.9)     # calm that is lost
const HURT_COL := Color(0.9, 0.36, 0.28)
const HEAL_COL := Color(0.62, 0.8, 0.42)
const WARD_COL := Color(0.86, 0.78, 0.64)

var rules
var nodes := {}                     # index in rules.units -> fighter
var teach = null                    # the lessons of the first fights (lessons.gd), or null
var state := "wait"                 # wait | read | menu | skills | items | target | over
var came_from := "menu"             # where Esc leads from the choice of a target
var actor := {}
var command := ""
var cures := false                  # the pack is open at the cures
var choices: Array = []             # who can be aimed at, in the order of the cards
var red := 1.0                      # how strongly the struck flash
var _linger := 0.0
var effects                         # what the skills look like
var auto := false                   # the tests let it play by itself
var cards
var needs
var hud: Node2D                     # the panel and everything on it; does not move with the scene
var _drawn := 0
var _looked := 0.0                  # seconds until everybody is looked at again
var _chosen: Array = []
var called := {}                    # the name plate at the top: {who, name, foe}, for as long as _called_t lasts
var _called_t := 0.0
var headline := ""                  # one line over the panel: what is happening
var _over: Node2D                   # bars, marks and numbers above everyone


######################################### Setup ##############################################

func fight(company, place: String, foe_ids: Array, guests := [], ease := 1.0, solo := false) -> void:
	rules = Rules.new()
	duel = solo
	rules.begin(company.party, foe_ids, guests, ease, solo)
	for u in rules.units:
		if u.who == null and not u.foe:
			u.name = company.Doubles.tell(company, u.name)
	var list: Array = []
	for u in rules.units:
		if not u.foe:
			var file: String = company.look_of(u.id, Skills.GUESTS[u.id].file) if u.who == null else u.who.look()
			list.append({"file": file, "back": u.row == "back"})
	var them: Array = Skills.looks(foe_ids, place)
	for i in them.size():
		if foe_ids[i] == "yue":            # the duel
			them[i] = company.look_of("yue", them[i])
	foe_backs = foe_ids.map(func(id): return Skills.FOES[id].row == "back")
	setup(place, list, them)
	Sound.music(Sound.battle_music(foe_ids, place))
	Sound.fight(self, true)
	for i in list.size():
		nodes[i] = heroes[i]
		if rules.units[i].hp <= 0:          # still on the ground from the wave before
			nodes[i].fall().custom_step(9.0)
	for i in foe_ids.size():
		nodes[list.size() + i] = foes[i]
		if Skills.FOES[foe_ids[i]].has("aura"):
			foes[i].aura(Skills.FOES[foe_ids[i]].aura)
		if foe_ids[i] == "swallower":       # its bar hangs above the waving hand, not across it
			foes[i].height += 11.0
	for u in rules.living(false):
		u["felt"] = rules.stress_stage(u)
	lift = LIFT
	hint.visible = false
	_over = Node2D.new()
	_over.draw.connect(_draw_over)
	stage.add_child(_over)
	effects = Effects.new()
	effects.battle = self
	heroes[0].get_parent().add_child(effects)
	_make_hud()
	_loop()


func _make_hud() -> void:
	hud = Node2D.new()
	hud.z_index = 5                     # over whoever steps forward to strike
	hud.draw.connect(_draw_hud)
	add_child(hud)
	needs = NeedsS.new()
	needs.party = rules.party
	hud.add_child(needs)
	cards = CardsS.new()
	cards.position = Vector2(166, PANEL_Y + 11.0)
	cards.width = 468.0
	hud.add_child(cards)
	cards.visible = false
	if teach != null and not teach.needy():
		needs.modulate.a = 0.3          # hunger and thirst can wait


func node_of(u: Dictionary):
	for i in rules.units.size():
		if is_same(rules.units[i], u):
			return nodes.get(i)                 # null = still on their way
	return null


######################################### Turns ##############################################

func _loop() -> void:
	await _pause(0.7)
	while rules.result() == "":
		var u: Dictionary = rules.next()
		if not rules.joined.is_empty():
			await _prowl()
		if teach != null and not auto and not teach.knows("welcome"):
			await _explain_turns(u)
		while not rules.gone.is_empty():
			var d: Dictionary = rules.gone.pop_front()
			Sound.hush(-60.0, 2.2)
			_number(d, "Dead", HURT_COL, -14.0)
			node_of(d).modulate = Color(0.34, 0.34, 0.38)
			headline = "%s is dead." % d.name
			await _pause(1.4)
		var f = node_of(u)
		var s: Dictionary = rules.start_turn(u)
		if s.has("ran"):                    # one less of us: everybody after them moves up
			var kept := {}
			for i in nodes:
				if i != s.ran:
					kept[i - 1 if i > s.ran else i] = nodes[i]
			nodes = kept
			await _ran_off(u, f, s)
			continue
		if s.poison > 0:
			_number(u, str(s.poison), HEAL_COL if u.foe else HURT_COL)
			if _learned():
				_sign(u, "poison")
			effects.poison(node_of(u))
			node_of(u).struck(0.4)
			await _pause(0.45)
			if u.hp <= 0:
				_down(u)
				continue
		if s.get("cut", 0) > 0:
			_number(u, str(s.cut), HEAL_COL if u.foe else HURT_COL)
			if _learned():
				_sign(u, "cut")
			effects.bleed(node_of(u))
			node_of(u).struck(0.4)
			await _pause(0.45)
			if u.hp <= 0:
				_down(u)
				continue
		if s.get("burn", 0) > 0:
			_number(u, str(s.burn), HEAL_COL if u.foe else HURT_COL)
			if _learned():
				_sign(u, "burn")
			effects.burn(node_of(u))
			node_of(u).struck(0.4)
			await _pause(0.45)
			if u.hp <= 0:
				_down(u)
				continue
		if s.get("grown", 0) > 0:
			_number(u, "+%d" % s.grown, HEAL_COL)
			await _pause(0.3)
		if s.get("dream", false):
			_number(u, "bad dream", DREAM_COL, -14.0)
			effects.haunt(node_of(u))
			await _pause(0.4)
		if s.lose:
			_number(u, s.word, UI.DIM)
			if s.word == "stunned":
				effects.daze(node_of(u))
			headline = "" if s.word == "stunned" and _learned() else "%s %s" % [u.name, {"stunned": "is stunned", "too tired": "is too tired to stand"}.get(s.word, s.word)]
			await _pause(0.8)
			continue
		if s.word != "":
			_number(u, s.word, UI.GOLD)
			headline = "%s %s" % [u.name, s.word]
			await _pause(0.8)
		actor = u
		var what: Array
		if u.foe:
			what = ["attack", rules.choose_foe(u)]
		elif s.has("rage"):             # no choosing: at the nearest one
			what = ["attack", rules.targets(u, "attack")[0]]
		elif auto:
			what = rules.choose_hero(u)
		else:
			what = await _ask()
		cards.visible = false
		if what[0] == "retreat":
			if await _run_away():
				rules.cheer = 0
				rules.finish()
				ended.emit("fled")
				return
			rules.end_turn(u)
			actor = {}
			continue
		await _show_act(u, what[0], what[1])
		rules.end_turn(u)
		_show_nerves()
		actor = {}
	state = "over"

	headline = ("" if duel else "%s is dead." % rules.units.filter(rules._leads)[0].name) if rules.result() != "won" else ("The field is yours." if rules.living(true).is_empty() else "We are still standing!")
	await _pause(1.3 if rules.result() == "won" else 0.9)
	if rules.result() == "won":
		await _help_up()
		rules.finish(more)
		await _show_taught()
		await _show_risen()
	ended.emit(rules.result())


func _pause(s: float) -> Signal:
	return get_tree().create_timer(s, false).timeout


# Someone acts: they step in (or shoot), the blows land, numbers rise.
func _show_act(u: Dictionary, what: String, target) -> void:
	var a = node_of(u)
	var s: Dictionary = rules.skill(u) if what == "skill" else {}
	var kind: String = s.get("kind", "hit") if what in ["attack", "skill"] else ""
	var from_x: float = a.position.x
	_call_out(u, what, s)
	Sound.act(s.name if what == "skill" else (u.item if what == "item" else ("attack:" + str(u.get("cls", "")) if what == "attack" and not u.foe else "")), from_x)
	if what == "skill":
		headline = "%s: %s" % [u.name, s.name]
	elif what == "defend":
		Sound.play("guard", from_x)
		_number(u, "Defend", UI.PARCHMENT)
		headline = "%s holds back and breathes" % u.name
	elif what == "item":
		headline = "%s opens the pack" % u.name
		_show_item(target, u.item)
	elif u.plan != "":
		var m: Dictionary = Skills.FOE_MOVES[u.plan]
		kind = ""
		Sound.act(m.name, from_x)
		if not Sound.MOVES.has(m.name) and not Sound.ACTS.has(m.name):
			Sound.voice(a.file, from_x)
		headline = m.say % (_guarded(u, target) if m.kind == "hit" else u.mark).name if "%s" in m.say else m.say
	elif rules.drums(u):
		kind = ""
		Sound.drummer()
		_number(u, "BOOM", UI.PARCHMENT, -14.0)
		shake = 2.5
		headline = "The drum beats. The demons will hit harder until the drummer falls."
	elif rules.winds_up(u):
		kind = ""
		Sound.act("rears:" + u.id, from_x)
		headline = Skills.FOES[u.id].get("raises", Skills.FOES[u.id].get("rears", ("The %s grips his sword. Defend!" if Skills.FOES[u.id].has("winds") else "The %s raises its blade. Defend, or stun it!") % u.name.to_lower()))
	elif rules.murmurs(u):
		Sound.play("murmur", from_x)
		headline = "%s %s" % [u.name, "weeps, and everybody hears it" if u.id == "weeper" else "murmurs names"]
	elif not rules.borrowed(u).is_empty():
		Sound.act("attack:" + u.id, from_x)
		headline = "%s borrows %s" % [u.name, rules.borrowed(u).name]
	else:
		if u.foe and what == "attack":
			Sound.act(("heavy:" if u.raised else "attack:") + u.id, from_x)
		if u.foe and randf() < Sound.OFTEN.get(Sound.throat(a.file)[0], 0.15):
			Sound.voice(a.file, from_x, -4.0)
		headline = "%s %s" % [u.name, Skills.BLOWS.get(u.get("cls", "") if not u.foe else u.id, Skills.BLOWS.get(u.id, "strikes at %s")) % _guarded(u, target).name]
	var aim = target
	if kind == "all":
		aim = rules.living(not u.foe)[0]
	var land := func():
		var worst := 0
		var got: Array = []
		var full: int = rules.beads()
		var done: Array = rules.act(u, what, target)
		if rules.beads() > full:           # the beadkeeper counts
			Sound.play("bead", from_x, -5.0)
		Sound.landed((node_of(aim) if aim is Dictionary and node_of(aim) != null else a).position.x, done.is_empty() or done.any(func(r): return not r.get("miss", false)), not done.is_empty() and done.all(func(r): return r.get("iron", false)))
		while not rules.joined.is_empty():
			_join(rules.joined.pop_front())
		for r in done:
			_result(u, r)
			worst = maxi(worst, int(r.get("dmg", 0)))
			got.append(r)
		if rules.snuffed and stage.modulate != DARK:
			create_tween().tween_property(stage, "modulate", DARK, 0.5)
		if worst > 0:
			shake = clampf(worst / 5.0, 1.5, 5.0)
		return got
	var shown := _look_of(u, what, s, aim)
	if not shown.is_empty():
		if not shown[2].is_empty() and shown[2][0].foe != u.foe:      # the camera leans in on a blow
			lean_to = -1.0 if u.foe != turned else 1.0
			var near := create_tween()
			near.tween_property(self, "lean", 0.7, 0.4).set_trans(Tween.TRANS_SINE)
			near.tween_interval(0.5)
			near.tween_property(self, "lean", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
		red = 0.4 if shown[0] == "play" else 0.65
		await effects.call(shown[0], shown[1], a, shown[2].map(node_of), land)
		red = 1.0
	else:
		await _pause(0.35)
		land.call()
		await _pause(0.6)
	Sound.done()
	for x in rules.units:
		if x.hp <= 0 and not node_of(x).fallen:
			_down(x)
	await _pause(0.15)


# The name plate: who acts, and what the blow is called. Shown before it lands, for every enemy blow and every skill.
func _call_out(u: Dictionary, what: String, s: Dictionary) -> void:
	var n := ""
	if what == "skill":
		n = s.name
	elif what != "attack":
		return
	elif not u.foe:
		n = Skills.STRIKES.get(u.get("cls", ""), Skills.STRIKES.get(u.id, "Strike"))
	elif u.plan != "":
		n = Skills.FOE_MOVES[u.plan].name
	elif rules.drums(u):
		n = "War drum"
	elif rules.winds_up(u):
		n = "Gathers strength"
	elif rules.murmurs(u):
		n = "Weeping" if u.id == "weeper" else "Murmured names"
	elif not rules.borrowed(u).is_empty():
		n = "Borrowed: " + rules.borrowed(u).name
	else:
		n = Skills.STRIKES.get(u.id + "_heavy", "") if u.raised else ""
		n = n if n != "" else Skills.STRIKES.get(u.id, "Strike")
	called = {"who": u.name, "name": n, "foe": u.foe}
	_called_t = 2.0


# Without a torch: something comes out of the dark.
func _prowl() -> void:
	while not rules.joined.is_empty():
		var x: Dictionary = rules.joined.pop_front()
		_join(x)
		headline = "Something comes out of the dark: a %s!" % x.name.to_lower()
		_number(x, "joins", HURT_COL)
		Sound.voice(node_of(x).file, node_of(x).position.x)
	await _pause(1.3)


# Where somebody stands, counted as if we were on the left (Cfg.BATTLE_FOE_X), also in a mirrored battle.
func _spot(f) -> float:
	var x: float = f.home.x - (ART.x - VIEW.x) / 2.0
	return VIEW.x - x if turned else x


# Somebody comes running in the middle of the fight, to the first place that is free.
func _join(u: Dictionary) -> void:
	var xs: Array = Cfg.BATTLE_FOE_X_HUGE if rules.units.any(func(x): return x.foe and Skills.FOES[x.id].file in Cfg.HUGE) else scene.get("theirs", Cfg.BATTLE_FOE_X)
	var there: Array = rules.living(true).filter(func(x): return node_of(x) != null)
	var side := (ART.x - VIEW.x) / 2.0
	var back: bool = u.row == "back"
	var free: Array = []                # free spots, the right row first
	for i in ([2, 3, 1, 0] if back else [0, 1, 2, 3]):
		var x: float = xs[i] + (Cfg.BATTLE_ROW_GAP if back and i == 2 else 0.0)
		if not there.any(func(t): return absf(_spot(node_of(t)) - x) < 25.0):
			free.append(x)
	# never in front of the front row, never behind the back row
	var right: Array = free.filter(func(x): return there.all(func(t): return t.row == u.row or (_spot(node_of(t)) < x) == back))
	var at: float = right[0] if not right.is_empty() else 0.0
	if right.is_empty():                # no room in that row: everybody moves up a little
		there.sort_custom(func(a, b): return _spot(node_of(a)) < _spot(node_of(b)))
		var all: Array = there + [u]
		var spots := foe_spots(all.map(func(t): return t.row == "back"), xs == Cfg.BATTLE_FOE_X_HUGE)
		at = spots[-1]
		for i in there.size():
			var n = node_of(there[i])
			n.home.x = (VIEW.x - spots[i] if turned else spots[i]) + side
			n.create_tween().tween_property(n, "position:x", n.home.x, 0.4)
	var f = _fighter(Cfg.BATTLE_FOE_DIR + Skills.looks([u.id], "")[0] + ".png", true, back, at, foes[0].get_parent(), foes[0].shadow.get_parent())
	if scene.has("rows") and at == xs[2]:      # the second of them: in the middle row
		_in_row(f, 1)
	foes.append(f)
	for k in rules.units.size():
		if is_same(rules.units[k], u):
			nodes[k] = f
	if scene.has("gate"):               # out of the gate, not out of the wood
		f.position = Vector2(scene.gate + side, f.home.y - 20.0)
		f.modulate.a = 0.0
		f.create_tween().tween_property(f, "modulate:a", 1.0, 0.35)
	else:
		f.position.x += -90.0 if turned else 90.0
	f.create_tween().tween_property(f, "position", f.home, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# Which effect shows this act, and on whom: [function of effects.gd, name, the units]. [] = nothing to see.
func _look_of(u: Dictionary, what: String, s: Dictionary, aim) -> Array:
	var them: Array = rules.living(not u.foe)
	var us: Array = rules.living(u.foe)
	if what == "defend":
		return []
	if what == "item":
		return ["move", "item", [aim]]
	if what == "skill":
		var at: Array = [aim] if aim != null else []
		match s.kind:
			"all":
				at = them
			"row":
				at = them.filter(func(x): return x.row == aim.row)
			"healall", "edgeall", "wardall", "calm":
				at = us
			"guard":
				at = []
		return ["play", s.name, at]
	if u.plan != "":
		return ["move", u.plan, rules.move_at(u, _guarded(u, aim))]
	if rules.drums(u):
		return ["move", "drums", us.filter(func(x): return not is_same(x, u))]
	if rules.winds_up(u):
		return ["move", "rears_violet" if u.id == "mother" else "rears", []]
	if u.raised:
		return ["move", "mother_heavy" if u.id == "mother" else "cleaver_heavy", [_guarded(u, aim)]]
	if rules.murmurs(u):
		return ["move", "weeps" if u.id == "weeper" else "murmurs", them]
	if not rules.borrowed(u).is_empty():
		return ["move", "borrowed", [_guarded(u, aim)]]
	return ["attack", u.id if u.foe else u.cls, [_guarded(u, aim)]]


# A guard may be about to take the blow: walk up to them instead.
func _guarded(u: Dictionary, aim) -> Dictionary:
	return aim if aim == null or aim.foe == u.foe else rules.shielded(aim)


func _result(by: Dictionary, r: Dictionary) -> void:
	var f = node_of(r.on)
	if r.get("miss", false):
		_number(r.on, "miss", UI.DIM)
	elif r.has("dmg"):
		f.struck(red)
		if r.get("iron", false):            # a few sparks fly off his armour
			effects.sparks(f)
		if r.get("counter", false):
			_number(by, "Counter", UI.GOLD, -14.0) if not is_same(by, r.on) else null
		_number(r.on, ("%d!" if r.crit else "%d") % r.dmg, HIT_COL if r.on.foe else HURT_COL)
		if _learned():                      # every ailment this blow has caused
			var signs: Array = [] if not Ailments.RISES.has(r.get("word", "")) else [Ailments.RISES[r.word]]
			signs += (["stun"] if r.get("stun", false) else []) + (["poison"] if r.get("poison", false) else [])
			for i in signs.size():
				_sign(r.on, signs[i])
			if r.has("word") and not Ailments.RISES.has(r.word):
				_number(r.on, r.word, HURT_COL if r.word.ends_with("wound") else UI.GOLD, -14.0)
			if r.get("stun", false):
				effects.daze(f)
		elif r.has("word"):
			_number(r.on, r.word, HURT_COL if r.word.ends_with("wound") or r.word in ["bleeding", "burning", "bad dream"] else UI.GOLD, -14.0)
		elif r.get("stun", false):
			_number(r.on, "stunned", UI.DIM, -14.0)
			effects.daze(f)
		elif r.get("poison", false):
			_number(r.on, "poisoned", HEAL_COL, -14.0)
	elif r.has("heal"):
		_number(r.on, "+%d" % r.heal, HEAL_COL)
		if f.fallen and r.on.hp > 0:
			f.rise()
	elif r.has("pool"):
		_number(r.on, "+%d %s" % [r.pool, r.on.pool_name], _pool_col(r.on).lightened(0.35))
	elif r.has("ward"):
		_number(r.on, "hardened", WARD_COL, -14.0)      # above the number, if it mends too
	elif r.has("word"):
		_number(r.on, r.word, DREAM_COL if r.get("bad", false) else UI.GOLD)


# Somebody lost their nerve: they turn round and run, out of the picture. They are not in the rules any more.
func _ran_off(u: Dictionary, f, s: Dictionary) -> void:
	for k in [["poison", "poison"], ["cut", "cut"], ["burn", "burn"]]:      # (what bit them first is already counted)
		if s.get(k[0], 0) > 0:
			f.struck(0.4)
	headline = "%s can't bear it any more and runs away!" % u.name
	hud.queue_redraw()
	Sound.play("heart", f.position.x)
	f.face(true)
	var tw: Tween = f.create_tween().set_parallel()
	tw.tween_property(f, "position:x", -80.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(f, "modulate:a", 0.0, 0.3).set_delay(0.8)
	if f.shadow != null:
		tw.tween_property(f.shadow, "modulate:a", 0.0, 0.3).set_delay(0.5)
	await _pause(1.6)


# A small sign over whoever has just become Shaken, or is Breaking.
func _show_nerves() -> void:
	for u in rules.living(false):
		var k: int = rules.stress_stage(u)
		if k > int(u.get("felt", 0)) and _learned() and node_of(u) != null:
			_sign(u, ["", "shaken", "breaking"][k])
		u["felt"] = k


func _down(u: Dictionary) -> void:
	var f = node_of(u)
	Sound.fall(f.position.x, f.height > 130.0, f.file)
	if f.height > 130.0:                        # the ground feels it
		get_tree().create_timer(Sound.FALLING, false).timeout.connect(func(): shake = maxf(shake, 5.0))
	if not u.foe:
		Sound.hush(-16.0, 1.2)
	if u.foe and Skills.FOES[u.id].get("kneels", false):
		f.kneel()
	else:
		f.fall()
	if not u.foe and not rules.doomed:
		_number(u, "Bleeding" if rules.bleeds(u) else ("Dead" if rules._leads(u) and not duel else "Downed"), HURT_COL, -14.0)


# Knocked down is not dead: once it is quiet, the others get them back on their feet. Between two
# waves of the same fight it is not quiet (more): they stay down, and only medicine lifts them.
var more := false
func _help_up() -> void:
	var lost: Array = rules.dead().map(func(u): return u.name)
	if not lost.is_empty():
		headline = "%s %s dead. The others will carry them to the cathedral." % [lost[0] if lost.size() == 1 else ", ".join(lost.slice(0, -1)) + " and " + lost[-1], "is" if lost.size() == 1 else "are"]
		await _pause(2.2)
	var down: Array = rules.units.filter(func(u): return not u.foe and u.hp <= 0 and not u.dead)
	if down.is_empty():
		return
	var who: Array = down.map(func(u): return u.name)
	if more:
		headline = "%s can't get up. The next wave is coming!" % (who[0] if who.size() == 1 else ", ".join(who.slice(0, -1)) + " and " + who[-1])
		await _pause(1.8)
		return
	headline = "%s %s hurt. The others help them up." % [who[0] if who.size() == 1 else ", ".join(who.slice(0, -1)) + " and " + who[-1], "is" if who.size() == 1 else "are"]
	rules.helped = down
	for u in down:
		u.hp = 1
		node_of(u).rise()
	await _pause(1.6)


# Retreat. It can always be tried. The wounded and the dead are carried.
var duel := false                   # a sparring match: whoever falls is only beaten

func _run_away() -> bool:
	headline = "Everyone, run!"
	Sound.play("guard")
	await _pause(0.9)
	if not rules.run():
		headline = "They cut off the way. We can't get out!"
		await _pause(1.5)
		return false
	state = "over"
	headline = "We got away, but they struck at our backs."
	for e in rules.parting_blow():
		if e[1] > 0:
			_number(e[0], str(e[1]), HURT_COL)
			node_of(e[0]).struck(0.6)
	Sound.landed(200.0)
	await _pause(0.7)
	for u in rules.units:
		var f = node_of(u)
		if u.foe or f == null:
			continue
		if u.hp <= 0 and not u.dead:
			f.rise()
		f.face(not turned)
		create_tween().tween_property(f, "position:x", f.position.x + (420.0 if turned else -420.0), 1.5)
	await _pause(1.4)
	return true


# What the fight has taught: a bar for everybody in the strip below, and it fills up.
var taught := Callable()            # who learns how much (main.gd)
var learnt := {}                    # who -> experience
var learnt_t := 0.0                 # how much of it is in the bar already, 0 to 1

func _show_taught() -> void:
	learnt = taught.call() if taught.is_valid() else {}
	if learnt.values().all(func(n): return n == 0):
		learnt = {}
		return
	var t := create_tween()
	t.tween_method(func(v: float):
		learnt_t = v
		hud.queue_redraw(), 0.0, 1.0, 0.9).set_delay(0.25)
	await _pause(1.7)


# The bar of experience of one of us, in the place of the numbers and ailments: the fight is over.
func _draw_learnt(u: Dictionary, p: Vector2, wide: float) -> void:
	var got: int = learnt[u.who]
	var now: Array = Growth.after(u.who, int(round(got * learnt_t)))
	var up: bool = now[0] > u.who.level
	if up:
		UI.draw_arrow_up(hud, p + Vector2(4, 42), UI.GOLD)
	UI.draw_text(hud, "Level %d" % now[0], p + Vector2(12 if up else 0, 50), 8, UI.GOLD if up else UI.PARCHMENT)
	UI.draw_text(hud, "+%d XP" % got if got > 0 else "highest level", p + Vector2(0, 50), 8, UI.GOLD, wide, 2)
	UI.draw_bar(hud, p + Vector2(0, 55), Vector2(wide, 4), Growth.share(now[0], now[1]), UI.XP_COL)


# A new level shows at once, over the heads of those who reached it.
var rising := Callable()            # who they are (main.gd knows what this fight teaches)
var risen := {}                     # who -> the new level, for the strip below
var shown: Array = []               # their names, once it was shown

func _show_risen() -> void:
	risen = rising.call() if rising.is_valid() else {}
	var them: Array = rules.living(false).filter(func(u): return u.who != null and risen.has(u.who))
	shown = them.map(func(u): return u.name)
	if them.is_empty():
		return
	Sound.play("holy_dawn")
	for u in them:
		RiseS.on(node_of(u))
	hud.queue_redraw()
	await _pause(RiseS.LONG)


# Is everything about ailments explained? Then a sign says enough.
func _learned() -> bool:
	return teach == null or teach.knows("cure")


# A word, a number or the sign of an ailment that rises off someone.
func _number(u: Dictionary, text: String, col: Color, lift := 0.0) -> void:
	if _learned() and Ailments.RISES.has(text):
		_sign(u, Ailments.RISES[text])
		return
	text = UI.cap(text)
	var l := UI.label(text, 11 if text.is_valid_int() or text.ends_with("!") else 9, col)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.04))
	l.add_theme_constant_override("outline_size", 4)
	l.size = Vector2(120, 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var wide := l.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
	if lift == 0.0:
		_beside = [u, (18.0 + wide) if is_same(_held, u) else wide / 2.0, Time.get_ticks_msec()]
		_group = [] if is_same(_held, u) else [l]
	if is_same(_held, u):                # beside the bottle, not over it
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_rise(l, u, lift, 18.0 + l.size.x / 2.0)
		return
	_rise(l, u, lift)


# What came out of the pack pops up right over the head of whoever gets it; what it does rises beside it (_number).
var _held := {}                      # who has something over their head just now

func _show_item(u: Dictionary, id: String) -> void:
	var t := TextureRect.new()
	t.texture = UI.icon(Skills.ITEMS[id].icon)
	t.size = t.texture.get_size()
	t.pivot_offset = t.size / 2.0
	t.position = (_top(node_of(u)) + Vector2(-t.size.x / 2.0, -34)).round()
	t.scale = Vector2.ZERO
	stage.add_child(t)
	_held = u
	var tw := create_tween()
	tw.tween_property(t, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.7)
	tw.tween_property(t, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func():
		_held = {}
		t.queue_free())


# The sign of an ailment rises right beside the number that came with it; a second one beside the first.
const SIGN_STEP := 15.0
var _group := []                     # the number and the signs that rise together: each new sign moves them half a step to the left
const SIGN_WAIT := 800               # ms: so long the small one on the bar stays away
var _risen := {}                     # node and sign -> when it rose
var _beside := [{}, 0.0, 0]          # whose number rose last, where it ends (from their middle), and when

func _sign(u: Dictionary, id: String) -> void:
	var t := TextureRect.new()
	t.texture = UI.icon("ail_" + id, false)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.size = Vector2(14, 14)
	_risen[[node_of(u), id]] = Time.get_ticks_msec()
	var along := is_same(_beside[0], u) and Time.get_ticks_msec() - int(_beside[2]) < 100      # without a number: over the head
	if not along:
		_beside = [u, -SIGN_STEP / 2.0, Time.get_ticks_msec()]
		_group = []
	var beside_bottle := along and _group.is_empty()
	var half := 0.0 if beside_bottle else SIGN_STEP / 2.0
	for l in _group:
		if is_instance_valid(l):
			l.set_meta("aside", float(l.get_meta("aside")) - half)
	_rise(t, u, 3.0, float(_beside[1]) + SIGN_STEP / 2.0 + 1.0 - half if along else 0.0)
	_beside[1] = float(_beside[1]) + SIGN_STEP - half
	if not beside_bottle:
		_group.append(t)


# What rises stays right over its owner, also when a blow pushes them back.
var _rising: Array = []

func _keep_over() -> void:
	_rising = _rising.filter(func(l): return is_instance_valid(l) and is_instance_valid(l.get_meta("over")))
	for l in _rising:
		l.position.x = roundf(_top(l.get_meta("over")).x + float(l.get_meta("aside")) - l.size.x / 2.0)


func _rise(l: Control, u: Dictionary, lift: float, aside := 0.0) -> void:
	l.position = (_top(node_of(u)) + Vector2(aside - l.size.x / 2.0, -24 + lift)).round()
	l.set_meta("over", node_of(u))
	l.set_meta("aside", aside)
	_rising.append(l)
	stage.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 14.0, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.6)
	tw.tween_callback(l.queue_free)


######################################### Asking #############################################

# The very first lesson: how turns work, before anybody has acted. first = who will, a demon perhaps.
func _explain_turns(first: Dictionary) -> void:
	actor = first
	headline = ""
	teach.next([])
	cards.visible = false
	state = "read"
	hud.queue_redraw()
	await _read_on
	teach.done()
	state = "wait"
	actor = {}


signal _answered(what: Array)

func _ask() -> Array:
	command = ""
	headline = ""
	if teach == null:
		_menu(0)
		return await _answered
	patient = {}
	var good: Array = rules.living(false).filter(func(x): return x.guard or x.edge_t > 0 or x.ward_t > 0)
	if may_ail and not teach.knows("cure"):      # the lesson about ailments begins when one of us bleeds
		for u in rules.living(false).filter(func(x): return x.cut_t > 0):
			patient = u
		rules.opens = patient.is_empty()         # the wound closed while its owner was stunned: the next sharp blow opens another
	teach.touring = false                # (if it stopped by itself, there is nothing to cure)
	if not patient.is_empty():
		teach.wounded()
	elif teach.praise():
		patient = actor if good.is_empty() else good[0]
		_next_lesson()
	elif not teach.pool(str(actor.pool_name)) and not _new_ailment():
		_next_lesson()
	while teach.reading():
		_menu(0)
		cards.pick = 4 if teach.now.id == "retreat" else -1      # this one speaks of a card
		state = "read"
		await _read_on
		var more_now: bool = teach.now.get("on", false)
		teach.done()
		if more_now and not (rules.skills(actor).any(_is_buff) and not teach.knows("buff") and teach.pool(str(actor.pool_name))):      # (what a buff costs comes right before it)
			_next_lesson()
	_menu(maxi(0, COMMANDS.find(teach.now.get("must", ""))))
	var what: Array = await _answered
	if what[0] == "retreat":             # that is no lesson learned
		teach.now = {}
	teach.done()
	if what[0] == "skill":
		teach.used(rules.skill(actor).name)
	return what


var may_ail := false                # this fight teaches the ailments (main.gd)
var patient := {}                   # who is bleeding in that lesson

func _next_lesson() -> void:
	teach.next(_closed() + (["pack"] if may_ail and not teach.touring and not teach.knows("cure") else []), rules.skills(actor).any(_is_buff) and actor.mute_t == 0)


# A buff that can be used now.
func _is_buff(s: Dictionary) -> bool:
	return s.kind in teach.BUFFS and rules.ready(actor, s)


func _curing() -> bool:
	return teach != null and teach.now.get("id", "") == "cure"


# Has everybody of ours got this buff (Rally, Morning ward ...), and as much of it?
func _all_have(u: Dictionary, id: String) -> bool:
	var a: Dictionary = Ailments.LIST[id]
	var us: Array = rules.living(false)
	return not u.foe and a.get("good", false) and us.size() > 1 and us.all(func(x): return x[a.key] > 0 and (id != "ward" or x.ward == u.ward))


# The first time anybody is poisoned, stunned and so on, it is explained: our own people first.
func _new_ailment() -> bool:
	for u in rules.living(false) + rules.living(true):
		for id in Ailments.of(u):
			if teach.ail(id, Ailments.named(u, id), Ailments.tell(u, id, true, _all_have(u, id))):
				return true
	return false


# What this one cannot do now, so it is no time to teach it.
func _closed() -> Array:
	return (["skills"] if rules.skills(actor).all(func(s): return actor.pool < rules.cost(actor, s)) else []) + (["pack"] if _left(Skills.ITEMS.keys()) == 0 else [])


signal _read_on
const COMMANDS := ["attack", "skills", "pack", "defend", "retreat"]
const NOTE_W := 400.0

# The words of the lesson: [title, lines], or [].
func _note() -> Array:
	if actor.is_empty() or (actor.foe and state != "read"):
		return []
	var w: Array = [] if teach == null else teach.words(state, "The " + actor.name.to_lower() if actor.foe else _short(actor.name), str(actor.pool_name))
	if state == "skills" and cards.pick < rules.skills(actor).size():      # the one that is lit: what it does, and for whoever is new to it, when it is good
		var s: Dictionary = rules.skills(actor)[cards.pick]
		w = [s.name, "%s %s" % [Tells.facts(actor, s), "" if teach == null else teach.tip(s.name)]]
	return [] if w.is_empty() else [w[0], UI.wrap(w[1], 10, NOTE_W - 24.0) + (teach.KINDS.map(func(k): return k[1]) if _listing() else [])]


# Does the lesson have a list with pictures under its words?
func _listing() -> bool:
	return teach != null and state == "read" and teach.now.has("rows")


# Is there a lesson in the box? (Else it only says what the skill does.)
func _teaching() -> bool:
	return teach != null and not _note().is_empty() and (state != "skills" or (cards.pick < rules.skills(actor).size() and teach.tip(rules.skills(actor)[cards.pick].name) != ""))


func _note_rect(lines: int) -> Rect2:
	return Rect2(320 - NOTE_W / 2.0, 44, NOTE_W, 40 + lines * 13)


func _skip_rect(lines: int) -> Rect2:
	var r := _note_rect(lines)
	return Rect2(r.end.x - 120, r.end.y - 17, 118, 16)


func _skip_lessons() -> void:
	teach.skip()
	needs.modulate.a = 1.0
	if state == "read":
		_read_on.emit()
	elif state == "menu":
		_menu(cards.pick)


func _draw_note() -> void:
	var n := _note()
	if n.is_empty():
		return
	var r := _note_rect(n[1].size())
	UI.draw_panel(hud, r, UI.GOLD, Color(0.09, 0.07, 0.06, 0.97))
	UI.draw_text(hud, n[0], r.position + Vector2(12, 16), 12, UI.GOLD)
	for i in n[1].size():
		var k: int = i - (n[1].size() - teach.KINDS.size()) if _listing() else -1
		if k >= 0:
			hud.draw_texture_rect(UI.icon(teach.KINDS[k][0]), Rect2(r.position + Vector2(14, 21 + i * 13), Vector2(12, 12)), false)
		UI.draw_text(hud, n[1][i], r.position + Vector2(32 if k >= 0 else 12, 31 + i * 13), 10, UI.PARCHMENT)
	if state == "read" and teach.now.has("picture"):
		_picture(hud, teach.now.picture, r.position + Vector2(NOTE_W - 26, 8))
	if state == "read":
		UI.draw_go_on(hud, Vector2(r.position.x + 12, r.end.y - 5))
	if _teaching():
		UI.draw_text(hud, "Skip the lessons", Vector2(r.position.x, r.end.y - 5), 8, UI.DIM, NOTE_W - 10, 2)


# The sign a lesson speaks of; some buffs have none of their own, so they borrow a picture.
const BESIDE := ["guard", "rest"]    # these signs stand beside the health bar, not over it
const BORROWED := {"guard": "stance_bait", "rest": "stance_rest", "regrow": "heart", "calm": "sun"}
func _picture(on: CanvasItem, id: String, at: Vector2) -> void:
	if BORROWED.has(id):
		on.draw_texture_rect(UI.icon(BORROWED[id]), Rect2(at.round(), Vector2.ONE * 14.0), false)
	else:
		Ailments.draw(on, id, at, true)


# The four commands, and the way out.
func _menu(at: int) -> void:
	state = "menu"
	var bag := _left(Skills.ITEMS.keys())
	cures = false
	var list: Array = [
		{"icon": UI.icon(Skills.ATTACK_ICON.get(actor.cls, "sword")), "title": "Attack", "sub": "free", "rows": Tells.card(actor, {})},
		{"icon": UI.icon("book"), "title": "Skills", "text": "Every hit on your party fills a bead." if actor.cls == "beadkeeper" else "Special moves."},
		{"icon": UI.icon("satchel"), "title": "Pack", "sub": "%d left" % bag, "text": "Medicine, cures, food, water.", "ok": bag > 0},
		{"icon": UI.icon("shield"), "title": "Defend", "sub": "rests", "rows": ["%d%% less damage" % roundi((1.0 - (Rules.DEFEND_SHIELD if actor.shield else Rules.DEFEND)) * 100.0), "+%d %s" % [Tells.rest(actor), actor.pool_name]]},
		{"icon": UI.icon("g_feather"), "title": "Retreat", "sub": "%d%%" % roundi(rules.run_chance() * 100.0), "text": "Leave this fight."},
	]
	if teach != null:                   # what was not explained yet stays dark
		for i in list.size():
			if not teach.open(COMMANDS[i]):
				list[i].ok = false
				list[i]["shade"] = true
				if not teach.lit(COMMANDS[i]):
					list[i].merge({"sub": "later", "veil": true}, true)
	_deal(list, at)


# Asked once more: nobody should run by accident.
func _sure() -> void:
	state = "retreat"
	_deal([{"icon": UI.icon("g_feather"), "title": "Run", "sub": "%d%% to get away" % roundi(rules.run_chance() * 100.0), "text": "They strike as we run. We drop things and lose calm."}, _back_card()], 0)


func _skills(at: int) -> void:
	state = "skills"
	var list: Array = []
	for s in rules.skills(actor):
		var c: int = rules.cost(actor, s)
		list.append({"icon": UI.icon(s.icon), "title": s.name, "sub": "%d %s" % [c, actor.pool_name] + (", %d bead%s" % [s.beads, "" if int(s.beads) == 1 else "s"] if s.has("beads") else ""), "sub_col": _pool_col(actor).lightened(0.35), "rows": Tells.card(actor, s), "ok": rules.ready(actor, s)})
		list[-1]["new"] = teach != null and teach.tip(s.name) != ""
		if teach != null and teach.now.get("id", "") == "buff" and not _is_buff(s):      # first a buff
			list[-1].merge({"ok": false, "shade": true}, true)
		elif teach != null and teach.now.get("id", "") == "buff":      # and all of those can be taken
			list[-1]["new"] = false
	if teach != null and teach.now.get("id", "") == "buff" and not list[at].ok:
		at = rules.skills(actor).find_custom(_is_buff)
	_deal(list + [_back_card()], at)


func _items(at: int) -> void:
	state = "items"
	if teach != null and not _curing():
		teach.tried = true              # looked inside: now they may do as they like
	var list: Array = []
	for k in _packed():
		if k == "cures":
			list.append({"icon": UI.icon("leaf"), "title": "Cures", "sub": "%d left" % _left(Cfg.CURES), "text": "One for each ailment."})
			continue
		list.append({"icon": UI.icon(Skills.ITEMS[k].icon), "title": Skills.ITEMS[k].name, "sub": "%d left" % int(rules.party.supplies[k]), "text": Skills.ITEMS[k].text})
	if _curing():                       # only what stops the bleeding
		at = -1
		for i in list.size():
			if not _packed()[i] in teach.HELPS or (_packed()[i] == "cures" and _left(["bandages"]) == 0):
				list[i].merge({"ok": false, "shade": true}, true)
			elif at < 0 or _packed()[i] == "cures":
				at = i
	_deal(list + [_back_card()], at)


# What is really in the pack: things we have run out of get no card.
func _packed() -> Array:
	return (Cfg.CURES if cures else ["medicine", "cures", "rations", "water"]).filter(func(k): return _left(Cfg.CURES if k == "cures" else [k]) > 0)


func _left(kinds: Array) -> int:
	return kinds.reduce(func(n, k): return n + int(rules.party.supplies[k]), 0)


func _back_card() -> Dictionary:
	return {"icon": null, "title": "Back", "text": ""}


# One card per person who can be aimed at.
func _aim(what: String) -> void:
	command = what
	choices = rules.targets(actor, what)
	if what == "item" and _curing():
		choices = choices.filter(func(x): return x.cut_t > 0)
	if choices.is_empty():
		_answer(null)
		return
	came_from = state
	state = "target"
	choices.sort_custom(func(a, b): return node_of(a).home.x < node_of(b).home.x)
	var at := choices.size() - 1 if turned else 0      # the nearest of them
	var list: Array = []
	var room: float = cards.wide(choices.size())
	var s: Dictionary = rules.skill(actor) if what == "skill" else {}
	for i in choices.size():
		var x: Dictionary = choices[i]
		var c := {"icon": UI.portrait(node_of(x).file), "title": _short(x.name), "part": float(x.hp) / x.max_hp, "sub": "%d / %d" % [x.hp, x.max_hp]}
		if x.foe:
			var p: Dictionary = rules.preview(actor, x, s)
			c["chance"] = ("Hit %d%%" if room >= 108.0 else "%d%%") % p.hit      # many to aim at, narrow cards: fewer words
			c["text"] = "%s   %d damage" % [c.chance, p.dmg]
			var body: String = Skills.BODY[rules.body(x)].name
			for t in [c.sub + "   " + body, "%d/%d  %s" % [x.hp, x.max_hp, body], body]:
				c["sub"] = t
				if UI.text_w(t, 8) <= room - 44.0:
					break
			if p.suits != 1.0:
				c["mark"] = "strong" if p.suits > 1.0 else "weak"
		else:
			c["text"] = Cfg.STRESS_STAGES[rules.stress_stage(x)] if x.hp > 0 else ("Bleeding" if rules.bleeds(x) else "Downed")
			var gift: int = Tells.heals(actor, s) if what == "skill" else int(Skills.ITEMS[actor.item].get("heal", 0))
			if gift > 0 and x.hp > 0:
				c["text"] = "+%d health" % mini(gift, x.max_hp - x.hp)
			var cure: bool = what == "item" and actor.item in Cfg.CURES
			if cure and _marks_of(x, false) != "":      # a wound has no sign of its own
				c["text"] = _marks_of(x, false)
			if _needs(x) > _needs(choices[at]) if cure else float(x.hp) / x.max_hp < float(choices[at].hp) / choices[at].max_hp:      # start on whoever is hurt worst
				at = i
		list.append(c)
	if teach != null and choices[0].foe:        # what the cards show for the first time is explained now
		if list.any(func(c): return c.has("mark")):
			teach.marks()
		teach.hit()
		for c in list:
			c["gold"] = teach.now.get("id", "") == "hit" 
			c["mark_gold"] = teach.marking()
	_deal(list, at)


# How many of the things this cure ends does somebody have?
func _needs(x: Dictionary) -> int:
	return Skills.ITEMS[actor.item].ends.filter(func(e): return x.stun if e == "stun" else x[e + "_t"] > 0).size()


func _deal(list: Array, at: int) -> void:
	cards.show_cards(list, at)
	cards.visible = true


# A tap or a number: a skill that is still explained is lit first, so there is time to read; the next one uses it.
func _look_first(i: int) -> void:
	if state == "skills" and teach != null and i != cards.pick and i < rules.skills(actor).size():
		var s: Dictionary = rules.skills(actor)[i]
		if teach.tip(s.name) != "":
			cards.pick = i
			return
	_choose(i)


func _choose(i: int) -> void:
	if teach != null and state == "menu" and i < cards.list.size() and not cards.list[i].get("ok", true):
		return                          # a dark card: the light stays where it is
	if i < 0 or i >= cards.list.size():
		return
	cards.pick = i
	if not cards.list[i].get("ok", true):
		return
	Sound.ui("ui_pick")
	match state:
		"menu":
			match i:
				0:
					_aim("attack")
				1:
					_skills(0)
				2:
					_items(0)
				3:
					command = "defend"
					_answer(null)
				4:
					_sure()
		"retreat":
			if i == 1:
				_back()
			else:
				command = "retreat"
				_answer(null)
		"skills":
			if i == cards.list.size() - 1:
				_back()
			else:
				actor.use = i
				_aim("skill")
		"items":
			if i == cards.list.size() - 1:
				_back()
			else:
				if _packed()[i] == "cures":
					cures = true
					_items(0)
					return
				actor.item = _packed()[i]
				_aim("item")
		"target":
			_answer(choices[i])


func _answer(target) -> void:
	state = "wait"
	cards.visible = false
	_answered.emit([command, target])


func _enter_tree() -> void:
	Settings.battle(true)


func _exit_tree() -> void:
	Settings.battle(false)
	Sound.fight(self, false)
	Sound.done()


func _back() -> void:
	match state:
		"target":
			match came_from:
				"skills":
					_skills(actor.use)
				"items":
					_items(_packed().find(actor.item))
				_:
					_menu(0)
		"retreat":
			_menu(4)
		"skills":
			_menu(1)
		"items":
			if cures:
				cures = false
				_items(_packed().find("cures"))
			else:
				_menu(2)


func _short(n: String) -> String:
	return n.trim_prefix("Brother ").trim_prefix("Horned ").trim_prefix("War ").trim_prefix("Black ").trim_prefix("Captain ").trim_prefix("The ").capitalize()


func _pool_col(u: Dictionary) -> Color:
	return UI.pool_col(u.pool_name)


######################################### Drawing ############################################

# Is this a demon that the blow we are aiming cannot reach?
func _out_of_reach(u: Dictionary) -> bool:
	return state == "target" and u.foe and u.hp > 0 and choices.any(func(x): return x.foe) and not choices.any(func(x): return is_same(x, u))


# For its card: why whoever is on turn cannot strike it. "" = they can.
func _why_not(u: Dictionary) -> String:
	if actor.is_empty() or actor.foe or not u.foe or rules.targets(actor, "attack").any(func(x): return is_same(x, u)):
		return ""
	return "%s can't reach the back row while a demon stands in front." % actor.name


func _process(dt: float) -> void:
	super(dt)
	if _over == null:
		return
	_keep_over()
	_over.queue_redraw()
	var shown := _to_look_at()
	for i in rules.units.size():
		if nodes.get(i) != null:
			nodes[i].outline(not shown.is_empty() and is_same(rules.units[i], shown))
	_linger -= dt
	_called_t -= dt
	if _called_t <= 0.0:
		called = {}
	hud.position = stage.position + Vector2(0, lift)
	# While the player thinks, ten looks a second are enough, unless something was chosen.
	_looked -= dt
	var chosen := [state, cards.pick, cards.visible, looking.is_empty(), stage.position]
	if state != "wait" and _looked > 0.0 and chosen == _chosen:
		return
	_looked = 0.1
	_chosen = chosen
	for i in rules.units.size():        # the lantern stays on whoever it was turned on
		var f = nodes.get(i)
		var on: bool = rules.units[i].hp > 0 and rules.units[i].shown_t > 0
		if f != null and on != f.has_meta("shown"):
			if on:
				f.set_meta("shown", true)
			else:
				f.remove_meta("shown")
			f.create_tween().tween_property(f, "modulate", Color(1.26, 1.13, 0.86) if on else Color.WHITE, 0.4)
		var far: bool = _out_of_reach(rules.units[i])      # while one aims: whoever is behind the others goes dark
		if f != null and far != f.has_meta("far"):
			if far:
				f.set_meta("far", true)
			else:
				f.remove_meta("far")
			f.dim(far)
	if _linger <= 0.0:                  # whoever burns or bleeds shows it all the time
		_linger = 0.3
		for i in rules.units.size():
			var u: Dictionary = rules.units[i]
			if nodes.get(i) != null and (u.burn_t > 0 or u.cut_t > 0 or u.poison_t > 0 or nodes[i].has_meta("sick") or nodes[i].has_meta("alight") or nodes[i].has_meta("cut")):
				effects.linger(nodes[i], 1.0 if u.hp > 0 and u.burn_t > 0 else 0.0, u.hp > 0 and u.cut_t > 0, u.hp > 0 and u.poison_t > 0)
	if not looking.is_empty() and (looking.hp <= 0 or not cards.visible):
		looking = {}
	var now := [looking.get("name", ""), rules.units.find_custom(func(u): return is_same(u, looking)), _note(), side_now(), headline, called, cards.visible, state, cards.pick, rules.round_no, rules.order.size(), "" if actor.is_empty() else actor.name,
		rules.units.map(func(u): return [u.hp, u.pool, u.mind, u.poison_t, u.weak_t, u.edge_t, u.ward_t, u.bare_t, u.cut_t, u.burn_t, u.dream_t, u.mute_t, u.shown_t, u.hunted_t, u.again, u.regrow_t, u.soak, u.stun, u.wounds.size()])].hash()
	if now != _drawn:                   # the panel is drawn again only when something on it changed
		_drawn = now
		hud.queue_redraw()
	var worst := 0.0
	for u in rules.living(false):
		worst = maxf(worst, 1.0 - float(u.mind) / u.max_mind)
	needs.stress = worst


func side_now() -> float:
	return hud.position.x


# The panel, whose turn it is, the party, the turn order.
func _draw_hud() -> void:
	var side := hud.position.x
	UI.shade(hud, Rect2(-side, 0, VIEW.x + side * 2.0, 40), 0.75, 0.0)
	hud.draw_rect(Rect2(-side, -100, VIEW.x + side * 2.0, 100), Color(UI.TRAY, 0.75))      # above it on a taller screen
	UI.draw_tray(hud, PANEL_Y, -side, VIEW.x + side)
	_draw_order()
	var words := headline if not cards.visible else ""
	if words != "":                     # what happens
		var w := UI.text_w(words, 9) + 20.0
		hud.draw_rect(Rect2(320 - w / 2.0, PANEL_Y - 17, w, 14), Color(0.03, 0.025, 0.025, 0.55))
		UI.draw_text(hud, words, Vector2(0, PANEL_Y - 6), 9, UI.PARCHMENT, 640, 1)
	if not called.is_empty():
		var w := maxf(UI.text_w(called.name, 12), UI.text_w(called.who, 8)) + 30.0
		UI.draw_panel(hud, Rect2(320 - w / 2.0, 42, w, 29), HURT_COL.darkened(0.45) if called.foe else UI.GOLD.darkened(0.45))
		UI.draw_text(hud, called.who, Vector2(0, 52), 8, UI.DIM, 640, 1)
		UI.draw_text(hud, called.name, Vector2(0, 66), 12, HURT_COL.lightened(0.15) if called.foe else UI.GOLD, 640, 1)
	if cards.visible:
		_draw_actor(Vector2(10, PANEL_Y + 6))
		_draw_ailing()
		if looking.is_empty():
			_draw_note()
		else:
			EnemyCard.draw(hud, looking, node_of(looking).file, rules.body(looking), _why_not(looking))
	else:
		_draw_party()
		if state == "read":             # how turns work, before anybody acts
			_draw_note()


# Only until the lesson about ailments is over: what is wrong with whoever acts, or with the one who is aimed at, and what
# helps, a line each above the cards. After that the signs on the health bar have to do.
func _draw_ailing() -> void:
	if _learned() or not state in ["menu", "target"]:
		return
	var u: Dictionary = choices[mini(cards.pick, choices.size() - 1)] if state == "target" else actor
	var list: Array = (Ailments.of(u) if state == "target" else Ailments.bad(u)).slice(0, 2)
	for i in list.size():
		var words := Ailments.tell(u, list[i], teach.lit("pack"), _all_have(u, list[i]))
		var w := UI.text_w(words, 8) + 22.0
		var y := PANEL_Y - 13.0 * (list.size() - i)
		hud.draw_rect(Rect2(320 - w / 2.0, y - 1, w, 12), Color(0.05, 0.04, 0.04, 0.75))
		Ailments.draw(hud, list[i], Vector2(324 - w / 2.0, y + 1))
		UI.draw_text(hud, words, Vector2(336 - w / 2.0, y + 8), 8, UI.PARCHMENT)


func _draw_actor(p: Vector2) -> void:
	UI.draw_panel(hud, Rect2(p, Vector2(64, 64)), UI.EDGE, Color(0.17, 0.145, 0.135))
	var face := UI.portrait(node_of(actor).file)
	if face != null:
		hud.draw_texture_rect(face, Rect2(p, Vector2(64, 64)), false)
	_draw_beads(actor, p + Vector2(7, 53), 10.0, 3.0)
	var x := p + Vector2(71, 0)
	var sick: Array = Ailments.of(actor).slice(0, 3)      # beside the name, over the bars
	var tall := 10
	while tall > 6 and UI.text_w(_short(actor.name), tall) > 79.0 - Ailments.STEP * sick.size():
		tall -= 1
	UI.draw_text(hud, _short(actor.name), x + Vector2(0, 9), tall, UI.GOLD)
	for k in sick.size():
		Ailments.draw(hud, sick[k], x + Vector2(79 - Ailments.STEP * (sick.size() - k), 2))
	_meter(x + Vector2(0, 14), "Health", "%d/%d" % [actor.hp, actor.max_hp], float(actor.hp) / actor.max_hp, UI.HP_COL, true, _shown("health"), _gain("health") / maxf(1.0, actor.max_hp))
	_meter(x + Vector2(0, 31), actor.pool_name, "%d/%d" % [actor.pool, actor.max_pool], float(actor.pool) / maxi(1, actor.max_pool), _pool_col(actor), teach == null or teach.lit("pool_" + str(actor.pool_name)), _shown("pool_" + str(actor.pool_name)), _gain("pool") / maxf(1.0, actor.max_pool))
	_meter(x + Vector2(0, 48), "Stress", Cfg.STRESS_STAGES[rules.stress_stage(actor)], 1.0 - float(actor.mind) / actor.max_mind, UI.STRESS_COL, teach == null or teach.lit("stress"), _shown("stress"), -_gain("mind") / maxf(1.0, actor.max_mind))


# Is this bar being explained just now, or does the lit choice change it? Then it stands in a gold frame.
func _shown(id: String) -> bool:
	if state == "read":
		return teach.now.get("id", "") == id
	var bar: String = "pool" if id.begins_with("pool") else ("mind" if id == "stress" else id)
	return _gain(bar) != 0.0 or (bar == "pool" and state == "menu" and cards.pick == 1 and cards.list[1].get("ok", true))


# What the lit card would do to a bar of whoever acts: health, pool (Stamina, Mana ...) or mind (calm). Less than 0 = it costs.
func _gain(bar: String) -> float:
	if actor.is_empty() or actor.foe or cards.pick < 0 or cards.pick >= cards.list.size():
		return 0.0
	var gain := 0.0
	var s := {}
	match state:
		"menu":
			if cards.pick == 3 and bar == "pool" and cards.list[3].get("ok", true):
				gain = Tells.rest(actor)
		"skills":
			if cards.pick < rules.skills(actor).size():
				s = rules.skills(actor)[cards.pick]
		"target":
			if command == "skill":
				s = rules.skill(actor)
	if not s.is_empty():
		var mine: bool = _touched().any(func(x): return is_same(x, actor))
		if bar == "pool":
			return -float(rules.cost(actor, s))
		if mine and bar == "health":
			gain = Tells.heals(actor, s)
		elif mine and bar == "mind" and (s.kind == "calm" or s.has("calms")):
			gain = Tells.calms(actor, s)
	return minf(gain, {"health": actor.max_hp - actor.hp, "pool": actor.max_pool - actor.pool, "mind": actor.max_mind - actor.mind}[bar])


func _meter(p: Vector2, word: String, num: String, part: float, col: Color, lit := true, shown := false, change := 0.0) -> void:
	if shown:
		hud.draw_rect(Rect2(p + Vector2(-3, -2), Vector2(84, 18)), Color(UI.GOLD, 0.16))
		hud.draw_rect(Rect2(p + Vector2(-3, -2), Vector2(84, 18)), UI.GOLD, false, 1.0)
	UI.draw_text(hud, word, p + Vector2(0, 8), 8, UI.DIM if lit else UI.DIM.darkened(0.55))
	if lit:                             # (a bar that was not explained yet stays dark)
		UI.draw_text(hud, num, p + Vector2(0, 8), 8, UI.PARCHMENT, 78, 2)
	UI.draw_bar(hud, p + Vector2(0, 11), Vector2(78, 3), part, col if lit else col.darkened(0.75))
	if change != 0.0 and lit:           # the piece that would go (pale), or come (bright)
		var a := clampf(minf(part, part + change), 0.0, 1.0)
		var b := clampf(maxf(part, part + change), 0.0, 1.0)
		hud.draw_rect(Rect2(p + Vector2(78.0 * a, 11), Vector2(maxf(1.0, 78.0 * (b - a)), 3)), UI.PARCHMENT if change < 0.0 else col.lightened(0.45))


# The beadkeeper's string, along the foot of the picture: full beads are bright.
func _draw_beads(u: Dictionary, p: Vector2, step: float, half: float) -> void:
	if u.cls != "beadkeeper" or u.hp <= 0:
		return
	hud.draw_rect(Rect2(p + Vector2(-half, -1), Vector2(step * (rules.BEADS - 1) + half * 4.0, half * 2.0 + 2.0)), Color(0.05, 0.035, 0.03, 0.85))
	for i in rules.BEADS:
		var at := p + Vector2(step * i, 0)
		var on: bool = i < u.beads
		hud.draw_rect(Rect2(at, Vector2(half, half) * 2.0), Color("a8752c") if on else Color("35271f"))
		hud.draw_rect(Rect2(at, Vector2(half, half) * (1.5 if on else 1.0)), Color("ffd873") if on else Color("46352a"))


func _draw_party() -> void:
	var list: Array = rules.units.filter(func(u): return not u.foe)
	var w := 624.0 / maxi(list.size(), 3)
	for i in list.size():
		var u: Dictionary = list[i]
		var p := Vector2(10 + w * i, PANEL_Y + 8)
		var down: bool = u.hp <= 0
		var on: bool = not actor.is_empty() and is_same(u, actor)
		var up: bool = not down and risen.has(u.who)
		UI.draw_panel(hud, Rect2(p, Vector2(36, 36)), UI.GOLD if on or up else UI.EDGE, Color(0.17, 0.145, 0.135))
		var face := UI.portrait(node_of(u).file)
		if face != null:
			hud.draw_texture(face, p + Vector2(2, 2), Color(0.4, 0.36, 0.36) if down else Color.WHITE)
		_draw_beads(u, p + Vector2(4, 30), 6.0, 2.0)
		var size := 9
		while size > 6 and UI.text_w(_short(u.name), size) > w - 46.0:      # seven people: long names are written smaller
			size -= 1
		UI.draw_text(hud, _short(u.name), p + Vector2(42, 9), size, UI.DIM if down else (UI.GOLD if on else UI.PARCHMENT))
		var bw := minf(w - 52.0, 90.0)
		UI.draw_bar(hud, p + Vector2(42, 15), Vector2(bw, 5), float(u.hp) / u.max_hp, UI.HP_COL)
		UI.draw_bar(hud, p + Vector2(42, 24), Vector2(bw, 4), float(u.pool) / maxi(1, u.max_pool), _pool_col(u))
		UI.draw_bar(hud, p + Vector2(42, 32), Vector2(bw, 3), 1.0 - float(u.mind) / u.max_mind, UI.STRESS_COL)
		var note := ("Dead" if u.dead else ("Bleeding: %d" % u.bleed if rules.bleeds(u) else "Downed")) if down else "%d / %d" % [u.hp, u.max_hp]
		if not down and rules.stress_stage(u) > 0:
			note += "   " + Cfg.STRESS_STAGES[rules.stress_stage(u)]
		if not down and learnt.has(u.who):
			_draw_learnt(u, p, 42.0 + bw)
			continue
		if up:
			UI.draw_arrow_up(hud, p + Vector2(4, 42), UI.GOLD)
			UI.draw_text(hud, "Level %d" % risen[u.who], p + Vector2(12, 50), 9, UI.GOLD)
			continue
		UI.draw_text(hud, note, p + Vector2(0, 50), 8, UI.DIM)
		var sick: Array = Ailments.of(u).slice(0, maxi(1, int((w - 78.0) / Ailments.STEP)))
		for k in sick.size():
			Ailments.draw(hud, sick[k], p + Vector2(80 + k * Ailments.STEP, 43))
		var marks := _marks_of(u, false)
		if marks != "":
			UI.draw_text(hud, marks, p + Vector2(0, 61), 8, UI.GOLD)


# What is upon somebody, in words. ails = also what has a picture of its own (ailments.gd).
func _marks_of(u: Dictionary, ails := true) -> String:
	var w: Array = []
	for loc in u.wounds:
		w.append("%s wound" % Cfg.INJURY_NAMES[loc])
	if ails:
		w += Ailments.of(u).map(func(id): return Ailments.named(u, id))
	for e in [["soak", "Soaked"], ["regrow_t", "Growing back"]]:
		if u[e[0]] > 0:
			w.append(e[1])
	return ", ".join(w.slice(0, 2))


func _in_order() -> Array:
	var list := _this_round()
	var shown := _to_look_at()
	if not shown.is_empty() and not list.any(func(u): return is_same(u, shown)):      # it has acted in this round: its next turn, so the lesson can show it
		list = list.slice(0, STRIP - 1) + [shown]
	return list


func _this_round() -> Array:
	return (([] if actor.is_empty() else [actor]) + rules.order.filter(func(u): return u.hp > 0)).slice(0, STRIP)


func _face_rect(i: int, many: int) -> Rect2:
	return Rect2(634.0 - many * 28.0 + i * 28.0, 5, 25, 25)


# Faces from left to right: who acts now, then the rest of this round.
func _draw_order() -> void:
	var list := _in_order()
	var x := _face_rect(0, list.size()).position.x
	UI.draw_text(hud, ("Round %d of %d" % [rules.round_no, rules.hold]) if rules.hold > 0 else "Round %d" % rules.round_no, Vector2(x - 63, 20), 8, UI.DIM, 54, 2)
	if state == "read" and teach.now.get("id", "") == "welcome":      # this lesson is about these faces
		var all := Rect2(x - 4, 1, list.size() * 28.0 + 5, 33)
		hud.draw_rect(all, Color(UI.GOLD, 0.16))
		hud.draw_rect(all, UI.GOLD, false, 1.0)
	var touched := _touched()
	var shown := _to_look_at()
	var again_at := Vector2.ZERO
	for i in list.size():
		var u: Dictionary = list[i]
		var r := _face_rect(i, list.size())
		var now: bool = i == 0 and not actor.is_empty()
		UI.draw_panel(hud, r, UI.GOLD if now else (Color(0.36, 0.13, 0.11) if u.foe else UI.EDGE), Color(0.2, 0.1, 0.09) if u.foe else Color(0.17, 0.145, 0.135))
		var face := UI.portrait(node_of(u).file)
		if face != null:
			hud.draw_texture_rect_region(face, r.grow(-1), Rect2(5, 1, 23, 23))
		if u.again > 0 and i == (0 if is_same(u, actor) else 1):      # an extra turn
			again_at = r.position + Vector2(6, 24)
		if not shown.is_empty() and is_same(u, shown):
			hud.draw_rect(r.grow(2.0), UI.GOLD, false, 2.0)
			UI.draw_arrow_up(hud, (r.position + Vector2(12, 31.0 + 1.5 * sin(_t * 5.0))).round(), UI.GOLD)
		if touched.any(func(q): return is_same(q, u)) or is_same(u, looking):       # when will the one we aim at act?
			hud.draw_rect(Rect2(r.position + Vector2(0.5, 0.5), r.size - Vector2.ONE), UI.GOLD, false, 1.0)
			hud.draw_rect(Rect2(r.position + Vector2(4, 27), Vector2(17, 2)), UI.GOLD)
	if again_at.x > 0.0:                # hangs under the frame, so the face stays free
		UI.draw_panel(hud, Rect2(again_at, Vector2(13, 12)), UI.GOLD, Color(0.17, 0.145, 0.135))
		Ailments.draw(hud, "again", again_at + Vector2(3, 2))


func _top(f) -> Vector2:
	return f.get_global_transform().origin - stage.position + Vector2(0, -f.height)


const FRAME_W := 84.0               # where a click finds it: as wide as the broadest of the first demons

# The demon that the lesson "Look at a demon" points at: the next one in the turn row, or {}.
func _to_look_at() -> Dictionary:
	if teach == null or state != "read" or teach.now.get("id", "") != "look" or not looking.is_empty():
		return {}
	for u in _this_round() + rules.living(true):
		if u.foe and u.hp > 0 and node_of(u) != null:
			return u
	return {}


# Everyone the lit choice will touch: they get an arrow. (Whom a single blow is for is chosen on the next cards.)
func _touched() -> Array:
	if state == "target":
		var x: Dictionary = choices[mini(cards.pick, choices.size() - 1)]
		if command == "skill" and rules.skill(actor).kind == "row":
			return rules.living(true).filter(func(y): return y.row == x.row)
		return [x]
	if state != "skills" or cards.pick < 0 or cards.pick >= rules.skills(actor).size():
		return []
	var s: Dictionary = rules.skills(actor)[cards.pick]
	if s.get("self", false) or s.kind == "guard":
		return [actor]
	return rules.living(s.kind == "all") if s.kind in ["all", "healall", "wardall", "edgeall", "calm"] else []


func _draw_over() -> void:
	var touched := _touched()
	var shown := _to_look_at()
	if not shown.is_empty():                # an arrow over that demon; the line around it is its own (fighter.gd)
		var tip := (_top(node_of(shown)) + Vector2(0, -14.0 + 3.0 * sin(_t * 5.0))).round()
		for k in [[3.0, Color(0.05, 0.04, 0.04, 0.9)], [0.0, UI.GOLD]]:      # dark behind it, so it is seen on any backdrop
			_over.draw_colored_polygon(PackedVector2Array([tip + Vector2(-10 - k[0], -14 - k[0] * 0.6), tip + Vector2(10 + k[0], -14 - k[0] * 0.6), tip + Vector2(0, k[0])]), k[1])
	for i in rules.units.size():
		var u: Dictionary = rules.units[i]
		var f = nodes.get(i)
		if u.hp <= 0 or f == null:
			continue
		var p := (_top(f) + Vector2(-13, -12 if u.cls == "beadkeeper" else -6)).round()
		_over.draw_rect(Rect2(p - Vector2(1, 1), Vector2(28, 4)), Color(0.05, 0.04, 0.04, 0.8))
		_over.draw_rect(Rect2(p, Vector2(roundf(26.0 * u.hp / u.max_hp), 2)), UI.HP_COL)
		if not u.foe:
			_over.draw_rect(Rect2(p + Vector2(-1, 3), Vector2(28, 2)), Color(0.05, 0.04, 0.04, 0.8))
			_over.draw_rect(Rect2(p + Vector2(0, 3), Vector2(roundf(26.0 * u.pool / maxi(1, u.max_pool)), 1)), _pool_col(u))
		if u.cls == "beadkeeper":       # her string of beads, right under the bars
			_over.draw_rect(Rect2(p + Vector2(-1, 5), Vector2(28, 5)), Color(0.05, 0.04, 0.04, 0.8))
			for k in rules.BEADS:
				_over.draw_rect(Rect2(p + Vector2(1 + k * 5, 6), Vector2(3, 3)), Color("ffd873") if k < u.beads else Color("4a382c"))
		if u.guard or u.defend or not u.covers.is_empty():
			_over.draw_texture_rect(UI.icon("stance_rest" if u.defend else "stance_bait"), Rect2(p + Vector2(-15, -5), Vector2(12, 12)), false)
		if u.raised:                    # the heavy blow comes next
			_over.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -3), p + Vector2(-3, 1), p + Vector2(-9, 5)]), HURT_COL)
		var sick: Array = Ailments.of(u).filter(func(id): return Time.get_ticks_msec() - int(_risen.get([f, id], -SIGN_WAIT)) >= SIGN_WAIT).slice(0, 3)      # small signs that stand on the bar
		if state == "read" and teach.now.has("picture") and (teach.touring or teach.praising) and is_same(u, patient):      # the lesson: the sign it speaks of, large and in gold
			var at := p + (Vector2(-19, -6) if teach.now.picture in BESIDE else Vector2(6, -22))
			_over.draw_rect(Rect2(at - Vector2(4, 4), Vector2(22, 22)), Color(0.05, 0.04, 0.04, 0.95))
			_over.draw_rect(Rect2(at - Vector2(4, 4), Vector2(22, 22)), UI.GOLD, false, 1.0)
			_picture(_over, teach.now.picture, at)
			sick = []
		for k in sick.size():
			Ailments.draw(_over, sick[k], p + Vector2(k * Ailments.STEP, -10))
		if touched.any(func(x): return is_same(x, u)):
			var y := (-6.0 if sick.is_empty() else -13.0) + 1.5 * sin(_t * 6.0)
			_over.draw_colored_polygon(PackedVector2Array([p + Vector2(7, y - 8), p + Vector2(19, y - 8), p + Vector2(13, y)]), UI.GOLD)
		elif not actor.is_empty() and is_same(u, actor) and not u.foe and state != "wait":
			var foot := p + Vector2(13, 6 + f.height)
			_over.draw_line(foot + Vector2(-18, 4), foot + Vector2(18, 4), UI.GOLD, 1.0)


######################################### Input ##############################################

# ---- a look at a demon (enemy_card.gd) ----

var looking := {}                   # whose card is open

func _look_at(u: Dictionary) -> void:
	looking = u
	Sound.ui("ui_pick")
	if state == "read" and teach.now.get("id", "") == "look":      # done what it asked for
		_read_on.emit()


# Whose face, or whose body, is there? (While we choose whom to hit, a tap on the body strikes.)
func _foe_at(at: Vector2) -> Dictionary:
	var list := _in_order()
	for i in list.size():
		if list[i].foe and _face_rect(i, list.size()).grow(1.5).has_point(at - hud.position):
			return list[i]
	var note := _note()                 # (the box of words lies over the demons)
	if state == "target" and looking.is_empty() or cards.at(at - hud.position - cards.position) >= 0 or (looking.is_empty() and not note.is_empty() and _note_rect(note[1].size()).has_point(at - hud.position)):
		return {}
	var shown := _to_look_at()
	for u in rules.living(true):
		var f = node_of(u)
		var wide := FRAME_W if not shown.is_empty() and is_same(u, shown) else 52.0      # (all of it, in that lesson)
		if f != null and Rect2(_top(f) + Vector2(-wide / 2.0, -12), Vector2(wide, f.height + 18.0)).has_point(at - stage.position):
			return u
	return {}


# V: the next one, and after the last the card closes.
func _look_on() -> void:
	var them: Array = rules.living(true)
	var i := -1
	for k in them.size():
		if is_same(them[k], looking):
			i = k
	if i + 1 < them.size():
		_look_at(them[i + 1])
	else:
		looking = {}


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or state in ["wait", "over"]:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tap(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k == KEY_V and state != "read":
			_look_on()
		elif not looking.is_empty():        # any other key closes it
			looking = {}
		elif k == KEY_T and _teaching():
			_skip_lessons()
		elif state == "read":
			if not k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
				return
			_read_on.emit()
		elif k in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D, KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
			for i in cards.list.size():
				cards.pick = posmod(cards.pick + (-1 if k in [KEY_LEFT, KEY_A, KEY_UP, KEY_W] else 1), cards.list.size())
				if state != "menu" or cards.list[cards.pick].get("ok", true):
					break                   # (dark cards are stepped over)
		elif k >= KEY_1 and k <= KEY_9:
			_look_first(k - KEY_1)
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			_choose(cards.pick)
		elif k in [KEY_ESCAPE, KEY_BACKSPACE] and state != "menu":      # there, Esc opens the settings
			_back()
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()


# A card, or straight on the one to aim at.
func _tap(at: Vector2) -> void:
	if not looking.is_empty() or state in ["menu", "skills", "items", "target", "retreat"]:
		var was := looking
		looking = {}
		var seen := _foe_at(at)
		if not seen.is_empty() and not is_same(seen, was):
			_look_at(seen)
			return
		if not was.is_empty():
			return
	var note := _note()
	if _teaching() and _skip_rect(note[1].size()).has_point(at - hud.position):
		_skip_lessons()
		return
	if state == "read":
		_read_on.emit()
		return
	var i: int = cards.at(at - hud.position - cards.position)
	if i >= 0:
		_look_first(i)
		return
	if state != "target":
		return
	var p := at - stage.position
	for k in choices.size():
		var f = node_of(choices[k])
		var top := _top(f)
		if Rect2(top + Vector2(-26, -12), Vector2(52, f.height + 18.0)).has_point(p):
			_choose(k)
			return
	_back()
