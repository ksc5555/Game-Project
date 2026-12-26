extends SceneTree
# godot --headless --path . --script tests/test_roles.gd
# Who the leader was at home: the guard, the hunter, the apprentice or the acolyte is the leader when the
# class is the same, for a man and a woman, and is then not in the village. Everybody else is a traveller.
# Also plays the raid scene with nobody left at home.

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Village = preload("res://scripts/data/village.gd")
const VillageS = preload("res://scripts/world/village_scene.gd")
const StoryS = preload("res://scripts/world/story_scene.gd")
const ROLES := {"oathsworn": "bertram", "arbalister": "jun", "alchemist": "isolde", "dawnpriest": "anselm"}

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL  ", what)


func _init() -> void:
	_go.call_deferred()


func _co(cls: String, sex: String):
	var co = CompanyS.found({"name": "Robin", "cls": cls, "sex": sex, "gift": ""})
	co.flags["met"] = []
	return co


func _go() -> void:
	await process_frame
	for cls in Cfg.CLASSES:
		ok(Village.role(cls) == ROLES.get(cls, ""), "%s is the right villager" % cls)
	for cls in ["oathsworn", "arbalister", "alchemist", "dawnpriest", "druid"]:
		for sex in ["m", "f"]:
			var seen := []
			for part in Village.PARTS.size():
				var co = _co(cls, sex)
				var v = VillageS.new()
				root.add_child(v)
				v.quiet = true
				v.open(co, part, -1)
				seen.append_array(v.people.keys())
				if part == 0:
					v.speak("elder")
					ok(v.talk.talking, "%s %s talks with the elder" % [cls, sex])
				v.queue_free()
				await process_frame
			for id in ROLES.values():
				ok(seen.has(id) == (id != ROLES.get(cls, "")), "%s %s: %s" % [cls, sex, id])
	for id in ROLES.values():
		ok(Village.PEOPLE.elder.home.has(id) and Village.LIVES.has(id), id + " has words")
	for id in Village.PEOPLE:
		for cls in ROLES:
			var d: Dictionary = Village.PEOPLE[id]
			ok(not d.has("first") or Village.first_words(d, cls).size() >= 2, "%s speaks to the %s" % [id, cls])
	ok(_co("oathsworn", "f").party.leader().origin == "Village guard" and _co("monk", "m").party.leader().origin == "Villager", "origin")
	# the hinge: the leader says it as the guard, nobody says it otherwise; and all three friends can come along
	for run in [["oathsworn", ["jun", "isolde", "anselm"], "overheard", true], ["alchemist", ["jun"], "overheard", false], ["oathsworn", ["jun", "isolde", "anselm"], "", false], ["alchemist", ["bertram", "jun", "anselm"], "", false]]:
		var co = _co(run[0], "f")
		for id in run[1]:
			ok(co.add_candidate(id), "%s comes along" % id)
		for scene in ([run[2]] if run[2] != "" else StoryS.Story.SCENES.keys().filter(func(k): return StoryS.Story.SCENES[k].cast.values().any(func(c): return c.get("file", "") == "stay"))):
			var over := [false]
			var hinge := false
			var st = StoryS.new()
			root.add_child(st)
			st.done.connect(func(): over[0] = true)
			st.play(co, scene)
			ok(not st.cast.has("s0"), "nobody is left at home" if run[1].size() == 3 else "somebody is left")
			Engine.time_scale = 12.0
			for i in 1500:
				await process_frame
				if over[0]:
					break
				if st.talk != null and st.talk.talking:
					hinge = hinge or (str(st.talk.pages).contains("Only the gate watch") and st.talk.who == st.cast.leader)
					st.talk.auto_answer(0)
			Engine.time_scale = 1.0
			ok(over[0], "%s plays to its end for the %s" % [scene, run[0]])
			if run[2] != "":
				ok(hinge == run[3], "the hinge and the " + run[0])
			st.queue_free()
			await process_frame
	print("ALL PASSED (%d checks)" % checks if fails == 0 else "FAILED %d of %d" % [fails, checks])
	quit(1 if fails > 0 else 0)
