extends Node
# Prologue: The Fall of Home.
#   create     character creation (ui/create.gd) - the game waits
#   village    a peaceful morning; talk to villagers to gather companions, then the elder
#   forest     investigate the noises in the eastern woods (a demon patrol, then the portal)
#   prepare    back home at dusk: spend worker-hours, recruit, set orders
#   invasion   finite detachments attack; a recovery choice between them
#   collapse   the full horde: the village cannot hold, escape west
#   aftermath  who and what made it out; the company is saved for Act 1
# The village always falls. Your choices decide the condition you escape in.

const Cfg = preload("res://scripts/core/cfg.gd")

var main
var stage := "create"
var objective := ""
var flags := {}                 # discovery choice, preparations taken, outcomes
var prep_points := 0
var prep_t := 0.0
var clock := 0.0                # seconds since the night began
var spawn_queue: Array = []
var wave := -1                  # index of the detachment on the field
var wave_live := false
var next_wave_t := -1.0
var escape_x := 0.0
var patrol_sent := false
var reinforce_t := 0.0          # collapse: seconds until the next pack of reinforcements
var staged: Array = []          # the army seen massing at the portal
var _talk_hint := false


func start() -> void:
	stage = "village"
	on_party_changed()
	main.set_time(true, 12.0)
	main.hud.flash("A quiet morning in the village", 3.0)


func _role_name(r: String) -> String:
	return {"soldier": "warrior", "spear": "spearman", "archer": "ranger", "mage": "mage",
		"priest": "priest", "thief": "thief"}.get(r, r)


func on_party_changed() -> void:
	if stage != "village":
		return
	var n: int = main.party.size()
	if n < Cfg.PARTY_SIZE:
		objective = "Find companions - talk to villagers (E)  %d/%d.   The elder waits by the tavern." % [n, Cfg.PARTY_SIZE]
	else:
		objective = "Your company is ready. Talk to the elder by the tavern  (E)"


# ---------------------------------------------------------------- per frame

func tick(dt: float) -> void:
	match stage:
		"village":
			_village()
		"forest":
			_forest(dt)
		"prepare_return":
			check_return()
		"prepare":
			_prepare(dt)
		"invasion", "collapse":
			_night(dt)


func _village() -> void:
	pass


########################################## The Elder ###########################################

func talk_elder() -> void:
	var e = main.elder
	var me: String = main.player.hero_name
	match stage:
		"village":
			if main.party.is_empty():
				main.dialogue.open(e, "The Elder", [
					"%s. You hear it too, don't you? Howling in the eastern woods, three nights now." % me,
					"Don't go out there alone. Find people you trust - Bertram at the barracks, Brother Anselm at the chapel, the hunters by the range. Then come back to me."],
					[], func(_r): pass)
				return
			var pages := ["%s. You hear it too, don't you? Howling in the eastern woods, three nights now, and the birds have gone quiet." % me,
				"Take your companions past the east gate and find out what stirs. Come straight back."]
			main.dialogue.open(e, "The Elder", pages, [{"text": "We'll go now."}, {"text": "Not yet."}], func(r):
				if r == 0:
					_go_forest())
		"prepare":
			main.dialogue.open(e, "The Elder", ["Every hand that can hold a weapon is waiting by the barracks, the range, the chapel and the tower. Talk to them - they'll need gold for their kit."], [], func(_r): pass)
		_:
			main.dialogue.open(e, "The Elder", ["Go! There's no time for an old man's talk."], [], func(_r): pass)


func _go_forest() -> void:
	stage = "forest"
	objective = "Investigate the noises in the eastern forest"
	main.hud.flash("Head east, past the gate", 2.5)


func _forest(dt: float) -> void:
	# the afternoon wears on while you search
	main.set_time(true, minf(40.0, main.phase_t + dt * 0.25))
	var px: float = main.player.position.x
	var wall_x: float = main.buildings["wall"].position.x
	if not patrol_sent and px > wall_x + 420.0:
		patrol_sent = true
		for kind in Cfg.PATROL:
			for i in int(Cfg.PATROL[kind]):
				main.spawn_demon(kind, px + 320.0 + i * 26.0)
		main.hud.flash("Something moves between the trees!", 2.5)
	if px > Cfg.PORTAL_X - 330.0:
		_discover()


func _discover() -> void:
	stage = "discovered"
	main.portal.forced = 1.0
	for i in 9:
		# the massing army: a mix of every kind of demon
		var kinds := ["warclan", "thrall", "thrall", "thrall", "warclan", "thrall", "thrall", "thrall", "warclan"]
		var kind: String = kinds[i % kinds.size()]
		var d = main.spawn_demon(kind, Cfg.PORTAL_X + 30.0 + i * 16.0)
		d.staged = true
		staged.append(d)
	var opts: Array = []
	for o in Cfg.DISCOVERY:
		opts.append({"text": o.text})
	main.menu.open("A Portal in the Woods",
		"A ring of black stone hums with red fire. Beyond it, rank on rank of horned shapes gather in the smoke - an army, readying to march on your home.",
		opts, -1, _on_discovery)


func _on_discovery(r: Array) -> void:
	var o: Dictionary = Cfg.DISCOVERY[r[0]]
	flags["discovery"] = o.id
	prep_points = Cfg.PREP_POINTS + int(o.prep)
	var note := "You hurry home."
	match o.id:
		"formation":
			note = "You count their ranks: three raiding parties, then the whole host. You will know what is coming."
		"runes":
			note = "The runes are a summoning circle bound to something deeper. A scholar would want to know."
		"sabotage":
			note = "You topple a brazier into their powder and run. Their first raiding party will be smaller."
	if float(o.risk) > 0.0 and randf() < float(o.risk):
		var part: String = "head" if o.id == "runes" else "arm"
		main.player.add_injury(part)
		note += "\nYou did not get away unhurt: " + Cfg.INJURIES[part].to_lower() + "."
		flags["discovery_hurt"] = part
	for d in staged:
		if is_instance_valid(d):
			d.queue_free()
	staged.clear()
	stage = "prepare_return"
	objective = "Return to the village before nightfall"
	main.menu.open("The Portal", note, [], -1, func(_x): pass)


func _prepare(dt: float) -> void:
	prep_t -= dt
	main.set_time(true, lerpf(Cfg.DAY_LEN, 44.0, clampf(prep_t / Cfg.PREP_TIME, 0.0, 1.0)))
	objective = "Nightfall in %ds - talk to volunteers by the buildings to hire them, set orders (1-5, F).  N: begin the night" % int(ceil(maxf(0.0, prep_t)))
	if prep_t <= 0.0 or Input.is_action_just_pressed("skip"):
		_begin_night()


func check_return() -> void:
	# called every frame while walking home from the portal
	if stage == "prepare_return" and main.player.position.x < main.buildings["wall"].position.x:
		_open_prep()


func _open_prep() -> void:
	stage = "prep_menu"
	var opts: Array = []
	for o in Cfg.PREP:
		opts.append({"text": o.text + ("  [%d materials]" % int(o.mat) if int(o.mat) > 0 else ""), "cost": int(o.cost)})
	main.menu.open("Prepare for the Night",
		"The elder rings the bell. You have %d worker-hours before dark and %d materials.\nChoose what the village does with them." % [prep_points, main.materials],
		opts, prep_points, _on_prep)


func _on_prep(picks: Array) -> void:
	flags["prep"] = []
	for i in picks:
		var o: Dictionary = Cfg.PREP[i]
		if main.materials < int(o.mat):
			continue          # not enough materials: that order is dropped
		main.materials -= int(o.mat)
		flags.prep.append(o.id)
		main.apply_prep(o.id)
	stage = "prepare"
	prep_t = Cfg.PREP_TIME
	main.work_ok = true


func _begin_night() -> void:
	stage = "invasion"
	main.work_ok = false
	main.set_time(false, 0.0)
	main.villagers_hide = true
	clock = 0.0
	_send_wave(0)


func _send_wave(i: int) -> void:
	wave = i
	wave_live = true
	var w: Dictionary = Cfg.DETACHMENTS[i].duplicate()
	if i == 0 and flags.get("discovery", "") == "sabotage":
		w.thrall = int(ceil(w.thrall * 0.6))
	var spread := 14.0 + i * 4.0
	for kind in w:
		for k in int(w[kind]):
			spawn_queue.append({"t": clock + 1.0 + randf_range(0.0, spread), "kind": kind})
	spawn_queue.sort_custom(func(a, b): return a.t < b.t)
	var known := ""
	if flags.get("discovery", "") == "formation":
		var parts: Array = []
		for kind in w:
			parts.append("%d %s" % [int(w[kind]), kind])
		known = "  (" + ", ".join(parts) + ")"
	main.hud.flash("Raiding party %d of 3 approaches%s" % [i + 1, known], 3.0)
	objective = "Hold the east gate - raiding party %d of 3" % (i + 1)


func _night(dt: float) -> void:
	clock += dt
	main.set_time(false, minf(Cfg.NIGHT_LEN * 0.8, clock * 0.4))
	while not spawn_queue.is_empty() and float(spawn_queue[0].t) <= clock:
		var e: Dictionary = spawn_queue.pop_front()
		main.spawn_demon(e.kind, Cfg.SPAWN_X + randf_range(0.0, 20.0))
	if stage == "collapse":
		if main.player.position.x <= escape_x:
			_aftermath()
			return
		# The horde never runs dry: fresh packs keep pouring out of the portal until you flee.
		reinforce_t -= dt
		if reinforce_t <= 0.0:
			reinforce_t = Cfg.COLLAPSE_REINFORCE_EVERY
			if main.live_demons() + spawn_queue.size() < Cfg.MAX_LIVE_DEMONS:
				for kind in Cfg.COLLAPSE_REINFORCE:
					for k in int(Cfg.COLLAPSE_REINFORCE[kind]):
						spawn_queue.append({"t": clock + randf_range(0.0, 4.0), "kind": kind})
				spawn_queue.sort_custom(func(a, b): return a.t < b.t)
		return
	if next_wave_t >= 0.0 and clock >= next_wave_t:
		next_wave_t = -1.0
		_send_wave(wave + 1)
	if wave_live and spawn_queue.is_empty() and main.live_demons() == 0:
		wave_live = false
		main.on_wave_cleared()
		if wave >= Cfg.DETACHMENTS.size() - 1:
			_collapse("Before dawn, the portal splits wide open.")
		else:
			_open_recovery()


func _open_recovery() -> void:
	var opts: Array = []
	for o in Cfg.RECOVERY:
		var ok := true
		if o.id == "repair":
			ok = main.materials >= 2
		elif o.id == "rest":
			ok = main.rations >= 1
		opts.append({"text": o.text, "ok": ok})
	main.menu.open("A Lull in the Fighting",
		"Raiding party %d is broken. The next will come soon. There is time for one thing.\nMorale %d   Fatigue %d   Medicine %d   Materials %d   Rations %d" % [
			wave + 1, int(main.morale), int(main.fatigue), main.medicine, main.materials, main.rations],
		opts, -1, _on_recovery)


func _on_recovery(r: Array) -> void:
	main.apply_recovery(Cfg.RECOVERY[r[0]].id)
	next_wave_t = clock + 5.0


func on_keep_fallen() -> void:
	if stage != "collapse" and stage != "aftermath":
		_collapse("The tavern is burning.")


func _collapse(why: String) -> void:
	stage = "collapse"
	wave_live = false
	next_wave_t = -1.0
	var w: Dictionary = Cfg.FINAL_ASSAULT
	for kind in w:
		for k in int(w[kind]):
			spawn_queue.append({"t": clock + randf_range(0.5, Cfg.FINAL_ASSAULT_SPREAD), "kind": kind})
	reinforce_t = Cfg.FINAL_ASSAULT_SPREAD * 0.5
	spawn_queue.sort_custom(func(a, b): return a.t < b.t)
	var trail: bool = "trail" in flags.get("prep", [])
	escape_x = main.buildings["wall_w"].position.x + 30.0 if trail else Cfg.WORLD_LEFT + 160.0
	main.on_collapse()
	objective = "ESCAPE WEST with your companions  (order 1: Follow brings the garrison along)"
	main.hud.flash("%s\nThe whole horde pours out. The village cannot hold - flee west!" % why, 5.0)


func _aftermath() -> void:
	stage = "aftermath"
	var res: Dictionary = main.collect_survivors()
	flags["result"] = res
	var lines: Array = []
	lines.append("%s's company reaches the Grand City as refugees." % main.player.hero_name)
	lines.append("")
	lines.append("Companions:")
	for p in res.party:
		var inj: String = (", " + ", ".join(p.injuries) + " wound") if not p.injuries.is_empty() else ""
		lines.append("   %s (%s) - %s%s" % [p.name, p.people, "made it" if p.alive else "lost in the fall", inj])
	lines.append("Garrison troops who escaped: %d   (lost: %d)" % [res.troops_saved, res.troops_lost])
	lines.append("Villagers who escaped: %d of %d" % [res.villagers_saved, res.villagers_total])
	var saved: Array = []
	for k in ["relic", "tools", "medicine"]:
		if k in flags.get("prep", []):
			saved.append({"relic": "the chapel relic", "tools": "the blacksmith's tools", "medicine": "medicines"}[k])
	if not saved.is_empty():
		lines.append("Saved from the flames: " + ", ".join(saved))
	match flags.get("discovery", ""):
		"formation":
			lines.append("Intelligence: you know how their raiding parties are organised.")
		"runes":
			lines.append("Clue: the portal runes point to something deeper.")
		"sabotage":
			lines.append("Their officers will remember the villager who burned their powder.")
	lines.append("Treasury: %d gold, %d materials, %d medicine, %d rations" % [main.gold, main.materials, main.medicine, main.rations])
	lines.append("")
	lines.append("Act 1: Ashes of Home  -  to be continued.   R to play again")
	main.save_company(flags)
	main.finish("\n".join(lines))
