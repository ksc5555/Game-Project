extends RefCounted
# The Grand City: eight streets joined by arrows, entered at the refugee quarter, and two rooms
# behind doors (the guild, the tavern). Same layout as scripts/data/forest.gd (things to look
# at) and scripts/data/village.gd (people, recruits).
#
# PARTS      the streets, left to right, then the rooms ("out": street and spot outside the door)
# PEOPLE     things: at (picture px), tall, look, by     people: x (screen px), left, file, first, again
#            recruits have neither: their picture and words come from Cfg.CANDIDATES (same id)
#            does: door (to) | rest | board | master | gate | shop | mend      needs: a flag that must be set first
# CONTRACTS  what hangs on the quest board: where, against whom, for how much
# CROWD      people who only stand there, per place ("speech" = before the castle's doors, where the queen speaks)

const DIR := "res://assets/sprites/characters/"
const FOLK := DIR + "city/"

const STREETS := 8
const GUILD := 8
const TAVERN := 9
const CATHEDRAL := 10
const PARTS := [
	{"place": "city_refugees", "name": "The refugee quarter"},
	{"place": "city_square", "name": "Cathedral square"},
	{"place": "city_smiths", "name": "Smiths' street"},
	{"place": "city_guild", "name": "Guild street"},
	{"place": "city_castle", "name": "The castle court"},
	{"place": "city_delvers", "name": "Delvers' row"},
	{"place": "city_camp", "name": "The expedition camp"},
	{"place": "city_labyrinth", "name": "The Labyrinth gate"},
	{"place": "city_guildhall", "name": "The Adventurers' Guild", "out": [3, 320.0]},
	{"place": "tavern", "name": "The Last Lantern", "out": [3, 560.0]},
	{"place": "cathedral", "name": "The great cathedral", "out": [1, 320.0]},
]
const CASTLE := 4
const LAST := ""
const FIGHTS := {}                  # no fighting in the streets

const BED := 5                      # gold for a night at the tavern (the first one is free)

const MEND := 4                     # gold for each wounded person at the cathedral (the first visit is free)
const REVIVAL := {                  # what Bishop Aldith says at the altar (%s = the name)
	"warn": ["Hear me out first. The grave has already given %s back once. The more often I ask, the more likely it is to refuse.", "If it refuses, nothing will be left but ash, and then nobody can help. Do you want me to try?"],
	"back": ["Breathe, %s. Slowly. You are safe, and your friends are here.", "Let them rest tonight. And please be careful, because the next time will be harder."],
	"ash": ["I called, and I called again. Nobody answered.", "%s is gone. I am so sorry. I have put their things together for you."],
}

# What is sold, by whom: [supply, how many, gold, words]
const GOODS := {
	"nell": [
		["rations", 5, 4, "5 rations"],
		["water", 2, 1, "2 waterskins, filled"],
		["torches", 2, 1, "2 torches"],
		["medicine", 1, 4, "1 bottle of medicine"],
	],
	"hob": [
		["camp_kits", 1, 6, "1 camp kit"],
		["torches", 5, 2, "5 torches, tied"],
		["medicine", 1, 4, "1 bottle of medicine"],
	],
}

const MINE_NEWS := 25                # what the Archmage pays for the news from the old mine
const MINE_XP := 70

# Papers on the guild's board. The place itself is on the war map (scripts/data/missions.gd, "paper").
const CONTRACTS := {
	"chapel": {"name": "The chapel on the road", "gold": 15, "xp": 50, "take": "Nobody has come back from a chapel east of the queen's fields. We leave by the city gate."},
	"fields": {"name": "Hounds in the burned fields", "gold": 20, "xp": 60, "take": "Hounds are hunting in the barley fields beyond the queen's fields. We leave by the city gate."},
}

const PEOPLE := {
	# --- The refugee quarter
	"west_gate": {"name": "The city gate", "part": 0, "at": Vector2(54, 318), "tall": 74.0, "does": "gate",
		"look": ["The gate is still open, and people are still coming in."], "by": {}},
	"board": {"name": "Wall of names", "part": 0, "at": Vector2(156, 318), "tall": 72.0,
		"look": ["There are hundreds of little papers with names on them. Under every name, it says: \"Has anyone seen them?\"", "I should add the names of our people."],
		"by": {"anselm": "Let me write them. I know how each of them spelled their name.", "bertram": "Garrick, Hesper and Osric. ...Give me the pen."}},
	"mirel": {"name": "Ligaya", "part": 0, "x": 232.0, "left": false, "file": FOLK + "frog_a.png",
		"first": ["Shh, she has only just fallen asleep. We spent forty nights on the river, and now she sleeps in a queue for soup.", "She has never seen our marsh. I tell her stories about it, but I leave out the ending."],
		"again": ["She smiled at the big fellow with the pack. He pretended not to notice."]},
	"edda": {"name": "Edda", "part": 0, "x": 322.0, "left": true, "file": DIR + "village/farmer.png",
		"first": ["They gave me a ladle before they gave me a bed. That suits me fine.", "Eat something. You look like you've died."],
		"again": ["I need fourteen bowls for our people. I keep setting out more than that."]},
	"tilly": {"name": "Tilly", "part": 0, "x": 430.0, "left": true, "file": DIR + "village/girl.png",
		"first": ["Pip cried, but I didn't.", "You knew, didn't you? You knew before anybody else. I won't tell."],
		"again": ["Duchess laid an egg today. It was a real one!"]},
	"dorrim": {"name": "Girma", "part": 0, "x": 534.0, "left": true, "file": FOLK + "dwarf_a.png",
		"first": ["Everything I own is on my back, and I'm not putting it down. If I put it down here, this becomes my home. I already had a home.", "It was under the mountain. Do not ask me which one."],
		"again": ["The pot? It was my grandmother's. She would skin me if I sold it."]},
	# --- Cathedral square
	"cathedral_door": {"name": "The great cathedral", "part": 1, "at": Vector2(344, 274), "tall": 104.0,
		"does": "door", "to": CATHEDRAL},
	"saintess": {"name": "The Dawnlit Staff", "part": 1, "x": 416.0, "left": true, "file": DIR + "story/saintess.png", "after": "fort",
		"first": ["You found me. Out there, I shout at orcs. In here, I light one hundred and twelve candles, and nobody is allowed to talk to me before the last one.", "As long as they burn, no demon can walk through these walls. That's why I can't come with you. I wish I could."],
		"again": ["The soldiers sing about me now. Most of the song isn't true, but the part about you is.", "Do you want to know a secret? I'm afraid every single time. I just do it loudly."]},
	"yarrow": {"name": "Old Cathal", "part": 1, "x": 190.0, "left": false, "file": FOLK + "elf_a.png",
		"first": ["This is a cutting from a tree at home. People tell me it is dead.", "I water it anyway. What else would I do with my mornings?"],
		"again": ["Look, just there! Don't you see it? I thought I saw some green."]},
	"corvin": {"name": "Lu Shan", "part": 1, "x": 486.0, "left": true, "file": FOLK + "deer_a.png",
		"first": ["We were chased by wolves with fire in their fur. I outran them on three legs, so don't you pity me.", "My sect held the mountain pass for a whole day so that the rest of us could escape. Someone should remember that."],
		"again": ["My bad leg tells me when it is going to rain. It has been wrong every time."]},
	# --- Smiths' street
	"brunna": {"name": "Almaz", "does": "smith", "part": 2, "x": 236.0, "left": false, "file": FOLK + "brunna.png",
		"first": ["I am Almaz, daughter of Desta. That forge is older than I am, and its fire has never once gone out.", "I had thirty smiths. Only three are left, because the rest marched east with the army. Bring me demon iron, and I'll make your weapons better."],
		"again": ["Hold it like a tool, not like a prayer. There, that's better.", "Come back when you have some iron. I'll be here. Somebody has to feed the fire."]},
	"forge": {"name": "The forge", "part": 2, "at": Vector2(372, 318), "tall": 90.0,
		"look": ["There is room here for thirty smiths, but only one fire is burning.", "Garrick would have wept with joy at that anvil."],
		"by": {"bertram": "He would have asked her about her hinges.", "jun": "This is good steel, and it wasn't cheap."}},
	"arms": {"name": "The wall of arms", "part": 2, "at": Vector2(600, 318), "tall": 80.0,
		"look": ["Half of the hooks are empty. The army took those weapons when it marched away."], "by": {"jun": "They kept the straightest ones. Somebody here has a good eye."}},
	# --- Guild street
	"sly": {"name": "Chai", "part": 3, "x": 150.0, "left": false, "file": FOLK + "gecko.png",
		"first": ["Buttons! Bottles! Genuine demon teeth! ...All right, they are goat teeth. You have an honest face, so I will tell you the truth.", "Are you going into the guild? They pay well. At least, they pay the people who come back."],
		"again": ["Goat teeth for sale! They came from a lucky goat! Well, it was not THAT lucky."]},
	"nell": {"name": "Nell", "does": "shop", "part": 3, "x": 478.0, "left": true, "file": FOLK + "nell.png",
		"first": ["Welcome to Nell's Goods! I sell bread, water and light. You can buy a sword down the street, but nobody ever ate a sword.", "You need one ration each for every road you travel. Count the roads there, then count them again for the way back. People always forget the way back."],
		"again": ["I have bread, water and torches. What are you short of?"]},
	"guild_door": {"name": "The Adventurers' Guild", "part": 3, "at": Vector2(344, 300), "tall": 96.0, "does": "door", "to": GUILD},
	"tavern_door": {"name": "The Last Lantern", "part": 3, "at": Vector2(584, 318), "tall": 96.0, "does": "door", "to": TAVERN},
	# --- The castle court
	"castle_door": {"name": "The castle doors", "part": 4, "at": Vector2(344, 306), "tall": 90.0,
		"look": ["The doors are shut again. The council is meeting, and two guards with halberds say we are not invited."],
		"by": {"anselm": "She read the sergeant's report about our village, and she said it out loud to everyone. That took courage.", "jun": "She speaks well. Now we'll see if she pays well."}},
	"liese": {"name": "Liese", "part": 4, "x": 480.0, "left": true, "file": FOLK + "woman_a.png",
		"first": ["You're one of the fourteen, aren't you? I have a spare room. It isn't much, but it has a door.", "Last night I barred my door, like the queen said. Then I took the bar off again, like she said."],
		"again": ["A rabbit family has the room now. There are six of them, and they are so noisy! I'd forgotten what a full house sounds like."]},
	# --- Delvers' row: everything one needs to go down, and somebody to buy what comes up
	"hob": {"name": "Hob", "does": "shop", "part": 5, "x": 372.0, "left": true, "file": FOLK + "man_c.png",
		"first": ["I sell rope! You get fifty paces of it, and you should tie a knot every ten. People laugh at the knots, until they have to count them on the way back in the dark.", "You need a lantern, two flasks of oil and some chalk. If you won't take the chalk, I won't sell you anything. I want customers who come back."],
		"again": ["Put your chalk marks on the left wall when you go down. Always the left. Then they'll be on your right when you come home."]},
	"ottla": {"name": "Dalisay", "part": 5, "x": 150.0, "left": false, "file": FOLK + "frog_b.png",
		"first": ["If you have cuts, burns or broken bones, please sit on the left. If you hear someone calling your name when nobody is there, please sit on the right.", "The people on the right are quieter. They worry me more."],
		"again": ["Drink water and get some sleep. If you dream about stairs, wake up and come to see me."]},
	"waystone": {"name": "The waystone", "part": 5, "at": Vector2(640, 330), "tall": 84.0,
		"look": ["A maze is carved into the stone. Everyone who goes down touches it, so the middle is worn smooth."],
		"by": {"anselm": "That is only a superstition. ...Did you touch it? Good. So did I.", "jun": "After forty steps and a left turn, the carving is wrong. I think they did that on purpose."}},
	# --- The expedition camp
	"ragna": {"name": "Captain Orla", "part": 6, "x": 248.0, "left": false, "file": FOLK + "adv_duellist_a.png",
		"first": ["We're the third crew of the Copper Lantern. In spring, we were the first crew. Don't ask what happened to the second.", "The halls move, but never while you're looking. You mark a wall, and when you come back, the mark is on a different wall."],
		"again": ["We're going down again when the bell rings. We'll be back by supper. At least, that's what we always say."]},
	"feldor": {"name": "Anurak", "part": 6, "x": 566.0, "left": true, "file": FOLK + "adv_scout_a.png",
		"first": ["On a clear day, you can see the giant stone hands from here. The old books cannot agree on whose hands they are.", "One book says that a giant is holding the door shut. Another says that the giant is trying to open it. I sleep badly either way."],
		"again": ["The hands haven't moved. I measure them every morning. Someone should."]},
	"wenna": {"name": "Wenna", "part": 6, "x": 452.0, "left": true, "file": FOLK + "woman_b.png",
		"first": ["We light one candle for each person who goes down. When they come back up, they blow out their own candle.", "That one is for my husband. It's a good candle. It burns slowly."],
		"again": ["His candle is still burning. That doesn't mean anything yet."]},
	# --- The Labyrinth gate
	"archmage": {"name": "The Unbound Tome", "part": 7, "x": 236.0, "left": false, "file": FOLK + "archmage.png", "needs": "queen",
		"first": ["Mind the chains. The people who forged them knew exactly what they were locking in. Nobody has known since then, but soon I will.", "Wait, stand still. How curious. You smell of a day that has already happened."],
		"options": ["You are mistaken.", "What do you mean?"],
		"replies": ["I am many things, but I am never mistaken. Keep your secret, then. I do enjoy having something to look forward to.", "I don't know yet. Do you understand how rare that is for me? Tell no one else, and tell me when you are ready."],
		"mine": ["A tunnel, going west? And two stone hands drawn beside it? Say that again, slowly. I am writing it down.", "Then this war is not about land, and it is not about the crown. They want to open the Labyrinth from below, where nobody is watching.",
			"The War clan does not think of such things by itself. Somebody has told them what is asleep down there. Take this, and go on being useful."],
		"again": ["You cannot go down today. The Labyrinth kills those who are not ready. Do some work for the guild and grow stronger, and then I will hold the door for you.", "I am going down at first light. I shall write everything down, and I do mean everything."]},
	"labyrinth": {"name": "The Labyrinth", "part": 7, "does": "laby", "at": Vector2(350, 318), "tall": 110.0,
		"look": ["Two stone hands are holding a door shut. They have been holding it for a very long time, but the door has cracked anyway.", "The stairs go down, and the light at the bottom is the wrong colour."],
		"by": {"anselm": "Do not listen to it for too long. It listens back.", "isolde": "People go down there for money. They do it on purpose!", "bertram": "Those hands aren't there to keep us out. Look at the fingers. They're keeping something in."}},
	# --- Inside the guild
	"master": {"name": "Guildmaster Hale", "part": GUILD, "x": 176.0, "left": false, "file": FOLK + "guildmaster.png", "does": "master",
		"first": ["I'm Edric Hale, and I run this guild. You're the ones from the village, so I don't need to warn you about danger.", "The work is on the board. Take one job, and up to three bounties. A bounty tells you what to kill and what it's worth, and I'm the one who pays."],
		"again": ["First go to the board, then to the city gate, then come back to me. It's not complicated.", "If you need more people, walk through the city. The good ones don't sit in here. Ask at the forge, the cathedral, the well and Delvers' Row."]},
	"quests": {"name": "The quest board", "part": GUILD, "at": Vector2(345, 306), "tall": 84.0, "does": "board"},
	"maren": {"part": GUILD, "x": 432.0, "left": true},
	"tomas": {"part": GUILD, "x": 512.0, "left": true},
	"yue": {"part": 3, "x": 236.0, "left": false},             # by the training dummies
	"bailian": {"part": CATHEDRAL, "x": 164.0, "left": false}, # for hire (scripts/data/guild.gd): charms for the dead
	"hiraya": {"part": 5, "x": 536.0, "left": true},           # guards the delvers' row
	"brigid": {"part": 1, "x": 566.0, "left": true, "after": "bridge"},      # at the well
	"dawit": {"part": 2, "x": 450.0, "left": true, "after": "fort"},         # at the forge
	# --- Inside the cathedral
	"altar": {"name": "The altar", "part": CATHEDRAL, "at": Vector2(306, 306), "tall": 90.0,
		"look": ["The stone is worn smooth in the middle, in the shape of a person. How many have been lying here?"],
		"by": {"anselm": "People say it has a price. I say it is a gift. ...The gift just happens to be a large one.", "isolde": "It smells of candle wax and soap in here. Somebody is working hard."}},
	"bishop": {"name": "Bishop Aldith", "part": CATHEDRAL, "x": 404.0, "left": true, "file": FOLK + "bishop.png", "does": "mend",
		"first": ["Come in, and mind the candles. I am Aldith, the bishop of this cathedral. It is a grand title for somebody who mostly changes bandages.", "If you are wounded, I will heal you. And if one of you dies, bring them to me. I can call the dead back, but the grave does not lend anybody for free."],
		"again": ["The candles are lit, and the altar is clean. What do you need?"],
		"mourn": ["Oh, no. Lay them down here, gently. You did the right thing by carrying them home."]},
	# --- Inside the tavern
	"innkeeper": {"name": "Old Yang", "part": TAVERN, "x": 150.0, "left": false, "file": FOLK + "innkeeper.png", "does": "rest",
		"first": ["Welcome to the Last Lantern! My name is Yang. Mind your head, because the beams are low. I keep hitting them with my horns.", "You're the ones who escaped the fire. Your first night here is free, and I won't hear a word about it."],
		"again": ["You're back in one piece! Well, mostly. Come and sit down."]},
	"oona": {"part": TAVERN, "x": 290.0, "left": true},
	"mulu": {"part": TAVERN, "x": 372.0, "left": true, "needs": "lab_mulu"},      # once she is out of the Labyrinth
	"sela": {"part": TAVERN, "x": 452.0, "left": true},
}

const CROWD := {
	"city_refugees": [["guard_a", 74, false], ["rabbit_a", 604, true]],
	"city_square": [["guard_b", 60, false], ["man_a", 300, true]],
	"city_smiths": [["man_b", 70, false], ["guard_b", 520, false]],
	"city_guild": [["guard_a", 398, true]],
	"city_castle": [["man_c", 112, false], ["bodyguard", 252, false], ["bodyguard", 388, true], ["dwarf_b", 592, true]],
	"city_delvers": [["adv_tunneller_a", 262, false], ["adv_hunter_a", 446, true]],
	"city_camp": [["adv_boar_a", 100, false], ["adv_mercenary_a", 356, true]],
	"city_labyrinth": [["guard_b", 118, false], ["guard_a", 430, false], ["adv_hunter_b", 522, true], ["adv_scout_b", 598, true]],
	"city_guildhall": [["adv_boar_b", 256, false], ["adv_tunneller_b", 400, true], ["deer_b", 566, true]],
	"cathedral": [["woman_c", 92, false], ["man_a", 520, true]],
	"tavern": [["man_c", 206, true], ["adv_duellist_b", 392, true], ["dwarf_a", 520, true]],
	# outside the walls: soldiers, and the people they stand in front of
	"queens_fields": [["guard_d", 520, true], ["guard_b", 566, false], ["woman_c", 610, true]],
	"border_camp": [["guard_c", 316, false], ["guard_e", 520, true]],
	"stone_bridge": [["guard_b", 520, false], ["guard_d", 580, true]],
	"long_field": [["guard_c", 300, false], ["guard_d", 404, false], ["guard_e", 446, false]],
	"speech": [["guard_b", 14, false], ["rabbit_a", 118, false], ["dwarf_b", 170, false], ["deer_a", 566, true], ["man_a", 604, true]],
}
