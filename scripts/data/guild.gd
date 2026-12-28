extends RefCounted
# People of the Adventurers' Guild: who asks for something before they join.
# They stand where they work, all over the city (scripts/data/city.gd, PEOPLE); names, classes and first words are in
# Cfg.CANDIDATES (same id). Run by city_scene.gd (talk) and main.gd (_errand).
#
# Nobody is hired for gold.
#
# QUESTS  id -> name (in the quest book), xp (for the whole company, beside the fight),
#         at (where it happens: once accepted they wait there on the war map, and nothing
#         happens before the company travels to them; without it, it starts at once),
#         after (a place on the war map that must be won first), and what is said:
#         early (before that)  ask  yes (the answer)  fail, and the fight itself:
#         place  foes  hold (the rounds to last)  solo (the leader alone)  guest  tough (x their health)  fierce (x all their strength)
# SCENES  played by story_scene.gd as "q_<id>_before" and "q_<id>_after" (steps: see prologue.gd)

const Laby = preload("res://scripts/data/labyrinth.gd")
const Growth = preload("res://scripts/data/growth.gd")
const DIR := "res://assets/sprites/characters/"
const MIN_LEVEL := 2                # the demons at the bridge are never weaker than this


const QUESTS := {
	# played in the Abyss itself (labyrinth.gd, ARM): he comes along until the slime is found
	"feldor": {"name": "The Other Arm", "xp": 90, "after": "", "at": "abyss", "deep": true, "note": "Anurak waits on the first stair of the Abyss",
		"early": ["Do you see those giant stone hands? Everybody asks me what they are. I tell them that they are hands.", "I only want to know if one of them wears a ring. A ring that size! I would never have to work again."],
		"ask": ["Anurak, Lamplighter. I walk in front and carry the light, and the crew behind me pays by the trip. I have been down there two hundred times, and I still could not tell you what it is.", "I have a small problem. A slime on the first floor has swallowed my arm. This is the new one. The arm is not the problem.",
			"My ring was on it. Silver, with my grandmother's name inside. Come down with me and get it back, and I will carry your light for nothing."],
		"yes": "Let's find your ring.",
		"go": ["Good. I will wait on the first stair. Follow the wet marks to the west. Slimes never clean up after themselves."]},
	"tomas": {"name": "The Last Wall", "xp": 100, "after": "", "at": "bridge", "card": "Stand with Tekle", "note": "Tekle waits at the stone bridge",
		"go": ["Then I'll go ahead. Meet me at the old stone bridge, past the border camp, and bring medicine if you have any."],
		"ask": ["I'm Tekle Haile. My people are walking here over the old stone bridge. There are forty of them, and most are wounded or old.", "The demons will see them. I'm going to stand on that bridge until the last cart is across, but I can't do it alone. Will you stand with me?"],
		"yes": "We'll hold it with you.",
		"fail": ["We had to fall back, but the carts turned around in time.", "Tekle stays at the bridge. We can try again."],
		"home": "Tekle's people are safe.",
		"place": "stone_bridge", "foes": ["orc", "goblin", "orc", "hound"], "hold": 5, "tough": 1.5, "fierce": 1.7, "guest": "tomas"},
	"yue": {"name": "Beat Me First", "xp": 60, "after": "",
		"ask": ["I am Shi Yue. Everybody in the guild has asked me to join them, and I have told them all the same thing.", "Beat me first. Here in the yard, only you and me. If you are still standing after four rounds, I will listen to you."],
		"yes": "Then let's begin.",
		"fail": ["You fell well. Most people fall badly. Drink some water, and come back when you want to try again."],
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
			["say", "tomas", ["My hall fell because nobody held the gate. I've thought about that every night.", "Tonight I'll sleep. And forty people will eat soup because of you. I counted them twice."]], ["thanks", "tomas"],
			["offer", "tomas", ["A wall is only as good as what stands behind it. I'd like to stand in front of you. Shall I come along?"], ["Come with us, Tekle.", "Not now, Tekle."],
				["Good. Tell me where to put my shield."], ["Then I'll walk them to the city. You will find me at the guild."], 720.0], ["complete"], ["dark", 0.8]]},
	"q_yue_before": {"place": "city_guild",
		"cast": {"yue": {"file": DIR + "city/yue.png", "name": "Shi Yue", "x": 420.0, "left": true}},
		"alone": true,
		"steps": [["wait", 0.5], ["say", "yue", ["No tricks, and no friends. I will not hurt you more than I must.", "I will move one bead for every round. Four beads. Begin!"]], ["dark", 0.4]]},
	# Ulric Stone asks us to find Mulu, the first time we come down the stair (main.gd, _descend)
	"q_ulric_asks": {"place": "laby_stair",
		"cast": {"ulric": {"file": DIR + "city/adv_mercenary_a.png", "name": "Ulric Stone", "x": 760.0, "left": true}},
		"steps": [["wait", 0.9], ["say", "ulric", ["Wait! Please, wait!"]], ["run", {"ulric": 430.0}, 1.7], ["wait", 0.3],
			["say", "ulric", ["You are people. Real people, with a light."]],
			["say", "leader", ["Breathe. What happened to you?"]],
			["say", "ulric", ["I am Ulric Stone. There were five of us. At the end of this floor a big rat has her nest. We went past her on tiptoe while she was asleep, and our smith opened the gate behind it.",
				"In the last room on the second floor, something knew our names. It said Corwin, and Corwin was gone. Then it said Ann."]],
			["sound", "stone"], ["shake", 2.0], ["face", "ulric", "right"], ["wait", 1.3],
			["say", "ulric", ["...No. It is only the stone."]], ["face", "ulric", "left"], ["wait", 0.4],
			["say", "ulric", ["I did not wait for my name. I ran, all the way up here.", "Our smith was still alive when I ran. Her name is Mulu. I cannot go back for her, and I cannot go home without her."]], ["wait", 0.5],
			["ask", "ulric", ["Will you look for her?"], ["We will find her.", "Not now."], "ulric_said"],
			["reply", "ulric_said", [["ulric"] + Laby.ADVENTURERS[Laby.ULRIC].yes, ["ulric"] + Laby.ADVENTURERS[Laby.ULRIC].no]], ["dark", 0.5]]},
	# Ulric Stone, who ran, at the foot of the stair up, on our way out after the rescue: with Mulu beside us, or alone (main.gd, _ulric_scene)
	"q_ulric_mulu": {"place": "laby_stair",
		"cast": {"ulric": {"file": DIR + "city/adv_mercenary_a.png", "name": "Ulric Stone", "x": 430.0, "left": true}},
		"steps": [["wait", 0.6], ["say", "ulric", ["Mulu? Is that you? You are alive!"]], ["walk", "mulu", 372.0, 0.7],
			["say", "mulu", ["Don't! Don't you dare be happy to see me!"]], ["sound", "stone"], ["shake", 3.0], ["walk", "ulric", 452.0, 0.4],
			["say", "mulu", ["You ran! You looked right at me, Ulric, and you ran! Why did you run away and leave me?", "I shouted for you until I had no voice left. You heard me. I know that you heard me!"]],
			["say", "ulric", ["Mulu, I..."]],
			["say", "mulu", ["No! You don't get to talk yet!", "Five days! I hit a wall for five days, and I said my own name so that I would not lose it! I heard it call Piers. I heard him answer!",
				"Every hour I told myself that you had gone for help. Every single hour! And you were up here the whole time!"]], ["sound", "stone"], ["shake", 4.0], ["wait", 1.0],
			["say", "mulu", ["...They were our friends, Ulric. I was your friend."]], ["wait", 1.4],
			["say", "ulric", ["I was a coward.", "It said Corwin, and then it said Ann. I thought that my name was next, and I ran. I heard you. I heard every word, and I did not turn round.",
				"I have not slept since then. I hear you shouting every time I close my eyes. I am sorry, Mulu. I am so sorry. I know that it is not enough."]], ["wait", 0.8],
			["say", "mulu", ["No. It is not.", "I am done with your crew. I will never walk behind you again. These people had never met me, and they came down for me anyway."]], ["wait", 0.8],
			["say", "ulric", ["You are right, about all of it. You do not have to forgive me.", "And you did what I should have done. Thank you for bringing her back. I am sorry that I let you go in there without me."]],
			["say", "leader", ["Corwin, Ann and Piers can rest now. The thing with the names is gone."]],
			["say", "ulric", ["Then I will go home and tell their families. I will tell them who ran, too. I owe them that much."]], ["dark", 0.6]]},
	"q_ulric_alone": {"place": "laby_stair",
		"cast": {"ulric": {"file": DIR + "city/adv_mercenary_a.png", "name": "Ulric Stone", "x": 400.0, "left": true}},
		"steps": [["wait", 0.6], ["say", "ulric", ["I saw her. I saw Mulu! She came up from below, and she walked straight towards me.", "She screamed at me. She asked me why I ran away and left her, and I had no answer. I have never seen her cry before. Then she said that she is done with my crew, and she walked on."]], ["wait", 0.8],
			["say", "leader", ["She was alone down there for five days."]],
			["say", "ulric", ["I know. I count them every night. I heard her shout behind me, and I did not turn round. I was a coward. I told her that I am sorry, but it is not enough. How could it be?", "You did what I could not do. Thank you for bringing her back. And I am sorry. I should have gone down there with you."]],
			["say", "leader", ["Corwin, Ann and Piers can rest now. The thing with the names is gone."]],
			["say", "ulric", ["Then I can go home now, and tell their families. I will tell them who ran, too."]], ["dark", 0.6]]},
	"q_yue_after": {"place": "city_guild",
		"cast": {"yue": {"file": DIR + "city/yue.png", "name": "Shi Yue", "x": 420.0, "left": true}},
		"alone": true,
		"steps": [["wait", 0.6], ["say", "yue", ["Four beads. Stop! That is enough.", "Nobody has made me count to four since my teacher. You know when to strike and when to wait."]], ["thanks", "yue"],
			["offer", "yue", ["I said I would listen to you, but now I would rather walk with you. Do you have a place for me?"], ["Come with us, Shi Yue.", "Not now."],
				["Good. I eat a lot, I sleep early, and I do not step back."], ["Then I will be on Guild street, by the training dummies. They never win either."], 0.0], ["complete"], ["dark", 0.6]]},
}


########################################## Rewards ###########################################

# Whoever asked for something thanks and rewards us on the spot, in a scene, and then offers to come along (the steps
# "thanks", "offer" and "complete" of story_scene.gd; Anurak and Mulu do the same in labyrinth_scene.gd). If we say no, or if
# there is no room, they go back to their own place in the city and can be asked there.
static func thanks(company, id: String) -> Array:
	company.flags["guild"] = company.flags.get("guild", []) + [id]
	return Growth.reward(company, QUESTS[id].xp)


# What the guild and the crown want done is paid by Guildmaster Hale (the queen pays through the guild):
# company.flags.owed = [{id, name, gold, xp}], until we talk to him. His jobs and the bounties keep their own lists.
static func owe(company, id: String, name: String, gold: int, xp: int) -> Array:
	company.flags["owed"] = owed(company) + [{"id": id, "name": name, "gold": gold, "xp": xp}]
	return ["%s: done. Hand it in to Guildmaster Hale at the guild." % name]


static func owed(company) -> Array:
	return company.flags.get("owed", [])


########################################## Quests ############################################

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
# Is this the quest that is switched on in the quest book? Only then does its scene begin out there.
static func chosen(company, id: String) -> bool:
	return company.flags.get("follow", "") == QUESTS[id].name


static func at(company, place: String) -> String:
	for id in open_(company):
		if QUESTS[id].at == place and chosen(company, id):
			return id
	return ""


static func scene(id: String, party: Dictionary) -> Dictionary:
	var d: Dictionary = SCENES[id].duplicate(true)
	var cast := {"leader": party.leader.duplicate()} if d.get("alone", false) else party.duplicate(true)
	cast.merge(d.cast)
	return {"place": d.place, "crowd": "" if d.get("alone", false) else d.place, "cast": cast, "steps": d.steps}
