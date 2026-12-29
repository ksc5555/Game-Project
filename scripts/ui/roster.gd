extends Node2D
# The company screen: the party alone in the dark, as in the black scene after the first death.
# The chosen one stands in the light with their sheet beside them. Back row on the left, front
# row on the right, nearer the enemy.
#
#   Left / Right (or click someone)  choose a member
#   R                                move them to the other row
#   F                                who stands where (the whole line)
#   G                                equipment
#   Up / Down, Enter                 choose a button, press it
#   Esc or C                         back to the street
#   X                                let them go: the living wait at the guild, the dead are buried
#   L                                look at every place of the act
# Every change is saved at once.

signal set_out
signal parted(id)                   # one of the village has something to say before they go
signal look                         # a tour of every painted place

const Cfg = preload("res://scripts/core/cfg.gd")
const Gear = preload("res://scripts/data/gear.gd")
const Ending = preload("res://scripts/data/ending.gd")
const GearS = preload("res://scripts/ui/gear_screen.gd")
const OrderS = preload("res://scripts/ui/order.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")
const Growth = preload("res://scripts/data/growth.gd")

const VoidS = preload("res://scripts/battle/battle_scene.gd")

const Confirm = preload("res://scripts/ui/confirm.gd")
const DO := [["Gear", "gear"], ["Change places", "row"], ["Let them go", "go"], ["Back", "back"]]      # the buttons under the company's sheet

const SLOT := 78.0              # px between people in a row
const ROW_GAP := 26.0           # extra space between the back row and the front row
const DIMMED := 0.42            # brightness of everybody but the chosen one

var company
var sel := 0
var figures: Array = []         # [{c, f, label}] in party order
var dark                        # the black stage they stand on
var pool: Sprite2D              # the light under the chosen one
var marker: Polygon2D
var ui: CanvasLayer
var details: Control
var side: Panel                 # frame around the member sheet, sized to fit it
var status_l: Label
var buttons: Node2D
var at := 0                     # the marked button
var said := ""                  # why somebody cannot go
var _t := 0.0


######################################### Setup ##############################################

func setup(company_) -> void:
	company = company_
	marker = Polygon2D.new()
	marker.polygon = PackedVector2Array([Vector2(-4, 0), Vector2(4, 0), Vector2(0, 5)])
	marker.color = UI.GOLD
	marker.z_index = 5
	dark = VoidS.new()
	add_child(dark)
	dark.setup("void", [], [])
	dark.hint.visible = false
	dark.set_process_unhandled_input(false)      # its keys are for the look test
	_make_pool()
	dark.ground.add_child(marker)
	ui = CanvasLayer.new()
	ui.layer = 3
	add_child(ui)
	_build_ui()
	_place()
	_refresh()


# A soft round light on the ground.
func _make_pool() -> void:
	pool = Sprite2D.new()
	pool.texture = UI.round_light([Color(0.84, 0.72, 0.48, 0.34), Color(0.84, 0.72, 0.48, 0.0)], 64)
	pool.scale = Vector2(1.9, 0.42)
	dark.ground.add_child(pool)
	dark.ground.move_child(pool, 1)      # over the ground picture, under everybody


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
	buttons = Node2D.new()
	buttons.draw.connect(_draw_buttons)
	ui.add_child(buttons)
	side = Panel.new()
	side.add_theme_stylebox_override("panel", UI.panel_box())
	side.position = Vector2(394, 10)
	side.size = Vector2(236, 232)
	ui.add_child(side)
	details = Control.new()
	details.position = Vector2(406, 20)
	details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(details)


# One figure per member, back row first (left), then the front row (right), centred.
func _place() -> void:
	for f in figures:
		f.f.shadow.queue_free()
		f.f.queue_free()
		f.label.queue_free()
	figures.clear()
	var p = company.party
	var front: Array = p.in_row("front", false)
	var back: Array = p.in_row("back", false)
	var n := front.size() + back.size()
	var wide := (n - 1) * SLOT + (ROW_GAP if not front.is_empty() and not back.is_empty() else 0.0)
	var x := (VoidS.VIEW.x + wide) / 2.0      # the front row's first member stands foremost (rightmost)
	for c in front:
		_figure(c, x, false)
		x -= SLOT
	if not front.is_empty():
		x -= ROW_GAP
	for c in back:
		_figure(c, x, true)
		x -= SLOT
	# Selection follows party order.
	figures.sort_custom(func(a, b): return p.members.find(a.c) < p.members.find(b.c))


func _figure(c, x: float, back: bool) -> void:
	var f = dark._fighter(c.look(), false, false, x, dark.ground.get_child(3), dark.ground.get_child(2))
	f.place(f.position - Vector2(0, 22.0 if back else 16.0))
	var l := UI.label((c.name.split(" ")[-1] if c.name.length() > 9 else c.name) + "\n" + ("back" if back else "front"), 8, UI.PARCHMENT)
	l.size = Vector2(70, 22)
	l.position = Vector2(f.position.x - 35, Cfg.BATTLE_FRONT_Y - 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("line_spacing", -2)
	dark.ground.add_child(l)
	if c.alive() and c.points > 0:      # points to spend: a golden arrow beside the name
		var up := Node2D.new()
		up.position = Vector2(35 - roundf(UI.text_w(l.text.get_slice("\n", 0), 8) / 2.0) - 8, 3)
		up.draw.connect(func(): UI.draw_arrow_up(up, Vector2.ZERO, UI.GOLD))
		l.add_child(up)
	figures.append({"c": c, "f": f, "label": l})


######################################## Refresh #############################################

func _refresh() -> void:
	var p = company.party
	sel = clampi(sel, 0, figures.size() - 1)
	for i in figures.size():
		figures[i].label.add_theme_color_override("font_color", UI.GOLD if i == sel else UI.PARCHMENT)
	var f: Dictionary = figures[sel]
	marker.position = f.f.position
	pool.position = f.f.position + Vector2(0, -1)
	for i in figures.size():
		var alive: bool = figures[i].c.alive() and figures[i].c.away == 0
		figures[i].f.mat.set_shader_parameter("brightness", (0.95 if i == sel else DIMMED) if alive else 0.18)     # still pictures cannot fall, so the dead go dark
	# Company status
	var needs: Array = []
	for n in Cfg.NEED_ORDER:
		needs.append(p.stage_name(n))
	var sup: Array = []
	for k in Cfg.START_SUPPLIES.keys().filter(func(q): return not q in Cfg.CURES):
		sup.append("%s %d" % [Cfg.SUPPLY_NAMES[k], int(p.supplies[k])])
	status_l.text = "Gold %d\n%s\n%s" % [
		company.gold, ",  ".join(sup.slice(0, 2)) + "\n" + ",  ".join(sup.slice(2)),
		"  ".join(needs)]
	_details(f.c)
	buttons.queue_redraw()


# The chosen member's sheet: who, bars, attributes, injuries, gear.
func _details(c) -> void:
	for n in details.get_children():
		n.queue_free()
	var y := 0.0
	var name_l := UI.label(c.name, 12, UI.GOLD, true)
	details.add_child(name_l)
	y += 18
	var who := "%s %s  -  Level %d" % [c.race_name(), c.class_title(), c.level]
	_text(who, Vector2(0, y), UI.PARCHMENT)
	y += 11
	var role: String = "Leader" if c.is_leader else c.origin
	_text("%s  -  %s row" % [role, company.party.row_of(c).capitalize()] if c.away == 0 else "Ran away. Will come back.", Vector2(0, y), UI.DIM if c.away == 0 else UI.BAD_COL.lightened(0.2))
	y += 16
	_bar("Health", c.hp, c.max_hp(), UI.HP_COL, y)
	y += 12
	if c.magic_pool() != "":                # what their skills cost: Stamina, or their magic
		_bar(c.magic_name(), c.magic, c.max_magic(), UI.pool_col(c.magic_name()), y)
	else:
		_bar("Stamina", c.stamina, c.max_stamina(), UI.STAM_COL, y)
	y += 12
	_bar("Calm", c.mind, c.max_mind(), Color(0.5, 0.38, 0.6), y)
	y += 12
	if c.level < Growth.MAX:
		_bar("XP", c.xp, Growth.NEED[c.level - 1], UI.XP_COL, y)
	else:
		_bar("XP", 1, 1, UI.XP_COL, y, "highest")
	y += 16
	for i in Cfg.ATTRS.size():
		var k: String = Cfg.ATTRS[i]
		_text("%s  %d" % [Cfg.ATTR_NAMES[k], c.attr(k)], Vector2((i % 3) * 72, y + (i / 3) * 11), UI.PARCHMENT)
	y += 39
	var inj: Array = []
	for loc in c.injuries:
		inj.append("%s (%s)" % [Cfg.INJURY_NAMES[loc], c.injuries[loc]])
	_text("Wounds:  " + (", ".join(inj) if not inj.is_empty() else "none"), Vector2(0, y), UI.PARCHMENT)
	y += 13
	var on: Array = Gear.SLOTS.filter(func(s): return s in ["weapon", "armour"] or c.gear[s] != "").map(func(s): return Gear.worn_name(c, s))
	var g := _text("Wears:  " + ", ".join(on), Vector2(0, y), UI.DIM)
	g.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.custom_minimum_size.x = 212
	g.size = Vector2(212, 24)
	side.size.y = y + 46.0


func _text(t: String, pos: Vector2, col: Color) -> Label:
	var l := UI.label(t, 8, col)
	l.position = pos
	details.add_child(l)
	return l


func _bar(what: String, v: int, mx: int, col: Color, y: float, words := "") -> void:
	_text(what, Vector2(0, y - 2), UI.PARCHMENT)
	var bar := Control.new()
	bar.position = Vector2(57, y + 2)
	bar.draw.connect(func(): UI.draw_bar(bar, Vector2.ZERO, Vector2(108, 4), float(v) / maxf(1.0, mx), col))
	details.add_child(bar)
	_text(words if words != "" else "%d / %d" % [v, mx], Vector2(172, y - 2), UI.DIM)


########################################## Marker ############################################

func _process(dt: float) -> void:
	_t += dt
	marker.position.y = figures[sel].f.position.y - figures[sel].f.height - 12.0 + (1.0 if fmod(_t, 1.0) < 0.5 else 0.0)


###################################### Letting Someone Go #####################################

func _button(i: int) -> Rect2:
	return Rect2(10 + (i % 2) * 100, 114 + (i / 2) * 24, 96, 20)


func _draw_buttons() -> void:
	var c = figures[sel].c
	for i in DO.size():
		var word: String = DO[i][0]
		var dim: bool = DO[i][1] == "go" and c.is_leader
		if DO[i][1] == "go":
			word = "Bury" if c.state == "dead" else "Let go"
		UI.draw_button(buttons, _button(i), word, i == at)
		if dim:
			buttons.draw_rect(_button(i), Color(0.03, 0.025, 0.025, 0.6))
	if said != "":
		UI.draw_text(buttons, said, Vector2(12, 172), 9, UI.BAD_COL)


func _do(what: String) -> void:
	said = ""
	match what:
		"gear":
			_gear()
		"row":
			_order()
		"go":
			let_go()
		"back":
			set_out.emit()
	buttons.queue_redraw()


# The living wait at the guild (people of our village: at the tavern) and can come back. The dead are buried, and never do.
func let_go() -> void:
	var c = figures[sel].c
	if c.is_leader:
		said = "You lead the party."
	elif c.away != 0:
		said = "Wait until they are back."
	elif c.state == "dead":
		Confirm.ask(self, "bone", "Bury %s?" % _short(c), "They can never come back.", _gone.bind(c), ["Bury", "No"])
	elif company.party.reserve.size() >= Cfg.RESERVE_MAX:
		said = "The guild is full."
	else:
		Confirm.ask(self, "g_feather", "Let %s go?" % _short(c), "They will wait at the %s." % ("tavern" if Ending.VILLAGERS.has(c.id) else "guild"), _gone.bind(c))
	buttons.queue_redraw()


func _short(c) -> String:            # "Brother Anselm" is Anselm
	return c.name.split(" ")[-1] if c.name.begins_with("Brother ") or c.name.begins_with("Sister ") else c.name.split(" ")[0]


func _gone(c) -> void:
	if c.state == "dead":
		company.bury(c)
	else:
		if Ending.part(company, c):
			parted.emit(c.id)
			return
	company.save()
	sel = 0
	_place()
	_refresh()


# Who stands where (order.gd); the same one stays chosen.
func _order() -> void:
	var c = figures[sel].c
	var o = OrderS.new()
	add_child(o)
	o.open(company)
	o.sel = o.line().find(c)
	o.closed.connect(func():
		_place()
		sel = figures.map(func(f): return f.c).find(c)
		_refresh())


func _gear() -> void:
	var g = GearS.new()
	add_child(g)
	g.who = sel
	g.open(company)
	g.closed.connect(_refresh)


########################################## Input #############################################

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in DO.size():
			if _button(i).has_point(event.position):
				at = i
				_do(DO[i][1])
				get_viewport().set_input_as_handled()
				return
		for i in figures.size():
			var at: Vector2 = figures[i].f.get_global_transform().origin
			var h: float = figures[i].f.height
			if Rect2(at + Vector2(-30, -h), Vector2(60, h + 24)).has_point(event.position):
				sel = i
				said = ""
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
		KEY_UP, KEY_W, KEY_DOWN, KEY_S:
			at = posmod(at + (-1 if event.physical_keycode in [KEY_UP, KEY_W] else 1), DO.size())
			buttons.queue_redraw()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
			_do(DO[at][1])
		KEY_ESCAPE, KEY_BACKSPACE, KEY_C:
			set_out.emit()
		KEY_F when not event.is_command_or_control_pressed():
			_order()
		KEY_G:
			_gear()
		KEY_X:
			let_go()
		KEY_L:
			look.emit()
		_:
			return
	get_viewport().set_input_as_handled()


# Left / Right move the marker by where people stand on screen, not party order.
func _select_dir(d: int) -> void:
	var cur: float = figures[sel].f.position.x
	var best := -1
	var best_dx := INF
	for i in figures.size():
		var dx: float = (figures[i].f.position.x - cur) * d
		if dx > 0.0 and dx < best_dx:
			best_dx = dx
			best = i
	if best >= 0:
		sel = best
		said = ""
		_refresh()


func swap_row() -> void:
	var c = figures[sel].c
	company.party.toggle_row(c)
	company.save()
	_place()
	sel = figures.map(func(f): return f.c).find(c)
	_refresh()
