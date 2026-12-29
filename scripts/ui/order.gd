extends CanvasLayer
# Who stands where: everybody side by side as in a battle, the back row on the left, the front row on the
# right, on the path through the deep forest. Opened with F or the two heads at the top, wherever one walks, and by itself
# in the deep forest, before the first battle.
#
#   Left / Right     choose somebody           Enter / E   pick them up, put them down
#   while held       Left / Right carry them one place on, over the line into the other row
#   R                straight to the other row     F / Esc   close
# Mouse or finger: tap somebody, then tap the place where they should stand.
# The order is the order of party.members, the rows are party.rows: both are saved with the party.

signal closed

const Sound = preload("res://scripts/core/sound.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const Guide = preload("res://scripts/ui/guide.gd")
const FIELD := preload("res://assets/sprites/ui/city/order_field.png")      # made by Race Sprites/_tier1_tools/order_28dec/field.py
const BANNER := preload("res://assets/sprites/ui/banner.png")
const VIEW := Vector2(640, 360)
const STAGE := Rect2(16, 98, 608, 190)      # where one can tap people and places
const FOOT := 272.0                 # where the back row stands; the front row is a little nearer
const NEAR := 7.0
const SLOT := 100.0                 # px between two people
const GAP := 34.0                   # the line between the rows
const RIGHT := 592.0                # the foremost one
const BIG := 2.0
const TRAY := 296.0                 # the dark foot of the page: who is chosen
const FACE := Rect2(20, 298, 50, 50)
const LEAVE := Rect2(558, 12, 64, 18)
const SWAP := Rect2(526, 304, 96, 18)
const WARM := Color(1.0, 0.62, 0.3)         # the light on the ground: the front row's, the back row's
const COOL := Color(0.55, 0.68, 0.9)

static var _pics := {}

var company
var sel := 0                        # in the line, counted from the foremost one
var held := false
var sheet: Node2D
var _t := 0.0


########################################### Setup ############################################

func open(co) -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	company = co
	UI.veil(self, Color(0.02, 0.015, 0.015, 0.95))
	sheet = Node2D.new()
	add_child(sheet)
	UI.keep_centred(self, sheet, VIEW)
	sheet.draw.connect(_paint)
	get_tree().paused = true
	Guide.tell(self, co, "front_row", _zone("front"))


func close() -> void:
	company.save()
	get_tree().paused = false
	closed.emit()
	queue_free()


########################################### The Line #########################################

# Everybody from the foremost to the last: the front row, then the back row.
func line() -> Array:
	return company.party.in_row("front", false) + company.party.in_row("back", false)


func _fronts() -> int:
	return company.party.in_row("front", false).size()


# Where the i-th one of the line stands.
func spot(i: int) -> float:
	return RIGHT - 38.0 - SLOT * i - (GAP if i >= _fronts() else 0.0)


# The part of the stage that belongs to a row; an empty one keeps room for one.
func _zone(row: String) -> Rect2:
	var edge := RIGHT + 12.0 - SLOT * maxf(1.0, _fronts()) - GAP / 2.0
	if row == "front":
		return Rect2(edge, STAGE.position.y, STAGE.end.x - edge, STAGE.size.y)
	return Rect2(STAGE.position.x, STAGE.position.y, edge - STAGE.position.x, STAGE.size.y)


func _set_line(front: Array, back: Array) -> void:
	var p = company.party
	p.members = front + back
	for c in front:
		p.rows[c.id] = "front"
	for c in back:
		p.rows[c.id] = "back"


# One place on: d = 1 towards the demons, -1 away from them. Over the line it is the other row.
func carry(d: int) -> void:
	var front: Array = company.party.in_row("front", false)
	var back: Array = company.party.in_row("back", false)
	var c = line()[sel]
	var mine: Array = front if c in front else back
	var i: int = mine.find(c)
	if i - d >= 0 and i - d < mine.size():
		mine[i] = mine[i - d]
		mine[i - d] = c
	elif d > 0 and c in back:
		back.erase(c)
		front.append(c)
	elif d < 0 and c in front:
		front.erase(c)
		back.push_front(c)
	else:
		return
	_set_line(front, back)
	sel = line().find(c)
	Sound.ui("ui_pick")


# Straight to the place of the i-th one, who makes room.
func _swap(i: int) -> void:
	var all := line()
	var n := _fronts()
	var c = all[sel]
	all[sel] = all[i]
	all[i] = c
	_set_line(all.slice(0, n), all.slice(n))
	sel = i


func other_row() -> void:
	var c = line()[sel]
	var front: Array = company.party.in_row("front", false)
	var back: Array = company.party.in_row("back", false)
	if c in front:
		front.erase(c)
		back.push_front(c)
	else:
		back.erase(c)
		front.append(c)
	_set_line(front, back)
	sel = line().find(c)


########################################### Drawing ##########################################

func _process(dt: float) -> void:
	_t += dt
	sheet.queue_redraw()


func _paint() -> void:
	sheet.draw_texture(FIELD, Vector2.ZERO)
	UI.shade(sheet, Rect2(0, 0, 640, 64), 1.0, 0.0)
	for row in ["back", "front"]:
		_light(row)
	UI.shade(sheet, Rect2(0, 262, 640, TRAY - 262), 0.0, 0.8)
	_border()
	var all := line()
	for i in range(all.size() - 1, -1, -1):       # the foremost one last, over the others
		if i != sel:
			_person(all[i], i)
	_person(all[sel], sel)
	for row in ["back", "front"]:
		_banner(row)
	UI.draw_tray(sheet, TRAY)
	_info(all[sel])
	sheet.draw_string(UI.TITLE_FONT, Vector2(24, 28), "Who stands where", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.GOLD)
	UI.draw_button(sheet, LEAVE, "Done")


# A row's own light, lying on the road.
func _light(row: String) -> void:
	var z := _zone(row)
	var c := WARM if row == "front" else COOL
	var y := _foot(row) - 1.0
	for k in 4:
		var w := z.size.x - 14.0 - k * 22.0
		if w > 10.0:
			var h := 26.0 - k * 5.0
			sheet.draw_set_transform(Vector2(z.position.x + z.size.x / 2.0, y), 0.0, Vector2(1.0, h / w))
			sheet.draw_circle(Vector2.ZERO, w / 2.0, Color(c, 0.05))
	sheet.draw_set_transform(Vector2.ZERO)


# The border between the rows: a few strokes across the road.
func _border() -> void:
	var x := _zone("front").position.x
	for i in 5:
		sheet.draw_rect(Rect2(x + 5.0 - i * 3.0, FOOT - 8.0 + i * 5.0, 2, 3), Color(UI.GOLD, 0.6))


func _banner(row: String) -> void:
	var z := _zone(row)
	var word := "Front row" if row == "front" else "Back row"
	var w := minf(z.size.x - 6.0, 124.0)
	var r := Rect2(roundf(z.position.x + (z.size.x - w) / 2.0), 100, w, 20)
	var here: bool = company.party.row_of(line()[sel]) == row
	for q in [[r.position.x, 14.0, 0.0, 14.0], [r.position.x + 14.0, w - 28.0, 14.0, 20.0], [r.end.x - 14.0, 14.0, 34.0, 14.0]]:      # its two ends stay as they are
		sheet.draw_texture_rect_region(BANNER, Rect2(q[0], 100, q[1], 20), Rect2(q[2], 0, q[3], 18))
	var wide := UI.text_w(word, 10) + 20.0
	var x := roundf(r.position.x + (w - wide) / 2.0)
	sheet.draw_texture(UI.icon("shield" if row == "front" else "arrows", true), Vector2(x, 103))
	UI.draw_text(sheet, word, Vector2(x + 20, 114), 10, UI.GOLD if here else UI.PARCHMENT)


func _foot(row: String) -> float:
	return FOOT + (NEAR if row == "front" else 0.0)


# Somebody's picture, standing at x.
func _figure(file: String, x: float, foot: float, col: Color) -> Vector2:
	if not _pics.has(file):
		var pic: Texture2D = load(file)
		_pics[file] = [pic, Rect2(pic.get_image().get_used_rect())]
	var u: Rect2 = _pics[file][1]
	var s := u.size * BIG
	sheet.draw_texture_rect_region(_pics[file][0], Rect2(Vector2(x - s.x / 2.0, foot - s.y).round(), s), u, col)
	return s


func _person(c, i: int) -> void:
	var x := spot(i)
	var chosen := i == sel
	var foot := _foot(company.party.row_of(c))
	sheet.draw_set_transform(Vector2(x, foot - 1), 0.0, Vector2(1.0, 0.17))
	for k in 5:                          # a shadow under everybody, a golden light under the chosen one
		sheet.draw_circle(Vector2.ZERO, 42.0 - k * 7.0, Color(UI.GOLD, 0.11) if chosen else Color(0.02, 0.01, 0.01, 0.2))
	sheet.draw_set_transform(Vector2.ZERO)
	var there: bool = c.alive() and c.away == 0
	var lift := 5.0 if chosen and held else 0.0
	var s := _figure(c.look(), x, foot - lift, (Color.WHITE if chosen else Color(0.8, 0.76, 0.75)) if there else Color(0.2, 0.19, 0.21))
	if not chosen:
		return
	var beat := 1.0 if fmod(_t, 1.0) < 0.5 else 0.0
	if held:                             # it can go both ways
		var y := foot - s.y / 2.0
		for d in [-1.0, 1.0]:
			if (d > 0.0 and i == 0 and company.party.row_of(c) == "front") or (d < 0.0 and i == line().size() - 1 and company.party.row_of(c) == "back"):
				continue
			var p := Vector2(x + d * (46.0 + beat), y)
			for g in [[2.0, Color(0.05, 0.03, 0.03, 0.9)], [0.0, UI.GOLD]]:
				sheet.draw_colored_polygon(PackedVector2Array([p + Vector2((7.0 + g[0] * 1.5) * d, 0), p + Vector2(-g[0] * d, -7.0 - g[0] * 1.5), p + Vector2(-g[0] * d, 7.0 + g[0] * 1.5)]), g[1])
	else:
		var y := foot - s.y - 9.0 + beat
		sheet.draw_colored_polygon(PackedVector2Array([Vector2(x - 5, y), Vector2(x + 5, y), Vector2(x, y + 6)]), UI.GOLD)


func _short(c) -> String:            # "Brother Anselm" is Anselm
	return c.name.split(" ")[-1] if c.name.begins_with("Brother ") or c.name.begins_with("Sister ") else c.name.split(" ")[0]


# The foot of the page: face, name, where they feel at home, and what their place means.
func _info(c) -> void:
	sheet.draw_rect(FACE.grow(2), Color(0.03, 0.02, 0.02))
	sheet.draw_rect(FACE.grow(1), UI.GOLD)
	sheet.draw_rect(FACE, Color(0.13, 0.1, 0.09))
	var f := UI.portrait(c.look())
	if f != null:
		sheet.draw_texture_rect(f, FACE, false)
	var x := FACE.end.x + 14.0
	sheet.draw_string(UI.TITLE_FONT, Vector2(x, 312), c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.GOLD)
	UI.draw_text(sheet, c.class_title(), Vector2(x + 8 + UI.TITLE_FONT.get_string_size(c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, 312), 9, UI.DIM)
	var front: bool = company.party.row_of(c) == "front"
	if Cfg.CLASSES[c.cls].either_row:
		sheet.draw_texture(UI.icon("charm", true), Vector2(x, 317))
	else:
		sheet.draw_texture(UI.icon("shield" if c.default_row() == "front" else "arrows", true), Vector2(x, 317))
	UI.draw_text(sheet, home(c), Vector2(x + 18, 328), 10, UI.PARCHMENT)
	if front or _fronts() == 0:
		_alert(Vector2(x + 5, 334))
	else:
		sheet.draw_texture(UI.icon("ail_ward", true), Vector2(x, 333))
	if _fronts() == 0:
		UI.draw_text(sheet, "Nobody is in front, so every demon can reach everybody.", Vector2(x + 18, 344), 10, UI.BAD_COL)
	else:
		UI.draw_text(sheet, ("Every demon can reach %s here." if front else "Only some demons can reach %s here.") % _short(c), Vector2(x + 18, 344), 10, UI.PARCHMENT)
	UI.draw_button(sheet, SWAP, "To the back" if front else "To the front")
	UI.draw_text(sheet, "Left, Right: carry" if held else "Left, Right: choose", Vector2(400, 336), 8, UI.DIM, 222, 2)
	UI.draw_text(sheet, "Enter: put down" if held else "Enter: pick up", Vector2(400, 348), 8, UI.DIM, 222, 2)


# An exclamation mark: every demon can get here.
func _alert(at: Vector2) -> void:
	for q in [[-1, -1, 6, 9], [-1, 8, 6, 5]]:
		sheet.draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color(0.05, 0.02, 0.02))
	sheet.draw_rect(Rect2(at, Vector2(4, 5)), UI.BAD_COL)
	sheet.draw_rect(Rect2(at + Vector2(1, 5), Vector2(2, 2)), UI.BAD_COL)
	sheet.draw_rect(Rect2(at + Vector2(1, 9), Vector2(2, 2)), UI.BAD_COL)
	sheet.draw_rect(Rect2(at, Vector2(1, 5)), UI.BAD_COL.lightened(0.3))


static func home(c) -> String:
	if Cfg.CLASSES[c.cls].either_row:
		return "Good in both rows."
	return "Best in the front row." if c.default_row() == "front" else "Best in the back row."


############################################ Input ###########################################

func _input(event: InputEvent) -> void:
	if is_queued_for_deletion() or get_tree().get_first_node_in_group("guide") != null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tap(event.position - sheet.position)
	elif event is InputEventKey and event.pressed:
		if event.is_command_or_control_pressed():      # full screen
			return
		var k: int = event.physical_keycode
		if k in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]:
			var d := 1 if k in [KEY_RIGHT, KEY_D] else -1
			if held:
				carry(d)
			else:
				sel = clampi(sel - d, 0, line().size() - 1)
		elif event.echo:
			pass
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			held = not held
		elif k == KEY_R:
			other_row()
		elif k in [KEY_F, KEY_ESCAPE, KEY_BACKSPACE]:
			close()
	else:
		return
	get_viewport().set_input_as_handled()


func _tap(at: Vector2) -> void:
	if LEAVE.has_point(at):
		close()
		return
	if SWAP.has_point(at):
		other_row()
		return
	if not STAGE.has_point(at):
		return
	for i in line().size():
		if absf(at.x - spot(i)) < SLOT / 2.0:
			if held and i != sel:
				_swap(i)
				held = false
			elif i == sel:
				held = not held
			else:
				sel = i
				held = true
			return
	if held:                            # an empty place: over the line
		if (company.party.row_of(line()[sel]) == "front") != _zone("front").has_point(at):
			other_row()
		held = false
