extends CanvasLayer
# Character creation (GDD 2.3): pick a race, then one of its own classes, and that class's
# card appears; then man or woman, and a name. "Next" turns to the second page: the hero's numbers, and
# the points to put into attributes (it never says which one suits a class).
#   Race, Class   tabs along the top; only the picked race's classes are shown
#   Left panel    the man and the woman of the class, the chosen one lit
#   Right panel   the class card (words from Cfg.CLASSES, numbers from data/character_data.gd)
#   Second page   the chosen figure and every number on the left, the six attributes on the right
# Up/Down pick a row, Left/Right change it, Enter goes on, Esc back. Everything can also be clicked or tapped.
# Emits done({name, cls, sex, put}); the class decides the race.

signal done(hero: Dictionary)

const Cfg = preload("res://scripts/core/cfg.gd")
const CharS = preload("res://scripts/data/character_data.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Gear = preload("res://scripts/data/gear.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Sound = preload("res://scripts/core/sound.gd")
const Village = preload("res://scripts/data/village.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")
const SCALE := 2.0
const LESS := 3                 # px taken off the font's own line height, so every class fits its card
const GOLD := UI.GOLD
const DIM := UI.DIM
const TEXT := UI.PARCHMENT
const ROW_RACE := 0
const ROW_CLASS := 1
const ROW_SEX := 2
const ROW_NAME := 3
const ROWS := 4
const LEFT := Rect2(14, 84, 290, 214)
const CARD := Rect2(312, 84, 314, 214)
const FLOOR_Y := 270.0              # where the two figures stand
const FIGURE_X := {"m": 92.0, "f": 226.0}   # middle of each figure, weapon included
const FIGURE_W := 134.0
const UNPICKED := Color(0.42, 0.42, 0.48)

var row := ROW_RACE
var race_i := 0
var cls_i := 0
var sex_i := 0
var hero_name := ""
var stats := false                  # the second page is open
var pick := 0                       # which attribute, there
var put := {}                       # attribute -> points put in
var title: Label
var foot: Label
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
	var rule := UI.divider(300)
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
	for sx in Cfg.SEXES:
		var s := Sprite2D.new()
		s.centered = false
		s.scale = Vector2(SCALE, SCALE)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(s)
		figures[sx] = s
	tabs = _layer()
	card = _layer()
	foot = UI.label("", 8, DIM)
	foot.position = Vector2(0, 343)
	foot.ready.connect(func(): foot.size = Vector2(640, 12))      # only now does it know its own font
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(foot)
	get_tree().paused = true
	_refresh()


func _panel(r: Rect2) -> void:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.panel_box())
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)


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


func turn(to_stats: bool) -> void:
	stats = to_stats
	Sound.ui("ui_pick")
	_refresh()


func add(k: String) -> void:
	var c = _made()
	if c.points > 0 and c.attrs[k] < Growth.most(c):
		put[k] = int(put.get(k, 0)) + 1
		Sound.ui("ui_pick")
	_refresh()


func take(k: String) -> void:
	if int(put.get(k, 0)) > 0:
		put[k] -= 1
		Sound.ui("ui_pick")
	_refresh()


func for_me() -> void:
	put = {}
	var c = _made()
	var was: Dictionary = c.attrs.duplicate()
	Growth.auto(c)
	for k in Cfg.ATTRS:
		if c.attrs[k] > was[k]:
			put[k] = c.attrs[k] - was[k]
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
	title.text = "Your stats" if stats else "Create your character"
	foot.text = "Up / Down  choose      Right  add      Left  take back      F  choose for me      Enter  begin      Esc  back" if stats \
		else "Up / Down  choose      Left / Right  change      type your name      Enter  next      O  settings"
	if stats:
		_stats_page()
		return
	_tab_rows()
	_bottom_row()
	_figures()
	_class_card()


# The two rows of tabs: the five races, then the picked race's own classes.
func _tab_rows() -> void:
	var races: Array = Cfg.RACE_ORDER.map(func(r): return Cfg.RACES[r].name)
	var classes: Array = Cfg.RACES[_race()].classes.map(func(c): return Cfg.CLASSES[c].name)
	_tab_row(ROW_RACE, races, race_i, 36.0, 118.0, pick_race)
	_tab_row(ROW_CLASS, classes, cls_i, 59.0, 110.0, pick_class)


func _tab_row(r: int, names: Array, picked: int, y: float, w: float, act: Callable) -> void:
	var gap := 4.0
	var x := (640.0 - names.size() * (w + gap) + gap) / 2.0
	for i in names.size():
		_button(Rect2(x, y, w, 20), names[i], i == picked, r == row, func():
			row = r
			act.call(i))
		x += w + gap


# Man or woman, name, and Begin.
func _bottom_row() -> void:
	var y := 308.0
	for i in Cfg.SEXES.size():
		_button(Rect2(14 + i * 64, y, 60, 20), Cfg.SEXES.values()[i], i == sex_i, row == ROW_SEX, func():
			row = ROW_SEX
			pick_sex(i))
	var shown: String = hero_name if hero_name != "" or row == ROW_NAME else Cfg.DEFAULT_NAMES[Cfg.RACE_ORDER[race_i]][_sex()]
	if row == ROW_NAME and fmod(_blink, 1.0) < 0.5:
		shown += "_"
	_button(Rect2(150, y, 170, 20), "Name:  " + shown, false, row == ROW_NAME, func():
		row = ROW_NAME
		_refresh())
	_button(Rect2(526, y, 100, 20), "Next", true, false, turn.bind(true))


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


# The second page: who they are and every number, and the points to spend.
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
	_text(head, Vector2(CARD.position.x, CARD.position.y + 5), CARD.size.x, GOLD if c.points > 0 else DIM, 11).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in Cfg.ATTRS.size():
		var k: String = Cfg.ATTRS[i]
		var r := Rect2(CARD.position + Vector2(7, 25 + i * 30), Vector2(CARD.size.x - 14, 28))
		_box(r, GOLD if i == pick else UI.BRONZE.darkened(0.55), Color(0.19, 0.135, 0.095) if i == pick else Color(0.1, 0.082, 0.077))
		_text(Cfg.ATTR_NAMES[k], r.position + Vector2(7, 5), 60, GOLD if i == pick else TEXT, 10)
		var words := _text(Cfg.ATTR_WORDS[k], r.position + Vector2(66, 0), 158, DIM)
		words.position.y = r.position.y + roundf((r.size.y - _height(words)) / 2.0) - 1
		var minus := Rect2(r.position + Vector2(229, 5), Vector2(17, 17))
		var plus := Rect2(r.position + Vector2(276, 5), Vector2(17, 17))
		_sign(minus, false, int(put.get(k, 0)) > 0)
		_sign(plus, true, c.points > 0 and c.attrs[k] < Growth.most(c))
		_text(str(c.attrs[k]), Vector2(minus.end.x, r.position.y + 3), 30, UI.GOOD_COL if int(put.get(k, 0)) > 0 else TEXT, 12).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hits.append({"rect": minus, "act": func(): pick = i; take(k)})
		hits.append({"rect": plus, "act": func(): pick = i; add(k)})
		hits.append({"rect": r, "act": func(): pick = i; _refresh()})
	_button(Rect2(14, 308, 100, 20), "Back", false, false, turn.bind(false))
	_button(Rect2(312, 308, 110, 20), "Choose for me", false, false, for_me)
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
	for line in [["Role", k.role.replace(" / ", " and ")], ["Weapon", k.weapon], ["Good at", k.good], ["Weak spot", k.weak], ["You are", Village.LIVES.get(Village.role(_cls()), Village.RESTS)]]:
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
	if row == ROW_NAME and was != (fmod(_blink, 1.0) < 0.5):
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
	if stats:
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
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			get_viewport().set_input_as_handled()
			turn(true)
			return
		_:
			return
	get_viewport().set_input_as_handled()


# The second page. True if the key was used.
func _stats_key(k: int, echo: bool) -> bool:
	match k:
		KEY_UP, KEY_W, KEY_DOWN, KEY_S:
			pick = posmod(pick + (-1 if k in [KEY_UP, KEY_W] else 1), Cfg.ATTRS.size())
			_refresh()
		KEY_RIGHT, KEY_D, KEY_EQUAL, KEY_KP_ADD:
			add(Cfg.ATTRS[pick])
		KEY_LEFT, KEY_A, KEY_MINUS, KEY_KP_SUBTRACT:
			take(Cfg.ATTRS[pick])
		KEY_F:
			for_me()
		KEY_ESCAPE, KEY_BACKSPACE:
			turn(false)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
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
		ROW_RACE:
			pick_race(race_i + step)
		ROW_CLASS:
			pick_class(cls_i + step)
		ROW_SEX:
			pick_sex(sex_i + step)
