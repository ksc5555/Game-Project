extends CanvasLayer
# The quest page: what there is to do, how far it is, where to go next and what it pays. Opens with Q
# (or a tap on the book beside the needs) in the city, on the war map and in the Abyss. The game
# stands still while it is open.
#
#   Up / Down, or tap    choose a quest
#   Q / Esc              close
# What stands in it: scripts/data/quests.gd.

signal closed

const UI = preload("res://scripts/ui/ui_theme.gd")
const Quests = preload("res://scripts/data/quests.gd")
const M = preload("res://scripts/data/missions.gd")
const Sound = preload("res://scripts/core/sound.gd")
const VIEW := Vector2(640, 360)
const LIST := Rect2(8, 30, 244, 308)
const PAGE := Rect2(260, 30, 372, 308)
const ROW := 17.0
const FITS := 18                    # rows on the page at once
const HEADS := {"main": "Main quest", "quest": "Quests", "bounty": "Bounties", "open": "Not taken yet", "done": "Finished"}
const DONE := Color(0.62, 0.72, 0.45)

var company
var quests: Array = []
var pick := 0
var sheet: Node2D
var _rows: Array = []               # a heading (text) or the number of a quest
var _top := 0                       # the first row that is shown


func open(co) -> void:
	layer = 4
	process_mode = Node.PROCESS_MODE_ALWAYS
	company = co
	quests = Quests.all(co)
	var group := ""
	for i in quests.size():
		if quests[i].group != group:
			group = quests[i].group
			_rows.append(HEADS[group])
		_rows.append(i)
	UI.veil(self, Color(0.02, 0.015, 0.015, 0.94))
	sheet = Node2D.new()
	add_child(sheet)
	sheet.position = UI.centred(self, VIEW)
	sheet.draw.connect(_paint)
	get_tree().paused = true


func close() -> void:
	get_tree().paused = false
	closed.emit()
	queue_free()


func choose(i: int) -> void:
	if quests.is_empty():
		return
	pick = clampi(i, 0, quests.size() - 1)
	var r := _rows.find(pick)
	_top = clampi(_top, r - FITS + 1, maxi(0, r - 1))      # with the heading above it
	sheet.queue_redraw()


########################################## Drawing ###########################################

func _paint() -> void:
	UI.draw_text(sheet, "Quests", Vector2(0, 20), 12, UI.GOLD, 640, 1)
	UI.draw_panel(sheet, LIST)
	UI.draw_panel(sheet, PAGE)
	if quests.is_empty():
		UI.draw_text(sheet, "Nothing to do right now.", Vector2(LIST.position.x, 180), 9, UI.DIM, LIST.size.x, 1)
	for k in mini(FITS, _rows.size() - _top):
		_line(_rows[_top + k], LIST.position + Vector2(0, 1 + ROW * k))
	if _top > 0:
		_arrow(Vector2(LIST.end.x - 9, LIST.position.y + 8), -1.0)
	if _top + FITS < _rows.size():
		_arrow(Vector2(LIST.end.x - 9, LIST.end.y - 8), 1.0)
	if not quests.is_empty():
		_page(quests[pick])
	UI.draw_text(sheet, "Up / Down  choose      Q  close", Vector2(0, 352), 8, UI.DIM, 640, 1)


# One row of the list: a heading, or a quest with how far it is.
func _line(row, p: Vector2) -> void:
	if row is String:
		UI.draw_text(sheet, row, p + Vector2(8, 13), 8, UI.DIM)
		return
	var q: Dictionary = quests[row]
	if row == pick:
		sheet.draw_rect(Rect2(p + Vector2(4, 1), Vector2(LIST.size.x - 8, ROW - 1)), Color(UI.GOLD, 0.14))
		sheet.draw_rect(Rect2(p + Vector2(4, 1), Vector2(2, ROW - 1)), UI.GOLD)
	var col: Color = DONE if q.group == "done" else (UI.GOLD if row == pick else UI.PARCHMENT)
	UI.draw_text(sheet, q.name, p + Vector2(14, 13), 9, col)
	if q.group in ["main", "quest", "bounty"]:
		UI.draw_text(sheet, "%d / %d" % [q.got, q.need], p + Vector2(0, 13), 8, DONE if q.got >= q.need else UI.DIM, LIST.size.x - 18, 2)


func _page(q: Dictionary) -> void:
	var p := PAGE.position + Vector2(12, 12)
	var w := PAGE.size.x - 24.0
	var face := UI.portrait(q.face) if q.face != "" else null
	sheet.draw_rect(Rect2(p, Vector2(34, 34)), Color(0.03, 0.025, 0.025))
	if face != null:
		sheet.draw_texture(face, p + Vector2(1, 1))
	else:
		var pic := UI.icon(q.icon)
		sheet.draw_texture(pic, (p + (Vector2(34, 34) - pic.get_size()) / 2.0).round())
	UI.draw_text(sheet, q.name, p + Vector2(44, 13), 12, UI.GOLD)
	UI.draw_text(sheet, HEADS[q.group].trim_suffix("s") if q.group != "bounty" else "Bounty", p + Vector2(44, 28), 8, DONE if q.group == "done" else UI.DIM)
	var y := p.y + 52.0
	for l in UI.wrap(q.about, 9, w):
		UI.draw_text(sheet, l, Vector2(p.x, y), 9, UI.PARCHMENT)
		y += 13.0
	y += 5.0
	UI.draw_bar(sheet, Vector2(p.x, y), Vector2(w - 50, 5), float(q.got) / maxi(1, q.need), DONE if q.got >= q.need else UI.GOLD)
	UI.draw_text(sheet, "%d of %d" % [q.got, q.need], Vector2(p.x, y + 6), 8, UI.DIM, w, 2)
	y += 25.0
	for s in q.steps:
		var c := Vector2(p.x + 5, y - 3)
		for g in ([4.5, 3.0] if s[1] else [4.5]):      # full = done, ring = still to do
			_diamond(c, g, DONE if s[1] else UI.GOLD)
		if not s[1]:
			_diamond(c, 2.5, Color(0.075, 0.062, 0.06))
		for l in UI.wrap(s[0], 9, w - 18):
			UI.draw_text(sheet, l, Vector2(p.x + 18, y), 9, UI.DIM if s[1] else UI.PARCHMENT)
			y += 13.0
		if not s[1] and s[2] != "" and M.NODES[s[2]].has("foes"):
			var ours: int = company.party.leader().level
			var weak: bool = ours < M.level(s[2])
			UI.draw_text(sheet, "Demons: level %d      Current level: %d" % [M.level(s[2]), ours], Vector2(p.x + 18, y), 8, UI.BAD_COL.lightened(0.2) if weak else UI.DIM)
			y += 13.0
		y += 2.0
	if q.pay != "":
		UI.draw_text(sheet, ("Paid: " if q.group == "done" else "Reward: ") + q.pay, Vector2(p.x, PAGE.end.y - 12), 9, UI.GOLD)


func _diamond(c: Vector2, s: float, col: Color) -> void:
	sheet.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)]), col)


func _arrow(c: Vector2, way: float) -> void:
	sheet.draw_colored_polygon(PackedVector2Array([c + Vector2(-4, -2 * way), c + Vector2(4, -2 * way), c + Vector2(0, 3 * way)]), UI.GOLD)


########################################### Input ############################################

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			choose(pick + (-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1))
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var p: Vector2 = event.position - sheet.position
			if LIST.has_point(p):
				var k := _top + int((p.y - LIST.position.y - 1) / ROW)
				if k < _rows.size() and _rows[k] is int:
					choose(_rows[k])
			elif not PAGE.has_point(p):
				close()
	elif event is InputEventKey and event.pressed:
		var k: int = event.physical_keycode
		if k in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:      # held down, it runs on
			choose(pick + (-1 if k in [KEY_UP, KEY_W] else 1))
		elif not event.echo and k in [KEY_Q, KEY_ESCAPE, KEY_BACKSPACE, KEY_ENTER, KEY_KP_ENTER]:
			close()
	else:
		return
	get_viewport().set_input_as_handled()
