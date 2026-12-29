extends RefCounted
# Morrowgard: eight streets joined by arrows, entered at the refugee quarter, and two rooms
# behind doors (the guild, the tavern). Same layout as scripts/data/forest.gd (things to look
# at) and scripts/data/village.gd (people, recruits).
#
# PARTS      the streets, left to right, then the rooms ("out": street and spot outside the door)
# PEOPLE     things: at (picture px), tall, look, by     people: x (screen px), left, file, first, again
#            recruits have neither: their picture and words come from Cfg.CANDIDATES (same id)
#            does: door (to) | rest | board | master | gate | shop | mend      needs: a flag that must be set first
# CONTRACTS  what hangs on the jobs board: where, against whom, for how much
# CROWD      people who only stand there, per place; {"far"} further back, {"walk": px} strolling ("speech" = before the castle's doors, where the queen speaks)

const DIR := "res://assets/sprites/characters/"
const FOLK := DIR + "city/"

const STREETS := 8
const GUILD := 8
const TAVERN := 9
const CATHEDRAL := 10
const NELL := 11                    # the three shops in Delvers' row
const DALISAY := 12
const HOB := 13
const PARTS := [
	{"place": "city_refugees", "name": "The refugee quarter"},
	{"place": "city_square", "name": "Cathedral square"},
	{"place": "city_smiths", "name": "Smiths' street"},
	{"place": "city_guild", "name": "Guild street"},
	{"place": "city_castle", "name": "The castle court"},
	{"place": "city_delvers", "name": "Delvers' row"},
	{"place": "city_camp", "name": "The expedition camp"},
	{"place": "city_labyrinth", "name": "The Abyss gate"},
	{"place": "city_guildhall", "name": "The Adventurers' Guild", "out": [3, 320.0]},
	{"place": "tavern", "name": "The Last Lantern", "out": [3, 560.0]},
	{"place": "cathedral", "name": "The great cathedral", "out": [1, 320.0]},
	{"place": "shop_nell", "name": "Nell's Goods", "out": [5, 306.0]},
	{"place": "shop_ottla", "name": "Dalisay's herb shop", "out": [5, 110.0]},
	{"place": "shop_hob", "name": "Hob's delving shop", "out": [5, 566.0]},
]
const CASTLE := 4
const LAST := ""
const FIGHTS := {}                  # no fighting in the streets

const BED := 15                     # gold for a night at the tavern (the first one is free)

const MEND := 4                     # gold for each wounded person at the cathedral (the first visit is free)
const REVIVAL := {                  # what Bishop Aldith says at the altar (%s = the name)
	"warn": ["Hear me out first. The grave has already given %s back once. The more often I ask, the more likely it is to refuse.", "If it refuses, nothing will be left but ash, and then nobody can help. I take no gold for that. Do you want me to try?"],
	"back": ["Breathe, %s. Slowly. You are safe, and your friends are here.", "Let them rest tonight. And please be careful, because the next time will be harder."],
	"ash": ["I called, and I called again. Nobody answered.", "%s is gone. I am so sorry. I have put their things together for you. Keep your gold."],
}

# What is sold, by whom: [supply, how many, gold, words]
const GOODS := {
	"nell": [
		["rations", 5, 5, "5 rations"],
		["water", 2, 2, "2 waterskins, filled"],
		["torches", 2, 3, "2 torches"],
		["medicine", 1, 8, "1 bottle of medicine"],
	],
	"hob": [
		["camp_kits", 1, 10, "1 camp kit"],
		["torches", 5, 7, "5 torches, tied"],
		["medicine", 1, 8, "1 bottle of medicine"],
		["antidote", 1, 3, "1 antidote"],
	],
	"ottla": [
		["antidote", 1, 3, "1 antidote, for poison"],
		["bandages", 2, 2, "2 bandages, for bleeding"],
		["salts", 1, 3, "1 bag of salts, for stun and silence"],
		["tea", 1, 3, "1 bundle of herbs, for weakness and bad dreams"],
	],
}

const MINE_NEWS := 25                # what the Unbound Tome pays for the news from the old mine
const MINE_XP := 70

# Papers on the guild's board. The place itself is on the war map (scripts/data/missions.gd, "paper").
const CONTRACTS := {
	"chapel": {"name": "The chapel on the road", "short": "The chapel", "about": "People went to pray at this chapel and never came home. Find out why.", "gold": 15, "xp": 50, "take": "Nobody has come back from a chapel east of the queen's fields. We leave by the city gate."},
	"fields": {"name": "Hounds in the burned fields", "short": "The hounds", "about": "The farmers want to sow again, but demon hounds hunt in the fields.", "gold": 20, "xp": 60, "take": "Hounds are hunting in the barley fields beyond the queen's fields. We leave by the city gate."},
}

const PEOPLE := {
	# --- The refugee quarter
	"west_gate": {"name": "The city gate", "part": 0, "at": Vector2(54, 318), "tall": 74.0, "does": "gate",
		"look": ["The gate is still open, and people are still coming in."], "by": {}},
	"board": {"name": "Wall of names", "part": 0, "at": Vector2(156, 318), "tall": 72.0,
		"look": ["There are hundreds of little papers with names on them. Under every name, it says: \"Has anyone seen them?\"", "(I should add the names of our people.)"],
		"by": {"anselm": "Let me write them. I know how each of them spelled their name.", "bertram": "Osric, old Hesper, and all the others. ...Give me the pen."},
		"own": {"anselm": "(I know how each of them spelled their name.)", "bertram": "(Osric. Old Hesper. And all the others.)"}},
	"mirel": {"name": "Ligaya", "part": 0, "x": 232.0, "left": false, "file": FOLK + "frog_a.png",
		"first": ["Shh, she has only just fallen asleep. We spent forty nights on the river, and now she sleeps in a queue for soup.", "She has never seen our marsh. I tell her stories about it, but I leave out the ending."],
		"again": ["She smiled at the big fellow with the pack. He pretended not to notice."]},
	# only if we let the young soldier go home (meetings.gd); before that she is one of the crowd
	"maud": {"name": "Maud", "part": 0, "x": 278.0, "left": false, "file": DIR + "citizens/washerwoman.png", "deed": "let_go", "gift": "string",
		"first": ["It was you! My boy told me about you. He came home in the night, without his badge, and he hasn't stopped shaking. But he came home!", "People say that he should be ashamed. I say that I still have a son. I tied this for him when he left, and now I want you to have it."],
		"again": ["He is mending the roof today. He's very bad at it, and I have never been so happy to look at a bad roof."]},
	"edda": {"name": "Edda", "part": 0, "x": 322.0, "left": true, "file": DIR + "village/farmer.png",
		"first": ["They gave me a ladle before they gave me a bed. That suits me fine.", "Eat something. You look like you've died."],
		"again": ["I need nine bowls for our people. I keep setting out more than that."]},
	"tilly": {"name": "Tilly", "part": 0, "x": 430.0, "left": true, "file": DIR + "village/girl.png",
		"first": ["Pip cried, but I didn't.", "You believed me about the light. Nobody else did."],
		"again": ["Duchess laid an egg today. It was a real one!"]},
	# children who came here alone, or with whoever would take them
	"kid_hood": {"name": "Wat", "part": 0, "x": 372.0, "left": true, "file": DIR + "village/kid_hood.png",
		"first": ["This is my third time in the queue. The lady with the ladle knows. She just says \"Next!\" very loudly.", "The other bowl isn't for me. There's an old man who can't stand up for long, so I carry his."],
		"again": ["It's turnip again. Yesterday it was turnip, too, but they called it stew."]},
	"kid_furhat": {"name": "Perkin", "part": 0, "x": 482.0, "left": false, "file": DIR + "village/kid_furhat.png",
		"first": ["They shaved my head at the gate, because of the lice. My brother won't know me when he gets here, so I look at everybody first.", "Do you want to see something? I can whistle like the bird from home. ...It's hard when it's cold."],
		"again": ["The girl with the chicken let me hold it. It's heavier than it looks!"]},
	"dorrim": {"name": "Girma", "part": 0, "x": 534.0, "left": true, "file": FOLK + "dwarf_a.png",
		"first": ["Everything I own is on my back, and I'm not putting it down. If I put it down here, this becomes my home. I already had a home.", "It was under the mountain. Do not ask me which one."],
		"again": ["The pot? It was my grandmother's. She would skin me if I sold it."]},
	# --- Cathedral square
	"cathedral_door": {"name": "The great cathedral", "part": 1, "at": Vector2(344, 274), "tall": 104.0,
		"does": "door", "to": CATHEDRAL},
	"saintess": {"name": "The Dawnlit Staff", "part": 1, "x": 416.0, "left": true, "file": DIR + "story/saintess.png", "after": "fort",
		"first": ["You found me. Out there, I shout at orcs. In here, I light one hundred and twelve candles, and nobody is allowed to talk to me before the last one.", "As long as they burn, no demon can walk through these walls, so I must always come back to them. But look for me wherever the fighting is worst."],
		"again": ["The soldiers sing about me now. Most of the song isn't true, but the part about you is.", "Do you want to know a secret? I'm afraid every single time. I just do it loudly.", "Has Bishop Aldith told you about the broom? She tells everybody about the broom."]},
	"yarrow": {"name": "Old Cathal", "part": 1, "x": 190.0, "left": false, "file": FOLK + "elf_c.png",
		"first": ["This is a cutting from a tree at home. People tell me it is dead.", "I water it anyway. What else would I do with my mornings?"],
		"again": ["Look, just there! Don't you see it? I thought I saw some green."]},
	"corvin": {"name": "Lu Shan", "part": 1, "x": 486.0, "left": true, "file": FOLK + "deer_a.png",
		"first": ["We were chased by wolves with fire in their fur. I outran them on three legs, so don't you pity me.", "My sect held the mountain pass for a whole day so that the rest of us could escape. Someone should remember that."],
		"again": ["My bad leg tells me when it is going to rain. It has been wrong every time."]},
	# --- Smiths' street
	"brunna": {"name": "Almaz", "does": "smith", "part": 2, "x": 236.0, "left": false, "file": FOLK + "brunna.png",
		"first": ["I am Almaz, daughter of Desta. That forge is older than I am, and its fire has never once gone out.", "I had thirty smiths. Only three are left, because the rest marched east with the army. Bring me demon iron, and I'll make your weapons better."],
		"again": ["Hold it like a tool, not like a prayer. There, that's better.", "Come back when you have some iron. I'll be here. Somebody has to feed the fire."]},
	"garrick": {"name": "Garrick", "part": 2, "x": 302.0, "left": true, "file": DIR + "village/blacksmith.png",
		"first": ["You shouted, and I ducked. I still don't know how you knew. But I'm here, so I won't complain.", "Tilly and Pip have nobody else now, so they have me. I work here by day, and in the evening I sit with them until they fall asleep."],
		"again": ["Almaz lets me make the hinges. She says that nobody has ever asked for that job before.", "Pip wants a real sword. I made him a very good spoon."]},
	"forge": {"name": "The forge", "part": 2, "at": Vector2(372, 318), "tall": 90.0,
		"look": ["There is room here for thirty smiths, but only one fire is burning.", "Garrick says that he nearly wept with joy when he saw that anvil."],
		"by": {"bertram": "I bet he has already asked her about her hinges.", "jun": "This is good steel, and it wasn't cheap."}},
	"arms": {"name": "The wall of arms", "part": 2, "at": Vector2(600, 318), "tall": 80.0,
		"look": ["Half of the hooks are empty. The army took those weapons when it marched away."], "by": {"jun": "They kept the straightest ones. Somebody here has a good eye."}},
	# --- Guild street
	"sly": {"name": "Chai", "part": 3, "x": 150.0, "left": false, "file": FOLK + "gecko.png",
		"first": ["Buttons! Bottles! Genuine demon teeth! ...All right, they are goat teeth. You have an honest face, so I will tell you the truth.", "Are you going into the guild? They pay well. At least, they pay the people who come back."],
		"again": ["Goat teeth for sale! They came from a lucky goat! Well, it was not THAT lucky."]},
	"guild_door": {"name": "The Adventurers' Guild", "part": 3, "at": Vector2(344, 300), "tall": 96.0, "does": "door", "to": GUILD},
	"tavern_door": {"name": "The Last Lantern", "part": 3, "at": Vector2(584, 318), "tall": 96.0, "does": "door", "to": TAVERN},
	# --- The castle court
	"castle_door": {"name": "The castle doors", "part": 4, "at": Vector2(344, 306), "tall": 90.0,
		"look": ["The doors are shut again. The council is meeting, and two guards with halberds say we are not invited."],
		"by": {"anselm": "She read the sergeant's report about our village, and she said it out loud to everyone. That took courage.", "jun": "She speaks well. Now we'll see if she pays well."}},
	"liese": {"name": "Liese", "part": 4, "x": 480.0, "left": true, "file": FOLK + "woman_a.png",
		"first": ["Are you new in the city? You look like you came a long way. I had a spare room, but I gave it away this morning.", "Last night I barred my door, like the queen told us. Then somebody knocked, and I let them in. She told us that, too."],
		"again": ["It was a rabbit family who knocked, and they have the room now. There are six of them, and they are so noisy! I'd forgotten what a full house sounds like."]},
	# --- Delvers' row: everything one needs to go down, and somebody to buy what comes up
	"nell_door": {"name": "Nell's Goods", "part": 5, "at": Vector2(330, 314), "tall": 92.0, "does": "door", "to": NELL},
	"ottla_door": {"name": "Dalisay's herb shop", "part": 5, "at": Vector2(134, 314), "tall": 92.0, "does": "door", "to": DALISAY},
	"hob_door": {"name": "Hob's delving shop", "part": 5, "at": Vector2(596, 314), "tall": 92.0, "does": "door", "to": HOB},
	"nell": {"name": "Nell", "does": "shop", "part": NELL, "x": 196.0, "left": false, "file": FOLK + "nell.png",
		"first": ["Welcome to Nell's Goods! I sell bread, water and light. You can buy a sword down the street, but nobody ever ate a sword.", "You need one ration each for every road, except the short ones that our soldiers guard. Count the roads there, then count them again for the way back. People always forget the way back."],
		"again": ["I have bread, water and torches. What are you short of?"]},
	"hob": {"name": "Hob", "does": "shop", "part": HOB, "x": 214.0, "left": false, "file": FOLK + "man_c.png",
		"first": ["Torches, tents, medicine! Everything you need for a good day's delving. I've sold to three crews this morning.", "One torch lasts for sixteen rooms, so count them. When it goes out, everything down there knows where you are.", "Count your steps, too. People laugh about that until they have to find the way back in the dark. Then they come back and buy more torches."],
		"again": ["Put your chalk marks on the left wall. Then they'll be on your right on the way home, when your pockets are full."]},
	"ottla": {"name": "Dalisay", "does": "shop", "part": DALISAY, "x": 244.0, "left": false, "file": FOLK + "frog_b.png",
		"first": ["Sit down. I'll be quick. They come up with cuts, burns and a bag of silver, and all they ask me is how soon they can go down again.", "I used to tell them that it was dangerous. Now I just ask them to pay before they leave.", "There is a cure for everything that crawls down there. Take some with you, and I will see less of you."],
		"again": ["Yesterday I sewed up a man who was counting his coins the whole time. He never even said ouch. What do you need?"]},
	"waystone": {"name": "The waystone", "part": 5, "at": Vector2(640, 330), "tall": 84.0,
		"look": ["A maze is carved into the stone. Everyone who goes down touches it, so the middle is worn smooth."],
		"by": {"anselm": "That is only a superstition. ...Did you touch it? Good. So did I.", "jun": "After forty steps and a left turn, the carving is wrong. I think they did that on purpose."},
		"own": {"anselm": "(That is only a superstition. ...I touched it all the same.)"}},
	"agnes": {"name": "Agnes Thorne", "part": 5, "x": 276.0, "left": false, "file": FOLK + "adv_hunter_a.png",
		"first": ["Agnes Thorne. Are you new? Don't look so serious. You go down, you see what's behind the next door, and you come up with something to sell.", "How deep does it go? No idea. Nobody has ever got to the end of it, and that's half the fun."],
		"below": "lab_adv22", "known": ["You made it back up! So did I. Down there I only talk about torches. Up here I talk about money.", "How deep does it go? No idea. Nobody has ever got to the end of it, and that's half the fun."],
		"again": ["Yesterday I found a room with nothing in it but one shoe. I think about that shoe a lot."]},
	"bekele": {"name": "Bekele", "part": 5, "x": 206.0, "left": false, "file": FOLK + "adv_tunneller_a.png",
		"first": ["Good morning! It is Bekele, from the mine. All five of them are eating soup in the refugee quarter, and all five of them are complaining about it. I am so happy!", "I said that I would never go under the ground again. Then I heard what a day in the Abyss pays. Forty coins! The mine paid two."],
		"below": "lab_adv32", "known": ["Good morning! So you found the way back up. That is the part I like best.", "A day in the mine pays two coins. A day in the Abyss pays forty. Now you know why I go."],
		"again": ["I hit a wall yesterday, and it was full of silver. Then I hit a slime. It was not."]},
	# --- The expedition camp
	"gao": {"name": "Gao Shan", "part": 6, "x": 100.0, "left": false, "file": FOLK + "adv_boar_a.png",
		"first": ["Hah! Another crew! Good, the more of you go in front, the fewer things bite me.", "I came for one week. That was two years ago. Every time I want to go home, somebody finds a new staircase."],
		"below": "lab_adv10", "known": ["Hah! You came back up! Good, the more of you go in front, the fewer things bite me.", "I came for one week. That was two years ago. Every time I want to go home, somebody finds a new staircase."],
		"again": ["You hit it, it falls over, and you look in its nest. What is it? How should I know? I only hit it."]},
	"rolf": {"name": "Rolf Carter", "part": 6, "x": 356.0, "left": true, "file": FOLK + "adv_mercenary_c.png",
		"first": ["Twenty years as a soldier, and all I got was a bad knee. One month of delving, and I bought a house. I should have started sooner.", "Who built the place? Couldn't tell you. Somebody who liked stairs."],
		"again": ["We found a door yesterday that nobody has opened before. I couldn't sleep all night. I felt like a boy again!"]},
	"feldor": {"name": "Anurak", "part": 6, "x": 566.0, "left": true, "file": FOLK + "adv_scout_a.png",      # his quest: guild.gd
		"first": ["Do you see those giant stone hands? Everybody asks me what they are. I tell them that they are hands.", "I only want to know if one of them wears a ring. A ring that size! I would never have to work again."],
		"again": ["No ring on the left hand. I checked. Now I'm saving up for a longer rope, so I can look at the right one."]},
	"wenna": {"name": "Wenna", "part": 6, "x": 452.0, "left": true, "file": FOLK + "woman_c.png",
		"first": ["We light a candle for each person who goes down, and they blow it out when they come back. That one is for my husband.", "This is his third trip this week. He says one more, and we can pay for the new roof. He said that about the oven, too."],
		"again": ["His candle is still burning. He'll be filling his pockets, the greedy thing. Supper is getting cold."]},
	# --- The Abyss gate
	"archmage": {"name": "The Unbound Tome", "part": 7, "x": 236.0, "left": false, "file": FOLK + "archmage.png", "needs": "queen",
		"first": ["Mind the chains. They are very old. People keep asking me what they are for, and I keep telling them that I am still reading.", "Wait, stand still. How curious. Everybody else looks at those hands and shivers. You look at them as if you had seen something worse."],
		"options": ["You are mistaken.", "What do you mean?"],
		"replies": ["I am many things, but I am never mistaken. Keep it to yourself, then. I do enjoy having something to look forward to.", "I don't know yet. Do you understand how rare that is for me? Tell me about it when you are ready."],
		"mine": ["A tunnel, going west? And two stone hands drawn beside it? Say that again, slowly. I am writing it down.", "So they want to get into the Abyss from below, where nobody is watching. Well. There is a great deal of silver down there. That will be the reason.",
			"You do not look as if you believe me. Good, that is a useful habit. But tell nobody else about this. Take this for your trouble."],
		"again": ["You cannot go down today. The Abyss kills those who are not ready. Do some work for the guild and grow stronger, and then I will hold the door for you.", "I am still reading the chains. I shall write everything down, and I do mean everything."],
		"open": ["The door is open for you. Take torches, and come back up before you are tired. Hardly anybody does.", "I shall write down everything you tell me, and I do mean everything."]},
	"labyrinth": {"name": "The Abyss", "part": 7, "does": "laby", "at": Vector2(350, 318), "tall": 110.0,
		"look": ["Two stone hands are holding a door shut. They have been holding it for a very long time, but the door has cracked anyway.", "The stairs go down. The candles light the first steps, and after that there is nothing but the dark."],
		"by": {"anselm": "Do not listen to it for too long. It listens back.", "isolde": "People go down there for money. They do it on purpose!", "bertram": "Somebody carved every single fingernail. That's a lot of work for the door of a silver mine."}},
	# --- Inside the guild
	"master": {"name": "Guildmaster Hale", "part": GUILD, "x": 176.0, "left": false, "file": FOLK + "guildmaster.png", "does": "master",
		"first": ["I'm Edric Hale, and I run this guild. I don't know your faces, so you must be new. Everybody is new once.", "Now that I know who you are, the board is yours. Take up to four jobs. A paper tells you what to kill and what it's worth, and I'm the one who pays."],
		"again": ["First go to the board, then to the city gate, then come back to me. It's not complicated.", "If you need more people, go and talk to them. One of the good ones trains out in the street, and another one waits at the old mine."]},
	"quests": {"name": "The jobs board", "part": GUILD, "at": Vector2(345, 306), "tall": 84.0, "does": "board"},
	# Aisling, Amihan and Shizu only talk for now: they cannot be asked along yet
	"maren": {"name": "Aisling", "part": 2, "x": 500.0, "left": false, "file": DIR + "roster/archer_f.png",      # trying a new string
		"first": ["I am Aisling. The woods where I was born have been poisoned, so I came here. This bow needed a new string. So did I.", "I can hear every word that is said in this street. Most of it is about money, and the rest is about supper."],
		"again": ["I have twenty-two arrows and nowhere to go yet. Ask me again when the leaves turn.", "One of the porters is telling a story about a dragon. Last week, it was a large dog."]},
	"tomas": {"part": GUILD, "x": 512.0, "left": true},
	"yue": {"part": 3, "x": 236.0, "left": false},             # by the training dummies
	# --- Inside the cathedral
	"altar": {"name": "The altar", "part": CATHEDRAL, "at": Vector2(306, 306), "tall": 90.0,
		"look": ["The stone is worn smooth in the middle, in the shape of a person. How many have been lying here?"],
		"by": {"anselm": "People say it has a price. I say it is a gift. ...The gift just happens to be a large one.", "isolde": "It smells of candle wax and soap in here. Somebody is working hard."}},
	"bishop": {"name": "Bishop Aldith", "part": CATHEDRAL, "x": 404.0, "left": true, "file": FOLK + "bishop.png", "does": "mend",
		"first": ["Come in, and mind the candles. I am Aldith, the bishop of this cathedral. It is a grand title for somebody who mostly changes bandages.", "If you are wounded, I will heal you. And if one of you dies, bring them to me. I can call the dead back, but the grave does not lend anybody for free."],
		"again": ["The candles are lit, and the altar is clean. What do you need?"],
		"mourn": ["Oh, no. Lay them down here, gently. You did the right thing by carrying them home."],
		"saint": ["The Dawnlit Staff? To me, she is still the girl with the broom. She came here to become a nun, and she swept this floor for two years.", "Every evening, she gave her supper to whoever was sleeping on our steps. She thought that I didn't know.",
			"On the morning of her vows, she knelt just there. Then every candle in this cathedral lit itself, all one hundred and twelve. The goddess had looked for one pure heart, and she found it holding a broom.", "She cried, and not because she was happy. She had only ever wanted a quiet life. But she got up, and she asked me where the soldiers were.",
			"Pure doesn't mean that she is never angry. You should have heard her talk about our soup! It means that she does good when nobody is looking.", "I still have her veil, folded in my drawer. Whenever she comes home, she asks me if I've kept it."]},
	# --- Inside the tavern
	"innkeeper": {"name": "Old Yang", "part": TAVERN, "x": 150.0, "left": false, "file": FOLK + "innkeeper.png", "does": "rest",
		"first": ["Welcome to the Last Lantern! My name is Yang. Mind your head, because the beams are low. I keep hitting them with my horns.", "You look like you've slept on the road for a week. Your first night here is free, and I won't hear a word about it."],
		"again": ["You're back in one piece! Well, mostly. Come and sit down."]},
	"oona": {"name": "Amihan", "part": TAVERN, "x": 290.0, "left": true, "file": DIR + "roster/tidecaller_f.png",
		"first": ["I am Amihan. The river brought me here, but now the river has gone quiet.", "I am waiting for it to speak again. Until then, I listen to the soup. It has less to say, but it is warmer."],
		"again": ["Nothing yet. A river that says nothing is thinking about something.", "Old Yang lets me sit here all day. I keep his water clean, and he pretends not to know why it tastes so good."]},
	# people of our village, once we have let them go (ending.gd, VILLAGERS)
	"bertram": {"part": TAVERN, "x": 214.0, "left": false, "home": true},
	"anselm": {"part": TAVERN, "x": 428.0, "left": true, "home": true},
	"isolde": {"part": TAVERN, "x": 516.0, "left": true, "home": true},
	"jun": {"part": TAVERN, "x": 560.0, "left": true, "home": true},
	"mulu": {"part": TAVERN, "x": 372.0, "left": true, "needs": "lab_mulu"},      # once she is out of the Abyss
	"sela": {"name": "Shizu", "part": 5, "x": 474.0, "left": true, "file": DIR + "roster/ninja_f.png",
		"first": ["I'm Shizu. Don't ask what I left behind, and I won't ask what you're running towards.", "This is the best corner on the row. I can see every door and every hand in the street."],
		"again": ["You walk too loudly. I heard you two streets away.", "I'm still deciding about this city. And about you."]},
}

# Nobody in the capital looks like somebody else there (test_company.gd). That goes for the hero too: whoever would be
# of the same class and sex is a man instead of a woman, or a woman instead of a man (company.sex_of). They
# also have another name then (doubles.gd).

static func person(company, id: String) -> Dictionary:
	var d: Dictionary = PEOPLE[id]
	if not d.has("file") or not company.Doubles.other(company, id):
		return d
	d = d.duplicate(true)
	d.file = company.look_of(id, d.file)
	for k in ["first", "again"]:
		d[k] = d[k].map(func(t): return company.Doubles.tell(company, t))
	d.name = company.Doubles.name_of(company, id)
	return d


# An adventurer who looks just like the hero is not in today.
static func is_out(company, who: String) -> bool:
	var me = company.party.leader()
	return who == "roster/%s_%s" % [me.cls, me.sex] or (who == "citizens/washerwoman" and "let_go" in company.flags.get("deeds", []))


# What bread costs depends on the demons' depot: did we take the food back, or burn it?
const BREAD := {"food": -1, "burnt": 2}
static func price(company, g: Array) -> int:
	var more := 0
	for d in company.flags.get("deeds", []):
		more += int(BREAD.get(d, 0)) if g[0] == "rations" else 0
	return int(g[2]) + more


const CROWD := {
	"city_refugees": [["guard_a", 74, false], ["rabbit_a", 604, true],
		["citizens/man_baker", 143, false], ["citizens/washerwoman", 278, false]],
	"city_square": [["guard_b", 60, false], ["citizens/turtle", 300, true],
		["citizens/basket_wine", 566, true], ["citizens/woman_blue", 320, false, {"walk": 230.0}]],
	"city_smiths": [["man_b", 70, false], ["citizens/watchman", 440, true],
		["citizens/man_porter", 150, false], ["citizens/boar_blue", 370, true]],
	"city_guild": [["citizens/deer_blue", 446, true], ["citizens/kid_blue", 500, true, {"walk": 110.0, "pace": 1.6}],
		["citizens/woman_basket", 330, false, {"walk": 220.0}]],
	"city_castle": [["bodyguard", 252, false], ["dawn_guard_a", 388, true],
		["citizens/royal_scribe", 108, false], ["citizens/rabbit_green", 330, false, {"walk": 210.0, "pace": 0.85}]],
	"city_delvers": [["citizens/girl_green", 526, true], ["citizens/man_scholar", 320, false, {"walk": 220.0}], ["citizens/market_woman", 400, true]],
	"city_camp": [["citizens/frog_moss", 226, false]],
	"city_labyrinth": [["guard_f", 118, false], ["guard_d", 520, true]],
	"cathedral": [["man_d", 520, true], ["citizens/nun", 150, false]],
	"tavern": [["citizens/cook", 86, false]],
	# adventurers between two jobs (whoever looks like the hero is out today)
	"city_guildhall": [["roster/talisman_m", 252, false], ["roster/tidespear_f", 430, true], ["roster/druid_f", 556, true, {"far": true}]],
	# customers
	"shop_nell": [["citizens/woman_ochre", 96, false], ["citizens/guard_wine", 516, true]],
	"shop_ottla": [["citizens/rabbit_rust", 116, false], ["dawn_guard_b", 520, true]],
	"shop_hob": [["adv_hunter_b", 424, false], ["adv_boar_c", 520, true]],
	# outside the walls: soldiers, and the people they stand in front of
	"queens_fields": [["guard_d", 520, true], ["guard_b", 566, false], ["woman_c", 610, true]],
	"border_camp": [["guard_c", 316, false], ["guard_e", 520, true]],
	"stone_bridge": [["guard_b", 520, false], ["guard_d", 580, true]],
	"long_field_third": [["guard_d", 420, false], ["guard_e", 462, false]],      # there is room for the lieutenant
	"long_field": [["guard_c", 300, false], ["guard_d", 404, false], ["guard_e", 446, false]],
	"speech": [["guard_b", 14, false], ["rabbit_a", 118, false], ["dwarf_b", 170, false], ["deer_a", 566, true], ["man_a", 604, true],
		["citizens/man_baker", 66, false, {"far": true}], ["citizens/woman_blue", 146, false, {"far": true}], ["citizens/man_scholar", 450, true, {"far": true}], ["citizens/woman_basket", 500, true, {"far": true}], ["citizens/frog_plum", 546, true, {"far": true}], ["citizens/man_porter", 586, true, {"far": true}]],
}
