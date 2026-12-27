extends CanvasLayer
# Level up. Opens by itself after a fight that raised somebody's level (company.risen), and with L as
# long as somebody has points to spend. Shows who rose, what the level brought, and lets the player put
# the points where they like: every number that would change is shown, and a point can be taken back
# until the screen is closed. The game stands still while it is open.
#
#   Up / Down        which attribute          Right / +   put a point in      Left / -   take it back
#   Enter            the next one, then done  Esc / L     later
#   Tab, 1-5         somebody else            Everything can be tapped.
# The chosen attribute says what it is for and what one more point brings. Nothing is chosen for the player,
# and it never says which attribute suits a class.
# Rules: scripts/data/growth.gd.

signal closed

const Sound = preload("res://scripts/core/sound.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const Gear = preload("res://scripts/data/gear.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Guide = preload("res://scripts/ui/guide.gd")
const VIEW := Vector2(640, 360)
const LEFT := Rect2(8, 52, 178, 284)
const MID := Rect2(194, 52, 262, 284)
const RIGHT := Rect2(464, 52, 168, 284)
const ROW := 23.0
const KEEP := ["points", "hp", "stamina", "magic", "mind"]

var company
var people: Array = []              # who has points to spend
var who := 0
var pick := 0
var sheet: Node2D
var _was: Array = []                # everybody as they were when the screen opened
var _put: Array = []                # everybody's new points: {attribute: how many}
var _hot: Array = []
var _t := 0.0


# Is there anybody to show? (Somebody alive, with points.)
static func waiting(co) -> Array:
	return co.party.living().filter(func(c): return c.points > 0)


func open(co) -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	company = co
	people = waiting(co)
	for c in people:
		var d := {"attrs": c.attrs.duplicate(), "sheet": Gear.sheet(c)}
		for k in KEEP:
			d[k] = c.get(k)
		_was.append(d)
		_put.append({})
	UI.veil(self, Color(0.02, 0.015, 0.015, 0.95))
	sheet = Node2D.new()
	add_child(sheet)
	sheet.position = UI.centred(self, VIEW)
	sheet.draw.connect(_paint)
	Sound.play("holy_dawn")
	get_tree().paused = true
	Guide.tell(self, co, "level")


func close() -> void:
	company.risen = {}
	company.save()
	get_tree().paused = false
	closed.emit()
	queue_free()


func _process(dt: float) -> void:
	_t += dt
	sheet.queue_redraw()


######################################### The Points #########################################

func hero():
	return people[who]


func add(k: String) -> void:
	if Growth.spend(hero(), k):
		_put[who][k] = int(_put[who].get(k, 0)) + 1
		Sound.ui("ui_pick")


# Back to how they were, and all the points again except this one.
func take(k: String) -> void:
	if int(_put[who].get(k, 0)) == 0:
		return
	var put: Dictionary = _put[who]
	put[k] -= 1
	_undo()
	for q in put:
		for i in put[q]:
			Growth.spend(hero(), q)
	Sound.ui("ui_pick")


func _undo() -> void:
	hero().attrs = _was[who].attrs.duplicate()
	for k in KEEP:
		hero().set(k, _was[who][k])


func set_who(i: int) -> void:
	who = posmod(i, people.size())
	pick = 0


# On to the next one who has points left, or done.
func next() -> void:
	for d in range(1, people.size()):
		var i := (who + d) % people.size()
		if people[i].points > 0:
			set_who(i)
			return
	close()


########################################### Painting #########################################

func _paint() -> void:
	_hot = []
	if people.is_empty():
		return
	var glow := 0.5 + 0.5 * sin(_t * 3.0)
	sheet.draw_rect(Rect2(0, 6, 640, 36), Color(UI.GOLD, 0.05 + 0.04 * glow))
	for y in [6.0, 41.0]:
		var half := 300.0 * minf(1.0, _t * 2.5)
		sheet.draw_rect(Rect2(320.0 - half, y, half * 2.0, 1), Color(UI.GOLD, 0.7))
	UI.draw_text(sheet, "Level up!", Vector2(0, 32), 20, UI.GOLD.lightened(0.25 * glow), 640, 1)
	_paint_person()
	_paint_points()
	_paint_numbers()


func _more() -> bool:
	return range(people.size()).any(func(i): return i != who and people[i].points > 0)


func _paint_person() -> void:
	UI.draw_panel(sheet, LEFT)
	var p := LEFT.position
	var c = hero()
	for i in people.size():
		var r := Rect2(p + Vector2(8 + i * 33, 8), Vector2(30, 30))
		sheet.draw_rect(r, UI.GOLD if i == who else UI.BRONZE.darkened(0.45))
		sheet.draw_rect(r.grow(-1), Color(0.17, 0.145, 0.135))
		var f := UI.portrait(people[i].look())
		if f != null:
			sheet.draw_texture_rect_region(f, r.grow(-1), Rect2(2, 2, 28, 28), Color.WHITE if i == who else Color(0.55, 0.53, 0.53))
		if people[i].points > 0:            # still something to choose
			sheet.draw_rect(Rect2(r.end - Vector2(6, 6), Vector2(5, 5)), UI.GOLD)
		_hot.append({"rect": r, "call": set_who.bind(i)})
	var foot := p + Vector2(LEFT.size.x / 2.0, 186)
	for i in 7:                             # a soft light behind them
		sheet.draw_circle(foot - Vector2(0, 66), 70.0 - i * 9.0, Color(UI.GOLD, 0.018))
	if not _looks.has(c.look()):            # kept: a picture that nobody holds turns white
		var pic: Texture2D = load(c.look())
		_looks[c.look()] = [pic, pic.get_image().get_used_rect()]
	var tex: Texture2D = _looks[c.look()][0]
	var used: Rect2i = _looks[c.look()][1]
	sheet.draw_set_transform((foot - Vector2(used.get_center().x, used.end.y) * 2.0).round(), 0.0, Vector2(2, 2))
	sheet.draw_texture(tex, Vector2.ZERO)
	sheet.draw_set_transform(Vector2.ZERO)
	for i in 14:                            # sparks that rise
		var a := fposmod(_t * 0.45 + i * 0.37, 1.0)
		sheet.draw_rect(Rect2((foot + Vector2(-60.0 + fposmod(i * 47.0, 120.0), -a * 128.0)).round(), Vector2(2, 2)), Color(UI.GOLD, 0.7 * (1.0 - a)))
	UI.draw_text(sheet, c.name, p + Vector2(0, 206), 12, UI.GOLD, LEFT.size.x, 1)
	UI.draw_text(sheet, "%s %s" % [c.race_name(), c.class_title()], p + Vector2(0, 219), 8, UI.DIM, LEFT.size.x, 1)
	var before: int = company.risen.get(c.id, c.level)      # opened with L: nothing new, only points
	if before < c.level:
		UI.draw_text(sheet, "Level %d  to  %d" % [before, c.level], p + Vector2(0, 243), 14, UI.PARCHMENT, LEFT.size.x, 1)
		var n: int = c.level - before
		var hp := int((c.level - 1) * Growth.each(c, 0)) - int((before - 1) * Growth.each(c, 0))
		UI.draw_text(sheet, "Health +%d,  Attack +%.1f" % [hp, n * Growth.each(c, 1)], p + Vector2(0, 259), 8, UI.GOOD_COL, LEFT.size.x, 1)
		UI.draw_text(sheet, "Healing, shields and poison +%d%%" % roundi(n * Growth.SKILL * 100.0), p + Vector2(0, 271), 8, UI.GOOD_COL, LEFT.size.x, 1)
	else:
		UI.draw_text(sheet, "Level %d" % c.level, p + Vector2(0, 247), 14, UI.PARCHMENT, LEFT.size.x, 1)
var _looks := {}                    # file -> [picture, where the figure stands in it]


func _short(v: float) -> String:
	return str(int(v)) if v == floorf(v) else "%.1f" % v


func _paint_points() -> void:
	UI.draw_panel(sheet, MID)
	var p := MID.position
	var c = hero()
	UI.draw_text(sheet, "%d point%s to spend" % [c.points, "" if c.points == 1 else "s"] if c.points > 0 else "All points are spent", p + Vector2(0, 19), 11, UI.GOLD if c.points > 0 else UI.DIM, MID.size.x, 1)
	for i in Cfg.ATTRS.size():
		var k: String = Cfg.ATTRS[i]
		var r := Rect2(p + Vector2(6, 28 + i * ROW), Vector2(MID.size.x - 12, ROW - 2))
		var on := i == pick
		sheet.draw_rect(r, UI.GOLD if on else UI.BRONZE.darkened(0.55))
		sheet.draw_rect(r.grow(-1), Color(0.19, 0.135, 0.095) if on else Color(0.1, 0.082, 0.077))
		var new: int = _put[who].get(k, 0)
		UI.draw_text(sheet, Cfg.ATTR_NAMES[k], r.position + Vector2(9, 15), 11, UI.GOLD if on else UI.PARCHMENT)
		var minus := Rect2(r.position + Vector2(182, 2), Vector2(17, 17))
		var plus := Rect2(r.position + Vector2(228, 2), Vector2(17, 17))
		_button(minus, "-", new > 0)
		_button(plus, "+", c.points > 0 and c.attrs[k] < Growth.most(c, k))
		UI.draw_text(sheet, str(c.attr(k)), Vector2(minus.end.x, r.position.y + 15), 12, UI.GOOD_COL if new > 0 else UI.PARCHMENT, 29, 1)
		_hot.append({"rect": minus, "call": func(): pick = i; take(k)})
		_hot.append({"rect": plus, "call": func(): pick = i; add(k)})
		_hot.append({"rect": r, "call": func(): pick = i})
	_paint_words(p + Vector2(12, 28 + Cfg.ATTRS.size() * ROW + 4))


# The chosen attribute: what it is for, and exactly what one more point would bring to this person.
func _paint_words(p: Vector2) -> void:
	var k: String = Cfg.ATTRS[pick]
	var wide := MID.size.x - 24
	sheet.draw_rect(Rect2(p, Vector2(wide, 1)), UI.BRONZE.darkened(0.3))
	var y := 14.0
	for line in UI.wrap(Cfg.ATTR_WORDS[k], 10, wide):
		UI.draw_text(sheet, line, p + Vector2(0, y), 10, UI.PARCHMENT)
		y += 12.0
	if hero().attrs[k] >= Growth.most(hero(), k):
		UI.draw_text(sheet, "It cannot go any higher now.", p + Vector2(0, y + 4), 9, UI.DIM)
		return
	var brings: Array = Growth.brings(hero(), k)
	UI.draw_text(sheet, "One more point:", p + Vector2(0, y + 4), 9, UI.GOLD)
	for line in UI.wrap(",  ".join(brings) if not brings.is_empty() else "Nothing for this class.", 9, wide):
		UI.draw_text(sheet, line, p + Vector2(0, y + 16), 9, UI.GOOD_COL if not brings.is_empty() else UI.DIM)
		y += 11.0


func _button(r: Rect2, word: String, ok: bool) -> void:
	sheet.draw_rect(r, UI.GOLD if ok else UI.BRONZE.darkened(0.55))
	sheet.draw_rect(r.grow(-1), Color(0.24, 0.17, 0.11) if ok else Color(0.08, 0.066, 0.062))
	var col: Color = UI.GOLD if ok else UI.BRONZE.darkened(0.3)      # drawn, not written: a letter never sits in the middle
	sheet.draw_rect(Rect2(r.position + Vector2(5, 8), Vector2(7, 1)), col)
	if word == "+":
		sheet.draw_rect(Rect2(r.position + Vector2(8, 5), Vector2(1, 7)), col)


# Every number as it was, and as it is with the new points.
func _paint_numbers() -> void:
	UI.draw_panel(sheet, RIGHT)
	var p := RIGHT.position
	var was: Dictionary = _was[who].sheet
	var now: Dictionary = Gear.sheet(hero())
	UI.draw_text(sheet, "What changes", p + Vector2(0, 20), 11, UI.GOLD, RIGHT.size.x, 1)
	var y := 42.0
	for k in now:
		var a := snappedf(was[k], 0.1)
		var b := snappedf(now[k], 0.1)
		UI.draw_text(sheet, k, p + Vector2(10, y), 9, UI.PARCHMENT if a != b else UI.DIM)
		UI.draw_text(sheet, _short(b), p + Vector2(0, y), 9, UI.GOOD_COL if b > a else UI.PARCHMENT, 118, 2)
		if a != b:
			UI.draw_text(sheet, ("+" if b > a else "") + _short(snappedf(b - a, 0.1)), p + Vector2(0, y), 9, UI.GOOD_COL, RIGHT.size.x - 10, 2)
		y += 15.0
	var done := Rect2(p + Vector2(10, RIGHT.size.y - 32), Vector2(RIGHT.size.x - 20, 22))
	for b in [[done, "Next" if _more() else "Done", next, hero().points == 0]]:
		UI.draw_panel(sheet, b[0], UI.GOLD if b[3] else UI.EDGE, Color(0.19, 0.135, 0.095))
		UI.draw_text(sheet, b[1], b[0].position + Vector2(0, 15), 10, UI.GOLD if b[3] else UI.PARCHMENT, b[0].size.x, 1)
		_hot.append({"rect": b[0], "call": b[2]})


############################################ Input ###########################################

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for h in _hot:
			if h.rect.has_point(event.position - sheet.position):
				h.call.call()
				break
	elif event is InputEventKey and event.pressed:
		var k: int = event.physical_keycode
		if k in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
			pick = posmod(pick + (-1 if k in [KEY_UP, KEY_W] else 1), Cfg.ATTRS.size())
		elif event.echo or _t < 0.5:        # the key that ended the fight must not choose anything here
			pass
		elif k in [KEY_RIGHT, KEY_D, KEY_EQUAL, KEY_KP_ADD]:
			add(Cfg.ATTRS[pick])
		elif k in [KEY_LEFT, KEY_A, KEY_MINUS, KEY_KP_SUBTRACT]:
			take(Cfg.ATTRS[pick])
		elif k == KEY_TAB:
			set_who(who + 1)
		elif k >= KEY_1 and k < KEY_1 + people.size():
			set_who(k - KEY_1)
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			next()
		elif k in [KEY_ESCAPE, KEY_BACKSPACE, KEY_L]:
			close()
	else:
		return
	get_viewport().set_input_as_handled()
