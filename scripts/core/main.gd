extends Node2D
# Builds the whole lane in code and runs the shared rules: treasury and manpower,
# squad orders and readiness, finite enemy forces. The prologue (prologue.gd) drives
# the story and the clock. Tuning numbers are in cfg.gd.

const Cfg = preload("res://scripts/core/cfg.gd")
const PlayerS = preload("res://scripts/units/player.gd")
const AllyS = preload("res://scripts/units/ally.gd")
const DemonS = preload("res://scripts/units/demon.gd")
const BuilderS = preload("res://scripts/units/builder.gd")
const VillagerS = preload("res://scripts/units/villager.gd")
const NpcS = preload("res://scripts/units/npc.gd")
const FoliageS = preload("res://scripts/world/foliage.gd")
const PortalS = preload("res://scripts/world/portal.gd")
const ForegroundS = preload("res://scripts/world/foreground.gd")
const BuildingS = preload("res://scripts/world/building.gd")
const ProjS = preload("res://scripts/world/projectile.gd")
const FxS = preload("res://scripts/world/fx.gd")
const BackdropS = preload("res://scripts/world/backdrop.gd")
const GroundS = preload("res://scripts/world/ground.gd")
const SkyS = preload("res://scripts/world/sky.gd")
const HudS = preload("res://scripts/ui/hud.gd")
const MenuS = preload("res://scripts/ui/menu.gd")
const DialogueS = preload("res://scripts/ui/dialogue.gd")
const CreateS = preload("res://scripts/ui/create.gd")
const PrologueS = preload("res://scripts/core/prologue.gd")

var gold := 0
var materials := 0
var manpower := 0
var medicine := 0
var rations := 0
var mat_acc := 0.0
var is_day := true
var phase_t := 0.0
var game_over := false
var night_amt := 0.0
var work_ok := false             # builders work (preparation and recovery only)
var villagers_hide := false
var villagers_flee := false
var talk_target = null           # the person E would talk to right now
var hero := {"cls": "warrior", "sex": "m", "preset": "light"}   # from character creation

# squad command
var order := "hold"              # follow, hold, advance, fallback
var shield_wall := false
var morale := Cfg.MORALE_START
var fatigue := 0.0
var rally_t := 0.0
var hold_x := 0.0
var party_hold := false          # companions stay put only after an explicit Hold order

var player
var keep
var buildings := {}
var party: Array = []
var garrison: Array = []
var elder
var portal
var menu
var dialogue
var candidates: Array = []       # founding companions still waiting to be asked
var volunteers: Array = []       # people by the buildings who can be hired at dusk
var prologue
var villagers: Array = []
var dead_party: Array = []

var cam: Camera2D
var tint: CanvasModulate
var foreground
var hud
var l_build: Node2D
var l_coins: Node2D
var l_units: Node2D
var l_fx: Node2D
var _shake := 0.0               # camera shake left, in px (see impact())
var _stopping := false          # a hit-stop freeze is running


func _ready() -> void:
	randomize()
	_setup_input()
	# Crisp pixel text everywhere (no smoothing on the fallback font).
	var ff = ThemeDB.fallback_font
	if ff is FontFile:
		ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		ff.hinting = TextServer.HINTING_NORMAL
		ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

	# Sky and landscape on their own layer behind the world (the world tint does not touch them).
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -10
	sky_layer.follow_viewport_enabled = true
	add_child(sky_layer)
	var bg = BackdropS.new()
	bg.main = self
	sky_layer.add_child(bg)
	var ground = GroundS.new()
	add_child(ground)
	var woods = FoliageS.new()            # forests outside the walls, behind everything in the world
	woods.main = self
	woods.mode = "back"
	add_child(woods)
	portal = PortalS.new()
	portal.main = self
	portal.position = Vector2(Cfg.PORTAL_X, 0)
	add_child(portal)
	l_build = _layer()
	var tufts = FoliageS.new()            # grass and ferns over building and prop bases
	tufts.main = self
	tufts.mode = "front"
	add_child(tufts)
	l_coins = _layer()
	l_units = _layer()
	l_fx = _layer()
	var fg = ForegroundS.new()            # dark forest silhouettes in front of everything
	fg.main = self
	add_child(fg)
	foreground = fg
	tint = CanvasModulate.new()
	add_child(tint)
	cam = Camera2D.new()
	cam.position = Vector2(40, -148)
	add_child(cam)
	cam.make_current()
	bg.cam = cam
	foreground.cam = cam
	ground.cam = cam
	# Whole-screen colour grade (dark fantasy look), between the world and the HUD.
	var grade_layer := CanvasLayer.new()
	grade_layer.layer = 1
	add_child(grade_layer)
	var grade := ColorRect.new()
	grade.set_anchors_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://assets/shaders/grade.gdshader")
	gm.set_shader_parameter("saturation", Cfg.GRADE_SATURATION)
	gm.set_shader_parameter("contrast", Cfg.GRADE_CONTRAST)
	gm.set_shader_parameter("brightness", Cfg.GRADE_BRIGHTNESS)
	gm.set_shader_parameter("tint", Cfg.GRADE_TINT)
	grade.material = gm
	grade_layer.add_child(grade)
	hud = HudS.new()
	hud.layer = 2
	add_child(hud)
	menu = MenuS.new()
	add_child(menu)
	dialogue = DialogueS.new()
	add_child(dialogue)

	for key in Cfg.BUILDINGS:
		var b = BuildingS.new()
		l_build.add_child(b)
		b.setup(self, key)
		buildings[key] = b
	keep = buildings["keep"]
	for pr in Cfg.PROPS:
		var sp := Sprite2D.new()
		sp.texture = load("res://assets/sprites/props/%s.png" % pr[0])
		sp.centered = false
		var anim: Array = Cfg.PROP_ANIMS.get(pr[0], [1, 1.0])
		sp.hframes = int(anim[0])
		var fw := sp.texture.get_width() / float(anim[0])
		sp.offset = Vector2(-fw / 2.0, -sp.texture.get_height() + 1)
		sp.position = Vector2(pr[1], 0)
		l_build.add_child(sp)
		if int(anim[0]) > 1:
			# Loop the strip (e.g. campfire flames) frame by frame.
			var tw := sp.create_tween().set_loops()
			for f in int(anim[0]):
				tw.tween_callback(func(): sp.frame = f)
				tw.tween_interval(1.0 / float(anim[1]))

	# The demon camp around the portal: demons going about their business.
	for e in Cfg.CAMP_DEMONS:
		var cd = DemonS.new()
		l_units.add_child(cd)
		cd.setup(self, str(e.kind))
		cd.make_camp(e, Cfg.PORTAL_X)

	player = PlayerS.new()
	l_units.add_child(player)
	player.setup(self, hero)
	player.position.x = keep.position.x + 120.0

	for i in 2:
		var w = BuilderS.new()
		l_units.add_child(w)
		w.setup(self, keep.position.x + 40.0 - i * 14.0)

	for i in Cfg.VILLAGERS.size():
		var v = VillagerS.new()
		l_units.add_child(v)
		var b: Array = Cfg.VILLAGE_BOUNDS
		v.setup(self, Cfg.VILLAGERS[i], lerpf(float(b[0]), float(b[1]), (i + 0.5) / Cfg.VILLAGERS.size()), 100 + i)
		villagers.append(v)
	elder = NpcS.new()
	l_units.add_child(elder)
	elder.setup(self, "elder", "villager_elder", Cfg.ELDER_X, 99)
	elder.display_name = "The Elder"
	elder.facing = 1
	_spawn_talkers()

	gold = Cfg.START_GOLD
	materials = Cfg.START_MATERIALS
	medicine = Cfg.START_MEDICINE
	rations = Cfg.START_RATIONS
	set_time(true, 12.0)

	prologue = PrologueS.new()
	prologue.main = self
	add_child(prologue)

	if OS.has_environment("DW_AUTOTEST"):
		var t = load("res://tests/autotest.gd").new()
		t.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(t)
		if not OS.has_environment("DW_CREATE"):
			_hero_chosen(t.hero_choice())
			return
	# Character creation first; the prologue begins once you have chosen.
	var cr = CreateS.new()
	cr.done.connect(_hero_chosen)
	add_child(cr)


func _hero_chosen(h: Dictionary) -> void:
	hero = h
	player.set_hero(hero)
	prologue.start()


# Founding companions idle around the village; volunteers wait by their buildings.
func _spawn_talkers() -> void:
	var seed_ := 500
	for c in Cfg.CANDIDATES:
		var n = NpcS.new()
		l_units.add_child(n)
		n.setup(self, "companion", Cfg.human_key(c.cls, c.sex, c.preset), float(c.x), seed_)
		n.data = c
		n.role = Cfg.CLASSES[c.cls].role
		n.display_name = c.name
		candidates.append(n)
		seed_ += 1
	for v in Cfg.VOLUNTEERS:
		_add_volunteer(v.role, float(v.x))


func _add_volunteer(role: String, at_x: float) -> void:
	var n = NpcS.new()
	l_units.add_child(n)
	n.setup(self, "volunteer", _random_sheet(role), at_x, 700 + volunteers.size())
	n.role = role
	n.display_name = {"soldier": "Militiaman", "spear": "Spearman", "archer": "Archer", "priest": "Chapel Hand",
		"mage": "Hedge Mage", "thief": "Cutpurse"}[role]
	if n.sheet.contains("_f_"):
		n.display_name = {"soldier": "Militiawoman", "spear": "Spearwoman", "archer": "Archer", "priest": "Chapel Sister",
			"mage": "Hedge Witch", "thief": "Cutpurse"}[role]
	volunteers.append(n)
	manpower = volunteers.size()


# A garrison sheet for a role: the role's class kit, a random sex and appearance.
func _random_sheet(role: String) -> String:
	var sexes: Array = Cfg.SEXES.keys()
	return Cfg.human_key(Cfg.ROLE_CLASS[role], sexes[randi() % sexes.size()], Cfg.PRESET_ORDER[randi() % Cfg.PRESET_ORDER.size()])


func _layer() -> Node2D:
	var n := Node2D.new()
	add_child(n)
	return n


func _setup_input() -> void:
	# Actions are made here so touch buttons can press the same actions later.
	_action("move_left", [KEY_A, KEY_LEFT])
	_action("move_right", [KEY_D, KEY_RIGHT])
	_action("sprint", [KEY_SHIFT])
	_action("attack", [KEY_SPACE])
	_action("block", [KEY_S, KEY_DOWN])
	_action("interact", [KEY_E])
	_action("skip", [KEY_N])
	_action("restart", [KEY_R])
	_action("order_follow", [KEY_1])
	_action("order_hold", [KEY_2])
	_action("order_advance", [KEY_3])
	_action("order_fallback", [KEY_4])
	_action("order_rally", [KEY_5])
	_action("formation", [KEY_F])
	_action("cancel", [KEY_Q, KEY_ESCAPE])
	_action("fullscreen", [KEY_F11])


func _action(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)


func _process(dt: float) -> void:
	_camera(dt)
	_tint(dt)
	hud.refresh(self, dt)
	if game_over:
		if Input.is_action_just_pressed("restart"):
			get_tree().reload_current_scene()
		return
	prologue.tick(dt)
	if not dialogue.talking:
		_orders(dt)
	_readiness(dt)
	_talking()


func set_time(day_: bool, t: float) -> void:
	is_day = day_
	phase_t = t


func finish(text: String) -> void:
	game_over = true
	menu.open("Aftermath", text, [], -1, func(_r): pass)
	hud.flash("ESCAPED", 9999.0)


func defeat() -> void:
	# The keep falling never ends the prologue: it is the signal to run.
	prologue.on_keep_fallen()


######################################## Party, Demons #########################################

# A founding companion agrees to come: the person standing there becomes a party member.
func add_companion(n) -> void:
	var c: Dictionary = n.data
	var a = AllyS.new()
	l_units.add_child(a)
	a.setup(self, Cfg.CLASSES[c.cls].role, "anim:" + n.sheet, true, party.size())
	a.cname = c.name
	a.cid = c.id
	a.people = "Human"
	a.position.x = n.position.x
	a.facing = n.facing
	party.append(a)
	candidates.erase(n)
	n.queue_free()
	add_fx("text", a.position + Vector2(0, -a.sprite_h - 10.0), {"text": c.name + " joins you", "color": Color(0.7, 1.0, 0.7)})
	if c.id == "tomas":
		# the smith's apprentice knows the forge: one more pair of hands for the work crews
		var w = BuilderS.new()
		l_units.add_child(w)
		w.setup(self, keep.position.x + 10.0)


func spawn_demon(kind: String, at_x: float):
	var d = DemonS.new()
	l_units.add_child(d)
	d.setup(self, kind)
	d.position.x = at_x
	return d


func live_demons() -> int:
	var n := 0
	for d in get_tree().get_nodes_in_group("demons"):
		if not d.dead and not d.staged:
			n += 1
	return n


func demon_count() -> int:
	return live_demons() + prologue.spawn_queue.size()


func respawn_x() -> float:
	if prologue.stage == "collapse":
		return maxf(Cfg.WORLD_LEFT + 40.0, player.position.x - 160.0)
	return keep.position.x + 40.0


func on_player_down() -> void:
	hud.flash("You are down - back on your feet in %ds" % int(Cfg.PLAYER.respawn), 3.0)


############################### Preparations, Recovery, Collapse ###############################

func apply_prep(id: String) -> void:
	match id:
		"warn":
			villagers_flee = true      # they pack up and leave west before dark
			rations += 3
		"gate":
			var w = buildings["wall"]
			w.max_hp *= 1.5
			w.hp = w.max_hp
		"barricade":
			var b = buildings["barricade"]
			b.unlocked = true
			b.pending = true
			b.target_level = 1
			b.progress = 0.0
		"militia":
			for i in 3:
				_add_volunteer(["soldier", "spear", "archer"][i], buildings["barracks"].position.x - 60.0 + i * 40.0)
			for i in 2:
				recruit("soldier" if i == 0 else "spear", keep.position.x + 30.0 * i, true)
			morale += 10.0
		"medicine":
			medicine += 2
		"tools":
			pass                         # carried to the Grand City (see the aftermath)
		"relic", "trail":
			pass


func apply_recovery(id: String) -> void:
	match id:
		"treat":
			var full := medicine > 0
			if full:
				medicine -= 1
			for a in get_tree().get_nodes_in_group("allies"):
				if not a.dead:
					a.heal(a.max_hp * (1.0 if full else 0.5))
		"repair":
			materials -= 2
			var w = buildings["wall"]
			if w.standing():
				w.hp = minf(w.max_hp, w.hp + w.max_hp * 0.45)
			else:
				w._complete(1)
		"rest":
			rations -= 1
			fatigue = 0.0
			morale = minf(100.0, morale + 15.0)
	hud.flash("The defenders take a breath", 2.0)


func on_wave_cleared() -> void:
	morale = minf(100.0, morale + 10.0)
	# downed companions are carried back: alive, but wounded
	for a in party:
		if a.dead:
			a.revive(keep.position.x)
			a.add_injury("body")
	for g in garrison:
		g.xp += 1


func on_collapse() -> void:
	villagers_flee = true
	villagers_hide = false
	order = "follow"
	hud.flash("Order: Follow", 1.5)


func collect_survivors() -> Dictionary:
	var px: float = player.position.x
	var res := {"party": [], "troops_saved": 0, "troops_lost": 0, "villagers_saved": 0, "villagers_total": villagers.size()}
	for a in party:
		var alive: bool = not a.dead and absf(a.position.x - px) < 320.0
		res.party.append({"name": a.cname, "id": a.cid, "people": a.people, "role": a.role, "alive": alive,
			"injuries": a.injuries.duplicate(), "kills": a.kills})
	for g in garrison:
		if not g.dead and absf(g.position.x - px) < 320.0:
			res.troops_saved += 1
		else:
			res.troops_lost += 1
	res.troops_lost += troops_dead
	for v in villagers:
		if not v.dead and (v.escaped or absf(v.position.x - px) < 320.0):
			res.villagers_saved += 1
	res["leader_injuries"] = player.injuries.duplicate()
	return res


func save_company(flags: Dictionary) -> void:
	var res: Dictionary = flags.get("result", {})
	var troops: Array = []
	for g in garrison:
		if not g.dead and absf(g.position.x - player.position.x) < 320.0:
			troops.append({"role": g.role, "xp": g.xp})
	var data := {
		"version": 1, "act": 1,
		"leader": {"name": player.hero_name, "class": hero.get("cls", ""), "sex": hero.get("sex", ""),
			"look": hero.get("preset", ""), "injuries": player.injuries},
		"party": res.get("party", []),
		"garrison": troops,
		"treasury": {"gold": gold, "materials": materials, "medicine": medicine, "rations": rations},
		"flags": {"discovery": flags.get("discovery", ""), "prep": flags.get("prep", []),
			"villagers_saved": res.get("villagers_saved", 0)},
	}
	var f := FileAccess.open(Cfg.COMPANY_SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "  "))


################################## Squad Orders and Readiness ##################################

func _orders(dt: float) -> void:
	rally_t = maxf(0.0, rally_t - dt)
	var said := ""
	if Input.is_action_just_pressed("order_follow"):
		order = "follow"
		said = "Follow me!"
	elif Input.is_action_just_pressed("order_hold"):
		order = "hold"
		hold_x = player.position.x
		said = "Hold here!"
	elif Input.is_action_just_pressed("order_advance"):
		order = "advance"
		said = "Advance!"
	elif Input.is_action_just_pressed("order_fallback"):
		order = "fallback"
		said = "Fall back!"
	elif Input.is_action_just_pressed("order_rally") and rally_t <= 0.0:
		rally_t = Cfg.RALLY_CD
		morale = minf(100.0, morale + Cfg.MORALE_RALLY)
		said = "Rally! Stand with me!"
		add_fx("bless", player.position, {})
	if Input.is_action_just_pressed("formation"):
		shield_wall = not shield_wall
		said = "Shield wall!" if shield_wall else "Break formation"
	if said != "" and not Input.is_action_just_pressed("formation") and not Input.is_action_just_pressed("order_rally"):
		party_hold = order == "hold"
	if said != "":
		add_fx("text", player.position + Vector2(0, -player.sprite_h - 12.0), {"text": said, "color": Color(1.0, 0.92, 0.6)})


func _readiness(dt: float) -> void:
	var fighting := false
	for g in garrison:
		if not g.dead and nearest_demon(g.position.x, 60.0) != null:
			fighting = true
			break
	if fighting:
		fatigue = minf(100.0, fatigue + Cfg.FATIGUE_COMBAT * dt)
	else:
		fatigue = maxf(0.0, fatigue - 0.4 * dt)
	morale = clampf(morale, 0.0, 100.0)


# Attack speed multiplier for the garrison from morale and fatigue (1 = fresh).
func readiness_mult() -> float:
	var m := lerpf(1.0, 0.6, fatigue / 100.0)
	if morale < 30.0:
		m *= 0.8
	return m


func panicking() -> bool:
	return morale < Cfg.MORALE_PANIC


##################### Talking and Hiring (gold Equips, People Are Finite) ######################

# Who E would talk to: the nearest companion, volunteer or the elder within reach.
func _talking() -> void:
	talk_target = null
	if dialogue.talking or player.dead or menu.is_open:
		dialogue.cue(null)
		return
	var best_d := 30.0
	for n in get_tree().get_nodes_in_group("talkers"):
		if not n.visible or n.is_queued_for_deletion():
			continue
		var d := absf(n.position.x - player.position.x)
		if d < best_d:
			best_d = d
			talk_target = n
	dialogue.cue(talk_target)
	if talk_target != null and Input.is_action_just_pressed("interact"):
		talk_to(talk_target)


func talk_to(n) -> void:
	match n.kind:
		"elder":
			prologue.talk_elder()
		"companion":
			_talk_companion(n)
		"volunteer":
			_talk_volunteer(n)


func _talk_companion(n) -> void:
	var c: Dictionary = n.data
	var lines: Array = c.lines.duplicate()
	if prologue.stage != "village":
		dialogue.open(n, c.name, ["There's no time now. Go - I'll keep the people calm here."], [], func(_r): pass)
		return
	if party.size() >= Cfg.PARTY_SIZE:
		lines.append("...but you already have your company, I see. Good luck out there.")
		dialogue.open(n, c.name, lines, [], func(_r): pass)
		return
	var opts := [{"text": "Come with me."}, {"text": "Another time."}]
	dialogue.open(n, c.name, lines, opts, func(r):
		if r == 0 and is_instance_valid(n):
			add_companion(n)
			prologue.on_party_changed())


func _talk_volunteer(n) -> void:
	var l: Array = Cfg.VOLUNTEER_LINES[n.role]
	if not prologue.stage in ["prepare", "invasion"]:
		dialogue.open(n, n.display_name, [l[0]], [], func(_r): pass)
		return
	var cost := int(Cfg.UNITS[n.role].cost)
	if not can_recruit(n.role):
		dialogue.open(n, n.display_name, ["Your %s are already at full strength. I'll guard the families instead." % _role_plural(n.role)], [], func(_r): pass)
		return
	var opts := [{"text": "Hire  (%d gold for the kit)" % cost, "ok": gold >= cost},
		{"text": "Not yet."}]
	var pages := [l[1]]
	if gold < cost:
		pages.append("...though you'd need %d gold for the kit, and you have %d." % [cost, gold])
	dialogue.open(n, n.display_name, pages, opts, func(r):
		if r == 0 and is_instance_valid(n) and gold >= cost:
			gold -= cost
			hire(n))


func _role_plural(r: String) -> String:
	return {"soldier": "shields", "spear": "spears", "archer": "archers", "priest": "healers", "mage": "mages", "thief": "scouts"}.get(r, r)


# A volunteer takes up their kit: they join the garrison where they stand, as they look.
func hire(n) -> void:
	volunteers.erase(n)
	manpower = volunteers.size()
	recruit(n.role, n.position.x, true, n.sheet)
	n.queue_free()


func can_recruit(role: String) -> bool:
	if not prologue.stage in ["prepare", "invasion"]:
		return false
	var n := 0
	for g in garrison:
		if g.role == role and not g.dead:
			n += 1
	return n < int(Cfg.UNITS[role].cap)


# free = no volunteer used up (the militia order brings its own men).
func recruit(role: String, at_x: float, free := false, sheet := "") -> void:
	if not free and not volunteers.is_empty():
		var v = volunteers.pop_back()
		v.queue_free()
		manpower = volunteers.size()
	if sheet == "":
		sheet = _random_sheet(role)
	var a = AllyS.new()
	l_units.add_child(a)
	a.setup(self, role, "anim:" + sheet, false)
	a.position.x = at_x
	garrison.append(a)
	add_fx("text", Vector2(at_x, -56), {"text": role.capitalize() + " joined", "color": Color(0.7, 1.0, 0.7)})


var troops_dead := 0

func on_ally_died(a) -> void:
	if a.is_party:
		morale -= Cfg.MORALE_ALLY_DIES
		return
	garrison.erase(a)
	troops_dead += 1
	morale -= Cfg.MORALE_ALLY_DIES


func on_structure_fell(b) -> void:
	if b.key == "wall":
		morale -= Cfg.MORALE_WALL_FALLS
		hud.flash("The gate is breached!", 2.0)


func wall_standing() -> bool:
	return buildings["wall"].standing()


# Where a garrison unit should stand under the current order. y below zero = on a tower.
func get_post(a) -> Dictionary:
	var idx := 0
	for g in garrison:
		if g == a:
			break
		if g.role == a.role and not g.dead:
			idx += 1
	var wx: float = buildings["wall"].position.x
	var hw: float = buildings["wall"].half_w
	var gap := 5.0 if shield_wall and a.role in Cfg.SHIELD_ROLES else 8.0
	var o := order
	if panicking() and o != "follow":
		o = "fallback"
	match o:
		"follow":
			return {"x": player.position.x - player.facing * (34.0 + garrison.find(a) * 9.0), "y": 0.0}
		"fallback":
			return {"x": keep.position.x + 60.0 - garrison.find(a) * 8.0, "y": 0.0}
		"advance":
			if a.role in ["soldier", "spear", "thief"]:
				var e = nearest_demon(a.position.x, 260.0)
				var front: float = wx + hw + 26.0 + idx * gap
				return {"x": (e.position.x - 16.0) if e != null else front, "y": 0.0}
	# Hold: infantry form a line in front of the gate (spears just behind the shields),
	# priests behind them, archers and mages on the wall walk. With the wall down,
	# everyone holds on the ground where it stood.
	var line: float = wx + hw + 26.0
	if buildings.has("barricade") and buildings["barricade"].standing():
		line = buildings["barricade"].position.x - buildings["barricade"].half_w - 8.0
	match a.role:
		"soldier", "thief":
			return {"x": line - idx * gap, "y": 0.0}
		"spear":
			return {"x": line - 14.0 - idx * gap, "y": 0.0}
		"priest":
			return {"x": line - 44.0 - idx * 10.0, "y": 0.0}
		_:
			var wall = buildings["wall"]
			var k := idx + (0 if a.role == "archer" else 3)
			if wall.standing():
				# on the gate's fighting platform, packed across its width
				var walk: float = wall.def.get("walk", 0.0)
				if walk <= 0.0:
					walk = wall.height() - 60.0
				var span := maxf(8.0, hw * 1.4)
				return {"x": wx - span / 2.0 + fmod(k * 9.0, span), "y": -walk}
			return {"x": line - 60.0 - k * 9.0, "y": 0.0}


func _tower_post(t, idx: int, ground_x: float) -> Dictionary:
	var slots: int = t.def.slots
	if t.standing() and idx < slots:
		var post: Array = t.def.get("post", [0.0, t.height()])
		return {"x": t.position.x + float(post[0]) + idx * 10.0, "y": -float(post[1])}
	return {"x": ground_x - maxi(0, idx - slots) * 9.0, "y": 0.0}


func claim_job(builder):
	var best = null
	var best_score := 1e9
	for b in buildings.values():
		if b.builder != null or not (b.pending or (b.needs_repair() and materials > 0)):
			continue
		var score := absf(b.position.x - builder.position.x) + (0.0 if b.pending else 2000.0)
		if score < best_score:
			best = b
			best_score = score
	if best != null:
		best.builder = builder
	return best


#################### Lookups (the Lane Is One-dimensional: Only X Matters) #####################

func nearest_demon(x: float, rng: float):
	var best = null
	var best_d := rng
	for d in get_tree().get_nodes_in_group("demons"):
		if d.dead or d.staged:
			continue
		var dist := absf(d.position.x - x)
		if dist <= best_d:
			best = d
			best_d = dist
	return best


func demons_in(x: float, rng: float) -> Array:
	var out: Array = []
	for d in get_tree().get_nodes_in_group("demons"):
		if not d.dead and not d.staged and absf(d.position.x - x) <= rng:
			out.append(d)
	out.sort_custom(func(a, b): return absf(a.position.x - x) < absf(b.position.x - x))
	return out


# Nearest unit a demon can hit: alive, on the ground, in reach.
func nearest_ally(x: float, rng: float):
	var best = null
	var best_d := rng
	for a in get_tree().get_nodes_in_group("allies"):
		if a.dead or a.elevated or not a.targetable:
			continue
		var dist := absf(a.position.x - x)
		if dist <= best_d:
			best = a
			best_d = dist
	return best


func nearest_villager(x: float, rng: float):
	var best = null
	var best_d := rng
	for v in villagers:
		if not is_instance_valid(v) or not v.exposed():
			continue
		var dist := absf(v.position.x - x)
		if dist <= best_d:
			best = v
			best_d = dist
	return best


func on_villager_killed(v) -> void:
	morale = maxf(0.0, morale - Cfg.MORALE_VILLAGER_DIES)
	add_fx("text", v.position + Vector2(0, -v.sprite_h - 10.0), {"text": "Villager slain", "color": Color(1.0, 0.5, 0.42)})


func wounded_in(x: float, rng: float) -> Array:
	var out: Array = []
	for a in get_tree().get_nodes_in_group("allies"):
		if not a.dead and a.hp < a.max_hp and absf(a.position.x - x) <= rng:
			out.append(a)
	return out


func most_wounded_ally(x: float, rng: float):
	var best = null
	var best_r := 0.999
	for a in wounded_in(x, rng):
		var r: float = a.hp / a.max_hp
		if r < best_r:
			best = a
			best_r = r
	return best


# First standing wall, tower or keep whose right face the demon has reached.
func blocking_structure(x: float, reach: float):
	var best = null
	for b in buildings.values():
		if not b.blocks() or b.position.x > x:
			continue
		if x - (b.position.x + b.half_w) <= reach:
			if best == null or b.position.x > best.position.x:
				best = b
	return best


################################### Projectiles and Effects ####################################

func shoot(kind: String, from: Vector2, target, dmg: float, opts: Dictionary) -> void:
	var p = ProjS.new()
	p.main = self
	p.kind = kind
	p.position = from
	p.target = target
	p.dmg = dmg
	p.radius = opts.get("radius", 0.0)
	p.speed = opts.get("speed", 230.0)
	p.dir = opts.get("dir", 1)
	if target != null:
		p.target_pos = target.position + Vector2(0, -18)
	else:
		p.target_pos = opts.get("to", from + Vector2(p.dir * 150.0, 0))
	l_fx.add_child(p)


func add_fx(kind: String, at: Vector2, opts: Dictionary) -> void:
	var f = FxS.new()
	f.kind = kind
	f.position = at
	f.radius = opts.get("radius", 10.0)
	f.color = opts.get("color", Color.WHITE)
	f.text = opts.get("text", "")
	f.dir = opts.get("dir", 1)
	f.life = opts.get("life", 0.9 if kind == "text" else (0.6 if kind == "heal" else 0.22))
	l_fx.add_child(f)


####################################### Camera and Light #######################################

func _camera(dt: float) -> void:
	var want: float = player.position.x + player.facing * 30.0
	var half := get_viewport_rect().size.x / 2.0
	want = clampf(want, Cfg.WORLD_LEFT + half, Cfg.WORLD_RIGHT - half)
	cam.position.x = lerpf(cam.position.x, want, 1.0 - exp(-4.0 * dt))
	# Camera shake from heavy blows: a whole-pixel jolt that dies away quickly.
	_shake = maxf(0.0, _shake - Cfg.SHAKE_DECAY * dt)
	cam.offset = Vector2(roundf(randf_range(-_shake, _shake)), roundf(randf_range(-_shake, _shake) * 0.6)) if _shake > 0.3 else Vector2.ZERO


# A blow lands: freeze the game for `stop` seconds (hit-stop) and shake the camera.
# The freeze uses real time, so it is the same length at any game speed.
func impact(stop: float, shake: float) -> void:
	_shake = maxf(_shake, shake)
	if stop <= 0.0 or _stopping:
		return
	_stopping = true
	var was := Engine.time_scale
	Engine.time_scale = was * 0.05
	await get_tree().create_timer(stop, true, false, true).timeout
	Engine.time_scale = was
	_stopping = false


############################################ Window ############################################

func _unhandled_input(e: InputEvent) -> void:
	var key: bool = e is InputEventKey and e.pressed and not e.echo
	var alt_enter: bool = key and e.keycode == KEY_ENTER and e.alt_pressed                       # Alt/Option + Enter
	var mac_full: bool = key and e.keycode == KEY_F and e.meta_pressed and e.ctrl_pressed         # Cmd + Ctrl + F (macOS)
	if e.is_action_pressed("fullscreen") or alt_enter or mac_full:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()


func toggle_fullscreen() -> void:
	# Inside the editor's Game tab the window belongs to the editor and can't go fullscreen.
	if Engine.has_method("is_embedded_in_editor") and Engine.call("is_embedded_in_editor"):
		hud.flash("Fullscreen needs its own window:\nGame tab, three dots menu, untick Embed Game on Next Play", 4.0)
		return
	var w := get_window()
	var full := w.mode == Window.MODE_FULLSCREEN or w.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	w.mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
	hud.flash("Fullscreen" if not full else "Windowed", 1.0)


func _tint(_dt: float) -> void:
	# Town, units and ground take the time-of-day tint: warm at sunrise and sunset, blue at night.
	var s := SkyS.state(is_day, phase_t)
	# Deep in the woods near the demon camp the forest closes in: darker, a little red.
	var gloom := 0.0
	if player != null:
		gloom = clampf(1.0 - (absf(player.position.x - Cfg.PORTAL_X) - 250.0) / Cfg.CAMP_GLOOM_DIST, 0.0, 1.0)
	tint.color = (s.world as Color).lerp(Color(0.5, 0.4, 0.42), gloom * Cfg.CAMP_GLOOM)
	night_amt = 0.0 if is_day else 1.0
