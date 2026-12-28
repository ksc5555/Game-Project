extends SceneTree
# Greetings between the five peoples: every one is said on the real city streets to a leader of that people, once and
# never again, and to nobody else. Also Niamh's scenes and the talks by the fire.
#   godot --headless --path . --script tests/test_greetings.gd

const CompanyS = preload("res://scripts/data/company.gd")
const Greetings = preload("res://scripts/data/greetings.gd")
const City = preload("res://scripts/data/city.gd")
const Village = preload("res://scripts/data/village.gd")
const Camp = preload("res://scripts/data/camp.gd")
const Prologue = preload("res://scripts/data/prologue.gd")
const Cfg = preload("res://scripts/core/cfg.gd")

var bad := 0
var n := 0


func ok(v: bool, what: String) -> void:
	n += 1
	if not v:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await process_frame
	paused = false
	for race in Cfg.RACES:
		var own := 0
		for sex in ["m", "f"]:
			var co = CompanyS.found({"name": "Aldric", "cls": Cfg.RACES[race].classes[0], "sex": sex})
			main.company = co
			co.flags["queen"] = true
			co.flags["map_won"] = ["mine"]        # Bekele and Tekle come to the city after that
			for id in Greetings.FIRST:
				var line: Array = Greetings.FIRST[id].get(race, [])
				own += int(not line.is_empty())
				ok(City.PEOPLE.has(id) or Village.PEOPLE.has(id), id + " is somebody")
				ok(line.all(func(p): return p.length() <= 190), "%s to %s is short" % [id, race])
				if not City.PEOPLE.has(id):
					var pages := Greetings.first(id, co.party.leader(), Village.PEOPLE[id].first)
					ok(pages[0] == Village.PEOPLE[id].first[0] and pages[1] == line[0], "%s greets a %s" % [id, race])
					continue
				main._streets(City.PEOPLE[id].part, 1)
				await process_frame
				var v = main.screen
				if not v.people.has(id):
					ok(false, id + " is there")
					continue
				v.speak(id)
				var said: String = " ".join(v.talk.pages)
				var want: String = "" if line.is_empty() else line[0].replace("{sib}", "Brother" if sex == "m" else "Sister")
				ok(not "{sib}" in said, "no gap in the words of " + id)
				ok(line.is_empty() or v.talk.pages[0] == want, "%s greets a %s: %s" % [id, race, said])
				for other in Greetings.FIRST[id]:
					ok(other == race or not Greetings.FIRST[id][other][0].left(22) in said, "%s does not take a %s for a %s" % [id, race, other])
				v.talk.talking = false
				v.leaving = false
				v.speak(id)
				ok(line.is_empty() or v.talk.pages.is_empty() or v.talk.pages[0] != want, id + " greets only once")
				v.talk.talking = false
		ok(own >= 6, "%s: greeted by %d" % [race, own / 2])
		for scene in ["capital"]:
			for s in Prologue.SCENES[scene].steps:
				if s[0] == "kin":
					ok(s[2].has(race) or s[2].has(""), "Niamh knows what to say to a " + race)
		# by the fire
		var co = CompanyS.found({"name": "Aldric", "cls": Cfg.RACES[race].classes[0], "sex": "f"})
		for id in Greetings.CAMP:
			ok(Cfg.CANDIDATES.any(func(c): return c.id == id) and Greetings.CAMP[id][1].answers.size() == 2, id + " can tell it")
			var its: bool = Greetings.CAMP[id][0] == race
			var talk: Dictionary = Greetings.camp(id, co.party.leader(), [])
			ok(talk.is_empty() != its, "%s talks to a %s" % [id, race])
			if its and co.add_candidate(id):
				ok(Camp.talk(co).get("kin", false), id + " begins with their own people")
				Camp.heard(co, id, true)
				ok(not Camp.talk(co).get("kin", false), id + " says it once")
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d of %d FAILED" % [bad, n])
	quit(mini(bad, 1))
