extends SceneTree
# Opens every file of the game: scripts must compile, pictures, shaders and fonts must load,
# and every file the scripts name must exist.
#   godot --headless --path . --script tests/test_files.gd      DW_UNUSED=1 also lists pictures no script names

const Cfg = preload("res://scripts/core/cfg.gd")
const Skills = preload("res://scripts/data/skills.gd")
var bad := 0
var count := {}


func _fail(why: String) -> void:
	bad += 1
	print("FAIL ", why)


func _walk(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if not f.begins_with("."):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with("."):
			_walk(dir.path_join(d), out)


func _init() -> void:
	for id in Skills.FOES:                 # the name plate needs a word for every enemy blow
		if not Skills.STRIKES.has(id):
			_fail("enemy blow without a name: " + id)
	var files: Array = []
	for d in ["res://scripts", "res://assets", "res://tests"]:
		_walk(d, files)
	var code := ""
	for f in files:
		var e: String = f.get_extension()
		count[e] = int(count.get(e, 0)) + 1
		match e:
			"gd":
				code += FileAccess.get_file_as_string(f)
				var s = load(f)
				if s == null or not s.can_instantiate():
					_fail("script does not compile: " + f)
			"png":
				var t = load(f)
				if t == null or t.get_width() < 1 or t.get_height() < 1:
					_fail("picture does not load: " + f)
				elif t.get_image().is_invisible() and not "night_camp" in f:      # (that camp is one painting: no ground of its own)
					_fail("picture is empty: " + f)
			"gdshader":
				var sh = load(f)
				if sh == null or sh.code.is_empty():
					_fail("shader does not load: " + f)
			"ttf", "otf":
				if load(f) == null:
					_fail("font does not load: " + f)
	# Every complete path written in a script.
	var re := RegEx.new()
	re.compile("res://[A-Za-z0-9_/.\\-]+\\.[a-z]+")
	var named := {}
	for m in re.search_all(code):
		named[m.get_string()] = true
	for p in named:
		if not ResourceLoader.exists(p) and not FileAccess.file_exists(p):
			_fail("a script names a missing file: " + p)
	# Everybody in the roster has a sprite with the right height.
	for cls in Cfg.CLASSES:
		for sx in Cfg.SEXES:
			var a: Dictionary = Cfg.anim_def(Cfg.roster_key(cls, sx))
			if not ResourceLoader.exists(a.file):
				_fail("no sprite for %s %s" % [cls, sx])
				continue
			var h: int = load(a.file).get_image().get_used_rect().size.y
			if h < 30 or h > 110:
				_fail("strange size: %s %s is %d high" % [cls, sx, h])
	if OS.has_environment("DW_UNUSED"):
		for f in files:
			if f.get_extension() == "png" and not code.contains(f.get_file().get_basename()):
				print("UNUSED? ", f)
	print("files opened: ", count, ", paths checked: ", named.size())
	print("ALL PASSED" if bad == 0 else "FAILED: %d" % bad)
	quit(0 if bad == 0 else 1)
