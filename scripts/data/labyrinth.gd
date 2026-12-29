extends RefCounted
# The Abyss (GDD Part 7), a fixed map of squares; every square is one painted screen. Left and
# right on the screen are west and east, the archway in the back wall is north, and back towards us
# is south. Shown by scripts/world/labyrinth_scene.gd.
#
#   Floor 1, The Worn Stair     two storeys: the halls, and the rat runs under them (the Gnaw-mother)
#   Floor 2, The Empty Cells    behind the gate Mulu opened. The Unremembered, who killed her party, has the last
#                               room, the only way to floor 3; Mulu is in the cell next door
#
# A cell is counted through all storeys: storey * STOREY + row * W + column.
#
# company.flags.lab     this descent: {on, cell, torch, bag, gear, since, done, opened}
# company.flags         lab_seen (squares on the map), lab_bars (doors unbarred, by the square south
#                       of them), lab_mother / lab_two (the bosses are gone), lab_mulu (she is safe),
#                       lab_gate (floor 2 is open), lab_done / lab_done2 (the Unbound Tome has paid)
# Monsters and chests come back with every descent; the map, the bars and the bosses do not.

const Cfg = preload("res://scripts/core/cfg.gd")
const Growth = preload("res://scripts/data/growth.gd")
const W := 7
const H := 5
const STOREY := W * H
# One letter per room, - and | where two squares join, = where a bar lies across the door
# (it can only be lifted from the north). A square with a way north must be a or n.
#   s stair to the city   t steps down   u steps up   d the gate   h k hall   b broken hall   a arch
#   c dead delvers' camp   v vault   n nest   e f cells   g the last cell (round door)   x the gate to floor 3 behind it
const PLANS := [
	[
		"v-h-b   b-k-t",
		"    |   |   =",
		"b-h-a-k-a   a",
		"|     |     |",
		"a-h   a-b-h-a",
		"  |   |   |  ",
		"c-a-k-a-h-a-v",
		"    |   |    ",
		"    a-s-a    ",
	], [
		"d-h-v   v-b-c",
		"|       |   |",
		"n-k-b-h-a-k-a",
		"  =         |",
		"v-a-h-b   h-a",
		"  |   |     |",
		"  a-k-a-h-b-a",
		"    |   |    ",
		"  c-a-u-a-v  ",
	], [
		"v-c-a-g-x b-v",
		"|   |     |  ",
		"a-f-a-e-b-a-e",
		"=           |",
		"a-e   v-f-h-a",
		"|       |   |",
		"a-b-e-f-a-e-a",
		"    |       |",
		"v-f-a-u-e-h-a",
	],
]
const NAMES := ["Floor 1: The Worn Stair", "Floor 1: The Rat Runs", "Floor 2: The Empty Cells"]
const LEVEL := [3, 5, 8]            # how strong the monsters are (growth.gd toughness)
const FIERCE := [1.13, 0.98, 1.14]   # and this much more than on the war map: down here nobody goes easy on us
const LAST := 1.37                 # and the thing in the last cell on top of that
const RICH := [1.0, 1.6, 2.6]       # gold, compared with the first storey
const ROOMS := {"s": ["laby_stair", "The foot of the stair"], "t": ["laby_arch_b", "The steps down"], "u": ["laby_arch_b", "The steps up"], "d": ["laby_gate", "The barred gate"], "x": ["laby_down", "The gate to floor 3"],
	"h": ["laby_hall", "Hall of bowed gods"], "k": ["laby_hall_b", "Hall of bowed gods"], "b": ["laby_broken", "Broken hall"], "a": ["laby_arch", "Crossing"],
	"c": ["laby_camp", "A cold camp"], "v": ["laby_vault", "Candlelit niche"], "n": ["laby_nest", "The heap"], "e": ["laby_cells", "The empty cells"], "f": ["laby_cells_b", "The empty cells"], "g": ["laby_prison", "The last cell"]}
const COLD := {"a": "laby_arch_2", "u": "laby_arch_b_2", "b": "laby_broken_2", "v": "laby_vault_2", "c": "laby_camp_2", "h": "laby_hall_b_2"}      # the same rooms on floor 2
const DIRS := {"w": -1, "e": 1, "n": -W, "s": W}
const BACK := {"w": "e", "e": "w", "n": "s", "s": "n"}
const START := 31                   # the stair up
const NEST := 42                    # the Gnaw-mother
const PRISON := 73                  # the Unremembered
const GATE := 35
const DEEP_GATE := 74               # behind the last cell: the way to floor 3 (not built yet)
const DOWN := {6: 66, 35: 101}      # steps: from this square to that one, and back
const BARS := [13, 50, 84]          # the squares south of the bars
# Who waits where (front first), until this descent has beaten them. Floor 1 is for slimes, rats and
# snuffers (and a few moths); whatever tries to look human lives on floor 2, with hardly a rat.
const FOES := {
	23: ["dreg", "dreg"], 15: ["moth", "moth"], 18: ["snuffer", "dreg", "dreg"], 9: ["snuffer", "dreg", "rat"], 11: ["rat", "rat", "dreg"],
	26: ["rat", "rat", "moth"], 20: ["snuffer", "snuffer"], 1: ["dreg", "dreg", "snuffer"], 4: ["rat", "rat", "snuffer"],
	# the rat runs
	40: ["rat", "rat", "moth"], 44: ["snuffer", "dreg", "dreg"], 46: ["rat", "dreg", "dreg"], 51: ["dreg", "dreg", "dreg"], 55: ["rat", "rat", "rat"],
	58: ["snuffer", "snuffer", "dreg"], 59: ["moth", "moth", "snuffer"], 61: ["rat", "rat", "snuffer"], 42: ["mother", "rat", "rat"],
	# the empty cells
	75: ["weeper", "dreg", "dreg"], 78: ["face", "face", "dreg"], 80: ["weeper", "dreg", "snuffer"], 81: ["face", "dreg", "dreg"], 83: ["hollow", "dreg", "dreg"], 85: ["dreg", "dreg", "dreg", "snuffer"],
	88: ["weeper", "weeper"], 90: ["face", "face", "snuffer"], 92: ["weeper", "face"], 94: ["hollow", "rat", "snuffer"], 96: ["weeper", "dreg", "dreg"], 99: ["face", "dreg", "snuffer"], 103: ["hollow", "weeper"],
	73: ["unremembered", "dreg", "dreg"],
}
# "The Other Arm" (guild.gd, feldor): while Anurak looks for his ring he walks with us on floor 1,
# wet marks lead west from the stair, and the slime that has his arm waits in this square.
const ARM := 7
const ARM_FOES := ["swallower", "rat", "dreg", "snuffer"]
const ARM_MARKS := {
	30: ["Wet marks", ["Something wide and wet has crept along the wall here. In the middle of the slime there are five small prints, in a row. Fingers."]],
	22: ["Wet marks", ["More slime, and a handprint in it. It is as high as an arm would hang, if the arm had somebody to hang from."]],
	14: ["Scratches", ["Four scratches in the stone, and one thin silver line. A ring did that. It is close."]],
}
const ARM_LEADER := ["There's an arm sticking out of that slime. Is it... waving at us?"]
const ARM_HIS := ["That's mine! I would know it anywhere. Hello! Hello there!", "It was always the friendly one."]
const ARM_FIGHT := ["The rest of it doesn't look friendly. Get ready!"]
const ARM_WON := ["There you are. Come here, my beauty. No, not you. The ring."]
const ARM_KEEP := "Don't you want the arm?"
const ARM_NO := ["Keep it. I have two.", "Most crews would have told me to buy another ring. So here is my offer: I carry your light, and you never pay me for it."]
const ARM_ASK := ["Come with us, Anurak.", "Not now, Anurak."]
const ARM_JOINS := ["Good. Walk where I shine, and you will only bump into large things."]
const ARM_WAITS := "Then I will go back to the camp and look at the hands. You know where to find me."
const LAMP := 4                     # squares longer that a torch burns while the lamplighter looks after it
const AFTER := {42: ["rat", "rat", "rat"], 73: ["hollow", "weeper", "snuffer"]}      # who moves in once the boss is gone
const WANDERERS := [
	[["dreg", "dreg"], ["rat", "rat"], ["rat", "dreg"], ["snuffer", "dreg"], ["moth", "moth"]],
	[["rat", "rat", "rat"], ["rat", "rat", "dreg"], ["snuffer", "rat"], ["dreg", "dreg", "snuffer"]],
	[["weeper", "dreg", "dreg"], ["hollow", "dreg"], ["dreg", "dreg", "dreg", "rat"], ["face", "weeper"]],
]
# Who can come out of the dark in the middle of a fight when no torch burns, on each floor (rules.gd PROWL).
const PROWLERS := [["dreg", "rat"], ["dreg", "rat"], ["dreg", "dreg", "face"]]
# On a square already walked: how likely something finds us, on each floor. The light keeps them away.
const WANDER := {"bright": [0.02, 0.02, 0.03], "low": [0.14, 0.14, 0.17], "dark": [0.28, 0.28, 0.33]}
const LOW := 5                      # so few squares left: the torch burns low
const REST_BETWEEN := 3             # squares between two of them
const TORCH := 16                   # squares one torch burns
const BREATH := 0.35                # of their health comes back after a fight (0.25 on the roads): there are many fights in one descent
# Stress for everyone: each square, by the light and the floor. Without a torch also every DARK_EVERY seconds we stand or
# walk there (not while somebody talks or a page is open), and every round of a fight (rules.gd DARK_ROUND).
const SQUARE_MIND := {"bright": [2, 2, 3], "low": [3, 3, 4], "dark": [4, 5, 6]}
const DARK_MIND := 1
const DARK_EVERY := 2.0
# Every chest is locked. Anybody may try, once per chest, but after PICK_TRIES the lock jams until the next
# descent. Dexterity makes the chance, Luck multiplies it: (PICK_BASE + PICK_STEP for each point of Dexterity
# above PICK_FROM) x (1 + PICK_LUCK for each point of Luck above the usual). Each point helps less than the one
# before: the chance only creeps towards PICK_TOP and never gets there, or towards PICK_TOP_THIEF for thieves.
const PICK_TRIES := 2
const PICK_BASE := 0.07
const PICK_STEP := 0.09
const PICK_FROM := 4
const PICK_LUCK := 0.25
const PICK_TOP := 0.6
const PICK_TOP_THIEF := 0.75
# What thieves have learnt on top.
const PICK_CRAFT := {"ninja": 0.25, "stalker": 0.15}
const PICK_DEEP := 0.1               # the wardens' locks on floor 2 are better
const CHEST_GEAR := 0.75             # chance of something to wear; otherwise more supplies
const CHEST_DEEP := 0.4              # on floor 2: chance that it is something only the Abyss has
const CHESTS := {0: {"gold": [16, 32], "words": ["These are a king's coins, but I've never heard of this king.", "And look, nobody forced the lock. Somebody left this here for us to find."]},
	27: {"gold": [8, 20], "words": ["There are candles all around it, and every one of them is lit.", "Who lights them?"]},
	37: {"gold": [12, 24], "words": ["The rats have not touched this one. They have not even touched the candles."]},
	39: {"gold": [8, 18], "words": ["There is a stone face above it, with its eyes closed.", "(I would rather it stayed that way.)"]},
	49: {"gold": [8, 18], "words": ["That lock is older than the city, and it still works. Worked."]},
	68: {"gold": [6, 14], "words": ["Somebody has scratched a line for every visitor. We are number three hundred and six."]},
	70: {"gold": [12, 22], "words": ["This belonged to the wardens. They left all of it behind, and they left in a hurry."]},
	76: {"gold": [12, 22], "words": ["The candles are warm, but there is no wax on the floor. Nobody lit these today, or any other day."]},
	87: {"gold": [8, 16], "words": ["The dust is thick here, and ours are the only footprints. So who lit the candles?"]},
	98: {"gold": [8, 16], "words": ["These things were taken from prisoners. Each one has a number, and none of them has a name."]}}
const MEET := {
	"dreg": "It has a key inside it. What do you think it used to open?", "rat": "That is no ordinary rat. Rats don't stand up, and they don't glow.",
	"moth": "Hold the torch low. They want the light, not us.",
	"snuffer": "Keep the torch away from that one!", "face": "Hello? ...No, wait. That isn't a person.", "unremembered": "Those are helmets in there, and three of them are new. That thing used to be people.",
	"mother": "That's not a heap. That's a nest. And she's awake!", "weeper": "It's crying. Don't listen to it. Cover your ears!", "hollow": "It's waving at us. I think it's trying to remember how.",
}
const WALK_ON := "Something moved behind us, where we have already been."
# What there is to look at. A number in front: only on that storey.
const LOOKS := {
	"s": ["There are ropes, chalk and candles here. Everybody starts out tidy.", "It is still daylight up there."],
	"h": ["Here is a whole row of stone gods. They aren't looking at us. They're looking at the floor.", "Every one of them is looking down, as if something there might get up."],
	"1h": ["There are gods down here as well. The rats have gnawed at everything else, but they have left the statues alone."],
	"2h": ["These gods have turned their backs on the cells. Somebody carved them that way."],
	"k": ["These gods bow their heads, too. Somebody has chiselled the eyes out of this one.", "Maybe they could not bear what it was looking at."],
	"1k": ["There are toothmarks on the pillars, up to the height of my chest.", "That was not a small rat."],
	"b": ["The roof has fallen in here. How can there be roots this deep? We are under the middle of the city.", "The grating was cut from the inside."],
	"1b": ["There are eyes behind the grating. No, they are gone now.", "Something has dug its way through here, and it did not use a shovel."],
	"2b": ["Even the roots have stopped growing here. They all turn round and go back up."],
	"c": ["There are five bedrolls but only four packs. The pot is still full.", "There are names on the wall. The first ones are neat. The last ones are all the same name, and it is spelled worse each time."],
	"1c": ["This camp is only a few days old. There are five bedrolls and one big hammer-shaped dent in the ground.", "This is the camp of the lost expedition. They left in good order, so nothing chased them out of here."],
	"2c": ["Somebody lived here for a long time. The blankets are folded, and the cup is clean.", "The cell door behind it is locked. They locked it from the inside."],
	"n": ["There are boots, straps and half a breastplate. All of it has been licked clean."],
	"g": ["The door is as thick as my arm is long, and it stands open. The hinges are bent outwards.", "It is dark in the gap, but cold air is coming through."],
	"e": ["This is a cell, but the bars are bent outwards. Whoever was in here did not wait for the key.", "There are marks on the wall, one for each day. They go up to the ceiling."],
	"f": ["This one is still locked, with a chain and a padlock. There is nothing inside.", "(I don't like that the empty one is the one they were most afraid of.)"],
}
# Chalk marks and sounds on the way to Mulu, through both floors, until she is found.
const MARKS := {
	17: ["Chalk marks", ["There is an arrow in fresh chalk, and an M with a little hammer. Somebody marked the way so they could find it again."]],
	13: ["Chalk marks", ["The same mark again: an M and a hammer. The arrow points down the steps."]],
	57: ["Chalk marks", ["An M and a hammer, and a finger on two lips. Somebody wanted the others to be quiet here."]],
	48: ["Chalk marks", ["Under the hammer it says: \"Big one asleep. Go round her on tiptoe.\""]],
	43: ["Chalk marks", ["This arrow points straight at the big heap in the next room, and somebody has written \"gate behind it\" underneath."]],
	104: ["Chalk marks", ["An M and a little hammer. So they did get past the heap, all of them. Five names stand beside it, in five different hands."]],
	97: ["Chalk marks", ["The five names again. One of them has been rubbed out from the inside of the stone. That is not possible."]],
	82: ["Chalk marks", ["Only two names are left. One is Mulu, daughter of Tesfaye. She has written it eleven times."]],
	72: ["Listen", ["Clang. Clang. Clang. That is a hammer on stone, and it comes from behind the room with the round door.", "After every blow a voice says the same word.", "(I think it is her own name.)"]],
}
# Other adventurers. They stand on squares where nothing else waits. known = the first words to somebody they have met in the city.
const FOLK := "res://assets/sprites/characters/city/"
const ULRIC := START                # at the foot of the stair: everybody meets him first
const ADVENTURERS := {
	22: {"id": "agnes", "name": "Agnes Thorne", "file": FOLK + "adv_hunter_a.png",
		"first": ["Stop! Is that a torch? Good, then you are people. My name is Agnes Thorne.", "Do you see the wet ones with a mouth like a bell? They will put your torch out. Kill them first, whatever else is standing in the room.",
			"The moths are nearly as bad. They eat the light a little at a time, and you only notice when it is dark."],
		"known": ["You again! Good, you brought a torch.", "Do you see the wet ones with a mouth like a bell? They will put it out. Kill them first, whatever else is standing in the room.",
			"The moths are nearly as bad. They eat the light a little at a time, and you only notice when it is dark."],
		"again": ["Kill the wet ones first. I had two eyes when I learned that."]},
	32: {"id": "bekele", "name": "Bekele", "file": FOLK + "adv_tunneller_a.png",
		"first": ["Good evening! Or good morning. It is always the same time down here. It is Bekele, from the old mine. I dig here now.", "Here is some free advice. Nothing you find is yours until you have carried it up the stairs. I know rich people who are still lying down here."],
		"known": ["Good evening! Or good morning. It is always the same time down here.", "Here is some free advice. Nothing you find is yours until you have carried it up the stairs. I know rich people who are still lying down here."],
		"again": ["Carry it up the stairs first. Then count it."]},
	10: {"id": "gao", "name": "Gao Shan", "file": FOLK + "adv_boar_a.png",
		"first": ["Hrm. You are walking towards the steps. I am walking away from them, and I am not ashamed of it.", "The rats downstairs are organised. Rats should not be organised! Do not ask me why they are. I only came for the silver.",
			"There is a barred door by the steps. Lift the bar from the inside, and your next trip will be much shorter."],
		"known": ["Hrm. The crew from the camp! I am walking away from those steps, and I am not ashamed of it.", "The rats downstairs are organised. Rats should not be organised! Do not ask me why they are.",
			"There is a barred door by the steps. Lift the bar from the inside, and your next trip will be much shorter."],
		"again": ["Lift the bar by the steps. Your legs will thank you."]},
	ULRIC: {"id": "ulric", "name": "Ulric Stone", "file": FOLK + "adv_mercenary_a.png",      # he asks us to find Mulu
		"first": ["Wait, please! I am Ulric Stone. Something on the second floor took my friends, and I ran. Our smith Mulu was still alive. Will you look for her?"],
		"again": ["Will you look for Mulu? She is in the cells on the second floor, if she is still alive."],
		"ask": ["We will find her.", "Not now."],
		"yes": ["Thank you. She marks her way with chalk: an M and a little hammer. Follow the marks.", "The rat is awake now, and as big as a horse. When she rears up, do not attack. Defend, and wait."],
		"no": ["I understand. I ran, too."],
		"wait": ["Follow the chalk marks: an M and a little hammer. And when the rat rears up, defend."]},
	60: {"id": "isagani", "name": "Isagani", "file": FOLK + "adv_scout_b.png",
		"first": ["Hello, warm ones. I am Isagani, and I draw maps for people who like to come back.", "West of here is a side door with a bar across it. It leads almost straight from the nest to these steps. Open it before you do anything brave.",
			"There is a camp in that direction too. Rest there if you are hurt. It is safe for an hour, but only once."],
		"again": ["The side door is in the west. Open it before you do anything brave."]},
	102: {"id": "ciara", "name": "Captain Ciara", "file": FOLK + "adv_duellist_b.png",
		"first": ["You opened the gate? Then you are either very good or very foolish. I am Captain Ciara of the Copper Lantern, and I climbed in through a crack.", "Everything here is stronger than upstairs. If you did not win easily up there, go back and train. I mean that kindly.",
			"The weeping ones hurt everybody at once, so do not let two of them cry together. And if something copies you, hit it with your weakest blow. It will learn that one instead."],
		"again": ["Use your weakest blow on the ones that copy. It feels silly, and it works."]},
	79: {"id": "lost_man", "name": "A man with an axe", "file": FOLK + "adv_mercenary_b.png",
		"first": ["Have we met? I am... It begins with an R. I had it this morning.", "I came here with an axe and a friend. I still have the axe.",
			"Do not go into the room with the round door. They know your name in there, and when they say it, it is not yours any more. Say it to each other. Say it out loud, all the time.",
			"There is a hammer in there, too. It strikes once every hour. I count my days with it."],
		"again": ["It begins with an R. Or a B. Have we met?"],
		"saved": ["The hammer has stopped. I liked the hammer. It was the only thing down here that kept time."]},
}
const MISSING := "Ulric Stone went into the Abyss with four others and came back alone. Their smith, Mulu, was still alive when he ran."
# What the leader says when the Gnaw-mother is dead and the way down is free.
const NEST_EMPTY := ["The heap was lying against a gate, and the gate is open. There are runes on the lock, and beside them a little hammer in chalk.", "So the lost expedition got past this thing, and they went down. Let's find them."]
const GATE_SHUT := ["The gate is open by the width of a hand, but bones and rags are piled up against it. On the lock there is a little hammer in fresh chalk.", "We can't clear this away while the thing that built the heap is still alive."]
const KNOCK := "(Somebody is knocking on the wall. Three times.)"
const MULU := ["Wait! Before you come any closer, say your name. Out loud, please! ...Good. You still have one.", "I am Mulu, daughter of Tesfaye. There were five of us, and we got all the way to this room. Then that thing said Corwin's name, and Corwin walked into it. After him Little Ann, and then Piers.",
	"I locked myself into the cell next door. For five days I have hit the wall every hour and said my own name, so that it could not have that one, too.", "Ulric ran away. I shouted after him, and he did not turn round. Why did he leave me here?", "You have ended it, so now the others can rest. I owe you my life."]
const MULU_OFFER := "I do not want to be part of Ulric's crew any more. I can open locks, and I can mend what you break. Do you have a place for a smith?"
const MULU_ASK := ["Come with us, Mulu.", "Go up and rest first."]
const MULU_JOINS := ["Good. I have five days of hitting a wall to work off."]
const MULU_WAITS := "Then I will go up to the Last Lantern and sleep in a bed. Look for me there when you need a hammer."
const BOSS_WORDS := ["...Corwin. Little Ann. Piers, Piers... Bel...", "...%s."]
const MAGE := ["You got past the rat! And the gate is open. I have been reading the runes on that lock for a month, and a smith opened it in the time it takes to boil an egg.",
	"Below us are the Empty Cells. This was never a tomb or a temple, you see. It was a prison. I should very much like to know who was in it, and I should like even more to know where they went.",
	"You are not ready for it yet, unless you are much stronger than you look. Come, I know a shorter way up. You may keep what you carry."]
const MAGE_AGAIN := ["The gate is open. The cells are worse than anything up here, so do not go in tired. Shall I take you up?"]
const MAGE_DEEP := ["You still remember your names? Say them for me, please. All of them. Good.", "That thing was once forty-one people. It did not eat them. They forgot themselves, one word at a time, and what was left of them ran together.",
	"And this is what they were guarding. Do you see that light? It is not a lamp. Somebody down there is dreaming.",
	"These stairs lead to the third floor. The gate opened from the inside, so nobody goes further until I have thought about that for a while. Let me take you up."]
const MAGE_DEEP_AGAIN := ["No, not yet. I am still thinking, and the light is still on. Shall I take you up?"]
const MAGE_FILE := "res://assets/sprites/characters/city/archmage.png"
const Gear = preload("res://scripts/data/gear.gd")
const PRIZES := {42: "tooth", 73: "ring"}      # what the bosses leave
const PAID := {35: ["lab_done", 40, 90], 74: ["lab_done2", 120, 180]}      # what the Unbound Tome pays for the news, once: gold, experience
const RESCUE := 80                  # experience for bringing Mulu out of the last cell


# What walkable screens read (see village_scene): built for one descent.
class Rooms extends RefCounted:
	var PARTS: Array = []
	var PEOPLE := {}
	var FIGHTS := {}
	const LAST := ""


static func storey(cell: int) -> int:
	return clampi(cell / STOREY, 0, PLANS.size() - 1)


static func total() -> int:
	return STOREY * PLANS.size()


static func letter(cell: int) -> String:
	if cell < 0 or cell >= total():
		return " "
	var c := cell % STOREY
	return PLANS[storey(cell)][c / W * 2][c % W * 2]


# The picture and the name of a room.
# Whether somebody stands here. Ulric does not simply stand here once Mulu is found: then his scene comes (main.gd, _ulric_scene).
static func stands(company, cell: int) -> bool:
	if cell == 32 and not "mine" in company.flags.get("map_won", []):      # Bekele is still at the old mine
		return false
	return ADVENTURERS.has(cell) and not (cell == ULRIC and company.flags.get("lab_mulu", false))


static func room(cell: int) -> Array:
	var k := letter(cell)
	if not ROOMS.has(k):
		return ["", ""]
	return [COLD[k], ROOMS[k][1]] if storey(cell) == 2 and COLD.has(k) else ROOMS[k]


static func strength(cell: int) -> float:
	return Growth.toughness(LEVEL[storey(cell)]) * FIERCE[storey(cell)] * (LAST if cell == PRISON else 1.0)


static func look(cell: int) -> Array:
	var k := letter(cell)
	return LOOKS.get("%d%s" % [storey(cell), k], LOOKS.get(k, []))


# "" = wall, "-" = open, "=" = a barred door.
static func way(cell: int, dir: String) -> String:
	if cell < 0 or cell >= total():
		return ""
	var plan: Array = PLANS[storey(cell)]
	var at := cell % STOREY
	var x := at % W * 2 + (1 if dir == "e" else (-1 if dir == "w" else 0))
	var y := at / W * 2 + (1 if dir == "s" else (-1 if dir == "n" else 0))
	if x < 0 or y < 0 or y >= plan.size() or x >= plan[0].length():
		return ""
	var c: String = plan[y][x]
	return "" if c == " " else ("=" if c == "=" else "-")


# Has the bar between these two squares been lifted? (lab_bar: saves from before there were three)
static func unbarred(company, cell: int, dir: String) -> bool:
	var south: int = cell if dir == "n" else cell + W
	return south in company.flags.get("lab_bars", []).map(func(v): return int(v)) or (south == BARS[0] and company.flags.get("lab_bar", false))


static func lift_bar(company, cell: int, dir: String) -> void:
	company.flags["lab_bars"] = company.flags.get("lab_bars", []) + [cell if dir == "n" else cell + W]


static func open_way(company, cell: int, dir: String) -> bool:
	var k := way(cell, dir)
	return k == "-" or (k == "=" and unbarred(company, cell, dir))


# The square at the other end of the steps here, or -1.
static func steps(company, cell: int, down: bool) -> int:
	if not down:
		for k in DOWN:
			if DOWN[k] == cell:
				return k
		return -1
	if cell == GATE and not company.flags.get("lab_gate", false):
		return -1
	return DOWN.get(cell, -1)


# The boss that is still alive in this square, or "".
static func boss(company, cell: int) -> String:
	if cell == NEST and not company.flags.get("lab_mother", false):
		return "mother"
	if cell == PRISON and not company.flags.get("lab_two", false):
		return "unremembered"
	return ""


static func ready(company) -> bool:
	return company.flags.get("lab_open", false) or not company.flags.get("contracts_done", []).is_empty() or not company.flags.get("map_won", []).is_empty()


# This descent. Numbers come back from a save as fractions, so they are made whole here.
static func run(company) -> Dictionary:
	var l: Dictionary = company.flags.get("lab", {})
	for k in ["done", "opened"]:
		l[k] = l.get(k, []).map(func(v): return int(v))
	for k in ["cell", "torch", "bag", "since"]:
		l[k] = int(l.get(k, 0))
	l["gear"] = l.get("gear", [])
	company.flags["lab"] = l
	return l


static func seen(company) -> Array:
	var s: Array = company.flags.get("lab_seen", []).map(func(v): return int(v))
	company.flags["lab_seen"] = s
	return s


static func begin(company) -> void:
	company.flags["lab"] = {"on": true, "cell": START, "torch": 0, "bag": 0, "gear": [], "since": 0, "done": [], "opened": [],
		"arm": company.flags.get("follow", "") == "The Other Arm"}      # Anurak only comes if his quest is switched on (guild.gd)
	company.flags["lab_seen"] = seen(company)
	light(company)


static func light(company) -> bool:
	var s: Dictionary = company.party.supplies
	if int(s.torches) <= 0:
		return false
	s.torches = int(s.torches) - 1
	run(company)["torch"] = TORCH + Gear.light(company) + (LAMP if searching(company) or company.party.living().any(func(c): return c.cls == "lamplighter") else 0)
	return true


# One square further: the torch burns, needs rise. Returns what to say about it.
static func step(company, cell: int, rng: RandomNumberGenerator) -> Array:
	var l := run(company)
	var known: bool = cell in seen(company)
	if not known:
		company.flags.lab_seen.append(cell)
	l.cell = cell
	l.since += 1
	l["wander"] = []
	var notes: Array = company.party.walked("labyrinth")
	if l.torch > 0:
		l.torch -= 1
		if l.torch == 0:
			notes.append("The torch burns out.")
		elif l.torch == LOW:
			notes.append("The torch burns low. They will come closer now.")
	else:
		notes.append("The darkness closes in.")
	for c in company.party.living():
		c.lose_mind(SQUARE_MIND[glow(company)][storey(cell)])
	var quiet: bool = letter(cell) in ["s", "t", "u", "d", "c", "v", "n", "g", "x"] or ADVENTURERS.has(cell) or not waiting(company, cell).is_empty()
	if known and not quiet and l.since > REST_BETWEEN and rng.randf() < WANDER[glow(company)][storey(cell)]:
		var list: Array = WANDERERS[storey(cell)]
		l["wander"] = list[rng.randi() % list.size()].duplicate()
		l.since = 0
	return notes


# How much of the torch is left: 1 = fresh, 0 = out. The room gets darker with it, square by square.
static func left(company) -> float:
	return clampf(float(run(company).torch) / TORCH, 0.0, 1.0)


# bright, low or dark
static func glow(company) -> String:
	var n := int(run(company).torch)
	return "dark" if n <= 0 else ("low" if n <= LOW else "bright")


# Is Anurak with us, looking for his ring?
static func searching(company) -> bool:
	return "feldor" in company.flags.get("guild_on", []) and not "feldor" in company.flags.get("guild", []) and company.flags.get("lab", {}).get("arm", true)


# Who fights beside us in this square, in the sixth spot.
static func guests(company, cell: int) -> Array:
	return ["feldor"] if searching(company) and storey(cell) < 2 else []


# A mark on the wall: [name, pages], or [].
static func mark(company, cell: int) -> Array:
	if searching(company) and ARM_MARKS.has(cell) and not ARM in run(company).done:
		return ARM_MARKS[cell]
	return MARKS[cell] if MARKS.has(cell) and not company.flags.get("lab_mulu", false) else []


# Who stands in this square now.
static func waiting(company, cell: int) -> Array:
	var l := run(company)
	if not l.get("wander", []).is_empty() and l.cell == cell:
		return l.wander
	if cell == ARM:
		return ARM_FOES if searching(company) and not cell in l.done else []
	if not FOES.has(cell) or cell in l.done:
		return []
	return AFTER[cell] if AFTER.has(cell) and boss(company, cell) == "" else FOES[cell]


# After a won fight. (Gold lies only in the chests; the guild pays for the monsters.)
static func beaten(company, _foes: Array) -> void:
	var l := run(company)
	if l.get("wander", []).is_empty():
		if boss(company, l.cell) != "":
			l.gear.append(PRIZES[l.cell])
		l.done.append(l.cell)
	l["wander"] = []


static func pick_chance(c, cell: int) -> float:
	var hands: float = PICK_BASE + PICK_STEP * (c.attr("dex") - PICK_FROM)
	var luck: float = maxf(0.5, 1.0 + PICK_LUCK * (c.attr("lck") - Cfg.ATTR_BASE))
	var top: float = PICK_TOP_THIEF if PICK_CRAFT.has(c.cls) else PICK_TOP
	var skill: float = maxf(0.0, hands * luck + float(PICK_CRAFT.get(c.cls, 0.0)))
	return maxf(0.05, top * (1.0 - exp(-skill / top)) - (PICK_DEEP if storey(cell) == 2 else 0.0))


# Who has tried this chest already, on this descent.
static func tried(company, cell: int) -> Array:
	return run(company).get("picked", {}).get(str(cell), [])


# Who may still try, the best hands first. Empty = the lock is jammed.
static func pickers(company, cell: int) -> Array:
	var before := tried(company, cell)
	if before.size() >= PICK_TRIES:
		return []
	var list: Array = company.party.living().filter(func(c): return not c.id in before)
	list.sort_custom(func(a, b): return pick_chance(a, cell) > pick_chance(b, cell))
	return list


# One try. True = the lock is open.
static func pick_lock(company, c, cell: int, rng: RandomNumberGenerator) -> bool:
	var l := run(company)
	var all: Dictionary = l.get("picked", {})
	all[str(cell)] = tried(company, cell) + [c.id]
	l["picked"] = all
	return rng.randf() < pick_chance(c, cell)


# What lies in a chest this time. Gold and things to wear go into the bag, supplies into the pack.
static func open_chest(company, cell: int, rng: RandomNumberGenerator) -> Array:
	var l := run(company)
	l.opened.append(cell)
	var deep := storey(cell)
	var g: int = int(rng.randi_range(CHESTS[cell].gold[0], CHESTS[cell].gold[1]) * RICH[deep])
	l.bag += g
	var got: Array = ["%d gold" % g]
	var id := Gear.roll(rng, [Gear.WEIGHT_CHEST, Gear.WEIGHT_MID, Gear.WEIGHT_EAST][deep]) if rng.randf() < CHEST_GEAR else ""
	if deep == 2 and rng.randf() < CHEST_DEEP:
		id = ["shackle", "tally", "warden"][rng.randi() % 3]
	if id != "":
		l.gear.append(id)
		got.append(Gear.ITEMS[id].name)
	for i in 1 if id != "" else 2:
		var k: String = ["torches", "medicine", "rations", "water", "antidote", "bandages"][rng.randi() % 6]
		var n: int = {"torches": 2, "medicine": 1, "rations": 4, "water": 2, "antidote": 1, "bandages": 2}[k]
		company.party.supplies[k] = int(company.party.supplies[k]) + n
		got.append("%d %s" % [n, str(Cfg.SUPPLY_NAMES[k]).to_lower()])
	return got


static func leave(company, with_bag: bool) -> int:
	var l := run(company)
	var gold: int = l.bag if with_bag else 0
	company.gold += gold
	if with_bag:
		company.stash.append_array(l.gear)
	company.flags["lab"] = {"on": false}
	return gold
