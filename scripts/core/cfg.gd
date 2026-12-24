extends RefCounted
################################################################################################
# Every tuning number and content list in the game lives in this one file.
# Change a value, press F5, feel the difference.
# Design source: Game Design Document Revision 146 (section numbers in the comments below).
# Numbers marked "tune" are first guesses the GDD leaves open.
################################################################################################

########################################## Look ###############################################

# --- Colour grade over the whole picture (dark fantasy look). 1.0 = untouched.
# Kept gentle: the art is already drab, so a heavy grade made everything grey and dim.
const GRADE_SATURATION := 0.9
const GRADE_CONTRAST := 1.03
const GRADE_BRIGHTNESS := 1.02
const GRADE_TINT := Color(0.99, 0.99, 1.0)

###################################### Races (GDD 2.2) #######################################

# Six attributes (GDD 3.2). Every character starts at ATTR_BASE in each, then adds their
# class's main attributes, their race's bonuses and (Lowlanders) one free point.
const ATTRS := ["str", "vit", "agi", "int", "wil", "lck"]
const ATTR_NAMES := {"str": "Strength", "vit": "Vitality", "agi": "Agility", "int": "Intellect",
	"wil": "Will", "lck": "Luck"}
const ATTR_BASE := 5
const CLASS_MAIN_BONUS := 2         # added to each of the class's two main attributes
const FREE_POINT := 1               # Lowlanders: +1 to any one attribute, chosen at creation

# bonus   = attribute changes          free = gets the FREE_POINT
# classes = the race's own classes (CLASSES below); no class belongs to two races
# mods    = the race's trait and drawback as numbers the rules read:
#   mind_loss: x Mind lost   eat: rations per road (1 = normal)   poison_resist: chance to shrug off poison
#   dark_slow: turn-speed loss in darkness   stamina_regen: x Stamina recovered   bond_rate: x bond growth
const RACES := {
	"lowlander": {"name": "Lowlander", "bonus": {}, "free": true, "mods": {"bond_rate": 1.5},
		"trait": "Forms bonds faster", "drawback": "No standout edge",
		"classes": ["oathsworn", "arbalister", "alchemist", "dawnpriest"]},
	"sylvan": {"name": "Sylvan", "bonus": {"int": 2, "wil": 1, "vit": -2}, "mods": {"mind_loss": 0.75},
		"trait": "Takes less stress", "drawback": "Low health",
		"classes": ["archer", "arcanist", "druid"]},
	"mountain_dweller": {"name": "Mountain Dweller", "bonus": {"vit": 2, "wil": 1, "agi": -1, "int": -1},
		"mods": {"dark_sight": true}, "trait": "Sees better in low light", "drawback": "Slow; no Mana",
		"classes": ["shieldbearer", "forgepriest", "runesmith"]},
	"tideborn": {"name": "Tideborn", "bonus": {"str": 2, "vit": 1, "wil": -2}, "mods": {"poison_resist": 0.5, "dark_slow": 2},
		"trait": "Resists poison and infection; tough hide", "drawback": "Slowed by cold and dark; loses calm quickly",
		"classes": ["tidespear", "tidecaller", "stalker"]},
	"beastfolk": {"name": "Beastfolk", "bonus": {"agi": 2, "str": 1, "int": -2}, "mods": {"stamina_regen": 1.25, "eat": 1.5},
		"trait": "Recovers Stamina faster", "drawback": "Hungry and thirsty faster",
		"classes": ["monk", "ninja", "slinger", "talisman"]},
}
const RACE_ORDER := ["lowlander", "sylvan", "mountain_dweller", "tideborn", "beastfolk"]

##################################### Classes (GDD 2.4) #######################################

# You pick a race, then one of its own classes; the class decides everything below.
# main    = the two main attributes (+CLASS_MAIN_BONUS each)
# magic   = the pool its skills spend: "" (Stamina only), "mana", "faith" or "qi"
# row     = where they stand by default; either_row = at home in both
# hp      = extra maximum health on top of the Vitality formula (tune)
# dmg     = weapon damage (tune); armour = the weight they start in, also the heaviest they can wear
# shield  = can Defend better; two_hand = an arm injury stops the weapon; reach = strikes from the back row
# height  = sprite height in px without empty space (places labels and markers)
# text, power, weapon, good, weak = the class card the player reads
# role: what the class is for. One word = the best there is at it; two = good at the first, decent at the second.
const CLASSES := {
	# --- Lowlanders
	"oathsworn": {"role": "Damage / Tank", "name": "Oathsworn", "race": "lowlander", "lineage": "", "main": ["str", "vit"],
		"magic": "", "row": "front", "either_row": false, "hp": 12, "dmg": 10, "armour": "heavy", "shield": true, "height": {"m": 58, "f": 58},
		"text": "A sworn soldier in chainmail. Stands in front, takes the blows meant for others and holds the line when a hub is attacked.",
		"power": "Stamina; Aura as a Legend", "weapon": "Arming sword and round shield",
		"good": "Protecting allies; Hold-the-line waves", "weak": "Short reach; no answer to flying or distant enemies"},
	"arbalister": {"role": "Damage", "name": "Arbalister", "race": "lowlander", "lineage": "", "main": ["agi", "str"],
		"magic": "", "row": "back", "either_row": false, "hp": 6, "dmg": 11, "armour": "medium", "two_hand": true, "reach": true, "height": {"m": 57, "f": 56},
		"text": "A patient shot whose bolts punch through plate. Picks off officers and caravan drivers from the back row.",
		"power": "Stamina; Aura as a Legend", "weapon": "Crossbow, with a bolt case on the leg",
		"good": "Armoured enemies; single big shots", "weak": "Slow to reload"},
	"alchemist": {"role": "Damage / Support", "name": "Alchemist", "race": "lowlander", "lineage": "", "main": ["int", "agi"],
		"magic": "", "row": "back", "either_row": false, "hp": 5, "dmg": 6, "armour": "light", "reach": true, "height": {"m": 61, "f": 57},
		"text": "Fights with chemistry, not magic: acid, fire and smoke, plus a weak healing draught. Also blasts open walls and doors.",
		"power": "Stamina; Aura as a Legend. Flasks are limited each run", "weapon": "Thrown flasks, carried in a backpack",
		"good": "Groups of enemies; easing wounds in the field", "weak": "Weak once the flasks run out"},
	"dawnpriest": {"role": "Healer", "name": "Dawnpriest", "race": "lowlander", "lineage": "", "main": ["wil", "int"],
		"magic": "faith", "row": "back", "either_row": false, "hp": 9, "dmg": 4, "armour": "light", "reach": true, "height": {"m": 59, "f": 56},
		"text": "A priest of the Dawn of Purity. Her light heals, wards and burns corruption. The strongest healer of all.",
		"power": "Faith (the Dawn of Purity)", "weapon": "Staff topped with the rising sun",
		"good": "Healing, wards, easing stress; the monsters of the deep", "weak": "Fragile; needs protecting"},
	# --- Sylvans
	"archer": {"role": "Damage", "name": "Archer", "race": "sylvan", "lineage": "", "main": ["agi", "str"],
		"magic": "", "row": "back", "either_row": false, "hp": 4, "dmg": 9, "armour": "medium", "two_hand": true, "reach": true, "height": {"m": 59, "f": 58},
		"text": "A hooded hunter of the old forests with the longest reach of anyone. Scouts further ahead, so more of the road is known.",
		"power": "Stamina; Aura as a Legend", "weapon": "Longbow, with a quiver on the back",
		"good": "Range and scouting; many arrows a fight", "weak": "Weak when enemies get close"},
	"arcanist": {"role": "Control", "name": "Arcanist", "race": "sylvan", "lineage": "", "main": ["int", "wil"],
		"magic": "mana", "row": "back", "either_row": false, "hp": 7, "dmg": 6, "armour": "light", "reach": true, "height": {"m": 60, "f": 59},
		"text": "A cloaked scholar who weaves Mana into threads from an open book. The threads bind one enemy, snare a group or cut like wire.",
		"power": "Mana (Songweave)", "weapon": "Spellbook",
		"good": "Controlling the battlefield; breaking shrines", "weak": "Very low health"},
	"druid": {"role": "Support / Tank", "name": "Druid", "race": "sylvan", "lineage": "", "main": ["wil", "vit"],
		"magic": "faith", "row": "front", "either_row": true, "hp": 8, "dmg": 3, "armour": "medium", "reach": true, "height": {"m": 61, "f": 59},
		"text": "One with nature, always armoured in living bark. Recovers a little health every turn. Spring heals, summer strengthens, winter shields.",
		"power": "Faith (the Root Beneath All)", "weapon": "Crook staff of fallen wood",
		"good": "Healing while standing close to the fight", "weak": "Fire burns bark; heals less than a Dawnpriest"},
	# --- Mountain Dwellers
	"shieldbearer": {"role": "Tank", "name": "Shieldbearer", "race": "mountain_dweller", "lineage": "", "main": ["vit", "str"],
		"magic": "", "row": "front", "either_row": false, "hp": 30, "dmg": 6, "armour": "heavy", "shield": true, "height": {"m": 51, "f": 53},
		"text": "The wall. Hides the back row behind a huge tower shield and is almost impossible to move.",
		"power": "Stamina; Aura as a Legend", "weapon": "Square tower shield",
		"good": "Taking hits for others; blocking breaches", "weak": "Slow, and does little damage"},
	"forgepriest": {"role": "Support", "name": "Forge Priest", "race": "mountain_dweller", "lineage": "", "main": ["wil", "vit"],
		"magic": "faith", "row": "back", "either_row": false, "hp": 9, "dmg": 4, "armour": "light", "reach": true, "height": {"m": 55, "f": 55},
		"text": "A soot-robed priest of the Hammer. Holy forge-fire seals wounds and blesses weapons; stoneskin lets allies take blows like the mountain.",
		"power": "Faith (the Hammer of the Mountain)", "weapon": "Hammer-topped staff",
		"good": "Healing; making others tougher", "weak": "Slow; weak alone"},
	"runesmith": {"role": "Damage / Control", "name": "Runesmith", "race": "mountain_dweller", "lineage": "", "main": ["str", "wil"],
		"magic": "faith", "row": "front", "either_row": false, "hp": 6, "dmg": 8, "armour": "heavy", "two_hand": true, "height": {"m": 48, "f": 50},
		"text": "A working smith gone to war with a great hammer. Strikes runes that wake metal, raise stone and break chains.",
		"power": "Stamina, and Faith for Runecraft", "weapon": "Great two-handed warhammer",
		"good": "Heavy damage; smashing armour and forges", "weak": "Slow, and tires quickly"},
	# --- Tideborn
	"tidespear": {"role": "Tank / Control", "name": "Tidespear", "race": "tideborn", "lineage": "Turtle", "main": ["str", "vit"],
		"magic": "", "row": "front", "either_row": false, "hp": 8, "dmg": 4, "armour": "heavy", "two_hand": true, "reach": true, "height": {"m": 62, "f": 63},
		"text": "A patient turtle in horn plates. The long spear reaches past the front row, and the shell shrugs off what comes back.",
		"power": "Stamina; Aura as a Legend", "weapon": "Long spear",
		"good": "Holding ground while hitting the row behind", "weak": "Slow; suffers in cold and dark"},
	"tidecaller": {"role": "Damage / Control", "name": "Tidecaller", "race": "tideborn", "lineage": "Frog", "main": ["int", "wil"],
		"magic": "mana", "row": "back", "either_row": false, "hp": 4, "dmg": 5, "armour": "light", "two_hand": true, "reach": true, "height": {"m": 62, "f": 62},
		"text": "Calls storm, rain and drowning water by the dances of the Dusk Tide. Strongest at night and near water.",
		"power": "Mana (Tidedance)", "weapon": "Paddle staff, with two storm scrolls at the belt",
		"good": "Hitting whole rows; washing out fires", "weak": "Loses calm quickly; fragile"},
	"stalker": {"role": "Damage / Control", "name": "Stalker", "race": "tideborn", "lineage": "Gecko", "main": ["agi", "lck"],
		"magic": "", "row": "front", "either_row": true, "hp": 11, "dmg": 10, "armour": "light", "height": {"m": 51, "f": 51},
		"text": "A hooded gecko who climbs where nobody looks. Dips a blade in frog poison and lets time do the killing.",
		"power": "Stamina; Aura as a Legend", "weapon": "Wavy kris and a gourd of frog poison",
		"good": "Poison that builds with every hit; locks and traps", "weak": "Poison does nothing to the monsters of the deep"},
	# --- Beastfolk
	"monk": {"role": "Tank / Damage", "name": "Monk", "race": "beastfolk", "lineage": "Ox", "main": ["str", "vit"],
		"magic": "", "row": "front", "either_row": false, "hp": 16, "dmg": 3, "armour": "medium", "height": {"m": 72, "f": 71},
		"text": "The biggest recruit there is, and needs no weapon. Iron-body training lets an ox take a blow and answer it.",
		"power": "Stamina; Qi as a Legend", "weapon": "Bare fists",
		"good": "Counters; cannot be knocked back; resists stress", "weak": "A large target for archers; always hungry"},
	"ninja": {"role": "Damage / Control", "name": "Ninja", "race": "beastfolk", "lineage": "Rabbit", "main": ["agi", "lck"],
		"magic": "", "row": "front", "either_row": true, "hp": 11, "dmg": 9, "armour": "light", "height": {"m": 60, "f": 60},
		"text": "A masked rabbit with two knives. Slips past the front row, strikes once, very hard, and is gone.",
		"power": "Stamina; Qi as a Legend", "weapon": "Twin short knives",
		"good": "Assassinations, dodging, scouting, locks and traps", "weak": "Dies fast if caught"},
	"slinger": {"role": "Damage / Control", "name": "Slinger", "race": "beastfolk", "lineage": "Goat", "main": ["agi", "str"],
		"magic": "", "row": "back", "either_row": false, "hp": 5, "dmg": 7, "armour": "light", "reach": true, "height": {"m": 75, "f": 75},
		"text": "A mountain goat herder in a straw hat. A stone to the head makes an enemy lose its turn, and stones never run out.",
		"power": "Stamina; Qi as a Legend", "weapon": "Sling and a pouch of stones",
		"good": "Stunning; steady on rough ground", "weak": "Stones bounce off heavy armour"},
	"talisman": {"role": "Control / Support", "name": "Talisman", "race": "beastfolk", "lineage": "Deer", "main": ["wil", "agi"],
		"magic": "qi", "row": "back", "either_row": false, "hp": 4, "dmg": 4, "armour": "light", "reach": true, "height": {"m": 60, "f": 59},
		"text": "Brushes Qi into paper charms that seal, bind and strike. At their best against things that should not exist.",
		"power": "Qi (Brushwork), from the start", "weapon": "Ink brush and paper charms",
		"good": "Sealing unnatural enemies in the Abyss", "weak": "Fragile"},
}

# Armour weights (GDD A.2): never seen on the sprite. soak = damage taken off each hit (tune).
const ARMOUR := {
	"light": {"name": "Light", "soak": 1},
	"medium": {"name": "Medium", "soak": 2},
	"heavy": {"name": "Heavy", "soak": 3},
}

############################### Derived Numbers (GDD 4.2) ####################################

# Maximums from attributes (tune). a = attribute value.
#   health   HP_BASE + Vitality x HP_PER_VIT + class hp
#   stamina  STAMINA_BASE + (Vitality + Agility) x STAMINA_PER
#   mana     Intellect x MANA_PER        (classes that use Mana)
#   faith    Will x FAITH_PER            (classes that use Faith)
#   qi       (Vitality + Will) x QI_PER  (classes that use Qi)
#   mind     MIND_BASE + Will x MIND_PER
const HP_BASE := 20
const HP_PER_VIT := 4
const STAMINA_BASE := 20
const STAMINA_PER := 2
const MANA_PER := 5
const FAITH_PER := 5
const QI_PER := 3
const MIND_BASE := 40
const MIND_PER := 4
# Battle numbers (used by the battle in Phase 2): accuracy %, evasion %, crit %.
const ACCURACY_BASE := 70
const ACCURACY_PER_AGI := 2
const EVASION_PER_AGI := 1.0
const EVASION_PER_LCK := 0.5
const CRIT_PER_LCK := 1.0
const CARRY_BASE := 4               # inventory slots (a body takes CORPSE_SLOTS)
const CARRY_PER_STR := 0.5
const CORPSE_SLOTS := 4

# Adventurer tiers (GDD 3.6).
const TIERS := ["nameless", "blooded", "renowned", "legend"]
const TIER_NAMES := {"nameless": "Nameless", "blooded": "Blooded", "renowned": "Renowned", "legend": "Legend"}

################################### Survival (GDD Part 5) ####################################

# --- Needs (5.1): tracked for the whole party. Each need counts points; crossing a threshold
#     moves it a stage (0 normal, 1, 2). Health only drains at stage 2; needs never kill.
const NEEDS := {
	"hunger":    {"stages": ["Nourished", "Hungry", "Starving"], "at": [2, 4]},
	"thirst":    {"stages": ["Quenched", "Thirsty", "Dehydrated"], "at": [2, 4]},
	"tiredness": {"stages": ["Rested", "Tired", "Exhausted"], "at": [4, 7]},
}
const NEED_ORDER := ["hunger", "thirst", "tiredness"]
# What raises them (tune). A ration feeds and waters one person for one road (7.4).
const ROAD_NEEDS := {"hunger": 1.0, "thirst": 1.0, "tiredness": 1.0}
const BATTLE_NEEDS := {"thirst": 0.5, "tiredness": 1.0}
const WALK_NEEDS := {"forest": {"hunger": 0.4, "thirst": 0.4, "tiredness": 0.2}, "trek": {"hunger": 1.0, "thirst": 1.0, "tiredness": 0.7}, "labyrinth": {"hunger": 0.09, "thirst": 0.09, "tiredness": 0.06}}   # per screen walked for the first time
const MEAL_EASES := 2.0             # a ration for everyone, eaten on purpose (scripts/ui/pack.gd)
const DRINK_EASES := 2.0            # one waterskin, passed round
const RATION_EASES := {"hunger": 1.0, "thirst": 0.5}   # per road, when everyone eats (the rest of the thirst needs water)
const STAGE2_HP_DRAIN := 0.05       # fraction of max health lost per road at stage 2 (never below 1)
# What each stage does in battle (multipliers; 1 = no change). Read by the battle.
const NEED_EFFECTS := {
	"hunger":    [{}, {"phys_dmg": 0.85, "max_stamina": 0.85}, {"phys_dmg": 0.75, "max_stamina": 0.7, "stamina_regen": 0.25, "carry": 0.75}],
	"thirst":    [{}, {"stamina_regen": 0.6, "mana_regen": 0.6, "spell_cost": 1.25}, {"accuracy": 0.85, "evasion": 0.85, "max_mana": 0.8}],
	"tiredness": [{}, {"speed": 0.85, "accuracy": 0.92}, {"speed": 0.75, "accuracy": 0.85, "lose_turn": 0.15, "stress": 1.5}],
}

# --- Injuries (5.2): one per body location. "untreated" until field treatment "offsets" it;
#     only a cathedral (or an ancestor shrine) mends it. Multipliers, read by the battle.
const INJURY_LOCS := ["head", "body", "arm", "leg", "meridian"]
const INJURY_NAMES := {"head": "Head", "body": "Body", "arm": "Arm", "leg": "Leg", "meridian": "Meridian"}
const INJURY_EFFECTS := {
	"head":     {"untreated": {"max_mana": 0.7, "mana_regen": 0.5, "accuracy": 0.9, "spell_fail": 0.2, "stress": 1.3},
				 "offset":    {"max_mana": 0.85, "accuracy": 0.95}},
	"body":     {"untreated": {"max_hp": 0.75, "stamina_regen": 0.5},
				 "offset":    {"max_hp": 0.9}},
	"arm":      {"untreated": {"phys_dmg": 0.7, "no_two_hand": true, "no_shield": true},
				 "offset":    {"phys_dmg": 0.9}},
	"leg":      {"untreated": {"speed": 0.7, "evasion": 0.6, "flee": 0.5},
				 "offset":    {"speed": 0.9}},
	"meridian": {"untreated": {"max_qi": 0.6, "qi_drain": 2},
				 "offset":    {"max_qi": 0.85}},
}
const INJURY_CHANCE := 0.25         # a heavy hit (HEAVY_HIT of max health or more) may injure
const HEAVY_HIT := 0.2

# --- Mind (5.3). Losses on events, before race modifiers (tune).
const MIND_LOSS := {"ally_down": 8, "ally_dies": 15, "hub_breached": 10, "terror": 6, "darkness": 3, "drum": 2, "road": 2}      # drum: every beat, for everyone; road: each road in demon land
const STRESS_STAGES := ["Steady", "Shaken", "Breaking"]     # by how much Mind is gone: under half, under 70%, more
const STRESS_AT := [0.5, 0.7]
const NERVE_CHANCE := 0.3           # at Breaking, each turn: panic, rage or (rarely) resolve
const MIND_GAIN := {"victory": 8, "war_victory": 0, "camp": 15, "hub_rest": 100}

# --- Death and Time Rewind (4.5).
const STATES := ["alive", "dead", "ash"]
const RITE_GOLD := 30               # calling someone back at the cathedral
const RITE_MORE := 15               # and this much more for every time before
const RITE_ODDS := [100, 80, 60, 40, 20]      # percent: the first time, the second...
const REWINDS := 3                  # the leader's temporal anchor (tune)

################################ Company and Treasury (GDD 3, 6) #############################

const PARTY_MAX := 5                # leader + up to 4 (3.1)
const STORY_SPOT := 1               # one more place in a fight, only ever for a story character; no menu shows it
const RESERVE_MAX := 20             # who can wait at the guild
const START_GOLD := 20
const START_MATERIALS := 0
const START_SUPPLIES := {"rations": 12, "water": 5, "medicine": 2, "camp_kits": 1, "torches": 4}
const SUPPLY_NAMES := {"rations": "Rations", "water": "Water", "medicine": "Medicine", "camp_kits": "Camp kits", "torches": "Torches"}
const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 3               # 3: race + class of its own (no kits or colour presets)

######################################## Prologue ############################################

# --- Character creation: race, class, man or woman, name (and the Lowlander's free point).
const SEXES := {"m": "Man", "f": "Woman"}
# Names follow each people's culture (Lore Book chapter 2). Keep to this for everyone new:
#   Lowlanders         medieval Europe; family name from a trade or a place     Bertram Ward
#   Sylvans            Ireland, Scotland, Wales                                 Niamh, Aisling
#   Mountain Dwellers  the Ethiopian highlands; then the father's name          Tekle, son of Haile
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
#     peoples waiting in the Grand City's tavern (at: tavern; not reachable yet).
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
		"lines": ["I'm Tekle, son of Haile. I carried this shield down from the mountain after our hall was lost.", "Stand behind me and nothing will reach you. Do you need a wall?"]},
	{"id": "oona", "at": "tavern", "name": "Amihan", "cls": "tidecaller", "sex": "f", "origin": "Refugee",
		"lines": ["I am Amihan. The river brought me here, but now the river has gone quiet.", "Water knows when something foul lies upstream. Let me come with you and ask it."]},
	{"id": "sela", "at": "tavern", "name": "Shizu", "cls": "ninja", "sex": "f", "origin": "Refugee",
		"lines": ["I'm Shizu. Don't ask what I left behind, and I won't ask what you're running towards.", "Out there, quiet feet are worth more than a sword. I'll come with you, if you'll have me."]},
	{"id": "mulu", "at": "labyrinth", "name": "Mulu", "cls": "runesmith", "sex": "f", "origin": "Lost expedition",
		"lines": ["You came! I washed twice, and I still smell of rat.", "I can read the locks down there, and I owe you my life. My hammer is ready when you are."]},
	{"id": "yue", "at": "guild", "name": "Shi Yue", "cls": "monk", "sex": "f", "origin": "Guild fighter",
		"lines": ["I am Shi Yue. You have earned my ear.", "I eat a lot, I sleep early, and I do not step back. Is that what you need?"]},
	{"id": "bailian", "at": "guild", "name": "Bai Lian", "cls": "talisman", "sex": "f", "origin": "Hired",
		"lines": ["I am Bai Lian. I write charms for doors, cradles and coffins. Lately it has mostly been coffins.", "My price is fair, and my ink is better than my handwriting. Shall we go?"]},
	{"id": "hiraya", "at": "guild", "name": "Hiraya", "cls": "tidespear", "sex": "f", "origin": "Hired",
		"lines": ["I'm Hiraya. I guarded river boats for thirty years, until there were no more boats.", "I'm slow, and I'm not cheap, but nobody has ever robbed a boat of mine. Do you want that or not?"]},
	{"id": "brigid", "at": "guild", "name": "Brigid", "cls": "druid", "sex": "f", "origin": "Hired",
		"lines": ["I am Brigid. The gold is not for me. Seeds cost money now, and somebody will have to plant all of this again.", "I can close a wound and stand in front of you while I do it. Will you have me?"]},
	{"id": "dawit", "at": "guild", "name": "Dawit", "cls": "forgepriest", "sex": "m", "origin": "Hired",
		"lines": ["I am Father Dawit, a priest of the Hammer. The fort needs new gates, and gates cost gold. So do I.", "Pay for the gates, and I will keep your people standing. That is a good trade."]},
]

# --- Prologue choices (GDD 7.8). Content kept from the real-time prologue; the converted
#     prologue (still scenes and a node map) will read these.
const DISCOVERY := [
	{"id": "return", "text": "Return at once and warn the village", "prep": 2, "risk": 0.0},
	{"id": "formation", "text": "Study the demon formation (know what is coming)", "prep": -1, "risk": 0.0},
	{"id": "runes", "text": "Study the portal runes (arcane clue, risky)", "prep": -1, "risk": 0.4},
	{"id": "sabotage", "text": "Sabotage their staging (smaller first wave, risky)", "prep": -1, "risk": 0.5},
]
const PREP_POINTS := 4                     # worker-hours before nightfall
const PREP := [
	{"id": "warn", "text": "Warn the villagers to pack and leave early", "cost": 1, "mat": 0},
	{"id": "gate", "text": "Reinforce the east gate", "cost": 2, "mat": 4},
	{"id": "barricade", "text": "Raise a barricade outside the gate", "cost": 2, "mat": 3},
	{"id": "militia", "text": "Organise the militia", "cost": 1, "mat": 0},
	{"id": "trail", "text": "Clear an escape trail to the west", "cost": 1, "mat": 0},
	{"id": "relic", "text": "Secure the chapel relic", "cost": 1, "mat": 0},
	{"id": "tools", "text": "Save the blacksmith's tools", "cost": 1, "mat": 0},
	{"id": "medicine", "text": "Gather medicines (+2)", "cost": 1, "mat": 0},
]

################################ Scenery (village art) ########################################
# The old village lane's layout. The scenery scripts in scripts/world still read these; they
# become the backdrops of the prologue's still area scenes.

const WORLD_LEFT := -3000.0
const WORLD_RIGHT := 2680.0
const DAY_LEN := 60.0
const NIGHT_LEN := 70.0
# Buildings: art = PNG in assets/sprites/buildings (bottom-centre on the ground), x = where it stood.
const VILLAGE_BUILDINGS := {
	"keep": {"art": "tavern", "x": -110.0}, "wall": {"art": "wall", "x": 860.0},
	"wall_w": {"art": "wall", "x": -2776.0}, "cottage": {"art": "cottage", "x": -2087.0},
	"longhouse": {"art": "longhouse", "x": -2487.0}, "barricade": {"art": "barricade", "x": 1040.0},
	"blacksmith": {"art": "blacksmith", "x": 276.0}, "archer_tower": {"art": "archer_tower", "x": 700.0},
	"mage_tower": {"art": "mage_tower", "x": -1167.0}, "barracks": {"art": "barracks", "x": -529.0},
	"church": {"art": "church", "x": -932.0}, "range": {"art": "range", "x": -1448.0},
	"guild": {"art": "guild", "x": -1783.0},
}
# Village props: [name, x] (PNG in assets/sprites/props, bottom-centre on the ground).
const PROPS := [
	["stall_b", -279.0], ["well", -705.0], ["cart", -1084.0], ["barrels", -1646.0], ["stall_c", -1921.0],
	["lamp", -1870.0], ["stall_a", -2253.0], ["wagon", -2560.0], ["crates", -20.0], ["campfire", 54.0], ["lamp", 480.0],
]
# Villagers: sprite names (ANIMS) spawned at the start; they wander inside VILLAGE_BOUNDS by day
# and shelter in the keep at night.
const VILLAGERS := ["villager_man", "villager_woman", "villager_boy", "villager_girl", "villager_man2", "villager_woman2"]
const ELDER_X := -180.0           # the village elder waits by the tavern door
const VILLAGE_BOUNDS := [-2650.0, 600.0]
# Animated props: name -> [frames, frames per second] (a horizontal strip in assets/sprites/props).
const PROP_ANIMS := {"campfire": [8, 9.0]}

#################################### Effects and the Portal ####################################

# --- Effects (assets/sprites/vfx/<name>.png, one horizontal strip each).
#     frames, pivot = the pixel that sits on the effect's position, fps.
const VFX_DIR := "res://assets/sprites/vfx/"
const VFX := {
	"fireball":   {"frames": 12, "pivot": [45, 9], "fps": 12.0},    # projectile, loops
	"fire_blast": {"frames": 12, "pivot": [23, 23], "fps": 14.0},
	"frost":      {"frames": 14, "pivot": [28, 36], "fps": 14.0},   # pivot on the ground
	"smite":      {"frames": 12, "pivot": [23, 65], "fps": 14.0},   # pivot on the ground
	"heal":       {"frames": 13, "pivot": [11, 24], "fps": 14.0},
	"bless":      {"frames": 14, "pivot": [19, 53], "fps": 14.0},   # pivot on the ground
	"slash":      {"frames": 8, "pivot": [4, 20], "fps": 16.0},
	"hit":        {"frames": 5, "pivot": [10, 10], "fps": 16.0},
	"dust":       {"frames": 7, "pivot": [24, 19], "fps": 16.0},   # earth kicked up by a heavy blow
}
# --- Hell portal deep in the woods east of the wall. hole = centre of the arch's opening (px in portal.png).
const PORTAL_X := 2520.0
# The demon camp around the portal: props (PNG in assets/sprites/props, x relative to the portal)
# and demons with something to do. act: fire (warm at the bonfire), patrol (walk between two
# points), drill (hack at the weapon rack), rest (stand about). Camp demons are scenery: they
# never join the raids and nothing targets them.
const CAMP_PROPS := [["demon_tent", -250.0], ["demon_rack", -160.0], ["demon_fire", -95.0], ["demon_totem", 110.0], ["demon_tent", 190.0]]
const CAMP_DEMONS := [
	{"kind": "thrall", "x": -115.0, "act": "fire"}, {"kind": "thrall", "x": -72.0, "act": "fire", "face": -1},
	{"kind": "warclan", "x": -140.0, "act": "drill"},
	{"kind": "thrall", "x": -300.0, "act": "patrol", "to": -200.0},
	{"kind": "thrall", "x": 140.0, "act": "patrol", "to": 230.0},
	{"kind": "warclan", "x": 165.0, "act": "rest"}, {"kind": "thrall", "x": -230.0, "act": "rest"},
]
const CAMP_GLOOM := 0.55           # how dark the forest gets right at the camp (0 = no change)
const CAMP_GLOOM_DIST := 1100.0    # it starts this far from the camp
const PORTAL := {"glow": 0.32}     # the arch's red void is painted in; it pulses as the portal wakes

##################################### Foliage and Parallax #####################################

# --- Foliage (assets/sprites/foliage). Band = trees behind the town (parallax); woods = forest
#     outside the walls; tufts = grass and ferns around every building and prop base.
const FOLIAGE_DIR := "res://assets/sprites/foliage/"
# Central/western European woodland: oak, beech and birch at the edges, conifers deeper in.
const BAND_TREES := ["oak_a", "beech_a", "pine_a", "tree_tall_a", "oak_b", "birch_a", "spruce_a", "pine_c", "oak_great", "tree_tall_b"]   # full-size trees only (small ones read as bushes)
const WOOD_TREES := ["pine_a", "pine_b", "pine_c", "spruce_a", "spruce_b", "oak_a", "oak_b", "oak_great", "beech_a", "birch_a", "birch_b", "tree_tall_a", "tree_tall_b", "tree_small_a", "tree_small_b", "tree_small_c", "tree_small_d"]
const BUSHES := ["bush_a", "bush_b", "bush_c", "bush_d"]
const TUFTS := ["tuft_a", "tuft_b", "tuft_c", "tuft_d", "tuft_e", "tuft_f"]
const UNDERGROWTH := ["bush_a", "bush_b", "bush_c", "bush_d", "rock_a", "rock_b", "stump_a", "stump_b", "fern_a", "fern_b"]
# Parallax depth (0 = moves with the world, 1 = fixed to the camera). Mountains and hills are
# in world/backdrop.gd LAYERS; the tree lines and foreground are tuned here.
const FAR_TREES_PARALLAX := 0.6
const FAR_TREES_TINT := Color(0.34, 0.38, 0.42)   # darkened and cooled: reads as a distant silhouette
const NEAR_TREES_PARALLAX := 0.3
# Foreground silhouettes (world/foreground.gd), two depths in front of the play line.
#   speed = how much faster than the world it slides; scale = whole-pixel size; shade = tint
const FG_DEPTHS := [
	{"speed": 0.28, "scale": 1.0, "shade": Color(0.07, 0.075, 0.08)},    # mid
	{"speed": 0.7, "scale": 2.0, "shade": Color(0.03, 0.033, 0.03)},     # near
]
const FG_TREE_SINK := 6.0             # max px (before scaling) a tree's foot sits below the screen edge
const FG_BUSH_SINK := 8.0             # bushes may sink deeper: only their tops show
const FG_WOODS_GAP := [[120.0, 260.0], [180.0, 380.0]]    # open stretch between clusters, per depth
const FG_VILLAGE_TRUNK_CHANCE := 0.4  # chance a village bush clump also gets a tall trunk
const FG_VILLAGE_GAP := [[200.0, 420.0], [300.0, 600.0]]
# Forest foreground silhouettes (drawn 2x, near-black, in front of the camera).
const FG_TRUNKS := ["pine_a", "birch_a", "pine_c", "birch_b", "tree_tall_b"]   # narrow trunks only, so the view stays open   # narrow trunks only, so the view stays open
const FG_BUSHES := ["bush_a", "bush_c", "fern_a"]

############################################ Ground ############################################

# Ground tiles (assets/sprites/tiles): 32 px; the earth starts this many rows down the top tile.
const GROUND_TILE := 32
const GROUND_SURFACE_ROW := 16
####################################### Character Sheets #######################################

# --- Animated character sheets in assets/sprites/characters (ANIM_CELL px cells, feet on row ANIM_FEET).
#     walk / idle / hurt / death = [row, frames, seconds per frame]; attack = [row, frame durations in ms];
#     block = row or -1. Death plays once and holds its last frame.
# Blows land on frame ATTACK_IMPACT (0-based).
const CHAR_DIR := "res://assets/sprites/characters/"
const ANIM_CELL := 80          # square cell size of every character sheet
const ANIM_FEET := 70          # pixel row the feet stand on inside a cell (entries can override with "cell" / "feet")
const CLUB_ATTACK := [110, 120, 130, 140, 80, 150, 130, 140]
const BRUTE_ATTACK := [120, 130, 130, 150, 80, 150, 150, 160]
const GRUNT_ATTACK := [90, 100, 110, 70, 120, 110, 100, 100]  # club up overhead, hack down (frame 4)
const BERSERK_ATTACK := [80, 90, 110, 70, 110, 100, 90, 90]   # axe overhead, chop (frame 4)
# Brute slam: slow heave, a long hang at the top, a very fast drop, then he stays down on it.
const BRUTE_SLAM := [140, 170, 230, 60, 260, 200, 170, 170]
# height = how tall the character is in pixels (places the health bar).
# Every demon combat sheet: rows walk (8), attack (8), idle (4), hurt (2), death (6).
# The roster (one picture per class and sex) is built by anim_def() below rather than listed here.
const ROSTER_DIR := CHAR_DIR + "roster/"
const ROSTER_CELL := 112
const ROSTER_FEET := 104


# Sheet key of a playable class: "roster_<class>_<sex>".
static func roster_key(cls: String, sex: String) -> String:
	return "roster_%s_%s" % [cls, sex]


const ANIMS := {
	# --- villagers: walk + idle only (they never fight) ---
	"villager_man": {"file": CHAR_DIR + "villagers/man.png", "cols": 8, "rows": 2, "height": 56,
		"walk": [0, 8, 0.13], "attack": [1, [200, 200, 200, 200]], "block": -1, "idle": [1, 4, 0.34]},
	"villager_woman": {"file": CHAR_DIR + "villagers/woman.png", "cols": 8, "rows": 2, "height": 55,
		"walk": [0, 8, 0.13], "attack": [1, [200, 200, 200, 200]], "block": -1, "idle": [1, 4, 0.34]},
	"villager_man2": {"file": CHAR_DIR + "villagers/man2.png", "cols": 8, "rows": 2, "height": 56,
		"walk": [0, 8, 0.13], "attack": [1, [200, 200, 200, 200]], "block": -1, "idle": [1, 4, 0.34]},
	"villager_woman2": {"file": CHAR_DIR + "villagers/woman2.png", "cols": 8, "rows": 2, "height": 55,
		"walk": [0, 8, 0.13], "attack": [1, [200, 200, 200, 200]], "block": -1, "idle": [1, 4, 0.34]},
	"villager_boy": {"file": CHAR_DIR + "villagers/boy.png", "cols": 8, "rows": 2, "height": 36,
		"walk": [0, 8, 0.1], "attack": [1, [200, 200, 200, 200]], "block": -1, "idle": [1, 4, 0.34]},
	"villager_girl": {"file": CHAR_DIR + "villagers/girl.png", "cols": 8, "rows": 2, "height": 34,
		"walk": [0, 8, 0.1], "attack": [1, [200, 200, 200, 200]], "block": -1, "idle": [1, 4, 0.34]},
	"villager_elder": {"file": CHAR_DIR + "villagers/elder.png", "cols": 8, "rows": 2, "height": 54,
		"walk": [0, 8, 0.16], "attack": [1, [200, 200, 200, 200]], "block": -1, "idle": [1, 4, 0.34]},
	"thrall":    {"file": CHAR_DIR + "demons/thrall.png", "cols": 8, "rows": 5, "height": 45, "motion": "thrall",
		"walk": [0, 8, 0.11], "attack": [1, CLUB_ATTACK], "block": -1,
		"idle": [2, 4, 0.32], "hurt": [3, 2, 0.1], "death": [4, 8, 0.09]},
	"warclan":   {"file": CHAR_DIR + "demons/warclan.png", "cols": 8, "rows": 5, "height": 54, "motion": "warclan",
		"walk": [0, 8, 0.12], "attack": [1, BRUTE_ATTACK], "block": -1,
		"idle": [2, 4, 0.32], "hurt": [3, 2, 0.1], "death": [4, 6, 0.12]},
	# War clan orcs (bull horns, lava-cracked skin): the hunched grunt, the lean berserker, the huge brute.
	"orc_grunt":   {"file": CHAR_DIR + "demons/orc_grunt.png", "cols": 8, "rows": 5, "height": 50, "motion": "orc_grunt",
		"walk": [0, 8, 0.1], "attack": [1, GRUNT_ATTACK], "block": -1,
		"idle": [2, 4, 0.3], "hurt": [3, 2, 0.1], "death": [4, 6, 0.1]},
	"orc_berserk": {"file": CHAR_DIR + "demons/orc_berserk.png", "cols": 8, "rows": 5, "height": 54, "motion": "orc_berserk",
		"walk": [0, 8, 0.09], "attack": [1, BERSERK_ATTACK], "block": -1,
		"idle": [2, 4, 0.28], "hurt": [3, 2, 0.1], "death": [4, 6, 0.1]},
	"orc_brute":   {"file": CHAR_DIR + "demons/orc_brute.png", "cols": 8, "rows": 5, "height": 58, "motion": "orc_brute",
		"walk": [0, 8, 0.15], "attack": [1, BRUTE_SLAM], "block": -1,
		"idle": [2, 4, 0.34], "hurt": [3, 2, 0.1], "death": [4, 6, 0.13]},
}


# The sheet definition for any key: a fixed entry in ANIMS, or a class from the roster.
# Roster sprites are single still pictures until they are animated, so every motion is frame 0.
static func anim_def(key: String) -> Dictionary:
	if ANIMS.has(key):
		return ANIMS[key]
	var p := key.split("_")
	return {"file": ROSTER_DIR + "%s_%s.png" % [p[1], p[2]], "cols": 1, "rows": 1, "motion": p[1],
		"cell": ROSTER_CELL, "feet": ROSTER_FEET, "height": int(CLASSES[p[1]].height[p[2]]), "still": true,
		"walk": [0, 1, 1.0], "attack": [0, [1000]], "block": -1,
		"idle": [0, 1, 1.0], "hurt": [0, 1, 1.0], "death": [0, 1, 1.0]}


static func all_anim_keys() -> Array:
	var out: Array = ANIMS.keys()
	for c in CLASSES:
		for sx in SEXES:
			out.append(roster_key(c, sx))
	return out


######################################### Combat Feel ##########################################

const DEATH_LINGER := 2.5     # seconds a body lies on the ground before fading

# --- Animation feel (drawn frames + a little body motion in code, whole pixels only).
# Block: the guard comes up through block frames 0 -> 1 -> 2 and goes back down the same way.
const BLOCK_RAISE := 0.12       # seconds to bring the guard up
const BLOCK_LOWER := 0.16       # seconds to lower it again
const BLOCK_HIT := 0.14         # seconds the guard shows the jolt frame (3) after a blocked blow
# Attack body motion: [px drawn back during the wind-up, px thrown forward at impact].
# The body settles back to its spot by the end of the swing. Negative forward = recoil (bows).
const ATTACK_IMPACT := 4        # attack frame the blow lands on (all sheets)
const ATTACK_MOTION := {"thrall": [1, 3], "warclan": [2, 4],
	"orc_grunt": [1, 3], "orc_berserk": [2, 5], "orc_brute": [3, 7]}
# What a blow feels like when it lands (attack frame ATTACK_IMPACT), per attacker:
#   stop = hit-stop seconds (the whole game freezes for a beat), shake = camera shake px,
#   dust = kick up earth at the weapon. Unlisted attackers get none.
const IMPACT := {
	"orc_brute":   {"stop": 0.1, "shake": 4.0, "dust": true},
	"warclan":     {"stop": 0.06, "shake": 2.0, "dust": true},
	"orc_berserk": {"stop": 0.045, "shake": 1.0, "dust": false},
	"orc_grunt":   {"stop": 0.03, "shake": 0.0, "dust": false},
	"player":      {"stop": 0.04, "shake": 1.0, "dust": false},
}
const SHAKE_DECAY := 14.0      # how fast camera shake dies away (per second)


######################################## Battle Look ###########################################

# Painted backdrops come in layers (far, mid, ground) and light the fighters standing in them.
# Pictures: assets/sprites/scenes/layers/<place>/. Used by scripts/battle.
const VILLAGE_WALK := 120.0          # px per second the leader walks between people
const VILLAGE_PAN := 13.5            # how far the camera follows the leader each way (ground px = 1.6 x this)
const VILLAGE_REACH := 58.0          # px from someone at which you can talk
# People who were painted taller than their race (GDD A.5) are drawn this much smaller. Heights a
# race should have, in picture pixels: Lowlander 60 standing, Sylvan 62, Mountain Dweller 50,
# frog 47, gecko 52, turtle 62, rabbit and deer 60, goat 65, ox 72. By file name.
const HOVERS := {"lamp_moth": 26.0, "lamp_moth_b": 22.0, "lamp_moth_c": 30.0, "lamp_moth_d": 26.0}   # px above the ground, for those that fly
const DRAWN_AT := {
	"war_cleaver": 0.94, "war_orc_b": 0.95, "war_ironclad": 0.95, "raid_captain_b": 0.92,
	"gnaw_rat": 0.85, "gnaw_rat_b": 0.85, "gnaw_rat_c": 0.85, "gnaw_rat_d": 0.85,
	"frog_a": 0.76, "frog_b": 0.78, "gecko": 0.85, "adv_scout_a": 0.82, "adv_scout_b": 0.82, "brunna": 0.81,
	"dwarf_a": 0.86, "dwarf_b": 0.86, "adv_tunneller_a": 0.96, "adv_tunneller_b": 0.96, "rabbit_a": 0.92, "rabbit_b": 0.91,
	"deer_a": 0.92, "deer_b": 0.91, "adv_duellist_a": 0.93, "adv_duellist_b": 0.92, "niamh_prologue": 0.95, "blacksmith": 0.94,
	"farmer": 0.95, "weaver": 0.92, "archmage": 0.94, "guildmaster": 0.94, "queen": 0.94, "saintess": 0.94, "bishop": 1.0, "man_a": 0.94,
	"man_b": 0.94, "man_c": 0.94, "woman_a": 0.94, "woman_b": 0.94, "nell": 0.94, "guard_a": 0.94,
	"guard_c": 0.94, "guard_d": 0.93, "guard_e": 0.94, "knight_captain": 0.94, "man_d": 0.99, "woman_c": 0.94, "deer_c": 0.93,
	"rabbit_c": 0.92, "dwarf_c": 0.89, "elf_c": 0.97, "frog_c": 0.79, "gecko_b": 0.91, "adv_boar_c": 1.02, "adv_mercenary_c": 0.94,
	"guard_b": 0.94, "bodyguard": 0.94, "dawn_guard_a": 0.94, "dawn_guard_b": 0.94, "dawn_captain": 0.94, "guard_f": 0.94, "adv_mercenary_a": 0.94, "adv_mercenary_b": 0.94, "adv_hunter_a": 0.94, "adv_hunter_b": 0.94,
}
const BATTLE_LAYER_DIR := "res://assets/sprites/scenes/layers/"
const BATTLE_FOE_DIR := "res://assets/sprites/characters/demons/"
const BATTLE_SPRITE_SCALE := 1.5    # fighters are shown half as big again as drawn (3 screen px at 1280x720)
# Spots on the path, screen x, front to back; the row decides how deep they stand.
static var HERO_MUTE := 0.35         # the player classes as muted as the city people (0 = as painted)
const MUTED := ["/roster/", "/village/", "niamh", "saintess"]      # who it is for; city people are painted that way
static var FOE_EARTH := 0.6          # how much of the place is in the grey of the demons (0 = as painted)
static var FOE_ASH := Color(1.07, 0.985, 0.92)      # the colour of their skin: ash grey with a little warmth (user: not brown)
static var DREAM_MUTE := 0.35        # the creatures of the Labyrinth, as muted as the heroes; the violet still shows
const OF_DREAMS := ["dreg", "gnaw", "lamp", "snuffer", "borrowed", "hollow", "weeper", "unremembered"]      # creatures of the Labyrinth: muted, never brown
const BATTLE_HERO_X := [272.0, 214.0, 156.0, 100.0, 46.0]
const BATTLE_HERO_X6 := [286.0, 240.0, 192.0, 144.0, 94.0, 42.0]      # closer together when a story character joins a full party
const BATTLE_FOE_X := [372.0, 440.0, 510.0, 584.0]
const HUGE := ["gnaw_mother", "unremembered"]          # as wide as two: whoever fights beside them stands further back
const BATTLE_FOE_X_HUGE := [430.0, 526.0, 582.0, 616.0]
const BATTLE_FRONT_Y := 334.0 + 20.0
const BATTLE_BACK_Y := 334.0         # a place's "feet": px further forward for the back and the front row
const BATTLE_BACK_HAZE := 0.07      # thin air over the back row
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
		"mist": Color8(176, 148, 132), "haze": 0.3, "dust": Color8(255, 224, 160), "front": "front_branches",
	},
	"village_left": {
		"name": "Hometown, the longhouse",
		"tint": Color8(196, 160, 134), "tint_amount": 0.3, "brightness": 0.97, "ink": Color8(38, 27, 27),
		"rim_color": Color8(255, 214, 150), "rim_amount": 0.55, "light_side": -1,
		"shade_color": Color8(34, 22, 26), "shade_amount": 0.3,
		"shadow_amount": 0.66, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(176, 148, 132), "haze": 0.3, "dust": Color8(255, 224, 160), "front": "front_branches",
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
		"mist": Color8(150, 156, 140), "haze": 0.2, "dust": Color8(236, 226, 180), "front": "front_branches",
	},
	"forest_road": {
		"name": "Forest road",
		"tint": Color8(166, 158, 138), "tint_amount": 0.34, "brightness": 0.88, "ink": Color8(26, 23, 22),
		"rim_color": Color8(240, 206, 156), "rim_amount": 0.46, "light_side": -1,
		"shade_color": Color8(22, 22, 22), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(140, 148, 138), "haze": 0.24, "dust": Color8(220, 214, 180), "front": "front_branches",
	},
	"forest_deep": {
		"name": "Deep forest",
		"tint": Color8(136, 146, 130), "tint_amount": 0.38, "brightness": 0.82, "ink": Color8(20, 22, 21),
		"rim_color": Color8(196, 214, 190), "rim_amount": 0.42, "light_side": -1,
		"shade_color": Color8(16, 20, 20), "shade_amount": 0.4,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(112, 126, 116), "haze": 0.24, "dust": Color8(190, 206, 180), "front": "front_branches",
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
	"forest_portal": {
		"name": "Portal clearing", "layers": "captains_camp",      # the same place as the last battle of the act
		"tint": Color8(156, 96, 84), "tint_amount": 0.4, "brightness": 0.86, "ink": Color8(24, 14, 16),
		"rim_color": Color8(255, 92, 54), "rim_amount": 0.6, "light_side": 0,
		"shade_color": Color8(20, 10, 14), "shade_amount": 0.3,
		"shadow_amount": 0.74, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(92, 50, 44), "haze": 0.24, "dust": Color8(190, 150, 140), "front": "front_branches",
		"ash": true, "portal": Vector2(352, 324), "gate": "bone",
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
		"mist": Color8(66, 76, 94), "haze": 0.26, "dust": Color8(240, 150, 90), "front": "front_branches",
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
		"mist": Color8(74, 82, 100), "haze": 0.24, "dust": Color8(250, 196, 120), "front": "front_branches",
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
		"mist": Color8(122, 112, 104), "haze": 0.24, "dust": Color8(230, 206, 170), "front": "",
	},
	"city_refugees": {
		"feet": Vector2(12, 6),
		"name": "Refugee quarter",
		"tint": Color8(160, 146, 130), "tint_amount": 0.32, "brightness": 0.92, "ink": Color8(28, 24, 25),
		"rim_color": Color8(244, 210, 164), "rim_amount": 0.46, "light_side": -1,
		"shade_color": Color8(24, 20, 25), "shade_amount": 0.34,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(122, 112, 104), "haze": 0.24, "dust": Color8(230, 206, 170), "front": "",
	},
	"city_smiths": {
		"feet": Vector2(14, 7),
		"name": "Smiths' street",
		"tint": Color8(160, 146, 130), "tint_amount": 0.32, "brightness": 0.92, "ink": Color8(28, 24, 25),
		"rim_color": Color8(244, 210, 164), "rim_amount": 0.46, "light_side": -1,
		"shade_color": Color8(24, 20, 25), "shade_amount": 0.34,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(122, 112, 104), "haze": 0.24, "dust": Color8(230, 206, 170), "front": "",
	},
	"city_guild": {
		"feet": Vector2(12, 6),
		"name": "Guild street",
		"tint": Color8(160, 146, 130), "tint_amount": 0.32, "brightness": 0.92, "ink": Color8(28, 24, 25),
		"rim_color": Color8(244, 210, 164), "rim_amount": 0.46, "light_side": -1,
		"shade_color": Color8(24, 20, 25), "shade_amount": 0.34,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.95,
		"mist": Color8(122, 112, 104), "haze": 0.24, "dust": Color8(230, 206, 170), "front": "",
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
		"mist": Color8(122, 112, 104), "haze": 0.24, "dust": Color8(230, 206, 170), "front": "",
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
	"laby_arch_b": {
		"name": "The Abyss: crossing",
		"tint": Color8(150, 132, 112), "tint_amount": 0.3, "brightness": 0.86, "ink": Color8(20, 18, 18),
		"rim_color": Color8(255, 186, 112), "rim_amount": 0.5, "light_side": -1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": 0.6,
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
	"laby_broken_b": {
		"name": "The Abyss: broken hall",
		"tint": Color8(140, 140, 136), "tint_amount": 0.32, "brightness": 0.84, "ink": Color8(20, 18, 18),
		"rim_color": Color8(190, 206, 208), "rim_amount": 0.45, "light_side": 1, "feet": Vector2(4, 4),
		"shade_color": Color8(14, 13, 16), "shade_amount": 0.36,
		"shadow_amount": 0.62, "shadow_length": 0.3, "shadow_lean": -0.6,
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
	"captains_camp": {
		"name": "Raid Captain's camp",
		"tint": Color8(156, 92, 78), "tint_amount": 0.4, "brightness": 0.84, "ink": Color8(22, 13, 15),
		"rim_color": Color8(255, 92, 56), "rim_amount": 0.6, "light_side": 0,
		"shade_color": Color8(16, 9, 12), "shade_amount": 0.3,
		"shadow_amount": 0.78, "shadow_length": 0.3, "shadow_lean": 0.1,
		"mist": Color8(88, 48, 42), "haze": 0.28, "dust": Color8(255, 100, 60), "front": "front_branches",
		"portal": Vector2(352, 324), "gate": "bone",
	},
}
# Every place of Act 1, in story order (Left / Right in the look test).
const BATTLE_ACT1 := ["village_peace", "forest_edge", "forest_deep", "forest_dead", "forest_portal", "village_burning", "city_gate", "city_refugees", "city_square", "city_smiths", "city_guild", "city_guildhall", "city_castle", "city_delvers", "city_camp", "city_labyrinth", "tavern", "cathedral",
	"war_council", "queens_fields", "border_camp", "long_field", "stone_bridge", "roadside_chapel", "burned_fields", "old_mine", "frontier_fort", "raider_depot", "village_ruins", "captains_camp"]
# Who stands there in the look test (Company screen, Enter).
const BATTLE_TEST_FOES := ["war_goblin", "war_orc", "thrall_slave", "nameless_knight"]
