extends RefCounted
# What can be wrong (or well) with somebody in a fight: its small sign on the health bar, its name, what it
# does in plain words, and what cures it. The rules themselves are in rules.gd.
#
#   key    the field in a unit that says it is there           good   it helps
#   is     "Edda is ..."                                       cure   what to do about it, for our own people

const Skills = preload("res://scripts/data/skills.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")

const LIST := {
	"stun":    {"key": "stun", "name": "Stunned", "is": "stunned", "cure": "Salts wake them."},
	"poison":  {"key": "poison_t", "name": "Poisoned", "is": "poisoned", "cure": "An antidote ends it."},
	"cut":     {"key": "cut_t", "name": "Bleeding", "is": "bleeding", "cure": "A bandage or medicine stops it."},
	"burn":    {"key": "burn_t", "name": "Burning", "is": "on fire", "cure": "Water, medicine or defending puts it out."},
	"mute":    {"key": "mute_t", "name": "Silenced", "is": "silenced", "cure": "Salts end it."},
	"weak":    {"key": "weak_t", "name": "Weak", "is": "weak", "cure": "Herbs end it."},
	"dream":   {"key": "dream_t", "name": "Bad dream", "is": "caught in a bad dream", "cure": "Herbs end it."},
	"bare":    {"key": "bare_t", "name": "Armour broken", "is": "", "cure": ""},
	"edge":    {"key": "edge_t", "good": true, "name": "Stronger", "is": "stronger", "cure": ""},
	"ward":    {"key": "ward_t", "good": true, "name": "Hardened", "is": "hardened", "cure": ""},
}
# The six in the lesson, and what each one means there in a few words.
const SHOWN := {"poison": "Poison", "cut": "Bleeding", "burn": "Fire", "stun": "Stunned", "weak": "Weak", "mute": "Silenced"}
const SIZE := 7.0


# What somebody has, the worst first.
static func of(u: Dictionary) -> Array:
	return LIST.keys().filter(func(id): return u[LIST[id].key] if id == "stun" else u[LIST[id].key] > 0)


static func bad(u: Dictionary) -> Array:
	return of(u).filter(func(id): return not LIST[id].get("good", false))


static func named(u: Dictionary, id: String) -> String:
	return "Brittle" if id == "weak" and u.brittle else LIST[id].name


# "Bertram is poisoned and loses 3 health every turn." cures = say what helps, too.
static func tell(u: Dictionary, id: String, cures: bool) -> String:
	var a: Dictionary = LIST[id]
	var turns := func(n: int) -> String: return "next turn" if n == 1 else "every turn, for %d turns" % n
	var what := ""
	match id:
		"stun":
			what = "will lose the next turn"
		"poison":
			what = "loses %d health %s" % [u.poison, turns.call(u.poison_t) if u.foe else "every turn, and more each time"]
		"cut":
			what = "loses %d health %s" % [u.cut, turns.call(u.cut_t)]
		"burn":
			what = "loses %d health %s" % [u.burn, turns.call(u.burn_t)]
		"mute":
			what = "cannot use skills"
		"weak":
			what = "does %d%% less damage" % roundi((1.0 - Rules.WEAK) * 100.0)
		"dream":
			what = "gets more stress every turn"
		"bare":
			what = "takes %d more damage from every blow" % u.bare
		"edge":
			what = "does %d%% more damage" % roundi((Rules.EDGE - 1.0) * 100.0)
		"ward":
			what = "takes %d less damage from every blow" % u.ward
	var line := "%s %s and %s." % ["This enemy" if u.foe else u.name, "has broken armour" if id == "bare" else "is " + ("brittle" if id == "weak" and u.brittle else a.is), what]
	return line + (" " + a.cure if cures and not u.foe and a.cure != "" else "")


# The little sign: 7 x 7, in the same pixels as the health bar it stands on. # = its colour, + = light, x = struck out,
# k = a crack, h = the hilt.
const SIGNS := {
	"stun":   ["...#...", "...#...", "#######", ".#####.", "..###..", ".##.##.", ".#...#."],
	"poison": [".#####.", "#######", "#..#..#", "#######", ".##.##.", ".#####.", ".#.#.#."],
	"cut":    ["...#...", "...#...", "..###..", ".#####.", ".#+###.", ".#####.", "..###.."],
	"burn":   ["...#...", "..##...", "..###.#", ".#####.", ".##++#.", ".#+++#.", "..+++.."],
	"mute":   [".#####.", "#####x#", "####x##", "###x###", "##x####", ".x####.", "##....."],
	"weak":   [".....++", "....+#+", "....#+.", "h.+....", ".h#+...", ".hh....", "h..h..."],
	"dream":  ["..###..", ".##....", "##.....", "##.....", "##....#", ".##..##", "..###.."],
	"bare":   ["###k+++", "###k+##", "##kk+##", "###kk##", ".##k##.", "..#k#..", "...#..."],
	"edge":   [".....##", "....##.", "#..##..", ".###...", "..#....", ".#.#...", "#......"],
	"ward":   ["#######", "#+++++#", "#+###+#", ".#####.", ".#####.", "..###..", "...#..."],
}
const COLOURS := {"stun": Color("d8b04a"), "poison": Color("7fa84a"), "cut": Color("b8392c"), "burn": Color("d9702c"), "mute": Color("a89c8c"),
	"weak": Color("a3a5a3"), "dream": Color("8f7bb0"), "bare": Color("8d9091"), "edge": Color("d8b04a"), "ward": Color("d8b04a")}
const INK := Color(0.09, 0.06, 0.06)
const STEP := 8.0                   # from one sign to the next


static func _full(id: String, x: int, y: int) -> bool:
	return x >= 0 and x < 7 and y >= 0 and y < 7 and SIGNS[id][y][x] != "."


# big = for the lesson, where one looks at them for the first time.
static func draw(on: CanvasItem, id: String, at: Vector2, big := 1.0) -> void:
	at = at.round()
	for y in range(-1, 8):                  # a thin dark edge that follows its shape, and nothing behind it
		for x in range(-1, 8):
			if not _full(id, x, y) and (_full(id, x - 1, y) or _full(id, x + 1, y) or _full(id, x, y - 1) or _full(id, x, y + 1)):
				on.draw_rect(Rect2(at + Vector2(x, y) * big, Vector2(big, big)), INK)
	var col: Color = COLOURS[id]
	for y in 7:
		for x in 7:
			var c: String = SIGNS[id][y][x]
			if c != ".":
				on.draw_rect(Rect2(at + Vector2(x, y) * big, Vector2(big, big)), {"#": col, "+": col.lightened(0.4), "x": Color("b8392c"), "k": INK, "h": Color("a8743e")}[c])
