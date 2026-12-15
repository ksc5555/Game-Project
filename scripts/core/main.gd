extends Node2D
# Entry point. Builds the stage every still scene shares (sky and landscape, ground, a fixed
# camera, the colour grade, the choice menu) and runs the flow between screens:
#
#   saved company?  ->  Continue / New company
#   New company     ->  character creation  ->  choose founding companions  ->  company screen
#   Continue        ->  company screen
#
# Game rules live in scripts/data (characters, party, company save); tuning in cfg.gd.
# The turn-based battle and the war map (GDD Rev 25, 10.4 steps 2 and 3) plug in here next.

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const BackdropS = preload("res://scripts/world/backdrop.gd")
const GroundS = preload("res://scripts/world/ground.gd")
const MenuS = preload("res://scripts/ui/menu.gd")
const CreateS = preload("res://scripts/ui/create.gd")
const RosterS = preload("res://scripts/ui/roster.gd")

const CAM_POS := Vector2(0, -112)   # ground (y 0) sits 68 px above the bottom of the screen

# Read by the backdrop's sky (late afternoon until the prologue sets its own times).
var is_day := true
var phase_t := 34.0

var company
var cam: Camera2D
var menu
var screen: Node                    # the screen currently shown on the stage


######################################### Stage ##############################################

func _ready() -> void:
	randomize()
	# Crisp pixel text everywhere (no smoothing on the fallback font).
	var ff = ThemeDB.fallback_font
	if ff is FontFile:
		ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		ff.hinting = TextServer.HINTING_NORMAL
		ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	_stage()
	menu = MenuS.new()
	add_child(menu)
	if OS.has_environment("DW_AUTOTEST"):
		var t = load("res://tests/autotest.gd").new()
		t.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(t)
	_title()


func _stage() -> void:
	cam = Camera2D.new()
	cam.position = CAM_POS
	add_child(cam)
	cam.make_current()
	# Sky and landscape on their own layer behind the world.
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -10
	sky_layer.follow_viewport_enabled = true
	add_child(sky_layer)
	var bg = BackdropS.new()
	bg.main = self
	bg.cam = cam
	sky_layer.add_child(bg)
	var ground = GroundS.new()
	ground.cam = cam
	add_child(ground)
	# Whole-screen colour grade (dark fantasy look), between the world and the UI.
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


func _show(n: Node) -> void:
	if screen != null:
		screen.queue_free()
	screen = n
	add_child(n)


########################################## Flow ##############################################

func _title() -> void:
	if CompanyS.has_save() and CompanyS.load_saved() != null:
		menu.open("The Demon War", "Your company waits in the Grand City.",
			[{"text": "Continue"}, {"text": "New company (the saved one is lost)"}], -1, func(r):
				if r[0] == 0:
					company = CompanyS.load_saved()
					_company_screen()
				else:
					_create())
	else:
		_create()


func _create() -> void:
	var cr = CreateS.new()
	cr.done.connect(_founded)
	add_child(cr)


func _founded(hero: Dictionary) -> void:
	company = CompanyS.found(hero)
	var opts: Array = []
	for d in Cfg.CANDIDATES:
		opts.append({"text": "%s  -  %s, %s" % [d.name, d.origin, _class_label(d)], "cost": 1})
	menu.open("Chosen Villagers",
		"Something is wrong in the eastern woods. Ask up to %d villagers to come with you." % Cfg.COMPANIONS_MAX,
		opts, Cfg.COMPANIONS_MAX, _companions_chosen)


func _class_label(d: Dictionary) -> String:
	var t: String = Cfg.CLASSES[d.cls].names.human
	if Cfg.CLASSES[d.cls].kits.human.size() > 1:
		t += " (%s)" % str(Cfg.KITS[d.kit].name).split(" ")[0].to_lower()
	return t


func _companions_chosen(picked: Array) -> void:
	for i in picked:
		company.add_candidate(Cfg.CANDIDATES[i].id)
	company.save()
	_company_screen()


func _company_screen() -> void:
	var r = RosterS.new()
	_show(r)
	r.setup(company)
	r.set_out.connect(func():
		menu.open("Not Yet", "The war map and the turn-based battle are the next phases of the rework.", [], -1, func(_r): pass))
