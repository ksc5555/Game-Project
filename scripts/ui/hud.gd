extends CanvasLayer
# HUD in the shared dark-fantasy look (ui/ui_theme.gd):
#   top left    the hero: portrait slot, name, health (red), mana (blue, casters only) and
#               stamina (green) bars; below it the treasury, one small framed box per resource
#   top centre  the objective on a title banner
#   top right   at night: the standing order, morale and fatigue bars, demons left
#   centre      big messages on a banner with the crest
#   bottom      the context hint line on a thin banner

const UI = preload("res://scripts/ui/ui_theme.gd")

var hp_bar: Bar
var mana_bar: Bar
var stam_bar: Bar
var morale_bar: Bar
var fatigue_bar: Bar
var name_l: Label
var portrait: TextureRect
var res_ls := {}
var obj_box: PanelContainer
var obj_l: Label
var squad_box: PanelContainer
var order_l: Label
var demons_l: Label
var msg_box: VBoxContainer
var msg_l: Label
var hint_box: PanelContainer
var hint_l: Label
var msg_t := 0.0
var _portrait_for := ""


# A slim framed bar drawn in code (fill colour + a darker lower half for depth).
############################################# Bars #############################################

class Bar extends Control:
	var value := 1.0
	var col := Color.RED

	func _init(c: Color, w: float) -> void:
		col = c
		custom_minimum_size = Vector2(w, 6)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.04, 0.03, 0.03))
		draw_rect(r.grow(-1), UI.BAR_BACK)
		var w := floorf((size.x - 2.0) * clampf(value, 0.0, 1.0))
		if w > 0.0:
			draw_rect(Rect2(1, 1, w, size.y - 2), col)
			draw_rect(Rect2(1, 1, w, 1), col.lightened(0.25))
			draw_rect(Rect2(1, size.y - 2, w, 1), col.darkened(0.35))
		draw_rect(r, UI.BRONZE.darkened(0.2), false)


############################################ Layout ############################################

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- hero panel, top left ---
	var hero := PanelContainer.new()
	hero.add_theme_stylebox_override("panel", UI.panel_box(7.0))
	hero.position = Vector2(4, 4)
	root.add_child(hero)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 6)
	hero.add_child(hrow)
	var slot := PanelContainer.new()
	slot.add_theme_stylebox_override("panel", UI.thin_box(1.0))
	hrow.add_child(slot)
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(28, 28)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	slot.add_child(portrait)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	hrow.add_child(col)
	name_l = UI.label("", 11, UI.GOLD, true)
	col.add_child(name_l)
	# bars stepped in length like a classic RPG frame: health longest, then mana, stamina
	hp_bar = Bar.new(UI.HP_COL, 104)
	col.add_child(hp_bar)
	mana_bar = Bar.new(UI.MANA_COL, 92)
	col.add_child(mana_bar)
	stam_bar = Bar.new(UI.STAM_COL, 98)
	col.add_child(stam_bar)

	# --- treasury, under the hero panel ---
	var res := HBoxContainer.new()
	res.add_theme_constant_override("separation", 2)
	res.position = Vector2(4, 54)
	root.add_child(res)
	for k in ["Gold", "Materials", "Volunteers", "Medicine", "Rations"]:
		var b := PanelContainer.new()
		b.add_theme_stylebox_override("panel", UI.thin_box(3.0))
		var l := UI.label("", 8, UI.PARCHMENT)
		b.add_child(l)
		res.add_child(b)
		res_ls[k] = l

	# --- objective banner, top centre ---
	obj_box = PanelContainer.new()
	obj_box.add_theme_stylebox_override("panel", UI.banner_box())
	root.add_child(obj_box)
	obj_l = UI.label("", 9, UI.PARCHMENT)
	obj_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	obj_box.add_child(obj_l)

	# --- night orders, top right ---
	squad_box = PanelContainer.new()
	squad_box.add_theme_stylebox_override("panel", UI.panel_box(7.0))
	root.add_child(squad_box)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 1)
	squad_box.add_child(sv)
	order_l = UI.label("", 10, UI.GOLD, true)
	order_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sv.add_child(order_l)
	morale_bar = Bar.new(Color(0.55, 0.42, 0.2), 70)
	fatigue_bar = Bar.new(Color(0.36, 0.3, 0.42), 70)
	for pair in [["Morale", morale_bar], ["Vigour", fatigue_bar]]:
		var r := HBoxContainer.new()
		r.alignment = BoxContainer.ALIGNMENT_END
		r.add_theme_constant_override("separation", 3)
		r.add_child(UI.label(pair[0], 7, UI.DIM))
		r.add_child(pair[1])
		sv.add_child(r)
	demons_l = UI.label("", 8, UI.PARCHMENT)
	demons_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sv.add_child(demons_l)

	# --- centre message: crest over a banner ---
	msg_box = VBoxContainer.new()
	msg_box.alignment = BoxContainer.ALIGNMENT_CENTER
	msg_box.add_theme_constant_override("separation", -2)
	root.add_child(msg_box)
	var cr := UI.crest()
	cr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	msg_box.add_child(cr)
	var mb := PanelContainer.new()
	mb.add_theme_stylebox_override("panel", UI.banner_box())
	msg_box.add_child(mb)
	msg_l = UI.label("", 14, UI.GOLD, true)
	msg_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mb.add_child(msg_l)
	msg_box.modulate.a = 0.0

	# --- hint line, bottom ---
	hint_box = PanelContainer.new()
	hint_box.add_theme_stylebox_override("panel", UI.banner_box())
	root.add_child(hint_box)
	hint_l = UI.label("", 7, UI.DIM)
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_box.add_child(hint_l)


# Centre a box horizontally at height y (boxes size themselves to their text).
func _place_centre(c: Control, y: float) -> void:
	var vw := c.get_viewport_rect().size.x
	c.reset_size()
	c.position = Vector2(roundf((vw - c.size.x) / 2.0), y)


########################################### Messages ###########################################

func flash(text: String, secs: float = 2.5) -> void:
	msg_l.text = text
	msg_box.modulate.a = 1.0
	msg_t = secs


# The hero's face: a 26 px window on the top of the standing frame of their sheet.
func _update_portrait(pl) -> void:
	if pl == null or pl.sprite == null or pl.sprite.texture == null:
		return
	var key: String = str(pl.sprite.texture.resource_path)
	if key == _portrait_for:
		return
	_portrait_for = key
	var img: Image = pl.sprite.texture.get_image()
	var cell: int = pl.anim.get("cell", 80)
	var idle: Array = pl.anim.get("idle", [2, 4, 0.3])
	var frame := img.get_region(Rect2i(0, int(idle[0]) * cell, cell, cell))
	var bb := frame.get_used_rect()
	var cx := bb.position.x + bb.size.x / 2
	var at := AtlasTexture.new()
	at.atlas = pl.sprite.texture
	at.region = Rect2(cx - 13, int(idle[0]) * cell + bb.position.y - 1, 26, 26)
	portrait.texture = at


######################################### Every Frame ##########################################

func refresh(m, dt: float) -> void:
	var pl = m.player
	if pl != null:
		name_l.text = str(pl.hero_name)
		hp_bar.value = pl.hp / maxf(1.0, pl.max_hp)
		stam_bar.value = pl.stamina / maxf(1.0, pl.max_stamina)
		mana_bar.visible = pl.max_mana > 0.0
		mana_bar.value = pl.mana / maxf(1.0, pl.max_mana)
		# too tired to act: the bar you are short on blinks
		var blink: bool = pl.winded > 0.0 and fmod(pl.winded, 0.2) < 0.1
		(mana_bar if pl.max_mana > 0.0 else stam_bar).modulate = Color(1.6, 1.4, 1.2) if blink else Color.WHITE
		stam_bar.modulate.a = 0.55 if pl.guard_broken > 0.0 else 1.0
		for b in [hp_bar, mana_bar, stam_bar]:
			b.queue_redraw()
		_update_portrait(pl)
	var vals := {"Gold": m.gold, "Materials": m.materials, "Volunteers": m.manpower, "Medicine": m.medicine, "Rations": m.rations}
	for k in vals:
		res_ls[k].text = "%s %d" % [k, vals[k]]
	var p = m.prologue
	obj_l.text = "" if p == null else p.objective
	obj_box.visible = obj_l.text != ""
	# centred at the top; dropped below the corner panels when it would run into them
	_place_centre(obj_box, 4.0)
	if obj_box.position.x < 170.0 or obj_box.position.x + obj_box.size.x > obj_box.get_viewport_rect().size.x - 170.0:
		obj_box.position.y = 74.0
	var night: bool = p != null and p.stage in ["prepare", "invasion", "collapse"]
	squad_box.visible = night
	if night:
		morale_bar.value = m.morale / 100.0
		fatigue_bar.value = 1.0 - m.fatigue / 100.0
		morale_bar.queue_redraw()
		fatigue_bar.queue_redraw()
		order_l.text = "Order: %s%s" % [m.order.capitalize(), "  - Shield Wall" if m.shield_wall else ""]
		demons_l.text = "Demons %d" % m.demon_count()
		squad_box.reset_size()
		squad_box.position = Vector2(squad_box.get_viewport_rect().size.x - squad_box.size.x - 4.0, 4.0)
		hint_l.text = "1 Follow   2 Hold   3 Advance   4 Fall back   5 Rally   F Shield wall   Space attack   S block   E talk / hire"
	else:
		hint_l.text = "A/D move   Shift sprint   Space attack   S block   E talk / interact"
	if m.dialogue != null and m.dialogue.talking:
		hint_l.text = "E  continue      number keys  answer      walk away to leave"
	elif m.talk_target != null:
		hint_l.text = "E  talk to " + str(m.talk_target.display_name)
	_place_centre(hint_box, hint_box.get_viewport_rect().size.y - 18.0)
	if msg_t > 0.0:
		msg_t -= dt
		msg_box.modulate.a = clampf(msg_t / 0.6, 0.0, 1.0)
	msg_box.reset_size()
	var vs := msg_box.get_viewport_rect().size
	msg_box.position = Vector2(roundf((vs.x - msg_box.size.x) / 2.0), roundf(vs.y * 0.3))
