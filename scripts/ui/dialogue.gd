extends CanvasLayer
# Speech bubbles over the people you talk to. Lives on its own layer that follows the
# world camera, above the colour grade, so the parchment reads the same day and night.
#
# open(who, name, pages, options, cb):
#   pages   = Array of Strings, typed out one after another (E skips / advances)
#   options = Array of {"text": String, "ok": bool (optional)} shown on the last page;
#             number keys choose. Empty = E on the last page closes.
#   cb      = called once with the chosen index, or -1 if closed / walked away.
# cue(who) shows a small "..." bubble over someone you could talk to (null hides it).

const BUBBLE := preload("res://assets/sprites/ui/bubble.png")
const TAIL := preload("res://assets/sprites/ui/bubble_tail.png")
const CUE := preload("res://assets/sprites/ui/bubble_cue.png")
const TEXT_W := 150.0           # wrap width of the text in pixels
const PAD := Vector2(7, 5)
const CPS := 55.0               # characters typed per second
const FONT_SIZE := 8
const INK := Color(0.11, 0.08, 0.06)
const NAME_INK := Color(0.45, 0.24, 0.12)
const OFF_INK := Color(0.45, 0.4, 0.34)
const WALK_AWAY := 46.0         # the conversation ends if you walk this far away

var talking := false
var who = null
var speaker := ""
var pages: Array = []
var page := 0
var typed := 0.0
var options: Array = []
var cb: Callable
var _cue_who = null
var _opened_frame := 0

var root: Node2D
var box: NinePatchRect
var tail: Sprite2D
var name_l: Label
var text_l: Label
var opts_l: Label
var hint_l: Label
var cue_s: Sprite2D
var font: Font


############################################ Setup #############################################

func _ready() -> void:
	layer = 2
	follow_viewport_enabled = true
	font = ThemeDB.fallback_font
	root = Node2D.new()
	add_child(root)
	box = NinePatchRect.new()
	box.texture = BUBBLE
	box.patch_margin_left = 6
	box.patch_margin_right = 6
	box.patch_margin_top = 6
	box.patch_margin_bottom = 6
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(box)
	tail = Sprite2D.new()
	tail.texture = TAIL
	tail.centered = false
	root.add_child(tail)
	name_l = _label(NAME_INK)
	text_l = _label(INK)
	text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	opts_l = _label(INK)
	hint_l = _label(OFF_INK)
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cue_s = Sprite2D.new()
	cue_s.texture = CUE
	cue_s.centered = false
	add_child(cue_s)
	root.visible = false
	cue_s.visible = false


func _label(col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", FONT_SIZE)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("line_spacing", -2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
	return l


##################################### Opening and Closing ######################################

func open(who_, name_: String, pages_: Array, options_: Array, cb_: Callable) -> void:
	who = who_
	speaker = name_
	pages = pages_
	options = options_
	cb = cb_
	page = 0
	typed = 0.0
	talking = true
	_opened_frame = Engine.get_process_frames()
	root.visible = true
	cue_s.visible = false
	_layout()


func cue(who_) -> void:
	_cue_who = who_


func close(result: int = -1) -> void:
	if not talking:
		return
	talking = false
	root.visible = false
	who = null
	var c := cb
	if c.is_valid():
		c.call(result)


############################################ Layout ############################################

func _last_page() -> bool:
	return page >= pages.size() - 1


func _page_text() -> String:
	return str(pages[page]) if page < pages.size() else ""


func _text_h(t: String) -> float:
	if t == "":
		return 0.0
	return font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, TEXT_W, FONT_SIZE).y


# Size the bubble for the whole page (so it doesn't grow while typing).
func _layout() -> void:
	var y := PAD.y
	name_l.text = speaker
	name_l.position = Vector2(PAD.x, y - 2)
	y += 9.0
	var full := _page_text()
	text_l.custom_minimum_size = Vector2(TEXT_W, 0)
	text_l.size = Vector2(TEXT_W, 0)
	text_l.position = Vector2(PAD.x, y - 2)
	y += _text_h(full)
	var show_opts := _last_page() and not options.is_empty()
	opts_l.visible = show_opts
	if show_opts:
		var lines: Array = []
		for i in options.size():
			var o: Dictionary = options[i]
			lines.append("%d  %s" % [i + 1, o.text])
		opts_l.text = "\n".join(lines)
		opts_l.position = Vector2(PAD.x, y + 1)
		y += 3.0 + _text_h(opts_l.text)
	hint_l.text = "" if show_opts else ("E  >" if not _last_page() else "E")
	hint_l.size = Vector2(TEXT_W, 0)
	hint_l.position = Vector2(PAD.x, y - 3)
	y += 6.0
	box.size = Vector2(TEXT_W + PAD.x * 2.0, y + PAD.y - 2.0)


########################################## Per Frame ###########################################

func _process(dt: float) -> void:
	# the little "..." over whoever you could talk to
	if not talking and _cue_who != null and is_instance_valid(_cue_who):
		cue_s.visible = true
		cue_s.position = (_cue_who.position + Vector2(-2, -_cue_who.sprite_h - 16)).round()
	else:
		cue_s.visible = false
	if not talking:
		return
	if who == null or not is_instance_valid(who):
		close(-1)
		return
	var full := _page_text()
	typed = minf(float(full.length()), typed + CPS * dt)
	text_l.text = full.substr(0, int(typed))
	text_l.visible_characters = -1
	var done := int(typed) >= full.length()
	opts_l.modulate.a = 1.0 if done else 0.0
	# place the bubble above the speaker, tail pointing at them
	var anchor: Vector2 = who.position + Vector2(0, -who.sprite_h - 4)
	box.position = Vector2(-18, -box.size.y - tail.texture.get_height() + 2)
	tail.position = Vector2(-3, -tail.texture.get_height() - 1)
	root.position = anchor.round()
	_input_poll(done)


############################################ Input #############################################

func _input_poll(done: bool) -> void:
	if Engine.get_process_frames() == _opened_frame:
		return            # the E that opened the bubble doesn't also answer it
	var m = get_parent()
	if m != null and m.get("player") != null and absf(m.player.position.x - who.position.x) > WALK_AWAY:
		close(-1)
		return
	if Input.is_action_just_pressed("interact"):
		if not done:
			typed = float(_page_text().length())
		elif not _last_page():
			page += 1
			typed = 0.0
			_layout()
		elif options.is_empty():
			close(-1)
		return
	if not done or not _last_page() or options.is_empty():
		return
	for i in mini(options.size(), 9):
		if Input.is_physical_key_pressed(KEY_1 + i) and _key_edge(i):
			if options[i].get("ok", true):
				close(i)
			return


# number keys aren't actions; remember which were down so a held key fires once
var _down: Array = []

func _key_edge(i: int) -> bool:
	if i in _down:
		return false
	_down.append(i)
	return true


func _physics_process(_dt: float) -> void:
	for i in _down.duplicate():
		if not Input.is_physical_key_pressed(KEY_1 + i):
			_down.erase(i)


############################################ Tests #############################################

# Used by the headless test.
func auto_answer(i: int) -> void:
	typed = float(_page_text().length())
	page = pages.size() - 1
	close(i if not options.is_empty() else -1)
