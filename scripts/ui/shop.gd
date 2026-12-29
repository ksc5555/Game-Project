extends CanvasLayer
# A shop, seen from inside: the seller behind the counter, seen from close by, the goods on it (a red price: we need it), and what they say about the chosen one.
# The game stands still while it is open.
#
#   Arrows, or tap           choose        Enter / tap again   buy        Esc   leave
# Goods and prices: City.GOODS. What is needed and why: scripts/data/advice.gd.

signal closed

const UI = preload("res://scripts/ui/ui_theme.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const City = preload("res://scripts/data/city.gd")
const Advice = preload("res://scripts/data/advice.gd")
const Confirm = preload("res://scripts/ui/confirm.gd")
const Sound = preload("res://scripts/core/sound.gd")
const VIEW := Vector2(640, 360)
const Stall = preload("res://scripts/ui/stall.gd")
const BACKS := {"nell": preload("res://assets/sprites/ui/stall/shop_nell.png"), "hob": preload("res://assets/sprites/ui/stall/shop_hob.png"), "ottla": preload("res://assets/sprites/ui/stall/shop_ottla.png")}
const COUNTERS := {"nell": preload("res://assets/sprites/ui/stall/counter_nell.png"), "hob": preload("res://assets/sprites/ui/stall/counter_hob.png"), "ottla": preload("res://assets/sprites/ui/stall/counter_ottla.png")}
const BUY := Rect2(290, 328, 220, 22)
const CLOSE := 5.0                  # how large the seller is drawn
const HEAD := 52.0                  # where the top of their head is

var company
var seller := ""
var goods: Array = []               # [supply, how many, gold, words]
var pick := 0
var line := ""
var sheet: Node2D


func open(co, id: String) -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	company = co
	seller = id
	goods = City.GOODS[id]
	for i in goods.size():              # start on what is needed most
		if Advice.need(co, goods[i][0]) > Advice.need(co, goods[pick][0]):
			pick = i
	UI.veil(self, Color(0.02, 0.015, 0.015, 0.95))
	sheet = Node2D.new()
	add_child(sheet)
	UI.keep_centred(self, sheet, VIEW)
	sheet.draw.connect(_paint)
	get_tree().paused = true


func close() -> void:
	company.save()
	get_tree().paused = false
	closed.emit()
	queue_free()


func choose(i: int) -> void:
	pick = posmod(i, goods.size())
	line = ""
	sheet.queue_redraw()


func can_buy() -> bool:
	return company.gold >= City.price(company, goods[pick])


func ask() -> void:
	if not can_buy():
		buy()                           # only says that it is too dear
		return
	var g: Array = goods[pick]
	Confirm.ask(self, Advice.ICONS[g[0]], "Buy %s?" % g[3].get_slice(",", 0), "", buy, ["Buy", "No"])


func buy() -> bool:
	if not can_buy():
		line = "That is too dear for us."
		sheet.queue_redraw()
		return false
	var g: Array = goods[pick]
	company.gold -= City.price(company, g)
	company.party.supplies[g[0]] = int(company.party.supplies[g[0]]) + int(g[1])
	Sound.play("coins")
	company.save()
	line = "Thank you."
	sheet.queue_redraw()
	return true


########################################### Painting #########################################

func _paint() -> void:
	var back: Texture2D = BACKS[seller]
	sheet.draw_texture_rect_region(back, Rect2(0, 0, 640, 240), Rect2(0, 0, 320, 120))
	var who: Dictionary = City.PEOPLE[seller]
	Stall.behind(sheet, who.file, 110.0, HEAD, CLOSE)
	sheet.draw_rect(Rect2(0, 228, 640, 8), Color(0.03, 0.015, 0.015, 0.4))
	Stall.twice(sheet, COUNTERS[seller], Vector2(0, 236))

	# ---- what they say about the chosen thing ----
	var g: Array = goods[pick]
	var n := Advice.need(company, g[0])
	var said: Array = []
	var cols: Array = []
	if line != "":
		said = [line]
	else:
		said = [Cfg.SUPPLY_NAMES[g[0]]]
		cols = [UI.GOLD]
		for l in UI.wrap(Advice.USES[g[0]], 15, 216.0, true) + ([] if Advice.why(company, g[0]) == "" else UI.wrap(Advice.why(company, g[0]), 15, 216.0, true)):
			said.append(l)
		if n == 2:
			said.append("You need this.")
			cols = [UI.GOLD, UI.PARCHMENT, UI.PARCHMENT, UI.PARCHMENT]
			cols[said.size() - 1] = UI.BAD_COL
	Stall.speech(sheet, said, Vector2(222, 74), 236.0, cols)
	Stall.top(sheet)
	sheet.draw_string(UI.TITLE_FONT, Vector2(24, 25), who.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.GOLD)
	Stall.purse(sheet, company.gold)

	# ---- the goods on the counter ----
	for i in goods.size():
		var k: Array = goods[i]
		var tag := 2 if company.gold < City.price(company, k) else (1 if Advice.need(company, k[0]) == 2 else 0)
		Stall.goods(sheet, _spot(i), Advice.ICONS[k[0]], "%d gold" % City.price(company, k), i == pick, tag, 19.0)
	UI.draw_button(sheet, BUY, "Buy %s" % g[3].get_slice(",", 0) if can_buy() else "Not enough gold", can_buy())
	UI.draw_text(sheet, "You have %d" % company.party.supplies[g[0]], Vector2(BUY.end.x + 14, BUY.position.y + 17), 11, UI.PARCHMENT)


func _spot(i: int) -> Vector2:
	return Vector2(400.0 + (i - (goods.size() - 1) / 2.0) * 104.0, 264.0)


func row(i: int) -> Rect2:
	return Rect2(_spot(i) + Vector2(-48, -56), Vector2(96, 100))


############################################ Input ###########################################

func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = event.position - sheet.position
		if Stall.LEAVE.has_point(at):
			close()
			get_viewport().set_input_as_handled()
			return
		if BUY.has_point(at):
			ask()
		for i in goods.size():
			if row(i).has_point(at):
				if i == pick:
					ask()
				else:
					choose(i)
	elif event is InputEventKey and event.pressed:
		var k: int = event.physical_keycode
		if k in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
			choose(pick + (-1 if k in [KEY_UP, KEY_W] else 1))
		elif k in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]:
			choose(pick + (-1 if k in [KEY_LEFT, KEY_A] else 1))
		elif event.echo:
			pass
		elif k >= KEY_1 and k < KEY_1 + goods.size():
			choose(k - KEY_1)
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			ask()
		elif k in [KEY_ESCAPE, KEY_BACKSPACE]:
			close()
	else:
		return
	get_viewport().set_input_as_handled()
