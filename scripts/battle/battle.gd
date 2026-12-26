extends "res://scripts/battle/battle_scene.gd"
# A playable turn-based battle: shows rules.gd on the painted scene and asks the player what
# each of their people does. Below the scene lies one panel: while something happens it shows the
# whole party, and on a turn it shows whose turn it is and a row of cards to choose from.
#
#   1-5, Left / Right + Enter, or tap    choose a card (or tap the one to hit)      Esc  back
# Cards: Attack, Skills (three), Pack (medicine, ration, water), Defend; then whom, with the
# chance to hit and the harm. Top: the party's needs, and who is next (demons framed in red).
# ended("won" / "lost" / "fled") comes when it is over; a win or a retreat is written back to the party.

signal ended(result: String)

const Effects = preload("res://scripts/battle/effects.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const Skills = preload("res://scripts/data/skills.gd")
const CardsS = preload("res://scripts/ui/cards.gd")
const Settings = preload("res://scripts/core/settings.gd")
const RiseS = preload("res://scripts/battle/rise_light.gd")
const NeedsS = preload("res://scripts/ui/needs_bar.gd")
const PANEL_Y := 282.0              # the panel lies from here to the bottom
const LIFT := 58.0                  # the scene moves up this far, so the feet stay in view
const DARK := Color(0.42, 0.42, 0.5)    # the scene without a torch
const STRIP := 10                    # faces in the turn order
const HIT_COL := Color(0.95, 0.72, 0.5)
const CUT_COL := Color(0.74, 0.2, 0.17)
const FIRE_COL := Color(0.95, 0.56, 0.22)
const DREAM_COL := Color(0.72, 0.6, 0.9)     # calm that is lost
const HURT_COL := Color(0.9, 0.36, 0.28)
const HEAL_COL := Color(0.62, 0.8, 0.42)
const WARD_COL := Color(0.86, 0.78, 0.64)

var rules
var nodes := {}                     # index in rules.units -> fighter
var state := "wait"                 # wait | menu | skills | items | target | over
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
var called := {}                    # the name plate at the top: {who, name, foe}, for as long as _called_t lasts
var _called_t := 0.0
var headline := ""                  # one line over the panel: what is happening
var _over: Node2D                   # bars, marks and numbers above everyone


######################################### Setup ##############################################

func fight(company, place: String, foe_ids: Array, guests := [], ease := 1.0, solo := false) -> void:
	rules = Rules.new()
	duel = solo
	rules.begin(company.party, foe_ids, guests, ease, solo)
	var list: Array = []
	for u in rules.units:
		if not u.foe:
			var file: String = Skills.GUESTS[u.id].file if u.who == null else u.who.look()
			list.append({"file": file, "back": u.row == "back"})
	setup(place, list, Skills.looks(foe_ids, place))
	Sound.music(Sound.battle_music(foe_ids, place))
	Sound.fight(self, true)
	for i in list.size():
		nodes[i] = heroes[i]
		if rules.units[i].hp <= 0:          # still on the ground from the wave before
			nodes[i].fall().custom_step(9.0)
	for i in foe_ids.size():
		nodes[list.size() + i] = foes[i]
		if foe_ids[i] == "swallower":       # its bar hangs above the waving hand, not across it
			foes[i].height += 11.0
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
		while not rules.gone.is_empty():
			var d: Dictionary = rules.gone.pop_front()
			Sound.hush(-60.0, 2.2)
			_number(d, "Dead", HURT_COL, -14.0)
			node_of(d).modulate = Color(0.34, 0.34, 0.38)
			headline = "%s is dead." % d.name
			await _pause(1.4)
		var s: Dictionary = rules.start_turn(u)
		if s.poison > 0:
			_number(u, str(s.poison), HEAL_COL if u.foe else HURT_COL)
			effects.poison(node_of(u))
			node_of(u).struck(0.4)
			await _pause(0.45)
			if u.hp <= 0:
				_down(u)
				continue
		if s.get("cut", 0) > 0:
			_number(u, str(s.cut), HEAL_COL if u.foe else HURT_COL)
			effects.bleed(node_of(u))
			node_of(u).struck(0.4)
			await _pause(0.45)
			if u.hp <= 0:
				_down(u)
				continue
		if s.get("burn", 0) > 0:
			_number(u, str(s.burn), HEAL_COL if u.foe else HURT_COL)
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
			headline = "%s %s" % [u.name, {"stunned": "is stunned", "too tired": "is too tired to stand"}.get(s.word, s.word)]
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
		actor = {}
	state = "over"

	headline = ("" if duel else "%s is dead." % rules.units.filter(rules._leads)[0].name) if rules.result() != "won" else ("The field is yours." if rules.living(true).is_empty() else "We are still standing!")
	await _pause(1.3 if rules.result() == "won" else 0.9)
	if rules.result() == "won":
		await _help_up()
		rules.finish(more)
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
		_number(u, Skills.ITEMS[u.item].name, UI.PARCHMENT, -14.0)
		headline = "%s opens the pack" % u.name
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
		headline = Skills.FOES[u.id].get("rears", "The %s raises its blade. Defend, or stun it!" % u.name.to_lower())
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
		headline = "%s strikes at %s" % [u.name, target.name]
	var aim = target
	if kind == "all":
		aim = rules.living(not u.foe)[0]
	var land := func():
		var worst := 0
		var got: Array = []
		var done: Array = rules.act(u, what, target)
		Sound.landed((node_of(aim) if aim is Dictionary and node_of(aim) != null else a).position.x, done.is_empty() or done.any(func(r): return not r.get("miss", false)))
		while not rules.joined.is_empty():
			_join(rules.joined.pop_front())
		for r in done:
			_result(u, r)
			worst = maxi(worst, int(r.get("dmg", 0)))
			got.append(r)
		if rules.snuffed and stage.modulate == Color.WHITE:
			create_tween().tween_property(stage, "modulate", DARK, 0.5)
		if worst > 0:
			shake = clampf(worst / 5.0, 1.5, 5.0)
		return got
	var shown := _look_of(u, what, s, aim)
	if not shown.is_empty():
		if not shown[2].is_empty() and shown[2][0].foe != u.foe:      # the camera leans in on a blow
			lean_to = -1.0 if u.foe else 1.0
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
	elif not u.foe or what != "attack":
		return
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


# Somebody comes running in the middle of the fight, to the first place that is free.
func _join(u: Dictionary) -> void:
	var xs: Array = Cfg.BATTLE_FOE_X_HUGE if rules.units.any(func(x): return x.foe and Skills.FOES[x.id].file in Cfg.HUGE) else Cfg.BATTLE_FOE_X
	var taken: Array = rules.living(true).filter(func(x): return node_of(x) != null).map(func(x): return node_of(x).home.x)
	for i in xs.size():
		var x: float = xs[i] + (ART.x - VIEW.x) / 2.0
		if not taken.any(func(t): return absf(t - x) < 5.0):
			var f = _fighter(Cfg.BATTLE_FOE_DIR + Skills.looks([u.id], "")[0] + ".png", true, i >= 2, xs[i], foes[0].get_parent(), foes[0].shadow.get_parent())
			foes.append(f)
			for k in rules.units.size():
				if is_same(rules.units[k], u):
					nodes[k] = f
			f.position.x += 90.0
			f.create_tween().tween_property(f, "position", f.home, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			return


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
		return ["move", "murmurs", them]
	if not rules.borrowed(u).is_empty():
		return ["move", "borrowed", [_guarded(u, aim)]]
	return ["attack", u.id if u.foe else u.cls, [_guarded(u, aim)]]


# A guard may be about to take the blow: walk up to them instead.
func _guarded(u: Dictionary, aim) -> Dictionary:
	for g in rules.living(not u.foe):
		if g.guard:
			aim = g
	return aim


func _result(by: Dictionary, r: Dictionary) -> void:
	var f = node_of(r.on)
	if r.get("miss", false):
		_number(r.on, "miss", UI.DIM)
	elif r.has("dmg"):
		f.struck(red)
		if r.get("counter", false):
			_number(by, "Counter", UI.GOLD, -14.0) if not is_same(by, r.on) else null
		_number(r.on, ("%d!" if r.crit else "%d") % r.dmg, HIT_COL if r.on.foe else HURT_COL)
		if r.has("word"):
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


func _down(u: Dictionary) -> void:
	var f = node_of(u)
	Sound.fall(f.position.x, f.height > 130.0, f.file)
	if f.height > 130.0:                        # the ground feels it
		get_tree().create_timer(Sound.FALLING, false).timeout.connect(func(): shake = maxf(shake, 5.0))
	if not u.foe:
		Sound.hush(-16.0, 1.2)
	node_of(u).fall()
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


# Retreat, where there is somewhere to go (main.gd says so). The wounded and the dead are carried.
var may_run := false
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
		f.face(true)
		create_tween().tween_property(f, "position:x", f.position.x - 420.0, 1.5)
	await _pause(1.4)
	return true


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


# A word or number that rises off someone.
func _number(u: Dictionary, text: String, col: Color, lift := 0.0) -> void:
	text = UI.cap(text)
	var l := UI.label(text, 11 if text.is_valid_int() or text.ends_with("!") else 9, col)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.04))
	l.add_theme_constant_override("outline_size", 4)
	l.size = Vector2(120, 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = (_top(node_of(u)) + Vector2(-60, -24 + lift)).round()
	stage.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 14.0, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.6)
	tw.tween_callback(l.queue_free)


######################################### Asking #############################################

signal _answered(what: Array)

func _ask() -> Array:
	command = ""
	headline = ""
	_menu(0)
	return await _answered


# The four commands, and the way out if there is one.
func _menu(at: int) -> void:
	state = "menu"
	var bag := _left(Skills.ITEMS.keys())
	cures = false
	_deal([
		{"icon": UI.icon(Skills.ATTACK_ICON.get(actor.cls, "sword")), "title": "Attack", "sub": "free", "text": "Strike one enemy."},
		{"icon": UI.icon("book"), "title": "Skills", "sub": "%s %d" % [actor.pool_name, actor.pool], "sub_col": _pool_col(actor).lightened(0.35), "text": "What only %s can do." % _short(actor.name).replace("The ", "the ")},
		{"icon": UI.icon("satchel"), "title": "Pack", "sub": "%d left" % bag, "text": "Medicine, cures, food, water.", "ok": bag > 0},
		{"icon": UI.icon("shield"), "title": "Defend", "sub": "rests", "text": "Take less harm, get strength back."},
	] + ([{"icon": UI.icon("g_feather"), "title": "Retreat", "sub": "%d%%" % roundi(rules.run_chance() * 100.0), "text": "Leave this fight."}] if may_run else []), at)


# Asked once more: nobody should run by accident.
func _sure() -> void:
	state = "retreat"
	_deal([{"icon": UI.icon("g_feather"), "title": "Run", "sub": "%d%% to get away" % roundi(rules.run_chance() * 100.0), "text": "They strike as we run. We drop things and lose calm."}, _back_card()], 0)


func _skills(at: int) -> void:
	state = "skills"
	var list: Array = []
	for s in rules.skills(actor):
		var c: int = rules.cost(actor, s)
		list.append({"icon": UI.icon(s.icon), "title": s.name, "sub": "%d %s" % [c, actor.pool_name], "sub_col": _pool_col(actor).lightened(0.35), "text": rules.numbers(actor, s) if rules.numbers(actor, s) != "" else s.text, "about": s.text, "ok": actor.pool >= c})
	_deal(list + [_back_card()], at)


func _items(at: int) -> void:
	state = "items"
	var list: Array = []
	for k in _packed():
		if k == "cures":
			list.append({"icon": UI.icon("leaf"), "title": "Cures", "sub": "%d left" % _left(Cfg.CURES), "text": "One for each ailment."})
			continue
		list.append({"icon": UI.icon(Skills.ITEMS[k].icon), "title": Skills.ITEMS[k].name, "sub": "%d left" % int(rules.party.supplies[k]), "text": Skills.ITEMS[k].text})
	_deal(list + [_back_card()], at)


# What is really in the pack: things we have run out of get no card.
func _packed() -> Array:
	return (Cfg.CURES if cures else ["medicine", "cures", "rations", "water"]).filter(func(k): return _left(Cfg.CURES if k == "cures" else [k]) > 0)


func _left(kinds: Array) -> int:
	return kinds.reduce(func(n, k): return n + int(rules.party.supplies[k]), 0)


func _back_card() -> Dictionary:
	return {"icon": null, "title": "Back", "text": "", "key": "Esc"}


# One card per person who can be aimed at.
func _aim(what: String) -> void:
	command = what
	choices = rules.targets(actor, what)
	if choices.is_empty():
		_answer(null)
		return
	came_from = state
	state = "target"
	choices.sort_custom(func(a, b): return node_of(a).home.x < node_of(b).home.x)
	var at := 0
	var list: Array = []
	var s: Dictionary = rules.skill(actor) if what == "skill" else {}
	for i in choices.size():
		var x: Dictionary = choices[i]
		var c := {"icon": UI.portrait(node_of(x).file), "title": _short(x.name), "part": float(x.hp) / x.max_hp, "sub": "%d / %d" % [x.hp, x.max_hp]}
		if x.foe:
			var p: Dictionary = rules.preview(actor, x, s)
			c["text"] = "Hit %d%%   harm %d" % [p.hit, p.dmg]
			c["sub"] += "   " + Skills.BODY[rules.body(x)].name
			if p.suits != 1.0:
				c["mark"] = "strong" if p.suits > 1.0 else "weak"
		else:
			c["text"] = Cfg.STRESS_STAGES[rules.stress_stage(x)] if x.hp > 0 else ("Bleeding" if rules.bleeds(x) else "Downed")
			var cure: bool = what == "item" and actor.item in Cfg.CURES
			if cure and _marks_of(x) != "":      # a cure: what is wrong with them
				c["text"] = _marks_of(x)
			if _needs(x) > _needs(choices[at]) if cure else float(x.hp) / x.max_hp < float(choices[at].hp) / choices[at].max_hp:      # start on whoever is hurt worst
				at = i
		list.append(c)
	_deal(list, at)


# How many of the things this cure ends does somebody have?
func _needs(x: Dictionary) -> int:
	return Skills.ITEMS[actor.item].ends.filter(func(e): return x.stun if e == "stun" else x[e + "_t"] > 0).size()


func _deal(list: Array, at: int) -> void:
	cards.show_cards(list, at)
	cards.visible = true


func _choose(i: int) -> void:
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
	return n.trim_prefix("Brother ").trim_prefix("Horned ").trim_prefix("War ").trim_prefix("Black ").capitalize()


func _pool_col(u: Dictionary) -> Color:
	return UI.pool_col(u.pool_name)


######################################### Drawing ############################################

func _process(dt: float) -> void:
	super(dt)
	if _over == null:
		return
	_over.queue_redraw()
	_linger -= dt
	_called_t -= dt
	if _called_t <= 0.0:
		called = {}
	for i in rules.units.size():        # the lantern stays on whoever it was turned on
		var f = nodes.get(i)
		var on: bool = rules.units[i].hp > 0 and rules.units[i].shown_t > 0
		if f != null and on != f.has_meta("shown"):
			if on:
				f.set_meta("shown", true)
			else:
				f.remove_meta("shown")
			f.create_tween().tween_property(f, "modulate", Color(1.26, 1.13, 0.86) if on else Color.WHITE, 0.4)
	if _linger <= 0.0:                  # whoever burns or bleeds shows it all the time
		_linger = 0.3
		for i in rules.units.size():
			var u: Dictionary = rules.units[i]
			if nodes.get(i) != null and (u.burn_t > 0 or u.cut_t > 0 or u.poison_t > 0 or nodes[i].has_meta("sick") or nodes[i].has_meta("alight") or nodes[i].has_meta("cut")):
				effects.linger(nodes[i], 1.0 if u.hp > 0 and u.burn_t > 0 else 0.0, u.hp > 0 and u.cut_t > 0, u.hp > 0 and u.poison_t > 0)
	hud.position = stage.position + Vector2(0, lift)
	var now := [side_now(), headline, called, cards.visible, state, cards.pick, rules.round_no, rules.order.size(), "" if actor.is_empty() else actor.name,
		rules.units.map(func(u): return [u.hp, u.pool, u.mind, u.poison_t, u.weak_t, u.edge_t, u.ward_t, u.bare_t, u.cut_t, u.burn_t, u.dream_t, u.mute_t, u.shown_t, u.regrow_t, u.soak, u.wounds.size()])].hash()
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
	var words := headline if not cards.visible else (str(cards.list[cards.pick].get("about", "")) if state == "skills" and cards.pick < cards.list.size() else "")
	if words != "":                     # what happens, or what the picked skill is about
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
	else:
		_draw_party()


func _draw_actor(p: Vector2) -> void:
	UI.draw_panel(hud, Rect2(p, Vector2(64, 64)), UI.EDGE, Color(0.17, 0.145, 0.135))
	var face := UI.portrait(node_of(actor).file)
	if face != null:
		hud.draw_texture_rect(face, Rect2(p, Vector2(64, 64)), false)
	var x := p + Vector2(71, 0)
	UI.draw_text(hud, _short(actor.name), x + Vector2(0, 9), 10, UI.GOLD)
	_meter(x + Vector2(0, 14), "Health", "%d/%d" % [actor.hp, actor.max_hp], float(actor.hp) / actor.max_hp, UI.HP_COL)
	_meter(x + Vector2(0, 31), actor.pool_name, "%d/%d" % [actor.pool, actor.max_pool], float(actor.pool) / maxi(1, actor.max_pool), _pool_col(actor))
	_meter(x + Vector2(0, 48), "Stress", Cfg.STRESS_STAGES[rules.stress_stage(actor)], 1.0 - float(actor.mind) / actor.max_mind, UI.STRESS_COL)


func _meter(p: Vector2, word: String, num: String, part: float, col: Color) -> void:
	UI.draw_text(hud, word, p + Vector2(0, 8), 8, UI.DIM)
	UI.draw_text(hud, num, p + Vector2(0, 8), 8, UI.PARCHMENT, 78, 2)
	UI.draw_bar(hud, p + Vector2(0, 11), Vector2(78, 3), part, col)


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
		UI.draw_text(hud, _short(u.name), p + Vector2(42, 9), 9, UI.DIM if down else (UI.GOLD if on else UI.PARCHMENT))
		var bw := minf(w - 52.0, 90.0)
		UI.draw_bar(hud, p + Vector2(42, 15), Vector2(bw, 5), float(u.hp) / u.max_hp, UI.HP_COL)
		UI.draw_bar(hud, p + Vector2(42, 24), Vector2(bw, 4), float(u.pool) / maxi(1, u.max_pool), _pool_col(u))
		UI.draw_bar(hud, p + Vector2(42, 32), Vector2(bw, 3), 1.0 - float(u.mind) / u.max_mind, UI.STRESS_COL)
		var note := ("Dead" if u.dead else ("Bleeding: %d" % u.bleed if rules.bleeds(u) else "Downed")) if down else "%d / %d" % [u.hp, u.max_hp]
		if not down and rules.stress_stage(u) > 0:
			note += "   " + Cfg.STRESS_STAGES[rules.stress_stage(u)]
		if up:
			UI.draw_arrow_up(hud, p + Vector2(4, 42), UI.GOLD)
			UI.draw_text(hud, "Level %d" % risen[u.who], p + Vector2(12, 50), 9, UI.GOLD)
			continue
		UI.draw_text(hud, note, p + Vector2(0, 50), 8, UI.DIM)
		var marks := _marks_of(u)
		if marks != "":
			UI.draw_text(hud, marks, p + Vector2(0, 61), 8, UI.GOLD)


# What is upon somebody, in words.
func _marks_of(u: Dictionary) -> String:
	var w: Array = []
	for loc in u.wounds:
		w.append("%s wound" % Cfg.INJURY_NAMES[loc])
	if u.stun:
		w.append("Stunned")
	for e in [["mute_t", "Silenced"], ["poison_t", "Poisoned"], ["cut_t", "Bleeding"], ["burn_t", "Burning"], ["dream_t", "Bad dream"], ["weak_t", "Brittle" if u.brittle else "Weakened"], ["edge_t", "Strengthened"], ["ward_t", "Hardened"], ["bare_t", "Armour cracked"], ["soak", "Soaked"], ["shown_t", "Lit up"], ["regrow_t", "Growing back"]]:
		if u[e[0]] > 0:
			w.append(e[1])
	return ", ".join(w.slice(0, 2))


# Faces from left to right: who acts now, then the rest of this round.
func _draw_order() -> void:
	var list: Array = ([] if actor.is_empty() else [actor]) + rules.order.filter(func(u): return u.hp > 0)
	list = list.slice(0, STRIP)
	var x := 634.0 - list.size() * 28.0
	UI.draw_text(hud, ("Round %d of %d" % [rules.round_no, rules.hold]) if rules.hold > 0 else "Round %d" % rules.round_no, Vector2(x - 60, 20), 8, UI.DIM, 54, 2)
	for i in list.size():
		var u: Dictionary = list[i]
		var r := Rect2(x + i * 28.0, 5, 25, 25)
		var now: bool = i == 0 and not actor.is_empty()
		UI.draw_panel(hud, r, UI.GOLD if now else (Color(0.36, 0.13, 0.11) if u.foe else UI.EDGE), Color(0.2, 0.1, 0.09) if u.foe else Color(0.17, 0.145, 0.135))
		var face := UI.portrait(node_of(u).file)
		if face != null:
			hud.draw_texture_rect_region(face, r.grow(-1), Rect2(5, 1, 23, 23))


func _top(f) -> Vector2:
	return f.get_global_transform().origin - stage.position + Vector2(0, -f.height)


func _draw_over() -> void:
	for i in rules.units.size():
		var u: Dictionary = rules.units[i]
		var f = nodes.get(i)
		if u.hp <= 0 or f == null:
			continue
		var p := (_top(f) + Vector2(-13, -6)).round()
		_over.draw_rect(Rect2(p - Vector2(1, 1), Vector2(28, 4)), Color(0.05, 0.04, 0.04, 0.8))
		_over.draw_rect(Rect2(p, Vector2(roundf(26.0 * u.hp / u.max_hp), 2)), UI.HP_COL)
		if not u.foe:
			_over.draw_rect(Rect2(p + Vector2(-1, 3), Vector2(28, 2)), Color(0.05, 0.04, 0.04, 0.8))
			_over.draw_rect(Rect2(p + Vector2(0, 3), Vector2(roundf(26.0 * u.pool / maxi(1, u.max_pool)), 1)), _pool_col(u))
		if u.guard or u.defend or u.ward_t > 0:
			_over.draw_colored_polygon(PackedVector2Array([p + Vector2(-11, -2), p + Vector2(-4, -2), p + Vector2(-4, 3), p + Vector2(-7.5, 7), p + Vector2(-11, 3)]), UI.GOLD if u.guard else UI.PARCHMENT)
		if u.raised:                    # the heavy blow comes next
			_over.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -3), p + Vector2(-3, 1), p + Vector2(-9, 5)]), HURT_COL)
		var dot := p + Vector2(29, 0)       # small squares beside the bar: poison, an open cut, fire
		for e in [["poison_t", HEAL_COL], ["cut_t", CUT_COL], ["burn_t", FIRE_COL]]:
			if u[e[0]] > 0:
				_over.draw_rect(Rect2(dot - Vector2(1, 1), Vector2(5, 5)), Color(0.05, 0.04, 0.04, 0.8))
				_over.draw_rect(Rect2(dot, Vector2(3, 3)), e[1])
				dot.x += 5.0
		if state == "target" and is_same(u, choices[mini(cards.pick, choices.size() - 1)]):
			var y := -6.0 + 1.5 * sin(_t * 6.0)
			_over.draw_colored_polygon(PackedVector2Array([p + Vector2(7, y - 8), p + Vector2(19, y - 8), p + Vector2(13, y)]), UI.GOLD)
		elif not actor.is_empty() and is_same(u, actor) and not u.foe and state != "wait":
			var foot := p + Vector2(13, 6 + f.height)
			_over.draw_line(foot + Vector2(-18, 4), foot + Vector2(18, 4), UI.GOLD, 1.0)


######################################### Input ##############################################

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or state in ["wait", "over"]:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tap(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D, KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
			cards.pick = posmod(cards.pick + (-1 if k in [KEY_LEFT, KEY_A, KEY_UP, KEY_W] else 1), cards.list.size())
		elif k >= KEY_1 and k <= KEY_9:
			_choose(k - KEY_1)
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
	var i: int = cards.at(at - hud.position - cards.position)
	if i >= 0:
		_choose(i)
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
