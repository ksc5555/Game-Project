extends CanvasLayer
# A panel with a question: the title screen's companies, "are you sure?", a lost fight.
# Pauses the game while it is open.
#
# open(title, body, options, cb): Up / Down and Enter, a number, or a tap. Esc takes the answer that leads back.
#   options = Dictionaries: {"text": String, "ok": bool (optional), "back": bool (optional)}
#   cb      = called with [index], or [] when there was nothing to choose

const Sound = preload("res://scripts/core/sound.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")

var panel: PanelContainer
var title_l: Label
var body_l: Label
var opts_box: VBoxContainer
var rows: Array = []               # one label for each answer
var pick := 0
var foot_l: Label
var options: Array = []
var cb: Callable
var is_open := false
var opened_at := 0


############################################ Layout ############################################

func _ready() -> void:
	layer = 3
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.panel_box(14.0))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	var cr := UI.crest()
	cr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(cr)
	title_l = _label(box, 16, UI.GOLD)
	title_l.add_theme_font_override("font", UI.TITLE_FONT)
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rule := UI.divider(400)
	box.add_child(rule)
	body_l = _label(box, 9, UI.PARCHMENT)
	opts_box = VBoxContainer.new()
	opts_box.add_theme_constant_override("separation", 1)
	box.add_child(opts_box)
	foot_l = _label(box, 8, UI.DIM)
	panel.visible = false


func _label(box: Control, size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", UI.body())
	l.add_theme_font_size_override("font_size", size + (0 if size > 12 else UI.GROW))      # the title has its own font
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02, 0.95))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(400, 0)
	box.add_child(l)
	return l


##################################### Opening and Choosing #####################################

func open(title: String, body: String, opts: Array, callback: Callable) -> void:
	options = opts
	cb = callback
	title_l.text = title
	body_l.text = body
	is_open = true
	opened_at = Time.get_ticks_msec()
	panel.visible = true
	get_tree().paused = true
	_refresh()
	# centre after the labels have sized themselves
	await get_tree().process_frame
	panel.position = (panel.get_viewport_rect().size - panel.size) / 2.0


func _refresh() -> void:
	for l in rows:
		l.queue_free()
	rows.clear()
	pick = 0
	while pick < options.size() - 1 and not options[pick].get("ok", true):
		pick += 1
	for o in options:
		var l := _label(opts_box, 9, UI.PARCHMENT)
		l.text = o.text + ("" if o.get("ok", true) else "   - not possible")
		rows.append(l)
	foot_l.text = "Go on" if options.is_empty() else ""
	_light()


# The marked answer is gold, inside a gold frame.
func _light() -> void:
	for i in rows.size():
		var ok: bool = options[i].get("ok", true)
		rows[i].add_theme_color_override("font_color", UI.GOLD if i == pick else (Color(0.95, 0.88, 0.74) if ok else UI.DIM))
		rows[i].add_theme_stylebox_override("normal", _frame(i == pick))


func _frame(lit: bool) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(0.19, 0.135, 0.095) if lit else Color(0, 0, 0, 0)
	b.border_color = UI.GOLD
	b.set_border_width_all(1 if lit else 0)
	b.content_margin_left = 8.0
	b.content_margin_right = 8.0
	b.content_margin_top = 3.0
	b.content_margin_bottom = 3.0
	return b


func _turn(by: int) -> void:
	for i in options.size():
		pick = posmod(pick + by, options.size())
		if options[pick].get("ok", true):
			break                       # (what cannot be chosen is stepped over)
	_light()


############################################ Input #############################################

func _input(event: InputEvent) -> void:      # (before the settings: Esc belongs to the question first)
	if not is_open or not (event is InputEventKey or event is InputEventMouseButton) or not event.pressed or event.is_echo():
		return
	if Time.get_ticks_msec() - opened_at < 250:
		return            # don't let the key that opened the panel also answer it
	if event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		get_viewport().set_input_as_handled()
		if options.is_empty():
			_close([])
			return
		for i in rows.size():
			if rows[i].get_global_rect().has_point(event.position):
				choose(i)
				return
		return
	var k: int = event.physical_keycode
	if k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
		get_viewport().set_input_as_handled()
		if options.is_empty():
			_close([])
		else:
			choose(pick)
	elif k in [KEY_UP, KEY_W, KEY_LEFT, KEY_A, KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D]:
		get_viewport().set_input_as_handled()
		if not options.is_empty():
			_turn(-1 if k in [KEY_UP, KEY_W, KEY_LEFT, KEY_A] else 1)
	elif k in [KEY_ESCAPE, KEY_BACKSPACE]:
		for i in options.size():
			if options[i].get("back", false):
				get_viewport().set_input_as_handled()
				choose(i)
				return
	else:
		var i := k - KEY_1 if k >= KEY_1 and k <= KEY_9 else (k - KEY_KP_1 if k >= KEY_KP_1 and k <= KEY_KP_9 else -1)
		if i >= 0 and i < options.size():
			get_viewport().set_input_as_handled()
			choose(i)


func choose(idx: int) -> void:
	if options[idx].get("ok", true):
		_close([idx])


########################################### Closing ############################################

func _close(result: Array) -> void:
	Sound.ui("ui_pick")
	is_open = false
	panel.visible = false
	get_tree().paused = false
	var c := cb
	c.call(result)
