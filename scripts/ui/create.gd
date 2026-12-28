extends CanvasLayer
# Character creation (GDD 2.3), one choice on each page:
#   race    the five peoples side by side; below, who they are and what they are good at
#   class   only the classes of that race, and the card of the picked one; man or woman, and a name
#   stats   the hero's numbers, and points to put into attributes (it never says which one suits a class)
# Left/Right change, Up/Down pick a row, Enter goes on, Esc goes back. Everything can also be clicked or tapped.
# Emits done({name, cls, sex, put}); the class decides the race.

signal done(hero: Dictionary)
signal back_out                    # back to the title

const Cfg = preload("res://scripts/core/cfg.gd")
const CharS = preload("res://scripts/data/character_data.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Gear = preload("res://scripts/data/gear.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Sound = preload("res://scripts/core/sound.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")
const SCALE := 2.0
const LESS := 3                 # px taken off the font's own line height, so every class fits its card
const GOLD := UI.GOLD
const DIM := UI.DIM
const TEXT := UI.PARCHMENT
const ROW_CLASS := 0
const ROW_SEX := 1
const ROW_NAME := 2
const ROW_NEXT := 3                  # the button at the lower right
const ROW_BACK := 4                  # the one at the upper right
const CAMP := preload("res://assets/sprites/ui/city/gear_camp.png")
const LAYERS := "res://assets/sprites/scenes/layers/%s/%s.png"
const HOMES := {"lowlander": ["village_peace", 60], "sylvan": ["forest_edge", 250], "mountain_dweller": ["mountain_pass", 60], "tideborn": ["stone_bridge", 190], "beastfolk": ["queens_fields", 300]}      # what is behind them, and which part of it
const LEFT := Rect2(24, 44, 286, 246)       # the picture they stand in, as on the gear page
const CARD := Rect2(326, 44, 290, 246)
const INFO := Rect2(24, 300, 592, 46)       # the bar at the bottom
const LIST := Rect2(326, 62, 290, 20)       # the first attribute
const NUMBERS := Vector2(326, 214)
const NEXT := Rect2(524, 314, 80, 18)
const BACK := Rect2(552, 9, 64, 18)
const DARK := Color(0.086, 0.067, 0.059)
const LIT := Color(0.15, 0.106, 0.078)
const SHOWS := {"lowlander": ["arbalister", "f"], "sylvan": ["druid", "m"], "mountain_dweller": ["runesmith", "m"], "tideborn": ["tidespear", "f"], "beastfolk": ["monk", "m"]}      # who stands for the race
const STAND := Rect2(24, 44, 114, 208)      # the place of the first race; the others stand beside it
const ABOUT := Rect2(24, 262, 592, 84)
const FLOOR_Y := 270.0              # where the two figures stand
const FIGURE_X := {"m": 98.0, "f": 236.0}   # middle of each figure, weapon included
const FIGURE_W := 134.0
const UNPICKED := Color(0.42, 0.42, 0.48)

var page := "race"                  # race, class, stats
var row := ROW_CLASS
var race_i := 0
var cls_i := 0
var sex_i := 0
var hero_name := ""
var pick := 0                       # which attribute, there
var put := {}                       # attribute -> points put in
var back: Node2D                    # painted behind the figures: places and frames
var front: Node2D                   # and in front of them: words, buttons and numbers
var tabs: Control                   # rebuilt on every change: race, class and bottom rows
var card: Control                   # rebuilt on every change: the class card
var hits: Array = []                # [{rect, act}] what a click does
var figures := {}                   # sex -> Sprite2D
var _blink := 0.0


######################################## Screen Layout #########################################

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dark := UI.veil(self, Color(0.05, 0.04, 0.045))
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -600)      # (the page moves to the middle, the dark is everywhere)
	_middle()
	get_viewport().size_changed.connect(_middle)
	back = _sheet(_paint_back)
	for sx in Cfg.SEXES:
		var s := Sprite2D.new()
		s.centered = false
		s.scale = Vector2(SCALE, SCALE)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(s)
		figures[sx] = s
	front = _sheet(_paint_front)
	tabs = _layer()
	card = _layer()
	get_tree().paused = true
	_refresh()


func _middle() -> void:
	offset = UI.centred(self, Vector2(640, 360))


func _sheet(paint: Callable) -> Node2D:
	var n := Node2D.new()
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.draw.connect(paint)
	add_child(n)
	return n


func _layer() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


######################################## Current Choice ########################################

func _race() -> String:
	return Cfg.RACE_ORDER[race_i]


func _cls() -> String:
	return Cfg.RACES[_race()].classes[cls_i]


func _sex() -> String:
	return Cfg.SEXES.keys()[sex_i]


func _hero() -> Dictionary:
	var n := hero_name.strip_edges()
	return {"name": n if n != "" else Cfg.DEFAULT_NAMES[Cfg.RACE_ORDER[race_i]][_sex()], "cls": _cls(), "sex": _sex(), "put": put.duplicate()}


func pick_race(i: int) -> void:
	race_i = posmod(i, Cfg.RACE_ORDER.size())
	pick_class(0)


func pick_class(i: int) -> void:
	put = {}
	cls_i = posmod(i, Cfg.RACES[_race()].classes.size())
	_refresh()


func pick_sex(i: int) -> void:
	sex_i = posmod(i, Cfg.SEXES.size())
	_refresh()


# The hero as they would start now.
func _made():
	return CompanyS.found(_hero()).party.leader()


func turn(to: String) -> void:
	page = to
	row = ROW_CLASS
	Sound.ui("ui_pick")
	_refresh()


func add(k: String) -> void:
	var c = _made()
	if c.points > 0 and c.attrs[k] < Growth.most(c, k):
		put[k] = int(put.get(k, 0)) + 1
		Sound.ui("ui_pick")
	_refresh()


func take(k: String) -> void:
	if int(put.get(k, 0)) > 0:
		put[k] -= 1
		Sound.ui("ui_pick")
	_refresh()


func leave() -> void:
	Sound.ui("ui_pick")
	get_tree().paused = false
	back_out.emit()
	queue_free()


func _begin() -> void:
	Sound.ui("ui_pick")
	get_tree().paused = false
	done.emit(_hero())
	queue_free()


########################################### Drawing ############################################

func _refresh() -> void:
	for box in [tabs, card]:
		for n in box.get_children():
			box.remove_child(n)
			n.queue_free()
	hits.clear()
	match page:
		"race":
			_race_page()
		"stats":
			_stats_page()
		_:
			_class_row()
			_bottom_row()
			_figures()
			_class_card()
	back.queue_redraw()
	front.queue_redraw()


# ---- what every page shares ----

func _box(on: Node2D, r: Rect2, edge: Color, lit := false) -> void:
	on.draw_rect(r, edge)
	on.draw_rect(r.grow(-1), LIT if lit else DARK)


func _frame(r: Rect2, edge: Color) -> void:
	back.draw_rect(r.grow(2), Color(0.04, 0.03, 0.03))
	back.draw_rect(r.grow(1), edge)


var _pics := {}                     # kept, or they are gone again before they are painted

func _pic(file: String) -> Texture2D:
	if not _pics.has(file):
		_pics[file] = load(file)
	return _pics[file]


func _paint_back() -> void:
	if page == "race":
		for i in Cfg.RACE_ORDER.size():
			var st := _stand(i)
			var home: Array = HOMES[Cfg.RACE_ORDER[i]]
			_frame(st, UI.GOLD if i == race_i else UI.BRONZE.darkened(0.5))
			for l in ["far", "mid", "ground"]:
				back.draw_texture_rect_region(_pic(LAYERS % [home[0], l]), st, Rect2(home[1], 152, st.size.x, st.size.y), Color(0.8, 0.8, 0.8) if i == race_i else Color(0.3, 0.29, 0.3))
			_pool(Vector2(st.get_center().x, st.end.y - 31), 38.0)
		return
	_frame(LEFT, UI.BRONZE.darkened(0.45))
	back.draw_texture(CAMP, LEFT.position)
	for sx in ([_sex()] if page == "stats" else Cfg.SEXES.keys()):
		var at := Vector2(LEFT.get_center().x if page == "stats" else FIGURE_X[sx], FLOOR_Y - 2)
		if sx == _sex():
			for i in 7:                     # a soft light behind the chosen one
				back.draw_circle(at - Vector2(0, 74), 88.0 - i * 11.0, Color(UI.GOLD, 0.016))
		_pool(at, 46.0)


func _pool(at: Vector2, wide: float) -> void:
	back.draw_set_transform(at, 0.0, Vector2(1.0, 0.16))
	for i in 6:
		back.draw_circle(Vector2.ZERO, wide * (1.0 - i * 0.14), Color(0.03, 0.01, 0.01, 0.17))
	back.draw_set_transform(Vector2.ZERO)


func _paint_front() -> void:
	front.draw_string(UI.TITLE_FONT, Vector2(24, 25), {"race": "Choose your race", "class": "Choose your class", "stats": "Your stats"}[page], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.GOLD)
	match page:
		"race":
			_paint_race()
		"class":
			_paint_class()
		"stats":
			_paint_stats()


# The five races side by side, and what there is to know about the picked one.
func _race_page() -> void:
	for sx in figures:
		figures[sx].visible = false
	for i in Cfg.RACE_ORDER.size():
		var st := _stand(i)
		var who: Array = SHOWS[Cfg.RACE_ORDER[i]]
		var f := Sprite2D.new()
		f.texture = load(Cfg.look(who[0], who[1]))
		f.centered = false
		f.scale = Vector2(1.5, 1.5)
		f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var used: Rect2i = f.texture.get_image().get_used_rect()
		f.position = Vector2(st.get_center().x - (used.position.x + used.size.x / 2.0) * 1.5, st.end.y - 30.0 - used.end.y * 1.5)
		f.modulate = Color.WHITE if i == race_i else Color(0.62, 0.62, 0.66)
		tabs.add_child(f)
		hits.append({"rect": st, "act": func():
			row = ROW_CLASS
			if race_i == i:
				turn("class")
			else:
				pick_race(i)})
	_text(Cfg.RACES[_race()].about, ABOUT.position + Vector2(12, 25), 484, TEXT, 10)
	hits.append({"rect": NEXT, "act": turn.bind("class")})
	hits.append({"rect": BACK, "act": leave})


func _stand(i: int) -> Rect2:
	return Rect2(STAND.position + Vector2(i * (STAND.size.x + 5.5), 0), STAND.size)


func _paint_race() -> void:
	for i in Cfg.RACE_ORDER.size():
		var st := _stand(i)
		UI.shade(front, Rect2(st.position + Vector2(0, st.size.y - 30), Vector2(st.size.x, 30)), 0.0, 0.95)
		UI.draw_text(front, Cfg.RACES[Cfg.RACE_ORDER[i]].name, Vector2(st.position.x, st.end.y - 8), 11, GOLD if i == race_i else TEXT.darkened(0.25), st.size.x, 1)
	_box(front, ABOUT, GOLD)
	var mid := _stand(race_i).get_center().x      # a small tip: these words are about them
	front.draw_colored_polygon(PackedVector2Array([Vector2(mid - 6, ABOUT.position.y + 1), Vector2(mid + 6, ABOUT.position.y + 1), Vector2(mid, ABOUT.position.y - 6)]), GOLD)
	UI.draw_text(front, Cfg.RACES[_race()].name, ABOUT.position + Vector2(12, 20), 13, GOLD)
	_buttons("Next")


# The classes of the picked race, two beside each other, each with its weapon.
func _tab(i: int) -> Rect2:
	return Rect2(CARD.position + Vector2(i % 2 * 147, i / 2 * 26), Vector2(143, 23))


func _class_row() -> void:
	for i in Cfg.RACES[_race()].classes.size():
		hits.append({"rect": _tab(i), "act": func():
			row = ROW_CLASS
			pick_class(i)})


func _sex_box(i: int) -> Rect2:
	return Rect2(INFO.position.x + 12 + i * 68, 314, 62, 18)


const NAME := Rect2(180, 314, 200, 18)

func _bottom_row() -> void:
	hits.append({"rect": BACK, "act": turn.bind("race")})
	for i in Cfg.SEXES.size():
		hits.append({"rect": _sex_box(i), "act": func():
			row = ROW_SEX
			pick_sex(i)})
	hits.append({"rect": NAME, "act": func():
		row = ROW_NAME
		_refresh()})
	hits.append({"rect": NEXT, "act": turn.bind("stats")})


func _paint_class() -> void:
	var list: Array = Cfg.RACES[_race()].classes
	for i in list.size():
		var r := _tab(i)
		_box(front, r, GOLD if i == cls_i else UI.BRONZE.darkened(0.6), i == cls_i)
		front.draw_texture(UI.icon(Skills.ATTACK_ICON.get(list[i], "sword"), true), r.position + Vector2(8, 4), Color.WHITE if i == cls_i else Color(0.7, 0.7, 0.7))
		UI.draw_text(front, Cfg.CLASSES[list[i]].name, r.position + Vector2(30, 16), 10, GOLD if i == cls_i else TEXT)
		_focus(r, row == ROW_CLASS and i == cls_i)
	var k: Dictionary = Cfg.CLASSES[_cls()]
	var p := LEFT.position
	UI.shade(front, Rect2(p, Vector2(LEFT.size.x, 44)), 0.85, 0.0)
	UI.draw_text(front, k.name, p + Vector2(10, 19), 13, GOLD)
	UI.draw_text(front, k.lineage if k.lineage != "" else Cfg.RACES[_race()].name, p + Vector2(10, 32), 9, TEXT)
	UI.draw_text(front, "Front or back row" if k.either_row else str(k.row).capitalize() + " row", p + Vector2(0, 19), 9, TEXT, LEFT.size.x - 10, 2)
	var c = CharS.make("leader", "", _cls(), _sex())
	var pools := [["Health", c.max_hp()], [c.magic_name(), c.max_magic()] if c.magic_pool() != "" else ["Stamina", c.max_stamina()]]
	for i in pools.size():
		var r := Rect2(CARD.position.x + i * 99.4, 267, 92, 23).abs()
		_box(front, r, UI.BRONZE.darkened(0.6))
		UI.draw_text(front, pools[i][0], r.position + Vector2(6, 15), 8, DIM)
		UI.draw_text(front, str(pools[i][1]), r.position + Vector2(0, 16), 10, TEXT, 86, 2)
	_box(front, INFO, GOLD)
	for i in Cfg.SEXES.size():
		UI.draw_button(front, _sex_box(i), Cfg.SEXES.values()[i], i == sex_i)
		_focus(_sex_box(i), row == ROW_SEX and i == sex_i)
	var shown: String = hero_name if hero_name != "" or row == ROW_NAME else Cfg.DEFAULT_NAMES[Cfg.RACE_ORDER[race_i]][_sex()]
	if row == ROW_NAME and fmod(_blink, 1.0) < 0.5:
		shown += "_"
	UI.draw_button(front, NAME, "", row == ROW_NAME)
	UI.draw_text(front, "Name", NAME.position + Vector2(8, 13), 9, DIM)
	UI.draw_text(front, shown, NAME.position + Vector2(44, 13), 10, GOLD if row == ROW_NAME else TEXT)
	_buttons("Next")


# Enter does what is lit: the lower button, unless the arrows are on Back.
func _buttons(on_: String, lit := true) -> void:
	UI.draw_button(front, NEXT, on_, row == ROW_NEXT or (lit and row != ROW_BACK))
	UI.draw_button(front, BACK, "Back", row == ROW_BACK)
	_focus(NEXT, row == ROW_NEXT)
	_focus(BACK, row == ROW_BACK)


# The keyboard is here: a gold line below.
func _focus(r: Rect2, here: bool) -> void:
	if here:
		front.draw_rect(Rect2(r.position + Vector2(8, r.size.y), Vector2(r.size.x - 16, 1)), GOLD)


func _figures() -> void:
	for sx in figures:
		var s: Sprite2D = figures[sx]
		s.visible = true
		s.scale = Vector2(SCALE, SCALE)
		s.texture = load(Cfg.look(_cls(), sx))
		var used: Rect2i = s.texture.get_image().get_used_rect()
		var half := used.size.x * SCALE / 2.0 + 2.0      # a long spear stays inside the frame
		var x := roundf(clampf(FIGURE_X[sx], LEFT.position.x + half, LEFT.end.x - half))
		s.position = Vector2(x - roundf(used.position.x + used.size.x / 2.0) * SCALE, FLOOR_Y - (Cfg.ROSTER_FEET + 1) * SCALE)
		s.modulate = Color.WHITE if sx == _sex() else UNPICKED
		s.z_index = 1 if sx == _sex() else 0
		var i: int = Cfg.SEXES.keys().find(sx)
		hits.append({"rect": Rect2(FIGURE_X[sx] - FIGURE_W / 2.0, LEFT.position.y, FIGURE_W, LEFT.size.y), "act": pick_sex.bind(i)})


# The last page: who they are and every number, and the points to spend.
func _stats_page() -> void:
	_figures()
	hits.clear()
	for sx in figures:
		figures[sx].visible = sx == _sex()
	var s: Sprite2D = figures[_sex()]       # bigger here, as on the level up page
	var used: Rect2i = s.texture.get_image().get_used_rect()
	s.scale = Vector2(3, 3)
	s.position = Vector2(LEFT.get_center().x - (used.position.x + used.size.x / 2) * 3.0, FLOOR_Y - used.end.y * 3.0)
	for i in Cfg.ATTRS.size():
		var k: String = Cfg.ATTRS[i]
		hits.append({"rect": _minus(i), "act": func(): row = ROW_CLASS; pick = i; take(k)})
		hits.append({"rect": _plus(i), "act": func(): row = ROW_CLASS; pick = i; add(k)})
		hits.append({"rect": _attr(i), "act": func(): row = ROW_CLASS; pick = i; _refresh()})
	hits.append({"rect": BACK, "act": turn.bind("class")})
	hits.append({"rect": NEXT, "act": _begin})


func _attr(i: int) -> Rect2:
	return Rect2(LIST.position + Vector2(0, i * 21.0), LIST.size)


func _minus(i: int) -> Rect2:
	return Rect2(_attr(i).position + Vector2(208, 2), Vector2(16, 16))


func _plus(i: int) -> Rect2:
	return Rect2(_attr(i).position + Vector2(268, 2), Vector2(16, 16))


func _paint_stats() -> void:
	var c = _made()
	var p := LEFT.position
	UI.shade(front, Rect2(p, Vector2(LEFT.size.x, 44)), 0.85, 0.0)
	UI.draw_text(front, c.name, p + Vector2(10, 19), 13, GOLD)
	UI.draw_text(front, "%s, %s" % [c.race_name(), c.class_title()], p + Vector2(10, 32), 9, TEXT)
	UI.draw_text(front, "Level 1", p + Vector2(0, 19), 13, TEXT, LEFT.size.x - 10, 2)
	UI.draw_text(front, "%d point%s to spend" % [c.points, "" if c.points == 1 else "s"] if c.points > 0 else "All points are spent", LIST.position + Vector2(0, -7), 11, GOLD if c.points > 0 else DIM)
	for i in Cfg.ATTRS.size():
		var k: String = Cfg.ATTRS[i]
		var r := _attr(i)
		var mine := int(put.get(k, 0)) > 0
		var on := i == pick and row < ROW_NEXT
		_box(front, r, GOLD if on else UI.BRONZE.darkened(0.6), on)
		var idle: bool = Growth.useless(c, k)
		UI.draw_text(front, Cfg.ATTR_NAMES[k], r.position + Vector2(10, 14), 10, GOLD if i == pick else (DIM if idle else TEXT))
		if idle:
			UI.draw_text(front, "No benefit", r.position + Vector2(90, 14), 8, UI.HP_COL.lightened(0.35), 108, 2)
		_sign(_minus(i), false, mine)
		_sign(_plus(i), true, c.points > 0 and c.attrs[k] < Growth.most(c, k))
		UI.draw_text(front, str(c.attrs[k]), Vector2(_minus(i).end.x, r.position.y + 15), 13, UI.GOOD_COL if mine else TEXT, 44, 1)
	var now: Dictionary = Gear.sheet(c)
	var spent := put
	put = {}
	var was: Dictionary = Gear.sheet(_made())
	put = spent
	var n := 0
	for k in now:
		var up: bool = snappedf(now[k], 0.1) > snappedf(was[k], 0.1)
		var r := Rect2(NUMBERS + Vector2(roundf(n % 3 * 99.4), n / 3 * 26), Vector2(92, 23))
		_box(front, r, UI.GOOD_COL.darkened(0.45) if up else UI.BRONZE.darkened(0.6))
		UI.draw_text(front, k, r.position + Vector2(6, 15), 8, TEXT if up else DIM)
		UI.draw_text(front, _short(snappedf(now[k], 0.1)), r.position + Vector2(0, 16), 10, UI.GOOD_COL if up else TEXT, 86, 2)
		n += 1
	_box(front, INFO, GOLD)
	var a: String = Cfg.ATTRS[pick]
	var brings: Array = Growth.brings(c, a)
	UI.draw_text(front, Cfg.ATTR_NAMES[a], INFO.position + Vector2(12, 20), 13, GOLD)
	UI.draw_text(front, Cfg.ATTR_WORDS[a], INFO.position + Vector2(12, 36), 9, TEXT)
	UI.draw_text(front, "The %s does not benefit from this." % c.class_title() if brings.is_empty() else "+1:  " + ",  ".join(brings), INFO.position + Vector2(112, 20), 9, DIM if brings.is_empty() else UI.GOOD_COL)
	_buttons("Begin", c.points == 0)


func _short(v: float) -> String:
	return str(int(v)) if v == floorf(v) else "%.1f" % v


# A plus or a minus, drawn: a letter never sits in the middle.
func _sign(r: Rect2, plus: bool, ok: bool) -> void:
	_box(front, r, GOLD if ok else UI.BRONZE.darkened(0.6), ok)
	var col: Color = GOLD if ok else UI.BRONZE.darkened(0.3)
	front.draw_rect(Rect2(r.position + Vector2(4, 7), Vector2(8, 2)), col)
	if plus:
		front.draw_rect(Rect2(r.position + Vector2(7, 4), Vector2(2, 8)), col)


# The card of the picked class: these words wrap, so they are labels.
func _class_card() -> void:
	var k: Dictionary = Cfg.CLASSES[_cls()]
	var x := CARD.position.x
	var y := CARD.position.y + 58
	y += _height(_text(k.text, Vector2(x, y), CARD.size.x, TEXT, 10)) + 9
	for line in [["In battle", k.fight], [k.trait[0], k.trait[1]], ["Race", Cfg.RACES[_race()].text]]:
		_text(line[0], Vector2(x, y), 58, GOLD, 10)
		y += _height(_text(line[1], Vector2(x + 62, y), CARD.size.x - 62, TEXT, 10)) + 6
	lowest = y


var lowest := 0.0                    # where the card's last line ends (a test looks at it)

func _text(t: String, pos: Vector2, w: float, col: Color, size := 8, title := false) -> Label:
	var l := UI.label(t, size, col, title)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -LESS)
	card.add_child(l)
	l.position = pos
	l.size = Vector2(w, 0)
	return l


# How tall a wrapped label is once its text is laid out.
func _height(l: Label) -> float:
	return l.get_line_count() * (float(l.get_line_height()) - LESS)


# The name's cursor blinks.
func _process(dt: float) -> void:
	var was := fmod(_blink, 1.0) < 0.5
	_blink += dt
	if page == "class" and row == ROW_NAME and was != (fmod(_blink, 1.0) < 0.5):
		_refresh()


############################################ Input #############################################

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for h in hits:
			if h.rect.has_point(event.position - offset):
				get_viewport().set_input_as_handled()
				h.act.call()
				return
		return
	if not (event is InputEventKey) or not event.pressed:
		return
	var k: int = event.physical_keycode
	if page == "race":
		_race_key(k, event.echo)
		return
	if page == "stats":
		if _stats_key(k, event.echo):
			get_viewport().set_input_as_handled()
		return
	if row == ROW_NAME and _type_name(event, k):
		get_viewport().set_input_as_handled()
		_refresh()
		return
	if event.echo:
		return
	match k:
		KEY_UP, KEY_W, KEY_DOWN, KEY_S:
			_up_down(-1 if k in [KEY_UP, KEY_W] else 1)
		KEY_LEFT, KEY_A:
			_change(-1)
		KEY_RIGHT, KEY_D:
			_change(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
			get_viewport().set_input_as_handled()
			turn("race" if row == ROW_BACK else "stats")
			return
		KEY_BACKSPACE, KEY_DELETE:           # straight to the name
			row = ROW_NAME
			_type_name(event, k)
			_refresh()
		KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			turn("race")
			return
		_:
			return
	get_viewport().set_input_as_handled()


# Back is above everything, the classes stand two beside each other, and the bar is below them.
func _up_down(d: int) -> void:
	var n: int = Cfg.RACES[_race()].classes.size()
	if row == ROW_CLASS and cls_i + d * 2 >= 0 and cls_i + d * 2 < n:
		pick_class(cls_i + d * 2)
		return
	if d < 0:
		row = ROW_BACK if row == ROW_CLASS else (ROW_CLASS if row != ROW_BACK else ROW_BACK)
	else:
		row = ROW_CLASS if row == ROW_BACK else mini(row + 1, ROW_NEXT)
	_refresh()


func _race_key(k: int, echo: bool) -> void:
	match k:
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			get_viewport().set_input_as_handled()
			row = ROW_CLASS
			pick_race(race_i + (-1 if k in [KEY_LEFT, KEY_A] else 1))
		KEY_UP, KEY_W, KEY_DOWN, KEY_S:      # Back, the races, Next
			get_viewport().set_input_as_handled()
			var all := [ROW_BACK, ROW_CLASS, ROW_NEXT]
			row = all[clampi(all.find(row) + (-1 if k in [KEY_UP, KEY_W] else 1), 0, 2)]
			_refresh()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
			if not echo:
				get_viewport().set_input_as_handled()
				if row == ROW_BACK:
					leave()
				else:
					turn("class")
		KEY_ESCAPE, KEY_BACKSPACE:
			if not echo:
				get_viewport().set_input_as_handled()
				leave()


# The last page. True if the key was used.
func _stats_key(k: int, echo: bool) -> bool:
	match k:
		KEY_UP, KEY_W, KEY_DOWN, KEY_S:      # Back, the attributes, Begin
			var last: int = Cfg.ATTRS.size()
			var at := -1 if row == ROW_BACK else (last if row == ROW_NEXT else pick)
			at = clampi(at + (-1 if k in [KEY_UP, KEY_W] else 1), -1, last)
			row = ROW_BACK if at < 0 else (ROW_NEXT if at == last else ROW_CLASS)
			pick = clampi(at, 0, last - 1)
			_refresh()
		KEY_RIGHT, KEY_D, KEY_EQUAL, KEY_KP_ADD:
			if row == ROW_CLASS:
				add(Cfg.ATTRS[pick])
		KEY_LEFT, KEY_A, KEY_MINUS, KEY_KP_SUBTRACT:
			if row == ROW_CLASS:
				take(Cfg.ATTRS[pick])
		KEY_ESCAPE, KEY_BACKSPACE:
			turn("class")
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
			if not echo:                    # the key that turned the page must not begin the game
				get_viewport().set_input_as_handled()
				if row == ROW_BACK:
					turn("class")
				else:
					_begin()
			return false
		_:
			return false
	return true


# Letters, space, apostrophe and hyphen go into the name. True if the key was used.
func _type_name(event: InputEventKey, k: int) -> bool:
	if k in [KEY_BACKSPACE, KEY_DELETE]:
		hero_name = hero_name.substr(0, maxi(0, hero_name.length() - 1))
		return true
	var ch := char(event.unicode) if event.unicode > 0 else ""
	if ch == "" or not (ch.to_upper() != ch.to_lower() or ch in [" ", "'", "-"]):
		return false
	if hero_name.length() < Cfg.NAME_MAX and not (ch == " " and hero_name.ends_with(" ")):
		hero_name += ch.to_upper() if hero_name == "" or hero_name.ends_with(" ") else ch
	return true


# Left and right: through the classes, and along the bar: man, woman, name, Next.
func _change(step: int) -> void:
	match row:
		ROW_CLASS:
			pick_class(cls_i + step)
			return
		ROW_SEX:
			if sex_i + step >= 0 and sex_i + step < Cfg.SEXES.size():
				pick_sex(sex_i + step)
				return
			row = ROW_NAME if step > 0 else ROW_SEX
		ROW_NAME:
			row += step
		ROW_NEXT:
			row = ROW_NAME if step < 0 else ROW_NEXT
	_refresh()
