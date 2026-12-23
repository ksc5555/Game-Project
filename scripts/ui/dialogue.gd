extends CanvasLayer
# The dialogue box along the bottom: the speaker's face, their name, the words typed out, and
# the answers in a list at the right. The scene behind slides up by lift() so nobody is covered,
# and a small gold mark hangs over whoever speaks.
#
# open(who, name, pages, options, cb):
#   who     = the node that speaks (needs sprite_h, its height in pixels; `file` gives the face)
#   pages   = Array of Strings, typed out one after another
#   options = Array of {"text": String, "ok": bool (optional)} shown on the last page.
#             Empty = the last page closes.
#   cb      = called once with the chosen index, or -1 if closed.
# read(who, title, pages, options, cb): the same box for signs, things and choices. Nobody speaks,
# so there is no face and no mark; title = what is being looked at ("" = none).
# The scene that owns it passes on the input: advance(), choose(i) or tap(point). Up / Down move
# through the answers here.

const UI = preload("res://scripts/ui/ui_theme.gd")
const CPS := 60.0               # characters typed per second
const SIZE := 10
const LINE := 13.0
const LOW := 78.0               # the box is at least this high
const FACE := 64.0              # portraits are 32 px, shown twice as large
const OPT_W := 224.0
const WIDE := 632.0
const CALM := 0.25              # an answer cannot be given by accident in the first moment

var talking := false
var who = null
var speaker := ""
var pages: Array = []
var page := 0
var typed := 0.0
var options: Array = []
var pick := 0
var cb: Callable
var height := LOW
var _opened_frame := 0
var _face: Texture2D
var plain := false              # read, not spoken
var _lines: Array = []          # the page, broken into lines
var _rows: Array = []           # [{rect, lines}] one per answer
var _ready_t := 0.0             # since the answers appeared
var _t := 0.0

var root: Control


############################################ Setup #############################################

func _ready() -> void:
	layer = 3
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.draw.connect(_paint)
	add_child(root)
	root.visible = false


##################################### Opening and Closing ######################################

func open(who_, name_: String, pages_: Array, options_: Array, cb_: Callable) -> void:
	plain = false
	who = who_
	speaker = name_
	pages = pages_
	options = options_
	cb = cb_
	page = 0
	typed = 0.0
	pick = 0
	talking = true
	var f = who.get("file")
	_face = UI.portrait(f) if f is String and not who.has_meta("veiled") else null
	_opened_frame = Engine.get_process_frames()
	root.visible = true
	_layout()


func read(who_, title: String, pages_: Array, options_ := [], cb_ := Callable()) -> void:
	open(who_, title, pages_, options_, cb_)
	plain = true
	_face = null
	_layout()


func close(result: int = -1) -> void:
	if not talking:
		return
	talking = false
	root.visible = false
	who = null
	var c := cb
	if c.is_valid():
		c.call(result)


# How far the scene behind has to move up.
func lift() -> float:
	return height - 22.0


############################################ Layout ############################################

func _last_page() -> bool:
	return page >= pages.size() - 1


func _page_text() -> String:
	return str(pages[page]) if page < pages.size() else ""


func _left() -> float:
	return 14.0 + (FACE + 10.0 if _face != null else 4.0)


# Break the words and the answers into lines, and find how high the box must be.
func _layout() -> void:
	_ready_t = 0.0
	var asks := _last_page() and not options.is_empty()
	_lines = UI.wrap(_page_text(), SIZE, WIDE - _left() - 12.0 - (OPT_W + 8.0 if asks else 0.0))
	_rows = []
	var y := 7.0
	if asks:
		for o in options:
			var l := UI.wrap(o.text, 9, OPT_W - 28.0)
			var h := l.size() * 11.0 + 5.0
			_rows.append({"rect": Rect2(WIDE - OPT_W - 6.0, y, OPT_W, h), "lines": l})
			y += h + 2.0
	height = maxf(LOW, maxf(30.0 + _lines.size() * LINE, y + 7.0))
	root.queue_redraw()


func _origin() -> Vector2:
	var v := root.get_viewport_rect().size
	return Vector2(roundf((v.x - WIDE) / 2.0), v.y - height - 3.0)


########################################## Per Frame ###########################################

func _process(dt: float) -> void:
	if not talking:
		return
	if who == null or not is_instance_valid(who):
		close(-1)
		return
	_t += dt
	typed = minf(float(_page_text().length()), typed + CPS * dt)
	if can_choose():
		_ready_t += dt
	root.queue_redraw()


func _paint() -> void:
	if not talking or who == null or not is_instance_valid(who):
		return
	var v := root.get_viewport_rect().size
	var o := _origin()
	UI.draw_tray(root, o.y, 0.0, v.x)
	if not plain:                          # the mark over the speaker
		_mark()
	if _face != null:
		var r := Rect2(o + Vector2(7, 7), Vector2(FACE, FACE))
		UI.draw_panel(root, r.grow(1), UI.EDGE, Color(0.17, 0.145, 0.135))
		root.draw_texture_rect(_face, r, false)
	var x := o.x + _left()
	var top := 32.0 if speaker != "" else 20.0
	if speaker != "":
		UI.draw_text(root, speaker, Vector2(x, o.y + 16.0), 11, UI.GOLD)
	var left := int(typed)
	for i in _lines.size():
		if left <= 0:
			break
		UI.draw_text(root, _lines[i].substr(0, left), Vector2(x, o.y + top + i * LINE), SIZE, UI.PARCHMENT)
		left -= _lines[i].length() + 1
	if int(typed) < _page_text().length():
		return
	if _rows.is_empty():                   # a small arrow: there is more, or it is over
		var a := o + Vector2(WIDE - 14.0, height - 12.0 + 1.5 * sin(_t * 5.0))
		root.draw_colored_polygon(PackedVector2Array([a + Vector2(-4, -3), a + Vector2(4, -3), a + Vector2(0, 3)]), UI.GOLD if not _last_page() else UI.BRONZE)
		return
	for i in _rows.size():
		var r: Rect2 = _rows[i].rect
		r.position += o
		var on := i == pick
		var ok: bool = options[i].get("ok", true)
		root.draw_rect(r, UI.GOLD if on else UI.EDGE)
		root.draw_rect(r.grow(-1), Color(0.19, 0.135, 0.095) if on else Color(0.1, 0.082, 0.077))
		var col := UI.DIM if not ok else (UI.GOLD if on else UI.PARCHMENT)
		UI.draw_text(root, str(i + 1), r.position + Vector2(6, 11), 9, UI.GOLD if on else UI.BRONZE)
		for k in _rows[i].lines.size():
			UI.draw_text(root, _rows[i].lines[k], r.position + Vector2(19, 11 + k * 11), 9, col)


func _mark() -> void:
	var head: Vector2 = who.global_position + Vector2(0, -who.sprite_h - 9.0 + 1.5 * sin(_t * 4.0))
	root.draw_colored_polygon(PackedVector2Array([head + Vector2(-6, -6), head + Vector2(6, -6), head + Vector2(0, 2)]), Color(0.03, 0.02, 0.02, 0.9))
	root.draw_colored_polygon(PackedVector2Array([head + Vector2(-4, -5), head + Vector2(4, -5), head + Vector2(0, 0)]), UI.GOLD)


############################################ Input #############################################

# E / Enter / a tap: finish the line, turn the page, give the marked answer, or close.
func advance() -> void:
	if not talking or Engine.get_process_frames() == _opened_frame:
		return
	if int(typed) < _page_text().length():
		typed = float(_page_text().length())
	elif not _last_page():
		page += 1
		typed = 0.0
		_layout()
	elif options.is_empty():
		close(-1)
	elif _ready_t > CALM:
		choose(pick)


func can_choose() -> bool:
	return talking and _last_page() and not options.is_empty() and int(typed) >= _page_text().length()


func choose(i: int) -> void:
	if can_choose() and i >= 0 and i < options.size() and options[i].get("ok", true):
		close(i)


# A tap at a point on screen: on an answer it picks it, anywhere else it moves the talk on.
func tap(at: Vector2) -> void:
	if can_choose():
		for i in _rows.size():
			if _rows[i].rect.grow(1).has_point(at - _origin()):
				choose(i)
				return
	else:
		advance()


func _unhandled_input(event: InputEvent) -> void:
	if not can_choose() or not (event is InputEventKey) or not event.pressed:
		return
	var k: int = event.physical_keycode
	if k in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
		pick = posmod(pick + (-1 if k in [KEY_UP, KEY_W] else 1), options.size())
		get_viewport().set_input_as_handled()


############################################ Tests #############################################

# Used by the headless test.
func auto_answer(i: int) -> void:
	page = pages.size() - 1
	typed = float(_page_text().length())
	close(i if not options.is_empty() else -1)
