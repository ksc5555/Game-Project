extends CanvasLayer
# Character creation (GDD 2.3), one choice on each page:
#   race    the five peoples side by side; below, who they are and what they are good at
#   class   only the classes of that race, and the card of the picked one; man or woman, and a name
#   stats   the hero's numbers, and points to put into attributes (it never says which one suits a class)
# Left/Right change, Up/Down pick a row, Enter goes on, Esc goes back. Everything can also be clicked or tapped.
# Emits done({name, cls, sex, put}); the class decides the race.

signal done(hero: Dictionary)

const Cfg = preload("res://scripts/core/cfg.gd")
const CharS = preload("res://scripts/data/character_data.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Gear = preload("res://scripts/data/gear.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Sound = preload("res://scripts/core/sound.gd")
const Village = preload("res://scripts/data/village.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")
const SCALE := 2.0
const LESS := 3                 # px taken off the font's own line height, so every class fits its card
const GOLD := UI.GOLD
const DIM := UI.DIM
const TEXT := UI.PARCHMENT
const ROW_CLASS := 0
const ROW_SEX := 1
const ROW_NAME := 2
const ROWS := 3
const LEFT := Rect2(14, 84, 290, 214)
const CARD := Rect2(312, 84, 314, 214)
const SHOWS := {"lowlander": ["arbalister", "f"], "sylvan": ["druid", "m"], "mountain_dweller": ["runesmith", "m"], "tideborn": ["tidespear", "f"], "beastfolk": ["monk", "m"]}      # who stands for the race
const STAND := Rect2(14, 38, 120, 184)      # the place of the first race; the others stand beside it
const ABOUT := Rect2(14, 230, 612, 70)
const CLASS_Y := 50.0
const FLOOR_Y := 270.0              # where the two figures stand
const FIGURE_X := {"m": 92.0, "f": 226.0}   # middle of each figure, weapon included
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
var title: Label
var rule: Control                   # the line under the title
var panels: Array = []              # the two frames, not there on the page of the races
var tabs: Control                   # rebuilt on every change: race, class and bottom rows
var card: Control                   # rebuilt on every change: the class card
var hits: Array = []                # [{rect, act}] what a click does
var figures := {}                   # sex -> Sprite2D
var _blink := 0.0


######################################## Screen Layout #########################################

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	UI.veil(self, Color(0.05, 0.04, 0.045))
	title = UI.label("Create your character", 18, GOLD, true)
	title.position = Vector2(0, 6)
	title.size = Vector2(640, 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	rule = UI.divider(300)
	rule.position = Vector2(170, 29)
	add_child(rule)
	_panel(LEFT)
	_panel(CARD)
	var ground := ColorRect.new()
	ground.color = Color(0.16, 0.14, 0.12)
	ground.position = Vector2(LEFT.position.x + 8, FLOOR_Y)
	ground.size = Vector2(LEFT.size.x - 16, 3)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground)
	panels.append(ground)
	for sx in Cfg.SEXES:
		var s := Sprite2D.new()
		s.centered = false
		s.scale = Vector2(SCALE, SCALE)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(s)
		figures[sx] = s
	tabs = _layer()
	card = _layer()
	get_tree().paused = true
	_refresh()


func _panel(r: Rect2) -> void:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.panel_box())
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	panels.append(p)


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
	title.text = {"race": "Choose your race", "class": "Choose your class", "stats": "Your stats"}[page]
	rule.visible = page != "race"
	for p in panels:
		p.visible = page != "race"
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


# The five races side by side, and what there is to know about the picked one.
func _race_page() -> void:
	for sx in figures:
		figures[sx].visible = false
	var paint := Node2D.new()
	tabs.add_child(paint)
	paint.draw.connect(_paint_races.bind(paint))
	for i in Cfg.RACE_ORDER.size():
		var st := _stand(i)
		var who: Array = SHOWS[Cfg.RACE_ORDER[i]]
		var f := Sprite2D.new()
		f.texture = load(Cfg.look(who[0], who[1]))
		f.centered = false
		f.scale = Vector2(1.5, 1.5)
		f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var used: Rect2i = f.texture.get_image().get_used_rect()
		f.position = Vector2(st.get_center().x - (used.position.x + used.size.x / 2.0) * 1.5, st.end.y - 28.0 - used.end.y * 1.5)
		f.modulate = Color.WHITE if i == race_i else Color(0.62, 0.62, 0.66)
		tabs.add_child(f)
		_word(Cfg.RACES[Cfg.RACE_ORDER[i]].name, Vector2(st.position.x, st.end.y - 20), st.size.x, GOLD if i == race_i else TEXT.darkened(0.3), 10).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hits.append({"rect": st, "act": func(): turn("class") if race_i == i else pick_race(i)})
	var d: Dictionary = Cfg.RACES[_race()]
	var x := ABOUT.position.x + 12
	_text(d.about, Vector2(x, ABOUT.position.y + 5), ABOUT.size.x - 24, TEXT, 10)
	_text("In battle", Vector2(x, ABOUT.end.y - 21), 58, GOLD, 10)
	_text(d.text, Vector2(x + 64, ABOUT.end.y - 21), ABOUT.size.x - 90, TEXT, 10)
	_button(Rect2(526, 308, 100, 20), "Next", true, false, turn.bind("class"))


func _stand(i: int) -> Rect2:
	return Rect2(STAND.position + Vector2(i * (STAND.size.x + 3.0), 0), STAND.size)


func _paint_races(on: Node2D) -> void:
	for i in Cfg.RACE_ORDER.size():
		var st := _stand(i)
		UI.draw_panel(on, st, GOLD if i == race_i else UI.BRONZE.darkened(0.5), Color(0.15, 0.108, 0.078) if i == race_i else Color(0.075, 0.062, 0.06))
		on.draw_rect(Rect2(st.position + Vector2(10, st.size.y - 28), Vector2(st.size.x - 20, 2)), UI.BRONZE.darkened(0.2 if i == race_i else 0.6))
	UI.draw_panel(on, ABOUT, GOLD, Color(0.15, 0.108, 0.078))
	var mid := _stand(race_i).get_center().x      # a small tip: these words are about them
	on.draw_colored_polygon(PackedVector2Array([Vector2(mid - 6, ABOUT.position.y), Vector2(mid + 6, ABOUT.position.y), Vector2(mid, ABOUT.position.y - 6)]), GOLD)


# The classes of the picked race, each with its weapon.
func _class_row() -> void:
	var list: Array = Cfg.RACES[_race()].classes
	var paint := Node2D.new()
	tabs.add_child(paint)
	var x := (640.0 - list.size() * 144.0 + 4.0) / 2.0
	for i in list.size():
		var b := Rect2(x + i * 144.0, CLASS_Y, 140, 24)
		_button(b, "", i == cls_i, row == ROW_CLASS and i == cls_i, func():
			row = ROW_CLASS
			pick_class(i))
		_word(Cfg.CLASSES[list[i]].name, b.position + Vector2(32, 3), 104, GOLD if i == cls_i else TEXT.darkened(0.25), 10)
		var t := TextureRect.new()
		t.texture = UI.icon(Skills.ATTACK_ICON.get(list[i], "sword"), true)
		t.position = b.position + Vector2(10, 4)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.modulate = Color.WHITE if i == cls_i else Color(0.75, 0.75, 0.75)
		tabs.add_child(t)
	_word(Cfg.RACES[_race()].name, Vector2(0, 32), 640, TEXT, 10).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _word(t: String, at: Vector2, w: float, col: Color, size := 8) -> Label:
	var l := UI.label(t, size, col)
	tabs.add_child(l)
	l.position = at
	l.size = Vector2(w, 14)
	return l


# Back, man or woman, name, and Next.
func _bottom_row() -> void:
	var y := 308.0
	_button(Rect2(14, y, 60, 20), "Back", false, false, turn.bind("race"))
	for i in Cfg.SEXES.size():
		_button(Rect2(94 + i * 64, y, 60, 20), Cfg.SEXES.values()[i], i == sex_i, row == ROW_SEX, func():
			row = ROW_SEX
			pick_sex(i))
	var shown: String = hero_name if hero_name != "" or row == ROW_NAME else Cfg.DEFAULT_NAMES[Cfg.RACE_ORDER[race_i]][_sex()]
	if row == ROW_NAME and fmod(_blink, 1.0) < 0.5:
		shown += "_"
	_button(Rect2(230, y, 170, 20), "Name:  " + shown, false, row == ROW_NAME, func():
		row = ROW_NAME
		_refresh())
	_button(Rect2(526, y, 100, 20), "Next", true, false, turn.bind("stats"))


# One clickable box. picked = the current choice; focus = the keyboard is on this row.
func _button(r: Rect2, t: String, picked: bool, focus: bool, act: Callable) -> void:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.button_box(picked))
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabs.add_child(p)
	var l := UI.label(t, 8, GOLD if picked or focus else DIM)
	tabs.add_child(l)               # before sizing, so it measures the text at the right font size
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if focus:
		var line := ColorRect.new()
		line.color = GOLD
		line.position = r.position + Vector2(8, r.size.y)
		line.size = Vector2(r.size.x - 16, 1)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tabs.add_child(line)
	hits.append({"rect": r, "act": act})


func _figures() -> void:
	for sx in figures:
		var s: Sprite2D = figures[sx]
		s.visible = true
		s.texture = load(Cfg.look(_cls(), sx))
		var used: Rect2i = s.texture.get_image().get_used_rect()
		s.position = Vector2(FIGURE_X[sx] - roundf(used.position.x + used.size.x / 2.0) * SCALE, FLOOR_Y - (Cfg.ROSTER_FEET + 1) * SCALE)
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
	var s: Sprite2D = figures[_sex()]
	s.position.x += FIGURE_X.m - FIGURE_X[_sex()]
	var c = _made()
	_text("%s, %s %s" % [c.name, c.race_name(), c.class_title()], Vector2(20, 54), 600, GOLD, 10).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var now: Dictionary = Gear.sheet(c)
	var mine := put
	put = {}
	var was: Dictionary = Gear.sheet(_made())
	put = mine
	var y := LEFT.position.y + 14
	for k in now:
		var a := snappedf(was[k], 0.1)
		var b := snappedf(now[k], 0.1)
		_text(k, Vector2(172, y), 60, TEXT if a != b else DIM, 9)
		_text(_short(b), Vector2(222, y), 36, UI.GOOD_COL if b > a else TEXT, 9).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if a != b:
			_text("+" + _short(snappedf(b - a, 0.1)), Vector2(258, y), 38, UI.GOOD_COL, 9).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		y += 19.0
	var head := "%d point%s to spend" % [c.points, "" if c.points == 1 else "s"] if c.points > 0 else "All points are spent"
	_text(head, Vector2(CARD.position.x, CARD.position.y + 3), CARD.size.x, GOLD if c.points > 0 else DIM, 11).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in Cfg.ATTRS.size():
		var k: String = Cfg.ATTRS[i]
		var r := Rect2(CARD.position + Vector2(7, 23 + i * 27), Vector2(CARD.size.x - 14, 26))
		_box(r, GOLD if i == pick else UI.BRONZE.darkened(0.55), Color(0.19, 0.135, 0.095) if i == pick else Color(0.1, 0.082, 0.077))
		_text(Cfg.ATTR_NAMES[k], r.position + Vector2(7, 5), 60, GOLD if i == pick else TEXT, 10)
		var words := _text(Cfg.ATTR_WORDS[k], r.position + Vector2(66, 0), 158, DIM)
		words.position.y = r.position.y + roundf((r.size.y - _height(words)) / 2.0) - 1
		var minus := Rect2(r.position + Vector2(229, 4), Vector2(17, 17))
		var plus := Rect2(r.position + Vector2(276, 4), Vector2(17, 17))
		_sign(minus, false, int(put.get(k, 0)) > 0)
		_sign(plus, true, c.points > 0 and c.attrs[k] < Growth.most(c, k))
		_text(str(c.attrs[k]), Vector2(minus.end.x, r.position.y + 3), 30, UI.GOOD_COL if int(put.get(k, 0)) > 0 else TEXT, 12).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hits.append({"rect": minus, "act": func(): pick = i; take(k)})
		hits.append({"rect": plus, "act": func(): pick = i; add(k)})
		hits.append({"rect": r, "act": func(): pick = i; _refresh()})
	_button(Rect2(14, 308, 100, 20), "Back", false, false, turn.bind("class"))
	_button(Rect2(526, 308, 100, 20), "Begin", true, false, _begin)


func _short(v: float) -> String:
	return str(int(v)) if v == floorf(v) else "%.1f" % v


func _box(r: Rect2, edge: Color, fill: Color) -> void:
	for b in [[r, edge], [r.grow(-1), fill]]:
		var q := ColorRect.new()
		q.position = b[0].position
		q.size = b[0].size
		q.color = b[1]
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(q)


# A plus or a minus, drawn: a letter never sits in the middle.
func _sign(r: Rect2, plus: bool, ok: bool) -> void:
	_box(r, GOLD if ok else UI.BRONZE.darkened(0.55), Color(0.24, 0.17, 0.11) if ok else Color(0.08, 0.066, 0.062))
	var col: Color = GOLD if ok else UI.BRONZE.darkened(0.3)
	_box(Rect2(r.position + Vector2(5, 8), Vector2(7, 1)), col, col)
	if plus:
		_box(Rect2(r.position + Vector2(8, 5), Vector2(1, 7)), col, col)


func _class_card() -> void:
	var k: Dictionary = Cfg.CLASSES[_cls()]
	var r: Dictionary = Cfg.RACES[_race()]
	var c = CharS.make("leader", "", _cls(), _sex())
	var x := CARD.position.x + 14
	var w := CARD.size.x - 28
	var y := CARD.position.y + 9
	_text(k.name, Vector2(x, y), w, GOLD, 14, true)
	var where: String = "Front or back row" if k.either_row else str(k.row).capitalize() + " row"
	var tag := _text((k.lineage + "  -  " if k.lineage != "" else "") + where, Vector2(x, y + 5), w, DIM)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	y += 27
	y += _height(_text(k.text, Vector2(x, y), w, TEXT, 10)) + 10
	for line in [["In battle", k.fight], ["Weak spot", k.weak], ["You are", Village.LIVES.get(Village.role(_cls()), Village.RESTS)]]:
		_text(line[0], Vector2(x, y), 58, GOLD, 10)
		y += _height(_text(line[1], Vector2(x + 64, y), w - 64, TEXT, 10)) + 5
	var pools := "Health %d      Stamina %d" % [c.max_hp(), c.max_stamina()]
	if c.magic_pool() != "":
		pools += "      %s %d" % [c.magic_name(), c.max_magic()]
	_text(pools, Vector2(x, CARD.end.y - 46), w, TEXT, 10)
	_text("%s:  %s" % [r.name, r.text], Vector2(x, CARD.end.y - 24), w, DIM)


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
			if h.rect.has_point(event.position):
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
		KEY_UP, KEY_W:
			row = posmod(row - 1, ROWS)
			_refresh()
		KEY_DOWN, KEY_S:
			row = posmod(row + 1, ROWS)
			_refresh()
		KEY_LEFT, KEY_A:
			_change(-1)
		KEY_RIGHT, KEY_D:
			_change(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
			get_viewport().set_input_as_handled()
			turn("stats")
			return
		KEY_ESCAPE, KEY_BACKSPACE:
			get_viewport().set_input_as_handled()
			turn("race")
			return
		_:
			return
	get_viewport().set_input_as_handled()


func _race_key(k: int, echo: bool) -> void:
	match k:
		KEY_LEFT, KEY_A, KEY_UP, KEY_W, KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S:
			get_viewport().set_input_as_handled()
			pick_race(race_i + (-1 if k in [KEY_LEFT, KEY_A, KEY_UP, KEY_W] else 1))
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
			if not echo:
				get_viewport().set_input_as_handled()
				turn("class")


# The last page. True if the key was used.
func _stats_key(k: int, echo: bool) -> bool:
	match k:
		KEY_UP, KEY_W, KEY_DOWN, KEY_S:
			pick = posmod(pick + (-1 if k in [KEY_UP, KEY_W] else 1), Cfg.ATTRS.size())
			_refresh()
		KEY_RIGHT, KEY_D, KEY_EQUAL, KEY_KP_ADD:
			add(Cfg.ATTRS[pick])
		KEY_LEFT, KEY_A, KEY_MINUS, KEY_KP_SUBTRACT:
			take(Cfg.ATTRS[pick])
		KEY_ESCAPE, KEY_BACKSPACE:
			turn("class")
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
			if not echo:                    # the key that turned the page must not begin the game
				get_viewport().set_input_as_handled()
				_begin()
			return false
		_:
			return false
	return true


# Letters, space, apostrophe and hyphen go into the name. True if the key was used.
func _type_name(event: InputEventKey, k: int) -> bool:
	if k == KEY_BACKSPACE:
		hero_name = hero_name.substr(0, maxi(0, hero_name.length() - 1))
		return true
	var ch := char(event.unicode) if event.unicode > 0 else ""
	if ch == "" or not (ch.to_upper() != ch.to_lower() or ch in [" ", "'", "-"]):
		return false
	if hero_name.length() < Cfg.NAME_MAX and not (ch == " " and hero_name.ends_with(" ")):
		hero_name += ch.to_upper() if hero_name == "" or hero_name.ends_with(" ") else ch
	return true


func _change(step: int) -> void:
	match row:
		ROW_CLASS:
			pick_class(cls_i + step)
		ROW_SEX:
			pick_sex(sex_i + step)
