extends SceneTree
# Sound: every file loads, every scene, effect, monster and skill has its sound, music changes and volumes keep.
const Sound = preload("res://scripts/core/sound.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Effects = preload("res://scripts/battle/effects.gd")
var checks := 0
var fails := 0


func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		fails += 1
		print("FAIL: ", what)


func _initialize() -> void:
	_go()


func _go() -> void:
	var m = Sound.me()
	await process_frame
	await process_frame
	ok(m.is_inside_tree(), "the player is in the tree")
	ok(m._made.size() >= 60, "all sounds are found: %d" % m._made.size())
	for n in m._made:
		for f in m._made[n]:
			var s = load(f)
			ok(s is AudioStreamOggVorbis and s.get_length() > 0.05 and s.get_length() < 4.0, "loads: " + f)
	for p in Sound.PLACES.values():
		for k in [["music", p[0]], ["places", p[1]]]:
			ok(k[1] == "" or load(Sound.DIR + k[0] + "/" + k[1] + ".ogg") is AudioStreamOggVorbis, "%s %s" % k)
		ok(Sound.ECHO.has(p[2]), "echo " + p[2])
	for n in Cfg.BATTLE_SCENES:
		ok(Sound._longest(Sound.PLACES, n) != "" or n in ["border_camp", "queens_fields", "long_field", "stone_bridge", "frontier_fort", "raider_depot", "roadside_chapel"], "a scene without its own sound: " + n)
	for k in Effects.L.PIECES.keys() + Effects.STRIPS.keys():
		ok(Sound._longest(Sound.PIECES, k) != "", "no sound for the effect " + k)
	for v in Sound.PIECES.values() + Sound.MOVES.values() + Sound.ACTS.values().map(func(a): return a[0]) + Sound.ACTS.values().map(func(a): return a[1]):
		ok(v == "" or m._made.has(v), "sound " + v)
	for t in Sound.THROATS.values():
		ok(t[0] == "" or m._made.has("voice_" + t[0]), "voice " + t[0])
	for id in Skills.FOES:
		ok(Sound._longest(Sound.THROATS, Skills.FOES[id].file.get_file()) != "", "a monster without a voice: " + id)
	var known: Array = Skills.FOE_MOVES.values().map(func(x): return x.name)
	for n in Sound.MOVES:
		ok(n in known, "no skill is called " + n)
	# every skill, item and speaker
	for cls in Skills.SKILLS:
		for s in Skills.SKILLS[cls]:
			ok(Sound.ACTS.has(s.name) and Sound.ACTS[s.name] != ["", ""], "a skill without its own sound: " + s.name)
	# every weapon sounds like what it is, and a miss like a miss
	for id in Effects.L.ATTACKS:
		ok(Sound.ACTS.has("attack:" + id) or id in ["imp", "snuffer"], "a fighter without a weapon's sound: " + id)
	for id in Skills.FOES:
		ok(not Skills.FOES[id].has("heavy") or (Sound.ACTS.has("heavy:" + id) and Sound.ACTS.has("rears:" + id)), "no sound for the great blow of " + id)
	for x in Skills.FOE_MOVES.values():
		ok(Sound.ACTS.has(x.name) or Sound.MOVES.has(x.name), "a monster's skill without a sound: " + x.name)
	for v in Sound.AIR:
		ok(m._made.has(v) and m._made.has(Sound.AIR[v]), "a miss: " + v)
	Sound.log_on = true
	for q in [["attack:oathsworn", true, "slash"], ["attack:oathsworn", false, "swing"], ["attack:tidespear", true, "stab"], ["attack:rat", true, "rat_paw"], ["Filthy claws", true, "rat_paw"], ["heavy:captain", false, "swing_heavy"], ["Fire flask", false, "glass_fire"]]:
		Sound.heard.clear()
		m._when.clear()
		Sound.act(q[0], 100.0)
		Sound.landed(100.0, q[1])
		ok(Sound.heard[-1] == q[2], "%s: %s" % [q, Sound.heard])
		Sound.done()
	Sound.heard.clear()
	Sound.log_on = false
	for k in Skills.ITEMS:
		ok(Sound.ACTS.has(k), "an item without a sound: " + k)
	for cls in Cfg.CLASSES:
		for sex in ["m", "f"]:
			var t: Array = Sound.talker("res://assets/sprites/characters/roster/%s_%s.png" % [cls, sex], "Kent")
			ok(t[0].ends_with(sex) and m._made.has(Sound.NOTES[t[0].get_slice("_", 0)]), "%s %s has a voice" % [cls, sex])
	for t in Sound.TALKERS.values():
		if t[0] in Sound.SLOW:
			ok(m._made.has("say_" + t[0]) and m._made["say_" + t[0]].size() == 6, "voice " + t[0])
		else:
			ok(m._made[Sound.NOTES[t[0].get_slice("_", 0)]].size() == 15 and Sound.usual(t) >= 1 and Sound.usual(t) <= 12, "notes of %s: %d" % [t[0], Sound.usual(t)])
	ok(m._made.note_lute[10].ends_with("_10.ogg"), "the notes are in order")
	ok(not ["hurt_m", "hurt_f", "die_m", "die_f"].any(func(w): return m._made.has(w)), "nobody grunts or cries")
	Sound.log_on = true
	Sound.act("Dawnlight", 100.0)
	Sound.piece("rise_gold_front", 100.0)
	ok(Sound.heard == ["holy_heal"], "a prayer is only the prayer: %s" % [Sound.heard])
	Sound.piece("burst_blood", 100.0)
	ok(Sound.heard[-1] == "hit_flesh", "but blood is still blood")
	Sound.piece("burst_blood", 100.0)
	ok(Sound.heard.size() == 2, "one sound as it begins and one as it lands")
	Sound.done()
	Sound.heard.clear()
	Sound.act("a plain blow", 100.0)
	for k in ["slash", "burst_steel", "burst_blood", "ring"]:
		Sound.piece(k, 100.0)
	ok(Sound.heard.size() == Sound.PER_ACT, "never more than two for one action: %s" % [Sound.heard])
	Sound.done()
	# the background is silent in a fight, also when the next begins before the last is gone
	var one := Node.new()
	var two := Node.new()
	Sound.fight(one, true)
	Sound.fight(two, true)
	Sound.fight(one, false)
	await create_timer(1.8).timeout
	ok(m._still < -45.0, "no background in a fight")
	Sound.fight(two, false)
	await create_timer(1.8).timeout
	ok(m._still > -1.0, "and it comes back")
	one.free()
	two.free()
	# somebody talks, a sign does not
	var d = load("res://scripts/ui/dialogue.gd").new()
	root.add_child(d)
	var who = load("res://scripts/battle/fighter.gd").new()
	who.file = "res://assets/sprites/characters/story/niamh_prologue.png"
	root.add_child(who)
	who.set_process(false)
	Sound.heard.clear()
	d.set_process(false)
	d.open(who, "Niamh", ["I carry the last seed. Will you help me?"], [], Callable())
	for i in 200:
		d._process(1.0 / 60.0)
	var said: int = Sound.heard.count("note_flute")
	ok(said >= 5 and said <= 10, "Niamh speaks: %d" % said)
	ok(int(d.typed) == 40, "and finishes: %d" % int(d.typed))
	d.close()
	Sound.heard.clear()
	d.read(who, "A sign", ["The road to the old mine."])
	for i in 60:
		d._process(1.0 / 60.0)
	ok(not Sound.heard.any(func(h): return h.begins_with("say_") or h.begins_with("note_")), "signs are silent")
	d.close()
	ok(not Sound.talking, "the music comes back")
	Sound.log_on = false
	# music follows the place, one track at a time
	Sound.place("village_peace")
	await process_frame
	ok(m._tracks.music[0] == "home" and m._tracks.places[0] == "wind", "the village")
	Sound.place("void")
	ok(m._tracks.music[0] == "" and m._tracks.places[0] == "void", "the void has no music")
	Sound.place("city_guildhall")
	for q in [[["knight"], "village_left_burning", "knight"], [["orc", "captain"], "captains_camp", "boss"], [["mother"], "laby_nest", "boss"], [["unremembered"], "laby_cells", "boss"], [["ogre"], "long_field", "battle"], [["rat"], "laby_hall", "deep"]]:
		ok(Sound.battle_music(q[0], q[1]) == q[2], "the music of %s" % [q[0]])
	for t in ["birds", "open", "front", "wood", "home", "deep", "battle", "boss", "knight", "tavern", "church", "sad", "city", "labyrinth", "mine"]:
		ok(load(Sound.DIR + "music/" + t + ".ogg").get_length() > 40.0, "a whole piece: " + t)
	Sound.music("battle")
	ok(m._tracks.music[0] == "battle" and m._tracks.music[1].stream.loop, "a battle track, round and round")
	await create_timer(2.2).timeout
	ok(m.get_children().filter(func(c): return c is AudioStreamPlayer).size() == 2, "old tracks are gone")
	# never the same version twice in a row
	var before := -1
	for i in 6:
		m._when.clear()
		Sound.play("hit_flesh", 100.0)
		ok(m._last.hit_flesh != before, "a different version")
		before = m._last.hit_flesh
	# fear, silence, volume
	Sound.mood(1.0)
	await create_timer(1.5).timeout
	ok(m._low.cutoff_hz < 6000.0, "fear dulls the music")
	Sound.mood(0.0)
	Sound.hush(-20.0, 0.1)
	await create_timer(0.2).timeout
	ok(m._ducked < -15.0, "the music steps back")
	var was := Sound.volume("Music")
	Sound.volume("Music", 0.0)
	ok(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "music off")
	var c := ConfigFile.new()
	ok(c.load(Sound.SETTINGS) == OK and c.get_value("sound", "Music") == 0.0, "the setting is kept")
	Sound.volume("Music", was)
	# the panel
	var o = load("res://scripts/ui/options.gd").new()
	root.add_child(o)
	await process_frame
	o.toggle()
	ok(paused and o.sheet.visible, "the game waits")
	o.change(-1)
	ok(absf(Sound.volume("Music") - (was - 0.1)) < 0.01, "softer")
	o.change(1)
	o.toggle()
	ok(not paused, "and goes on")
	print("ALL PASSED (%d checks)" % checks if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
