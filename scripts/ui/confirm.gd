extends CanvasLayer
# "Are you sure?" One question on a small note over a shop, before gold is spent or something is given away.
#   Left / Right   choose a button      Enter / tap   press it      Esc   no
# The keys are not written on the screen: only the buttons.

const UI = preload("res://scripts/ui/ui_theme.gd")
const VIEW := Vector2(640, 360)
const Stall = preload("res://scripts/ui/stall.gd")
const NOTE := preload("res://assets/sprites/ui/book/note.png")
const BOX := Rect2(212, 100, 216, 144)
const YES := Rect2(228, 192, 88, 25)
const NO := Rect2(324, 192, 88, 25)
const WIDE := 122.0                 # room for the words beside the picture

var icon := ""
var title := ""
var text := ""
var words := ["Yes", "No"]
var then: Callable
var yes := true                     # which button is lit
var sheet: Node2D
var ink: Array = []


static func ask(on: Node, icon_: String, title_: String, text_: String, then_: Callable, words_ := ["Yes", "No"]) -> Node:
	var c = load("res://scripts/ui/confirm.gd").new()
	c.icon = icon_
	c.title = title_
	c.text = text_
	c.then = then_
	c.words = words_
	on.add_child(c)
	return c


func _ready() -> void:
	layer = 7
	process_mode = Node.PROCESS_MODE_ALWAYS
	UI.veil(self, Color(0.02, 0.015, 0.015, 0.55))
	sheet = Node2D.new()
	add_child(sheet)
	sheet.position = UI.centred(self, VIEW)
	sheet.draw.connect(_paint)
	ink = _lines()


func answer(yes_: bool) -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	if yes_:
		then.call()


func _paint() -> void:
	Stall.twice(sheet, NOTE, BOX.position)
	Stall.twice(sheet, UI.icon(icon), Vector2(227, 111))
	for l in ink:
		sheet.draw_string(UI.hand(), l[1], l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[2], l[3])
	Stall.strap(sheet, YES, words[0], yes)
	Stall.strap(sheet, NO, words[1], not yes)


# The words, on as many lines as they need: [words, where, size, colour]. A long name gets smaller letters.
func _lines(big := 17, small := 13) -> Array:
	var out := []
	var y := 134.0 if text != "" else 142.0      # alone, it stands beside the middle of the picture
	var parts := [[title, big, Stall.INK]]
	var fits := UI.hand().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x <= WIDE
	for t in [text] if fits else text.replace(". ", ".|").split("|"):      # too long: every sentence on its own line
		parts.append([t, small, Stall.PALE])
	for part in parts:
		var row := ""
		for w in part[0].split(" ", false):
			var more: String = w if row == "" else row + " " + w
			if row != "" and UI.hand().get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, part[1]).x > WIDE:
				out.append([row, Vector2(295, y), part[1], part[2]])
				y += part[1] + 1
				row = w
			else:
				row = more
		if row != "":
			out.append([row, Vector2(295, y), part[1], part[2]])
			y += part[1] + (4 if part[1] == big else 1)
	return out if y - small <= 190.0 or big < 17 else _lines(13, 11)


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = event.position - sheet.position
		if YES.has_point(at):
			answer(true)
		elif NO.has_point(at) or not BOX.has_point(at):
			answer(false)
	elif event is InputEventKey and event.pressed:
		if event.echo:
			pass
		elif event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			answer(yes)
		elif event.physical_keycode in [KEY_LEFT, KEY_A, KEY_UP, KEY_W, KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S]:
			yes = event.physical_keycode in [KEY_LEFT, KEY_A, KEY_UP, KEY_W]
			sheet.queue_redraw()
		elif event.physical_keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
			answer(false)
	else:
		return
	get_viewport().set_input_as_handled()
