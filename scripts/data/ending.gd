extends RefCounted
# The end of Act 1 (GDD 6.9): going home, the queen's council, and the pass where Act 2 will begin.
# Three scenes for story_scene.gd, in the format of prologue.gd, played one after the other by main.gd (_ending);
# after them comes the card at the end of the act (scripts/world/end_card.gd).
#
#   e_home      the survivors come back, the dead are buried, and the leader chooses what is mended first
#   e_council   somebody asks who the company is, and a runner brings news from the Sect Lands
#   e_pass      nobody of the company sees this: the Black Knight, and whom he is looking for
#
# flags: ending (the next scene, 0 to 3), act1_ended, mend_first (MENDS)

const P = preload("res://scripts/data/prologue.gd")
const DEMONS := P.DEMONS
const CITIZENS := "res://assets/sprites/characters/citizens/"

const ORDER := ["e_home", "e_council", "e_pass"]
const REWARD := 40                  # gold, from the queen's own purse
const PASS := "The pass to the Sect Lands is snowed shut for a month. We have time to rest, train and find people."

# ---- what is mended first: its name on the end card, what Edda says in the city, and what it gives ----
const MENDS := [
	{"name": "the east gate", "edda": ["The new gate is up. I pushed it as hard as I could, and it only laughed at me. Those are good hinges.", "We walk out there every third day to build. The children sleep here until the roofs are on."], "iron": 4},
	{"name": "the well", "edda": ["The water ran brown for two days, and then it was clear. I cried into the first bucket like a fool.", "We walk out there every third day to build. The children sleep here until the roofs are on."], "supplies": {"water": 6}},
	{"name": "the chapel roof", "edda": ["The chapel has a roof again. We all slept under it the first night, all fourteen of us, and nobody barred the door.", "We walk out there every third day to build. The children sleep here until the other roofs are on."], "calm": 20},
]

const SCENES := {
	"e_home": {
		"place": "village_ruins_sun",
		"cast": {
			"leader": {"x": 262.0}, "c0": {"x": 206.0, "back": true}, "c1": {"x": 150.0}, "c2": {"x": 94.0, "back": true}, "c3": {"x": 40.0},
			"niamh": {"file": P.NIAMH, "name": "Niamh", "x": 318.0, "back": true},
			"edda": {"file": P.VILLAGE + "farmer.png", "name": "Edda", "x": 730.0, "left": true},
			"girl": {"file": P.VILLAGE + "girl.png", "name": "Tilly", "x": 776.0, "left": true},
			"boy": {"file": P.VILLAGE + "boy.png", "name": "Pip", "x": 812.0, "left": true, "back": true},
			"guard": {"file": P.CITY + "guard_c.png", "name": "Gate sergeant", "x": 864.0, "left": true},
		},
		"steps": [
			["wait", 1.0],
			["think", "leader", ["I lay by the longhouse when the sword came down. There isn't even a mark."]],
			["run", {"edda": 420.0, "girl": 470.0, "boy": 510.0, "guard": 566.0}, 3.0],
			["say", "edda", ["The sergeant told us that the summoning stones are dark. I said that I wouldn't believe it until I saw your face.", "There are fourteen of us, so we brought fourteen spades."]],
			["say", "leader", ["Then let's start with Osric."]],
			["dark", 1.6],
			["wait", 1.2],
			["light", 1.4],
			["say", "edda", ["Osric. Garrick. Old Hesper. That's all of them now. Everybody has a stone, and every stone has a name."]],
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
				["edda", "Good. I've had enough of doors that don't hold."],
				["edda", "Water first, then soup. Now you're talking like a farmer."],
				["edda", "All of us under one roof. Yes. I'd like that, for a while."]]],
			["walk", "niamh", 470.0, 2.0],
			["say", "girl", ["Niamh? What are you looking for in the grass?"]],
			["say", "niamh", ["A place where something could grow. The roots of this oak are still alive, little one. This is good ground.", "But it is not the right ground. Not yet."]],
			["face", "niamh", "left"],
			["say", "niamh", ["{name}, the orders said that the packs are gathering in the Sect Lands. I am going there now, before the snow closes the pass."]],
			["say", "leader", ["Alone?"]],
			["say", "niamh", ["I am quicker alone. And when you come, I will find you on the road. I have kept that promise once already."]],
			["kin", "niamh", {
				"sylvan": ["Stay in leaf, {name}. There are two of us now. That is twice as many as I had."],
				"tideborn": ["Dusk find you, {name}."], "mountain_dweller": ["Stone hold you, {name}."],
				"beastfolk": ["Fist and palm, {name}. I will greet your mountains for you."], "lowlander": ["Dawn find you, {name}. It did."]}],
			["face", "niamh", "right"],
			["walk", "niamh", 760.0, 2.6],
			["say", "guard", ["There's one more thing. The queen wants to see you, in the council hall. She didn't ask for the guild. She asked for you."]],
			["dark", 1.4],
		],
	},
	"e_council": {
		"place": "war_council",
		"cast": {
			"leader": {"x": -40.0}, "c0": {"x": -96.0, "back": true}, "c1": {"x": -150.0}, "c2": {"x": -204.0, "back": true}, "c3": {"x": -256.0},
			"queen": {"file": P.CITY + "queen.png", "name": "The Queen", "x": 400.0, "left": true},
			"hale": {"file": P.CITY + "guildmaster.png", "name": "Guildmaster Hale", "x": 460.0, "left": true, "back": true},
			"scribe": {"file": CITIZENS + "royal_scribe.png", "name": "Royal scribe", "x": 516.0, "left": true},
			"guard_1": {"file": P.CITY + "bodyguard.png", "name": "Royal guard", "x": 580.0, "left": true, "back": true},
			"runner": {"file": P.CITY + "rabbit_b.png", "name": "Su Lan", "x": -60.0},
		},
		"steps": [
			["run", {"leader": 300.0, "c0": 246.0, "c1": 192.0, "c2": 138.0, "c3": 84.0}, 3.0],
			["say", "queen", ["So you are the ones who put out the summoning stones. I expected more of you."]],
			["say", "leader", ["There were more of us."]],
			["wait", 0.7],
			["say", "queen", ["...Yes. Forgive me. I want to thank you, and I don't even know whom I am thanking. Scribe, write it down. Which lord do they serve?"]],
			["say", "scribe", ["None, Your Majesty. I have looked. They have no lord, no house and no order. Nobody claims them."]],
			["say", "hale", ["In my books they only have a number."]],
			["say", "queen", ["Then write exactly that. The Unclaimed.", "Keep the name, if you like it. Everybody else in this hall was given theirs."]],
			["think", "leader", ["The Unclaimed. Even death didn't want to write me down."]],
			["say", "queen", ["Now, tell me about the orders that the Raid Captain was carrying."]],
			["say", "leader", ["Orders from somebody called Rhazul. His packs are gathering in the Sect Lands, and the Black Knight has gone there, too.", "And they were digging towards this city. We found their tunnel in the old mine. What are they looking for?"]],
			["say", "queen", ["...There is nothing under this city but an old ruin."]],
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
			["say", "knight", ["Not tonight. Tell Rhazul that his dogs can have the gate when the snow melts. The man behind it is mine."]],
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


# The lines on the card at the end of the act.
static func tally(company) -> Array:
	var party = company.party
	var lines: Array = ["Fourteen people of your village are alive.", "Twelve places are free again.", "Mended first: %s." % MENDS[clampi(int(company.flags.get("mend_first", 0)), 0, 2)].name]
	var with: Array = party.living().filter(func(c): return not c.is_leader).map(func(c): return c.name)
	if not with.is_empty():
		lines.append("At your side: %s." % ", ".join(with))
	var dead: Array = party.the_dead().map(func(c): return c.name)
	if not dead.is_empty():
		lines.append("Still waiting for the cathedral: %s." % ", ".join(dead))
	return lines
