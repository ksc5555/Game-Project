extends SceneTree
# The three shops one can walk into: the doors, the way back, who stands there, the sign "Next", and the question before gold is spent.
#   godot --headless --path . --script tests/test_shops.gd

const MainS = preload("res://scripts/core/main.gd")
const City = preload("res://scripts/data/city.gd")
const Confirm = preload("res://scripts/ui/confirm.gd")
const Gear = preload("res://scripts/data/gear.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")

var fails := 0
var checks := 0
var main


func _init() -> void:
	_go()


func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		fails += 1
		print("FAIL ", what)


func _go() -> void:
	await process_frame
	main = MainS.new()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	for c in main.get_children():
		if c.get_script() == main.CreateS:
			c.queue_free()
	var co = main.CompanyS.found({"name": "Edda", "cls": "oathsworn", "sex": "f"})
	main.company = co
	co.gold = 60
	co.flags.merge({"stage": "act1", "queen": true, "met": ["master"], "map_won": ["meadow"], "lessons": ["skip"]}, true)
	for id in ["nell", "ottla", "hob"]:
		await _shop(id)
	await _sign(co)
	_words()
	print("ALL PASSED (%d checks)" % checks if fails == 0 else "FAILED: %d" % fails)
	quit(0 if fails == 0 else 1)


func _wait(n: int) -> void:
	for i in n:
		await process_frame
		paused = false


# Through the door, talk, and out again in front of the same door.
func _shop(id: String) -> void:
	var door := id + "_door"
	main._streets(City.PEOPLE[door].part, 1, 300.0)
	await _wait(60)
	main.screen.speak(door)
	await _wait(150)
	var v = main.screen
	ok(v.part == City.PEOPLE[id].part and v.people.keys() == [id], "%s stands in the shop behind that door" % id)
	ok(City.PARTS[v.part].out[0] == City.PEOPLE[door].part, "%s: the way out leads back to the street" % id)
	var s = load("res://scripts/ui/shop.gd").new()
	root.add_child(s)
	s.open(main.company, id)
	ok(not s.goods.is_empty(), "%s has something to sell" % id)
	s.close()
	await process_frame


# "Next" leads to the shop from anywhere.
func _sign(co) -> void:
	co.party.supplies.rations = 0
	for part in [0, 3, 5, City.NELL]:
		main._streets(part, 1, 300.0)
		await _wait(60)
		var to: Dictionary = main.screen.next()
		var way: Array = main.screen._toward(to)
		ok(to.id == "nell", "without food: to Nell, from %d" % part)
		if part == 5:
			ok(way[0] == "nell_door", "in her street the sign stands over her door: %s" % [way])
		elif part == City.NELL:
			ok(way[0] == "nell", "inside it stands over her: %s" % [way])
		else:
			ok(way[0] == "" and way[1] == 1, "to the right, from street %d: %s" % [part, way])


# Every question fits on the note.
func _words() -> void:
	var all := []
	for id in Gear.ITEMS:
		all.append(["Buy %s?" % Gear.ITEMS[id].name, ""])
		all.append(["Sell %s?" % Gear.ITEMS[id].name, "You get 88 gold."])
		all.append(["Wear it now?", "For Brother Anselm. %s goes into the bag." % Gear.ITEMS[id].name])
	for q in all:
		var c = Confirm.new()
		c.title = q[0]
		c.text = q[1]
		var l: Array = c._lines()
		ok(l.back()[1].y <= 190.0 and l.all(func(r): return UI.hand().get_string_size(r[0], 0, -1, r[2]).x <= 126.0), "it fits: %s" % [q])
		c.free()
