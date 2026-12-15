extends CanvasLayer
# Character creation (GDD 3.1): name, sex, colour, class and the human gift.
#   Name:   type it (Backspace deletes); empty = a default name
#   Sex:    Man / Woman
#   Colour: pick a skin colour swatch (Cfg.PRESET_SWATCH); it sets skin and hair colour
#   Class:  the race's version of each class (a human warrior is a Soldier); soldiers pick
#           sword or spear. The kit decides the gear.
#   Gift:   humans put +1 on any one attribute (GDD 3.2)
# Race is Human until the other races have class sprites (Cfg.RACES.ready).
# Up/Down pick a row, Left/Right change it, Enter begins.
# Emits done({name, race, cls, kit, sex, preset, gift}).
# Your character is always bareheaded with the same haircut (one for men, one for women);
# the look changes skin and hair colour only, the kit changes the gear.

signal done(hero: Dictionary)

const Cfg = preload("res://scripts/core/cfg.gd")
const CharS = preload("res://scripts/data/character_data.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")
const SCALE := 3.0
const GOLD := UI.GOLD
const DIM := UI.DIM
const TEXT := UI.PARCHMENT
const ROWS := 5
const ROW_Y := 78
const ROW_H := 24
const RACE := "human"

var row := 0
var hero_name := ""
var _blink := 0.0
var sex_i := 0
var preset_i := 0
var cls_i := 0
var gift_i := -1                # -1 = the class's first main attribute
var choices: Array = []         # [{cls, kit, label}] for the race
var rows_l: Array = []
var gear_l: Label
var stats_l: Label
var race_l: Label
var preview: Sprite2D
var swatches: Array = []        # one ColorRect per colour choice
var swatch_frame: Panel         # bronze frame around the chosen colour
var _t := 0.0
var _sheet := ""


######################################## Screen Layout #########################################

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	for c in Cfg.CLASS_ORDER:
		var kits: Array = Cfg.CLASSES[c].kits.get(RACE, [])
		for k in kits:
			var lbl: String = Cfg.CLASSES[c].names[RACE]
			if kits.size() > 1:
				lbl += " (%s)" % str(Cfg.KITS[k].name).split(" ")[0].to_lower()
			choices.append({"cls": c, "kit": k, "label": lbl})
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
	for i in ROWS:
		var l := _label("", 11, TEXT)
		l.position = Vector2(330, ROW_Y + i * ROW_H)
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
		r.position = Vector2(396 + i * 24, ROW_Y + 2 * ROW_H + 1)
		add_child(r)
		swatches.append(r)
	gear_l = _label("", 8, TEXT)
	gear_l.position = Vector2(330, 202)
	gear_l.size = Vector2(270, 22)
	gear_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_l = _label("", 8, DIM)
	stats_l.position = Vector2(330, 234)
	stats_l.size = Vector2(270, 50)
	race_l = _label("", 8, DIM)
	race_l.position = Vector2(330, 274)
	race_l.size = Vector2(270, 24)
	race_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	var l := UI.label(t, size, col)
	add_child(l)
	return l


######################################## Current Choice ########################################

func _gift(cls: String) -> String:
	return Cfg.ATTRS[gift_i] if gift_i >= 0 else str(Cfg.CLASSES[cls].main[0])


func _hero() -> Dictionary:
	var sx: String = Cfg.SEXES.keys()[sex_i]
	var n := hero_name.strip_edges()
	var ch: Dictionary = choices[cls_i]
	return {"name": n if n != "" else Cfg.DEFAULT_NAMES[sx], "race": RACE, "cls": ch.cls, "kit": ch.kit,
		"sex": sx, "preset": Cfg.PRESET_ORDER[preset_i], "gift": _gift(ch.cls)}


func _refresh() -> void:
	var h := _hero()
	var shown := hero_name
	if row == 0 and fmod(_blink, 1.0) < 0.5:
		shown += "_"
	elif hero_name == "":
		shown = Cfg.DEFAULT_NAMES[h.sex]
	rows_l[0].text = "%sName    %s" % ["> " if row == 0 else "  ", shown]
	var vals := [Cfg.SEXES[h.sex], "", choices[cls_i].label, "+1 " + str(Cfg.ATTR_NAMES[h.gift])]
	var names := ["Sex", "Colour", "Class", "Gift"]
	for i in 4:
		var sel := i + 1 == row
		if i == 1:
			rows_l[i + 1].text = "%s%-6s  <" % ["> " if sel else "  ", names[i]]
		else:
			rows_l[i + 1].text = "%s%-6s  <  %s  >" % ["> " if sel else "  ", names[i], vals[i]]
	for i in ROWS:
		rows_l[i].add_theme_color_override("font_color", GOLD if i == row else TEXT)
	var chosen: ColorRect = swatches[preset_i]
	swatch_frame.position = chosen.position - Vector2(3, 3)
	# The numbers come from the same rules the game uses (data/character_data.gd).
	var c = CharS.make("leader", h.name, RACE, h.cls, h.kit, h.sex, h.preset, h.gift)
	c.is_leader = true
	gear_l.text = "Gear:  " + str(c.kit_def().gear)
	var attrs: Array = []
	for k in Cfg.ATTRS:
		attrs.append("%s %d" % [str(Cfg.ATTR_NAMES[k]).substr(0, 3), int(c.attrs[k])])
	var pools := "Health %d    Stamina %d    " % [c.max_hp(), c.max_stamina()]
	if c.magic_pool() != "":
		pools += "%s %d    " % [c.magic_name(), c.max_magic()]
	pools += "Mind %d" % c.max_mind()
	stats_l.text = "  ".join(attrs) + "\n" + pools
	var r: Dictionary = Cfg.RACES[RACE]
	race_l.text = "Race: %s. %s; %s. Other races arrive with their sprites." % [r.name, r.trait, str(r.drawback).to_lower()]
	var key: String = c.sheet()
	if key != _sheet:
		_sheet = key
		var a: Dictionary = Cfg.anim_def(key)
		preview.texture = load(a.file)
		preview.hframes = int(a.cols)
		preview.vframes = int(a.rows)
		var cell := float(Cfg.ANIM_CELL)
		preview.position = Vector2(192 - cell * SCALE / 2.0, 286 - (Cfg.ANIM_FEET + 1) * SCALE)
		_t = 0.0


# Show the kit in motion: idle, then the class's attack (no walking: travel is click-based).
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
	var loop := fmod(_t, 4.0)
	var r := 2
	var f := 0
	if loop < 2.6:
		r = int(a.idle[0])
		f = int(loop / float(a.idle[2])) % int(a.idle[1])
	else:
		r = int(a.attack[0])
		f = mini(7, int((loop - 2.6) / 0.11))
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
			row = (row + ROWS - 1) % ROWS
		KEY_DOWN, KEY_S:
			row = (row + 1) % ROWS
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
				cls_i = posmod(cls_i + step, choices.size())
				gift_i = -1           # the gift follows the new class until you change it
			4:
				var cur: int = Cfg.ATTRS.find(_gift(choices[cls_i].cls))
				gift_i = posmod(cur + step, Cfg.ATTRS.size())
	_refresh()
