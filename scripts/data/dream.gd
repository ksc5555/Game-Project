extends RefCounted
# What the Abyss does to those who walk in it (Lore Book 3.6): the Dreamer copies what it has heard and seen, and gets
# it a little wrong. Nothing here hurts anybody, and nobody explains it. Shown by scripts/world/dreaming.gd.
#
#   One step too many   we stop, and one more foot comes down behind us
#   Whispers            in the rat runs it knows our names; on floor 2 it repeats what somebody said by the fire
#   One too many        once a descent, on floor 2: for one square, somebody else walks at the end of the line

const L = preload("res://scripts/data/labyrinth.gd")
const Camp = preload("res://scripts/data/camp.gd")
const Greetings = preload("res://scripts/data/greetings.gd")
const Cfg = preload("res://scripts/core/cfg.gd")

# Chances by storey: the halls, the rat runs, the empty cells.
const STEP := [0.1, 0.22, 0.4]              # each time we stop
const WHISPER := [0.0, 0.25, 0.45]          # each new square
const IN_THE_DARK := 1.6                    # all of it, without a torch
const QUIET := 3                            # squares between two whispers
const EXTRA := 0.3                          # each square of floor 2, until it has happened
const LONGEST := 74                         # letters in a whisper

# What is said about it, once each.
const HEARD := {
	"name": ["Did one of you just say my name?", "(None of us said anything.)"],
	"words": ["I said that. By the fire, to you. ...That was my voice.", "(But it came from the wall.)"],
}


static func chance(table: Array, company, cell: int) -> float:
	return float(table[L.storey(cell)]) * (IN_THE_DARK if int(L.run(company).torch) <= 0 else 1.0)


# {who, kind, text}, or {} when there is nobody to talk about.
static func whisper(company, cell: int, dice: RandomNumberGenerator) -> Dictionary:
	var them: Array = company.party.living().filter(func(c): return not c.is_leader)
	if them.is_empty():
		return {}
	var c = them[dice.randi() % them.size()]
	if L.storey(cell) >= 2:
		var said := spoken(company, c)
		if not said.is_empty():
			return {"who": c.id, "kind": "words", "text": said[dice.randi() % said.size()]}
	return {"who": c.id, "kind": "name", "text": "%s... %s..." % [c.name, c.name]}


# Everything this person has really said by the fire, in pieces short enough to whisper.
static func spoken(company, c) -> Array:
	var talks: Array = Camp.TALKS.get(c.id, []).slice(0, int(company.flags.get("told", {}).get(c.id, 0)))
	if c.id in company.flags.get(Greetings.TOLD, []):
		talks = talks + [Greetings.CAMP[c.id][1]]
	var out: Array = []
	for t in talks:
		for page in t.say:
			for s in page.replace("{name}", company.party.leader().name).replace("! ", "!|").replace("? ", "?|").replace(". ", ".|").split("|"):
				if s.length() >= 12 and s.length() <= LONGEST and s.count("\"") % 2 == 0:
					out.append(s)
	return out


# Does somebody else walk with us here? Then: their picture. It is one of our dead, or it is the leader again.
static func extra(company, cell: int, dice: RandomNumberGenerator) -> String:
	var l: Dictionary = L.run(company)
	if L.storey(cell) < 2 or not L.waiting(company, cell).is_empty() or L.letter(cell) in ["u", "g", "x", "c"] or company.party.living().size() < 2:
		return ""
	if not l.has("extra"):
		if dice.randf() >= EXTRA:
			return ""
		l["extra"] = cell
	if int(l.extra) != cell or l.get("extra_gone", false):
		return ""
	l["extra_gone"] = true
	var dead: Array = company.party.the_dead()
	return (dead[0] if not dead.is_empty() else company.party.leader()).look()
