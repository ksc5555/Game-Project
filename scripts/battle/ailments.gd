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
	"hunted":  {"key": "hunted_t", "name": "Marked", "is": "marked with blood", "cure": "Water washes it off."},
	"bare":    {"key": "bare_t", "name": "Armour broken", "is": "", "cure": ""},
	"lit":     {"key": "shown_t", "name": "Lit up", "is": "lit up", "cure": ""},
	"edge":    {"key": "edge_t", "good": true, "name": "Stronger", "is": "stronger", "cure": ""},
	"again":   {"key": "again", "good": true, "name": "Goes again", "is": "led by the flock", "cure": ""},
	"ward":    {"key": "ward_t", "good": true, "name": "Hardened", "is": "hardened", "cure": ""},
}


# What rises off somebody who has just got one: after the lessons it is the sign and no word.
const RISES := {"stunned": "stun", "poisoned": "poison", "bleeding": "cut", "burning": "burn", "silenced": "mute", "weakened": "weak",
	"brittle": "weak", "bad dream": "dream", "marked": "hunted", "armour broken": "bare", "armour cracked": "bare", "lit up": "lit", "strengthened": "edge", "fiercer": "edge", "hardened": "ward", "goes again": "again"}


# What somebody has, the worst first.
static func of(u: Dictionary) -> Array:
	return LIST.keys().filter(func(id): return u[LIST[id].key] if id == "stun" else u[LIST[id].key] > 0)


static func bad(u: Dictionary) -> Array:
	return of(u).filter(func(id): return not LIST[id].get("good", false))


static func named(u: Dictionary, id: String) -> String:
	return "Brittle" if id == "weak" and u.brittle else LIST[id].name


# "Bertram is poisoned and loses 3 health every turn." cures = say what helps, too.
# everyone = the whole party has it.
static func tell(u: Dictionary, id: String, cures: bool, everyone := false) -> String:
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
		"hunted":
			what = "draws most of the enemies' attacks"
		"bare":
			what = "takes %d more damage from every blow" % u.bare
		"lit":
			what = "cannot dodge, and takes %d%% more damage" % roundi((Rules.SHOWN - 1.0) * 100.0)
		"edge":
			what = "does %d%% more damage" % roundi((Rules.EDGE - 1.0) * 100.0)
		"again":
			what = "gets one more turn right away"
		"ward":
			what = "takes %d less damage from every blow" % u.ward
	var line := "%s %s and %s." % ["This enemy" if u.foe else ("Your whole party" if everyone else u.name), "has broken armour" if id == "bare" else "is " + ("brittle" if id == "weak" and u.brittle else a.is), what]
	return line + (" " + a.cure if cures and not u.foe and a.cure != "" else "")


# The painted sign (assets/sprites/ui/icons, ail_*, made by Race Sprites/_tier1_tools/ailment_icons.py).
const STEP := 9.0                   # from one sign to the next


# big = for the lesson, where one looks at them for the first time.
static func draw(on: CanvasItem, id: String, at: Vector2, big := false) -> void:
	on.draw_texture_rect(UI.icon("ail_" + id, not big), Rect2(at.round(), Vector2.ONE * (14.0 if big else 8.0)), false)
