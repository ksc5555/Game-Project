extends CanvasLayer
# The guild's quest board: posters nailed to the wood, each with the demon's picture and the gold.
# One big board for every job, on the roads and in the Abyss; it scrolls when there are more than two rows. One tap shows a poster below, the
# button takes it (it gets a red seal) or puts it back. The game stands still meanwhile.
#
#   Arrows, or tap   choose a paper      wheel, or the gold arrows   more papers
#   Enter / tap again   take it          Esc   leave
# Wood and papers: Race Sprites/_tier1_tools/quest_board.py.
# Two kinds, both called jobs: City.CONTRACTS (a place on the war map, one at a time) and scripts/data/bounties.gd
# (so many demons). Bounties.SLOTS of them together.

signal closed

const UI = preload("res://scripts/ui/ui_theme.gd")
const City = preload("res://scripts/data/city.gd")
const M = preload("res://scripts/data/missions.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Bounties = preload("res://scripts/data/bounties.gd")
const Laby = preload("res://scripts/data/labyrinth.gd")
const Sound = preload("res://scripts/core/sound.gd")
const VIEW := Vector2(640, 360)
const COLS := 5
const CARD := Vector2(108, 112)
const ROWS := 2                     # rows of papers seen at once
const UP := Rect2(606, 34, 30, 40)
const DOWN := Rect2(606, 252, 30, 40)
const WOOD := Rect2(0, 30, 640, 266)
const INK := Color("2a1a19")
const RED := Color("8a1a12")
const BOARD := preload("res://assets/sprites/ui/board/board.png")
const NAIL := preload("res://assets/sprites/ui/board/nail.png")
const SEAL := preload("res://assets/sprites/ui/board/seal.png")
const PAPERS := [preload("res://assets/sprites/ui/board/paper_0.png"), preload("res://assets/sprites/ui/board/paper_1.png"), preload("res://assets/sprites/ui/board/paper_2.png"), preload("res://assets/sprites/ui/board/paper_3.png"), preload("res://assets/sprites/ui/board/paper_4.png"), preload("res://assets/sprites/ui/board/paper_5.png")]
const EDGES := [preload("res://assets/sprites/ui/board/edge_0.png"), preload("res://assets/sprites/ui/board/edge_1.png"), preload("res://assets/sprites/ui/board/edge_2.png"), preload("res://assets/sprites/ui/board/edge_3.png"), preload("res://assets/sprites/ui/board/edge_4.png"), preload("res://assets/sprites/ui/board/edge_5.png")]
const LEAVE := Rect2(562, 8, 70, 18)
const INFO := Rect2(8, 304, 624, 48)
const DO := Rect2(500, 316, 120, 24)
const DONE := Color(0.62, 0.72, 0.45)

var company
var papers: Array = []              # {id, job, name, face, gold, xp, state (open | taken | done | shut), got, need, rect}
var top := 0                        # the first row we see
var pick := 0
var sheet: Node2D


func open(co) -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	company = co
	UI.veil(self, Color(0.02, 0.015, 0.015, 0.95))
	sheet = Node2D.new()
	add_child(sheet)
	sheet.position = UI.centred(self, VIEW)
	sheet.draw.connect(_paint)
	_ink_on = UI.ink_layer(sheet, _words)
	fill()
	get_tree().paused = true


func close() -> void:
	company.save()
	get_tree().paused = false
	closed.emit()
	queue_free()


############################################ Papers ##########################################

func fill() -> void:
	papers = []
	var f: Dictionary = company.flags
	var jobs: Array = City.CONTRACTS.keys().filter(func(k): return not k in f.get("contracts_done", []))
	var on: String = f.get("contract", "")
	var full: bool = Bounties.room(company) <= 0
	papers = jobs.map(func(k):
		var c: Dictionary = City.CONTRACTS[k]
		var mine: bool = k == on
		return {"id": k, "job": true, "name": c.name, "face": M.NODES[k].foes[0], "gold": c.gold, "xp": c.xp, "got": 0, "need": 0,
			"state": ("done" if f.get("contract_won", false) else "taken") if mine else ("shut" if on != "" or full else "open")})
	var ids: Array = Bounties.LIST.keys().filter(func(id): return id in Bounties.open_(company) or _mine(id) != null)
	papers += ids.filter(func(id): return not _deep(id)).map(_paper)
	if Laby.ready(company):              # nobody is let down there before
		papers += ids.filter(_deep).map(_paper)
	_hang()
	choose(pick)
	sheet.queue_redraw()


func _deep(id: String) -> bool:
	return Bounties.LIST[id].name.begins_with("Abyss")


func _mine(id: String):
	for b in Bounties.taken(company):
		if b.id == id:
			return b
	return null


func _paper(id: String) -> Dictionary:
	var d: Dictionary = Bounties.LIST[id]
	var b = _mine(id)
	var got := 0
	var need := 0
	for k in d.kill:
		need += int(d.kill[k])
		got += int(b.got.get(k, 0)) if b != null else 0
	return {"id": id, "job": false, "name": UI.cap(d.name.trim_prefix("Abyss: ").trim_prefix("kill ").trim_prefix("Kill ")), "face": d.kill.keys()[0], "gold": d.gold, "xp": Bounties.xp(company, id), "got": got, "need": need,
		"state": ("done" if Bounties.done(b) else "taken") if b != null else ("shut" if Bounties.room(company) <= 0 else "open")}


func _rows() -> int:
	return ceili(papers.size() / float(COLS))


# Hangs the papers in rows of five, in the middle of the wood, from row `top` on.
func _hang() -> void:
	top = clampi(top, 0, maxi(0, _rows() - ROWS))
	var seen := mini(ROWS, _rows())
	for i in papers.size():
		var wide := mini(COLS, papers.size() - i / COLS * COLS)
		var at := WOOD.get_center() + Vector2((i % COLS - (wide - 1) / 2.0) * (CARD.x + 4.0), (i / COLS - top - (seen - 1) / 2.0) * (CARD.y + 4.0)) - CARD / 2.0
		papers[i]["rect"] = Rect2((at + Vector2(0, [0, 2, -2, 2, 0, -2, 0][(i * 3 + _rows()) % 7])).round(), CARD)      # nobody hangs them quite straight


func _seen(i: int) -> bool:
	return i / COLS >= top and i / COLS < top + ROWS


func shown() -> Array:
	return range(papers.size()).filter(_seen).map(func(i): return papers[i])


# One row further, by wheel or finger. The chosen paper stays among those we see.
func scroll(way: int) -> void:
	var to := clampi(top + way, 0, maxi(0, _rows() - ROWS))
	if to != top:
		choose(pick + COLS * way)
		top = to
		_hang()
		sheet.queue_redraw()


# What the button does with the chosen paper.
func deed() -> String:
	if papers.is_empty():
		return ""
	var p: Dictionary = papers[pick]
	match p.state:
		"open": return "Take it"
		"taken": return "" if p.job else "Put back"
		"done": return ""
	return ""


func act() -> void:
	var what := deed()
	if what == "":
		return
	var p: Dictionary = papers[pick]
	if p.job:
		company.flags["contract"] = p.id
		company.flags["contract_won"] = false
	elif what == "Take it":
		Bounties.take(company, p.id)
	else:
		Bounties.give_back(company, p.id)
	Sound.play("equip")
	company.save()
	fill()


func choose(i: int) -> void:
	if not papers.is_empty():
		pick = clampi(i, 0, papers.size() - 1)
		top = clampi(top, pick / COLS - ROWS + 1, pick / COLS)
		_hang()
		sheet.queue_redraw()


# The nearest paper in that direction.
func _step(dir: Vector2) -> void:
	var best := -1
	var far := 1e9
	for i in papers.size():
		var d: Vector2 = papers[i].rect.position - papers[pick].rect.position
		var along := d.dot(dir)
		if i == pick or along <= 20.0:
			continue
		var cost := along + 3.0 * absf(d.dot(dir.orthogonal()))
		if cost < far:
			far = cost
			best = i
	if best >= 0:
		choose(best)
	elif dir.x != 0.0:                     # past the edge: the row below or above
		choose(posmod(pick + int(dir.x), papers.size()))


########################################### Painting #########################################

var _words: Array = []               # what is written on the papers now
var _ink_on: Node2D

func _paint() -> void:
	_words.clear()
	_ink_on.queue_redraw()
	sheet.draw_string(UI.hand(), Vector2(10, 21), "Jobs", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.GOLD)
	_button(LEAVE, "Leave")
	var have: int = Bounties.SLOTS - Bounties.room(company)
	sheet.draw_string(UI.hand(), Vector2(0, 20), "Taken: %d of %d" % [have, Bounties.SLOTS], HORIZONTAL_ALIGNMENT_RIGHT, 548, 13, UI.GOLD if have >= Bounties.SLOTS else UI.PARCHMENT)
	_twice(BOARD, WOOD.position)
	for i in papers.size():
		if _seen(i) and i != pick:
			_card(papers[i], i)
	if not papers.is_empty():              # the chosen one on top
		_card(papers[pick], pick)
	for a in [[UP, top > 0, 1.0], [DOWN, top < _rows() - ROWS, -1.0]]:      # there are more
		if a[1]:
			var c: Vector2 = a[0].get_center()
			sheet.draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 6 * a[2]), c + Vector2(9, 6 * a[2]), c + Vector2(0, -7 * a[2])]), UI.GOLD)
	UI.draw_panel(sheet, INFO)
	if papers.is_empty():
		UI.draw_text(sheet, "No papers today.", INFO.position + Vector2(12, 28), 10, UI.PARCHMENT)
		return
	var p: Dictionary = papers[pick]
	var where: String = "%s, demons level %d" % [M.NODES[p.id].name, M.level(p.id)] if p.job else ("In the Abyss" if _deep(p.id) else "On the roads and in battles")
	_note(p.name if p.job else UI.cap(Bounties.LIST[p.id].name.trim_prefix("Abyss: ")), 17, 12, UI.GOLD)
	_note("%d gold%s" % [p.gold, "   %d XP" % p.xp if p.xp > 0 else ""], 17, 11, UI.GOLD, 2)
	_note(City.CONTRACTS[p.id].about if p.job else Bounties.LIST[p.id].about, 32, 10, UI.PARCHMENT)
	_note(where, 45, 9, UI.DIM.lightened(0.15))
	var why: String = {"done": "Hale pays for this", "shut": "We have four jobs" if Bounties.room(company) <= 0 else "Finish the other first", "taken": "Taken" if p.job else ""}.get(p.state, "")
	if deed() != "":
		_button(DO, deed(), deed() == "Take it")
	else:
		sheet.draw_string(UI.hand(), DO.position + Vector2(-20, 16), why, HORIZONTAL_ALIGNMENT_RIGHT, DO.size.x + 28, 13, DONE if p.state != "shut" else UI.DIM)


# The board's art is painted at half size, like the demons' pictures: one size of pixel for all of it.
func _twice(pic: Texture2D, at: Vector2, col := Color.WHITE) -> void:
	sheet.draw_texture_rect(pic, Rect2(at, pic.get_size() * 2.0), false, col)


var _sketches := {}
func _sketch(file: String) -> Texture2D:
	if not _sketches.has(file):
		_sketches[file] = load("res://assets/sprites/ui/board/foe_%s.png" % file)
	return _sketches[file]


# Ink on paper: no dark edge round the letters.
func _ink(text: String, at: Vector2, size: int, col: Color, w: float) -> void:
	_words.append([text, at.round(), size + 3, col.lightened(0.12), w, HORIZONTAL_ALIGNMENT_CENTER])


# A line under the board, in the same hand as the papers.
func _note(text: String, y: float, size: int, col: Color, align := 0) -> void:
	sheet.draw_string(UI.hand(), INFO.position + Vector2(12, y), text, align as HorizontalAlignment, 468, size + 3, col)


func _button(r: Rect2, text: String, on := false) -> void:
	UI.draw_button(sheet, r, "", on)
	sheet.draw_string(UI.hand(), r.position + Vector2(0, r.size.y / 2.0 + 4.0).round(), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, UI.GOLD if on else UI.PARCHMENT)


func _card(p: Dictionary, i: int) -> void:
	var on := i == pick
	var mine: bool = p.state in ["taken", "done"]
	var dim := Color.WHITE if on else Color(0.9, 0.88, 0.87)
	if p.state == "shut":
		dim = Color(0.62, 0.58, 0.57)
	var at: Vector2 = p.rect.position
	_twice(PAPERS[i % 6], at, dim)
	if on:
		_twice(EDGES[i % 6], at - Vector2(4, 4))
	_twice(NAIL, at + Vector2(50, 1), dim)
	_ink("Help" if p.job else "Wanted", at + Vector2(4, 16), 9, INK, CARD.x - 8)
	_twice(_sketch(Skills.FOES[p.face].file), at + Vector2(22, 20), dim)
	var lines: Array = UI.wrap(City.CONTRACTS[p.id].short if p.job else p.name.replace(" and an ", ", 1 ").replace(" and ", ", ").replace("An ", "1 ").replace("A ", "1 "), 10, CARD.x - 4.0, true)
	for k in mini(2, lines.size()):
		_ink(lines[k], at + Vector2(4, (82 if lines.size() > 1 else 90) + k * 10), 7, INK, CARD.x - 8)
	if mine:
		_twice(SEAL, at + Vector2(CARD.x - 25, 50))
	_ink("Done" if p.state == "done" else ("Taken" if p.job and mine else ("%d of %d" % [p.got, p.need] if mine else "%d gold" % p.gold)), at + Vector2(4, 104), 9, RED, CARD.x - 8)


############################################ Input ###########################################

func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		scroll(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = event.position - sheet.position
		if LEAVE.has_point(at):
			close()
		elif DO.has_point(at):
			act()
		elif UP.has_point(at) or DOWN.has_point(at):
			scroll(-1 if UP.has_point(at) else 1)
		else:
			for i in papers.size():
				if _seen(i) and papers[i].rect.has_point(at):
					if i == pick and deed() == "Take it":
						act()
					else:
						choose(i)
					break
	elif event is InputEventKey and event.pressed:
		var k: int = event.physical_keycode
		if k in [KEY_LEFT, KEY_A]:
			_step(Vector2.LEFT)
		elif k in [KEY_RIGHT, KEY_D]:
			_step(Vector2.RIGHT)
		elif k in [KEY_UP, KEY_W]:
			_step(Vector2.UP)
		elif k in [KEY_DOWN, KEY_S]:
			_step(Vector2.DOWN)
		elif event.echo:
			pass
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			act()
		elif k in [KEY_ESCAPE, KEY_BACKSPACE]:
			close()
	else:
		return
	get_viewport().set_input_as_handled()
