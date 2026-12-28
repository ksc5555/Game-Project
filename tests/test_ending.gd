extends SceneTree
# The end of Act 1 on the real screens: it plays through for every people, alone or with four companions, gives what it
# promises, goes on where the game was closed, and lands in the city with Act 2 waiting.
#   godot --headless --path . --script tests/test_ending.gd      OUT=folder/ takes pictures (needs a window)

const Ending = preload("res://scripts/data/ending.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const Missions = preload("res://scripts/data/missions.gd")
const Sound = preload("res://scripts/core/sound.gd")

var bad := 0
var n := 0
var main
var co
var out := OS.get_environment("OUT")
var said: Array = []
var shots := 0


func ok(v: bool, what: String) -> void:
	n += 1
	if not v:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	_go.call_deferred()


func _shot(name_: String) -> void:
	if out != "":
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(out + "end_%02d_%s.png" % [shots, name_])
		shots += 1


func _found(cls: String, friends: Array) -> void:
	co = main.CompanyS.found({"name": "Aldric", "cls": cls, "sex": "m"})
	main.company = co
	for id in friends:
		co.add_candidate(id)
	co.flags.merge({"stage": "act1", "queen": true, "met": ["edda"], "map_won": Missions.NODES.keys().filter(func(k): return k != Missions.START), "act1_won": true}, true)


# Plays until the card is done, or until the scene `stop` begins. answer: what to mend.
func _play(answer: int, stop := "") -> bool:
	for i in 60000:
		await process_frame
		var v = main.screen
		if v == null or not is_instance_valid(v):
			continue
		if v.get("script_id") != null and v.script_id != "":
			if v.script_id == stop:
				return true
			if v.talk != null and v.talk.talking:
				var page: String = v.talk._page_text()
				if said.is_empty() or said[-1] != page:
					said.append(page)
					ok(not "{" in page, "a gap in the text: " + page)
					if out != "":
						v.talk.typed = 999.0
						await create_timer(0.35).timeout
						_shot(v.script_id)
				v.talk.typed = 999.0
				if v.talk.page < v.talk.pages.size() - 1:
					v.talk.advance()
				else:
					v.talk.auto_answer(mini(answer, maxi(0, v.talk.options.size() - 1)))
		elif v.has_method("go_on"):
			if out != "":
				v._t = 99.0
				await process_frame
				_shot("card")
			ok(v.lines.size() >= 6 and v.lines.all(func(l): return l[3] < 340.0), "the card fits: %s" % [v.lines])
			v.go_on()
			v.go_on()
		elif co.flags.get("act1_ended", false):
			return true
	return false


func _go() -> void:
	Engine.time_scale = 3.0 if out != "" else 40.0
	await process_frame
	main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	paused = false
	for c in main.get_children():
		if c.get_script() == main.CreateS:
			c.queue_free()
	for id in Ending.SCENES:                  # everybody who is in a scene has a picture and stands on a real place
		var sc: Dictionary = Ending.SCENES[id]
		ok(Cfg.BATTLE_SCENES.has(sc.place), "place of " + id)
		for who in sc.cast:
			ok(not sc.cast[who].has("file") or ResourceLoader.exists(sc.cast[who].file), "picture of %s in %s" % [who, id])
		for s in sc.steps:
			ok(s[0] in ["wait", "light", "dark", "sound", "run"] or sc.cast.has(s[1]) or s[0] in ["with", "reply"], "nobody called %s in %s" % [s[1], id])
	# --- once through, for each of the five peoples, and for each thing to mend
	var runs := [["oathsworn", ["bertram", "isolde", "jun"], 0], ["druid", [], 1], ["monk", ["bertram"], 2], ["runesmith", ["isolde", "jun"], 0], ["tidespear", ["bertram", "isolde", "jun"], 1]]
	for r in (runs if out == "" else runs.slice(0, 1)):
		_found(r[0], r[1])
		said = []
		co.gold = 100
		co.iron = 0
		var water := int(co.party.supplies.water)
		main._ending()
		var healed: bool = r[2] == 1
		if healed:
			co.flags["mended"] = true
		ok(await _play(r[2]), "%s: the ending never ended" % r[0])
		ok(said.size() >= 48, "%s: only %d pages" % [r[0], said.size()])
		ok(not co.flags.has("mend_words") and co.flags.get("mended", false) == healed, "%s: whether the bishop has healed us once is kept" % r[0])
		ok(co.gold == 100 + Ending.REWARD and co.flags.mend_first == r[2], "%s: %d gold, mended %s" % [r[0], co.gold, co.flags.get("mend_first")])
		ok(co.iron == (4 if r[2] == 0 else 0) and int(co.party.supplies.water) >= water + (6 if r[2] == 1 else 0), "%s: the gift of what was mended" % r[0])
		await process_frame
		ok(main.screen.get_script() == main.CityS and not co.flags.on_map and co.flags.map_at == Missions.START, "%s: back in the city" % r[0])
		await create_timer(1.0).timeout
		_shot("city")
	# --- closed in the middle: it goes on with the scene that was not seen yet
	_found("archer", ["bertram"])
	main._ending()
	await _play(0, "e_council")
	ok(co.flags.ending == 1 and co.iron == 4, "saved after the first scene")
	var again = main.CompanyS.load_saved()
	ok(again != null and int(again.flags.ending) == 1 and again.flags.act1_won, "the save knows it")
	main.company = again
	co = again
	said = []
	main._resume()
	ok(await _play(0), "goes on after loading")
	ok(co.iron == 4 and not said.any(func(p): return "spades" in p), "the first scene does not come twice")
	# --- one of the village is let go: a last wish, a chair in the tavern, and home with us at the end
	_found("archer", ["bertram", "jun"])
	co.flags.erase("act1_won")
	said = []
	main._company_screen()
	paused = false
	await process_frame
	var r = main.screen
	r._gone(co.party.find("bertram"))
	ok(main.screen.get("script_id") == "l_bertram", "a scene when Bertram goes")
	for i in 60000:
		await process_frame
		var v = main.screen
		if v.get("script_id") == null:
			break
		if v.talk != null and v.talk.talking:
			said.append(v.talk._page_text())
			v.talk.typed = 999.0
			_shot("farewell")
			if v.talk.page < v.talk.pages.size() - 1:
				v.talk.advance()
			else:
				v.talk.auto_answer(0)
	ok(said.any(func(p): return "avenge our village" in p) and main.screen.get_script() == main.RosterS, "please avenge our village, and back to the party: %s" % [said])
	var tavern: int = main.CityS.City.TAVERN
	main._streets(tavern, 1)
	await create_timer(0.6).timeout
	ok(main.screen.people.has("bertram") and not main.screen.people.has("jun"), "Bertram waits in the tavern, and only he")
	_shot("tavern")
	main.screen.speak("bertram")
	main.screen.talk.typed = 999.0
	_shot("tavern_talk")
	main.screen.talk.auto_answer(0)
	ok(co.party.find("bertram") in co.party.members and main.screen.walkers.any(func(w): return w.id == "bertram"), "and comes along again")
	ok(not Ending.part(co, co.party.find("bertram")), "the wish is said only once")
	ok(Ending.part(co, co.party.find("jun")), "Joss has his own")
	co.flags["act1_won"] = true
	said = []
	main._ending()
	ok(await _play(0), "home, with those who waited")
	ok(said.any(func(p): return "You avenged them" in p) and said.any(func(p): return "You kept your word" in p), "both come home")
	ok(co.party.find("bertram") in co.party.members and co.party.find("jun") in co.party.members and Ending.waiting(co).is_empty(), "and are with us again")
	# --- a save from before there was an ending gets it now; one that has seen it does not
	ok(co.flags.act1_ended, "seen")
	main._resume()
	await process_frame
	ok(main.screen.get_script() == main.CityS, "no second ending")
	# --- somebody dead is named on the card
	co.party.living().filter(func(c): return not c.is_leader)[0].die()
	ok(Ending.tally(co).any(func(l): return "cathedral" in l), "the dead are on the card")
	var other := preload("res://scripts/data/company.gd").new()      # the ending speaks only of what was really done
	other.flags = {"map_won": ["meadow", "camp", "bridge", "captain"]}
	ok(Ending._free(other) == "Three places are free again.", "the card counts the places we won")
	ok(Ending.NO_TUNNEL in str(Ending.scene(other, "e_council").steps) and not Ending.TUNNEL in str(Ending.scene(other, "e_council").steps), "no mine, no tunnel")
	other.flags.map_won.append("mine")
	ok(Ending.TUNNEL in str(Ending.scene(other, "e_council").steps), "with the mine, the tunnel")
	# --- Edda tells about the building, and the map shows the snow
	main._streets(0, 1)
	await create_timer(0.5).timeout
	main.screen.speak("edda")
	await process_frame
	ok(main.screen.talk.pages[0] == Ending.MENDS[0].edda[0], "Edda: %s" % [main.screen.talk.pages])
	main._map()
	await create_timer(1.0).timeout
	_shot("map")
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d FAILED" % bad)
	quit(1 if bad else 0)
