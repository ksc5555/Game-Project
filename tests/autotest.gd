extends Node
# Headless run of the start of the game. Run with:
#   DW_AUTOTEST=1 godot --headless --path .
# Skips character creation (DW_HERO=cls,sex picks the leader; default
# oathsworn,m), walks through the village talking to everyone (the first three asked join), swaps a row on the company
# screen, opens the battle scene for two strikes, checks the save, and prints "RESULT: OK" or "RESULT: FAIL <why>".
# DW_FROM=warning|raid|black|again|trek starts part-way, so the parts can be tested side by side.
# DW_FROM=laby plays only the Abyss, from its gate and back.
# DW_LAB=1 trains in the Abyss between the places of the war map, like a real player (longer).
# DW_ALONE=1 brings no companions. DW_TO=<scene> stops there. Scenes are in TALES.
# DW_SHOTS=/some/dir saves screenshots of creation, the companion choice and the company screen (run with a window).

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")

# Every scripted scene in order; where each starting point begins and how many fights follow.
const TALES := ["overheard", "warning", "raid", "second_wave", "third_wave", "knight_comes", "knight_rises", "the_fall", "black", "wake", "again", "escape", "west_end", "city_gate", "capital", "queen_speaks"]
const FIRST := {"": "overheard", "warning": "warning", "raid": "raid", "stand": "third_wave", "black": "black", "again": "again", "trek": "city_gate", "city": "city_gate", "act1": "queen_speaks"}
const FOUGHT := {"": 9, "warning": 7, "raid": 7, "stand": 5, "black": 2, "again": 2, "trek": 1, "city": 0, "act1": 0}    # without the war map's

var main
const Gear = preload("res://scripts/data/gear.gd")
const Growth = preload("res://scripts/data/growth.gd")
var show := OS.has_environment("DW_SHOW")      # a showcase to watch: calmer, time to read, stays open at the end
var plain := OS.has_environment("DW_SPEED")      # DW_SPEED=1.3: the whole game at 1.3 times its normal speed
var pace := float(OS.get_environment("DW_SPEED")) / 1.8 if plain else maxf(0.5, float(OS.get_environment("DW_SHOW")))      # how fast; + and - change it while it plays
var hero := OS.get_environment("DW_NAME") if OS.has_environment("DW_NAME") else "Tester"
var t := 0.0
var step := 0
var battle_ok := false
var place := 0
var v_step := 0
var v_t := 0.0
var village_why := ""
var heard := {}
var pan0: Array = []
var gate_used := false
var shots := 0
var turned: Array = []
var seen := 0
var fights := 0
var lost := 0
var by_hand := 0
var looked := 0                     # the fight in which the pack was looked into
var stories: Array = []
var streets := 0                    # how many of the city's streets were walked
var rooms: Array = []                # the rooms that were entered
var gold0 := 0
var meals := 0                      # times the pack was opened and helped
var roads := 0                      # fights on the war map
var rests := 0
var homes := 0
var nights := 0
var attacks := 0
var map_t := 0.0
var gate_out := false
var paid := false                   # the guild paid for the contract
var back_ok := false                # the company screen led back to the street


######################################### Playthrough ##########################################

func _ready() -> void:
	main = get_parent()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Cfg.SAVE_PATH))


# DW_TOUR=1: every race and every class on the creation screen, then one at random, by name.
func _creator(c) -> void:
	var beat := func(secs: float): await get_tree().create_timer(secs / (1.8 * pace), true, false, true).timeout
	for i in Cfg.RACE_ORDER.size():
		c.page = "race"
		c.pick_race(i)
		await beat.call(1.4)
		c.page = "class"
		c.row = c.ROW_CLASS
		for k in Cfg.RACES[Cfg.RACE_ORDER[i]].classes.size():
			c.pick_class(k)
			await beat.call(2.2)
	for i in 14:                        # the wheel turns, slower and slower
		c.pick_race(randi() % Cfg.RACE_ORDER.size())
		c.pick_class(randi() % Cfg.RACES[c._race()].classes.size())
		c.pick_sex(randi() % 2)
		await beat.call(0.12 + i * 0.045)
	await beat.call(1.2)
	c.row = c.ROW_NAME
	for i in hero.length():
		c.hero_name = hero.left(i + 1)
		c._refresh()
		await beat.call(0.3)
	await beat.call(2.0)
	print("the wheel chose: ", c._hero())
	c._begin()
	step = 1


# How long a line stays up: for the test hardly at all, for the showcase `secs` real seconds.
func _hold(test: float, secs: float) -> float:
	return -secs / (pace * (1.8 if plain else 1.0)) * Engine.time_scale if show else test


func _input(e: InputEvent) -> void:
	if show and e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]:
			pace = minf(pace * 1.4, 9.0)
		elif e.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
			pace = maxf(pace / 1.4, 0.4)


# The showcase slows down for the Raid Captain, so that he can be watched, and speeds up again after him.
var _fast := 0.0
func _slow_for_boss() -> void:
	var v = main.screen if main != null else null
	if v == null or not is_instance_valid(v) or main.company == null:
		return
	var there: bool = main.company.flags.get("on_map", false) and main.company.flags.get("map_at", "") == "captain" and v.get("marks") == null
	if there and _fast == 0.0:
		_fast = pace
		pace = minf(pace, 1.6)
	elif not there and _fast > 0.0:
		pace = _fast
		_fast = 0.0


# Somebody rose: spend the points on the level-up screen, person after person, until it closes. True = it was open.
func _level_up() -> bool:
	var p = main.screen.get("pack") if main.screen != null and is_instance_valid(main.screen) else null
	if p == null or not is_instance_valid(p) or not p.has_method("take"):
		return false
	_shot("level_up")
	for i in 12:
		if not is_instance_valid(p) or p.is_queued_for_deletion() or main.screen.get("pack") != p:
			break
		Growth.auto(p.hero())
		p.next()
	return true


func _process(dt: float) -> void:
	t += dt
	_watch()
	if _level_up() or _dead():
		return
	if show:
		_slow_for_boss()
	match step:
		0:
			# Character creation is up: answer it directly (after a screenshot of it, with DW_SHOTS).
			if show and t < 2.5:
				return
			if OS.has_environment("DW_SHOTS"):
				if t < 1.0:
					return
				if step == 0 and not has_meta("shot"):
					set_meta("shot", true)
					get_viewport().get_texture().get_image().save_png(OS.get_environment("DW_SHOTS").path_join("create.png"))
			for n in main.get_children():
				if n.has_signal("start") and n.has_signal("remove"):      # the title: a new company in the first slot
					CompanyS.delete_slot(1)
					n.start.emit(1)
					return
				if n.has_signal("done"):
					var p := (OS.get_environment("DW_HERO") if OS.has_environment("DW_HERO") else "oathsworn,m").split(",")
					if OS.has_environment("DW_TOUR"):
						step = -1
						_creator(n)
						return
					n.done.emit({"name": hero, "cls": p[0], "sex": p[1], "gift": ""})
					n.queue_free()
					get_tree().paused = false
					step = 1
					if OS.has_environment("DW_SAVE"):
						main.company = CompanyS.load_saved(OS.get_environment("DW_SAVE"))
						print("loaded ", main.company)
						main._resume()
						step = 2
						return
					if OS.has_environment("DW_FROM"):      # start part-way: warning, raid, black, again, trek, city
						for id in ([] if OS.has_environment("DW_ALONE") else ["anselm", "isolde", "jun", "bertram"].filter(func(q): return Cfg.CANDIDATES.all(func(d): return d.id != q or d.cls != main.company.party.leader().cls)).slice(0, 3)):      # whoever has your class is not there: that is you
							main.company.add_candidate(id)
						main.company.flags.merge({"stage": OS.get_environment("DW_FROM"), "met": [], "beaten": ["forest_deep", "forest_dead"] + (["trek_pass"] if OS.get_environment("DW_FROM") in ["city", "act1"] else []), "niamh_here": OS.get_environment("DW_FROM") != "act1", "prep": int(OS.get_environment("DW_CHOICE"))}, true)      # a new game already says "village"
						gate_used = true
						if OS.get_environment("DW_FROM") == "laby":      # only the Abyss: from its gate, down, and back up
							main.company.flags.merge({"stage": "act1", "queen": true, "contracts_done": ["chapel"], "niamh_here": false}, true)
							main.company.party.supplies.merge({"torches": 14, "rations": 60, "water": 20, "medicine": 12}, true)
							for c in main.company.party.members:      # trained and dressed for floor 2; Tekle is the fifth
								var leg := OS.get_environment("DW_LEG")
								Growth.catch_up(c, 6 if leg == "1" else 10)
								Growth.auto(c)
								c.gear.weapon = 1 if leg == "1" else (2 if leg == "2" else 3)
								c.gear.armour = ({"light": "lining", "medium": "brigandine", "heavy": "plate"} if leg == "1" else {"light": "vestment", "medium": "frontier", "heavy": "siege"})[c.armour]
								c.gear.t1 = "ox_heart" if leg == "1" else "horn"
								c.restore()
							if OS.get_environment("DW_LEG") == "1":
								TOUR = TOUR.slice(0, TOUR.find(101)) + [66]
							elif OS.get_environment("DW_LEG") == "2":
								TOUR = TOUR.slice(TOUR.find(35))
								main.company.flags.merge({"lab_mother": true, "lab_gate": true, "lab_bars": [50]}, true)
								main.company.add_candidate("tomas")
							step = 50
							if OS.has_environment("DW_BOSSES"):
								main.company.flags["lab_bars"] = [50]
								_to_boss(43, [42, 50])
								return
							main._streets(7, 1, 250.0)
							return
						main._resume()
						step = 2
		1:
			# The village: talk to everyone, ask the companions, meet Niamh, leave by the gate.
			_village(dt)
		2:
			if main.screen != null and main.screen.get("rules") != null:
				_battle()
				t = 0.5
			elif main.screen != null and main.screen.get("marks") != null:
				_map(dt)
				t = 0.5
			elif main.screen != null and main.screen.get("sleepers") != null:
				if main.screen._t > 1.6 and not has_meta("night"):
					set_meta("night", true)
					_shot("night")
					if main.screen.sleepers.size() != main.company.party.living().size():
						village_why = "%d asleep" % main.screen.sleepers.size()
				t = 0.5
			elif main.screen != null and main.screen.has_method("go_on"):      # the card at the end of the act
				_shot("end_card")
				main.screen.go_on()
				t = 0.5
			elif main.company != null and main.company.flags.get("act1_ended", false) and main.screen != null and main.screen.get("walkers") != null and not has_meta("ended"):
				set_meta("ended", true)
				_shot("after_act1")
				main.screen.company_wanted.emit()
			elif main.screen != null and main.screen.get("cast") != null:
				_story(dt)
				t = 0.5
			elif main.screen != null and main.screen.get("walkers") != null:
				_forest(dt)
				t = 0.5
			elif main.screen != null and main.screen.get("talk") != null:
				if main.screen.talk.talking:
					main.screen.talk.auto_answer(0)
				t = 0.5
			elif main.screen != null and t > 1.0:
				if not gate_used:
					village_why = "did not leave by the gate"
				Engine.time_scale = 1.0
				if show:                             # the showcase ends here, on the company screen
					print("SHOWCASE DONE ", stories, " fights ", fights + roads, " lost ", lost, " paid ", paid, " ", village_why)
					step = 99
					return
				main.screen.swap_row()
				step = 3
				t = 0.0
		50:
			_laby(dt)
		3:
			if t > 0.5:
				if OS.has_environment("DW_SHOTS"):
					get_viewport().get_texture().get_image().save_png(OS.get_environment("DW_SHOTS").path_join("company.png"))
				main.screen.look.emit()
				step = 4
				t = 0.0
		4:
			# The battle scene: everyone is there, one hero and one demon strike.
			if t > 0.6 and main.screen.turn == 0:
				_shot("battle")
				battle_ok = main.screen.heroes.size() == main.company.party.members.size() and main.screen.foes.size() == Cfg.BATTLE_TEST_FOES.size()
				main.screen.strike()
				t = 0.0
			elif main.screen.turn == 1 and t > 0.52 and not has_meta("hit"):
				set_meta("hit", true)
				_shot("battle_strike")
			elif main.screen.turn == 1 and not main.screen.busy:
				main.screen.strike()
				t = 0.0
			elif main.screen.turn == 2 and not main.screen.busy:
				step = 5
				t = 0.0
		5:
			# Every place of the act loads; one picture of each.
			if t > 0.35:
				_shot("place_%02d_%s" % [place, Cfg.BATTLE_ACT1[place]])
				battle_ok = battle_ok and main.screen.layers.size() >= 2 and main.screen.scene == Cfg.BATTLE_SCENES[Cfg.BATTLE_ACT1[place]]
				place += 1
				t = 0.0
				if place < Cfg.BATTLE_ACT1.size():
					main.screen.go.emit(1)
				else:
					main.screen.left.emit()
					step = 6
		6:
			if t > 0.3:
				_finish()
				step = 7


# One small step per call. Part 0 -> 1 -> 2; everyone is spoken to; the first three asked join.
func _village(dt: float) -> void:
	if _guide():
		return
	Engine.time_scale = 1.8 * pace if show else 2.0
	v_t += dt
	var v = main.screen
	if v == null or v.get("people") == null or v.leader == null or v_t < 0.5:
		return
	if v.arriving:
		if v_t > 2.4 and not has_meta("arrive"):
			set_meta("arrive", true)
			_shot("village_niamh_walks")
		return
	if v.talk.talking:
		if not heard.has(v.talk.speaker) and v_t > 0.4:
			heard[v.talk.speaker] = true
			v.talk.page = v.talk.pages.size() - 1
			v.talk._layout()
			v.talk.typed = 999.0
			v_t = _hold(0.0, 1.0)
			return
		if v_t > 0.15 and heard.has(v.talk.speaker):
			_shot("talk_" + v.talk.speaker.to_lower().replace(" ", "_"))
			v.talk.auto_answer(0)
			v_t = 0.4
		return
	if v_step == 0:
		# Before the elder has spoken, nobody leaves and Niamh is not here.
		_shot("village_0")
		pan0 = [v.layers[0].node.position.x, v.layers[1].node.position.x, v.ground.position.x]
		v._edge(-1)
		if v.leaving:
			village_why = "walked out of the left edge"
		v_step = 1
	for id in v.people:
		if not v.met(id):
			v._tap(v.people[id].get_global_transform().origin + Vector2(0, -20))
			if v.goal_id == "":
				v.speak(id)                 # already standing there
			v_t = 0.0
			return
		elif v.goal_id != "":
			return
	if v.part == 0:
		var d: Array = [pan0[0] - v.layers[0].node.position.x, pan0[1] - v.layers[1].node.position.x, pan0[2] - v.ground.position.x]
		print("parallax px: far %.1f, houses %.1f, ground %.1f" % d)
		if not (d[2] > d[1] and d[1] > d[0] and d[0] > 0.0):
			village_why = "no parallax"
	if v.part < v.world().PARTS.size() - 1:
		_shot("village_%d_met" % v.part)
		v._tap(v._arrows[-1].node.global_position)
	elif not v.met("niamh"):
		village_why = "Niamh never came"
		v.set_out.emit()
		step = 2
	else:
		if main.company.flags.met.size() != v.Village.PEOPLE.size() - (1 if v.Village.role(main.company.party.leader().cls) != "" else 0):      # (one of them may be us)
			village_why = "met %d people" % main.company.flags.met.size()
		# Tap the gate, walk there, and answer "Set out" when asked.
		if v.goal_go == 0:
			_shot("village_2_met")
			step = 2
			v.set_out.connect(func(): gate_used = true)
			v._tap(v._arrows[-1].node.global_position)
	v_t = 0.0


# The short lessons of the streets, shops and the map: read them and go on.
func _guide() -> bool:
	var g = get_tree().get_first_node_in_group("guide")
	if g != null and not g.is_queued_for_deletion():
		_shot("guide_" + g.id)
		g.close()
		return true
	return false


# The forest: look at everything on each screen, and walk on into the demons and to the war camp.
func _forest(dt: float) -> void:
	if _guide():
		return
	Engine.time_scale = 1.8 * pace if show else 3.0
	v_t += dt
	var v = main.screen
	if v.leader == null or v_t < 0.35 or v._t < 0.5:      # not while it fades in
		return
	if v.talk.talking:
		# First show the whole last page, then (a moment later) photograph and answer it.
		if turned != v.talk.pages:
			turned = v.talk.pages
			v.talk.page = v.talk.pages.size() - 1
			v.talk._layout()
			v.talk.typed = 999.0
			v_t = _hold(0.15, 1.2)
			return
		shots += 1
		_shot("road_%s_%02d" % [v.world().PARTS[v.part].place, shots])
		v_t = 0.2
		var pick := mini(int(OS.get_environment("DW_CHOICE")), maxi(0, v.talk.options.size() - 1))
		if not v.talk.options.is_empty() and str(v.talk.options[0]).contains("room for the night"):
			pick = 0                                    # always sleep, whatever the other answers are
		if not v.talk.options.is_empty() and str(v.talk.options[0]).contains("Show me what"):
			pick = 0
		if not v.talk.options.is_empty() and str(v.talk.options[0]).contains("Set out."):
			pick = 1                                    # not before the guild has been visited
		v.talk.auto_answer(pick)
		return
	if v.offset != Vector2.ZERO or v.scale != Vector2.ONE:      # still sliding in, or going through a door
		if v.walking_on == false and v.offset.x != 0.0 and v.part == 2 and not has_meta("slid"):
			set_meta("slid", true)
			_shot("slide")
		return
	if v.goal_id != "" or v.goal_go != 0 or v.leaving or v.arriving:
		return
	if v.pack != null and is_instance_valid(v.pack) and v.pack.get("papers") != null:      # the board: take the first job (bounties: _papers)
		v.pack.choose(0)
		if v.pack.deed() == "Take it" and v.pack.papers[0].job:
			v.pack.act()
		_shot("board")
		v.pack.close()
		v.pack = null
		v_t = 0.0
		return
	if v.pack != null and is_instance_valid(v.pack) and v.pack.get("seller") != null:      # a shop: buy one thing, then leave
		_shot("shop_" + v.pack.seller)
		if v.pack.can_buy():
			v.pack.buy()
		v.pack.close()
		v.pack = null
		v_t = 0.0
		return
	if v.pack != null and is_instance_valid(v.pack) and v.pack.get("smithy") != null:      # at the smithy: look at every page
		if not has_meta("smith_" + v.pack.tab):
			set_meta("smith_" + v.pack.tab, true)
			_shot("smithy_" + v.pack.tab)
			v.pack.set_tab({"buy": "improve", "improve": "sell", "sell": "wear", "wear": "buy"}[v.pack.tab])
		else:
			v.pack.close()
			v.pack = null
		v_t = 0.0
		return
	_dress()
	if v.pack != null and is_instance_valid(v.pack) and v.pack.get("held") != null:      # who stands where: somebody to the other row and back again
		_shot("order")
		v.pack.other_row()
		v.pack.other_row()
		v.pack.close()
		v.pack = null
		return
	# Hungry or thirsty on the road: open the pack, eat and drink.
	if v.pack != null and is_instance_valid(v.pack):
		if v_t < 0.6 and OS.has_environment("DW_SHOTS"):
			return
		_shot("pack_%d" % v.part)
		var h: float = v.company.party.needs.thirst
		v.pack.choose(1)
		v.pack.choose(0)
		meals += 1 if v.company.party.needs.thirst < h else 0
		v.pack.close()
		v.pack = null
		v_t = 0.0
		return
	if v.company.party.stage("thirst") > 0 and int(v.company.party.supplies.water) > 0:
		v.open_pack()
		v_t = 0.0
		return
	for id in v.people:
		if not v.met(id):
			v._tap(v.people[id].global_position + Vector2(0, -20))
			if v.goal_id == "":
				v.speak(id)
			return
	if v.get("company_wanted") != null:
		if not back_ok or v.part == v.City.STREETS - 1:
			_shot("street_%d" % v.part)
		if not back_ok and v.part == 1:   # to the company screen and back, to the same spot
			var x: float = v._x(v.leader)
			v.company_wanted.emit()
			main.screen.set_out.emit()
			back_ok = main.screen.get("walkers") != null and main.screen.part == 1 and absf(main.screen._x(main.screen.leader) - x) < 2.0
			if not back_ok:
				village_why = "the company screen did not lead back"
			return
		_shot("street_%d" % v.part)
		var fl: Dictionary = main.company.flags
		if v.part < v.City.STREETS:
			streets = maxi(streets, v.part + 1)
		elif not v.part in rooms:
			rooms.append(v.part)
		if v.part == 0 and gate_out and not fl.get("contract_won", false):
			gate_out = false
			v._set_out()
			v.talk.typed = 999.0
			v.talk.auto_answer(0)
			return
		if v.part == 0 and fl.get("contract_won", false):      # home from the contract: to be paid
			main._streets(v.City.GUILD, 1)
			return
		if v.part == v.City.GUILD and fl.get("contract_won", false):
			if fl.contract == "":
				paid = paid or main.company.gold >= gold0 + v.City.CONTRACTS[fl.contracts_done[0]].gold
				print("contract %s: %d gold before, %d after, party %s" % [fl.contracts_done, gold0, main.company.gold, main.company.party.members.map(func(c): return c.id)])
				for k in [["rations", 40], ["water", 6], ["torches", 3]]:      # the rest of the act needs a full pack
					main.company.party.supplies[k[0]] += k[1]
				main._map()
			else:
				gold0 = main.company.gold
				v.speak("master")
			return
		if v.part == v.City.STREETS - 1:                                         # end of the streets: out on the contract
			main._streets(0, 1)
			gate_out = true
			return
	if v.part == v.world().PARTS.size() - 1 and not v._arrows[-1].dir == 1:
		v._tap(v.stage.position + Vector2(330, 340))      # towards the war camp
	else:
		v._tap(v._arrows[-1].node.global_position)
	v_t = 0.0


# The war map: the first place, the contract, home to be paid, then everything up to the captain.
func _map(dt: float) -> void:
	if _guide():
		return
	Engine.time_scale = 1.8 * pace if show else 4.0
	map_t += dt
	var v = main.screen
	if get_tree().paused and v.pack != null and is_instance_valid(v.pack):      # the level-up page opened by itself
		_grow()
		v.pack.close()
		return
	if v.company == null or v.going or map_t < 0.6:
		return
	map_t = 0.0
	var fl: Dictionary = main.company.flags
	var won: Array = v.M.won(main.company)
	if v.camp != null and is_instance_valid(v.camp):      # a night by the fire: everyone does what they are good at
		_night(v.camp)
		return
	_shot("map_%02d" % won.size())
	if fl.get("act1_won", false):
		v.company_wanted.emit()
		return
	var goal := ""
	if fl.get("contract", "") != "" and fl.contract_won:
		goal = "city"
	else:
		for id in ["meadow", "camp", fl.get("contract", ""), "bridge", "mine", "field", "fort", "depot", "forest", "ashford", "village", "edge", "deadwood", "captain", "castle"]:
			if id != "" and not id in won:
				goal = id
				break
	if goal == "":
		village_why = "nowhere to go on the map"
		v.company_wanted.emit()
		return
	# Like a careful player: drink, bandage, and go back to a fire when people are in a bad way.
	var p = main.company.party
	while p.stage("thirst") > 0 and p.drink():
		pass
	p.wounded().map(p.use_medicine)
	var low: bool = p.living().any(func(c): return c.hp < c.max_hp() * (0.85 if goal in ["fort", "village", "deadwood", v.M.BOSS, v.M.LAST] else 0.55) or c.mind < c.max_mind() * 0.35) or p.stage("tiredness") > (0 if goal in [v.M.BOSS, v.M.LAST] else 1)
	if OS.has_environment("DW_KILL") and p.the_dead().is_empty():      # one of them stays dead the whole way
		for c in p.living().filter(func(m): return not m.is_leader).slice(0, 1):
			c.die()
	var parched: bool = goal in [v.M.BOSS, v.M.LAST] and (p.stage("thirst") > 0 or p.stage("hunger") > 0)      # never thirsty to the last fight
	if (not p.the_dead().is_empty() and not OS.has_environment("DW_KILL")) or parched or (low and rests - 2 * homes >= 2) or (broke == 0 and int(p.supplies.rations) < 5):
		homes += 1                      # a trip to the city, in short: bed, healers, bread, bounties (not played here)
		_papers()
		if homes > 30:
			village_why = "the war map is too hard: 30 trips home"
			v.company_wanted.emit()
			return
		for c in p.the_dead():          # the cathedral
			revived += 1
			main.company.gold = maxi(main.company.gold, main.company.rite_cost(c))
			main.company.rite(c, 0.0)
		main.company.gold -= CityS.BED if main.company.gold >= CityS.BED else 0      # else we sweep the floor
		p.rest_at_hub()
		for c in p.living():
			main.company.gold = maxi(0, main.company.gold - (CityS.MEND if not c.injuries.is_empty() else 0))
			c.mend()
		while int(p.supplies.rations) < 40 and main.company.gold >= CityS.price(main.company, CityS.GOODS.nell[0]):       # as in the shop
			p.supplies.rations = int(p.supplies.rations) + 5
			main.company.gold -= CityS.price(main.company, CityS.GOODS.nell[0])
		if int(p.supplies.rations) < 10:
			print("TOO POOR for rations: gold %d, rations %d" % [main.company.gold, p.supplies.rations])
			broke = 3                    # hunt close to home, where the roads are safe, until there is money
		print("SHOPPED gold %d, rations %d" % [main.company.gold, p.supplies.rations])
		while int(p.supplies.water) < 8 and main.company.gold >= 2:      # as in the shop
			p.supplies.water = int(p.supplies.water) + 2
			main.company.gold -= 2
		fl["map_at"] = "city"
		main._map()
		return
	if broke > 0 and not low:
		var near: Array = ["field", "chapel", "camp"].filter(func(id): return v.M.hunting(main.company, id) and v.at() in ["city", "meadow", "chapel", "camp", "field", "bridge"])
		if near.is_empty():
			broke = 0
		elif v.at() in near:
			broke -= 1
			hunts += 1
			v.go_hunting()
			return
		else:
			v.choose(near[0])
			v.act()
			return
	if low and v.at() != "city" and int(p.supplies.camp_kits) > 0:       # out here, with a kit
		v.open_pack()
		v.pack.choose(3)
		return
	if goal == v.M.BOSS and v.at() != "deadwood" and "deadwood" in won and v.on_arrival(goal) != "":      # the last night by the fire is near him
		v.choose("deadwood")
		v.act()
		return
	if low and "camp" in won:
		var fire := "deadwood" if "deadwood" in won else ("village" if "village" in won else "camp")
		rests += 1 if v.at() == fire else 0
		v.choose(fire)
		v.act()
		return
	# Not strong enough yet? Hunt at the strongest place that is ours and not above us.
	_grow()
	var we: int = v.Growth.company_level(main.company)
	var due: int = v.M.level(goal) if goal in [v.M.BOSS, v.M.LAST] else v.M.level(goal) - 1
	if OS.has_environment("DW_LAB") and goal != "city" and _lab_trip(goal, we, due, won):
		return
	if goal != "city" and (we < due or more > 0) and v.M.NODES[goal].has("foes"):
		var best := ""
		for id in won:
			if v.M.hunting(main.company, id) and v.M.level(id) <= we + 1 and (best == "" or v.M.level(id) >= v.M.level(best)) and (id == v.at() or not v.M.path(main.company, v.at(), id).is_empty()):
				best = id
		if best != "":
			v.choose(best)
			if best == v.at():
				_shot("hunt_%02d" % hunts)
				hunts += 1
				more = maxi(0, more - 1)
				v.go_hunting()
			else:
				v.act()
			return
	v.choose(goal)
	v.act()


# Bounties, as a player takes them: be paid, then the best papers for what is on the road.
var earned := 0
var broke := 0                      # hunts still to do close to home
const GuildS = preload("res://scripts/data/guild.gd")
const CityS = preload("res://scripts/data/city.gd")
const Bounties = preload("res://scripts/data/bounties.gd")
func _papers() -> void:
	var co = main.company
	Growth.reward(co, Bounties.lesson(co))
	earned += Bounties.pay(co)
	for o in GuildS.owed(co):            # what the places we won are worth
		co.gold += int(o.gold)
		earned += int(o.gold)
	co.flags.erase("owed")
	for id in Bounties.open_(co):
		if not Bounties.LIST[id].name.begins_with("Labyrinth"):
			Bounties.take(co, id)


# Down into the Abyss to train: floor 1 while the company is weak, floor 2 for Mulu and
# the best gear before the captain. Supplies are bought at the shop's prices.
var trips: Array = []               # the floor of each trip
var trip := false
var went := false                   # already been down on this trip
var _kept := [0, 0]
func _lab_trip(goal: String, we: int, due: int, won: Array) -> bool:
	var co = main.company
	var fl: Dictionary = co.flags
	var way := 0
	if won.size() >= 3 and we >= 3 and we < 7 and trips.count(1) < 5 and (trips.is_empty() or we < due or more > 0):
		way = 1
	elif fl.get("lab_gate", false) and not fl.get("lab_two", false) and we >= 8 and trips.count(2) < 2:
		way = 2
	if way == 0:
		return false
	trips.append(way)
	trip = true
	_kept = [fights, lost]
	print("to the Labyrinth, floor %d, before %s: levels %s, gold %d" % [way, goal, co.party.members.map(func(c): return c.level), co.gold])
	var sup: Dictionary = co.party.supplies
	for want in [["torches", 12, 5, 7], ["medicine", 6, 1, 8], ["water", 10, 2, 2]]:
		while int(sup[want[0]]) < want[1] and co.gold >= want[3]:
			sup[want[0]] = int(sup[want[0]]) + want[2]
			co.gold -= want[3]
	co.party.rest_at_hub()
	for c in co.party.living():
		c.mend()
	fl["map_at"] = "city"
	TOUR = WHOLE.slice(0, WHOLE.find(101)) + [66] if way == 1 else WHOLE.slice(WHOLE.find(35))
	if way == 1 and we < 6 and not fl.get("lab_mother", false):      # too weak for the rat's level: only the upper one
		TOUR = [65, 57, 59, 67, 60, 66]
	if fl.get("lab_mother", false) and way == 1:      # she is dead: only the round for monsters and chests
		TOUR = [65, 67, 60, 57, 47, 41, 66]
	tour = 0
	last_cell = -1
	went = false
	main._streets(7, 1, 250.0)
	step = 50
	return true


func _trip_over() -> void:
	trip = false
	print("back from the Labyrinth: levels %s, dead %d, gold %d, lost %d, Mulu %s, floor 2 won %s" % [main.company.party.members.map(func(c): return c.level), main.company.party.the_dead().size(), main.company.gold, lost - _kept[1], main.company.party.find("mulu") != null, main.company.flags.get("lab_two", false)])
	fights = _kept[0]                   # the story's own fights are counted without these
	lost = _kept[1]
	more = 0
	step = 2
	t = 0.5
	main._map()


# Points spent, the best things worn, and the weapons improved (as if at the smithy).
var hunts := 0
var more := 0
const FOOD := 36                    # gold a careful player keeps for the next bread and water
func _grow() -> void:
	var co = main.company
	for c in co.party.living():
		main.Growth.auto(c)
	for id in co.stash.duplicate():
		for c in co.party.living():
			for sl in ["armour", "t1", "t2"]:
				if id in co.stash and Gear.fits(c, sl, id) and (c.gear[sl] == "" or Gear.ITEMS[c.gear[sl]].rank < Gear.ITEMS[id].rank):
					Gear.wear(co, c, sl, id)
					dressed += 1
					break
	for c in co.party.living():             # nobody goes without armour; then the weapons
		var sets: Array = Gear.STOCK.filter(func(id): return Gear.fits(c, "armour", id) and Gear.price(id) <= co.gold - FOOD)
		if c.gear.armour == "" and not sets.is_empty():
			sets.sort_custom(func(a, b): return Gear.price(a) > Gear.price(b))
			Gear.buy(co, sets[0])
			Gear.wear(co, c, "armour", sets[0])
	for c in co.party.living():
		if co.gold >= FOOD + 20 and co.party.living().all(func(m): return m.gear.armour != ""):
			Gear.improve(co, c)


func _night(c) -> void:
	if c.talk.talking:
		c.talk.auto_answer(nights % 2)
	elif c.state == "task":
		var list: Array = c.cards.list
		var best := list.size() - 1                      # (sleep)
		if OS.has_environment("DW_CARELESS"):            # nobody watches, big fire, demons everywhere
			main.company.flags["alert"] = 2
			c.choose(best)
			return
		for i in list.size():
			if c.Camp.good(c.asked(), list[i].id):
				best = i
				break
		c.choose(best)
	elif c.state == "fire":
		_shot("camp_%d" % nights)
		c.choose(0 if OS.has_environment("DW_CARELESS") else nights % 2)
	elif c.state in ["attack", "morning"]:
		nights += 1
		attacks += 1 if c.state == "attack" else 0
		c.leave()


# The Abyss: these squares in this order, looking at everything once, then up again. Rescue Mulu,
# lift all three bars, beat both bosses.
# DW_LEG=1: floor 1 only, by a party of level 6; DW_LEG=2: floor 2 only, by one of level 10.
var TOUR: Array = WHOLE.duplicate()
const WHOLE := [65, 67, 60, 57, 47, 41, 43, 42, 50, 43, 35, 101, 102, 87, 79, 71, 73, 74, 77, 84, 98, 101, 66]
# Whatever was found goes to the first one it fits who has room for it.
var dressed := 0
var revived := 0
func _dress() -> void:
	var co = main.company
	for id in co.stash.duplicate():
		for c in co.party.members:
			for sl in ["armour", "t1", "t2"]:
				if id in co.stash and c.gear[sl] == "" and Gear.wear(co, c, sl, id):
					dressed += 1


var tour := 0
var walked_squares := 0
var last_cell := -1
var looked_at := {}
var lab_gold := 0
var bag := 0
var drowned := false                # the torch was put out once
var mage := false

func _laby(dt: float) -> void:
	if _guide():
		return
	v_t += dt
	var v = main.screen
	if v == null or not is_instance_valid(v):
		return
	if v.get("cast") != null:            # Ulric at the stair, on the way out
		_story(dt)
		return
	if v.get("rules") != null:
		if v.rules.snuffed and not drowned:
			drowned = true
			_shot("laby_snuffed")
		if v.rules.round_no == 1 and v.state == "menu":
			_shot("laby_fight_%d" % main.company.flags.lab.cell)
		_battle()
		if main.menu.is_open:
			return
		return
	Engine.time_scale = 1.8 * pace if show else 4.0
	if v.get("leader") == null or v._t < 0.5 or v_t < 0.3 or v.offset != Vector2.ZERO or v.scale != Vector2.ONE:
		return
	if v.talk.talking:
		if turned != v.talk.pages:
			turned = v.talk.pages
			if not show:
				v.talk.page = v.talk.pages.size() - 1
			v.talk._layout()
			v.talk.typed = 999.0
			v_t = _hold(0.1, 2.2)
			return
		if v.talk.page < v.talk.pages.size() - 1:
			v.talk.advance()
			v.talk.typed = 999.0
			v_t = _hold(0.1, 2.2)
			return
		shots += 1
		_shot("laby_talk_%02d" % shots)
		v_t = 0.0
		v.talk.auto_answer(0)
		return
	if v.leaving or v.goal_x >= 0.0:
		return
	if v.get("lab") == null:                            # at the gate in the city
		if trip and went and not main.company.flags.get("lab", {}).get("on", false):
			_trip_over()
			return
		if mage or tour >= TOUR.size():
			lab_gold = main.company.gold - gold0
			var fl: Dictionary = main.company.flags
			var why := ""
			if lab_gold != bag or bag <= 0:
				why = "gold %d, bag %d" % [lab_gold, bag]
			elif fl.get("lab_two", false) == (OS.get_environment("DW_LEG") == "1") or not fl.get("lab_mother", false) or fl.get("lab_bars", []).size() != (1 if OS.get_environment("DW_LEG") == "1" else 2) or fl.get("lab_mulu", false) != fl.get("lab_two", false):
				why = "bosses, bars or Mulu %s" % [fl.get("lab_bars", [])]
			elif fl.lab.on or main.company.flags.met.size() < 5:
				why = "not out"
			print("SHOWCASE DONE" if show else "RESULT: " + ("OK" if why == "" else "FAIL " + why), " laby: %d dead, %d squares walked, %d seen, %d fights, %d lost, gold %d, torches left %d, snuffed %s, found %d and wearing %d, hp %s" % [main.company.party.the_dead().size(), walked_squares, v.Laby.seen(main.company).size(), fights + roads, lost, lab_gold, main.company.party.supplies.torches, drowned, main.company.stash.size() + dressed, dressed, main.company.party.members.map(func(c): return "%d/%d" % [c.hp, c.max_hp()])])
			_shot("laby_out")
			step = 99
			if not show:
				get_tree().quit(0 if why == "" else 1)
			return
		gold0 = main.company.gold
		v.speak("labyrinth")
		return
	went = true
	var l: Dictionary = v.L.run(main.company)
	_dress()
	bag = l.bag
	if OS.has_environment("DW_BOSSES") and v.danger.is_empty():
		if 73 in l.done:
			print("SHOWCASE DONE both bosses, %d fights, %d lost" % [fights + roads, lost])
			step = 99
			return
		if 42 in l.done:                    # on to the second one: stronger, better dressed, on the way to Mulu
			for c in main.company.party.members:
				Growth.catch_up(c, 10)
				Growth.auto(c)
				c.gear.weapon = 2
				c.gear.armour = {"light": "vestment", "medium": "frontier", "heavy": "siege"}[c.armour]
				c.gear.t1 = "horn"
				c.restore()
			main.company.party.supplies.merge({"torches": 14, "medicine": 12}, true)
			_to_boss(72, [73, 74])
			return
	if v.part != last_cell:
		last_cell = v.part
		walked_squares += 1
		_shot("laby_%02d_%d" % [walked_squares, v.part])
		print("square %d: %d (tour %d of %d, torch %d) dead %d hp %s medicine %d" % [walked_squares, v.part, tour, TOUR.size(), l.torch, main.company.party.the_dead().size(), main.company.party.members.map(func(c): return int(100 * c.hp / c.max_hp())), main.company.party.supplies.medicine])
		v_t = _hold(0.0, 0.7)
		return
	if l.torch == 0 and int(main.company.party.supplies.torches) > 0 and v.danger.is_empty():
		v.torch()
		v_t = 0.0
		return
	var p = main.company.party
	while p.stage("thirst") > 0 and p.drink():
		pass
	while p.stage("hunger") > 0 and p.eat():
		pass
	if v.part == 79 and not has_meta("bigmap"):
		if v.large == null:
			v.show_map()
			v_t = _hold(0.2, 3.0)
			return
		set_meta("bigmap", true)
		_shot("laby_map")
		v.show_map()
		return
	if v.danger.is_empty():
		for id in v.people:                                 # every kind of thing is looked at once
			var k: String = id if not id in ["chest", "adv", "mark"] else "%s%d" % [id, v.part]
			if id == "mage":
				if not looked_at.has("mage%d" % v.part):
					looked_at["mage%d" % v.part] = true
					v.talk.open(v.people.mage, "The Unbound Tome", v.L.MAGE if v.part == v.L.GATE else v.L.MAGE_DEEP, [], Callable())
					return
				continue
			if not (id in ["north", "up"] or (id == "down" and v.part != v.L.DEEP_GATE)) and not looked_at.has(k):
				looked_at[k] = true
				v._tap(v.people[id].get_global_transform().origin + Vector2(0, -20))
				if v.goal_id == "":
					v.speak(id)
				return
		p.wounded().map(p.use_medicine)
	# Two dead, or beaten twice: a careful player turns round and carries them up.
	if trip and TOUR != [66] and (p.the_dead().size() >= 2 or lost - _kept[1] >= 2):
		TOUR = [66]
		tour = 0
	while tour < TOUR.size() and v.part == TOUR[tour]:
		tour += 1
	if tour >= TOUR.size():
		v.speak("up")
		return
	var on := _towards(v, TOUR[tour])
	if on in ["up", "down"]:
		v.speak(on)
	else:
		v.move(on)
	v_t = 0.0


# DW_BOSSES=1 (with DW_FROM=laby DW_LEG=1): only the two bosses, each from the room before it.
func _to_boss(room: int, way: Array) -> void:
	TOUR = way
	tour = 0
	went = true
	main.Laby.begin(main.company)
	main.Laby.run(main.company).cell = room
	main._below(room, -1)
	v_t = 0.0


# The first step of the shortest way there. The bar counts as open from the north.
func _towards(v, goal: int) -> String:
	var from := {v.part: ""}
	var line: Array = [v.part]
	while not line.is_empty():
		var c: int = line.pop_front()
		for d in v.L.DIRS:
			var n: int = c + v.L.DIRS[d]
			var k: String = v.L.way(c, d)
			if k == "" or from.has(n) or (k == "=" and d == "n" and not v.L.unbarred(main.company, c, d)):
				continue
			from[n] = d if c == v.part else from[c]
			if n == goal:
				return from[n]
			line.append(n)
		for down in [true, false]:                          # and the steps between the floors
			var n: int = v.L.steps(main.company, c, down)
			if n >= 0 and not from.has(n):
				from[n] = ("down" if down else "up") if c == v.part else from[c]
				if n == goal:
					return from[n]
				line.append(n)
	return ""


# The leader died: the same fight again, and after three times (in the Abyss two) back in time.
func _dead() -> bool:
	if not main.menu.is_open or main.menu.title_l.text != "You are dead":
		return false
	var fl: Dictionary = main.company.flags
	var below: bool = fl.get("lab", {}).get("on", false)
	lost += 1
	lost_out += 1 if below or fl.get("on_map", false) else 0
	tries += 1
	print("dead (%s): %s, on the map at %s, needs %s, %s" % [fl.get("deaths", 1), "Abyss %d" % fl.lab.cell if below else fl.get("stage", ""), fl.get("map_at", "-"), main.company.party.needs, main.company.party.members.map(func(c): return "%s %d" % [c.cls, c.level])])
	if (below or fl.get("on_map", false)) and lost > 40 and not show:
		print("RESULT: FAIL too hard: died %d times" % lost)
		get_tree().quit(1)
	var back: bool = main.menu.options.size() > 1 and tries >= (2 if below else 3)
	if back:
		tries = 0
		more = 3                        # hunt before the next try
		tour = 0                        # in the Abyss the gates are shut again: walk from the start
		last_cell = -1
		looked_at.clear()
	main.menu.choose(1 if back else 0)
	return true


var lost_out := 0                   # of those lost: on the war map and in the Abyss, which "fights" does not count
var tries := 0                      # deaths since we last went back

# A real battle: the first turn is played with the keys, then it plays itself, faster.
func _battle() -> void:
	var b = main.screen
	if seen != b.get_instance_id():
		seen = b.get_instance_id()
		if main.company.flags.get("on_map", false):
			roads += 1
		elif main.quest.is_empty():      # (the guild's quests may be done or not)
			fights += 1
		by_hand = 0
		return
	if b.auto:
		return
	if show and b._t < 2.0 and not b.auto:                 # look at the battlefield first
		return
	# By hand: look at the pack, go back, open the skills, use the first that can be aimed.
	by_hand += 1
	if by_hand % 4 != 0:                 # one frame for the picture, then a key
		return
	match b.state:
		"read":                             # a lesson: only read it
			_shot("fight_%d_lesson" % fights)
			_key(KEY_ENTER)
		"menu":
			_shot("fight_%d_menu" % fights)
			if b.teach != null and b.teach.now.has("must") and not b.teach.tried:      # only this card is open
				_key(KEY_ENTER)
				return
			if b.teach != null and b.cards.list.any(func(c): return c.get("sub", "") == "later"):
				_key(KEY_1)
				return
			_key(KEY_1 if fights % 2 == 0 else (KEY_2 if looked == fights or not b.cards.list[2].get("ok", true) else KEY_3))      # an empty pack does not open
		"items":
			looked = fights
			_shot("fight_%d_items" % fights)
			_key(KEY_ENTER if b.teach != null and b.teach.now.get("id", "") == "cure" else KEY_ESCAPE)
		"skills":
			_shot("fight_%d_skills" % fights)
			if b.teach != null and b.teach.now.get("id", "") == "buff":      # the lit one is a buff, and only those are open
				_key(KEY_ENTER)
			elif b.cards.list[1].ok:
				_key(KEY_2)
			else:                               # too dear: go back and defend instead
				b._back()
				b._choose(3)
				b.auto = true
		"target":
			_shot("fight_%d_target" % fights)
			_key(KEY_ENTER)
			b.auto = true
		"wait":
			if looked == fights and by_hand > 30:      # a skill without a target
				b.auto = true
	if b.auto:
		Engine.time_scale = (1.8 if plain else 2.5) * pace if show else 5.0


# Says where it is stuck if nothing has changed for a long time.
var _last := ""
var _still := 0
func _watch() -> void:
	var v = main.screen
	var now := "step %d stories %s fights %d places %d" % [step, stories, fights + roads, place]
	if v != null and is_instance_valid(v):
		now += " screen %s" % v.get_script().resource_path.get_file()
		if v.get("rules") != null:
			now += " round %d state %s" % [v.rules.round_no, v.state]
		if v.get("talk") != null:
			now += " part %s talking %s goal %s x %s leaving %s paused %s offset %s" % [v.get("part"), v.talk.speaker if v.talk.talking else "-", v.get("goal_id"), v.get("goal_x"), v.get("leaving"), get_tree().paused, v.offset]
	if v != null and is_instance_valid(v) and v.has_method("at"):      # on the war map: where we are, and the hour of the night
		now += " at %s rests %d hunts %d homes %d rations %s camp %s banner %s" % [v.at(), rests, hunts, homes, main.company.party.supplies.rations, v.camp != null and is_instance_valid(v.camp), v._banner.round()]
	if OS.has_environment("DW_LOG") and now != _last:
		print(now)
	_still = _still + 1 if now == _last else 0
	_last = now
	if _still == 1500 and not show:
		print("RESULT: FAIL stuck: ", now)
		get_tree().quit(1)


func _key(k: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	Input.parse_input_event(e)


# A scripted scene: photograph every line, then go on.
func _story(dt: float) -> void:
	Engine.time_scale = 1.8 * pace if show else 3.0
	v_t += dt
	var v = main.screen
	if v.script_id == OS.get_environment("DW_TO"):      # played as far as asked
		var ok: bool = stories == TALES.slice(TALES.find(FIRST[OS.get_environment("DW_FROM")]), TALES.find(v.script_id))
		print("RESULT: ", "OK" if ok else "FAIL story scenes: %s" % [stories], ", %d fights, %d lost" % [fights, lost])
		get_tree().quit(0 if ok else 1)
		return
	if not v.script_id in stories and not v.script_id.begins_with("m_") and not v.script_id.begins_with("d_") and not v.script_id.begins_with("r_") and not v.script_id.substr(0, 2) in ["j_", "f_", "b_"]:
		stories += [] if v.script_id.begins_with("q_") or v.script_id.begins_with("e_") else [v.script_id]      # (the guild's quests may be done or not)
	if not v.talk.talking or v_t < 0.2:
		return
	if turned != v.talk.pages:
		turned = v.talk.pages
		v.talk.page = v.talk.pages.size() - 1
		v.talk._layout()
		v.talk.typed = 999.0
		v_t = _hold(0.05, 1.9)
		return
	shots += 1
	_shot("story_%02d_%s" % [shots, v.script_id])
	v_t = 0.0
	v.talk.auto_answer(mini(int(OS.get_environment("DW_CHOICE")), maxi(0, v.talk.options.size() - 1)))


func _shot(n: String) -> void:
	if OS.has_environment("DW_SHOTS"):
		RenderingServer.force_draw(false)      # a hidden window stops drawing; make it draw now
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DW_SHOTS").path_join(n + ".png"))


func _finish() -> void:
	var co = CompanyS.load_saved()
	var why := ""
	var fell: bool = "black" in stories and not "knight_rises" in stories      # the Black Knight won the first round: the gods come at once
	if co == null:
		why = "no save"
	elif not co.party.members.size() in [1 + Cfg.COMPANIONS_MAX, Cfg.PARTY_MAX]:
		why = "party size %d" % co.party.members.size()
	elif village_why != "":
		why = village_why
	elif int(co.flags.get("prep", -1)) != int(OS.get_environment("DW_CHOICE")):
		why = "the elder's choice was not saved"
	elif not [8, 9, 10].all(func(r): return r in rooms) or not paid or not has_meta("night"):
		why = "rooms %s, paid %s" % [rooms, paid]
	elif OS.get_environment("DW_FROM") in ["", "trek"] and meals == 0:
		why = "nobody ate or drank on the road"
	elif streets != 8:
		why = "walked %d streets of the city" % streets
	elif stories != TALES.slice(TALES.find(FIRST[OS.get_environment("DW_FROM")])).filter(func(t): return not (fell and t in ["knight_rises", "the_fall"])):
		why = "story scenes: %s" % [stories]
	elif not fell and fights - (lost - lost_out) != FOUGHT[OS.get_environment("DW_FROM")] or co.flags.beaten.size() != 3:
		why = "%d fights, %d lost" % [fights, lost]
	elif not co.flags.get("act1_won", false) or co.flags.map_won.size() != 15:
		why = "the act was not won: %s" % [co.flags.get("map_won", [])]
	elif not co.flags.get("act1_ended", false):
		why = "the act did not end"
	elif not battle_ok:
		why = "battle scene is missing fighters"
	elif co.party.leader() == null or co.party.leader().name != hero:
		why = "leader missing"
	else:
		var first = main.screen.company.party.members[0]
		if co.party.row_of(co.party.find(first.id)) == first.default_row():
			why = "row swap not saved"
	print("gear: ", co.party.members.map(func(c): return [c.cls, c.level, c.gear.values()]))
	print("called back: %d, hunts: %d, levels %s, weapons %s" % [revived, hunts, co.party.members.map(func(c): return c.level), co.party.members.map(func(c): return int(c.gear.weapon))])
	print("RESULT: ", "OK" if why == "" else "FAIL " + why, " (map: %d fights, %d rests, %d trips home, %d nights, %d attacks; bounties %d, gold %d, iron %d, found %d, smithy pages %d)" % [roads, rests, homes, nights, attacks, earned, main.company.gold, main.company.iron, dressed + main.company.stash.size(), ["buy", "improve", "sell", "wear"].filter(func(t): return has_meta("smith_" + t)).size()])
	get_tree().quit(0 if why == "" else 1)
