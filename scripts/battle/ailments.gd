extends RefCounted
# What can be wrong (or well) with somebody in a fight: its little picture over the head, its name, what it
# does in plain words, and what cures it. The rules themselves are in rules.gd.
#
#   key    the field in a unit that says it is there           icon   in assets/sprites/ui/icons (the small one)
#   mark   down (red arrow), up (gold arrow), cross (struck out)            good   it helps
#   is     "Edda is ..."                                       cure   what to do about it, for our own people

const Skills = preload("res://scripts/data/skills.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")

const LIST := {
	"stun":    {"key": "stun", "icon": "stun", "name": "Stunned", "is": "stunned", "cure": "Salts wake them."},
	"poison":  {"key": "poison_t", "icon": "poison", "name": "Poisoned", "is": "poisoned", "cure": "An antidote ends it."},
	"cut":     {"key": "cut_t", "icon": "blood", "name": "Bleeding", "is": "bleeding", "cure": "A bandage or medicine stops it."},
	"burn":    {"key": "burn_t", "icon": "fire", "name": "Burning", "is": "on fire", "cure": "Water, medicine or defending puts it out."},
	"mute":    {"key": "mute_t", "icon": "book", "mark": "cross", "name": "Silenced", "is": "silenced", "cure": "Salts end it."},
	"weak":    {"key": "weak_t", "icon": "sword", "mark": "down", "name": "Weak", "is": "weak", "cure": "Herbs end it."},
	"dream":   {"key": "dream_t", "icon": "moon", "mark": "down", "name": "Bad dream", "is": "caught in a bad dream", "cure": "Herbs end it."},
	"bare":    {"key": "bare_t", "icon": "shield", "mark": "cross", "name": "Armour broken", "is": "", "cure": ""},
	"edge":    {"key": "edge_t", "icon": "sword", "mark": "up", "good": true, "name": "Stronger", "is": "stronger", "cure": ""},
	"ward":    {"key": "ward_t", "icon": "shield", "mark": "up", "good": true, "name": "Hardened", "is": "hardened", "cure": ""},
}
# The six in the lesson, and what each one means there in a few words.
const SHOWN := {"poison": "Poison", "cut": "Bleeding", "burn": "Fire", "stun": "Stunned", "weak": "Weak", "mute": "Silenced"}
const SIZE := 16.0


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


# The little picture on its dark plate: red edge = bad, gold edge = good.
static func draw(on: CanvasItem, id: String, at: Vector2) -> void:
	var a: Dictionary = LIST[id]
	var r := Rect2(at.round(), Vector2(SIZE, SIZE))
	on.draw_rect(r.grow(2), Color(0.03, 0.025, 0.025, 0.9))
	on.draw_rect(r.grow(1), UI.GOLD.darkened(0.25) if a.get("good", false) else Color(0.62, 0.2, 0.16))
	on.draw_rect(r, Color(0.11, 0.09, 0.085))
	on.draw_texture(UI.icon(a.icon, true), r.position, Color.WHITE)
	var p := r.position + Vector2(9, 8)
	match a.get("mark", ""):
		"down":
			on.draw_colored_polygon(PackedVector2Array([p, p + Vector2(7, 0), p + Vector2(3.5, 7)]), Color(0.95, 0.3, 0.22))
		"up":
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, 7), p + Vector2(7, 7), p + Vector2(3.5, 0)]), UI.GOLD.lightened(0.2))
		"cross":
			on.draw_line(r.position + Vector2(14, 2), r.position + Vector2(2, 14), Color(0.05, 0.03, 0.03), 4.0)
			on.draw_line(r.position + Vector2(14, 2), r.position + Vector2(2, 14), Color(0.95, 0.3, 0.22), 2.0)
