extends SceneTree
# What the cards and the box say about every skill: it fits, it is there, and the numbers are the ones of the rules.
#   godot --headless --path . --script tests/test_tells.gd

const Rules = preload("res://scripts/battle/rules.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Tells = preload("res://scripts/battle/tells.gd")
const Lessons = preload("res://scripts/battle/lessons.gd")
const Company = preload("res://scripts/data/company.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")

const CARD := 104.0                 # room for words on one of four cards
const BOX := 376.0

var fails := 0
var checks := 0


func _init() -> void:
	_go.call_deferred()


func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		fails += 1
		print("FAIL ", what)


func _go() -> void:
	for cls in Skills.SKILLS:
		var guest: bool = Skills.GUESTS.has(cls)
		if not guest and not preload("res://scripts/core/cfg.gd").CLASSES.has(cls):
			continue
		var r = Rules.new()
		r.begin(Company.found({"name": "Edda", "cls": "oathsworn" if guest else cls, "sex": "f"}).party, ["goblin"], [cls] if guest else [])
		var u: Dictionary = r.units.filter(func(x): return not x.foe and x.cls == cls)[0]
		var foe: Dictionary = r.living(true)[0]
		foe.def = 0
		for s in [{}] + Skills.SKILLS[cls]:
			var who: String = "%s, %s: " % [cls, s.get("name", "Attack")]
			var c := Tells.card(u, s)
			for line in c:
				ok(line != "" and UI.text_w(line, 8) <= CARD, who + "fits the card: " + line)
			if not s.is_empty():
				var words := Tells.facts(u, s)
				var lines := UI.wrap(words + " " + Lessons.TIPS[s.name], 10, BOX).size()
				ok(words != "" and lines <= 4, who + "fits the box (%d lines)" % lines)
			if s.get("kind", "hit") in ["hit", "row", "all"]:
				var real: float = r._damage(u, foe, s, 1.0) / r.match_up(u, foe, s) / r._trait(u, foe)      # the card is for any enemy; the target's own card counts the trait in
				ok(absf(real - Tells._damage(u, s)) <= 1.0, who + "the damage is true: %s, %d" % [real, Tells._damage(u, s)])
			elif Tells.heals(u, s) > 0 if s.kind in ["heal", "healall"] or s.has("mends") else false:
				u.max_hp = 500
				u.hp = 251                      # not below half: the Dawnpriest heals more there
				u.use = Skills.SKILLS[cls].find(s)
				u.pool = 99
				r.act(u, "skill", u)
				ok(u.hp == 251 + Tells.heals(u, s), who + "the healing is true")
	print("ALL PASSED (%d checks)" % checks if fails == 0 else "FAILED: %d" % fails)
	quit(0 if fails == 0 else 1)
