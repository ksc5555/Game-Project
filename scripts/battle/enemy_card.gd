extends RefCounted
# What we know about a demon, on a card: a tap on it, or on its face in the row of turns, opens it (battle.gd).
# V shows them one after the other. Health, numbers, what it is made of, its moves, and what is upon it now.

const UI = preload("res://scripts/ui/ui_theme.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Ailments = preload("res://scripts/battle/ailments.gd")

const W := 300.0
const TOP := 40.0
const BLOWS := {"cut": ["blades"], "pierce": ["arrows", "spears"], "blunt": ["hammers", "fists"], "stone": ["stones"], "fire": ["fire"], "magic": ["magic"]}
const RED := Color(0.86, 0.36, 0.28)


# Sentences for the foot of the card: [colour, words].
static func lines(u: Dictionary, made_of: String) -> Array:
	var out: Array = []
	var b: Dictionary = Skills.BODY[made_of]
	for t in [["Weak to ", UI.GOLD, func(x): return x > 1.0], ["Resists ", UI.DIM, func(x): return x < 1.0]]:
		var by: Array = []
		for d in BLOWS:
			if t[2].call(float(b.get(d, 1.0))):
				by += BLOWS[d]
		if not by.is_empty():
			out.append([t[1], t[0] + (by[0] if by.size() == 1 else ", ".join(by.slice(0, -1)) + " and " + by[-1]) + "."])
	var moves: Array = Skills.FOES[u.id].get("moves", {}).keys().filter(func(m): return Skills.FOE_MOVES.has(m)).map(func(m): return Skills.FOE_MOVES[m].name)
	if not moves.is_empty():
		out.append([UI.PARCHMENT, "Special moves: " + ", ".join(moves) + "."])
	if Skills.FOES[u.id].has("iron"):
		out.append([RED, "Iron skin: while other demons stand beside him, he takes only half the damage."])
	if u.raised:
		out.append([RED, "Its next attack is a heavy one. Defend, or stun it."])
	for id in Ailments.of(u):
		out.append([UI.PARCHMENT, Ailments.tell(u, id, false)])
	return out


static func draw(on: CanvasItem, u: Dictionary, file: String, made_of: String, why_not := "") -> void:
	var rows: Array = []
	for l in ([[UI.GOLD, why_not]] if why_not != "" else []) + lines(u, made_of):
		for t in UI.wrap(l[1], 9, W - 24.0):
			rows.append([l[0], t])
	var r := Rect2(320 - W / 2.0, TOP, W, 88 + rows.size() * 12)
	UI.draw_panel(on, r, RED.darkened(0.35), Color(0.09, 0.07, 0.06, 0.97))
	var p := r.position
	UI.draw_panel(on, Rect2(p + Vector2(10, 10), Vector2(36, 36)), Color(0.36, 0.13, 0.11), Color(0.2, 0.1, 0.09))
	var face := UI.portrait(file)
	if face != null:
		on.draw_texture(face, p + Vector2(12, 12))
	UI.draw_text(on, UI.cap(u.name), p + Vector2(54, 20), 12, UI.GOLD)
	UI.draw_text(on, "%s, %s row" % [UI.cap(Skills.BODY[made_of].name), u.row], p + Vector2(0, 20), 8, UI.DIM, W - 12, 2)
	var endless: bool = Skills.FOES[u.id].get("fixed", false)      # nobody can beat this one
	UI.draw_text(on, "Health", p + Vector2(54, 34), 9, UI.DIM)
	UI.draw_text(on, "?" if endless else "%d / %d" % [u.hp, u.max_hp], p + Vector2(0, 34), 9, UI.PARCHMENT, W - 12, 2)
	UI.draw_bar(on, p + Vector2(54, 39), Vector2(W - 66, 5), float(u.hp) / u.max_hp, UI.HP_COL)
	var stats := [["Attack", u.atk], ["Defence", u.def], ["Accuracy", u.acc], ["Dodge", u.eva], ["Speed", u.spd]]
	var w := (W - 20.0) / stats.size()
	for i in stats.size():
		UI.draw_text(on, stats[i][0], p + Vector2(10 + i * w, 60), 8, UI.DIM, w, 1)
		UI.draw_text(on, "%d" % roundi(stats[i][1]), p + Vector2(10 + i * w, 74), 11, UI.PARCHMENT, w, 1)
	for i in rows.size():
		UI.draw_text(on, rows[i][1], p + Vector2(12, 92 + i * 12), 9, rows[i][0])
