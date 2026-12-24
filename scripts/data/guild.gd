extends RefCounted
# People of the Adventurers' Guild: who asks for something before they join.
# They stand where they work, all over the city (scripts/data/city.gd, PEOPLE); names, classes and first words are in
# Cfg.CANDIDATES (same id). Run by city_scene.gd (talk) and main.gd (_errand).
#
# Nobody is hired for gold. Bai Lian, Hiraya, Brigid and Dawit stay in Cfg.CANDIDATES, for later.
#
# QUESTS  id -> xp (for the whole company, beside the fight),
#         at (where it happens: once accepted they wait there on the war map, and nothing
#         happens before the company travels to them; without it, it starts at once),
#         after (a place on the war map that must be won first), and what is said:
#         early (before that)  ask  yes (the answer)  fail  won, and the fight itself:
#         place  foes  hold (the rounds to last)  solo (the leader alone)  guest  tough (x their health)  fierce (x all their strength)
# SCENES  played by story_scene.gd as "q_<id>_before" and "q_<id>_after" (steps: see prologue.gd)

const Laby = preload("res://scripts/data/labyrinth.gd")
const DIR := "res://assets/sprites/characters/"
const MIN_LEVEL := 2                # the demons at the bridge are never weaker than this


const QUESTS := {
	# played in the Abyss itself (labyrinth.gd, ARM): he comes along until the slime is found
	"feldor": {"xp": 90, "after": "", "at": "abyss", "deep": true, "note": "Anurak waits on the first stair of the Abyss",
		"early": ["Do you see those giant stone hands? Everybody asks me what they are. I tell them that they are hands.", "I only want to know if one of them wears a ring. A ring that size! I would never have to work again."],
		"ask": ["Anurak, Lamplighter. I walk in front and carry the light, and the crew behind me pays by the trip. I have been down there two hundred times, and I still could not tell you what it is.", "I have a small problem. A slime on the first floor has swallowed my arm. This is the new one. The arm is not the problem.",
			"My ring was on it. Silver, with my grandmother's name inside. Come down with me and get it back, and I will carry your light for nothing."],
		"yes": "Let's find your ring.",
		"go": ["Good. I will wait on the first stair. Follow the wet marks to the west, slimes never clean up after themselves."],
		"won": ["There it is. Silver, and not a scratch on it."]},
	"tomas": {"xp": 100, "after": "", "at": "bridge", "card": "Stand with Tekle", "note": "Tekle waits at the stone bridge",
		"go": ["Then I'll go ahead. Meet me at the old stone bridge, past the border camp, and bring medicine if you have any."],
		"ask": ["I'm Tekle, son of Haile. My people are walking here over the old stone bridge. There are forty of them, and most are wounded or old.", "The War clan will see them. I'm going to stand on that bridge until the last cart is across, but I can't do it alone. Will you stand with me?"],
		"yes": "We'll hold it with you.",
		"fail": ["We had to fall back, but the carts turned around in time.", "Tekle stays at the bridge. We can try again."],
		"home": "Tekle's people are safe. He is waiting for us at the guild.",
		"won": ["Forty people are eating soup tonight because of you. I counted them twice.", "A wall is only as good as what stands behind it. I'd like to stand in front of you."],
		"place": "stone_bridge", "foes": ["orc", "goblin", "orc", "hound"], "hold": 5, "tough": 1.5, "fierce": 1.7, "guest": "tomas"},
	"yue": {"xp": 60, "after": "",
		"ask": ["I am Shi Yue. Everybody in the guild has asked me to join them, and I have told them all the same thing.", "Beat me first. Here in the yard, only you and me. If you are still standing after four rounds, I will listen to you."],
		"yes": "Then let's begin.",
		"fail": ["You fell well. Most people fall badly. Drink some water, and come back when you want to try again."],
		"won": ["Nobody has stood that long since my teacher. You know when to strike and when to wait.", "I said I would listen. So ask me."],
		"place": "city_guild", "foes": ["yue"], "hold": 4, "fierce": 2.6, "solo": true},
}

const SCENES := {
	"q_tomas_before": {"place": "stone_bridge",
		"cast": {"tomas": {"file": DIR + "roster/shieldbearer_m.png", "name": "Tekle", "x": 330.0},
			"old": {"file": DIR + "city/dwarf_b.png", "name": "Old Gebre", "x": 470.0, "left": true}},
		"steps": [["wait", 0.5], ["say", "old", ["Tekle! You came back for us!"]], ["say", "tomas", ["I said I would. Keep the carts moving, and don't look behind you."]],
			["run", {"old": -160.0}, 2.4], ["shake", 3.0],
			["say", "leader", ["I can hear them on the road. How long do the carts need?"]], ["say", "tomas", ["Five rounds of a good fight. We don't have to beat them. We only have to stay on our feet."]], ["dark", 0.5]]},
	"q_tomas_after": {"place": "stone_bridge",
		"cast": {"tomas": {"file": DIR + "roster/shieldbearer_m.png", "name": "Tekle", "x": 330.0},
			"ser": {"file": DIR + "city/guard_e.png", "name": "Bridge warden Tolly", "x": 430.0, "left": true}},
		"steps": [["wait", 0.6], ["say", "ser", ["That was the last cart! They're across, all of them! And the demons are pulling back."]],
			["say", "tomas", ["My hall fell because nobody held the gate. I've thought about that every night.", "Tonight I'll sleep."]], ["dark", 0.8]]},
	"q_yue_before": {"place": "city_guild",
		"cast": {"yue": {"file": DIR + "roster/monk_f.png", "name": "Shi Yue", "x": 420.0, "left": true}},
		"alone": true,
		"steps": [["wait", 0.5], ["say", "yue", ["No tricks, and no friends. I will not hurt you more than I must.", "Watch my shoulders, not my hands. Begin!"]], ["dark", 0.4]]},
}


static func done(company, id: String) -> bool:
	return id in company.flags.get("guild", [])


static func ready(company, id: String) -> bool:
	if QUESTS[id].get("deep", false) and not Laby.ready(company):
		return false
	var a: String = QUESTS[id].after
	return a == "" or a in company.flags.get("map_won", [])


# Accepted, and waiting for the company out there.
static func open_(company) -> Array:
	return company.flags.get("guild_on", []).filter(func(id): return not done(company, id))


# Who waits at this place ("" = nobody).
static func at(company, place: String) -> String:
	for id in open_(company):
		if QUESTS[id].at == place:
			return id
	return ""


static func scene(id: String, party: Dictionary) -> Dictionary:
	var d: Dictionary = SCENES[id].duplicate(true)
	var cast := {"leader": party.leader.duplicate()} if d.get("alone", false) else party.duplicate(true)
	cast.merge(d.cast)
	return {"place": d.place, "crowd": "" if d.get("alone", false) else d.place, "cast": cast, "steps": d.steps}
