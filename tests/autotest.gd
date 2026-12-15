extends Node
# Headless playthrough of the prologue. Run with:
#   DW_AUTOTEST=1 DW_SPEED=8 godot --headless --path .
# Picks the first options in every menu, talks to the elder, walks to the portal,
# returns, recruits, holds the gate through the three raiding parties, then escapes west.
# Prints the state every 20 game-seconds and "RESULT: ESCAPED" at the end.
# DW_HERO=ranger,f,dark picks the class, sex and look (default warrior,m,light).
# DW_RECRUIT=archer,priest,mage,thief,spear hires waiting volunteers of those roles at dusk (gold is topped up).
# DW_PICK=bertram,jun,anselm asks those companions along (ids in Cfg.CANDIDATES) instead of the first three.
# DW_SHOTS=/some/dir saves a screenshot every few game-seconds (run with a window, not --headless).
# DW_CREATE=1 shows the character creation screen first (picked after 2 s); DW_SLOWTALK=1 leaves
# each speech bubble up for 2 s before answering (both for screenshots).

var main
var t := 0.0
var next_log := 0.0
var menu_wait := 0.0
var recruited := false
var tap := 0
var asked := false
var talk_t := 0.0


# The character creation choice for this run (main calls this instead of showing the screen).
############################################ Setup #############################################

func hero_choice() -> Dictionary:
	var p := (OS.get_environment("DW_HERO") if OS.has_environment("DW_HERO") else "warrior,m,light").split(",")
	return {"name": "Tester", "cls": p[0], "sex": p[1] if p.size() > 1 else "m", "preset": p[2] if p.size() > 2 else "light"}


func _ready() -> void:
	main = get_parent()
	process_priority = -100      # run before the game each frame so "just pressed" keys are seen
	Engine.time_scale = float(OS.get_environment("DW_SPEED")) if OS.has_environment("DW_SPEED") else 4.0


var next_shot := 0.5
var shots := 0


######################################### Playthrough ##########################################

func _process(dt: float) -> void:
	t += dt
	if OS.has_environment("DW_SHOTS") and t >= next_shot:
		next_shot = t + (1.0 if t < 3.0 or (main.dialogue.talking and shots < 14) else 6.0)
		shots += 1
		var img := get_viewport().get_texture().get_image()
		img.save_png(OS.get_environment("DW_SHOTS").path_join("shot_%03d_%s.png" % [shots, main.prologue.stage]))
	if tap > 0:
		tap -= 1
		if tap == 0:
			Input.action_release("interact")
	var cr = main.get_children().filter(func(n): return n.has_signal("done"))
	if not cr.is_empty():
		if t > 2.0:
			cr[0].hero_name = "Tester"
			cr[0].done.emit(hero_choice())
			cr[0].queue_free()
			get_tree().paused = false
		return
	if main.dialogue.talking:
		talk_t += dt
		if not OS.has_environment("DW_SLOWTALK") or talk_t > 2.0:
			talk_t = 0.0
			main.dialogue.auto_answer(0)      # first option: "Come with me", "Hire", "We'll go now"
		return
	if main.menu.is_open:
		menu_wait += dt
		if menu_wait > 0.3:
			menu_wait = 0.0
			if main.game_over:
				_log()
				print("RESULT: ", main.hud.msg_l.text.split("\n")[0])
				get_tree().quit()
			else:
				main.menu.auto_pick()
		return
	if main.game_over:
		return
	var p = main.player
	var st: String = main.prologue.stage
	var goal: float = p.position.x
	Input.action_press("attack")
	match st:
		"village":
			if not asked:
				# ask companions along by talking to them where they stand
				var want: Array = OS.get_environment("DW_PICK").split(",", false) if OS.has_environment("DW_PICK") else []
				var target = null
				for n in main.candidates:
					if (want.is_empty() or n.data.id in want) and main.party.size() < main.Cfg.PARTY_SIZE:
						target = n
						break
				if target == null:
					asked = true
				else:
					goal = target.position.x
					if absf(p.position.x - goal) < 10.0:
						main.talk_to(target)
			if asked:
				goal = main.elder.position.x + 10.0
				if absf(p.position.x - goal) < 12.0:
					main.talk_to(main.elder)
		"forest":
			goal = Cfg_portal() + 100.0
		"prepare_return":
			goal = main.buildings["wall"].position.x - 200.0
		"prepare":
			if not recruited:
				recruited = true
				main.gold += 20
				if OS.has_environment("DW_RECRUIT"):
					for r in OS.get_environment("DW_RECRUIT").split(",", false):
						for v in main.volunteers:
							if v.role == r.strip_edges() and main.can_recruit(v.role):
								main.hire(v)
								break
			if main.prologue.prep_t < main.Cfg.PREP_TIME - 8.0:
				main.prologue.prep_t = 0.0        # no need to wait out the dusk
			goal = main.buildings["wall"].position.x + main.buildings["wall"].half_w + 40.0
		"invasion":
			goal = main.buildings["wall"].position.x + main.buildings["wall"].half_w + 40.0
		"collapse":
			goal = main.Cfg.WORLD_LEFT
	if p.dead:
		goal = p.position.x
	Input.action_release("move_left")
	Input.action_release("move_right")
	if goal > p.position.x + 4.0:
		Input.action_press("move_right")
	elif goal < p.position.x - 4.0:
		Input.action_press("move_left")
	if t >= next_log:
		next_log = t + 20.0
		_log()


func Cfg_portal() -> float:
	return main.Cfg.PORTAL_X


############################################# Log ##############################################

func _log() -> void:
	var w = main.buildings["wall"]
	var party_alive := 0
	for a in main.party:
		if not a.dead:
			party_alive += 1
	var v_alive := 0
	var v_out := 0
	for v in main.villagers:
		if not v.dead:
			v_alive += 1
		if v.escaped:
			v_out += 1
	print("t=%4d  %-14s wave=%d  demons=%d  party=%d  garrison=%d  morale=%d  fatigue=%d  wall=%d  keep=%d  player=%d  x=%d  villagers=%d/%d (escaped %d)" % [
		int(t), main.prologue.stage, main.prologue.wave + 1, main.demon_count(), party_alive, main.garrison.size(),
		int(main.morale), int(main.fatigue), int(w.hp), int(main.keep.hp), int(main.player.hp), int(main.player.position.x),
		v_alive, main.villagers.size(), v_out])
