extends CanvasLayer
# The card at the end of an act: its name, what was saved, and what waits when the snow melts. E / Enter / tap goes on.

signal done

const UI = preload("res://scripts/ui/ui_theme.gd")
const Sound = preload("res://scripts/core/sound.gd")
const VIEW := Vector2(640, 360)
const LINE := 0.7                   # seconds until the next line comes

var lines: Array = []               # [text, size, colour, y]
var _t := 0.0
var _on: Node2D


func open(act: String, title: String, tally: Array, next: String, next_title: String) -> void:
	layer = 2
	Sound.place("title")
	var fill := ColorRect.new()
	fill.color = Color.BLACK
	fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fill)
	lines = [[act, 10, UI.DIM, 66.0], [title, 22, UI.GOLD, 96.0]]
	var y := 134.0
	for t in tally:
		for l in UI.wrap(t, 10, 460.0):
			lines.append([l, 10, UI.PARCHMENT, y])
			y += 17.0
	lines.append([next, 10, UI.DIM, 272.0])
	lines.append([next_title, 16, UI.GOLD, 296.0])
	_on = Node2D.new()
	_on.position = ((get_viewport().get_visible_rect().size - VIEW) / 2.0).round()
	_on.draw.connect(_draw_lines)
	add_child(_on)


func ready_() -> bool:
	return _t > lines.size() * LINE


func _process(dt: float) -> void:
	_t += dt
	_on.queue_redraw()


func _draw_lines() -> void:
	for i in lines.size():
		var a := clampf((_t - i * LINE) / 0.8, 0.0, 1.0)
		var l: Array = lines[i]
		UI.draw_text(_on, l[0], Vector2(0, l[3]), l[1], Color(l[2], a), VIEW.x, 1)
	if ready_():
		UI.draw_text(_on, "Enter  go on", Vector2(0, 344), 8, Color(UI.DIM, 0.6 + 0.4 * sin(_t * 3.0)), VIEW.x, 1)


# The first press shows everything, the second goes on.
func go_on() -> void:
	if not is_processing():             # already gone on
		return
	if not ready_():
		_t = 99.0
		return
	set_process(false)
	done.emit()


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or not is_processing():
		return
	var tap: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var key: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	if tap or key:
		get_viewport().set_input_as_handled()
		go_on()
