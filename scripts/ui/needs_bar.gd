extends Node2D
# The strip at the top left: hunger, thirst, tiredness and the worst stress in the party, each
# an icon, its stage in words and a bar that empties. The mark on a bar is where the next stage
# begins. On the road and in the city the supplies and the purse stand at the right.
# A change of stage is said once, in a line below. Tapping the strip opens the pack,
# tapping the book beside it the quest page, tapping the cog the settings, tapping the map the map of the city.

const Sound = preload("res://scripts/core/sound.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const CELL := 66.0
const ICONS := {"hunger": "meat", "thirst": "water", "tiredness": "moon"}
# What it does to everyone, in a word or two under the bar, by stage (the whole of it: party_state.effects, in the pack).
const HURTS := {"hunger": ["", "less damage", "far less damage"], "thirst": ["", "slow recovery", "hits less often"], "tiredness": ["", "slow, hits less", "may lose a turn"], "stress": ["", "hits less", "may panic or run"]}
const HURTS_SIZE := 6               # smaller than the stage above it, and none runs into the next cell
const COLS := [Color(0.4, 0.47, 0.27), Color(0.76, 0.56, 0.25), Color(0.74, 0.22, 0.16)]
const SUPPLY_ICONS := {"rations": "bread", "water": "water", "medicine": "medicine", "camp_kits": "tent", "torches": "torch"}

var party
var gold := -1                      # below 0: no supplies or purse shown (battles)
var has_map := false                # in the capital: a small map beside the cog
var stress := -1.0                  # battles pass their own; below 0 = ask the party
var _t := 0.0
var _said: Array = []
var _said_t := 0.0
var _drawn := 0
var _purse := -1                     # what was in it a moment ago
var _worst := false                 # some need is at its last stage: it pulses


func say(lines: Array) -> void:
	if not lines.is_empty():
		_said = lines
		_said_t = 5.0


func _process(dt: float) -> void:
	_t += dt
	_said_t = maxf(0.0, _said_t - dt)
	if party == null:
		return
	Sound.mood(stress if stress >= 0.0 else party.stress())
	if gold != _purse:
		if _purse >= 0 and gold >= 0:
			Sound.play("coins")
		_purse = gold
	# Draw again only when a number changed, or something moves (a pulse, a fading line).
	var now := [_points(), party.needs, party.supplies, gold, party.members.size(), snappedf(stress if stress >= 0.0 else party.stress(), 0.01)].hash()
	if now != _drawn or _said_t > 0.0 or _worst:
		_drawn = now
		queue_redraw()


func _exit_tree() -> void:
	Sound.mood(0.0)


func rect() -> Rect2:
	return Rect2(4, 4, CELL * 4 + 4, 22)


# The book beside the needs: a tap opens the quest page. Not in battles.
func book() -> Rect2:
	return Rect2(CELL * 4 + 12, 2, 26, 26) if gold >= 0 else Rect2()


# The cog: a tap opens the settings, in battles too (there it stands where the book would be).
func cog() -> Rect2:
	return Rect2(CELL * 4 + (38 if gold >= 0 else 12), 2, 26, 26)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and is_visible_in_tree() and cog().has_point(event.position - global_position):
		get_viewport().set_input_as_handled()
		get_tree().call_group("settings", "toggle")


# The map: a tap opens the map of the city (city_scene.gd).
func map() -> Rect2:
	return Rect2(cog().end.x - 2.0, 2, 24, 26) if has_map else Rect2()


# Two heads: a tap opens the page of who stands where. Not for somebody alone, and not in battles.
func order() -> Rect2:
	return Rect2(cog().end.x + (22 if has_map else 0), 2, 22, 26) if gold >= 0 and party.members.size() > 1 else Rect2()


# Somebody has points to spend: a tap on the words opens the level-up screen.
func rise() -> Rect2:
	return Rect2(CELL * 4 + (110 if has_map else 88), 6, 74, 17) if gold >= 0 and _points() > 0 else Rect2()


func _points() -> int:
	return party.living().reduce(func(n, c): return n + c.points, 0)


func _draw() -> void:
	if party == null:
		return
	if gold >= 0 or stress < 0.0:       # a battle shades its own top
		UI.shade(self, Rect2(-40, 0, 720, 38), 0.75, 0.0)
	_worst = false
	var i := 0
	for n in Cfg.NEED_ORDER:
		var at: Array = Cfg.NEEDS[n].at
		_cell(i, ICONS[n], party.stage_name(n), 1.0 - float(party.needs[n]) / float(at[1]), 1.0 - float(at[0]) / float(at[1]), party.stage(n), HURTS[n][party.stage(n)])
		i += 1
	var s: float = party.stress() if stress < 0.0 else stress
	var k: int = party.stress_stage(s)
	_cell(i, "dread", Cfg.STRESS_STAGES[k], 1.0 - s, 1.0 - Cfg.STRESS_AT[1], k, HURTS.stress[k])
	draw_texture(UI.icon("cog", true), cog().position + Vector2(5, 5))
	if has_map:
		draw_texture(UI.icon("map", true), map().position + Vector2(4, 5))
	if order().has_area():
		for h in [[Vector2(3, 7), UI.BRONZE], [Vector2(9, 10), UI.PARCHMENT]]:      # one behind the other
			var o: Vector2 = order().position + h[0]
			for q in [[2, -2, 4, 8], [1, -1, 6, 6], [0, 5, 8, 7], [-1, 7, 10, 5]]:      # the dark line round it
				draw_rect(Rect2(o + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color(0.05, 0.03, 0.03))
			for q in [[3, -1, 2, 6], [2, 0, 4, 4], [1, 6, 6, 5], [0, 8, 8, 3]]:         # head and shoulders
				draw_rect(Rect2(o + Vector2(q[0], q[1]), Vector2(q[2], q[3])), h[1])
	if gold >= 0:
		draw_texture(UI.icon("book", true), book().position + Vector2(5, 5))
		if _points() > 0:
			_worst = true                    # keeps it glowing
			var r := rise()                  # a button: an arrow that moves, the words, the points left
			var gold_now := UI.GOLD.lightened(0.15 + 0.15 * sin(_t * 4.0))
			draw_rect(r, Color(0.09, 0.06, 0.04, 0.9))
			draw_rect(r.grow(-0.5), gold_now, false, 1.0)
			UI.draw_arrow_up(self, r.position + Vector2(9, 5 + roundf(sin(_t * 4.0))), gold_now)
			UI.draw_text(self, "Level up", r.position + Vector2(18, 12), 9, gold_now)
			UI.draw_text(self, str(_points()), r.position + Vector2(0, 12), 9, UI.PARCHMENT, r.size.x - 5, 2)
		var x := 634.0
		for e in [["coin", gold]] + SUPPLY_ICONS.keys().map(func(q): return [SUPPLY_ICONS[q], int(party.supplies[q])]):
			var word := str(e[1])
			x -= UI.text_w(word, 9)
			UI.draw_text(self, word, Vector2(x, 19), 9, UI.PARCHMENT if e[1] > 0 else UI.BAD_COL)
			x -= 18.0
			draw_texture(UI.icon(e[0], true), Vector2(x, 7))
			x -= 5.0
	if _said_t > 0.0:
		for q in _said.size():
			UI.draw_text(self, _said[q], Vector2(8, 43 + q * 11), 9, Color(UI.GOLD, minf(1.0, _said_t)))


func _cell(i: int, icon: String, word: String, part: float, mark: float, stage: int, hurts: String) -> void:
	var p := Vector2(7 + CELL * i, 7)
	var c: Color = COLS[stage]
	_worst = _worst or stage == 2
	if stage == 2:                      # the worst stage beats like a pulse
		c = c.lightened(0.25 + 0.25 * sin(_t * 5.0))
	draw_texture(UI.icon(icon, true), p)
	UI.draw_text(self, word, p + Vector2(18, 8), 8, UI.PARCHMENT if stage == 0 else c.lightened(0.25))
	UI.draw_bar(self, p + Vector2(19, 11), Vector2(42, 3), maxf(part, 0.0), c)
	draw_rect(Rect2(p + Vector2(19 + roundf(42 * mark), 11), Vector2(1, 3)), Color(0.02, 0.015, 0.015))
	if hurts != "":
		UI.draw_text(self, hurts, p + Vector2(1, 23), HURTS_SIZE, c.lightened(0.35))
