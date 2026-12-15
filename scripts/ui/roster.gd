extends Node2D
# The company screen: the party standing in its two rows on the shared stage, the chosen
# member's sheet, and what the company carries. It is the first still scene of the new game,
# laid out the way the turn-based battle will be (GDD 4.1): travelling right, the party
# stands on the left facing right, back row behind (further left), front row nearer the enemy.
#
#   Left / Right (or click someone)  choose a member
#   R                                move them to the other row
#   Enter                            set out (the war map is the next phase)
# Every change is saved at once.

signal set_out

const Cfg = preload("res://scripts/core/cfg.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")

const SLOT := 46.0              # px between people in a row
const ROW_GAP := 22.0           # extra space between the back row and the front row
const FRONT_X := -40.0          # world x of the front row's foremost slot (camera at x 0)
const FEET_Y := 0.0

var company
var sel := 0
var figures: Array = []         # [{c, sprite, label}] in party order
var marker: Polygon2D
var ui: CanvasLayer
var details: Control
var side: Panel                 # frame around the member sheet, sized to fit it
var status_l: Label
var _t := 0.0


######################################### Setup ##############################################

func setup(company_) -> void:
	company = company_
	marker = Polygon2D.new()
	marker.polygon = PackedVector2Array([Vector2(-4, 0), Vector2(4, 0), Vector2(0, 5)])
	marker.color = UI.GOLD
	marker.z_index = 5
	add_child(marker)
	ui = CanvasLayer.new()
	ui.layer = 2
	add_child(ui)
	_build_ui()
	_place()
	_refresh()


func _build_ui() -> void:
	var top := Panel.new()
	top.add_theme_stylebox_override("panel", UI.panel_box())
	top.position = Vector2(10, 10)
	top.size = Vector2(196, 96)
	ui.add_child(top)
	var head := UI.label("The Company", 12, UI.GOLD, true)
	head.position = Vector2(22, 16)
	ui.add_child(head)
	status_l = UI.label("", 8, UI.PARCHMENT)
	status_l.position = Vector2(22, 36)
	status_l.size = Vector2(176, 64)
	ui.add_child(status_l)
	side = Panel.new()
	side.add_theme_stylebox_override("panel", UI.panel_box())
	side.position = Vector2(394, 10)
	side.size = Vector2(236, 232)
	ui.add_child(side)
	details = Control.new()
	details.position = Vector2(406, 20)
	details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(details)
	var foot := UI.label("Left / Right  choose      R  change row      Enter  set out", 8, UI.DIM)
	foot.position = Vector2(0, 344)
	foot.size = Vector2(640, 12)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(foot)


# One sprite per member, lined up back row first (left) then front row (right).
func _place() -> void:
	for f in figures:
		f.sprite.queue_free()
		f.label.queue_free()
	figures.clear()
	var p = company.party
	var front: Array = p.in_row("front", false)
	var back: Array = p.in_row("back", false)
	# Front row: its first member stands foremost (rightmost).
	var x := FRONT_X
	for c in front:
		_figure(c, x)
		x -= SLOT
	if not front.is_empty():
		x -= ROW_GAP
	for c in back:
		_figure(c, x)
		x -= SLOT
	# Selection follows party order.
	figures.sort_custom(func(a, b): return p.members.find(a.c) < p.members.find(b.c))


func _figure(c, x: float) -> void:
	var a: Dictionary = Cfg.anim_def(c.sheet())
	var s := Sprite2D.new()
	s.texture = load(a.file)
	s.hframes = int(a.cols)
	s.vframes = int(a.rows)
	s.centered = false
	s.offset = Vector2(-Cfg.ANIM_CELL / 2.0, -Cfg.ANIM_FEET - 1)
	s.position = Vector2(x, FEET_Y)
	add_child(s)
	var l := UI.label(c.name.split(" ")[-1] if c.name.length() > 9 else c.name, 8, UI.PARCHMENT)
	l.size = Vector2(60, 10)
	l.position = Vector2(x - 30, FEET_Y + 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	figures.append({"c": c, "sprite": s, "label": l, "height": int(a.height)})


######################################## Refresh #############################################

func _refresh() -> void:
	var p = company.party
	sel = clampi(sel, 0, figures.size() - 1)
	for i in figures.size():
		figures[i].label.add_theme_color_override("font_color", UI.GOLD if i == sel else UI.PARCHMENT)
	var f: Dictionary = figures[sel]
	marker.position = f.sprite.position + Vector2(0, -float(f.height) - 8.0)
	# Company status
	var needs: Array = []
	for n in Cfg.NEED_ORDER:
		needs.append(p.stage_name(n))
	var sup: Array = []
	for k in Cfg.START_SUPPLIES:
		sup.append("%s %d" % [Cfg.SUPPLY_NAMES[k], int(p.supplies[k])])
	status_l.text = "Gold %d    Materials %d    Rewinds %d\n%s\n%s" % [
		company.gold, company.materials, company.rewinds, ",  ".join(sup.slice(0, 2)) + "\n" + ",  ".join(sup.slice(2)),
		"  ".join(needs)]
	_details(f.c)


# The chosen member's sheet: who, bars, attributes, injuries, gear.
func _details(c) -> void:
	for n in details.get_children():
		n.queue_free()
	var y := 0.0
	var name_l := UI.label(c.name, 12, UI.GOLD, true)
	details.add_child(name_l)
	y += 18
	var who := "%s %s  -  %s" % [c.race_name(), c.class_title(), Cfg.TIER_NAMES[c.tier]]
	_text(who, Vector2(0, y), UI.PARCHMENT)
	y += 11
	var role: String = "Leader" if c.is_leader else c.origin
	_text("%s  -  %s row" % [role, company.party.row_of(c).capitalize()], Vector2(0, y), UI.DIM)
	y += 16
	_bar("Health", c.hp, c.max_hp(), UI.HP_COL, y)
	y += 12
	_bar("Stamina", c.stamina, c.max_stamina(), UI.STAM_COL, y)
	y += 12
	if c.magic_pool() != "":
		var col: Color = {"mana": UI.MANA_COL, "faith": Color(0.7, 0.6, 0.3), "qi": Color(0.35, 0.55, 0.55)}[c.magic_pool()]
		_bar(c.magic_name(), c.magic, c.max_magic(), col, y)
		y += 12
	_bar("Mind", c.mind, c.max_mind(), Color(0.5, 0.38, 0.6), y)
	y += 16
	for i in Cfg.ATTRS.size():
		var k: String = Cfg.ATTRS[i]
		_text("%s  %d" % [Cfg.ATTR_NAMES[k], int(c.attrs[k])], Vector2((i % 3) * 72, y + (i / 3) * 11), UI.PARCHMENT)
	y += 28
	var inj: Array = []
	for loc in c.injuries:
		inj.append("%s (%s)" % [Cfg.INJURY_NAMES[loc], c.injuries[loc]])
	_text("Injuries:  " + (", ".join(inj) if not inj.is_empty() else "none"), Vector2(0, y), UI.PARCHMENT)
	y += 13
	var g := _text("Gear:  " + str(c.kit_def().gear), Vector2(0, y), UI.DIM)
	g.size = Vector2(212, 24)
	g.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.size.y = y + 46.0


func _text(t: String, pos: Vector2, col: Color) -> Label:
	var l := UI.label(t, 8, col)
	l.position = pos
	details.add_child(l)
	return l


func _bar(what: String, v: int, mx: int, col: Color, y: float) -> void:
	_text(what, Vector2(0, y - 2), UI.PARCHMENT)
	var back := ColorRect.new()
	back.color = UI.BAR_BACK
	back.position = Vector2(56, y + 1)
	back.size = Vector2(110, 6)
	details.add_child(back)
	var fill := ColorRect.new()
	fill.color = col
	fill.position = back.position + Vector2(1, 1)
	fill.size = Vector2(108.0 * clampf(float(v) / maxf(1.0, mx), 0.0, 1.0), 4)
	details.add_child(fill)
	_text("%d / %d" % [v, mx], Vector2(172, y - 2), UI.DIM)


###################################### Idle Animation ########################################

func _process(dt: float) -> void:
	_t += dt
	for f in figures:
		var a: Dictionary = Cfg.anim_def(f.c.sheet())
		var s: Sprite2D = f.sprite
		if f.c.alive():
			s.frame = int(a.idle[0]) * int(a.cols) + int(_t / float(a.idle[2])) % int(a.idle[1])
		else:
			s.frame = int(a.death[0]) * int(a.cols) + int(a.death[1]) - 1
	marker.position.y = figures[sel].sprite.position.y - float(figures[sel].height) - 12.0 + (1.0 if fmod(_t, 1.0) < 0.5 else 0.0)


########################################## Input #############################################

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var m := get_global_mouse_position()
		for i in figures.size():
			var sp: Vector2 = figures[i].sprite.position
			if Rect2(sp + Vector2(-18, -float(figures[i].height)), Vector2(36, float(figures[i].height) + 14)).has_point(m):
				sel = i
				_refresh()
				get_viewport().set_input_as_handled()
				return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_LEFT, KEY_A:
			_select_dir(-1)
		KEY_RIGHT, KEY_D:
			_select_dir(1)
		KEY_R:
			swap_row()
		KEY_ENTER, KEY_KP_ENTER:
			set_out.emit()
		_:
			return
	get_viewport().set_input_as_handled()


# Left / Right move the marker by where people stand on screen, not party order.
func _select_dir(d: int) -> void:
	var cur: float = figures[sel].sprite.position.x
	var best := -1
	var best_dx := INF
	for i in figures.size():
		var dx: float = (figures[i].sprite.position.x - cur) * d
		if dx > 0.0 and dx < best_dx:
			best_dx = dx
			best = i
	if best >= 0:
		sel = best
		_refresh()


func swap_row() -> void:
	var c = figures[sel].c
	company.party.toggle_row(c)
	company.save()
	_place()
	sel = figures.map(func(f): return f.c).find(c)
	_refresh()
