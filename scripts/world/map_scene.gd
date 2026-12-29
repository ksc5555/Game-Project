extends CanvasLayer
# The war map of Act 1 (GDD 6.2, 6.4): the painted Borderlands, a mark on every place, the roads,
# and the company's banner that slides along them.
#
#   arrows / tap    choose a place          Enter / E / tap again   go there (or in, or rest)
#   M / Esc / the button at the top   back to the city, when the map was opened inside it
#   H  hunt (at a place already won)      I  pack         C  company
# Places and rules of the roads: scripts/data/missions.gd. Every road eats a ration each
# (party_state.gd road()); patrolled ones can end in an ambush. main.gd plays what happens there.
# company.flags: map_at, map_from (the place before), map_goal (still on the way to), map_won, alert.

signal city
signal arrived(id: String)
signal ambush(foes: Array)
signal meet(id: String)             # somebody comes along the road
signal hunt(foes: Array, place: String)     # the company goes looking for them
signal night_attack(foes: Array, place: String)
signal quest(id: String)            # somebody from the guild waits here (scripts/data/guild.gd)
signal company_wanted

const UI = preload("res://scripts/ui/ui_theme.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Guild = preload("res://scripts/data/guild.gd")
const Bounties = preload("res://scripts/data/bounties.gd")
const M = preload("res://scripts/data/missions.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Meetings = preload("res://scripts/data/meetings.gd")
const Sound = preload("res://scripts/core/sound.gd")
const NeedsS = preload("res://scripts/ui/needs_bar.gd")
const CardsS = preload("res://scripts/ui/cards.gd")
const GearS = preload("res://scripts/ui/gear_screen.gd")
const OrderS = preload("res://scripts/ui/order.gd")
const Advice = preload("res://scripts/data/advice.gd")
const PackS = preload("res://scripts/ui/pack.gd")
const QuestLogS = preload("res://scripts/ui/quest_log.gd")
const LevelS = preload("res://scripts/ui/level_up.gd")
const CampS = preload("res://scripts/world/camp_scene.gd")
const VIEW := Vector2(640, 360)
const ART := Vector2(688, 384)
const PANEL_Y := 284.0
const HUNT := Rect2(138, PANEL_Y + 44, 314, 24)       # the hunt button
const BACK := Rect2(8, 44, 116, 18)
const MARKS := [Vector2(586, 78), Vector2(586, 79), Vector2(586, 80), Vector2(587, 80), Vector2(588, 80), Vector2(596, 77), Vector2(596, 90), Vector2(596, 91), Vector2(597, 80), Vector2(597, 88), Vector2(597, 89), Vector2(597, 90), Vector2(597, 91), Vector2(598, 78), Vector2(598, 89), Vector2(599, 82), Vector2(600, 73), Vector2(600, 74), Vector2(600, 75), Vector2(600, 77), Vector2(607, 80), Vector2(607, 81), Vector2(608, 78), Vector2(608, 79), Vector2(608, 80), Vector2(608, 81), Vector2(609, 79)]      # the red marks of the summoning stones in the painting
const MIST := preload("res://assets/sprites/warmap/mist.png")
const CELLS := Vector2i(172, 96)    # the mist is kept in cells of 4 px
const PASS := Vector2(393, 264)      # the road into the southern mountains, where Act 2 begins
const SPEED := 70.0                 # px of road per second
const OPEN := Color(0.94, 0.78, 0.45)
const DONE := Color(0.62, 0.72, 0.45)
const SHUT := Color(0.42, 0.38, 0.35)
const EVIL := Color(0.82, 0.24, 0.18)

var company
var pick := M.START
var home := Callable()              # opened from inside the city, and we have not left yet
var going := false                  # the banner is on the road
var marks: Node2D                   # moves with the map
var hud: Node2D
var needs
var cards
var pack
var camp
var _map: Sprite2D
var _root: Node2D
var _banner := Vector2.ZERO
var _t := 0.0
var _drawn := 0.0                   # seconds since the marks were painted


######################################### Setup ##############################################

func open(co, words := []) -> void:
	layer = 2
	company = co
	Sound.place("map")
	UI.veil(self, Color.BLACK)
	_root = Node2D.new()
	_root.position = UI.centred(self, VIEW)
	add_child(_root)
	_map = Sprite2D.new()
	_map.texture = load("res://assets/sprites/warmap/borderlands.png")
	_map.centered = false
	_root.add_child(_map)
	marks = Node2D.new()
	marks.draw.connect(_draw_marks)
	_make_mist()
	_map.add_child(marks)
	hud = Node2D.new()
	hud.draw.connect(_draw_hud)
	_root.add_child(hud)
	needs = NeedsS.new()
	needs.party = company.party
	hud.add_child(needs)
	cards = CardsS.new()
	cards.position = Vector2(464, PANEL_Y + 8.0)
	cards.width = 166.0
	cards.max_card = 166.0
	hud.add_child(cards)
	_banner = M.NODES[at()].at
	pick = at()
	_map.position = _pan()
	var goal: String = company.flags.get("map_goal", "")
	if goal != "":                      # an ambush stopped us on the way
		pick = goal
		_travel(goal)
	else:
		_next_pick()
	_fill()
	needs.say(words)


func at() -> String:
	return company.flags.get("map_at", M.START)


# Start on the first place that can be done now.
func _next_pick() -> void:
	if at() != M.START and not at() in M.won(company):      # we stand before it
		pick = at()
		return
	var main_: String = Advice.place(company)
	if main_ != "":
		var to: Array = M.way(company, at(), main_)
		pick = at() if to.is_empty() else to[-1]
		return
	for id in M.edge(company) + M.seen(company):
		if id != M.START and not id in M.won(company):
			pick = id
			return


# The map is larger than the screen: it slides so the chosen place is never under the panel.
func _pan() -> Vector2:
	var p: Vector2 = _banner if going else M.NODES[pick].at
	return Vector2(clampf(320.0 - p.x, VIEW.x - ART.x, 0.0), clampf(150.0 - p.y, PANEL_Y + 4.0 - ART.y, 0.0))


func _process(dt: float) -> void:
	if company == null:
		return
	_t += dt
	_map.position = _map.position.lerp(_pan(), minf(1.0, dt * 4.0))
	needs.gold = company.gold
	_drawn += dt
	if going or _drawn > 0.1:           # the lit places only breathe slowly
		_drawn = 0.0
		marks.queue_redraw()
	if _t > 0.9 and not going and not company.risen.is_empty():
		open_levels()


######################################### Travel #############################################

# Short guarded roads ("safe") cost no meal.
func rations(goal: String) -> int:
	var from := at()
	var meals := 0
	for id in M.path(company, from, goal):
		meals += 0 if M.road(from, id)[0] == "safe" else 1
		from = id
	return meals * company.party.ration_cost()


# How we would feel at the end of the way: "" or, for example, "tired and thirsty".
func on_arrival(goal: String) -> String:
	var n: Dictionary = company.party.needs.duplicate()
	var from := at()
	var food := int(company.party.supplies.rations)
	for id in M.path(company, from, goal):
		var kind: String = M.road(from, id)[0]
		var add: Dictionary = Cfg.WALK_NEEDS.forest if kind == "safe" else Cfg.ROAD_NEEDS
		for k in add:
			n[k] = float(n[k]) + float(add[k])
		if kind != "safe" and food >= company.party.ration_cost():
			food -= company.party.ration_cost()
			for k in Cfg.RATION_EASES:
				n[k] = maxf(0.0, float(n[k]) - float(Cfg.RATION_EASES[k]))
		n.tiredness += M.HARD_ROAD if kind == "hazardous" else 0.0
		from = id
	var words: Array = []
	for k in ["tiredness", "thirst", "hunger"]:
		var limit: Array = Cfg.NEEDS[k].at
		if float(n[k]) >= float(limit[0]):
			words.append(Cfg.NEEDS[k].stages[2 if float(n[k]) >= float(limit[1]) else 1].to_lower())
	return "" if words.is_empty() else (words[0] if words.size() == 1 else ", ".join(words.slice(0, -1)) + " and " + words[-1])


# What Enter does with the chosen place: "go", "in", "quest", "rest" or "" (nothing).
func action() -> String:
	if pick == at():
		if pick == M.START:
			return "in"
		if not pick in M.won(company):      # standing before it (the game was closed here)
			return "go"
		if Guild.at(company, pick) != "":
			return "quest"
		return "rest" if M.NODES[pick].get("rest", false) and pick in M.won(company) else ""
	return "go"


func act() -> void:
	if going:
		return
	match action():
		"in":
			going = true
			city.emit()
		"rest":
			_rest()
		"quest":
			going = true
			quest.emit(Guild.at(company, pick))
		"go":
			company.flags["map_goal"] = pick
			_travel(pick)


# Along every road to the goal. Emits arrived / city, or ambush on the way. People only meet us at the place we chose.
func _travel(goal: String) -> void:
	var chosen := goal
	home = Callable()
	going = true
	Sound.ui("ui_pick")
	cards.visible = false
	hud.queue_redraw()
	for id in M.path(company, at(), goal):
		var r: Array = M.road(at(), id)
		for k in r[1].size() - 1:
			var tw := create_tween()
			tw.tween_property(self, "_banner", r[1][k + 1], r[1][k].distance_to(r[1][k + 1]) / SPEED)
			if not id in M.seen(company):       # the mist opens in front of us
				tw.parallel().tween_method(func(_x): _wipe(_banner, 7.0), 0.0, 1.0, r[1][k].distance_to(r[1][k + 1]) / SPEED)
			await tw.finished
		var notes: Array = company.party.walked("forest") if r[0] == "safe" else company.party.road()
		if r[0] != "safe":
			for c in company.party.living():
				c.lose_mind(Cfg.MIND_LOSS.hard_road if r[0] == "hazardous" else Cfg.MIND_LOSS.road)
		if r[0] == "hazardous":
			company.party.ease_need("tiredness", -M.HARD_ROAD)
		company.flags["map_from"] = at()
		var found: bool = not id in M.seen(company)
		company.flags["map_at"] = id
		if found:                           # we stop before it, look at it, and decide
			company.flags["map_seen"] = company.flags.get("map_seen", []) + [id]
			company.flags["map_goal"] = ""
			goal = id
			pick = id
			_wipe(M.NODES[id].at, 13.0)
		company.save()
		needs.say(notes)
		if r[0] == "patrolled" and randf() < M.AMBUSH[M.alert(company)]:
			if not Meetings.did(company, "sent_back") or Meetings.did(company, "warned"):
				ambush.emit(M.roamers(id).pick_random())
				return
			company.flags["deeds"] = company.flags.deeds + ["warned"]
			company.save()
			notes.append("The young soldier you sent back has left us a sign: demons are waiting here! We went around them.")
			needs.say(notes)
		var who: String = Meetings.pick(company, M.side(id)) if id == chosen and id != M.START else ""
		if who != "":
			meet.emit(who)
			return
		if found:
			needs.say(["Found: %s." % M.NODES[id].name])
			going = false
			_fill()
			return
	company.flags["map_goal"] = ""
	if goal == M.START:
		city.emit()
	elif goal in M.won(company):
		going = false
		_fill()
	else:
		arrived.emit(goal)


# A night by the fire: at a place that is ours (free and safe), or anywhere with a camp kit.
func _rest() -> void:
	_camp(false, true)


# Look for demons around a place that is ours. It takes a day: food, water and strength, like a road.
func go_hunting() -> void:
	if going or pick != at() or not M.hunting(company, at()):
		return
	going = true
	company.party.road()
	company.party.ease_need("tiredness", -M.HARD_ROAD)
	company.save()
	hunt.emit(M.roamers(at()).pick_random(), M.NODES[at()].place)


func _camp(kit: bool, safe: bool) -> void:
	if at() == M.START:
		return
	camp = CampS.new()
	add_child(camp)
	camp.done.connect(func():
		company.keep("the morning by the fire")
		company.save()
		needs.say(["Morning. Alert: %s." % M.ALERTS[M.alert(company)].to_lower()])
		_fill())
	camp.attacked.connect(func(): night_attack.emit(M.roamers(at()).pick_random(), M.NODES[at()].place))
	camp.open(company, M.NODES[at()].place, kit, safe)


######################################### Drawing ############################################

func _fill() -> void:
	var a := action()
	var roads: int = M.path(company, at(), pick).size()
	var c := {}
	match a:
		"go":
			c = {"icon": UI.icon("sword" if not pick in M.won(company) and M.NODES[pick].has("foes") else "tent"), "title": "Set out", "sub": "%d road%s" % [roads, "" if roads == 1 else "s"],
				"text": "Eats %d of %d rations." % [rations(pick), company.party.supplies.rations] if rations(pick) > 0 else ("A short, guarded road." if roads == 1 else "All these roads are guarded.") + " No rations needed."}
			if int(company.party.supplies.rations) < rations(pick):
				c.sub_col = UI.BAD_COL
			if not pick in M.seen(company):
				c.title = "Explore"
			if pick == at():                # we stand before it
				c.title = "Go in"
				c.sub = UI.cap(M.NODES[pick].kind)
				c.text = "Or choose another road."
			var worn := on_arrival(pick)
			if worn != "" and not pick in M.won(company) and M.NODES[pick].has("foes"):      # a fight waits there
				c.text = "We would arrive %s. Rest and drink on the way." % worn
				c.sub = "%d roads, %d rations" % [roads, rations(pick)]
		"in":
			c = {"icon": UI.icon("tent"), "title": "Back to the city" if home.is_valid() else "Enter the city", "text": "Shop, guild, tavern, healers."}
		"quest":
			c = {"icon": UI.icon("sword"), "title": company.Doubles.tell(company, Guild.QUESTS[Guild.at(company, pick)].card), "sub": "a hard fight", "text": "Hold out for %d rounds." % Guild.QUESTS[Guild.at(company, pick)].hold}
		"rest":
			c = {"icon": UI.icon("moon"), "title": "Rest here", "sub": "%d rations" % company.party.ration_cost(), "text": "Health and calm return. The alert falls."}
		_:
			c = {"title": "We are here" if pick == at() else "Not yet", "text": "", "ok": false}
	cards.show_cards([c], 0)
	cards.visible = not going
	hud.queue_redraw()


func _colour(id: String) -> Color:
	if id == M.START or id in M.won(company):
		return DONE
	if not id in M.seen(company):
		return SHUT
	return EVIL if id == M.BOSS else OPEN


func _draw_marks() -> void:
	var known_ := M.seen(company)
	var edge_ := M.edge(company)
	var dots: Array = []                # where a dot already is: roads share a part of the way
	var ways: Array = M.roads(company)
	ways.sort_custom(func(a, b): return int(a[0] in known_ and a[1] in known_) > int(b[0] in known_ and b[1] in known_))
	for r in ways:
		var pts: Array = [M.NODES[r[0]].at] + r[3] + [M.NODES[r[1]].at]
		if not r[0] in known_ and not r[1] in known_:
			continue
		var known: bool = r[0] in known_ and r[1] in known_
		var col: Color = {"safe": Color(0.75, 0.78, 0.5), "patrolled": Color(0.88, 0.72, 0.46), "hazardous": Color(0.78, 0.45, 0.32)}[r[2]]
		col.a = 0.9 if known else 0.3
		var rest := 0.0
		for k in pts.size() - 1:        # dots, evenly along the whole road
			var len_: float = pts[k].distance_to(pts[k + 1])
			while rest < len_:
				var p: Vector2 = pts[k].lerp(pts[k + 1], rest / len_).round()
				rest += 7.0
				if dots.any(func(d): return d.distance_squared_to(p) < 30.0):
					continue
				dots.append(p)
				marks.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(0.05, 0.04, 0.04, col.a * 0.7))
				marks.draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), col)
			rest -= len_
	if company.flags.get("act1_won", false):      # the summoning stones are dark, and the snow lies on the pass
		for m in MARKS:
			marks.draw_rect(Rect2(m, Vector2.ONE), Color(0.17, 0.14, 0.13))
		_diamond(PASS, 8.0, Color(0.05, 0.04, 0.04, 0.95))
		_diamond(PASS, 6.0, Color(0.74, 0.8, 0.88))
		var sign_ := "To the Sect Lands: snowed shut"
		var at := PASS + Vector2(16, 0)
		marks.draw_rect(Rect2(at + Vector2(-3, -6), Vector2(UI.text_w(sign_, 8) + 6, 12)), Color(0.04, 0.03, 0.03, 0.72))
		UI.draw_text(marks, sign_, at + Vector2(0, 3), 8, Color(0.74, 0.8, 0.88))
	var taken: Array = []               # labels already written; a name that would cover one is left out
	for id in [pick] + (known_ + edge_).filter(func(k): return k != pick):
		var p: Vector2 = M.NODES[id].at
		var col := _colour(id)
		var on: bool = id == pick and not going
		var s := 6.0 + (1.5 + sin(_t * 4.0) if on else 0.0)
		if col == OPEN or col == EVIL:
			marks.draw_circle(p, s + 5.0, Color(col, 0.14 + 0.07 * sin(_t * 3.0)))
		_diamond(p, s + 2.0, Color(0.05, 0.04, 0.04, 0.95))
		_diamond(p, s, col)
		if not id in known_:                # somebody has to go and look
			_diamond(p, s + 3.0, UI.GOLD if on else Color(0.55, 0.46, 0.34))
			_diamond(p, s + 1.5, Color(0.1, 0.08, 0.07))
			UI.draw_text(marks, "?", p + Vector2(-10, 4), 10, UI.GOLD if on else UI.PARCHMENT, 20, 1)
			continue
		_diamond(p, s - 3.0, Color(0.1, 0.08, 0.07) if col != DONE or id == M.START else col.darkened(0.45))
		if on or col == OPEN or col == EVIL or id == M.START:
			var w := UI.text_w(M.NODES[id].name, 8)
			var q := Vector2(clampf(p.x - w / 2.0, 2.0 - _map.position.x, VIEW.x - 4.0 - w - _map.position.x), p.y + 19.0)
			if p.distance_to(_banner) > 20.0 and Rect2(q + Vector2(-3, -9), Vector2(w + 6, 12)).intersects(Rect2(_banner - Vector2(14, 57), Vector2(28, 57))):
				q.y = p.y - 13.0                # our banner stands in front of the name
			var box := Rect2(q + Vector2(-3, -9), Vector2(w + 6, 12))
			if taken.any(func(b): return b.intersects(box)):
				continue
			taken.append(box)
			marks.draw_rect(box, Color(0.04, 0.03, 0.03, 0.72))
			UI.draw_text(marks, M.NODES[id].name, q, 8, UI.GOLD if on else UI.PARCHMENT)
	var flag: Texture2D = preload("res://assets/sprites/warmap/nodes/party_banner.png")
	marks.draw_texture(flag, (_banner - Vector2(32, 57 + (absf(sin(_t * 9.0)) * 2.0 if going else 0.0))).round())


######################################### The Mist ###########################################

var _clear: Image                    # white = explored
var _clear_tex: ImageTexture

func _make_mist() -> void:
	_clear = Image.create(CELLS.x, CELLS.y, false, Image.FORMAT_L8)
	_clear_tex = ImageTexture.create_from_image(_clear)
	var known := M.seen(company)
	for id in known:
		_wipe(M.NODES[id].at, 22.0 if id == M.START else 13.0, false)
	for r in M.roads(company):
		if r[0] in known and r[1] in known:
			var pts: Array = M.road(r[0], r[1])[1]
			for k in pts.size() - 1:
				for i in int(pts[k].distance_to(pts[k + 1]) / 10.0) + 1:
					_wipe(pts[k].move_toward(pts[k + 1], i * 10.0), 7.0, false)
	_clear_tex.update(_clear)
	var fog := TextureRect.new()
	fog.texture = MIST
	fog.size = ART
	fog.stretch_mode = TextureRect.STRETCH_SCALE
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/world/war_mist.gdshader")
	mat.set_shader_parameter("clouds", preload("res://assets/sprites/warmap/mist_wisps.png"))
	mat.set_shader_parameter("clear", _clear_tex)
	fog.material = mat
	_map.add_child(fog)


# Opens the mist round a point of the map. r in cells: half of it is quite clear, then it thickens.
func _wipe(at_: Vector2, r: float, show_ := true) -> void:
	var c := at_ / 4.0
	for y in range(maxi(0, int(c.y - r)), mini(CELLS.y, int(c.y + r) + 1)):
		for x in range(maxi(0, int(c.x - r)), mini(CELLS.x, int(c.x + r) + 1)):
			var v := clampf(2.0 - 2.0 * Vector2(x, y).distance_to(c) / r, 0.0, 1.0)
			if v > _clear.get_pixel(x, y).r:
				_clear.set_pixel(x, y, Color(v, v, v))
	if show_:
		_clear_tex.update(_clear)


func _diamond(p: Vector2, s: float, col: Color) -> void:
	marks.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s), p + Vector2(-s, 0)]), col)


const Tracker = preload("res://scripts/ui/tracker.gd")

# The quest we follow, as in the streets.
func _track() -> void:
	var now: Dictionary = Advice.sign_(company)
	if not now.is_empty():
		Tracker.draw(hud, Vector2(636.0 - Tracker.W, 62), now.title, now.todo)


func _draw_hud() -> void:
	var n: Dictionary = M.NODES[pick]
	var done: bool = pick in M.won(company)
	UI.shade(hud, Rect2(0, 0, 640, 40), 0.75, 0.0)
	_track()
	hud.draw_rect(Rect2(0, -100, 640, 100), Color(UI.TRAY, 0.75))      # above it on a taller screen
	var al := M.alert(company)
	UI.draw_text(hud, "Alert: %s" % M.ALERTS[al], Vector2(0, 36), 8, [UI.DIM, UI.GOLD, UI.BAD_COL][al], 634, 2)
	var y := 47.0
	for id in Guild.open_(company):
		UI.draw_text(hud, company.Doubles.tell(company, Guild.QUESTS[id].note) + ("" if Guild.chosen(company, id) else " (quest is off)"), Vector2(0, y), 8, UI.GOLD if Guild.chosen(company, id) else UI.DIM, 634, 2)
		y += 10.0
	for b in Bounties.taken(company):      # the papers in the pocket
		UI.draw_text(hud, Bounties.line(b), Vector2(0, y), 8, DONE if Bounties.done(b) else UI.PARCHMENT, 634, 2)
		y += 10.0
	if home.is_valid():
		UI.draw_button(hud, BACK, "Back to the city")
	UI.draw_tray(hud, PANEL_Y)
	if not pick in M.seen(company):
		hud.draw_rect(Rect2(8, PANEL_Y + 2, 122, 70), UI.EDGE)
		hud.draw_texture_rect_region(MIST, Rect2(9, PANEL_Y + 3, 120, 68), Rect2(40, 40, 120, 68), Color(1.5, 1.5, 1.5, 1.0))
		UI.draw_text(hud, "?", Vector2(9, PANEL_Y + 47), 24, UI.DIM, 120, 1)
		UI.draw_text(hud, "Unexplored", Vector2(138, PANEL_Y + 14), 10, UI.GOLD)
		UI.draw_text(hud, "Nobody knows what waits here.", Vector2(138, PANEL_Y + 27), 8, UI.PARCHMENT)
		return
	var pic: Texture2D = _picture(n.place)
	hud.draw_rect(Rect2(8, PANEL_Y + 2, 122, 70), UI.EDGE)
	hud.draw_texture(pic, Vector2(9, PANEL_Y + 3))
	var x := 138.0
	UI.draw_text(hud, n.name, Vector2(x, PANEL_Y + 14), 10, UI.GOLD)
	UI.draw_text(hud, "Won" if done else UI.cap(n.kind), Vector2(x + UI.text_w(n.name, 10) + 8, PANEL_Y + 14), 8, DONE if done else UI.DIM)
	var text: String = "It is ours now." if done else M.goal(company, pick)
	var lines := UI.wrap(text, 8, 314.0)
	for k in mini(lines.size(), 2):
		UI.draw_text(hud, lines[k], Vector2(x, PANEL_Y + 27 + k * 10), 8, UI.PARCHMENT)
	if pick == M.START:
		return
	var we := Growth.company_level(company)
	if n.has("foes"):
		UI.draw_text(hud, "Demons: level %d      Current level: %d" % [M.level(pick), we], Vector2(0, PANEL_Y + 14), 8, UI.BAD_COL if M.level(pick) > we + 1 else (UI.GOLD if M.level(pick) > we else DONE), 452, 2)
	if done:
		if M.hunting(company, pick):
			var here: bool = pick == at()
			var r := HUNT
			UI.draw_panel(hud, r, UI.GOLD if here else UI.EDGE)
			hud.draw_texture(UI.icon("sword", true), r.position + Vector2(6, 4))
			UI.draw_text(hud, "Hunt the demons that still roam here" if here else "Demons still roam here. Go there to hunt them.", r.position + Vector2(28, 15), 9, UI.PARCHMENT if here else UI.DIM)
			if here:
				UI.draw_text(hud, "%d rations" % company.party.ration_cost(), r.position + Vector2(0, 15), 8, UI.DIM, r.size.x - 8, 2)
		return
	if not n.has("foes"):
		UI.draw_text(hud, "No demons here" + ("      %d gold" % n.gold if n.has("gold") else ""), Vector2(x, PANEL_Y + 61), 8, DONE)
		return
	for i in n.foes.size():
		var r := Rect2(x + i * 30.0, PANEL_Y + 44, 26, 26)
		UI.draw_panel(hud, r, Color(0.55, 0.16, 0.12), Color(0.2, 0.1, 0.09))
		var face := UI.portrait(Cfg.BATTLE_FOE_DIR + Skills.FOES[n.foes[i]].file + ".png")
		if face != null:
			hud.draw_texture_rect_region(face, r.grow(-1), Rect2(4, 1, 24, 24))
	var pay := "%d gold at the guild" % n.gold if int(n.get("gold", 0)) > 0 else ("paid by the guild" if n.has("paper") else "for ourselves")
	var px: float = x + n.foes.size() * 30.0 + 6
	UI.draw_text(hud, pay, Vector2(px, PANEL_Y + 61), 8, UI.GOLD)
	if n.get("dark", false):
		var none: bool = int(company.party.supplies.torches) < 1
		UI.draw_text(hud, "needs a torch" if none else "1 torch", Vector2(px + UI.text_w(pay, 8) + 16, PANEL_Y + 61), 8, UI.BAD_COL if none else UI.GOLD)


var _pics := {}
func _picture(place: String) -> Texture2D:
	if not _pics.has(place):
		_pics[place] = load("res://assets/sprites/warmap/places/%s.png" % place)
	return _pics[place]


######################################### Input ##############################################

func choose(id: String) -> void:
	pick = id
	_fill()


# The nearest place in that direction.
func _step(dir: Vector2) -> void:
	var best := ""
	var far := 1e9
	for id in M.seen(company) + M.edge(company):
		var d: Vector2 = M.NODES[id].at - M.NODES[pick].at
		var along := d.dot(dir)
		if id == pick or along <= 4.0:
			continue
		var cost := along + 2.2 * absf(d.dot(dir.orthogonal()))
		if cost < far:
			far = cost
			best = id
	if best != "":
		choose(best)


# Back to the street where the map was opened.
func back() -> void:
	if home.is_valid() and not going:
		going = true
		city.emit()


func open_gear() -> void:
	pack = GearS.new()
	add_child(pack)
	pack.open(company)
	pack.closed.connect(_fill)


func open_order() -> void:
	if company.party.members.size() < 2:
		return
	pack = OrderS.new()
	add_child(pack)
	pack.open(company)
	pack.closed.connect(_fill)


func open_levels() -> void:
	if LevelS.waiting(company).is_empty():
		company.risen = {}
		return
	pack = LevelS.new()
	add_child(pack)
	pack.open(company)
	pack.closed.connect(_fill)


func open_quests() -> void:
	pack = QuestLogS.new()
	add_child(pack)
	pack.open(company)


func open_pack() -> void:
	if going:
		return
	pack = PackS.new()
	add_child(pack)
	pack.open(company, at() != M.START)
	pack.closed.connect(_fill)
	pack.camp.connect(func(): _camp(true, at() in M.won(company) and M.NODES[at()].get("rest", false)))


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or going or company == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tap(event.position - _root.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_LEFT, KEY_A:
				_step(Vector2.LEFT)
			KEY_RIGHT, KEY_D:
				_step(Vector2.RIGHT)
			KEY_UP, KEY_W:
				_step(Vector2.UP)
			KEY_DOWN, KEY_S:
				_step(Vector2.DOWN)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
				act()
			KEY_M, KEY_ESCAPE when home.is_valid():
				back()
			KEY_H:
				go_hunting()
			KEY_I:
				open_pack()
			KEY_G:
				open_gear()
			KEY_Q:
				open_quests()
			KEY_F when not event.is_command_or_control_pressed():
				open_order()
			KEY_L:
				open_levels()
			KEY_C:
				company.save()
				company_wanted.emit()
			_:
				return
	else:
		return
	get_viewport().set_input_as_handled()


func _tap(p: Vector2) -> void:
	if needs.rise().has_point(p):
		open_levels()
		return
	if home.is_valid() and BACK.has_point(p):
		back()
		return
	if needs.order().has_point(p):
		open_order()
		return
	if needs.book().has_point(p):
		open_quests()
		return
	if needs.rect().has_point(p):
		open_pack()
		return
	if p.y >= PANEL_Y:
		if cards.at(p - cards.position) >= 0:
			act()
		elif HUNT.has_point(p):
			go_hunting()
		return
	for id in M.seen(company) + M.edge(company):
		if (M.NODES[id].at + _map.position).distance_to(p) < 16.0:
			if id == pick:
				act()
			else:
				choose(id)
			return
