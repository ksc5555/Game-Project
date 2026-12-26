extends "res://scripts/world/forest_scene.gd"
# Walking through Morrowgard: the forest's walking and looking, the village's talking and
# recruiting, and a crowd that stands about. Places and words: scripts/data/city.gd.
#   C   the company screen (Enter there comes back to the street)

signal company_wanted
signal enter(part: int, at: float)  # through a door (at below 0 = stand at the room's own door)
signal slept                        # to the bedroom upstairs
signal out                          # through the city gate, onto the war map

const City = preload("res://scripts/data/city.gd")
const Ending = preload("res://scripts/data/ending.gd")
const Passage = preload("res://scripts/ui/passage.gd")
const Stroller = preload("res://scripts/world/stroller.gd")
const FAR := 9.0                    # px further back, but still on the stones: those who stroll behind the others

signal errand(id: String)           # off to do what somebody at the guild asked for
signal below                        # down into the Abyss

const Laby = preload("res://scripts/data/labyrinth.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Guild = preload("res://scripts/data/guild.gd")
const Bounties = preload("res://scripts/data/bounties.gd")

var _signs := {}                    # the arrows over the doors


func world():
	return City


func open(co, part_: int, side: int, at := -1.0) -> void:
	super(co, part_, side, at)
	crowd(self, City.PARTS[part].place)
	if part == City.CATHEDRAL:
		_lay_out()


# People who only stand there, a little further back than those one can talk to. Same sprites
# and same light as everybody else. Story scenes use it too.
static func crowd(scene_, place: String) -> void:
	var row: Node = scene_.ground.get_child(2)
	for c in City.CROWD.get(place, []):
		var f = scene_._fighter((City.DIR if "/" in c[0] else City.FOLK) + c[0] + ".png", false, true, float(c[1]), row, scene_.ground.get_child(1))
		var how: Dictionary = c[3] if c.size() > 3 else {}
		f.place(f.position - Vector2(0, 7.0 if how.is_empty() else FAR))
		f.face(c[2])
		f.modulate = Color(0.8, 0.78, 0.78)
		if how.has("walk"):
			var s := Stroller.new()
			f.add_child(s)
			s.stroll(how.walk, how.get("pace", 1.0))
		row.move_child(f, 0)


######################################### Streets and Rooms ##################################

func _room_def() -> Dictionary:
	return City.PARTS[part] if part >= City.STREETS else {}


# A room has one way: out. The streets end at the Abyss.
func _ways() -> Array:
	if not _room_def().is_empty():
		return [1]
	var w: Array = []
	if part > 0:
		w.append(-1)
	if part < City.STREETS - 1:
		w.append(1)
	return w


func _way_name(dir: int) -> String:
	var room := _room_def()
	return City.PARTS[part + dir if room.is_empty() else room.out[0]].name


func _edge(dir: int) -> void:
	var room := _room_def()
	if room.is_empty():
		super(dir)
	elif dir == 1 and not leaving:
		_through(Vector2(VIEW.x - 40.0, 250.0), func(): enter.emit(room.out[0], room.out[1]))


func _through(door: Vector2, then: Callable) -> void:
	leaving = true
	_forget_goal()
	Passage.into(self, leader, door + stage.position, then)


# Someone with a place on the street is a person; the rest are things to look at.
func _is_person(id: String) -> bool:
	return City.PEOPLE[id].has("x")


func _add(id: String):
	if City.PEOPLE[id].get("does", "") == "door":
		_signpost(id, City.PEOPLE[id])
	if not _is_person(id):
		return super(id)
	var d: Dictionary = City.PEOPLE[id]
	if d.has("needs") and not company.flags.get(d.needs, false):
		return null
	if company.party.find(id) != null or company.is_ash(id):              # already walking with us, or never again
		return null
	var f = _fighter(d.file if d.has("file") else _recruit_file(id), false, true, d.x, _row, _shadows)
	f.face(d.left)
	people[id] = f
	_cue(id)
	return f


# A door that can be walked through always shows it: a gold arrow and the name over it.
func _signpost(id: String, d: Dictionary) -> void:
	var n := UI.arrow()
	n.position = d.at - Vector2(0, d.tall + 24.0)
	var l := UI.label(d.name, 8, UI.PARCHMENT)
	l.position = Vector2(-80, 8)
	l.size = Vector2(160, 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.add_child(l)
	layers[mid_index].node.add_child(n)
	_signs[id] = {"node": n, "label": l}


func _marks(free: bool) -> void:
	super(free)
	for id in people:
		if City.PEOPLE[id].get("does", "") == "door":
			_cues[id].visible = false
	var near := nearest() if free else ""
	for id in _signs:                   # the sign itself says when E opens the door
		_signs[id].node.visible = not talk.talking
		_signs[id].label.text = City.PEOPLE[id].name + ("   E" if id == near else "")
	if _signs.has(near):
		_name.visible = false


func name_of(id: String) -> String:
	var d: Dictionary = City.PEOPLE[id]
	return d.name if d.has("name") else _candidate(id).name


func speak(id: String) -> void:
	var does: String = City.PEOPLE[id].get("does", "")
	if does == "door":
		if not met(id):
			company.flags.met.append(id)
		var at: Vector2 = City.PEOPLE[id].at
		leader.position.x = move_toward(leader.position.x, at.x, 60.0)
		_through(at - (ART - VIEW) / 2.0 - Vector2(0, 40), func(): enter.emit(City.PEOPLE[id].to, -1.0))
		return
	if does == "board" or (does == "gate"):
		if not met(id):
			company.flags.met.append(id)
		if does == "board":
			_board()
		else:
			_set_out()
		return
	if does == "laby" and met(id):
		_descend()
		return
	if not _is_person(id):
		super(id)
		return
	var f = people[id]
	var d: Dictionary = City.PEOPLE[id]
	leader.face(_x(f) < _x(leader))
	f.face(_x(leader) < _x(f))
	if id == "edda" and company.flags.get("act1_ended", false):      # they are building again
		d = d.duplicate()
		d.again = Ending.MENDS[clampi(int(company.flags.get("mend_first", 0)), 0, 2)].edda
	var first := not met(id)
	if first:
		company.flags.met.append(id)
		if d.has("first"):
			d = d.duplicate()
			d.first = Greetings.first(id, company.party.leader(), d.first)
	if does == "shop":
		_shop(id, f, d.first if first else [d.again[-1]])
	elif does == "smith":
		talk.open(f, name_of(id), d.first if first else [d.again[randi() % d.again.size()]], _texts(["Show me what you have.", "I'm only passing through."]), func(i):
			if i == 0:
				open_gear.call_deferred(true))
	elif id == "archmage" and "mine" in company.flags.get("map_won", []) and not company.flags.get("mine_told", false):      # what was found in the old mine
		company.flags["mine_told"] = true
		company.gold += City.MINE_NEWS
		var learnt: Array = Growth.reward(company, City.MINE_XP)
		company.save()
		talk.open(f, name_of(id), d.mine, [], func(_i): lesson(["The Unbound Tome gives us %d gold. We have %d now." % [City.MINE_NEWS, company.gold]] + learnt))
	elif does == "mend":
		_bishop(f, d.first if first else (d.again if company.party.the_dead().is_empty() else d.mourn))
	elif does == "rest":
		_rest(f, d.first if first else d.again)
	elif does == "master" and _to_hand_in():
		_hand_in(f, d.first if first else [])
	elif does == "master" and not first and (not company.party.reserve.is_empty() or _can_wait().size() > 0):
		_bench(f, d.again)
	elif Guild.QUESTS.has(id) and not Guild.done(company, id):
		_asks(id, f, first)
	elif Guild.QUESTS.has(id):              # they offered to come along, and we said no
		_recruit(id, f, name_of(id), first)
	elif first and d.has("options"):
		talk.open(f, name_of(id), d.first, _texts(d.options), func(i):
			talk.open(f, name_of(id), [d.replies[maxi(i, 0)]], [], Callable()))
	elif d.has("file"):
		talk.open(f, name_of(id), d.first if first else d.again, [], Callable())
	else:
		_recruit(id, f, name_of(id), first)


########################################## Company ###########################################

# Someone at the guild wants something done before they will come along.
func _asks(id: String, f, first := false) -> void:
	var q: Dictionary = Guild.QUESTS[id]
	var hello := func(pages): return Greetings.first(id, company.party.leader(), pages) if first else pages
	if id in Guild.open_(company):          # just accepted, and on the way out
		talk.open(f, name_of(id), q.go, [], Callable())
		return
	if not Guild.ready(company, id):
		talk.open(f, name_of(id), hello.call(q.early), [], Callable())
		return
	talk.open(f, name_of(id), hello.call(q.ask), _texts([q.yes, "Not now."]), func(i):
		if i != 0:
			return
		if q.has("at"):                     # they go ahead; it happens when we come to them
			company.flags["guild_on"] = company.flags.get("guild_on", []) + [id]
			company.save()
			talk.open(f, name_of(id), q.go, [], Callable())
			return
		leaving = true
		company.save()
		errand.emit(id))


# Not here while they wait for us somewhere on the war map.
func _is_here(id: String) -> bool:
	return super(id) and not id in Guild.open_(company)


# Ask someone along. With a full party they wait at the guild.
func _recruit(id: String, f, title: String, first: bool) -> void:
	var c := _candidate(id)
	var member = company.party.find(id)
	if member != null:                      # asked just now, and still standing here
		var here: bool = member in company.party.members
		talk.open(f, title, [Village.JOINED if here else "I'll be at the guild. Ask Hale for me when you have room."], _texts(["Good. Let's go.", "Wait for us at the guild."]) if here else [], func(i):
			if i == 1:
				company.party.to_reserve(member)
				company.save())
		return
	var wait := not _room()
	var words := "Wait for us at the guild." if wait else "Come with me."
	talk.open(f, title, c.lines if first else [c.lines[-1]], _texts([words, "Not now."]), func(i):
		if i != 0 or not company.add_candidate(id, wait):
			return
		company.save()
		talk.open(f, title, ["I'll be at the guild. Ask Hale for me when you have room." if wait else Village.JOINED], [], Callable()))


func _can_wait() -> Array:
	return company.party.living().filter(func(c): return not c.is_leader)


# Hale keeps the list of who waits here and who walks with us.
func _bench(f, lines: Array) -> void:
	var waiting: Array = company.party.reserve
	talk.open(f, name_of("master"), lines, [{"text": "Who is waiting here? (%d)" % waiting.size(), "ok": not waiting.is_empty() and _room()}, {"text": "That is all, thank you."}, {"text": "Someone should stay here.", "ok": not _can_wait().is_empty()}], func(i):
		if i == 0 and not waiting.is_empty() and _room():
			_pick(f, "Who do you want to take along?", waiting.duplicate(), 0, func(c):
				company.call_in(c)
				_moved(f, "%s is ready to go." % c.name))
		elif i == 2 and not _can_wait().is_empty():
			_pick(f, "Who should stay? They keep their things and their level.", _can_wait(), 0, func(c):
				company.party.to_reserve(c)
				_moved(f, "There is a bed for %s here." % c.name)))


func _moved(f, words: String) -> void:
	company.save()
	_bench(f, [words + " Anything else?"])


# One of a list, three at a time.
func _pick(f, words: String, list: Array, from: int, then: Callable) -> void:
	var some := list.slice(from, from + 3)
	var texts: Array = some.map(func(c): return "%s, %s, level %d" % [c.name, c.class_title(), c.level])
	var more := list.size() > 3
	talk.open(f, name_of("master"), [words], _texts(texts + (["Somebody else."] if more else []) + ["Never mind."]), func(i):
		if i >= 0 and i < some.size():
			then.call(some[i])
		elif more and i == some.size():
			_pick(f, words, list, from + 3 if from + 3 < list.size() else 0, then))


######################################### Work and Rest ######################################

# A shop's table. It stays open until they are done.
func _shop(id: String, f, lines: Array) -> void:
	var goods: Array = City.GOODS[id]
	var list: Array = goods.map(func(g): return {"text": "%s, %d gold" % [g[3], g[2]], "ok": company.gold >= g[2]})
	talk.open(f, name_of(id), lines, list + [{"text": "That is all, thank you."}], func(i):
		if i < 0 or i >= goods.size() or company.gold < int(goods[i][2]):
			return
		var g: Array = goods[i]
		company.gold -= int(g[2])
		company.party.supplies[g[0]] = int(company.party.supplies[g[0]]) + int(g[1])
		company.save()
		_shop(id, f, ["Sold: %s. You carry %d now. Would you like anything else?" % [g[3].capitalize(), company.party.supplies[g[0]]]]))


func _mendable() -> Array:
	return company.party.living().filter(func(c): return not c.injuries.is_empty())


# The bishop: wounds are healed for good, and the dead can be called back.
func _bishop(f, lines: Array) -> void:
	var list: Array = []
	var acts: Array = []
	for c in company.party.the_dead():
		var cost: int = company.rite_cost(c)
		var odds: int = company.rite_odds(c)
		list.append({"text": "Call %s back. (%d gold%s)" % [c.name, cost, "" if odds == 100 else ", %d%% chance" % odds], "ok": company.gold >= cost})
		acts.append(func(): _ask_rite(f, c))
	var hurt := _mendable()
	if not hurt.is_empty():
		var free_: bool = not company.flags.get("mended", false)
		var cost := 0 if free_ else mini(company.gold, City.MEND * hurt.size())      # an empty purse is no reason to bleed
		list.append({"text": "Heal our wounds. (%s)" % ("the first time is free" if free_ else ("%d gold" % cost if cost > 0 else "pay when you can"))})
		acts.append(func(): _mend(f, hurt, cost))
	if list.is_empty():
		talk.open(f, name_of("bishop"), lines, [], Callable())
		return
	talk.open(f, name_of("bishop"), lines, list + [{"text": "Not now, thank you."}], func(i):
		if i >= 0 and i < acts.size():
			acts[i].call())


func _mend(f, hurt: Array, cost: int) -> void:
	company.gold -= cost
	company.flags["mended"] = true
	for c in hurt:
		c.mend()
	company.save()
	talk.open(f, name_of("bishop"), ["Hold still. There. The wounds are closed, and they will stay closed."], [], Callable())


func _ask_rite(f, c) -> void:
	if company.rite_odds(c) == 100:
		_rite(f, c)
		return
	talk.open(f, name_of("bishop"), City.REVIVAL.warn.map(func(t): return t % c.name if "%s" in t else t), _texts(["Please try.", "No. Not yet."]), func(i):
		if i == 0:
			_rite(f, c))


# The dead lie before the altar while the company is in the room.
var bodies := {}
const BODY_X := [330.0, 236.0, 356.0, 262.0]
func _lay_out() -> void:
	var k := 0
	for c in company.party.the_dead():
		var b = _fighter(c.look(), false, k >= 2, BODY_X[k % BODY_X.size()], _row, _shadows)
		b.fallen = true
		b.rotation = -PI * 0.47
		b.modulate = Color(0.6, 0.6, 0.66)
		b.shadow.modulate.a = 0.0
		b.contact.visible = false
		bodies[c.id] = b
		k += 1


# The candles go down, the light gathers over the body, and then they get up. Or they do not.
func _rite(f, c) -> void:
	leaving = true
	var b = bodies[c.id]
	var back: bool = company.rite(c, randf() * 100.0)
	company.save()
	var glow := Polygon2D.new()
	var ring := PackedVector2Array()
	for i in 24:
		ring.append(Vector2(cos(TAU * i / 24.0) * 62.0, sin(TAU * i / 24.0) * 15.0))
	glow.polygon = ring
	glow.color = Color(1.0, 0.8, 0.42, 0.0)
	glow.position = b.position + Vector2(-34, -4)
	_row.add_child(glow)
	_row.move_child(glow, 0)
	var tw := create_tween()
	tw.tween_property(stage, "modulate", Color(0.42, 0.38, 0.4), 1.0)
	tw.tween_property(glow, "color:a", 0.5, 1.1)
	tw.parallel().tween_property(b, "modulate", Color(1.7, 1.45, 1.0), 1.1)
	tw.tween_interval(0.5)
	if back:
		tw.tween_callback(func(): b.rise())
		tw.tween_interval(0.9)
	else:
		tw.tween_callback(Sound.music.bind("sad"))
		tw.tween_property(b, "modulate", Color(0.3, 0.29, 0.28, 1.0), 0.6)
		tw.tween_property(b, "modulate:a", 0.0, 1.2)
	tw.tween_property(glow, "color:a", 0.0, 0.6)
	tw.parallel().tween_property(stage, "modulate", Color.WHITE, 0.8)
	tw.tween_callback(func():
		glow.queue_free()
		bodies.erase(c.id)
		if not back:
			b.visible = false
		leaving = false
		talk.open(f, name_of("bishop"), City.REVIVAL["back" if back else "ash"].map(func(t): return t % c.name if "%s" in t else t), [], Callable()))


func _texts(list: Array) -> Array:
	return list.map(func(t): return {"text": t})


# What happens, and what is read. Nobody speaks it.
func aloud(text: String) -> void:
	talk.read(leader, "", [text])


# The contract being carried ("" = none).
func _contract() -> String:
	var c: String = company.flags.get("contract", "")
	return c if City.CONTRACTS.has(c) else ""


# The quest board: one paper at a time; paid work comes off the board.
func _board() -> void:
	var jobs: Array = City.CONTRACTS.keys().filter(func(k): return not k in company.flags.get("contracts_done", []))
	if _contract() != "" or jobs.is_empty():
		_bounties()
		return
	var list := jobs.map(func(k): return "%s, %d gold, %d XP" % [City.CONTRACTS[k].name, City.CONTRACTS[k].gold, City.CONTRACTS[k].xp])
	talk.read(leader, "The quest board", ["Which job should we take?"], _texts(list + ["Show me the bounties.", "None of them yet."]), func(i):
		if i == jobs.size():
			_bounties()
		if i < 0 or i >= jobs.size():
			return
		company.flags["contract"] = jobs[i]
		company.flags["contract_won"] = false
		company.save()
		aloud(City.CONTRACTS[jobs[i]].take))


# The small papers: so many demons, so much gold. Two at a time on the board, three in the pocket.
func _bounties(from := 0, words := "") -> void:
	var mine: Array = Bounties.taken(company)
	var now := " ".join(mine.map(func(b): return Bounties.line(b) + "."))
	if mine.size() >= Bounties.SLOTS:
		talk.read(leader, "Bounties", [("" if words == "" else words + " ") + "We carry three papers, and that is the limit.", now], _texts(mine.map(func(b): return "Put back: " + Bounties.LIST[b.id].name) + ["Keep them all."]), func(i):
			if i >= 0 and i < mine.size():
				Bounties.give_back(company, mine[i].id)
				company.save()
				_bounties())
		return
	var list: Array = Bounties.open_(company)
	var some := list.slice(from, from + 2)
	var ask := words if words != "" else ("Hale pays for every paper that is done." if mine.is_empty() else now)
	talk.read(leader, "Bounties", [ask], _texts(some.map(func(id): return Bounties.offer(company, id)) + ["Look at the other papers.", "That is enough."]), func(i):
		if i >= 0 and i < some.size():
			Bounties.take(company, some[i])
			company.save()
			_bounties(0, "%s: taken." % Bounties.LIST[some[i]].name)
		elif i == some.size():
			_bounties(from + 2 if from + 2 < list.size() else 0, words))


# Down the stair between the hands. The Unbound Tome lets nobody down who has done no work yet.
func _descend() -> void:
	if not Laby.ready(company):
		aloud("The Unbound Tome shakes his head. First we must finish a contract from the guild's board. Then we may go down.")
		return
	var t := int(company.party.supplies.torches)
	talk.read(leader, "The Abyss", ["So we are going down there. We carry %d %s and %d rations." % [t, "torch" if t == 1 else "torches", int(company.party.supplies.rations)] + " The monsters on the first floor are level %d. Current level: %d." % [Laby.LEVEL[0], Growth.company_level(company)]], _texts(["Go down.", "Not yet."]), func(i):
		if i == 0:
			_through(City.PEOPLE.labyrinth.at - (ART - VIEW) / 2.0 - Vector2(0, 60), func(): below.emit()))


func _set_out() -> void:
	var id := _contract()
	var text := "This is the road east. Are we ready?" if id == "" or company.flags.contract_won else "%s. Are we ready?" % City.CONTRACTS[id].name
	talk.read(leader, "The city gate", [text], _texts(["Set out.", "Not yet."]), func(i):
		if i == 0:
			leaving = true
			out.emit())


# What a finished quest has taught everybody. Then: what comes after it.
func lesson(words: Array, then := Callable()) -> void:
	if words.is_empty():
		if then.is_valid():
			then.call()
		return
	talk.read(leader, "Quest complete", [" ".join(words)], [], func(_i): if then.is_valid(): then.call())


func _to_hand_in() -> bool:
	return (_contract() != "" and company.flags.contract_won) or not Bounties.ready(company).is_empty() or not Guild.owed(company).is_empty()


# Everything that is Hale's to pay goes over his table at once: his own job, the bounties and the crown's work.
# Whoever else asked for something thanks us on the spot (guild.gd, thanks).
func _hand_in(f, hello: Array) -> void:
	var names: Array = []
	var gold := 0
	var xp := 0
	if _contract() != "" and company.flags.contract_won:
		var c: Dictionary = City.CONTRACTS[_contract()]
		names.append(c.name)
		gold += int(c.gold)
		xp += int(c.xp)
		company.flags["contracts_done"] = company.flags.get("contracts_done", []) + [_contract()]
		company.flags["contract"] = ""
	for o in Guild.owed(company):
		names.append(o.name)
		gold += int(o.gold)
		xp += int(o.xp)
	company.flags.erase("owed")
	names += Bounties.ready(company).map(func(b): return Bounties.LIST[b.id].name.trim_prefix("Abyss: "))
	xp += Bounties.lesson(company)
	company.gold += gold
	gold += Bounties.pay(company)
	var learnt: Array = Growth.reward(company, xp)
	company.save()
	var said := "; ".join(names.slice(0, 4)) + ("; and %d more" % (names.size() - 4) if names.size() > 4 else "")
	talk.open(f, name_of("master"), hello + ["Let me see. %s. You did all of that, and you came back on your own feet. Good." % said,
		("Here is your %d gold. You have %d now. " % [gold, company.gold] if gold > 0 else "") + "There is always more work on that board."], [], func(_i): lesson(learnt))


# A night at the tavern: everybody healed, fed and rested.
func _rest(f, lines: Array) -> void:
	var free_: bool = not company.flags.get("slept", false)
	var cost := 0 if free_ or company.gold < City.BED else City.BED
	var bed := "A room for the night (%s)" % ("free" if free_ else ("sweep the floor" if cost == 0 else "%d gold" % cost))
	talk.open(f, name_of("innkeeper"), lines, _texts([bed, "I'm only passing through."]), func(i):
		if i != 0:
			return
		company.gold -= cost
		company.flags["slept"] = true
		company.party.rest_at_hub()
		company.save()
		leaving = true
		slept.emit())


# Back down the stairs the next morning.
func morning() -> void:
	talk.open(people["innkeeper"], name_of("innkeeper"), ["Good morning! You all look like people again. Everybody is rested and healed, and you still have %d gold." % company.gold], [], Callable())


# The city's tavern fills the party right up.
func _room() -> bool:
	return company.party.members.size() < Cfg.PARTY_MAX


func _may_camp() -> bool:
	return false


func _hint() -> String:
	return "%s      Arrows  walk      E  talk, look, enter      I  pack      Q  quests      G  gear      C  company      O  settings" % City.PARTS[part].name


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_C and not talk.talking and not leaving:
		company.save()
		company_wanted.emit()
		get_viewport().set_input_as_handled()
		return
	super(event)
