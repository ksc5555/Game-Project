extends RefCounted
# The end of Act 1 (GDD 6.9): going home, the queen's council, and the pass where Act 2 will begin.
# Three scenes for story_scene.gd, in the format of prologue.gd, played one after the other by main.gd (_ending);
# after them comes the card at the end of the act (scripts/world/end_card.gd).
#
#   e_home      the survivors come back, the dead are buried, and the leader chooses what is mended first
#   e_council   somebody asks who the company is, and a runner brings news from the Sect Lands
#   e_pass      nobody of the company sees this: the Black Knight, and whom he is looking for
#
# Whoever of the village was let go says goodbye with a last wish (farewell, "l_<id>"), and comes home with us in e_home.
#
# flags: farewells (who has said it), ending (the next scene, 0 to 3), act1_ended, mend_first (MENDS)

const P = preload("res://scripts/data/prologue.gd")
const Missions = preload("res://scripts/data/missions.gd")
const DEMONS := P.DEMONS
const CITIZENS := "res://assets/sprites/characters/citizens/"

const ORDER := ["e_home", "e_council", "e_pass"]
const REWARD := 40                  # gold, from the queen's own purse
const PASS := "The pass to the Sect Lands is snowed shut for a month. We have time to rest, train and find people."

# ---- what is mended first: its name on the end card, what Edda says in the city, and what it gives ----
const MENDS := [
	{"name": "the east gate", "edda": ["The new gate is up. I pushed it as hard as I could, and it only laughed at me. Those are good hinges.", "We walk out there every third day to build. The children sleep here until the roofs are on."], "iron": 4},
	{"name": "the well", "edda": ["The water ran brown for two days, and then it was clear. I cried into the first bucket like a fool.", "We walk out there every third day to build. The children sleep here until the roofs are on."], "supplies": {"water": 6}},
	{"name": "the chapel roof", "edda": ["The chapel has a roof again. We all slept under it the first night, all nine of us, and nobody barred the door.", "We walk out there every third day to build. The children sleep here until the other roofs are on."], "calm": 20},
]

# ---- the four of the village: what they ask when we let them go (go, last), in the tavern
#      while they wait there (wait), and when we meet again at home (home) ----
const VILLAGERS := {
	"bertram": {
		"go": ["So this is where I step out of line. All right.", "I couldn't hold that gate, {name}. Please, avenge our village."],
		"wait": ["This is a good chair, but it isn't my gate. Is it time?"],
		"last": ["Then I'll wait at the Last Lantern. When you walk home, I'll walk with you."],
		"home": ["You did it. You avenged them, every one.", "I'm done waiting at a wall. I'm coming with you."]},
	"jun": {
		"go": ["I see. I'll be at the Last Lantern, then. I'm good at waiting.", "But don't let their tracks go cold. Please, avenge our village."],
		"wait": ["I know everybody here by their steps now. Is it time?"],
		"last": ["Good. When you go home, I'll find you. I always do."],
		"home": ["I followed your tracks. You weren't hard to find.", "You kept your word, so I'm keeping mine. I'm with you again."]},
	"isolde": {
		"go": ["Oh. Well. I'll try not to set the tavern on fire.", "Osric, Hesper, all of them... Please, {name}. Avenge our village."],
		"wait": ["I mixed three new flasks, and Old Yang only lost one table. Do you need me?"],
		"last": ["Then I'll keep my bag packed. I want to be there when you go home."],
		"home": ["I ran the whole way, and I didn't drop a single flask!", "You did what I asked you. So I'm coming with you, and you can't stop me."]},
	"anselm": {
		"go": ["I understand. I'll pray for you every evening.", "I should not ask for this, but we lost too many of them. Please, avenge our village."],
		"wait": ["I say grace for everybody here, even for those who snore. Do you need me?"],
		"last": ["Dawn keep you. When you go home, I'll be there."],
		"home": ["I prayed for this day. Now they can rest.", "And I have rested long enough. Let me walk with you again."]},
}


# Only once each, and only while there is something to avenge.
static func parting(company, id: String) -> bool:
	return VILLAGERS.has(id) and company.flags.get("stage", "") == "act1" and not company.flags.get("act1_won", false) and not id in company.flags.get("farewells", [])


static func farewell(company, id: String) -> Dictionary:
	var c = company.party.find(id)
	var at: String = Missions.NODES[company.flags.get("map_at", Missions.START)].get("place", "") if company.flags.get("on_map", false) else ""
	return {"place": at if at != "" else "city_guild", "crowd": "",
		"cast": {"leader": {"x": 250.0}, id: {"file": c.look(), "name": c.name, "x": 350.0, "left": true}},
		"steps": [["wait", 0.6], ["say", id, VILLAGERS[id].go], ["wait", 0.4], ["say", "leader", ["I will. I promise."]],
			["say", id, VILLAGERS[id].last], ["face", id, "right"], ["walk", id, 760.0, 2.4], ["dark", 0.6]]}


# One more to wait. True = they have something to say first (farewell).
static func part(company, c) -> bool:
	company.party.to_reserve(c)
	var says := parting(company, c.id)
	if says:
		company.flags["farewells"] = company.flags.get("farewells", []) + [c.id]
	company.save()
	return says


# Those of the village who wait at the tavern (city_scene.gd, _old_friend).
static func waiting(company) -> Array:
	return company.party.reserve.filter(func(c): return VILLAGERS.has(c.id) and c.alive())


# Home: whoever was let go comes with the others, and stands beside us from then on.
static func scene(company, id: String) -> Dictionary:
	var d: Dictionary = SCENES[id]
	if id == "e_council" and not "mine" in Missions.won(company):      # we never saw the tunnel
		d = d.duplicate(true)
		for s in d.steps:
			if s[0] == "say" and s[2].has(TUNNEL):
				s[2][s[2].find(TUNNEL)] = NO_TUNNEL
	if id == "e_council":                  # whoever lived brings the shield, and names the other one
		d = d.duplicate(true)
		var one: bool = Missions.Ashford.alive(company) == "rosamund"
		d.cast.knight.merge({"file": (Missions.Ashford.ROSAMUND if one else Missions.Ashford.WYSTAN).file, "name": (Missions.Ashford.ROSAMUND if one else Missions.Ashford.WYSTAN).name}, true)
		for s in d.steps:
			if s[0] == "say" and s[2].has(FALLEN):
				s[2][s[2].find(FALLEN)] = FALLEN % ("Wystan" if one else "Rosamund")
	var back := waiting(company)
	if id != "e_home" or back.is_empty():
		return d
	d = d.duplicate(true)
	var places := [206.0, 150.0, 94.0, 40.0].slice(company.party.living().size() - 1) + [616.0, 600.0, 584.0, 568.0]
	var run := {}
	var words: Array = []
	for i in back.size():
		var c = back[i]
		d.cast[c.id] = {"file": c.look(), "name": c.name, "x": 700.0 + i * 40.0, "left": true, "back": i % 2 == 0}
		run[c.id] = places[i]
		words += [["face", c.id, "right"]] if places[i] < 262.0 else []
		words.append(["say", c.id, VILLAGERS[c.id].home])
	d.steps[HOME_AT] = ["run", d.steps[HOME_AT][1].merged(run), d.steps[HOME_AT][2]]
	d.steps = d.steps.slice(0, HOME_AT + 2) + words + [["say", "leader", ["Welcome back."]]] + d.steps.slice(HOME_AT + 2)
	return d


# They are in the party again, as long as there is room. The others stay at the tavern.
static func join(company) -> void:
	for c in waiting(company):
		company.party.from_reserve(c)


const HOME_AT := 2                  # the step in e_home in which everybody comes running

# What we tell the queen, with and without having been in the old mine.
const FALLEN := "And %s will never sit here again, either."
const TUNNEL := "And they were digging towards this city. We found their tunnel in the old mine. What are they looking for?"
const NO_TUNNEL := "And the orders speak of this city, again and again. What are they looking for here?"

const SCENES := {
	"e_home": {
		"place": "village_ruins_sun",
		"cast": {
			"leader": {"x": 262.0}, "c0": {"x": 206.0, "back": true}, "c1": {"x": 150.0}, "c2": {"x": 94.0, "back": true}, "c3": {"x": 40.0},
			"edda": {"file": P.VILLAGE + "farmer.png", "name": "Edda", "x": 730.0, "left": true},
			"girl": {"file": P.VILLAGE + "girl.png", "name": "Tilly", "x": 776.0, "left": true},
			"boy": {"file": P.VILLAGE + "boy.png", "name": "Pip", "x": 812.0, "left": true, "back": true},
			"guard": {"file": P.CITY + "guard_c.png", "name": "Gate sergeant", "x": 864.0, "left": true},
			"garrick": {"file": P.VILLAGE + "blacksmith.png", "name": "Garrick", "x": 912.0, "left": true, "back": true},
		},
		"steps": [
			["wait", 1.0],
			["think", "leader", ["I lay by the longhouse when the sword came down. There isn't even a mark."]],
			["run", {"edda": 420.0, "girl": 470.0, "boy": 510.0, "guard": 596.0, "garrick": 552.0}, 3.0],
			["say", "edda", ["The whole city is cheering for the Dawnlit Staff, and for the people who fought beside her. She came to our tents herself, and she told us that it was you. I said that I wouldn't believe it until I saw your face.", "There are nine of us, so we brought nine spades."]],
			["say", "leader", ["Then let's start with Osric."]],
			["dark", 1.6],
			["wait", 1.2],
			["light", 1.4],
			["say", "edda", ["Osric. Old Hesper. All the others. Nobody is missing now. Everybody has a stone, and every stone has a name."]],
			["with", "anselm", "anselm", ["I cut the letters just as they used to write them. Hesper always put a flower at the end."]],
			["think", "leader", ["The first time, nobody was left to bury them. Nobody was left to bury me."]],
			["wait", 0.6],
			["say", "boy", ["Osric always called us in for supper. Nobody has called us in since that night."]],
			["say", "leader", ["Then you do it, Pip. Call everybody in, as loudly as you can."]],
			["walk", "boy", 350.0, 1.2],
			["face", "boy", "right"],
			["wait", 0.8],
			["say", "boy", ["SUPPER! EVERYBODY COME IN! IT'S SUPPER TIME!"]],
			["wait", 1.6],
			["say", "girl", ["They heard that in the forest. I hope that they ALL heard it."]],
			["ask", "leader", ["We can't mend everything at once. What comes first?"], ["The east gate, and this time with good hinges.", "The well. Nobody can live here without water.", "The chapel roof, so that everybody has a place to sleep."], "mend_first"],
			["reply", "mend_first", [
				["garrick", "Good. I'll make the hinges myself, and this time somebody will listen to me."],
				["edda", "Water first, then soup. Now you're talking like a farmer."],
				["edda", "All of us under one roof. Yes. I'd like that, for a while."]]],
			["say", "guard", ["There's one more thing. The queen wants to see you, in the council hall. She didn't ask for the guild. She asked for you."]],
			["dark", 1.4],
		],
	},
	"e_council": {
		"place": "knights_hall",
		"cast": {
			"leader": {"x": -40.0}, "c0": {"x": -96.0, "back": true}, "c1": {"x": -150.0}, "c2": {"x": -204.0, "back": true}, "c3": {"x": -256.0},
			"queen": {"file": P.CITY + "queen.png", "name": "The Queen", "x": 400.0, "left": true},
			"hale": {"file": P.CITY + "guildmaster.png", "name": "Guildmaster Hale", "x": 446.0, "left": true, "back": true},
			"scribe": {"file": CITIZENS + "royal_scribe.png", "name": "Royal scribe", "x": 494.0, "left": true},
			"guard_1": {"file": P.CITY + "bodyguard.png", "name": "Royal guard", "x": 536.0, "left": true, "back": true},
			"sabine": {"file": P.CITY + "knight_sabine.png", "name": "Dame Sabine", "x": 612.0, "left": true, "back": true}, "maude": {"file": P.CITY + "knight_maude.png", "name": "Dame Maude", "x": 576.0, "left": true},
			"knight": {"file": P.CITY + "knight_rosamund.png", "name": "Dame Rosamund", "x": -20.0, "back": true},
			"runner": {"file": P.CITY + "rabbit_b.png", "name": "Su Lan", "x": -60.0},
		},
		"steps": [
			["run", {"leader": 300.0, "c0": 246.0, "c1": 192.0, "c2": 138.0, "c3": 84.0}, 3.0],
			["say", "queen", ["Sabine rode through the night to tell me about Ashford. So I already know who isn't coming back."]],
			["walk", "knight", 352.0, 1.8], ["say", "knight", ["I've brought his shield, Your Majesty.", FALLEN]],
			["wait", 0.8], ["say", "queen", ["Forty years he sat at this table, and I never heard the end of that joke."]],
			["say", "knight", ["We did. The old knight comes home, and his wife opens the door, and she says: You're late. Supper's cold."]],
			["wait", 1.4], ["say", "maude", ["...That's not even funny."]], ["say", "queen", ["No. It isn't.", "Put it on his chair, and tie the black cloth around it. ...You're late, Rowan. Supper's cold."]], ["wait", 1.2],
			["say", "queen", ["Do you hear the bells? They are ringing for the Dawnlit Staff. She told me that she could not have done it without your help. So it was you. And there are so few of you!"]],
			["say", "leader", ["There were more of us, before that night."]],
			["wait", 0.7],
			["say", "queen", ["...Yes. Forgive me. Some of those bells are ringing for you, too. I want to thank you, and I don't even know whom I am thanking. Scribe, write it down. Which lord do they serve?"]],
			["say", "scribe", ["None, Your Majesty. I have looked. They have no lord, no house and no order. Nobody claims them."]],
			["say", "hale", ["In my books they only have a number."]],
			["say", "queen", ["Then write exactly that. The Unclaimed.", "Keep the name, if you like it. Everybody else in this hall was given theirs."]],
			["think", "leader", ["The Unclaimed. Even death didn't want to write me down."]],
			["say", "queen", ["Now, tell me about the orders that the Raid Captain was carrying."]],
			["say", "leader", ["Orders from somebody called Rhazul. We think that she is one of the five Generals. Her packs are gathering in the Sect Lands, and the Black Knight has gone there, too.", TUNNEL]],
			["say", "queen", ["...There is nothing under this city but the Abyss. Rats, silver and old stones. Everybody knows that."]],
			["think", "leader", ["She said that too quickly."]],
			["sound", "door"],
			["say", "guard_1", ["Your Majesty! There's a runner from the mountains. She won't wait!"]],
			["walk", "runner", 354.0, 1.7],
			["kin", "runner", {"beastfolk": ["Fist and palm. One of our own, here! Then somebody in this hall will believe me."]}],
			["say", "runner", ["My name is Su Lan. I have run for six days. Three of the great sects are gone.", "The fourth still stands, but only because one man stands in front of its gate."]],
			["say", "queen", ["The Peerless Sword."]],
			["say", "runner", ["The wolves come at night. They don't fight the shields. They run around them, and they kill the healers first. He hasn't slept since the new moon.", "Then a knight in black armour came to the gate. He didn't attack us. He only asked for our master, and he used a name that nobody has called him for years."]],
			["say", "leader", ["We know that knight. We'll leave tonight."]],
			["say", "runner", ["You can't. I was the last one through. The snow came down behind me and closed the pass."]],
			["say", "hale", ["Then it stays closed for a month. Nobody can cross it before the snow melts."]],
			["say", "leader", ["A month? Can he hold out for that long?"]],
			["say", "runner", ["He said that he would. He has never been wrong before.", "But I have never seen him tired before, either."]],
			["say", "hale", ["Your Majesty, what about the Dawnlit Staff? Wolves run from a light like hers."]],
			["say", "queen", ["She rode out again this morning. The demons who ran from the Dead Wood are hiding all over our borderlands, and she is clearing them out, farm by farm.", "And every few nights, she must come back to light the wards of this city. If I send her over the mountains, Morrowgard stands in the dark."]],
			["say", "queen", ["So I can't send her to the Peerless Sword. But she told me whom she would send."]],
			["say", "leader", ["Us."]],
			["say", "queen", ["Then you have one month. Eat. Sleep. Mend your swords, and find people who can use them. When the snow melts, you will ride in my name."]],
			["say", "leader", ["No, Your Majesty. We'll ride in ours."]],
			["wait", 0.5],
			["say", "queen", ["...Good. That is the answer I was hoping for."]],
			["dark", 1.6],
		],
	},
	"e_pass": {
		"place": "mountain_pass",
		"cast": {
			"keeper": {"file": P.ROSTER + "monk_m.png", "name": "Gatekeeper", "x": 306.0},
			"girl_": {"file": P.ROSTER + "talisman_f.png", "name": "Young disciple", "x": 196.0, "back": true},
			"d1": {"file": P.ROSTER + "slinger_m.png", "name": "Disciple", "x": 34.0, "down": true, "back": true},
			"d2": {"file": P.ROSTER + "ninja_f.png", "name": "Disciple", "x": 120.0, "down": true},
			"knight": {"file": DEMONS + "nameless_knight.png", "name": "Black Knight", "x": 760.0, "foe": true, "left": true},
			"h1": {"file": DEMONS + "horned_hound.png", "name": "Hound", "x": 800.0, "foe": true, "left": true, "back": true},
			"h2": {"file": DEMONS + "horned_hound.png", "name": "Hound", "x": 850.0, "foe": true, "left": true},
		},
		"steps": [
			["wait", 1.6],
			["walk", "knight", 440.0, 3.6],
			["wait", 0.5],
			["say", "knight", ["Where is he?"]],
			["say", "keeper", ["Behind this gate. He is asleep, for the first time in nine days. You will have to wait."]],
			["say", "knight", ["I have waited for years. Step aside."]],
			["say", "keeper", ["He said that you would come. He asked me to tell you something.", "\"You still drop your shoulder before the great cut.\""]],
			["wait", 1.6],
			["say", "knight", ["...Did he say that?"]],
			["strike", "knight", "keeper"],
			["fall", "keeper"],
			["say", "girl_", ["BROTHER WEN!"]],
			["wait", 1.0],
			["say", "knight", ["He is right."]],
			["sound", "howl"],
			["run", {"h1": 520.0, "h2": 580.0}, 1.8],
			["say", "knight", ["Not tonight. Tell Rhazul that her dogs can have the gate when the snow melts. The man behind it is mine."]],
			["say", "knight", ["You, girl. Carry them inside. Then wake your master, and tell him that I don't lose any more."]],
			["face", "knight", "right"],
			["face", "h1", "right"],
			["face", "h2", "right"],
			["run", {"h1": 800.0, "h2": 840.0, "knight": 780.0}, 3.4],
			["dark", 2.0],
		],
	},
}


# What was chosen to be mended first gives something at once.
static func mend(company) -> Array:
	var m: Dictionary = MENDS[clampi(int(company.flags.get("mend_first", 0)), 0, MENDS.size() - 1)]
	var words: Array = []
	if m.has("iron"):
		company.iron += int(m.iron)
		words.append("Demon iron: %d, from the old gate." % m.iron)
	for k in m.get("supplies", {}):
		company.party.supplies[k] = int(company.party.supplies[k]) + int(m.supplies[k])
		words.append("Found: %d %s, from our own well." % [m.supplies[k], k])
	if m.has("calm"):
		for c in company.party.living():
			c.gain_mind(int(m.calm))
		words.append("Everybody slept under one roof, and feels calmer.")
	return words


# How many places the company won back. The queen's fields were never lost, and the edge of the wood counts with the wood.
static func _free(company) -> String:
	const NUMBERS := ["No", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve"]
	var n: int = Missions.won(company).filter(func(id): return Missions.NODES.has(id) and not id in [Missions.START, "meadow", "edge"]).size()
	return "%s place%s free again." % [NUMBERS[mini(n, 12)], " is" if n == 1 else "s are"]


# The lines on the card at the end of the act.
static func tally(company) -> Array:
	var party = company.party
	var lines: Array = ["Nine people of your village are alive.", _free(company), "Mended first: %s." % MENDS[clampi(int(company.flags.get("mend_first", 0)), 0, 2)].name]
	var with: Array = party.living().filter(func(c): return not c.is_leader).map(func(c): return c.name)
	if not with.is_empty():
		lines.append("At your side: %s." % ", ".join(with))
	var dead: Array = party.the_dead().map(func(c): return c.name)
	if not dead.is_empty():
		lines.append("Still waiting for the cathedral: %s." % ", ".join(dead))
	return lines
