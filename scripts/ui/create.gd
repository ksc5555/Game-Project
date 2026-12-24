extends CanvasLayer
# Character creation (GDD 2.3): pick a race, then one of its own classes, and that class's
# card appears; then man or woman, a name, and the Lowlander's free attribute point.
#   Race, Class   tabs along the top; only the picked race's classes are shown
#   Left panel    the man and the woman of the class, the chosen one lit
#   Right panel   the class card (words from Cfg.CLASSES, numbers from data/character_data.gd)
# Up/Down pick a row, Left/Right change it, Enter begins. Everything can also be clicked or tapped.
# Emits done({name, cls, sex, gift}); the class decides the race.

signal done(hero: Dictionary)

const Skills = preload("res://scripts/data/skills.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const CharS = preload("res://scripts/data/character_data.gd")
const Sound = preload("res://scripts/core/sound.gd")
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
const ROW_GIFT := 4                 # only Lowlanders have this row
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
var gift_i := -1                    # -1 = the class's first main attribute
var hero_name := ""
var tabs: Control                   # rebuilt on every change: race, class and bottom rows
var card: Control                   # rebuilt on every change: the class card
var hits: Array = []                # [{rect, act}] what a click does
var figures := {}                   # sex -> Sprite2D
var _blink := 0.0


######################################## Screen Layout #########################################

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.04, 0.045)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var title := UI.label("Create your Character", 18, GOLD, true)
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
	var foot := UI.label("Up / Down  choose      Left / Right  change      type your name      Enter  begin      O  sound", 8, DIM)
	foot.position = Vector2(0, 343)
	foot.size = Vector2(640, 12)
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


func _has_gift() -> bool:
	return Cfg.RACES[_race()].get("free", false)


func _gift() -> String:
	if not _has_gift():
		return ""
	return Cfg.ATTRS[gift_i] if gift_i >= 0 else str(Cfg.CLASSES[_cls()].main[0])


func _rows() -> int:
	return ROW_GIFT + 1 if _has_gift() else ROW_GIFT


func _hero() -> Dictionary:
	var n := hero_name.strip_edges()
	return {"name": n if n != "" else Cfg.DEFAULT_NAMES[Cfg.RACE_ORDER[race_i]][_sex()], "cls": _cls(), "sex": _sex(), "gift": _gift()}


func pick_race(i: int) -> void:
	race_i = posmod(i, Cfg.RACE_ORDER.size())
	pick_class(0)


func pick_class(i: int) -> void:
	cls_i = posmod(i, Cfg.RACES[_race()].classes.size())
	gift_i = -1                     # the free point follows the new class until you change it
	row = mini(row, _rows() - 1)
	_refresh()


func pick_sex(i: int) -> void:
	sex_i = posmod(i, Cfg.SEXES.size())
	_refresh()


func pick_gift(step: int) -> void:
	gift_i = posmod(Cfg.ATTRS.find(_gift()) + step, Cfg.ATTRS.size())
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


# Man or woman, name, the Lowlander's free point, and Begin.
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
	if _has_gift():
		_button(Rect2(328, y, 170, 20), "Free point:  +%d %s" % [Cfg.FREE_POINT, Cfg.ATTR_NAMES[_gift()]], false, row == ROW_GIFT, func():
			row = ROW_GIFT
			pick_gift(1))
	_button(Rect2(526, y, 100, 20), "Begin", true, false, _begin)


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
		var a: Dictionary = Cfg.anim_def(Cfg.roster_key(_cls(), sx))
		var s: Sprite2D = figures[sx]
		s.texture = load(a.file)
		var used: Rect2i = s.texture.get_image().get_used_rect()
		s.position = Vector2(FIGURE_X[sx] - roundf(used.position.x + used.size.x / 2.0) * SCALE, FLOOR_Y - (int(a.feet) + 1) * SCALE)
		s.modulate = Color.WHITE if sx == _sex() else UNPICKED
		s.z_index = 1 if sx == _sex() else 0
		var i: int = Cfg.SEXES.keys().find(sx)
		hits.append({"rect": Rect2(FIGURE_X[sx] - FIGURE_W / 2.0, LEFT.position.y, FIGURE_W, LEFT.size.y), "act": pick_sex.bind(i)})


func _class_card() -> void:
	var k: Dictionary = Cfg.CLASSES[_cls()]
	var r: Dictionary = Cfg.RACES[_race()]
	var c = CharS.make("leader", "", _cls(), _sex(), _gift())
	var x := CARD.position.x + 14
	var w := CARD.size.x - 28
	var y := CARD.position.y + 9
	_text(k.name, Vector2(x, y), w, GOLD, 14, true)
	var where: String = "Front or back row" if k.either_row else str(k.row).capitalize() + " row"
	var tag := _text((k.lineage + "  -  " if k.lineage != "" else "") + where, Vector2(x, y + 5), w, DIM)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	y += 22
	y += _height(_text(k.text, Vector2(x, y), w, TEXT)) + 5
	var main: Array = k.main.map(func(m): return Cfg.ATTR_NAMES[m])
	for line in [["Role", k.role], ["Power", k.power], ["Attributes", ", ".join(main)], ["Weapon", "%s (%s)" % [k.weapon, Skills.DEALS_WORD[Skills.DEALS.get(_cls(), "magic")]]],
			["Armour", "%s (unseen)" % Cfg.ARMOUR[k.armour].name], ["Good at", k.good], ["Weakness", k.weak]]:
		_text(line[0], Vector2(x, y), 58, GOLD)
		y += _height(_text(line[1], Vector2(x + 60, y), w - 60, TEXT)) + 1
	y += 4
	var attrs: Array = Cfg.ATTRS.map(func(a): return "%s %d" % ["Luck" if a == "lck" else str(Cfg.ATTR_NAMES[a]).substr(0, 3), int(c.attrs[a])])
	var pools := "Health %d    Stamina %d    " % [c.max_hp(), c.max_stamina()]
	if c.magic_pool() != "":
		pools += "%s %d    " % [c.magic_name(), c.max_magic()]
	y += _height(_text("   ".join(attrs) + "\n" + pools + "Calm %d" % c.max_mind(), Vector2(x, y), w, TEXT)) + 4
	_text("%s:  %s.  Drawback: %s." % [r.name, r.trait, str(r.drawback).to_lower().replace("mana", "Mana").replace("mind", "Calm")],
		Vector2(x, y), w, DIM)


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
	if row == ROW_NAME and _type_name(event, k):
		get_viewport().set_input_as_handled()
		_refresh()
		return
	if event.echo:
		return
	match k:
		KEY_UP, KEY_W:
			row = posmod(row - 1, _rows())
			_refresh()
		KEY_DOWN, KEY_S:
			row = posmod(row + 1, _rows())
			_refresh()
		KEY_LEFT, KEY_A:
			_change(-1)
		KEY_RIGHT, KEY_D:
			_change(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			get_viewport().set_input_as_handled()
			_begin()
			return
		_:
			return
	get_viewport().set_input_as_handled()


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
		ROW_GIFT:
			pick_gift(step)
