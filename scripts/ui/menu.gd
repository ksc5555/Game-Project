extends CanvasLayer
# A panel with a question: the title screen's companies, "are you sure?", a lost fight.
# Pauses the game while it is open.
#
# open(title, body, options, cb): press a number, or Enter if there are no options.
#   options = Dictionaries: {"text": String, "ok": bool (optional)}
#   cb      = called with [index], or [] when there was nothing to choose

const Sound = preload("res://scripts/core/sound.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")

var panel: PanelContainer
var title_l: Label
var body_l: Label
var opts_l: Label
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
	opts_l = _label(box, 9, Color(0.95, 0.88, 0.74))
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
	var lines: Array = []
	for i in options.size():
		var o: Dictionary = options[i]
		var off := "" if o.get("ok", true) else "   - not possible"
		lines.append("%d   %s%s" % [i + 1, o.text, off])
	opts_l.text = "\n".join(lines)
	opts_l.visible = not options.is_empty()
	if options.is_empty():
		foot_l.text = "Enter to continue"
	else:
		foot_l.text = "Press a number to choose      O  settings"


############################################ Input #############################################

func _unhandled_input(event: InputEvent) -> void:
	if not is_open or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if Time.get_ticks_msec() - opened_at < 250:
		return            # don't let the key that opened the panel also answer it
	var k: int = event.physical_keycode
	if k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE:
		if options.is_empty():
			_close([])
		get_viewport().set_input_as_handled()
		return
	var idx := -1
	if k >= KEY_1 and k <= KEY_9:
		idx = k - KEY_1
	elif k >= KEY_KP_1 and k <= KEY_KP_9:
		idx = k - KEY_KP_1
	if idx < 0 or idx >= options.size():
		return
	get_viewport().set_input_as_handled()
	choose(idx)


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
