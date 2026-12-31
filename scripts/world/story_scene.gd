extends "res://scripts/battle/battle_scene.gd"
# Plays one scripted scene of scripts/data/prologue.gd: people walk in, talk, strike and fall on
# a painted backdrop. E / Enter / tap moves the talk on. done() when the last step is over.

signal done

const Story = preload("res://scripts/data/prologue.gd")
const Village = preload("res://scripts/data/village.gd")
const Deaths = preload("res://scripts/data/deaths.gd")
const Retreats = preload("res://scripts/data/retreats.gd")
const Missions = preload("res://scripts/data/missions.gd")
const Meetings = preload("res://scripts/data/meetings.gd")
const Guild = preload("res://scripts/data/guild.gd")
const Ending = preload("res://scripts/data/ending.gd")
const CityS = preload("res://scripts/world/city_scene.gd")
const DialogueS = preload("res://scripts/ui/dialogue.gd")
const Effects = preload("res://scripts/battle/effects.gd")
const Skills = preload("res://scripts/data/skills.gd")

var company
var script_id := ""
var cast := {}                      # who -> fighter
var names := {}
var alias := {}                     # "c0" -> the companion's id
var felled: Array = []              # fell in the fight before this scene, and stays down
var talk
var effects                         # the blows look as they do in a fight
var fade: ColorRect
var _learnt: Array = []


######################################### Setup ##############################################

func play(co, id: String) -> void:
	company = co
	script_id = id
	var d: Dictionary = Retreats.scene(co, id) if id.begins_with("f_") or id.begins_with("j_") else Story.regroup(co, id.substr(2)) if id.begins_with("b_") else Deaths.scene(co, id) if id.begins_with("d_") else Missions.scene(co, id) if id.begins_with("m_") else (Meetings.scene(co, id.substr(2), Missions.PARTY) if id.begins_with("r_") else (Guild.scene(id, Missions.PARTY) if id.begins_with("q_") else (Ending.scene(co, id) if id.begins_with("e_") else Ending.farewell(co, id.substr(2)) if id.begins_with("l_") else Story.SCENES[id])))
	setup(d.place, [], [])
	CityS.crowd(self, d.get("crowd", d.place))
	var shadows := ground.get_child(1)
	var row := ground.get_child(2)
	var friends: Array = company.party.living().filter(func(m): return not m.is_leader)
	for who in d.cast:
		var c: Dictionary = d.cast[who]
		var file: String = c.get("file", "")
		var key: String = who
		if who == "leader":
			file = company.party.leader().look()
			names[who] = company.party.leader().name
		elif file == "":                # c0, c1, c2: whoever came along
			var i := int(who.substr(1))
			if i >= friends.size():
				continue
			file = friends[i].look()
			key = friends[i].id
			names[key] = friends[i].name
		elif file == "stay":            # someone from the village who was not asked along
			var home: Array = Cfg.CANDIDATES.filter(func(x): return x.at == "village" and x.cls != company.party.leader().cls and not friends.any(func(f): return f.id == x.id))
			if home.is_empty():
				continue
			file = Story.ROSTER + "%s_%s.png" % [home[0].cls, home[0].sex]
			names[who] = home[0].name
		else:
			names[who] = company.Doubles.tell(company, c.name)
			file = company.look_of(who, file)      # (never the same as the hero)
		var f = _fighter(file, c.get("foe", false), c.get("back", false), c.x, row, shadows)
		if c.has("left"):
			f.face(c.left)
		if c.get("veiled", false):          # nobody is told who this is: "???", and no face beside the words
			f.set_meta("veiled", true)
		if c.has("aura"):
			f.aura(c.aura)
		if c.get("kneels", false):
			f.kneel()
		if c.get("hidden", false):
			f.modulate.a = 0.0
		cast[key] = f
		if key != who:
			alias[who] = key
		if c.has("step"):                   # higher up, on the stairs
			f.place(Vector2(f.home.x, c.step))
		if (id == "the_fall" and key in company.flags.get("fallen", []) and who != "leader") or _is_down(who, key):
			felled.append(key)              # the knight has already cut this one down, or the last wave did
		if c.get("down", false) or key in felled:        # already on the ground when the scene opens
			f.fall().custom_step(9.0)
	effects = Effects.new()
	effects.battle = self
	row.add_child(effects)
	talk = DialogueS.new()
	add_child(talk)
	fade = UI.veil(self, Color.BLACK)
	create_tween().tween_property(fade, "color:a", 0.0, 0.5)
	_run(d.steps)


# Knocked down in this fight, which is not over yet (main._fight, more).
func _is_down(who: String, key: String) -> bool:
	if who in ["niamh", "saint"] or (who == "tomas" and company.party.find(who) == null):
		return int(company.flags.get("guest_hp", 1)) <= 0
	var c = company.party.leader() if who == "leader" else company.party.find(key)
	return c != null and c.alive() and c.hp <= 0


# Asked by effects.gd: here everybody is a fighter already.
func node_of(f):
	return f


# Which monster this is (Skills.FOES), or "".
func _kind(f) -> String:
	var pic: String = f.file.get_file().get_basename()
	for id in Skills.FOES:
		if f.foe and pic in Skills.FOES[id].get("looks", [Skills.FOES[id].file]):
			return id
	return ""


func _hint() -> String:
	return ""


func _process(dt: float) -> void:
	_make_room(talk, dt)
	super(dt)


######################################### Steps ##############################################

func _run(steps: Array) -> void:
	for step in steps:
		var s: Array = step.duplicate()
		if s[0] in ["strike", "fall", "walk", "face", "show", "say", "kin", "think"]:
			for i in range(1, mini(s.size(), 3)):
				if s[i] is String and alias.has(s[i]):
					s[i] = alias[s[i]]
			if not cast.has(s[1]) or (s[0] == "strike" and not cast.has(s[2])):
				continue                    # that one never came along
			if s[1] in felled or (s[0] == "strike" and s[2] in felled):
				continue
		match s[0]:
			"say":
				await _say(s[1], s[2])
			"kin":                          # by the people the leader belongs to; "" = everybody else
				await _say(s[1], s[2].get(company.party.leader().race, s[2].get("", [])))
			"think":                        # to themself: in brackets, and nobody answers
				await _say(s[1], s[2].map(func(p): return "(%s)" % p))
			"hurt":                         # whoever was knocked down in the last fight
				var f: Array = company.flags.get("fallen", []).filter(func(k): return cast.has(k) and not k in felled)
				if not f.is_empty():
					await _say(f[0], [s[1]])
			"with":
				if cast.has(s[1]):
					await _say(s[2], s[3])
				elif s.size() < 5 and s[1] == Village.role(company.party.leader().cls):      # that villager is you
					await _say("leader", s[3])
			"ask":
				company.flags[s[4]] = maxi(0, await _say(s[1], s[2], s[3]))
			"reply":
				var r: Array = s[2][int(company.flags[s[1]])]
				await _say(r[0], r.slice(1))
			"come":                         # whoever else this choice brings runs in
				var more: Dictionary = s[2][int(company.flags[s[1]])]
				for who in more:
					_walk(cast[who], more[who], 0.8)
				await get_tree().create_timer(1.0 if not more.is_empty() else 0.1, false).timeout
			"thanks":                       # a quest is done: worked out before anybody joins, and shown at the end ("complete")
				_learnt = Guild.thanks(company, s[1])
			"complete":
				talk.read(cast["leader"], "Quest complete", [" ".join(_learnt)], [], func(_i): _spoken.emit.call_deferred(0))
				await _spoken
			"offer":                        # [who, words, [yes, no], if yes, if no, where they walk off to (0 = they stay)]
				var room: bool = company.party.can_add()
				talk.open(cast[s[1]], names[s[1]], s[2], [{"text": s[3][0], "ok": room}, {"text": s[3][1]}], func(i): _spoken.emit.call_deferred(i))
				var along: bool = await _spoken == 0 and room and company.add_candidate(s[1])
				await _say(s[1], s[4] if along else s[5])
				if not along and s[6] > 0.0:
					cast[s[1]].face(false)
					await _walk(cast[s[1]], s[6], 2.4)
			"unveil":                       # now they say who they are
				cast[s[1]].remove_meta("veiled")
				names[s[1]] = s[2]
			"wait":
				await get_tree().create_timer(s[1], false).timeout
			"sound":
				Sound.play(s[1])
			"aura":                         # it breaks out of them, and they get up
				Sound.play("dread")
				cast[s[1]].stand()
				cast[s[1]].aura("knight", s[2])
				await get_tree().create_timer(s[2] + 0.5, false).timeout
			"shake":
				shake = s[1]
				Sound.play("boom")
			"face":
				cast[s[1]].face(s[2] == "left")
			"show":
				await create_tween().tween_property(cast[s[1]], "modulate:a", 1.0, s[2]).finished
			"walk":
				await _walk(cast[s[1]], s[2], s[3])
			"run":
				for who in s[1]:
					var k: String = alias.get(who, who)
					if cast.has(k):
						_walk(cast[k], s[1][who], s[2])
				await get_tree().create_timer(s[2] + 0.1, false).timeout
			"flee":
				var friends := cast.keys().filter(func(k): return not cast[k].foe and not cast[k].fallen)
				if s.size() > 1:            # only these
					friends = friends.filter(func(k): return k in s[1])
				for k in friends:
					cast[k].face(true)
					_walk(cast[k], -160.0, 1.4)
				await get_tree().create_timer(0.8, false).timeout
			"strike":
				var a = cast[s[1]]
				var b = cast[s[2]]
				lean_to = 0.0
				create_tween().tween_property(self, "lean", 0.8, 0.4)
				var id := _kind(a)
				if id != "":                # the same blow as in a fight
					Sound.act("attack:" + id, a.position.x)
					await effects.attack(id, a, [b], func():
						Sound.landed(b.position.x, true)
						b.struck()
						shake = 4.0
						return [{"on": b}])
					Sound.done()
				else:
					await a.strike(b, func():
						Sound.play("swing_heavy", b.position.x)
						Sound.play("hit_flesh" if not b.foe else "hit_demon", b.position.x)
						b.struck()
						shake = 4.0).finished
				create_tween().tween_property(self, "lean", 0.0, 0.5)
			"blow":                         # [who strikes, {whom: at which answer}, flag knight]: one great blow, and they do not get up
				for k in s[2]:
					if int(s[2][k]) == int(company.flags.get("knight", 0)):
						var big = cast[s[1]]
						var hit = cast[k]
						await big.strike(hit, func():
							Sound.play("ground_slam", hit.position.x)
							hit.struck()
							shake = 9.0).finished
						Sound.fall(hit.position.x)
						await hit.fall().finished
			"fall":
				Sound.fall(cast[s[1]].position.x)
				if not cast[s[1]].foe:
					Sound.hush(-24.0, 1.6)
				await cast[s[1]].fall().finished
			"light":
				await create_tween().tween_property(fade, "color:a", 0.0, s[1]).finished
			"dark":
				await create_tween().tween_property(fade, "color:a", 1.0, s[1]).finished
	done.emit()


func _walk(f, x: float, secs: float) -> void:
	var to := Vector2(x + (ART.x - VIEW.x) / 2.0, f.home.y)
	var tw := create_tween()
	tw.tween_property(f, "position", to, secs)
	tw.parallel().tween_method(f.step, 0.0, secs * 9.0, secs)
	await tw.finished
	f.step(0.0)
	f.home = to


signal _spoken(i: int)

func _say(who: String, pages: Array, answers := []) -> int:
	var lead: String = company.party.leader().name
	if pages.is_empty():
		return -1
	talk.open(cast[who], names[who], pages.map(func(p): return p.replace("{name}", lead)),
		answers.map(func(t): return {"text": t}), func(i): _spoken.emit.call_deferred(i))
	return await _spoken


######################################### Input ##############################################

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or talk == null or not talk.talking:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		talk.tap(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			talk.advance()
		elif k >= KEY_1 and k <= KEY_9:
			talk.choose(k - KEY_1)
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()
