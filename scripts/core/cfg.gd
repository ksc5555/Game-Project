extends RefCounted
################################################################################################
# Every tuning number and content list in the game lives in this one file.
# Change a value, press F5, feel the difference.
# Design source: the Game Design Document (section numbers in the comments below).
# Numbers marked "tune" are first guesses the GDD leaves open.
################################################################################################

###################################### Races (GDD 2.2) #######################################

# Six attributes (GDD 3.2). Every character starts at ATTR_BASE in each, then adds their
# class's main attributes, their race's bonuses and (Lowlanders) one free point.
# Speed is the seventh: it starts at the class's own (spd), only says who acts first and helps to run away.
const ATTRS := ["str", "end", "dex", "int", "wil", "lck", "spd"]
const ATTR_NAMES := {"str": "Strength", "end": "Endurance", "dex": "Dexterity", "int": "Intellect",
	"wil": "Will", "lck": "Luck", "spd": "Speed"}
const SPEED_MOST := 5              # so many points may go into Speed
# What each one is for, in a few words.
const ATTR_WORDS := {"str": "Hit harder with swords, hammers, spears and fists.", "end": "Survive longer in a fight.",
	"dex": "Miss less. Hit harder with bows, slings and knives.", "int": "Stronger magic and healing.",
	"wil": "Stay calm. Stronger shields.", "lck": "More critical hits. Find more loot.",
	"spd": "Act earlier in every round."}
# What else a point does that is not a number on the sheet (Growth.brings).
const ATTR_ALSO := {"dex": "Easier locks", "lck": "More loot", "spd": "Easier to flee"}
const ATTR_BASE := 5
const ATTR_MOST := 15               # points cannot lift an attribute above this (gear can)
const MIGHT := 0.05                 # each point above ATTR_BASE: this much more damage, healing (Intellect) or shielding and calming (Will)
const RESIST := 0.03                # each point of Will: chance to resist, and Calm that is not lost ...
const RESIST_MOST := 0.5            # ... up to this
const CLASS_MAIN_BONUS := 2         # added to each of the class's two main attributes
const START_POINTS := 2             # the player's own hero: points to spend at creation, as many as a level gives
const FREE_POINT := 1               # and one more for a Lowlander

# bonus   = attribute changes          free = gets the FREE_POINT
# classes = the race's own classes (CLASSES below); no class belongs to two races
# mods    = the race's trait and drawback as numbers the rules read:
#   mind_loss: x Mind lost   eat: rations per road (1 = normal)   poison_resist: chance to shrug off poison
#   stamina_regen: x Stamina recovered
const RACES := {
	"lowlander": {"name": "Lowlander", "bonus": {}, "free": true, "mods": {},
		"about": "The most numerous of all peoples, and the most stubborn. Their lives are short, but they build as if they had forever. Most of them pray to the Dawn of Purity, and nearly every village has a chapel for her.",
		"text": "One more point to spend.",
		"classes": ["oathsworn", "arbalister", "alchemist", "dawnpriest"]},
	"sylvan": {"name": "Sylvan", "bonus": {"int": 2, "wil": 1, "end": -2}, "mods": {"mind_loss": 0.75},
		"about": "Tall forest people with bark for skin and leaves for hair, made by the Root Beneath All, the god of the seasons. The demons poisoned the mother tree, under which all their children are born. No child has come since.",
		"text": "Stays calm longer than others.",
		"classes": ["archer", "arcanist", "druid"]},
	"mountain_dweller": {"name": "Mountain Dweller", "bonus": {"end": 2, "wil": 1, "dex": -1, "int": -1},
		"mods": {}, "about": "Short, broad smiths who live inside their mountains. They were made by the Hammer of the Mountain, the god of stone and forge. Whoever breaks an oath has their name struck from the wall, and is sent away.",
		"text": "Tougher than others.",
		"classes": ["shieldbearer", "runesmith"]},
	"tideborn": {"name": "Tideborn", "bonus": {"str": 2, "end": 1, "wil": -2}, "mods": {"poison_resist": 0.5},
		"about": "Turtles, frogs and geckos from the rivers of the south. They pray to the Dusk Tide, the goddess of water and night, who made them. The demons drowned their kingdoms, so they carried their eggs north.",
		"text": "Strong, and hard to poison.",
		"classes": ["tidespear", "tidecaller", "stalker"]},
	"beastfolk": {"name": "Beastfolk", "bonus": {"str": 1, "end": 1, "int": -1}, "mods": {"stamina_regen": 1.25, "eat": 1.5},
		"about": "Oxen, rabbits, deer and goats who walk upright and learn to fight in mountain sects. They honour the Unbroken Stance. She was one of them, and she became a goddess by her own strength.",
		"text": "Fast, and quick to get Stamina back.",
		"classes": ["monk", "ninja", "slinger", "talisman"]},
}
const RACE_ORDER := ["lowlander", "sylvan", "mountain_dweller", "tideborn", "beastfolk"]

##################################### Classes (GDD 2.4) #######################################

# You pick a race, then one of its own classes; the class decides everything below.
# main    = the two main attributes (+CLASS_MAIN_BONUS each)
# magic   = the pool its skills spend: "" (Stamina only), "mana", "faith" or "qi"
# row     = where they stand by default; either_row = at home in both
# hp      = extra maximum health on top of the Endurance formula (tune)
# spd     = who acts first; points and gear add to it.   pool = extra Mana, Faith or Qi
# dmg     = weapon damage (tune); armour = the weight they start in, also the heaviest they can wear
# shield  = can Defend better; two_hand = an arm injury stops the weapon; reach = strikes from the back row
# text (who they are), fight (what they do in a battle), weapon (it is in the picture), trait (name, what ONLY this class can do: rules.gd, TRAITS): the class card the player reads. Plain sentences, only what the game really does, and no weak spots
# role: what the class is for (never shown; it guides Growth.auto, for tests). One word = the best there is at it; two = good at the first, decent at the second.
const CLASSES := {
	# --- Lowlanders
	"oathsworn": {"role": "Damage / Tank", "name": "Oathsworn", "race": "lowlander", "lineage": "", "main": ["str", "end"],
		"magic": "", "row": "front", "either_row": false, "hp": 30, "dmg": 14.2, "spd": 5, "armour": "heavy", "shield": true,
		"text": "A soldier in steel, who swore to stand in front of others.",
		"weapon": "Sword and shield",
		"fight": "Takes the hits meant for others. A blow with the shield can make an enemy lose its turn, and a shout makes everyone hit harder.",
		"trait": ["Oath", "While the Oathsworn stands, everyone else in the party takes 10% less damage."]},
	"arbalister": {"role": "Damage", "name": "Arbalister", "race": "lowlander", "lineage": "", "main": ["dex", "str"],
		"magic": "", "row": "back", "either_row": false, "hp": 9, "dmg": 11.6, "spd": 5, "armour": "medium", "two_hand": true, "reach": true,
		"text": "A patient soldier. One bolt, one enemy, no hurry.",
		"weapon": "Crossbow",
		"fight": "Shoots one enemy at a time, slowly and hard. The heavy bolt goes straight through armour, and a careful shot never misses.",
		"trait": ["First bolt", "Hits 30% harder against an enemy that is not hurt yet."]},
	"alchemist": {"role": "Damage / Support", "name": "Alchemist", "race": "lowlander", "lineage": "", "main": ["int", "dex"],
		"magic": "", "row": "back", "either_row": false, "hp": 15, "dmg": 11.3, "spd": 5, "armour": "light", "reach": true,
		"text": "A wandering brewer in a torn coat. Some flasks heal, most of them burn.",
		"weapon": "Flasks",
		"fight": "Throws fire at all enemies at once. Acid melts armour, and a potion heals one friend and cures poison.",
		"trait": ["Sticky fire", "Enemies set on fire by the Alchemist burn for one turn longer."]},
	"dawnpriest": {"role": "Healer", "name": "Dawnpriest", "race": "lowlander", "lineage": "", "main": ["int", "wil"],
		"magic": "faith", "row": "back", "either_row": false, "hp": 15, "dmg": 11.0, "spd": 5, "armour": "light", "reach": true,
		"text": "A priest of the dawn, whose staff carries a piece of morning light.",
		"weapon": "Sun staff",
		"fight": "Keeps everyone alive: heals the wounded, shields the whole party with light, and calms people who are afraid.",
		"trait": ["Last light", "Heals 30% more when a friend has less than half their health."]},
	# --- Sylvans
	"archer": {"role": "Damage", "name": "Archer", "race": "sylvan", "lineage": "", "main": ["dex", "lck"],
		"magic": "", "row": "back", "either_row": false, "hp": 17, "dmg": 13.4, "spd": 7, "armour": "medium", "two_hand": true, "reach": true,
		"text": "A forest hunter with spring blossoms in the hair and a bow of living wood.",
		"weapon": "Longbow",
		"fight": "Shoots two arrows at one enemy, or lets them rain on a whole row. A shot in the hand makes an enemy hit less hard.",
		"trait": ["Sharp eye", "Critical hits do double damage. For everyone else it is half as much again."]},
	"arcanist": {"role": "Control", "name": "Arcanist", "race": "sylvan", "lineage": "", "main": ["int", "wil"],
		"magic": "mana", "row": "back", "either_row": false, "hp": 8, "dmg": 9.4, "spd": 5, "armour": "light", "reach": true,
		"text": "A singer in an autumn cloak. An amber orb floats along and listens.",
		"weapon": "Amber orb",
		"fight": "Songs tie enemies up, and they may lose their turn. One sharp verse cuts straight through armour.",
		"trait": ["Echo", "An enemy that is stunned by a song also hits less hard afterwards."]},
	"druid": {"role": "Support", "name": "Druid", "race": "sylvan", "lineage": "", "main": ["int", "end"],
		"magic": "faith", "row": "back", "either_row": true, "hp": 11, "dmg": 9.2, "spd": 5, "armour": "medium", "reach": true,
		"text": "A forest priest, so covered in leaves that birds could nest there.",
		"weapon": "Wooden staff",
		"fight": "Heals the whole party a little every turn. Roots grab all enemies, so they hit less hard.",
		"trait": ["Living cloak", "The cloak of leaves heals the Druid a little every turn."]},
	# --- Mountain Dwellers
	"shieldbearer": {"role": "Tank", "name": "Shieldbearer", "race": "mountain_dweller", "lineage": "", "main": ["str", "end"],
		"magic": "", "row": "front", "either_row": false, "hp": 38, "dmg": 9.8, "spd": 4, "armour": "heavy", "shield": true,
		"text": "A stubborn dwarf behind a heavy iron-bound shield. Whoever wants the others has to get past it.",
		"weapon": "Heavy shield",
		"fight": "Takes the hits meant for others, and hits back. Digs in, so that blows hardly hurt.",
		"trait": ["Like a mountain", "The most health of all classes. Nothing can stun a Shieldbearer, and a friend's panic does not shake them."]},
	# Nobody can pick this one for now: it will be reworked. It stays here for old saves, which show a Runesmith.
	"forgepriest": {"file": "res://assets/sprites/characters/roster/runesmith_f.png", "role": "Support", "name": "Forge Priest", "race": "mountain_dweller", "lineage": "", "main": ["int", "end"],
		"magic": "faith", "row": "back", "either_row": false, "hp": 11, "dmg": 13.7, "spd": 4, "pool": 10, "armour": "light", "reach": true,
		"text": "A priest who prays at the forge.",
		"weapon": "Hammer staff",
		"fight": "Makes everyone tougher and their weapons stronger. Forge fire closes wounds and stops bleeding.",
		"trait": ["Forge fire", "Closes wounds and stops bleeding."]},
	"runesmith": {"role": "Damage / Control", "name": "Runesmith", "race": "mountain_dweller", "lineage": "", "main": ["str", "wil"],
		"magic": "", "row": "front", "either_row": false, "hp": 27, "dmg": 20.7, "spd": 4, "armour": "heavy", "two_hand": true,
		"text": "A smith who took the biggest hammer to war.",
		"weapon": "Great hammer",
		"fight": "Slow, enormous blows on one enemy. Breaks armour, so everyone else hits that enemy harder too.",
		"trait": ["Last blow", "Hits 40% harder against an enemy with less than half its health."]},
	# --- Tideborn
	"tidespear": {"role": "Tank / Control", "name": "Tidespear", "race": "tideborn", "lineage": "Turtle", "main": ["str", "end"],
		"magic": "", "row": "front", "either_row": false, "hp": 30, "dmg": 4.4, "spd": 5, "armour": "heavy", "two_hand": true, "reach": true,
		"text": "An old turtle in a hard shell, who never hurries and never steps back.",
		"weapon": "Spear",
		"fight": "The spear runs through a whole row of enemies, and hooks those at the back. Takes the hits meant for others.",
		"trait": ["Turtle shell", "The shell takes 10% off the damage of every hit."]},
	"tidecaller": {"role": "Damage / Control", "name": "Tidecaller", "race": "tideborn", "lineage": "Frog", "main": ["int", "wil"],
		"magic": "mana", "row": "back", "either_row": false, "hp": 10, "dmg": 13.9, "spd": 5, "armour": "light", "two_hand": true, "reach": true,
		"text": "A big frog with a crooked staff. When the frog dances, the water dances too.",
		"weapon": "Charm staff",
		"fight": "Waves hit many enemies at once. A pulling step takes one enemy off its feet, so it may lose its turn.",
		"trait": ["Soaked", "Skills leave enemies wet, and the next hit on them does more damage."]},
	"stalker": {"role": "Damage / Control", "name": "Stalker", "race": "tideborn", "lineage": "Gecko", "main": ["dex", "lck"],
		"magic": "", "row": "front", "either_row": true, "hp": 12, "dmg": 16.8, "spd": 7, "armour": "light",
		"text": "A gecko that crawls low over the ground, with poison on every blade.",
		"weapon": "Poisoned knife",
		"fight": "A small cut with frog poison keeps hurting an enemy. Drops behind the front row, and opens locks well.",
		"trait": ["Gecko skin", "The skin takes the colour of the wall, so enemies attack the Stalker much less often."]},
	# --- Beastfolk
	"monk": {"role": "Tank / Damage", "name": "Monk", "race": "beastfolk", "lineage": "Ox", "main": ["str", "end"],
		"magic": "", "row": "front", "either_row": false, "hp": 28, "dmg": 10.7, "spd": 5, "armour": "medium",
		"text": "A huge ox with wrapped fists, who needs no weapon.",
		"weapon": "Fists",
		"fight": "Takes the hits meant for others, and hits back hard. Heals wounds with a deep breath.",
		"trait": ["Ox blood", "Hits 25% harder with less than half health. Heavy hits cause only half the stress."]},
	"ninja": {"role": "Damage / Control", "name": "Ninja", "race": "beastfolk", "lineage": "Rabbit", "main": ["dex", "lck"],
		"magic": "", "row": "front", "either_row": true, "hp": 13, "dmg": 13.4, "spd": 9, "armour": "light",
		"text": "A rabbit behind a red scarf, with a knife in each hand and gone before you look.",
		"weapon": "Two knives",
		"fight": "Acts before almost everyone, and slips past the front row to strike at those behind it. Opens locks well.",
		"trait": ["Quick feet", "Enemies miss the Ninja far more often than anyone else."]},
	# --- one of a kind: in no race's list above, so nobody can pick it. file = his own picture
	"lamplighter": {"role": "Support / Damage", "name": "Lamplighter", "race": "tideborn", "lineage": "Axolotl", "main": ["dex", "wil"],
		"magic": "", "row": "back", "either_row": true, "hp": 22, "dmg": 17.0, "spd": 6, "armour": "light", "reach": true,
		"file": "res://assets/sprites/characters/city/adv_scout_a.png",
		"text": "He walks in front with the lantern, so that others can see what they hit.",
		"weapon": "Lantern pole",
		"fight": "Lights up one enemy, so nobody misses it and every hit hurts it more. Burns enemies with lamp oil.",
		"trait": ["Grows back", "An axolotl heals a little every turn."]},
	# Shi Yue: she joins by her quest (guild.gd)
	"beadkeeper": {"role": "Support", "name": "Beadkeeper", "race": "beastfolk", "lineage": "Ram", "main": ["end", "wil"],
		"magic": "qi", "pool": 10, "row": "front", "either_row": true, "hp": 23, "dmg": 14.6, "spd": 6, "armour": "medium",
		"file": "res://assets/sprites/characters/city/yue.png",
		"text": "A calm ram with an open hand, who counts every hit on a string of beads.",
		"weapon": "Prayer beads",
		"fight": "Gets stronger when the party is hit. Gives a friend another turn, or heals and calms the whole party.",
		"trait": ["Counting beads", "Each time an enemy hits someone in the party, one bead fills up. Five at most."]},
	"slinger": {"role": "Damage / Control", "name": "Slinger", "race": "beastfolk", "lineage": "Goat", "main": ["dex", "str"],
		"magic": "", "row": "back", "either_row": false, "hp": 6, "dmg": 11.3, "spd": 7, "armour": "light", "reach": true,
		"text": "A mountain goat in a straw hat, who can hit a crow from two hills away.",
		"weapon": "Sling",
		"fight": "A stone to the head can make an enemy lose its turn. Flat stones bounce along a whole row.",
		"trait": ["Long throw", "Hits 25% harder against enemies in the back row."]},
	"talisman": {"role": "Control / Support", "name": "Talisman", "race": "beastfolk", "lineage": "Deer", "main": ["int", "wil"],
		"magic": "qi", "row": "back", "either_row": false, "hp": 9, "dmg": 12.6, "spd": 7, "armour": "light", "reach": true,
		"text": "A quiet deer in a dark robe, who writes magic on slips of paper.",
		"weapon": "Brush and paper charms",
		"fight": "Paper charms burn all enemies at once, or tie one up, so it may lose its turn. Calms frightened friends.",
		"trait": ["Paper ward", "The first hit in every battle only tears a charm, and does no damage."]},
}

# Armour weights (GDD A.2): never seen on the sprite. soak = damage taken off each hit (tune).
const ARMOUR := {
	"light": {"name": "Light", "soak": 1, "eva": 8.0},
	"medium": {"name": "Medium", "soak": 2, "eva": 5.0},
	"heavy": {"name": "Heavy", "soak": 3, "eva": 2.0},
}

############################### Derived Numbers (GDD 3.2) ####################################

# Maximums from attributes (tune). a = attribute value.
#   health   HP_BASE + Endurance x HP_PER_END + class hp
#   stamina  STAMINA_BASE + Endurance x STAMINA_PER
#   mana     Intellect x MANA_PER        (classes that use Mana)
#   faith    Intellect x FAITH_PER            (classes that use Faith)
#   qi       Endurance x QI_PER  (classes that use Qi)
#   mind     MIND_BASE + Will x MIND_PER
const HP_BASE := 20
const HP_PER_END := 4
const STAMINA_BASE := 20
const STAMINA_PER := 4
const MANA_PER := 5
const FAITH_PER := 5
const QI_PER := 6
const MIND_BASE := 40
const MIND_PER := 4
# Battle numbers: accuracy %, evasion %, crit %.
const ACCURACY_BASE := 70
const ACCURACY_PER_DEX := 2
const EVASION_PER_LCK := 0.5
const CRIT_PER_LCK := 1.0

################################### Survival (GDD Part 5) ####################################

# --- Needs (GDD 4.1): tracked for the whole party. Each need counts points; crossing a threshold
#     moves it a stage (0 normal, 1, 2). Health only drains at stage 2; needs never kill.
const NEEDS := {
	"hunger":    {"stages": ["Nourished", "Hungry", "Starving"], "at": [2, 4]},
	"thirst":    {"stages": ["Quenched", "Thirsty", "Dehydrated"], "at": [2, 4]},
	"tiredness": {"stages": ["Rested", "Tired", "Exhausted"], "at": [4, 7]},
}
const NEED_ORDER := ["hunger", "thirst", "tiredness"]
# What raises them (tune). A ration feeds and waters one person for one road (GDD 5.1).
const ROAD_NEEDS := {"hunger": 1.0, "thirst": 1.0, "tiredness": 1.0}
const BATTLE_NEEDS := {"thirst": 0.5, "tiredness": 1.0}
const WALK_NEEDS := {"forest": {"hunger": 0.4, "thirst": 0.4, "tiredness": 0.2}, "trek": {"hunger": 1.0, "thirst": 1.0, "tiredness": 0.7}, "labyrinth": {"hunger": 0.09, "thirst": 0.09, "tiredness": 0.06}}   # per screen walked for the first time
const MEAL_EASES := 2.0             # a ration for everyone, eaten on purpose (scripts/ui/pack.gd)
const DRINK_EASES := 2.0            # one waterskin, passed round
const RATION_EASES := {"hunger": 1.0, "thirst": 0.5}   # per road, when everyone eats (the rest of the thirst needs water)
const STAGE2_HP_DRAIN := 0.05       # fraction of max health lost per road at stage 2 (never below 1)
# What each stage does in battle (multipliers; 1 = no change). Read by the battle.
const NEED_EFFECTS := {
	"hunger":    [{}, {"phys_dmg": 0.85, "max_stamina": 0.85}, {"phys_dmg": 0.75, "max_stamina": 0.7, "stamina_regen": 0.25}],
	"thirst":    [{}, {"stamina_regen": 0.6, "mana_regen": 0.6, "spell_cost": 1.25}, {"accuracy": 0.85, "evasion": 0.85, "max_mana": 0.8}],
	"tiredness": [{}, {"speed": 0.85, "accuracy": 0.92}, {"speed": 0.75, "accuracy": 0.85, "lose_turn": 0.15, "stress": 1.5}],
}

# --- Injuries (GDD 4.2): one per body location. "untreated" until field treatment "offsets" it;
#     only the cathedral mends it. Multipliers, read by the battle.
const INJURY_LOCS := ["head", "body", "arm", "leg", "meridian"]
const INJURY_NAMES := {"head": "Head", "body": "Body", "arm": "Arm", "leg": "Leg", "meridian": "Meridian"}
const INJURY_EFFECTS := {
	"head":     {"untreated": {"max_mana": 0.7, "mana_regen": 0.5, "accuracy": 0.9, "stress": 1.3},
				 "offset":    {"max_mana": 0.85, "accuracy": 0.95}},
	"body":     {"untreated": {"max_hp": 0.75, "stamina_regen": 0.5},
				 "offset":    {"max_hp": 0.9}},
	"arm":      {"untreated": {"phys_dmg": 0.7, "no_two_hand": true, "no_shield": true},
				 "offset":    {"phys_dmg": 0.9}},
	"leg":      {"untreated": {"speed": 0.7, "evasion": 0.6, "flee": 0.5},
				 "offset":    {"speed": 0.9}},
	"meridian": {"untreated": {"max_qi": 0.6},
				 "offset":    {"max_qi": 0.85}},
}
const INJURY_CHANCE := 0.25         # a heavy hit (HEAVY_HIT of max health or more) may injure
const HEAVY_HIT := 0.2

# --- Mind (GDD 4.3). Losses on events, before race modifiers (tune).
const MIND_LOSS := {"ally_down": 12, "terror": 6, "drum": 2, "road": 4, "hard_road": 6, "heavy": 5, "cut": 2, "panic": 3}
# drum: every beat, for everyone; road, hard_road: each road in demon land; heavy: a blow of HEAVY_HIT; cut: every turn one bleeds; panic: seeing a friend panic
const MIND_LOSS_SOFT := {"ally_down": 8, "heavy": 0, "cut": 0, "panic": 0}      # in the prologue, while everybody is still learning
const DREAD := 1.5                 # x all stress in a fight, outside the prologue
const WAR_DREAD := 1.4             # ... and x this in the fights of the war map
const STRESS_STAGES := ["Steady", "Shaken", "Breaking"]     # by how much Mind is gone: up to 40%, up to 70%, more
const STRESS_AT := [0.4, 0.7]
const STRESS_DMG := [1.0, 0.9, 0.8]     # x harm they do, by stage
const STRESS_MISS := [0.0, 5.0, 10.0]   # and this much less likely to hit, in points
const NERVE_CHANCE := 0.4           # at Breaking, each turn: panic, rage, (rarely) resolve, or they run away
const RUNS_AWAY := 0.2              # how many of those run (never the leader, one in a fight); they miss AWAY fights and then find us again
const AWAY := 1
const BIG := 4                      # a demon of this "fear" is a big one: when it falls, everybody breathes again
const MIND_GAIN := {"victory": 8, "war_victory": 0, "lab_victory": 4, "kill": 2, "big": 4}

# --- Death (GDD 3.6).
const RITE_GOLD := 30               # calling someone back at the cathedral
const RITE_MORE := 15               # and this much more for every time before
const RITE_ODDS := [100, 80, 60, 40, 20]      # percent: the first time, the second...

################################ Company and Treasury (GDD 2.1, 5.1) #############################

const PARTY_MAX := 5                # leader + up to 4 (GDD 2.1)
const STORY_SPOT := 1               # one more place in a fight, only ever for a story character; no menu shows it
const RESERVE_MAX := 20             # who can wait at the guild
const START_GOLD := 20
const START_SUPPLIES := {"rations": 12, "water": 5, "medicine": 2, "camp_kits": 1, "torches": 4, "antidote": 1, "bandages": 2, "salts": 0, "tea": 0}
const SUPPLY_NAMES := {"rations": "Rations", "water": "Water", "medicine": "Medicine", "camp_kits": "Camp kits", "torches": "Torches", "antidote": "Antidote", "bandages": "Bandages", "salts": "Salts", "tea": "Herbs"}
const CURES := ["antidote", "bandages", "salts", "tea"]      # one for each kind of ailment (Skills.ITEMS)
const SAVE_PATH := "user://save.json"        # slot 1; the others are save_2.json, save_3.json
const SAVE_SLOTS := 3
const SAVE_VERSION := 3               # 3: race + class of its own (no kits or colour presets)

######################################## Prologue ############################################

# --- Character creation: race, class, man or woman, name (and the Lowlander's free point).
const SEXES := {"m": "Man", "f": "Woman"}
# Names follow each people's culture (Lore Book chapter 2). Keep to this for everyone new:
#   Lowlanders         medieval Europe; family name from a trade or a place     Bertram Ward
#   Sylvans            Ireland, Scotland, Wales                                 Niamh, Aisling
#   Mountain Dwellers  the Ethiopian highlands; then the father's name          Tekle Haile
#   Tideborn           the Philippines and Thailand; one name                   Amihan, Chai
#   Beastfolk          China and Japan; Chinese family names come first         Lu Shan, Shizu
#   Demons             harsh names of their own; common soldiers have none      Vorgath
const DEFAULT_NAMES := {
	"lowlander": {"m": "Aldric", "f": "Wren"}, "sylvan": {"m": "Cormac", "f": "Deirdre"},
	"mountain_dweller": {"m": "Yonas", "f": "Selam"}, "tideborn": {"m": "Bayani", "f": "Tala"},
	"beastfolk": {"m": "Wei", "f": "Mei"},
}
const NAME_MAX := 14

# --- Founding companions (GDD 2.5): human villagers (at: village), and refugees of other
#     peoples in Morrowgard's guild and tavern.
#     id, name, class (which decides the race), sex, origin, what they say when asked.
const COMPANIONS_MAX := 3           # how many you can ask along in the prologue (tune)
const CANDIDATES := [
	{"id": "bertram", "at": "village", "name": "Bertram", "cls": "oathsworn", "sex": "m", "origin": "Village guard",
		"lines": ["I'm Bertram Ward, of the gate watch. I've spent twelve winters on that wall and never seen anything worse than wolves.", "If you're going to look for trouble, I'd rather be beside you than hear about it afterwards."]},
	{"id": "jun", "at": "village", "name": "Joss", "cls": "arbalister", "sex": "m", "origin": "Hunter",
		"lines": ["I'm Joss Underwood. I used to hunt in the eastern woods, but there's nothing left there to hunt.", "The deer fled three days ago. I want to see what scared them before it sees us."]},
	{"id": "isolde", "at": "village", "name": "Isolde", "cls": "alchemist", "sex": "f", "origin": "Apothecary's apprentice",
		"lines": ["I'm Isolde Marsh, the apothecary's apprentice. My master is away, so I'm looking after the shop alone.", "I can set something on fire from forty paces away. Usually on purpose. Shall I come with you?"]},
	{"id": "anselm", "at": "village", "name": "Brother Anselm", "cls": "dawnpriest", "sex": "m", "origin": "Chapel acolyte",
		"lines": ["Peace be with you. I am Anselm. I look after the chapel and treat the wounded.", "If there is darkness in the woods, you will want someone who can pray, and someone who can stitch a wound. I can do both."]},
	{"id": "maren", "at": "tavern", "name": "Aisling", "cls": "archer", "sex": "f", "origin": "Refugee",
		"lines": ["I am Aisling. The woods where I was born have been poisoned. I do not want to see that happen here.", "I can shoot a long way, and I can hear even further. Would you like me to come along?"]},
	{"id": "tomas", "at": "tavern", "name": "Tekle", "cls": "shieldbearer", "sex": "m", "origin": "Refugee",
		"lines": ["You found me! They are all asleep, all five of them. I carried this shield down from the mountain after our hall was lost.", "Stand behind me and nothing will reach you. Do you need a wall?"]},
	{"id": "oona", "at": "tavern", "name": "Amihan", "cls": "tidecaller", "sex": "f", "origin": "Refugee",
		"lines": ["I am Amihan. The river brought me here, but now the river has gone quiet.", "Water knows when something foul lies upstream. Let me come with you and ask it."]},
	{"id": "sela", "at": "tavern", "name": "Shizu", "cls": "ninja", "sex": "f", "origin": "Refugee",
		"lines": ["I'm Shizu. Don't ask what I left behind, and I won't ask what you're running towards.", "Out there, quiet feet are worth more than a sword. I'll come with you, if you'll have me."]},
	{"id": "mulu", "at": "labyrinth", "name": "Mulu", "cls": "runesmith", "sex": "f", "origin": "Lost expedition",
		"lines": ["You came! I have slept for a whole day, and nobody asked me my name.", "I can read the locks down there, and I owe you my life. My hammer is ready when you are."]},
	{"id": "yue", "at": "guild", "name": "Shi Yue", "cls": "beadkeeper", "sex": "f", "origin": "Guild fighter",
		"lines": ["I am Shi Yue. You have earned my ear.", "I count every hit that lands on us. When I have counted enough, we answer. Is that what you need?"]},
	{"id": "feldor", "at": "labyrinth", "name": "Anurak", "cls": "lamplighter", "sex": "m", "origin": "Expedition camp",
		"lines": ["Where to? I only need to know how much oil to bring."]},
]

##################################### Character Sprites ########################################

# One picture per class and sex, feet on row ROSTER_FEET.
const ROSTER_DIR := "res://assets/sprites/characters/roster/"
const ROSTER_FEET := 104


static func look(cls: String, sex: String) -> String:
	return CLASSES[cls].get("file", ROSTER_DIR + "%s_%s.png" % [cls, sex])


######################################## Battle Look ###########################################

# Painted backdrops come in layers (far, mid, ground) and light the fighters standing in them.
# Pictures: assets/sprites/scenes/layers/<place>/. Used by scripts/battle.
const SHAKE_DECAY := 14.0           # how fast camera shake dies away (per second)
const VILLAGE_WALK := 120.0          # px per second the leader walks between people
const VILLAGE_PAN := 13.5            # how far the camera follows the leader each way (ground px = 1.6 x this)
const VILLAGE_REACH := 58.0          # px from someone at which you can talk
# Everybody is painted at the size they have, so nothing is drawn smaller (only the rats). Heights in
# picture pixels: Lowlander 61 to 68, Sylvan 67 to 75, Mountain Dweller 51 to 57 (with a pack 61),
# Beastfolk 60 to 77 (the ox the biggest), Tideborn 53 to 65, orc 69 to 83, ogre 92 to 98. By file name.
const HOVERS := {"lamp_moth": 26.0, "lamp_moth_b": 22.0, "lamp_moth_c": 30.0, "lamp_moth_d": 26.0}   # px above the ground, for those that fly
# Slimes: px of the picture (drips, ripples, the near rim of the puddle) that lie on the floor in front of them. Without
# this the lowest drop would touch the ground, and the body would hang in the air above its shadow.
const PUDDLES := {
	"borrowed_face": 5, "borrowed_face_b": 4, "borrowed_face_c": 5, "hollow_face": 5, "hollow_face_b": 4, "weeper": 4,
	"dreg": 5, "dreg_b": 3, "dreg_c": 7, "dreg_d": 4, "snuffer": 7, "snuffer_b": 5, "snuffer_c": 8,
	"swallower": 8, "swallower_b": 8, "unremembered": 6,
}
const DRAWN_AT := {
	"gnaw_rat": 0.85, "gnaw_rat_b": 0.85, "gnaw_rat_c": 0.85, "gnaw_rat_d": 0.85,
}
const BATTLE_LAYER_DIR := "res://assets/sprites/scenes/layers/"
const BATTLE_FOE_DIR := "res://assets/sprites/characters/demons/"
const BATTLE_SPRITE_SCALE := 1.5    # fighters are shown half as big again as drawn (3 screen px at 1280x720)
# Spots on the path, screen x, front to back; the row decides how deep they stand.
static var HERO_MUTE := 0.0          # extra muting of the heroes while the game runs (0 = as painted)
const MUTED := ["/roster/", "/village/", "niamh", "saintess"]      # who it is for; city people are painted that way
static var FOE_EARTH := 0.6          # how much of the place is in the grey of the demons (0 = as painted)
static var FOE_ASH := Color(1.07, 0.985, 0.92)      # the colour of their skin: ash grey with a little warmth (user: not brown)
static var DREAM_MUTE := 0.0         # extra muting of the creatures of the Abyss (0 = as painted; every picture already keeps the same 60% of its colour)
const OF_DREAMS := ["dreg", "swallower", "gnaw", "lamp", "snuffer", "borrowed", "hollow", "weeper", "unremembered"]      # creatures of the Abyss: muted, never brown
const BATTLE_HERO_X := [272.0, 214.0, 156.0, 100.0, 46.0]
const ROW_FULL := 3                 # so many in one row: whoever joins now goes to the other one, if there is more room
const BATTLE_HERO_SIX := [296.0, 34.0]      # when a story character joins a full party: the first and the last spot, and everybody between them gets room by how wide they are painted
const BATTLE_SIX_ROW := 0.15          # and this much of a person between the two rows
const BATTLE_AWAY := 52.0           # px between two people where the place is seen from further away
const BATTLE_SIX_STEP := 8.0          # px that every second one of a row stands further back, so that nobody hides behind the next one
const BATTLE_SIX_FOES := 18.0         # px that the enemies move away, as long as they fit
const BATTLE_FOE_X := [372.0, 440.0, 510.0, 584.0]      # the front row begins at the first, the back row never before the third
const BATTLE_ROW_GAP := 12.0         # extra px between the last of the front row and the first of the back row
const HUGE := ["gnaw_mother", "unremembered"]          # as wide as two: whoever fights beside them stands further back
const BATTLE_FOE_X_HUGE := [430.0, 526.0, 582.0, 616.0]
const BATTLE_FRONT_Y := 334.0 + 20.0
const BATTLE_BACK_Y := 334.0         # a place's "feet": px further forward for the back and the front row
const BATTLE_BACK_HAZE := 0.02      # thin air over the back row (0.07 turned their outlines grey)
const BATTLE_BREATH := 1.75         # seconds per breath
const BATTLE_SWAY := 6.5            # px the camera drifts while nothing happens
const BATTLE_LEAN := 8.0            # px it slides towards whoever is being struck
const BATTLE_ZOOM := 0.07           # how much it moves in on a blow
# Light per place. light_side: -1 left, 1 right, 0 behind. Shadows fall towards the viewer.
# front: the dark layer nearest the screen ("" = none). props: pictures standing among the buildings, at their feet.
const BATTLE_SCENES := {
	"village_peace": {
		"name": "Hometown, sunrise",
		"tint": Color8(196, 160, 134), "tint_amount": 0.3, "brightness": 0.97, "ink": Color8(38, 27, 27),
		"rim_color": Color8(255, 214, 150), "rim_amount": 0.55, "light_side": -1,
		"shade_color": Color8(34, 22, 26), "shade_amount": 0.3,
		"shadow_amount": 0.66, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(176, 148, 132), "haze": 0.3, "dust": Color8(255, 224, 160), "front": "front_leaves",
	},
	"village_left": {
		"name": "Hometown, the longhouse",
		"tint": Color8(196, 160, 134), "tint_amount": 0.3, "brightness": 0.97, "ink": Color8(38, 27, 27),
		"rim_color": Color8(255, 214, 150), "rim_amount": 0.55, "light_side": -1,
		"shade_color": Color8(34, 22, 26), "shade_amount": 0.3,
		"shadow_amount": 0.66, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(176, 148, 132), "haze": 0.3, "dust": Color8(255, 224, 160), "front": "front_leaves",
	},
	"village_houses": {
		"name": "Hometown, the houses",
		"tint": Color8(196, 160, 134), "tint_amount": 0.3, "brightness": 0.97, "ink": Color8(38, 27, 27),
		"rim_color": Color8(255, 214, 150), "rim_amount": 0.55, "light_side": -1,
		"shade_color": Color8(34, 22, 26), "shade_amount": 0.3,
		"shadow_amount": 0.66, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(176, 148, 132), "haze": 0.3, "dust": Color8(255, 224, 160), "front": "",
	},
	"village_right": {
		"name": "Hometown, the forge",
		"tint": Color8(196, 160, 134), "tint_amount": 0.3, "brightness": 0.97, "ink": Color8(38, 27, 27),
		"rim_color": Color8(255, 214, 150), "rim_amount": 0.55, "light_side": -1,
		"shade_color": Color8(34, 22, 26), "shade_amount": 0.3,
		"shadow_amount": 0.66, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(176, 148, 132), "haze": 0.3, "dust": Color8(255, 224, 160), "front": "",
	},
	"forest_edge": {
		"name": "Forest edge",
		"tint": Color8(176, 160, 128), "tint_amount": 0.32, "brightness": 0.93, "ink": Color8(30, 25, 22),
		"rim_color": Color8(250, 216, 156), "rim_amount": 0.5, "light_side": -1,
		"shade_color": Color8(26, 24, 22), "shade_amount": 0.34,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(150, 156, 140), "haze": 0.2, "dust": Color8(236, 226, 180), "front": "front_leaves_olive",
	},
	"forest_road": {
		"name": "Forest road",
		"tint": Color8(166, 158, 138), "tint_amount": 0.34, "brightness": 0.88, "ink": Color8(26, 23, 22),
		"rim_color": Color8(240, 206, 156), "rim_amount": 0.46, "light_side": -1,
		"shade_color": Color8(22, 22, 22), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(140, 148, 138), "haze": 0.24, "dust": Color8(220, 214, 180), "front": "front_leaves_olive",
	},
	"forest_deep": {
		"name": "Deep forest",
		"tint": Color8(136, 146, 130), "tint_amount": 0.38, "brightness": 0.82, "ink": Color8(20, 22, 21),
		"rim_color": Color8(196, 214, 190), "rim_amount": 0.42, "light_side": -1,
		"shade_color": Color8(16, 20, 20), "shade_amount": 0.4,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(112, 126, 116), "haze": 0.24, "dust": Color8(190, 206, 180), "front": "front_leaves_deep",
	},
	"forest_dead": {
		"name": "Dead forest",
		"tint": Color8(146, 112, 102), "tint_amount": 0.4, "brightness": 0.82, "ink": Color8(20, 16, 17),
		"rim_color": Color8(230, 110, 80), "rim_amount": 0.5, "light_side": 1,
		"shade_color": Color8(16, 12, 14), "shade_amount": 0.4,
		"shadow_amount": 0.66, "shadow_length": 0.3, "shadow_lean": -0.8,
		"mist": Color8(96, 76, 72), "haze": 0.28, "dust": Color8(176, 166, 160), "front": "front_branches",
		"ash": true,
	},
	"deadwood_edge": {
		"name": "Edge of the Dead Wood",      # where the queen's army fights before the last battle
		"tint": Color8(150, 124, 116), "tint_amount": 0.36, "brightness": 0.88, "ink": Color8(20, 16, 17),
		"rim_color": Color8(224, 150, 124), "rim_amount": 0.46, "light_side": 0,
		"shade_color": Color8(16, 12, 14), "shade_amount": 0.34,
		"shadow_amount": 0.66, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(104, 88, 86), "haze": 0.24, "dust": Color8(176, 166, 160), "front": "front_branches",
		"ash": true,
	},
	"forest_portal": {
		"name": "War camp in the forest",      # the ring of stones summons the demons
		"tint": Color8(156, 96, 84), "tint_amount": 0.4, "brightness": 0.86, "ink": Color8(24, 14, 16),
		"rim_color": Color8(255, 92, 54), "rim_amount": 0.6, "light_side": 0,
		"shade_color": Color8(20, 10, 14), "shade_amount": 0.3,
		"shadow_amount": 0.74, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(92, 50, 44), "haze": 0.24, "dust": Color8(190, 150, 140), "front": "front_branches",
		"ash": true,
	},
	"night_camp_woods": {
		"name": "Night camp", "fire": Vector2(281, 224),
		"tint": Color8(186, 122, 82), "tint_amount": 0.36, "brightness": 0.86, "ink": Color8(20, 17, 20),
		"rim_color": Color8(255, 158, 78), "rim_amount": 0.62, "light_side": 0,
		"shade_color": Color8(12, 12, 20), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.0,
		"mist": Color8(56, 62, 80), "haze": 0.08, "dust": Color8(255, 170, 90), "front": "",
	},
	"night_camp_ruins": {
		"name": "Night camp", "fire": Vector2(281, 224),
		"tint": Color8(168, 118, 88), "tint_amount": 0.36, "brightness": 0.86, "ink": Color8(20, 17, 20),
		"rim_color": Color8(255, 158, 78), "rim_amount": 0.62, "light_side": 0,
		"shade_color": Color8(12, 12, 20), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.0,
		"mist": Color8(56, 62, 80), "haze": 0.08, "dust": Color8(255, 170, 90), "front": "",
	},
	"night_forest": {
		"name": "The night road", "layers": "forest_edge", "tone": Color8(86, 98, 128),
		"tint": Color8(112, 124, 150), "tint_amount": 0.42, "brightness": 0.74, "ink": Color8(16, 17, 24),
		"rim_color": Color8(240, 140, 84), "rim_amount": 0.45, "light_side": -1,
		"shade_color": Color8(12, 14, 22), "shade_amount": 0.38,
		"shadow_amount": 0.55, "shadow_length": 0.3, "shadow_lean": 0.9,
		"mist": Color8(66, 76, 94), "haze": 0.26, "dust": Color8(240, 150, 90), "front": "front_leaves_night",
	},
	"mountain_pass": {
		"name": "The mountain pass",
		"ash": true,
		"tint": Color8(132, 146, 172), "tint_amount": 0.36, "brightness": 0.86, "ink": Color8(18, 20, 28),
		"rim_color": Color8(200, 216, 240), "rim_amount": 0.5, "light_side": 1,
		"shade_color": Color8(16, 20, 30), "shade_amount": 0.36,
		"shadow_amount": 0.55, "shadow_length": 0.3, "shadow_lean": -0.6,
		"mist": Color8(120, 134, 156), "haze": 0.2, "dust": Color8(226, 234, 244), "front": "",
	},
	"city_hill": {
		"name": "The last hill",
		"tint": Color8(178, 150, 120), "tint_amount": 0.32, "brightness": 0.92, "ink": Color8(30, 23, 21),
		"rim_color": Color8(255, 214, 150), "rim_amount": 0.55, "light_side": -1,
		"shade_color": Color8(28, 22, 22), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(158, 136, 114), "haze": 0.16, "dust": Color8(250, 220, 170), "front": "",
	},
	"void": {
		"name": "",
		"tint": Color8(120, 118, 124), "tint_amount": 0.2, "brightness": 0.8, "ink": Color8(4, 4, 6),
		"rim_color": Color8(214, 190, 130), "rim_amount": 0.4, "light_side": 0,
		"shade_color": Color8(6, 6, 8), "shade_amount": 0.3,
		"shadow_amount": 0.0, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(30, 28, 32), "haze": 0.0, "dust": Color8(214, 190, 130), "front": "",
	},
	"village_dusk": {
		"name": "Hometown, nightfall", "layers": "village_peace", "tone": Color8(104, 112, 142),
		"tint": Color8(112, 122, 150), "tint_amount": 0.42, "brightness": 0.74, "ink": Color8(18, 18, 24),
		"rim_color": Color8(250, 176, 104), "rim_amount": 0.45, "light_side": 0,
		"shade_color": Color8(14, 16, 24), "shade_amount": 0.36,
		"shadow_amount": 0.5, "shadow_length": 0.22, "shadow_lean": 0.2,
		"mist": Color8(74, 82, 100), "haze": 0.24, "dust": Color8(250, 196, 120), "front": "front_leaves",
	},
	"village_burning": {
		"name": "Hometown, the raid",
		"tint": Color8(150, 84, 66), "tint_amount": 0.42, "brightness": 0.82, "ink": Color8(20, 11, 14),
		"rim_color": Color8(255, 128, 52), "rim_amount": 0.62, "light_side": 0,
		"shade_color": Color8(8, 4, 8), "shade_amount": 0.26,
		"shadow_amount": 0.86, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(96, 38, 26), "haze": 0.26, "dust": Color8(255, 130, 60), "front": "front_branches",
	},
	"village_left_burning": {
		"name": "Hometown, the west end",
		"tint": Color8(150, 84, 66), "tint_amount": 0.42, "brightness": 0.82, "ink": Color8(20, 11, 14),
		"rim_color": Color8(255, 128, 52), "rim_amount": 0.62, "light_side": 0,
		"shade_color": Color8(8, 4, 8), "shade_amount": 0.26,
		"shadow_amount": 0.86, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(96, 38, 26), "haze": 0.26, "dust": Color8(255, 130, 60), "front": "front_branches",
	},
	"village_ruins_sun": {      # the homecoming after the last fight: the light of the peaceful village
		"name": "Hometown in ruins, in the sun",
		"tint": Color8(196, 160, 134), "tint_amount": 0.3, "brightness": 0.97, "ink": Color8(38, 27, 27),
		"rim_color": Color8(255, 214, 150), "rim_amount": 0.55, "light_side": -1,
		"shade_color": Color8(34, 22, 26), "shade_amount": 0.3,
		"shadow_amount": 0.66, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(176, 148, 132), "haze": 0.3, "dust": Color8(255, 224, 160), "front": "front_branches",
	},
	"village_ruins": {
		"name": "Hometown in ruins",
		"tint": Color8(158, 154, 150), "tint_amount": 0.34, "brightness": 0.92, "ink": Color8(28, 26, 27),
		"rim_color": Color8(222, 218, 206), "rim_amount": 0.42, "light_side": -1,
		"shade_color": Color8(26, 24, 28), "shade_amount": 0.32,
		"shadow_amount": 0.56, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(146, 142, 138), "haze": 0.28, "dust": Color8(190, 188, 182), "front": "front_branches",
	},
	"city_gate": {
		"name": "City gate",
		"tint": Color8(178, 150, 128), "tint_amount": 0.3, "brightness": 0.94, "ink": Color8(32, 25, 25),
		"rim_color": Color8(255, 212, 156), "rim_amount": 0.5, "light_side": -1,
		"shade_color": Color8(28, 21, 25), "shade_amount": 0.32,
		"shadow_amount": 0.64, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(142, 124, 112), "haze": 0.24, "dust": Color8(240, 214, 170), "front": "",
	},
	"city_square": {
		"feet": Vector2(12, 6),
		"name": "City square",
		"tint": Color8(160, 146, 130), "tint_amount": 0.32, "brightness": 0.92, "ink": Color8(28, 24, 25),
		"rim_color": Color8(244, 210, 164), "rim_amount": 0.46, "light_side": -1,
		"shade_color": Color8(24, 20, 25), "shade_amount": 0.34,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(122, 112, 104), "haze": 0.24, "dust": Color8(230, 206, 170), "front": "front_city",
	},
	"city_refugees": {
		"feet": Vector2(12, 6),
		"name": "Refugee quarter",
		"tint": Color8(160, 146, 130), "tint_amount": 0.32, "brightness": 0.92, "ink": Color8(28, 24, 25),
		"rim_color": Color8(244, 210, 164), "rim_amount": 0.46, "light_side": -1,
		"shade_color": Color8(24, 20, 25), "shade_amount": 0.34,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(122, 112, 104), "haze": 0.24, "dust": Color8(230, 206, 170), "front": "front_city",
	},
	"city_smiths": {
		"feet": Vector2(14, 7),
		"name": "Smiths' street",
		"tint": Color8(160, 146, 130), "tint_amount": 0.32, "brightness": 0.92, "ink": Color8(28, 24, 25),
		"rim_color": Color8(244, 210, 164), "rim_amount": 0.46, "light_side": -1,
		"shade_color": Color8(24, 20, 25), "shade_amount": 0.34,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(122, 112, 104), "haze": 0.24, "dust": Color8(230, 206, 170), "front": "front_city",
	},
	"city_guild": {
		"feet": Vector2(12, 6),
		"name": "Guild street",
		"tint": Color8(160, 146, 130), "tint_amount": 0.32, "brightness": 0.92, "ink": Color8(28, 24, 25),
		"rim_color": Color8(244, 210, 164), "rim_amount": 0.46, "light_side": -1,
		"shade_color": Color8(24, 20, 25), "shade_amount": 0.34,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(122, 112, 104), "haze": 0.24, "dust": Color8(230, 206, 170), "front": "front_city",
	},
	"city_castle": {
		"feet": Vector2(22, 9),
		"name": "Castle court",
		"tint": Color8(160, 146, 130), "tint_amount": 0.32, "brightness": 0.92, "ink": Color8(28, 24, 25),
		"rim_color": Color8(244, 210, 164), "rim_amount": 0.46, "light_side": -1,
		"shade_color": Color8(24, 20, 25), "shade_amount": 0.34,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(122, 112, 104), "haze": 0.24, "dust": Color8(230, 206, 170), "front": "",
	},
	"city_castle_doors": {
		"feet": Vector2(22, 9),
		"name": "The castle doors",
		"tint": Color8(160, 146, 130), "tint_amount": 0.32, "brightness": 0.92, "ink": Color8(28, 24, 25),
		"rim_color": Color8(244, 210, 164), "rim_amount": 0.46, "light_side": -1,
		"shade_color": Color8(24, 20, 25), "shade_amount": 0.34,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(122, 112, 104), "haze": 0.24, "dust": Color8(230, 206, 170), "front": "",
	},
	"city_delvers": {
		"feet": Vector2(13, 7),
		"name": "Delvers' row",
		"tint": Color8(160, 146, 130), "tint_amount": 0.32, "brightness": 0.92, "ink": Color8(28, 24, 25),
		"rim_color": Color8(244, 210, 164), "rim_amount": 0.46, "light_side": -1,
		"shade_color": Color8(24, 20, 25), "shade_amount": 0.34,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(122, 112, 104), "haze": 0.24, "dust": Color8(230, 206, 170), "front": "front_city",
	},	"city_camp": {
		"feet": Vector2(14, 7),
		"name": "The expedition camp",
		"tint": Color8(160, 146, 130), "tint_amount": 0.32, "brightness": 0.92, "ink": Color8(28, 24, 25),
		"rim_color": Color8(244, 210, 164), "rim_amount": 0.46, "light_side": -1,
		"shade_color": Color8(24, 20, 25), "shade_amount": 0.34,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(122, 112, 104), "haze": 0.24, "dust": Color8(230, 206, 170), "front": "",
	},	"city_labyrinth": {
		"feet": Vector2(22, 9),
		"name": "The Abyss gate",
		"tint": Color8(160, 146, 130), "tint_amount": 0.32, "brightness": 0.92, "ink": Color8(28, 24, 25),
		"rim_color": Color8(244, 210, 164), "rim_amount": 0.46, "light_side": -1,
		"shade_color": Color8(24, 20, 25), "shade_amount": 0.34,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(122, 112, 104), "haze": 0.24, "dust": Color8(230, 206, 170), "front": "",
	},
	"city_guildhall": {
		"name": "Adventurers' Guild",
		"tint": Color8(190, 134, 88), "tint_amount": 0.34, "brightness": 0.9, "ink": Color8(28, 19, 16),
		"rim_color": Color8(255, 172, 92), "rim_amount": 0.55, "light_side": 0,
		"shade_color": Color8(24, 14, 12), "shade_amount": 0.26,
		"shadow_amount": 0.7, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(92, 64, 46), "haze": 0.14, "dust": Color8(255, 190, 110), "front": "",
	},
	"tavern": {
		"name": "Tavern",
		"tint": Color8(190, 134, 88), "tint_amount": 0.34, "brightness": 0.9, "ink": Color8(28, 19, 16),
		"rim_color": Color8(255, 172, 92), "rim_amount": 0.55, "light_side": 0,
		"shade_color": Color8(24, 14, 12), "shade_amount": 0.26,
		"shadow_amount": 0.7, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(92, 64, 46), "haze": 0.14, "dust": Color8(255, 190, 110), "front": "",
	},
	"shop_nell": {
		"name": "Nell's Goods",
		"tint": Color8(190, 134, 88), "tint_amount": 0.34, "brightness": 0.9, "ink": Color8(28, 19, 16),
		"rim_color": Color8(255, 172, 92), "rim_amount": 0.55, "light_side": 0,
		"shade_color": Color8(24, 14, 12), "shade_amount": 0.26,
		"shadow_amount": 0.7, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(92, 64, 46), "haze": 0.14, "dust": Color8(255, 190, 110), "front": "",
	},
	"shop_ottla": {
		"name": "Dalisay's herb shop",
		"tint": Color8(190, 134, 88), "tint_amount": 0.34, "brightness": 0.9, "ink": Color8(28, 19, 16),
		"rim_color": Color8(255, 172, 92), "rim_amount": 0.55, "light_side": 0,
		"shade_color": Color8(24, 14, 12), "shade_amount": 0.26,
		"shadow_amount": 0.7, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(92, 64, 46), "haze": 0.14, "dust": Color8(255, 190, 110), "front": "",
	},
	"shop_hob": {
		"name": "Hob's delving shop",
		"tint": Color8(190, 134, 88), "tint_amount": 0.34, "brightness": 0.9, "ink": Color8(28, 19, 16),
		"rim_color": Color8(255, 172, 92), "rim_amount": 0.55, "light_side": 0,
		"shade_color": Color8(24, 14, 12), "shade_amount": 0.26,
		"shadow_amount": 0.7, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(92, 64, 46), "haze": 0.14, "dust": Color8(255, 190, 110), "front": "",
	},
	"tavern_room": {
		"name": "Tavern bedroom",
		"tint": Color8(180, 146, 106), "tint_amount": 0.32, "brightness": 0.88, "ink": Color8(24, 20, 18),
		"rim_color": Color8(255, 200, 124), "rim_amount": 0.5, "light_side": 0,
		"shade_color": Color8(20, 15, 14), "shade_amount": 0.28,
		"shadow_amount": 0.7, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(84, 68, 52), "haze": 0.14, "dust": Color8(255, 206, 130), "front": "",
	},	"cathedral": {
		"name": "Cathedral",
		"tint": Color8(180, 146, 106), "tint_amount": 0.32, "brightness": 0.88, "ink": Color8(24, 20, 18),
		"rim_color": Color8(255, 200, 124), "rim_amount": 0.5, "light_side": 0,
		"shade_color": Color8(20, 15, 14), "shade_amount": 0.28,
		"shadow_amount": 0.7, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(84, 68, 52), "haze": 0.14, "dust": Color8(255, 206, 130), "front": "",
	},
	"war_council": {
		"name": "War council hall",
		"tint": Color8(178, 136, 100), "tint_amount": 0.32, "brightness": 0.9, "ink": Color8(26, 20, 18),
		"rim_color": Color8(255, 176, 100), "rim_amount": 0.52, "light_side": 1,
		"shade_color": Color8(22, 16, 16), "shade_amount": 0.32,
		"shadow_amount": 0.68, "shadow_length": 0.3, "shadow_lean": -0.8,
		"mist": Color8(88, 68, 54), "haze": 0.14, "dust": Color8(255, 196, 120), "front": "",
	},
	"border_camp": {
		"name": "Border camp",
		"tint": Color8(160, 126, 106), "tint_amount": 0.36, "brightness": 0.86, "ink": Color8(26, 20, 21),
		"rim_color": Color8(240, 166, 104), "rim_amount": 0.55, "light_side": -1,
		"shade_color": Color8(22, 17, 22), "shade_amount": 0.36,
		"shadow_amount": 0.66, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(104, 86, 80), "haze": 0.28, "dust": Color8(230, 170, 120), "front": "front_branches",
	},
	"queens_fields": {
		"name": "Queen's fields",
		"tint": Color8(178, 150, 120), "tint_amount": 0.32, "brightness": 0.92, "ink": Color8(30, 23, 21),
		"rim_color": Color8(255, 214, 150), "rim_amount": 0.55, "light_side": -1,
		"shade_color": Color8(28, 22, 22), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(158, 136, 114), "haze": 0.16, "dust": Color8(250, 220, 170), "front": "",
	},
	"long_field": {
		"name": "The Long Field",
		"tint": Color8(160, 164, 156), "tint_amount": 0.3, "brightness": 0.93, "ink": Color8(27, 26, 27),
		"rim_color": Color8(236, 214, 180), "rim_amount": 0.45, "light_side": -1,
		"shade_color": Color8(24, 24, 28), "shade_amount": 0.32,
		"shadow_amount": 0.6, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(150, 154, 150), "haze": 0.26, "dust": Color8(200, 200, 190), "front": "",
	},
	"stone_bridge": {
		"name": "Stone bridge",
		"tint": Color8(160, 126, 106), "tint_amount": 0.36, "brightness": 0.86, "ink": Color8(26, 20, 21),
		"rim_color": Color8(240, 166, 104), "rim_amount": 0.55, "light_side": -1,
		"shade_color": Color8(22, 17, 22), "shade_amount": 0.36,
		"shadow_amount": 0.66, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(104, 86, 80), "haze": 0.28, "dust": Color8(230, 170, 120), "front": "",
	},
	"frontier_fort": {
		"name": "Frontier fort",
		"tint": Color8(160, 164, 156), "tint_amount": 0.3, "brightness": 0.93, "ink": Color8(27, 26, 27),
		"rim_color": Color8(236, 214, 180), "rim_amount": 0.45, "light_side": -1,
		"shade_color": Color8(24, 24, 28), "shade_amount": 0.32,
		"shadow_amount": 0.6, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(150, 154, 150), "haze": 0.26, "dust": Color8(200, 200, 190), "front": "",
	},
	"raider_depot": {
		"name": "Raider depot",
		"tint": Color8(160, 164, 156), "tint_amount": 0.3, "brightness": 0.93, "ink": Color8(27, 26, 27),
		"rim_color": Color8(236, 214, 180), "rim_amount": 0.45, "light_side": -1,
		"shade_color": Color8(24, 24, 28), "shade_amount": 0.32,
		"shadow_amount": 0.6, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(150, 154, 150), "haze": 0.26, "dust": Color8(200, 200, 190), "front": "",
	},
	"roadside_chapel": {
		"name": "Roadside chapel",
		"tint": Color8(160, 164, 156), "tint_amount": 0.3, "brightness": 0.93, "ink": Color8(27, 26, 27),
		"rim_color": Color8(236, 214, 180), "rim_amount": 0.45, "light_side": -1,
		"shade_color": Color8(24, 24, 28), "shade_amount": 0.32,
		"shadow_amount": 0.6, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(150, 154, 150), "haze": 0.26, "dust": Color8(200, 200, 190), "front": "front_branches",
	},
	"burned_fields": {
		"name": "Burned fields",
		"tint": Color8(160, 164, 156), "tint_amount": 0.3, "brightness": 0.93, "ink": Color8(27, 26, 27),
		"rim_color": Color8(236, 214, 180), "rim_amount": 0.45, "light_side": -1,
		"shade_color": Color8(24, 24, 28), "shade_amount": 0.32,
		"shadow_amount": 0.6, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(150, 154, 150), "haze": 0.26, "dust": Color8(200, 200, 190), "front": "",
	},
	"laby_stair": {
		"name": "The Abyss: foot of the stair",
		"tint": Color8(140, 140, 136), "tint_amount": 0.32, "brightness": 0.84, "ink": Color8(20, 18, 18),
		"rim_color": Color8(190, 206, 208), "rim_amount": 0.45, "light_side": 1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": -0.6,
		"mist": Color8(92, 92, 92), "haze": 0.16, "dust": Color8(200, 210, 212), "front": "",
	},
	"laby_hall": {
		"name": "The Abyss: hall of bowed gods",
		"tint": Color8(150, 132, 112), "tint_amount": 0.3, "brightness": 0.86, "ink": Color8(20, 18, 18),
		"rim_color": Color8(255, 186, 112), "rim_amount": 0.5, "light_side": 1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": -0.6,
		"mist": Color8(74, 64, 58), "haze": 0.16, "dust": Color8(200, 180, 150), "front": "",
	},
	"laby_hall_b": {
		"name": "The Abyss: hall of bowed gods",
		"tint": Color8(150, 132, 112), "tint_amount": 0.3, "brightness": 0.86, "ink": Color8(20, 18, 18),
		"rim_color": Color8(255, 186, 112), "rim_amount": 0.5, "light_side": -1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.6,
		"mist": Color8(74, 64, 58), "haze": 0.16, "dust": Color8(200, 180, 150), "front": "",
	},
	"laby_arch": {
		"name": "The Abyss: crossing",
		"tint": Color8(150, 132, 112), "tint_amount": 0.3, "brightness": 0.86, "ink": Color8(20, 18, 18),
		"rim_color": Color8(255, 186, 112), "rim_amount": 0.5, "light_side": 1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": -0.6,
		"mist": Color8(74, 64, 58), "haze": 0.16, "dust": Color8(200, 180, 150), "front": "",
	},
	"laby_broken": {
		"name": "The Abyss: broken hall",
		"tint": Color8(140, 140, 136), "tint_amount": 0.32, "brightness": 0.84, "ink": Color8(20, 18, 18),
		"rim_color": Color8(190, 206, 208), "rim_amount": 0.45, "light_side": -1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.6,
		"mist": Color8(74, 70, 66), "haze": 0.18, "dust": Color8(200, 180, 150), "front": "",
	},
	"laby_camp": {
		"name": "The Abyss: a cold camp",
		"tint": Color8(140, 140, 136), "tint_amount": 0.32, "brightness": 0.84, "ink": Color8(20, 18, 18),
		"rim_color": Color8(190, 206, 208), "rim_amount": 0.45, "light_side": 1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": -0.6,
		"mist": Color8(66, 60, 58), "haze": 0.16, "dust": Color8(200, 180, 150), "front": "",
	},
	"laby_vault": {
		"name": "The Abyss: candlelit niche",
		"tint": Color8(150, 132, 112), "tint_amount": 0.3, "brightness": 0.86, "ink": Color8(20, 18, 18),
		"rim_color": Color8(255, 186, 112), "rim_amount": 0.5, "light_side": 1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": -0.6,
		"mist": Color8(80, 66, 54), "haze": 0.14, "dust": Color8(200, 180, 150), "front": "",
	},
	"laby_nest": {
		"name": "The Abyss: the heap",
		"tint": Color8(140, 140, 136), "tint_amount": 0.32, "brightness": 0.84, "ink": Color8(20, 18, 18),
		"rim_color": Color8(190, 206, 208), "rim_amount": 0.45, "light_side": 1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": -0.6,
		"mist": Color8(76, 74, 66), "haze": 0.18, "dust": Color8(200, 180, 150), "front": "",
	},
	"laby_down": {
		"name": "The Abyss: the glowing gate",
		"tint": Color8(132, 122, 150), "tint_amount": 0.34, "brightness": 0.84, "ink": Color8(20, 18, 18),
		"rim_color": Color8(168, 128, 226), "rim_amount": 0.55, "light_side": 1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": -0.6,
		"mist": Color8(74, 64, 90), "haze": 0.2, "dust": Color8(180, 156, 214), "front": "",
	},
	"laby_gate": {
		"name": "The Abyss: the barred gate",
		"tint": Color8(134, 126, 120), "tint_amount": 0.34, "brightness": 0.84, "ink": Color8(20, 18, 18),
		"rim_color": Color8(220, 196, 164), "rim_amount": 0.55, "light_side": 1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": -0.6,
		"mist": Color8(64, 60, 62), "haze": 0.2, "dust": Color8(196, 180, 158), "front": "",
	},
	"laby_cells": {
		"name": "The Abyss: the empty cells",
		"tint": Color8(150, 132, 112), "tint_amount": 0.3, "brightness": 0.82, "ink": Color8(20, 18, 18),
		"rim_color": Color8(255, 186, 112), "rim_amount": 0.5, "light_side": 1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": -0.6,
		"mist": Color8(74, 64, 58), "haze": 0.16, "dust": Color8(200, 180, 150), "front": "",
	},
	"laby_cells_b": {
		"name": "The Abyss: the empty cells",
		"tint": Color8(150, 132, 112), "tint_amount": 0.3, "brightness": 0.82, "ink": Color8(20, 18, 18),
		"rim_color": Color8(255, 186, 112), "rim_amount": 0.5, "light_side": -1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.6,
		"mist": Color8(74, 64, 58), "haze": 0.16, "dust": Color8(200, 180, 150), "front": "",
	},
	"laby_prison": {
		"name": "The Abyss: the last cell",
		"tint": Color8(146, 132, 116), "tint_amount": 0.34, "brightness": 0.84, "ink": Color8(20, 18, 18),
		"rim_color": Color8(255, 186, 112), "rim_amount": 0.55, "light_side": 1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": -0.6,
		"mist": Color8(72, 66, 64), "haze": 0.2, "dust": Color8(196, 180, 158), "front": "",
	},
	"laby_arch_2": {
		"name": "The Abyss: crossing",
		"tint": Color8(134, 126, 120), "tint_amount": 0.3, "brightness": 0.8, "ink": Color8(20, 18, 18),
		"rim_color": Color8(255, 186, 112), "rim_amount": 0.5, "light_side": 1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": -0.6,
		"mist": Color8(64, 60, 62), "haze": 0.16, "dust": Color8(200, 180, 150), "front": "",
	},
	"laby_arch_b_2": {
		"name": "The Abyss: crossing",
		"tint": Color8(134, 126, 120), "tint_amount": 0.3, "brightness": 0.8, "ink": Color8(20, 18, 18),
		"rim_color": Color8(255, 186, 112), "rim_amount": 0.5, "light_side": -1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.6,
		"mist": Color8(64, 60, 62), "haze": 0.16, "dust": Color8(200, 180, 150), "front": "",
	},
	"laby_broken_2": {
		"name": "The Abyss: broken hall",
		"tint": Color8(134, 126, 120), "tint_amount": 0.32, "brightness": 0.8, "ink": Color8(20, 18, 18),
		"rim_color": Color8(190, 206, 208), "rim_amount": 0.45, "light_side": -1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.6,
		"mist": Color8(64, 60, 62), "haze": 0.18, "dust": Color8(200, 180, 150), "front": "",
	},
	"laby_vault_2": {
		"name": "The Abyss: candlelit niche",
		"tint": Color8(134, 126, 120), "tint_amount": 0.3, "brightness": 0.8, "ink": Color8(20, 18, 18),
		"rim_color": Color8(255, 186, 112), "rim_amount": 0.5, "light_side": 1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": -0.6,
		"mist": Color8(64, 60, 62), "haze": 0.14, "dust": Color8(200, 180, 150), "front": "",
	},
	"laby_camp_2": {
		"name": "The Abyss: a cold camp",
		"tint": Color8(134, 126, 120), "tint_amount": 0.32, "brightness": 0.8, "ink": Color8(20, 18, 18),
		"rim_color": Color8(190, 206, 208), "rim_amount": 0.45, "light_side": 1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": -0.6,
		"mist": Color8(64, 60, 62), "haze": 0.16, "dust": Color8(200, 180, 150), "front": "",
	},
	"laby_hall_b_2": {
		"name": "The Abyss: hall of bowed gods",
		"tint": Color8(134, 126, 120), "tint_amount": 0.3, "brightness": 0.8, "ink": Color8(20, 18, 18),
		"rim_color": Color8(255, 186, 112), "rim_amount": 0.5, "light_side": -1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.6,
		"mist": Color8(64, 60, 62), "haze": 0.16, "dust": Color8(200, 180, 150), "front": "",
	},
	"old_mine": {
		"name": "Old mine",
		"tint": Color8(140, 136, 128), "tint_amount": 0.34, "brightness": 0.82, "ink": Color8(20, 18, 18),
		"rim_color": Color8(196, 208, 212), "rim_amount": 0.5, "light_side": -1,
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.38,
		"shadow_amount": 0.7, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(70, 66, 62), "haze": 0.18, "dust": Color8(170, 180, 184), "front": "",
	},
	"mine_gate": {               # the way into the old mine: a stone doorway, and beside it the hole the demons dug
		"name": "The way into the old mine",
		"tint": Color8(128, 130, 116), "tint_amount": 0.32, "brightness": 0.82, "ink": Color8(17, 18, 17),
		"rim_color": Color8(226, 184, 120), "rim_amount": 0.45, "light_side": -1,
		"shade_color": Color8(12, 13, 13), "shade_amount": 0.38,
		"shadow_amount": 0.7, "shadow_length": 0.3, "shadow_lean": 0.6,
		"mist": Color8(58, 62, 58), "haze": 0.16, "dust": Color8(190, 176, 140), "front": "",
	},
	"broken_gate": {      # the last battle of Act 1. people = seen from further away; ours, theirs = where everybody stands; gate = where they come out
		"name": "The Broken Gate",
		"people": 0.6667, "ours": [324.0, 52.0], "rows": [0.0, -10.0, -20.0], "theirs": [496.0, 414.0, 366.0, 560.0], "gate": 334.0,
		"tint": Color8(156, 92, 78), "tint_amount": 0.24, "brightness": 1.06, "ink": Color8(22, 13, 15),
		"rim_color": Color8(255, 92, 56), "rim_amount": 0.6, "light_side": 0,
		"shade_color": Color8(16, 9, 12), "shade_amount": 0.2,
		"shadow_amount": 0.78, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(88, 48, 42), "haze": 0.1, "dust": Color8(255, 100, 60), "front": "",
	},
	"ashford_fire": {
		"name": "Ashford, burning",
		"tint": Color8(150, 84, 66), "tint_amount": 0.42, "brightness": 0.82, "ink": Color8(20, 11, 14),
		"rim_color": Color8(255, 128, 52), "rim_amount": 0.62, "light_side": 0,
		"shade_color": Color8(8, 4, 8), "shade_amount": 0.26,
		"shadow_amount": 0.86, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(96, 38, 26), "haze": 0.26, "dust": Color8(255, 130, 60), "front": "",
	},
	"ashford": {
		"feet": Vector2(12, 6),
		"name": "Ashford",
		"tint": Color8(160, 146, 130), "tint_amount": 0.32, "brightness": 0.92, "ink": Color8(28, 24, 25),
		"rim_color": Color8(244, 210, 164), "rim_amount": 0.46, "light_side": -1,
		"shade_color": Color8(24, 20, 25), "shade_amount": 0.34,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(122, 112, 104), "haze": 0.24, "dust": Color8(230, 206, 170), "front": "",
	},
	"knights_hall": {
		"name": "The Knights' Hall",
		"tint": Color8(178, 136, 100), "tint_amount": 0.32, "brightness": 0.9, "ink": Color8(26, 20, 18),
		"rim_color": Color8(255, 176, 100), "rim_amount": 0.52, "light_side": 1,
		"shade_color": Color8(22, 16, 16), "shade_amount": 0.32,
		"shadow_amount": 0.68, "shadow_length": 0.3, "shadow_lean": -0.8,
		"mist": Color8(88, 68, 54), "haze": 0.14, "dust": Color8(255, 196, 120), "front": "",
	},
	"ashford_yard": {      # Vorgath in the castle yard: the last battle of Act 1, seen from further away
		"name": "Ashford, the castle yard",
		"people": 0.6667, "ours": [324.0, 52.0], "rows": [0.0, -10.0, -20.0], "theirs": [496.0, 414.0, 366.0, 560.0], "gate": 334.0,
		"tint": Color8(156, 92, 78), "tint_amount": 0.24, "brightness": 1.06, "ink": Color8(22, 13, 15),
		"rim_color": Color8(255, 92, 56), "rim_amount": 0.6, "light_side": 0,
		"shade_color": Color8(16, 9, 12), "shade_amount": 0.2,
		"shadow_amount": 0.78, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(88, 48, 42), "haze": 0.1, "dust": Color8(255, 100, 60), "front": "",
	},
	"broken_gate_shut": {      # the world behind it is gone. people = seen from further away; ours, theirs = where everybody stands; gate = where they come out
		"name": "The Broken Gate, after the fight",
		"people": 0.6667, "ours": [324.0, 52.0], "rows": [0.0, -10.0, -20.0], "theirs": [496.0, 414.0, 366.0, 560.0], "gate": 334.0,
		"layers": "broken_gate_shut",
		"tint": Color8(196, 160, 134), "tint_amount": 0.3, "brightness": 0.92, "ink": Color8(38, 27, 27),
		"rim_color": Color8(255, 214, 150), "rim_amount": 0.55, "light_side": -1,
		"shade_color": Color8(34, 22, 26), "shade_amount": 0.3,
		"shadow_amount": 0.66, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(120, 114, 112), "haze": 0.1, "dust": Color8(255, 224, 160), "front": "",
	},
	"captains_camp_shut": {      # the summoning stones are dark: the light of the peaceful village
		"name": "The war camp, after the fight",
		"layers": "forest_portal_shut",
		"tint": Color8(196, 160, 134), "tint_amount": 0.3, "brightness": 0.97, "ink": Color8(38, 27, 27),
		"rim_color": Color8(255, 214, 150), "rim_amount": 0.55, "light_side": -1,
		"shade_color": Color8(34, 22, 26), "shade_amount": 0.3,
		"shadow_amount": 0.66, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(176, 148, 132), "haze": 0.3, "dust": Color8(255, 224, 160), "front": "front_branches",
	},
	"captains_camp": {
		"name": "Baalzakar's camp",
		"tint": Color8(156, 92, 78), "tint_amount": 0.4, "brightness": 0.84, "ink": Color8(22, 13, 15),
		"rim_color": Color8(255, 92, 56), "rim_amount": 0.6, "light_side": 0,
		"shade_color": Color8(16, 9, 12), "shade_amount": 0.3,
		"shadow_amount": 0.78, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(88, 48, 42), "haze": 0.28, "dust": Color8(255, 100, 60), "front": "front_branches",
		"layers": "forest_portal",      # the same war camp as in the prologue, with the summoning stones
	},
}
# Every place of Act 1, in story order (Left / Right in the look test).
const BATTLE_ACT1 := ["village_peace", "forest_edge", "forest_deep", "forest_dead", "deadwood_edge", "forest_portal", "village_left_burning", "city_gate", "city_refugees", "city_square", "city_smiths", "city_guild", "city_guildhall", "city_castle", "city_delvers", "city_camp", "city_labyrinth", "tavern", "cathedral",
	"war_council", "queens_fields", "border_camp", "long_field", "stone_bridge", "roadside_chapel", "burned_fields", "old_mine", "mine_gate", "frontier_fort", "raider_depot", "village_ruins", "captains_camp", "broken_gate", "ashford", "ashford_fire", "ashford_yard", "knights_hall"]
# Who stands there in the look test (Company screen, Enter).
const BATTLE_TEST_FOES := ["war_goblin", "war_orc", "thrall_slave", "nameless_knight"]
