extends CanvasLayer
# Character creation, shown before the prologue. Humans only for now.
#   Name:   type it (Backspace deletes); empty = a default name
#   Sex:    Man / Woman
#   Colour: pick a skin colour swatch (Cfg.PRESET_SWATCH); it sets skin and hair colour
#   Class:  decides the basic gear; every look wears that class's kit
# Up/Down pick a row, Left/Right change it, Enter begins. Emits done({name, cls, sex, preset}).
# Your character is always bareheaded with the same haircut (one for men, one for women);
# the look changes skin and hair colour only, the class changes the gear.

signal done(hero: Dictionary)

const Cfg = preload("res://scripts/core/cfg.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")
const SCALE := 3.0
const GOLD := UI.GOLD
const DIM := UI.DIM
const TEXT := UI.PARCHMENT

var row := 0
var hero_name := ""
var _blink := 0.0
var sex_i := 0
var preset_i := 0
var cls_i := 0
var rows_l: Array = []
var gear_l: Label
var stats_l: Label
var preview: Sprite2D
var swatches: Array = []        # one ColorRect per colour choice
var swatch_frame: Panel         # bronze frame around the chosen colour
var _t := 0.0
var _sheet := ""


######################################## Screen Layout #########################################

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.04, 0.045)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var title := _label("Create your Character", 20, GOLD)
	title.add_theme_font_override("font", UI.TITLE_FONT)
	title.position = Vector2(0, 16)
	title.size = Vector2(640, 24)
	var crest := UI.crest()
	crest.position = Vector2(320 - 10, 6)
	add_child(crest)
	var rule := UI.divider(300)
	rule.position = Vector2(170, 40)
	add_child(rule)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _label("An ordinary villager, before the fall.", 8, DIM)
	sub.position = Vector2(0, 44)
	sub.size = Vector2(640, 12)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Preview: the actual game sheet, scaled up, on a dark plinth.
	# Panels share the game's UI kit (ui/ui_theme.gd): dark fill in a bronze filigree frame.
	_panel(Vector2(92, 64), Vector2(200, 246))
	_panel(Vector2(312, 64), Vector2(296, 246))
	var floor_ := ColorRect.new()
	floor_.color = Color(0.16, 0.14, 0.12)
	floor_.position = Vector2(93, 286)
	floor_.size = Vector2(198, 3)
	add_child(floor_)
	preview = Sprite2D.new()
	preview.centered = false
	preview.scale = Vector2(SCALE, SCALE)
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(preview)
	# Options
	for i in 4:
		var l := _label("", 11, TEXT)
		l.position = Vector2(330, 80 + i * 30)
		rows_l.append(l)
	# Colour row: just the swatches, the chosen one framed
	swatch_frame = Panel.new()
	swatch_frame.add_theme_stylebox_override("panel", UI.thin_box(0.0))
	swatch_frame.size = Vector2(18, 18)
	add_child(swatch_frame)
	for i in Cfg.PRESET_ORDER.size():
		var r := ColorRect.new()
		r.size = Vector2(12, 12)
		r.color = Cfg.PRESET_SWATCH[Cfg.PRESET_ORDER[i]]
		r.position = Vector2(396 + i * 24, 80 + 2 * 30 + 1)
		add_child(r)
		swatches.append(r)
	var close := _label(">", 11, TEXT)
	close.position = Vector2(396 + Cfg.PRESET_ORDER.size() * 24, 80 + 2 * 30)
	gear_l = _label("", 8, TEXT)
	gear_l.position = Vector2(330, 206)
	gear_l.size = Vector2(270, 30)
	gear_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_l = _label("", 8, DIM)
	stats_l.position = Vector2(330, 238)
	stats_l.size = Vector2(270, 30)
	var foot := _label("Up / Down  choose      Left / Right  change      type your name      Enter  begin", 8, DIM)
	foot.position = Vector2(0, 326)
	foot.size = Vector2(640, 12)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	get_tree().paused = true
	_refresh()


func _panel(pos: Vector2, size: Vector2) -> void:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.panel_box())
	p.position = pos
	p.size = size
	add_child(p)


func _label(t: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02, 0.95))
	add_child(l)
	return l


######################################## Current Choice ########################################

func _hero() -> Dictionary:
	var sx: String = Cfg.SEXES.keys()[sex_i]
	var n := hero_name.strip_edges()
	return {"name": n if n != "" else Cfg.DEFAULT_NAMES[sx], "cls": Cfg.CLASS_ORDER[cls_i], "sex": sx, "preset": Cfg.PRESET_ORDER[preset_i]}


func _refresh() -> void:
	var h := _hero()
	var c: Dictionary = Cfg.CLASSES[h.cls]
	var shown := hero_name
	if row == 0 and fmod(_blink, 1.0) < 0.5:
		shown += "_"
	elif hero_name == "":
		shown = Cfg.DEFAULT_NAMES[h.sex]
	rows_l[0].text = "%sName    %s" % ["> " if row == 0 else "  ", shown]
	var vals := [Cfg.SEXES[h.sex], "", c.name]
	var names := ["Sex", "Colour", "Class"]
	for i in 3:
		var sel := i + 1 == row
		if i == 1:
			rows_l[i + 1].text = "%s%-6s  <" % ["> " if sel else "  ", names[i]]
		else:
			rows_l[i + 1].text = "%s%-6s  <  %s  >" % ["> " if sel else "  ", names[i], vals[i]]
	for i in 4:
		rows_l[i].add_theme_color_override("font_color", GOLD if i == row else TEXT)
	var chosen: ColorRect = swatches[preset_i]
	swatch_frame.position = chosen.position - Vector2(3, 3)
	gear_l.text = "Basic gear:  " + str(c.gear)
	var how: String = {"melee": "close combat", "arrow": "shoots from range", "fireball": "fire from range",
		"smite": "smites, heals allies"}[c.kind]
	stats_l.text = "Health %d    Damage %d    %s" % [int(c.hp), int(c.dmg), how]
	var key := Cfg.human_key(h.cls, h.sex, h.preset, true)
	if key != _sheet:
		_sheet = key
		var a: Dictionary = Cfg.anim_def(key)
		preview.texture = load(a.file)
		preview.hframes = int(a.cols)
		preview.vframes = int(a.rows)
		var cell := float(Cfg.ANIM_CELL)
		preview.position = Vector2(192 - cell * SCALE / 2.0, 286 - (Cfg.ANIM_FEET + 1) * SCALE)
		_t = 0.0


# Show the kit in motion: idle, a short walk, then the class's attack.
###################################### Preview Animation #######################################

func _process(dt: float) -> void:
	_t += dt
	var was := fmod(_blink, 1.0) < 0.5
	_blink += dt
	if row == 0 and was != (fmod(_blink, 1.0) < 0.5):
		_refresh()
	if preview.texture == null:
		return
	var a: Dictionary = Cfg.anim_def(_sheet)
	var loop := fmod(_t, 5.0)
	var r := 2
	var f := 0
	if loop < 2.0:
		r = int(a.idle[0])
		f = int(loop / float(a.idle[2])) % int(a.idle[1])
	elif loop < 3.6:
		r = int(a.walk[0])
		f = int((loop - 2.0) / float(a.walk[2])) % int(a.walk[1])
	else:
		r = int(a.attack[0])
		f = mini(7, int((loop - 3.6) / 0.11))
	preview.frame = r * int(a.cols) + f


############################################ Input #############################################

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed:
		return
	var k: int = event.physical_keycode
	# Typing the name: letters, space, apostrophe and hyphen while the Name row is picked.
	if row == 0:
		if k == KEY_BACKSPACE:
			hero_name = hero_name.substr(0, maxi(0, hero_name.length() - 1))
			get_viewport().set_input_as_handled()
			_refresh()
			return
		var ch := char(event.unicode) if event.unicode > 0 else ""
		if ch != "" and (ch.to_upper() != ch.to_lower() or ch in [" ", "'", "-"]):
			if hero_name.length() < Cfg.NAME_MAX and not (ch == " " and hero_name.ends_with(" ")):
				hero_name += ch.to_upper() if hero_name == "" or hero_name.ends_with(" ") else ch
			get_viewport().set_input_as_handled()
			_refresh()
			return
	if event.echo:
		return
	var step := 0
	match k:
		KEY_UP, KEY_W:
			row = (row + 3) % 4
		KEY_DOWN, KEY_S:
			row = (row + 1) % 4
		KEY_LEFT, KEY_A:
			step = -1
		KEY_RIGHT, KEY_D:
			step = 1
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			get_viewport().set_input_as_handled()
			get_tree().paused = false
			done.emit(_hero())
			queue_free()
			return
		_:
			return
	get_viewport().set_input_as_handled()
	if step != 0:
		match row:
			1:
				sex_i = posmod(sex_i + step, Cfg.SEXES.size())
			2:
				preset_i = posmod(preset_i + step, Cfg.PRESET_ORDER.size())
			3:
				cls_i = posmod(cls_i + step, Cfg.CLASS_ORDER.size())
	_refresh()
