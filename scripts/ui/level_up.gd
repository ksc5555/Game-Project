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
const Stall = preload("res://scripts/ui/stall.gd")
const CAMP := preload("res://assets/sprites/ui/city/gear_camp.png")
const VIEW := Vector2(640, 360)
const CARD := Rect2(24, 44, 286, 246)       # the picture they stand in (as on the gear page)
const LIST := Rect2(326, 62, 290, 20)       # the first attribute
const ROW := 21.0
const NUMBERS := Vector2(326, 214)
const INFO := Rect2(24, 300, 592, 46)
const LATER := Rect2(552, 9, 64, 18)
const DONE := Rect2(524, 314, 80, 18)
const DARK := Color(0.086, 0.067, 0.059)
const LIT := Color(0.15, 0.106, 0.078)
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

func _box(r: Rect2, edge: Color, lit := false) -> void:
	sheet.draw_rect(r, edge)
	sheet.draw_rect(r.grow(-1), LIT if lit else DARK)


func _more() -> bool:
	return range(people.size()).any(func(i): return i != who and people[i].points > 0)


func _paint() -> void:
	_hot = []
	if people.is_empty():
		return
	var glow := 0.5 + 0.5 * sin(_t * 3.0)
	sheet.draw_string(UI.TITLE_FONT, Vector2(24, 25), "Level up", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.GOLD.lightened(0.3 * glow))
	UI.draw_button(sheet, LATER, "Later")
	_hot.append({"rect": LATER, "call": close})
	for i in people.size():
		var r := Rect2(326 + i * 40, 4, 34, 34)
		_box(r, UI.GOLD if i == who else UI.BRONZE.darkened(0.45), i == who)
		var f := UI.portrait(people[i].look())
		if f != null:
			sheet.draw_texture(f, r.position + Vector2.ONE, Color.WHITE if i == who else Color(0.55, 0.53, 0.53))
		if people[i].points > 0:            # still something to choose
			UI.draw_arrow_up(sheet, r.end - Vector2(6, 11), UI.GOLD)
		_hot.append({"rect": r, "call": set_who.bind(i)})
	_paint_person()
	_paint_points()
	_paint_numbers()
	_paint_info()


func _paint_person() -> void:
	var c = hero()
	sheet.draw_rect(CARD.grow(2), Color(0.04, 0.03, 0.03))
	sheet.draw_rect(CARD.grow(1), UI.BRONZE.darkened(0.45))
	sheet.draw_texture(CAMP, CARD.position)
	var foot := Vector2(167, 270)
	for i in 7:                             # a soft light behind them
		sheet.draw_circle(foot - Vector2(0, 90), 108.0 - i * 13.0, Color(UI.GOLD, 0.016))
	Stall.person(sheet, c.look(), foot.x, foot.y)
	for i in 22:                            # sparks that rise
		var a := fposmod(_t * 0.4 + i * 0.37, 1.0)
		sheet.draw_rect(Rect2((foot + Vector2(-100.0 + fposmod(i * 47.0, 200.0), -a * 200.0)).round(), Vector2(2, 2)), Color(UI.GOLD, 0.7 * (1.0 - a)))
	var before: int = company.risen.get(c.id, c.level)      # opened with L: nothing new, only points
	var p := CARD.position
	UI.shade(sheet, Rect2(p + Vector2(0, 0), Vector2(CARD.size.x, 44)), 0.8, 0.0)
	UI.draw_text(sheet, c.name, p + Vector2(10, 19), 13, UI.GOLD)
	UI.draw_text(sheet, c.class_title(), p + Vector2(10, 32), 9, UI.PARCHMENT)
	var word := "Level %d" % c.level
	UI.draw_text(sheet, word, p + Vector2(0, 19), 13, UI.GOLD if before < c.level else UI.PARCHMENT, CARD.size.x - 10, 2)
	UI.shade(sheet, Rect2(p + Vector2(0, CARD.size.y - 30), Vector2(CARD.size.x, 30)), 0.0, 0.85)
	UI.draw_xp(sheet, CARD.position + Vector2(10, 236), CARD.size.x - 20, Growth.share(c.level, c.xp), Growth.bar_words(c.level, c.xp), "To level %d" % (c.level + 1) if c.level < Growth.MAX else "Experience")
	if before < c.level:
		var hp := int((c.level - 1) * Growth.each(c, 0)) - int((before - 1) * Growth.each(c, 0))
		UI.draw_text(sheet, "+%d Health" % hp, p + Vector2(0, 32), 9, UI.GOOD_COL, CARD.size.x - 10, 2)
		UI.draw_text(sheet, "+%s Attack" % _short(snappedf((c.level - before) * Growth.each(c, 1), 0.1)), p + Vector2(0, 45), 9, UI.GOOD_COL, CARD.size.x - 10, 2)


func _short(v: float) -> String:
	return str(int(v)) if v == floorf(v) else "%.1f" % v


func _paint_points() -> void:
	var c = hero()
	UI.draw_text(sheet, "%d point%s to spend" % [c.points, "" if c.points == 1 else "s"] if c.points > 0 else "All points are spent", LIST.position + Vector2(0, -7), 11, UI.GOLD if c.points > 0 else UI.DIM)
	for i in Cfg.ATTRS.size():
		var k: String = Cfg.ATTRS[i]
		var r := Rect2(LIST.position + Vector2(0, i * ROW), LIST.size)
		var on := i == pick
		var new: int = _put[who].get(k, 0)
		_box(r, UI.GOLD if on else UI.BRONZE.darkened(0.6), on)
		var idle: bool = Growth.useless(c, k)
		UI.draw_text(sheet, Cfg.ATTR_NAMES[k], r.position + Vector2(10, 14), 10, UI.GOLD if on else (UI.DIM if idle else UI.PARCHMENT))
		if idle:
			UI.draw_text(sheet, "No benefit", r.position + Vector2(90, 14), 8, UI.HP_COL.lightened(0.35), 108, 2)
		var minus := Rect2(r.position + Vector2(208, 2), Vector2(16, 16))
		var plus := Rect2(r.position + Vector2(268, 2), Vector2(16, 16))
		_button(minus, "-", new > 0)
		_button(plus, "+", c.points > 0 and c.attrs[k] < Growth.most(c, k))
		UI.draw_text(sheet, str(c.attr(k)), Vector2(minus.end.x, r.position.y + 15), 13, UI.GOOD_COL if new > 0 else UI.PARCHMENT, 44, 1)
		_hot.append({"rect": minus, "call": func(): pick = i; take(k)})
		_hot.append({"rect": plus, "call": func(): pick = i; add(k)})
		_hot.append({"rect": r, "call": func(): pick = i})


func _button(r: Rect2, word: String, ok: bool) -> void:
	_box(r, UI.GOLD if ok else UI.BRONZE.darkened(0.6), ok)
	var col: Color = UI.GOLD if ok else UI.BRONZE.darkened(0.3)      # drawn, not written: a letter never sits in the middle
	sheet.draw_rect(Rect2(r.position + Vector2(4, 7), Vector2(8, 2)), col)
	if word == "+":
		sheet.draw_rect(Rect2(r.position + Vector2(7, 4), Vector2(2, 8)), col)


# Every number as it is with the new points; what has risen is green.
func _paint_numbers() -> void:
	var was: Dictionary = _was[who].sheet
	var now: Dictionary = Gear.sheet(hero())
	var i := 0
	for k in now:
		var up: bool = snappedf(now[k], 0.1) > snappedf(was[k], 0.1)
		var r := Rect2(NUMBERS + Vector2(roundf(i % 3 * 99.4), i / 3 * 26), Vector2(92, 23))
		_box(r, UI.GOOD_COL.darkened(0.45) if up else UI.BRONZE.darkened(0.6))
		UI.draw_text(sheet, k, r.position + Vector2(6, 15), 8, UI.PARCHMENT if up else UI.DIM)
		UI.draw_text(sheet, _short(snappedf(now[k], 0.1)), r.position + Vector2(0, 16), 10, UI.GOOD_COL if up else UI.PARCHMENT, 86, 2)
		i += 1


# The bar at the bottom: what the chosen attribute is for, exactly what one more point would bring, and the button.
func _paint_info() -> void:
	var k: String = Cfg.ATTRS[pick]
	_box(INFO, UI.GOLD)
	var p := INFO.position + Vector2(12, 0)
	UI.draw_text(sheet, Cfg.ATTR_NAMES[k], p + Vector2(0, 20), 13, UI.GOLD)
	UI.draw_text(sheet, Cfg.ATTR_WORDS[k], p + Vector2(0, 36), 9, UI.PARCHMENT)
	var brings: Array = Growth.brings(hero(), k)
	var full: bool = hero().attrs[k] >= Growth.most(hero(), k)
	var words: String = "It cannot go any higher now." if full else ("The %s does not benefit from this." % hero().class_title() if brings.is_empty() else "+1:  " + ",  ".join(brings))
	UI.draw_text(sheet, words, p + Vector2(100, 20), 9, UI.DIM if full or brings.is_empty() else UI.GOOD_COL)
	UI.draw_button(sheet, DONE, "Next" if _more() else "Done", hero().points == 0)
	_hot.append({"rect": DONE, "call": next})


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
