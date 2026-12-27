extends CanvasLayer
# A short lesson outside of battles, the first time something new is seen: the streets, a shop, the
# smithy, the war map, a level-up, the gear, the quest board, a camp, the Abyss, a chest. One box and a gold frame round what it speaks of. The game waits.
#
#   Enter / tap   go on        T   skip all lessons
# What was learned is kept in company.flags.lessons, like the lessons of the first fights
# (scripts/battle/lessons.gd). An old save that never had lessons is left alone.

const UI = preload("res://scripts/ui/ui_theme.gd")
const VIEW := Vector2(640, 360)
const W := 300.0

# id -> [title, words, what the gold frame goes round, where the box stands (if not in the usual place)]
const LIST := {
	"keys": ["Controls", "All the keys are in the settings. Tap the cog, or press Esc.", Rect2()],
	"village": ["Finding your way", "Follow the arrow marked Next.", Rect2(346, 27, 290, 17)],
	"city": ["The capital", "Follow Next. Map takes you anywhere.", Rect2(346, 27, 290, 17)],
	"shop": ["Shops", "Red: you need it now. Gold: good to have.", Rect2(8, 72, 330, 262)],
	"smithy": ["The smithy", "A green arrow means better than what somebody wears now.", Rect2(212, 32, 216, 306)],
	"map": ["The war map", "Follow the gold pin. A ? is a place nobody has explored.", Rect2(4, 284, 632, 74)],
	"level": ["Level up", "Spend your points. You can undo it until you close.", Rect2(198, 76, 254, 166), Vector2(170, 252)],
	"gear": ["Gear", "Each person wears their own gear. The rest is in the bag.", Rect2(8, 32, 196, 306), Vector2(236, 120)],
	"board": ["The quest board", "Take a job, do it, then come back to Hale for your gold.", Rect2(4, 32, 632, 262), Vector2(170, 272)],
	"camp": ["The camp", "Rest here. Everyone gets one task.", Rect2(4, 286, 632, 72), Vector2(170, 70)],
	"abyss": ["Your torch", "It burns down as you walk. Tap it to light a new one.", Rect2()],
	"chest": ["Locked chests", "Two people may try. Then the lock jams.", Rect2(), Vector2(170, 60)],
}

var company
var id := ""
var lit := Rect2()                  # the gold frame
var _was := false                   # the game stood still already
var _t := 0.0
var sheet: Node2D


# Say it, if it is new. on = the screen it belongs to, frame = what to light up, if it is not always the same.
# True = the box is open now.
static func tell(on: Node, co, id_: String, frame := Rect2()) -> bool:
	if not co.flags.has("lessons") and co.flags.get("stage", "") == "village":      # a new game
		co.flags["lessons"] = []
	var known = co.flags.get("lessons")
	if known == null or "skip" in known or id_ in known:
		return false
	known.append(id_)
	var g = load("res://scripts/ui/guide.gd").new()
	g.company = co
	g.id = id_
	g.lit = frame if frame.has_area() else LIST[id_][2]
	on.add_child(g)
	return true


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("guide")
	_was = get_tree().paused
	get_tree().paused = true
	UI.veil(self, Color(0.02, 0.015, 0.015, 0.35))
	sheet = Node2D.new()
	add_child(sheet)
	sheet.position = UI.centred(self, VIEW)
	sheet.draw.connect(_paint)


func close() -> void:
	company.save()
	get_tree().paused = _was
	queue_free()


func _process(dt: float) -> void:
	_t += dt
	sheet.queue_redraw()


func lines() -> Array:
	return UI.wrap(LIST[id][1], 10, W - 24.0)


# The box stands where it does not cover what it speaks of.
func box() -> Rect2:
	var h := 42.0 + lines().size() * 13.0
	if LIST[id].size() > 3:
		return Rect2(LIST[id][3], Vector2(W, h))
	var y := 60.0 if id == "map" else 110.0
	var x := (VIEW.x - W) / 2.0
	if lit.size.y > 200.0:              # beside or over the lower half of a list
		y = 236.0
	return Rect2(x, y, W, h)


func _paint() -> void:
	if lit.has_area():
		sheet.draw_rect(lit, Color(UI.GOLD, 0.65 + 0.35 * sin(_t * 4.0)), false, 1.0)
	var r := box()
	UI.draw_panel(sheet, r, UI.GOLD, Color(0.09, 0.07, 0.06, 0.98))
	UI.draw_text(sheet, LIST[id][0], r.position + Vector2(12, 16), 12, UI.GOLD)
	var l := lines()
	for i in l.size():
		UI.draw_text(sheet, l[i], r.position + Vector2(12, 31 + i * 13), 10, UI.PARCHMENT)
	UI.draw_go_on(sheet, Vector2(r.position.x + 12, r.end.y - 5))
	UI.draw_text(sheet, "Skip the lessons", Vector2(r.position.x, r.end.y - 5), 8, UI.DIM, W - 10, 2)


func _skip() -> void:
	company.flags.lessons.append("skip")
	close()


# The lesson about the keys leads straight to them.
func _keys() -> void:
	close()
	get_tree().call_group("settings", "show_keys")


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = event.position - sheet.position
		var r := box()
		if id == "keys" and lit.has_point(at):
			_keys()
		elif Rect2(r.end - Vector2(110, 18), Vector2(110, 18)).has_point(at):
			_skip()
		else:
			close()
	elif event is InputEventKey and event.pressed:
		if event.echo or _t < 0.25:         # not the key that opened the page
			pass
		elif event.physical_keycode == KEY_T:
			_skip()
		elif id == "keys" and event.physical_keycode in [KEY_ESCAPE, KEY_O]:
			_keys()
		elif event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E, KEY_ESCAPE]:
			close()
	else:
		return
	get_viewport().set_input_as_handled()
