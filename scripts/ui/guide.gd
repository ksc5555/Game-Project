extends CanvasLayer
# A short lesson outside of battles, the first time something new is seen: walking and the signs in the village, the gear,
# who stands where (in the deep forest, before the first battle), a level-up (on the road, right after the village falls). After that there are only the lessons of the Abyss. One box and a gold frame round what it
# speaks of. The game waits.
#
#   Enter / tap   go on        T   skip all lessons
# What was learned is kept in company.flags.lessons, like the lessons of the first fights
# (scripts/battle/lessons.gd). An old save that never had lessons is left alone.

const UI = preload("res://scripts/ui/ui_theme.gd")
const VIEW := Vector2(640, 360)
const W := 300.0
const Options = preload("res://scripts/ui/options.gd")
const SHOWN := [0, 1, 2, 3, 4, 5, 6, 7, 8, 11, 13, 14]      # the first keys to know, out of the list in the settings (options.gd)

const Cfg = preload("res://scripts/core/cfg.gd")
const NeedsS = preload("res://scripts/ui/needs_bar.gd")
const ABYSS := ["doors", "abyss", "lab_bag", "lab_rest", "chest"]      # these are for later; all others end with the village
const Deaths = preload("res://scripts/data/deaths.gd")
const NEXT := {"level": "level_line", "level_line": "level_back", "front_row": "back_row", "back_row": "places"}      # one after the other
const TOP := ["company", "needs", "supplies", "book", "keys", "doors", "abyss"]      # these stand at the top of the screen, however tall it is; the box itself stays in the middle
const DO := ["walk", "talk", "company"]         # these are done, not read: the game goes on, and the box stays until it was tried

# id -> [title, words, what the gold frame goes round, where the box stands (if not in the usual place)]
const LIST := {
	"walk": ["Walking", "Arrows or WASD. Take a few steps.", Rect2()],
	"needs": ["The whole party", "Everyone shares these. When they get bad:", Rect2(3, 2, 268, 33)],
	"supplies": ["What we carry", "Torches, camp kits, medicine, water, food and gold.", Rect2(452, 3, 185, 24)],
	"book": ["Quests", "This book keeps your quests.", Rect2()],
	"keys": ["Settings and controls", "The cog opens the settings. These are the keys:", Rect2()],
	"village": ["Finding your way", "Follow the arrow marked Next.", Rect2(438, 27, 198, 33)],
	"talk": ["Talking", "Stand beside somebody and press E or Enter.", Rect2()],
	"level": ["Level up", "You are stronger now, and you have points to spend. Press + to use one.", Rect2(322, 40, 298, 172), Vector2(14, 120)],
	"level_line": ["What does it do?", "This line tells you, before you choose.", Rect2(22, 298, 596, 50), Vector2(170, 226)],
	"level_back": ["Changed your mind?", "Press - to take a point back, until you close this page.", Rect2(530, 60, 28, 150), Vector2(216, 226)],
	"company": ["Your company", "Press F to choose who stands in front.", Rect2()],
	"front_row": ["The front row", "Every demon can reach them. Put tough people here.", Rect2(), Vector2(170, 38)],
	"back_row": ["The back row", "Only some demons can reach them.", Rect2(16, 98, 608, 190), Vector2(170, 38)],
	"places": ["Moving somebody", "Enter picks them up. Left and Right carry them.", Rect2(16, 98, 608, 190), Vector2(170, 38)],
	"gear": ["Gear", "Each person wears their own gear. The bag is shared.", Rect2(24, 44, 286, 246), Vector2(330, 120)],
	"doors": ["The Abyss", "Up and Down take the doors in the middle.", Rect2()],
	"abyss": ["Your torch", "Light keeps demons away. Tap here for a new torch.", Rect2()],
	"lab_bag": ["Gold", "What you find is yours once you climb out.", Rect2(), Vector2(170, 60)],
	"lab_rest": ["A cold camp", "You can rest here, once.", Rect2(), Vector2(170, 60)],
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
	if known == null or "skip" in known or id_ in known or not (id_ in ABYSS or co.flags.get("stage", "") in Deaths.BEFORE or (id_.begins_with("level") and co.flags.get("stage", "") == "trek")):
		return false
	if id_ in DO:
		if on.get_tree().get_first_node_in_group("guide") != null:      # it is there already
			return true
	else:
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
	if not id in DO:
		_was = get_tree().paused
		get_tree().paused = true
		UI.veil(self, Color(0.02, 0.015, 0.015, 0.35))
	sheet = Node2D.new()
	add_child(sheet)
	UI.keep_centred(self, sheet, VIEW)
	sheet.draw.connect(_paint)


func close() -> void:
	if id in DO:
		company.flags.lessons.append(id)
	else:
		get_tree().paused = _was
	company.save()
	queue_free()
	if NEXT.has(id):
		tell(get_parent(), company, NEXT[id], get_parent()._zone("back") if id == "front_row" else Rect2())


func _process(dt: float) -> void:
	_t += dt
	sheet.queue_redraw()


func lines() -> Array:
	return UI.wrap(LIST[id][1], 10, W - 24.0)


# Where the frame is, on the sheet.
func frame() -> Rect2:
	return Rect2(lit.position - Vector2(0, sheet.position.y if id in TOP else 0.0), lit.size)


# The box stands where it does not cover what it speaks of.
func box() -> Rect2:
	var h := 42.0 + lines().size() * 13.0 + (SHOWN.size() * 13.0 + 3.0 if id == "keys" else 0.0) + (74.0 if id == "needs" else 0.0)
	if LIST[id].size() > 3:
		return Rect2(LIST[id][3], Vector2(W, h))
	var y := 74.0 if id == "needs" or id in DO else 110.0
	var x := (VIEW.x - W) / 2.0
	if lit.size.y > 200.0:              # beside or over the lower half of a list
		y = 236.0
	return Rect2(x, y, W, h)


func _paint() -> void:
	if lit.has_area():
		sheet.draw_rect(frame(), Color(UI.GOLD, 0.65 + 0.35 * sin(_t * 4.0)), false, 1.0)
	var r := box()
	UI.draw_panel(sheet, r, UI.GOLD, Color(0.09, 0.07, 0.06, 0.98))
	UI.draw_text(sheet, LIST[id][0], r.position + Vector2(12, 16), 12, UI.GOLD)
	var l := lines()
	for i in l.size():
		UI.draw_text(sheet, l[i], r.position + Vector2(12, 31 + i * 13), 10, UI.PARCHMENT)
	if id == "keys":                    # the keys themselves
		for i in SHOWN.size():
			var k: Array = Options.KEYS[SHOWN[i]]
			UI.draw_text(sheet, k[0], r.position + Vector2(12, 47 + i * 13), 10, UI.GOLD)
			UI.draw_text(sheet, UI.cap(k[1]), r.position + Vector2(118, 47 + i * 13), 10, UI.PARCHMENT)
	if id == "needs":                   # what each of them does to everybody
		var y := r.position.y + 28 + l.size() * 13
		for q in Cfg.NEED_ORDER:
			_need(r.position.x + 14, y, NeedsS.ICONS[q], Cfg.NEEDS[q].stages[1], NeedsS.HURTS[q][1])
			y += 18.0
		_need(r.position.x + 14, y, "dread", Cfg.STRESS_STAGES[2], NeedsS.HURTS.stress[2])
	if not id in DO:
		UI.draw_go_on(sheet, Vector2(r.position.x + 12, r.end.y - 5))
	UI.draw_text(sheet, "Skip the lessons", Vector2(r.position.x, r.end.y - 5), 8, UI.DIM, W - 10, 2)


func _need(x: float, y: float, icon: String, word: String, what: String) -> void:
	sheet.draw_texture(UI.icon(icon, true), Vector2(x, y))
	UI.draw_text(sheet, word, Vector2(x + 24, y + 12), 9, UI.GOLD)
	UI.draw_text(sheet, UI.cap(what), Vector2(x + 84, y + 12), 9, UI.PARCHMENT)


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
	if id in DO:                         # only the way to skip is taken; everything else is for the game
		var tapped: bool = event is InputEventMouseButton and event.pressed and Rect2(box().end - Vector2(110, 18), Vector2(110, 18)).has_point(event.position - sheet.position)
		if tapped or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_T):
			get_viewport().set_input_as_handled()
			_skip()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = event.position - sheet.position
		var r := box()
		if id == "keys" and frame().has_point(at):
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
