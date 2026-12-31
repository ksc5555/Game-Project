extends Node2D
# Entry point. Builds the stage every still scene shares (sky and landscape, ground, a fixed
# camera, the colour grade, the choice menu) and runs the flow between screens:
#
#   saved company?  ->  Continue / New company
#   New company     ->  character creation  ->  the village (meet people, ask companions)
#                       ->  the forest (two fights, the war camp)
#                       ->  the warning  ->  the raid (three waves, the black knight)
#                       ->  the black scene  ->  the same morning again, the escape
#                       ->  the road to the capital  ->  the streets of Morrowgard
#   Continue        ->  where the prologue was left, or the company screen
#
# Game rules live in scripts/data (characters, party, company save); tuning in cfg.gd.
#   City gate       ->  the war map of Act 1 (scripts/data/missions.gd), and back

const Sound = preload("res://scripts/core/sound.gd")
const Settings = preload("res://scripts/core/settings.gd")
const OptionsS = preload("res://scripts/ui/options.gd")
const TitleS = preload("res://scripts/ui/title.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const MenuS = preload("res://scripts/ui/menu.gd")
const CreateS = preload("res://scripts/ui/create.gd")
const RosterS = preload("res://scripts/ui/roster.gd")
const VillageS = preload("res://scripts/world/village_scene.gd")
const ForestS = preload("res://scripts/world/forest_scene.gd")
const TrekS = preload("res://scripts/world/trek_scene.gd")
const RestS = preload("res://scripts/world/rest_scene.gd")
const NoteS = preload("res://scripts/ui/save_note.gd")
const PassageS = preload("res://scripts/ui/passage.gd")
const CityS = preload("res://scripts/world/city_scene.gd")
const MapS = preload("res://scripts/world/map_scene.gd")
const EndCardS = preload("res://scripts/world/end_card.gd")
const Ending = preload("res://scripts/data/ending.gd")
const Missions = preload("res://scripts/data/missions.gd")
const Meetings = preload("res://scripts/data/meetings.gd")
const LabyS = preload("res://scripts/world/labyrinth_scene.gd")
const Laby = preload("res://scripts/data/labyrinth.gd")
const StoryS = preload("res://scripts/world/story_scene.gd")
const FightS = preload("res://scripts/battle/battle.gd")
const Lessons = preload("res://scripts/battle/lessons.gd")
const Camp = preload("res://scripts/data/camp.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Prologue = preload("res://scripts/data/prologue.gd")
const Deaths = preload("res://scripts/data/deaths.gd")
const Retreats = preload("res://scripts/data/retreats.gd")
const BattleS = preload("res://scripts/battle/battle_scene.gd")

const CAM_POS := Vector2(0, -112)   # ground (y 0) sits 68 px above the bottom of the screen

var _halving := false

var company:
	set(co):
		company = co
		if co != null and not co.saved.is_connected(note.show_it):
			co.saved.connect(note.show_it)
var note = NoteS.new()              # "Saved", at the top
var cam: Camera2D
var menu
var screen: Node                    # the screen currently shown on the stage


######################################### Stage ##############################################

func _ready() -> void:
	randomize()
	ThemeDB.fallback_font = preload("res://scripts/ui/ui_theme.gd").body()
	var big: Font = preload("res://scripts/ui/ui_theme.gd").TITLE_FONT
	big.fallbacks = [preload("res://scripts/ui/ui_theme.gd").FONT]      # letters the big font has not got (an accent in a name)
	_stage()
	get_viewport().size_changed.connect(_lighter)
	_lighter()
	menu = MenuS.new()
	add_child(menu)
	var options = OptionsS.new()
	options.saver = _save_now
	add_child(options)
	if not OS.has_environment("DW_AUTOTEST") and not "--script" in OS.get_cmdline_args():
		add_child(preload("res://scripts/core/pace.gd").new())
		add_child(preload("res://scripts/core/warm.gd").new())
	if not OS.has_environment("DW_AUTOTEST") and not "--script" in OS.get_cmdline_args():
		# a real player starts in full screen; tests keep their window. The Mac ignores it before the window is up.
		if Settings.value("full"):
			get_tree().create_timer(0.3).timeout.connect(options.full_screen)
	add_child(note)
	if OS.has_environment("DW_AUTOTEST"):
		var t = load("res://tests/autotest.gd").new()
		t.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(t)
	_title()


func _stage() -> void:
	cam = Camera2D.new()
	cam.position = CAM_POS
	add_child(cam)
	cam.make_current()
	# Behind the title and between screens it is black. (The old painted sky and its colour filter are retired.)
	RenderingServer.set_default_clear_color(Color.BLACK)


# On very sharp screens (Retina, 4K in full screen) one picture pixel covers 4 or 6 screen pixels each way.
# Drawing that many is what made the game stutter, so we draw at 2 or 3 and let the screen double it.
func _lighter() -> void:
	if _halving:                    # changing the letters' sharpness reports a new size again
		return
	_halving = true
	var win := get_window()
	var k := int(win.get_final_transform().get_scale().x)
	var half := k >= 4 and k % 2 == 0
	var letters := k / 2.0 if half else 0.0
	if win.oversampling_override != letters:
		win.oversampling_override = letters
	if half:
		var rid := win.get_viewport_rid()
		var full: Vector2i = win.size
		RenderingServer.viewport_set_size(rid, full.x / 2, full.y / 2)
		RenderingServer.viewport_set_global_canvas_transform(rid, Transform2D(0.0, Vector2.ONE * k / 2.0, 0.0, Vector2.ZERO))
		RenderingServer.viewport_attach_to_screen(rid, Rect2(Vector2.ZERO, full), win.get_window_id())
	_halving = false


# dir: 1 / -1 = the new screen slides in from the right / left, 0 = a plain change.
func _show(n: Node, dir := 0) -> void:
	var old = screen
	screen = n
	add_child(n)
	if old == null:
		return
	if dir != 0:
		n.quiet = true
		PassageS.slide(self, old, n, dir)
	else:
		old.process_mode = Node.PROCESS_MODE_DISABLED      # or it opens a page in its last moment, and the game stays paused
		old.queue_free()


# Walking from one screen straight into the next (side = where the leader comes in).
func _along(n: Node, side: int) -> void:
	_show(n, -side if screen != null and screen.get("walking_on") == true else 0)


########################################## Flow ##############################################

func _title() -> void:
	Sound.place("title")
	var t = TitleS.new()
	t.start.connect(func(n):
		t.queue_free()
		CompanyS.slot = n
		if n in CompanyS.used_slots():
			company = CompanyS.load_saved()
			_resume()
		else:
			_create())
	t.remove.connect(func(n):
		var co = CompanyS.load_saved(CompanyS.slot_path(n))
		menu.open("Are you sure?", "This company will be gone for good:\n" + (co.summary() if co != null else CompanyS.why_not(CompanyS.slot_path(n))), [{"text": "No, keep it.", "back": true}, {"text": "Yes, delete it."}], func(r):
			if r[0] == 1:
				CompanyS.delete_slot(n)
				t.queue_free()
				_title()))
	add_child(t)


func _create() -> void:
	var cr = CreateS.new()
	cr.done.connect(_founded)
	cr.back_out.connect(_title)
	add_child(cr)


func _founded(hero: Dictionary) -> void:
	CompanyS.delete_slot(CompanyS.slot)      # whoever was here was given up twice: no old backup may come back later
	company = CompanyS.found(hero)
	_village(0, -1)


# The hometown on its last quiet morning: three screens, people to meet, companions to ask.
# side: -1 the leader comes in from the left, 1 from the right.
func _village(part: int, side: int) -> void:
	company.flags["village"] = part
	_stage_is("village")
	var v = VillageS.new()
	_along(v, side)
	v.open(company, part, side)
	v.go.connect(func(d): _village(part + d, -d))
	v.set_out.connect(func():
		_stage_is("forest")
		_forest(0, -1))


# Remember how far the prologue has come, so Continue picks it up again there.
func _stage_is(s: String) -> void:
	company.flags["stage"] = s
	company.save()


func _resume() -> void:
	if company.kept.is_empty() and not company.flags.get("stage", "") in Deaths.BEFORE + ["", "black"]:      # a save from before days were kept
		company.keep("the last time you opened your eyes")
	match company.flags.get("stage", ""):
		"village":
			_village(int(company.flags.get("village", 0)), -1)
		"forest":
			_forest(0, -1)
		"warning":
			_warning()
		"raid":
			_raid()
		"stand":
			_last_stand()
		"black":
			_black()
		"again":
			_again()
		"trek":
			_trek(0, -1)
		"city":
			_city()
		"act1" when company.flags.get("lab", {}).get("on", false):
			_below(int(company.flags.lab.cell), -1, 320.0)
		"act1" when company.flags.get("act1_won", false) and not company.flags.get("act1_ended", false):
			_ending()
		"act1" when company.flags.get("on_map", false):
			_map()
		"act1":
			_streets(int(company.flags.get("street", 0)), 1 if int(company.flags.get("street", 0)) >= CityS.City.STREETS else -1)
		_:
			_company_screen()


# "Save the game" in the settings. Only where one walks about: half a fight or half a story cannot be saved.
# Returns what to say; without really = only whether it can be done ("" = yes).
func _save_now(really: bool) -> String:
	if company == null or screen == null:
		return "No company yet"
	if screen.get_script() == FightS:
		return "Not during a fight"
	if not screen.get_script() in [VillageS, CityS, MapS, LabyS, RosterS] or screen.get("leaving") == true:
		return "Not here"
	if screen.get("talk") != null and screen.talk.talking:
		return "Finish talking first"
	if not really:
		return ""
	return "Saved" if company.save() else "Could not save!"


# Through the woods to the war camp, with demons on the road.
func _forest(part: int, side: int, at := -1.0) -> void:
	var f = ForestS.new()
	_walk_screen(f, part, side, at, _forest)
	f.done.connect(func(): _story("overheard", func():
		_stage_is("warning")
		_warning()))


# One walkable screen of a road (forest or trek): arrows to the next, demons in the way.
func _walk_screen(f, part: int, side: int, at: float, again: Callable) -> void:
	_along(f, side)
	f.open(company, part, side, at)
	var spot: String = f.world().PARTS[part].place       # a new stretch of road makes hungry
	if not spot in company.flags.get("walked", []):
		company.flags["walked"] = company.flags.get("walked", []) + [spot]
		f.needs.say(company.party.walked("trek" if f is TrekS else "forest"))
	f.go.connect(func(d): again.call(part + d, -d, -1.0))
	f.fight.connect(func(list):
		var d: Dictionary = f.danger
		_fight(f.world().PARTS[part].place, list, ["niamh"] if company.flags.get("niamh_here", false) else [], func():
			company.flags.beaten.append(d.id)
			company.party.battle_done()
			_breathe(0.35)
			company.save()
			again.call(part, -1, d.block), 0.0, again.bind(part, -1, -1.0)))      # run: back to the start of this stretch


# Back home with the news; one thing can be done before dark (company.flags.prep).
func _warning() -> void:
	_story("warning", func():
		company.flags["niamh_here"] = true
		_breathe(1.0)
		company.party.needs.hunger = 0.0          # they ate at home
		company.party.needs.thirst = 0.0
		_stage_is("raid")
		_raid())


# The night the village falls: three waves beside Niamh, and the black knight.
func _raid() -> void:
	var w1: Dictionary = Prologue.FIGHTS.raid_1
	var w2: Dictionary = Prologue.FIGHTS.raid_2
	var foes: Array = _for_party(w1.foes)
	var prep := int(company.flags.get("prep", 0))
	if prep == 0:
		foes.pop_front()                # the braced gate held one of them back
	_story("raid", func():
		_fight(w1.place, foes, w1.guests, func():
			company.party.battle_done()
			_breathe(0.5, true)
			_story("second_wave", func():
				_fight(w2.place, _for_party(w2.foes), w2.guests, func():
					company.party.battle_done()
					_breathe(0.5, true)
					_stage_is("stand")
					_last_stand(), 0.0, Callable(), 1.0, true)), Prologue.MILITIA_HURT if prep == 1 else 0.0, Callable(), 1.0, true))


# The third wave, then the black knight. He can be beaten once; then his Aura breaks out, and the leader dies here.
func _last_stand() -> void:
	var w3: Dictionary = Prologue.FIGHTS.raid_ogre
	var k: Dictionary = Prologue.FIGHTS.knight
	var k2: Dictionary = Prologue.FIGHTS.knight_aura
	_story("third_wave", func():
		_fight(w3.place, _for_party(w3.foes), w3.guests, func():
			_breathe(1.0, true)
			company.party.leader().heal(company.party.leader().max_hp())      # the leader has to face him standing
			_story("knight_comes", func():
				_fight(k.place, k.foes, k.guests, func():
					_story("knight_rises", func():
						_breathe(0.4, true)         # hope gives them a second wind
						_fight(k2.place, k2.foes, k2.guests, func():
							_story("the_fall", _after_the_fall))), 0.0, Callable(), 1.0, true)), 0.0, Callable(), 1.0, true))


# The morning again: nothing of that night has happened to anybody's body or pack. Only the
# leader remembers, and carries it.
func _after_the_fall() -> void:
	company.flags.erase("guest_hp")
	company.flags.erase("fallen")
	company.party.rest_at_hub()
	company.party.supplies = Cfg.START_SUPPLIES.duplicate()
	for c in company.party.members:
		c.mend()
		c.restore()
	company.party.leader().lose_mind(int(company.party.leader().max_mind() * 0.35))
	_stage_is("black")
	_black()


# Nothing but dark, and two who talk. Then the same morning again, and it still is not enough.
func _black() -> void:
	_story("black", func():
		_story("wake", func():
			company.flags["stage"] = "again"
			company.keep("the night of the raid")
			company.save()
			_again()))


func _again() -> void:
	var w: Dictionary = Prologue.FIGHTS.raid_3
	_story("again", func():
		_fight(w.place, _for_party(w.foes), w.guests, func():
			company.party.battle_done()
			_story("escape", func():
				_story("west_end", func():
					_breathe(0.6)
					Growth.reward(company, Growth.NEED[0])      # out of the village, alive: everybody reaches level 2 (the page opens on the road)
					company.flags["stage"] = "trek"
					company.keep("the start of the road to Morrowgard")
					company.save()
					_trek(0, -1)))))


const GOT_OUT := "We got out alive. After a night like this, nobody is who they were this morning."

# The road to the capital: the night forest, the mountain pass, the last hill.
func _trek(part: int, side: int, at := -1.0) -> void:
	var f = TrekS.new()
	_walk_screen(f, part, side, at, _trek)
	if part == 0 and not company.risen.is_empty():
		f.talk.read(f.leader, "", [GOT_OUT])
	f.done.connect(func():
		_stage_is("city")
		_city())


func _city() -> void:
	_story("city_gate", func():
		_story("capital", func():
			company.flags["niamh_here"] = false
			_breathe(1.0)
			_stage_is("act1")
			_streets(0, -1)))


# Morrowgard, street by street. The company screen opens from anywhere in it.
# The first time in the castle court, the queen speaks from its steps.
var _moment := ""                   # the city remembers the next thing we do there under this name (company.keep)
func _streets(part: int, side: int, at := -1.0, words := "") -> void:
	if part == CityS.City.CASTLE and not company.flags.get("queen", false):
		_story("queen_speaks", func():
			company.flags["queen"] = true
			_streets(part, side, 236.0))
		return
	if part == CityS.City.CASTLE and Missions.letter(company):
		_story("m_hall_visit", func():
			company.flags["hall"] = true
			_streets(part, side, 236.0))
		return
	company.flags["street"] = part
	for who in company.party.all_back():
		words = (words + " " if words != "" else "") + "%s was waiting for us at the gate." % who
	if company.flags.get("on_map", true):      # we have just come in by the gate
		_moment = "the day you came to Morrowgard"
	company.flags["on_map"] = false
	if _moment != "":
		company.keep(_moment)
		_moment = ""
	company.save()
	var f = CityS.new()
	_along(f, side)
	f.open(company, part, side, at)
	f.go.connect(func(d): _streets(part + d, -d))
	f.enter.connect(func(p, x): _streets(p, 1, x))
	f.out.connect(func(): _map())
	f.war_map.connect(func():               # only a look: back to this very spot, unless we set out
		var x: float = f._x(f.leader)
		_map([], func():
			company.flags["on_map"] = false
			_streets(part, 1, x)))
	f.below.connect(_descend)
	f.errand.connect(_errand)
	f.slept.connect(_night)
	f.parted.connect(func(id): _story("l_" + id, func(): _streets(part, 1)))
	f.company_wanted.connect(func(): _company_screen(f._x(f.leader)))
	if words != "":
		f.aloud(words)


# What somebody at the guild asked for: a scene, the fight, a scene. The duel is fought where they
# stand. Nobody dies for it.
const QuestsS = preload("res://scripts/data/quests.gd")
const Guild = preload("res://scripts/data/guild.gd")
var quest := {}                     # the one being fought for just now

func _errand(id: String) -> void:
	var q: Dictionary = Guild.QUESTS[id]
	var duel: bool = q.get("solo", false)
	var who = company.party.leader()
	var had := {"hp": who.hp, "stamina": who.stamina, "magic": who.magic, "mind": who.mind}
	var wounds: Dictionary = who.injuries.duplicate()
	var home := func(won: bool):
		quest = {}
		if duel:                            # they only sparred
			for k in had:
				who.set(k, had[k])
			who.injuries = wounds
		var learnt := _found
		_found = []
		var on := func():
			if q.has("at"):                 # it happened out there
				_map(company.Doubles.tell(company, ([q.home] + ([] if company.party.find(id) != null else ["%s goes ahead to the guild." % QuestsS.who(id).name]) + learnt) if won else q.fail))
				return
			_streets(CityS.City.PEOPLE[id].part, 1, CityS.City.PEOPLE[id].x - 58.0)
			if not won:
				screen.talk.open(screen.people[id], screen.name_of(id), q.fail, [], Callable())
		if won:                             # they thank us, and offer to come along
			_story("q_%s_after" % id, on)
		else:
			on.call()
	_story("q_%s_before" % id, func():
		quest = q
		_fight(q.place, q.foes.duplicate(), [q.guest] if q.has("guest") else [], func():
			if duel:
				home.call(true)
				return
			company.party.battle_done()
			_breathe(0.35)
			_found = Growth.learn(company, q.foes, maxi(Guild.MIN_LEVEL, Growth.company_level(company))) + Bounties.count(company, screen.rules.slain())
			home.call(true), 0.0, func(): home.call(false), float(q.get("fierce", 1.0))))


# A night in the room over the tavern, and breakfast.
func _night() -> void:
	var r = RestS.new()
	_show(r)
	r.done.connect(func():
		_moment = "the morning in the tavern"
		_streets(CityS.City.TAVERN, 1, 214.0)
		screen.morning())
	r.sleep(company.party)


######################################### Spoils #############################################

const Gear = preload("res://scripts/data/gear.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Bounties = preload("res://scripts/data/bounties.gd")
var _found: Array = []              # what to say about it once the mission is over

# After a won fight on the road: what counts for a bounty, sometimes something to wear, and
# the iron the demons carried. Gold comes from the bounties (scripts/data/bounties.gd).
func _spoils(foes: Array) -> Array:
	var lvl := Missions.level(company.flags.get("map_at", Missions.START))
	var words: Array = Growth.learn(company, foes, lvl)
	words += Bounties.count(company, screen.rules.slain())
	var id: String = Gear.BOSS_PRIZE if "captain" in foes else Gear.drop(company, "map", _dice, lvl)
	if id != "":
		company.stash.append(id)
		words.append("Found: %s. It is in the bag." % Gear.ITEMS[id].name)
	var n := Gear.iron_on(foes, _dice)
	if n > 0:
		company.iron += n
		words.append("Demon iron: %d." % n)
	return words


######################################### The Abyss ##########################################

var _dice := RandomNumberGenerator.new()

func _descend() -> void:
	company.keep("the gate of the Abyss, before you went down")
	Laby.begin(company)
	_dice.randomize()
	var met := "lab_adv%d" % Laby.ULRIC
	if company.flags.get("ulric", false) or company.flags.get("lab_mulu", false) or met in company.flags.get("met", []):
		_below(Laby.START, -1, 320.0, ["Mind the last step."])
		return
	_story("q_ulric_asks", func():       # the first time: he runs up to us and asks. After a "Not now" he can be asked again.
		company.flags["met"] = company.flags.get("met", []) + [met]
		var yes: bool = int(company.flags.ulric_said) == 0
		company.flags.erase("ulric_said")
		if yes:
			company.flags["ulric"] = true
		_below(Laby.START, -1, 320.0, ["In the quest book: The lost expedition."] if yes else ["Ulric Stone stays by the stair."]))


# After the rescue Ulric Stone waits at the foot of the stair up: he and Mulu, or only he if she did not come along.
func _ulric_scene(then: Callable) -> void:
	company.flags["ulric_told"] = true
	company.flags["ulric"] = true
	company.party.all_back()             # (Mulu, above all)
	_story("q_ulric_mulu" if company.party.find("mulu") in company.party.living() else "q_ulric_alone", then)


# Mulu is found (and not lost again), and Ulric does not know what became of her.
func _ulric_waits() -> bool:
	var mulu = company.party.find("mulu")
	return company.flags.get("lab_mulu", false) and not company.flags.get("ulric_told", false) and not company.is_ash("mulu") and (mulu == null or mulu.alive())


# Out of the Abyss on our own feet. The Unbound Tome's short way up ends at the same stair.
func _way_up(then: Callable) -> void:
	if _ulric_waits():
		_ulric_scene(then)
	else:
		then.call()


# One square of the Abyss. words: what has just happened.
func _below(cell: int, side: int, at := -1.0, words := []) -> void:
	if cell == Laby.START and _ulric_waits() and Laby.waiting(company, cell).is_empty():
		_ulric_scene(func(): _below(cell, side, at, words))
		return
	var l: Dictionary = Laby.run(company)
	if cell != l.cell and Laby.waiting(company, l.cell).is_empty():      # the last safe room: a retreat leads back there
		l["safe"] = [l.cell, -side if at < 0.0 else -1, -1.0 if at < 0.0 else 320.0]
	var notes: Array = [] if cell == Laby.run(company).cell and cell in Laby.seen(company) else Laby.step(company, cell, _dice)
	company.save()
	var f = LabyS.new()
	_along(f, side)
	f.open(company, cell, side, at)
	f.needs.say(words + notes)
	f.stepped.connect(func(c, s, x): _welcome(Laby.room(cell)[0], func(): _below(c, s, x)))
	f.fight.connect(func(foes): _lab_fight(cell, side, f._x(f.leader), foes, f.from_left()))
	f.out.connect(func(): _way_up(func(): _back_up(true, "We're out, and the air is fresh again. We found %s gold%s" % ["%d", ", and everyone is alive." if company.party.the_dead().is_empty() else ". Now we have to carry our dead to the cathedral."])))
	f.lifted.connect(func(): _way_up(func():
		var paid: Array = Laby.PAID[cell]
		var first: bool = not company.flags.get(paid[0], false)
		company.flags[paid[0]] = true
		company.gold += int(paid[1]) if first else 0
		var learnt: Array = Growth.reward(company, paid[2]) if first else []
		_back_up(true, "One more step, and there is the sky. We bring back %d gold from the bag" + (", and %d from the Unbound Tome for the news." % paid[1] if first else ".") + "".join(learnt.map(func(w): return " " + w)))))


func _lab_fight(cell: int, side: int, x: float, foes: Array, turned := false) -> void:
	var l: Dictionary = Laby.run(company)
	var list: Array = _for_party(foes)
	var boss: String = Laby.boss(company, cell) if l.get("wander", []).is_empty() else ""
	var level: int = Laby.LEVEL[Laby.depth(cell)]
	_fight(Laby.room(cell)[0], list, Laby.guests(company, cell), func():
		l.torch = maxi(0, l.torch - screen.rules.eaten)
		if screen.rules.snuffed:
			l.torch = 0
		Laby.beaten(company, list)
		var paper: Array = Bounties.count(company, screen.rules.slain())
		var id := Gear.drop(company, "lab", _dice, level)
		if id != "" and boss == "":
			l.gear.append(id)
		var left: String = Gear.ITEMS[id].name if id != "" and boss == "" else (Gear.ITEMS[Laby.PRIZES[cell]].name if boss != "" else "")
		company.party.battle_done()
		var learnt: Array = Growth.learn(company, list + screen.rules.came, level)
		_breathe(Laby.BREATH)
		if boss == "mother":
			company.flags.merge({"lab_mother": true, "lab_gate": true}, true)
		elif boss != "":
			company.flags["lab_two"] = true
		var found: bool = boss == "unremembered" and not company.flags.get("lab_mulu", false)      # old saves already have her
		var thanks: Array = []
		if found:
			company.flags["lab_mulu"] = true
			thanks = Growth.reward(company, Laby.RESCUE)
		_below(cell, side, x, (["They left something behind: %s. It goes into the bag." % left] if left != "" else ["It is quiet again."]) + paper + learnt.slice(1) + (["The torch has gone out. Light another one."] if l.torch == 0 else []))
		if "swallower" in list:
			screen.other_arm()
		elif boss == "mother":
			if not company.flags.get("lab_mulu", false):
				screen.empty_nest()
		elif boss != "":
			screen.last_words(screen.rescue.bind(thanks) if found else Callable()), 0.0, _map, 1.0, false, turned)


# Out by the hands. Only what is carried out counts.
func _back_up(with_bag: bool, words: String) -> void:
	var gold := Laby.leave(company, with_bag)
	_streets(CityS.City.STREETS - 1, 1, 326.0, words % gold if "%d" in words else words)


######################################### War Map ############################################

# The Borderlands. words: what has just happened, said once at the top.
# home = where "Back to the city" leads, when the map was opened inside it.
func _map(words := [], home := Callable()) -> void:
	company.flags["on_map"] = true
	if company.party.runaways().any(func(c): return c.away == c.READY):
		_welcome(Missions.NODES[company.flags.get("map_at", Missions.START)].place, func(): _map(words, home))
		return
	company.save()
	var m = MapS.new()
	m.home = home
	_show(m)
	m.city.connect(func():
		if m.home.is_valid():
			m.home.call()
			return
		company.party.rest_from_road()
		_streets(0, -1))
	m.arrived.connect(_mission)
	m.quest.connect(_errand)
	m.meet.connect(func(who):
		_story("r_" + who, func(): _map(Meetings.settle(company, who))))
	m.ambush.connect(func(foes):
		_fight("forest_road", _for_party(foes), [], func():
			company.party.battle_done()
			_breathe(0.2)
			_map(["They were waiting for us, but we drove them off."] + _spoils(foes)), 0.0, _map))
	m.hunt.connect(func(foes, place):
		_fight(place, _for_party(foes), [], func():
			company.party.battle_done()
			_breathe(0.2)
			_map(["The hunt went well."] + _spoils(foes)), 0.0, _map))
	m.night_attack.connect(func(foes, place):
		_fight(Camp.picture(place), _for_party(foes), [], func():
			company.party.battle_done()
			_breathe(0.2)
			_map(["They came in the night. They will not come again."] + _spoils(foes)), 0.0, _map))
	m.company_wanted.connect(func(): _company_screen())
	m.open(company, words)


# One place: the scene and the choice, the fight (or fights), the scene after it, and the reward.
func _mission(id: String) -> void:
	if id == "ashford" and Missions.burns(company):
		id = Missions.LAST
	var fl: Dictionary = company.flags
	fl.erase("guest_hp")                 # who joins us here comes rested
	fl["lit"] = false
	if Missions.NODES[id].get("dark", false):
		if int(company.party.supplies.torches) > 0:
			company.party.supplies.torches = int(company.party.supplies.torches) - 1
			fl["lit"] = true
		else:
			for c in company.party.living():
				c.lose_mind(Missions.BLIND)
	_story("m_%s_before" % id, func():
		var way: Dictionary = Missions.TALES[id].ways[int(fl.way)]
		var left: Dictionary = company.party.supplies
		for k in way.get("cost", {}):
			left[k] = maxi(0, int(left[k]) - int(way.cost[k]))
		company.party.ease_need("tiredness", -float(way.get("tired", 0.0)))
		_mission_fight(id, way, Missions.fights(company, id, int(fl.way))))


func _mission_fight(id: String, way: Dictionary, list: Array) -> void:
	if list[0].is_empty():               # our own people: nobody fights
		_story("m_%s_after" % id, func(): _mission_won(id, way))
		return
	var help: Array = Missions.help(company, id, list[0])
	var first: bool = list.size() == Missions.fights(company, id, int(company.flags.way)).size()
	_fight(Missions.picture(id, first, list[0]), _for_party(list[0]), help, func():
		company.party.battle_done()
		_breathe(Missions.rest(company, id, list.size()), list.size() > 1)
		_found += _spoils(list[0])
		var at: String = Missions.picture(id, first, list[0])
		if list.size() > 1:                # the Raid Captain himself, his master, or deeper into the mine
			var calm := way.duplicate()
			calm.erase("hurt")               # what we prepared only helps in the first fight
			var then := func(): _mission_fight(id, calm, list.slice(1))
			var next: String = Missions.between(id, list.size() - 1, int(company.flags.way))
			_welcome(at, func(): _chapters(id, Missions.Ashford.AFTER.get(next, [next]), then))
		else:
			company.flags.erase("guest_hp")      # whoever was knocked down stands again
			_welcome(at, func(): _chapters(id, ["after"] + (["empty"] if id == Missions.BOSS else []), func(): _mission_won(id, way))),
		float(way.get("hurt", 0.0)) if not Missions.LORD in list[0] else Missions.shot(company), _map, Missions.fierce(id, list[0], not help.is_empty(), int(company.flags.get("left_out", -1)) if id == Missions.LAST else -1), list.size() > 1)


# Several scenes in a row.
func _chapters(id: String, list: Array, then: Callable) -> void:
	if list.is_empty():
		then.call()
		return
	_story("m_%s_%s" % [id, list[0]], func(): _chapters(id, list.slice(1), then))


func _mission_won(id: String, way: Dictionary) -> void:
	var fl: Dictionary = company.flags
	var n: Dictionary = Missions.NODES[id]
	var words: Array = []
	fl["map_won"] = Missions.won(company) + [id]
	if int(n.get("gold", 0)) > 0:
		words += Guild.owe(company, id, n.name, int(n.gold), 0)      # the crown pays through the guild
	if n.has("iron"):
		company.iron += int(n.iron)
		words.append("Demon iron: %d." % n.iron)
	if n.has("paper"):
		if fl.get("contract", "") in ["", n.paper]:      # also when we never took the paper: Hale pays for the work
			fl["contract"] = n.paper
			fl["contract_won"] = true
		else:
			fl["contracts_done"] = fl.get("contracts_done", []) + [n.paper]
			words += Guild.owe(company, id, n.name, int(CityS.City.CONTRACTS[n.paper].gold), 0)
		words.append("%s: done. Go to Guildmaster Hale for your pay." % n.name)
	for gain in [way.get("gain", {}), Missions.TALES[id].get("gain", {})]:
		for k in gain:
			company.party.supplies[k] = int(company.party.supplies[k]) + int(gain[k])
			words.append("Found: %d %s." % [gain[k], Cfg.SUPPLY_NAMES[k].to_lower()])
	if way.has("calm"):
		for c in company.party.living():
			c.gain_mind(int(way.calm))
		words.append("Everyone feels calmer.")
	words += Meetings.remember(company, way)
	words += _found
	_found = []
	var was := Missions.alert(company)
	fl["alert"] = clampi(was + (1 if way.get("loud", false) else -1), 0, 2)
	if way.get("loud", false):
		words.append("They heard that far away, and more demons are watching the roads now. Alert: %s." % Missions.ALERTS[fl.alert].to_lower())
	elif fl.alert < was:
		words.append("The roads are calmer now. Alert: %s." % Missions.ALERTS[fl.alert].to_lower())
	if id == Missions.BOSS:              # home is free, and Ashford burns
		Missions.scatter(company)
		fl["map_seen"] = fl.get("map_seen", []) + [Missions.LAST]
		fl["map_goal"] = Missions.LAST
		words.push_front("The demons run out of our village and out of the Dead Wood. But Ashford is burning!")
	if id == Missions.LAST:
		Missions.scatter(company)
		fl["act1_won"] = true
		_ending()
		return
	_map(words)


# The end of Act 1: home, the queen, the pass, the card. Saved after every scene, so it goes on where it was left.
func _ending() -> void:
	var fl: Dictionary = company.flags
	fl.merge({"on_map": false, "map_goal": "", "map_at": Missions.START, "map_from": Missions.START}, true)
	var part := int(fl.get("ending", 0))
	company.save()
	if part < Ending.ORDER.size():
		_story(Ending.ORDER[part], func():
			fl["ending"] = part + 1
			if part == 0:
				fl["mend_words"] = Ending.mend(company)
				Ending.join(company)
			_ending())
		return
	var card = EndCardS.new()
	_show(card)
	card.done.connect(func():
		fl["act1_ended"] = true
		company.gold += Ending.REWARD
		company.party.rest_at_hub()
		var words: Array = ["The queen gives us %d gold." % Ending.REWARD] + fl.get("mend_words", [])
		fl.erase("mend_words")
		_streets(CityS.City.CASTLE, 1, 236.0, " ".join(words) + " " + Ending.PASS))
	card.open("End of Act 1", "Ashes of Home", Ending.tally(company), "When the snow melts", "Act 2: The Sect Lands")


# What to do about a lost fight. A hungry, thirsty and tired party loses to things it could beat.
func _why_beaten(boss: bool) -> String:
	var p = company.party
	var worn: Array = []
	for n in [["hunger", "hungry"], ["thirst", "thirsty"], ["tiredness", "tired"]]:
		if p.stage(n[0]) > 0:
			worn.append(n[1])
	if not worn.is_empty():
		return "You were %s. Eat, drink and sleep before the next fight." % (worn[0] if worn.size() == 1 else ", ".join(worn.slice(0, -1)) + " and " + worn[-1])
	return "He was too strong. Come back with higher levels and better gear." if boss else "Hunting weaker demons would make you stronger."


# We ran from a fight: back to where we came from, and it costs (the blows at our backs: rules.parting_blow).
# Calm for everybody; on the map two rations and the demons are warned, in the Abyss a third of the gold in the bag.
const RAN := {"calm": 5, "rations": 2, "bag": 0.34}
const RUN_TALK := 0.4               # how often somebody says something about it (retreats.gd)
var run_talk := RUN_TALK

func _talk_after(where: String, below: bool, then: Callable) -> void:
	if randf() >= run_talk:
		then.call()
		return
	Retreats.place = where
	_story("f_%d" % Retreats.pick(company, below), then)


# Whoever ran away from a fight and has found us again: a scene for each, and then on.
func _welcome(where: String, then: Callable) -> void:
	var here: Array = company.party.runaways().filter(func(c): return c.away == c.READY)
	if here.is_empty():
		then.call()
		return
	here[0].come_back()
	Retreats.place = where
	_story("j_" + here[0].id, func(): _welcome(where, then))


func _run_from(below: bool, back: Callable, place: String) -> void:
	_found = []
	if not quest.is_empty():             # as if it was lost: they wait for us
		back.call()
		return
	company.party.battle_done()
	company.party.all_back()             # now everybody ran, and to the same place
	for c in company.party.living():
		c.lose_mind(RAN.calm)
	if not below and not company.flags.get("on_map", false):      # in the forest: they still wait on the path
		_breathe(0.35)
		if company.flags.get("stage", "") in ["forest", "trek"]:
			company.save()
		if place == FIRST.place:             # the first fight: "Are you all right?" (prologue.gd, regroup)
			_story("b_" + place, back)
			return
		_talk_after(place, false, func():
			back.call()
			if screen.get("needs") != null:
				screen.needs.say(["We got away, but they are still there."]))
		return
	if below:
		var l: Dictionary = Laby.run(company)
		var fell := int(ceilf(l.bag * RAN.bag))
		l.bag -= fell
		l.since = 0                          # nothing else finds us at once
		var to: Array = l.get("safe", [])
		if to.is_empty() or int(to[0]) == int(l.cell) or not Laby.waiting(company, int(to[0])).is_empty():
			to = [Laby.START, -1, 320.0]
		_talk_after(Laby.room(int(to[0]))[0], true, func():
			_below(int(to[0]), int(to[1]), float(to[2]), ["We ran back to the last safe room." + (" %d gold fell out of the bag." % fell if fell > 0 else "")]))
		return
	company.flags["map_at"] = company.flags.get("map_from", Missions.START)
	company.flags["map_goal"] = ""
	var lost := mini(RAN.rations, int(company.party.supplies.rations))
	company.party.supplies.rations = int(company.party.supplies.rations) - lost
	company.flags["alert"] = mini(2, Missions.alert(company) + 1)
	var words := ["We got away" + (", but we dropped %d ration%s." % [lost, "" if lost == 1 else "s"] if lost > 0 else "."), "The demons are warned. Alert: %s." % Missions.ALERTS[company.flags.alert].to_lower()]
	_talk_after(Missions.NODES[company.flags.map_at].place, false, func(): _map(words))


# Where the leader fell, a talk if somebody has been counting (deaths.gd), and the choice: the same fight
# again, or a safer place: the day that was kept (company.keep). Before the first death there is no such day, and it is
# simply where the game was last saved.
func _dead(place: String, again: Callable) -> void:
	var early: bool = company.flags.get("stage", "") in Deaths.BEFORE
	var n: int = 0 if early else company.count_death()
	var why := _why_beaten(company.flags.get("map_at", "") in [Missions.BOSS, Missions.LAST])
	Deaths.place = place
	var choose := func():
		var list: Array = [{"text": "Go back in time and fight again"}]
		var saved = CompanyS.load_saved() if early else null
		if saved != null:
			list.append({"text": "Go back in time to a safer place"})
		elif not early and not company.kept.is_empty():
			list.append({"text": "Go back in time to a safer place:  %s" % company.kept.when})
		menu.open("You are dead", "It must not end here." if early else "Deaths: %d. %s\nThe safer place undoes everything since that day. Only you will remember it." % [n, why], list, func(r):
			if r[0] == 0:
				again.call()
			elif early:
				if company.flags.has("lessons"):      # what the player learned stays learned
					saved.flags["lessons"] = company.flags.lessons.duplicate()
				company = saved
				_resume()
			else:
				_go_back())
	_story("d_dead", func():
		var who := Deaths.who_waits(n)
		if who == "":
			choose.call()
		else:
			_story(who, choose))


func _go_back() -> void:
	quest = {}
	_found = []
	company = company.gone_back()
	company.save()
	_resume()
	if screen.get("needs") != null:
		screen.needs.say(["It is that day again. Only you remember."])


# Someone who fights alone meets one demon fewer.
var _asked: Array = []              # the foes before that: experience counts all of them

func _for_party(foes: Array) -> Array:
	_asked = foes
	return foes.slice(0, foes.size() - 1) if company.party.living().size() == 1 and foes.size() > 1 else foes.duplicate()


func _story(id: String, then: Callable) -> void:
	var s = StoryS.new()
	_show(s)
	s.done.connect(then)
	s.play(company, id)


# A battle. If the leader falls it is lost (_dead); the party is only changed by a win or a retreat.
# back: where a retreat leads (none = we catch our breath, and they come again).
# turned: they stand on the left and we on the right, as we saw them in the room.
# more: another wave of the same fight follows, so whoever is down stays down until the last one.
const FIRST := {"place": "forest_deep", "hp": 1.6, "alone": 3.6, "atk": 0.6, "mild": 2}      # the fight with the lessons in it: about ten turns, alone or with friends

func _fight(place: String, foes: Array, guests: Array, then: Callable, hurt := 0.0, back := Callable(), fierce := 1.0, more := false, turned := false) -> void:
	var had: Dictionary = company.party.supplies.duplicate()
	var felt: Dictionary = company.party.needs.duplicate()
	var below: bool = company.flags.get("lab", {}).get("on", false)
	var b = FightS.new()
	b.more = more
	b.turned = turned
	b.teach = Lessons.due(company)
	_show(b)
	b.ended.connect(func(r):
		if screen != b:                      # another company was loaded meanwhile
			return
		if r == "won" or b.rules.doomed:     # the black knight is meant to win
			_remember(b.rules, more)
			company.flags.erase("edge")        # sharpened weapons last one battle
			then.call()
			return
		if r == "fled":                      # what was used is used, and every wound is real
			_remember(b.rules)
			company.flags.erase("edge")
			_run_from(below, back if back.is_valid() else func(): _fight(place, foes, guests, then, 0.0, back, fierce, more, turned), place)
			return
		if foes == Prologue.FIGHTS.knight.foes:      # he never had to kneel: no second try, straight to the two in the dark
			_remember(b.rules)
			company.flags.erase("edge")
			_after_the_fall()
			return
		company.party.supplies = had
		company.party.needs = felt
		if quest.get("solo", false):         # they only sparred
			back.call()
			return
		var those: Array = b.rules.living(true) if not b.rules.living(true).is_empty() else b.rules.units.filter(func(u): return u.foe)
		Deaths.foe = those.reduce(func(x, u): return u if u.max_hp > x.max_hp else x).id
		_dead(place, func(): _fight(place, foes, guests, then, hurt, back, fierce, more, turned)))
	var tough: float = Skills.PROLOGUE_EASE
	if below:
		tough = Skills.MAP_EASE * Laby.strength(int(company.flags.lab.cell))
	elif not quest.is_empty():
		tough = Skills.MAP_EASE * Growth.toughness(company.party.leader().level if quest.get("solo", false) else maxi(Guild.MIN_LEVEL, Growth.company_level(company)))
	elif company.flags.get("on_map", false):
		tough = Skills.MAP_EASE * Growth.toughness(Missions.level(company.flags.get("map_at", Missions.START)))
	b.fight(company, place, foes, guests, tough * fierce, quest.get("solo", false))
	b.rules.hold = int(quest.get("hold", 0))
	if b.teach != null and not b.teach.knows("cure"):      # what ailments are, and how to end one
		b.may_ail = true
		b.rules.opens = true
		company.party.supplies.bandages = maxi(1, int(company.party.supplies.bandages))
	if place == FIRST.place and b.teach != null and b.teach.busy():      # time to learn: they stand longer, and hit softly
		for u in b.rules.living(true):
			u.max_hp = int(u.max_hp * (FIRST.hp + FIRST.alone / b.rules.living(false).size()))
			u.hp = u.max_hp
			u.atk *= FIRST.atk
		b.rules.mild = FIRST.mild
		b.rules.sure_flasks = true
	if below:                               # as _lab_fight, _errand and _spoils will count it
		var deep: int = Laby.LEVEL[Laby.depth(int(company.flags.lab.cell))]
		b.rising = func(): return Growth.rising(company, foes + b.rules.came, deep)
		b.taught = func(): return Growth.taught(company, foes + b.rules.came, deep)
	elif not quest.is_empty():
		if not quest.get("solo", false):
			b.rising = Growth.rising.bind(company, quest.foes, maxi(Guild.MIN_LEVEL, Growth.company_level(company)))
			b.taught = Growth.taught.bind(company, quest.foes, maxi(Guild.MIN_LEVEL, Growth.company_level(company)))
	elif company.flags.get("on_map", false):
		b.rising = Growth.rising.bind(company, _asked, Missions.level(company.flags.get("map_at", Missions.START)))
		b.taught = Growth.taught.bind(company, _asked, Missions.level(company.flags.get("map_at", Missions.START)))
	b.rules.gentle = not below and quest.is_empty() and not company.flags.get("on_map", false)
	if company.flags.get("on_map", false) and not below:
		b.rules.cheer = Cfg.MIND_GAIN.war_victory
		b.rules.war = Cfg.WAR_DREAD
	for u in b.rules.living(true):
		u.max_hp = int(u.max_hp * float(quest.get("tough", 1.0)))
		u.hp = u.max_hp
	if below:                               # by torchlight, or without it
		b.rules.cheer = Cfg.MIND_GAIN.lab_victory
		b.rules.lit = int(company.flags.lab.torch) > 0
		b.rules.snuffed = not b.rules.lit
		if Laby.boss(company, int(company.flags.lab.cell)) == "" or not Laby.run(company).get("wander", []).is_empty():
			b.rules.prowlers = Laby.PROWLERS[Laby.depth(int(company.flags.lab.cell))]
		b.stage.modulate = Color.WHITE.lerp(b.DARK, (1.0 - Laby.left(company)) * b.DIMS) if b.rules.lit else b.DARK
	b.rules.mortal = (below or company.flags.get("on_map", false)) and quest.is_empty()
	for u in b.rules.living(false):
		u.atk *= 1.0 + float(company.flags.get("edge", 0.0))
	for u in b.rules.living(true):
		u.hp -= int(u.max_hp * hurt)
	for u in b.rules.living(false):
		if u.id in HELPERS and u.who == null:      # they bring their wounds along from the last fight
			u.hp = clampi(int(company.flags.get("guest_hp", u.max_hp)), 0, u.max_hp)
			if u.hp <= 0:
				b.node_of(u).fall().custom_step(9.0)


# Who was knocked down (story scenes read it), and how the helper came out of it.
const HELPERS := ["niamh", "saintess", "tomas"]
func _remember(rules, more := false) -> void:
	company.flags["fallen"] = rules.fallen().map(func(u): return "leader" if rules._leads(u) else u.id)
	for u in rules.units:
		if u.id in HELPERS and u.who == null:
			company.flags["guest_hp"] = maxi(0 if more else 1, u.hp)
			company.flags["guest_max"] = u.max_hp


const UP := 0.25                    # someone pulled back to their feet has at least this much

# A moment to catch breath: part of what is missing comes back (1 = all of it).
# still: the fight goes on, so whoever is on the ground stays there. Else everybody gets up.
func _breathe(part: float, still := false) -> void:
	if company.flags.has("guest_hp") and not (still and int(company.flags.guest_hp) <= 0):
		var full: int = int(company.flags.get("guest_max", Skills.GUESTS.niamh.hp))
		company.flags["guest_hp"] = int(company.flags.guest_hp) + int(ceil((full - int(company.flags.guest_hp)) * (part if int(company.flags.guest_hp) > 0 else maxf(part, UP))))
	for c in company.party.members:
		if still and c.hp <= 0:
			continue
		c.heal(int(ceil((c.max_hp() - c.hp) * (part if c.hp > 0 else maxf(part, UP)))))
		c.stamina += int(ceil((c.max_stamina() - c.stamina) * maxf(part, 0.6)))
		c.magic += int(ceil((c.max_magic() - c.magic) * maxf(part, 0.6)))


# From the city, Esc goes back to the same spot in the street; L shows every place of the act.
func _company_screen(at := -1.0) -> void:
	var r = RosterS.new()
	_show(r)
	r.setup(company)
	r.look.connect(func(): _battle_look(0))
	r.parted.connect(func(id): _story("l_" + id, func(): _company_screen(at)))
	r.set_out.connect(func():
		if company.flags.get("on_map", false):
			_map()
		elif company.flags.get("stage", "") == "act1":
			_streets(int(company.flags.get("street", 0)), -1, at)
		else:
			_battle_look(0))


# The look of a battle, with the real party (the rules come next). Esc returns to the company.
func _battle_look(place: int) -> void:
	var p = company.party
	var list: Array = []
	for row in ["front", "back"]:
		for c in p.in_row(row, false):
			list.append({"file": c.look(), "back": row == "back"})
	var b = BattleS.new()
	_show(b)
	b.setup(Cfg.BATTLE_ACT1[place], list, Cfg.BATTLE_TEST_FOES)
	b.left.connect(func(): _company_screen())
	b.go.connect(func(d): _battle_look(posmod(place + d, Cfg.BATTLE_ACT1.size())))
