extends RefCounted
################################################################################################
# Every tuning number and content list in the game lives in this one file.
# Change a value, press F5, feel the difference.
# Design source: Game Design Document Revision 25 (section numbers in the comments below).
# Numbers marked "tune" are first guesses the GDD leaves open.
################################################################################################

########################################## Look ###############################################

# --- Colour grade over the whole picture (dark fantasy look). 1.0 = untouched.
# Kept gentle: the art is already drab, so a heavy grade made everything grey and dim.
const GRADE_SATURATION := 0.9
const GRADE_CONTRAST := 1.03
const GRADE_BRIGHTNESS := 1.02
const GRADE_TINT := Color(0.99, 0.99, 1.0)

###################################### Races (GDD 3.2) #######################################

# Six attributes (GDD 4.2). Every character starts at ATTR_BASE in each, then adds their
# class's main attributes, their race's bonuses and (humans) one free point.
const ATTRS := ["str", "vit", "agi", "int", "wil", "lck"]
const ATTR_NAMES := {"str": "Strength", "vit": "Vitality", "agi": "Agility", "int": "Intellect",
	"wil": "Will", "lck": "Luck"}
const ATTR_BASE := 5
const CLASS_MAIN_BONUS := 2         # added to each of the class's two main attributes
const SIGNATURE_BONUS := 1          # signature classes (GDD 3.4 *): extra point on the first main attribute
const HUMAN_GIFT := 1               # humans: +1 to any one attribute, chosen at creation

# bonus   = attribute changes
# pools   = which magic the race can have: mana (arcane), faith (prayer), qi (beastfolk, replaces both)
# mods    = the race's trait and drawback as numbers the rules read:
#   mind_loss: x Mind lost   eat: rations per road (1 = normal)   poison_resist: chance to shrug off poison
#   dark_slow: turn-speed loss in darkness   ambush_guard: chance to cancel an enemy ambush first turn
#   bond_rate: x bond growth
# height  = sprite height in px at GDD scale (9.2); ready = we have class sprites for this race
const RACES := {
	"human": {"name": "Human", "bonus": {}, "pools": ["mana", "faith"], "mods": {"bond_rate": 1.5},
		"trait": "Forms bonds faster", "drawback": "No standout edge", "ready": true},
	"elf": {"name": "Elf", "bonus": {"int": 2, "wil": 1, "vit": -2}, "pools": ["mana", "faith"],
		"mods": {"mind_loss": 0.75}, "trait": "Loses Mind more slowly", "drawback": "Low health", "ready": false},
	"dwarf": {"name": "Dwarf", "bonus": {"vit": 2, "wil": 1, "agi": -1, "int": -1}, "pools": ["faith"],
		"mods": {"dark_sight": true}, "trait": "Sees better in low light", "drawback": "Slow; no Mana (Faith only)", "ready": false},
	"beastfolk": {"name": "Beastfolk", "bonus": {"agi": 2, "str": 1, "int": -2}, "pools": ["qi"],
		"mods": {"ambush_guard": 0.5, "eat": 1.5}, "trait": "Hard to ambush", "drawback": "Hungry and thirsty faster", "ready": false},
	"lizardfolk": {"name": "Lizardfolk", "bonus": {"str": 2, "vit": 1, "wil": -2}, "pools": ["mana", "faith"],
		"mods": {"poison_resist": 0.5, "dark_slow": 2}, "trait": "Resists poison and infection; tough hide",
		"drawback": "Slowed by cold and dark; low Mind", "ready": false},
}
const RACE_ORDER := ["human", "elf", "dwarf", "beastfolk", "lizardfolk"]

##################################### Classes (GDD 3.3) #######################################

# main   = the two main attributes (+CLASS_MAIN_BONUS each)
# magic  = which magic the class's skills spend ("" = Stamina only). The race decides what that
#          becomes: a dwarf mage casts with Faith, any beastfolk caster with Qi (see magic_pool()).
# row    = where they stand by default (GDD 4.1); the thief stands in front until a tank class exists
# hp     = extra maximum health on top of the Vitality formula
# names  = the race's own version of the class (GDD 3.4)
# kits   = gear sets that race can wear for this class (KITS below); only humans have sprites yet
const CLASSES := {
	"warrior": {"name": "Warrior", "main": ["str", "vit"], "magic": "", "row": "front", "hp": 12,
		"names": {"human": "Soldier", "elf": "Bladedancer", "dwarf": "Guardian", "lizardfolk": "Spearman", "beastfolk": "Brawler"},
		"kits": {"human": ["sword", "spear"]}},
	"thief": {"name": "Thief", "main": ["agi", "lck"], "magic": "", "row": "front", "hp": 4,
		"names": {"human": "Spy", "elf": "Shade", "dwarf": "Sapper", "lizardfolk": "Stalker", "beastfolk": "Assassin"},
		"kits": {"human": ["dagger"]}},
	"ranger": {"name": "Ranger", "main": ["agi", "str"], "magic": "", "row": "back", "hp": 2,
		"names": {"human": "Scout", "elf": "Archer", "dwarf": "Crossbowman", "lizardfolk": "Hunter", "beastfolk": "Slinger"},
		"kits": {"human": ["bow"]}},
	"mage": {"name": "Mage", "main": ["int", "wil"], "magic": "mana", "row": "back", "hp": 0,
		"names": {"human": "Mage", "elf": "Sorcerer", "dwarf": "Runesmith", "lizardfolk": "Tidecaller", "beastfolk": "Talisman"},
		"kits": {"human": ["staff"]}},
	"priest": {"name": "Priest", "main": ["wil", "int"], "magic": "faith", "row": "back", "hp": 4,
		"names": {"human": "Cleric", "elf": "Druid", "dwarf": "Forge Priest", "lizardfolk": "Shaman", "beastfolk": "Monk"},
		"kits": {"human": ["holy"]}},
}
const CLASS_ORDER := ["warrior", "thief", "ranger", "mage", "priest"]
# Signature classes (GDD 3.4 *): a small bonus, and common at the tavern.
const SIGNATURE := {"elf": ["ranger", "mage"], "dwarf": ["warrior", "priest"],
	"lizardfolk": ["warrior", "ranger"], "beastfolk": ["warrior", "thief"]}

# Gear sets. sheet = which character sheet they wear (assets/sprites/characters/humans/<sheet>_...).
# dmg = weapon damage, armour = damage soaked per hit, shield = can Defend better,
# two_hand = needs both arms (an arm injury stops it), reach = can strike from the back row.
const KITS := {
	"sword":  {"name": "Sword and shield", "sheet": "warrior", "dmg": 6, "armour": 3, "shield": true,
		"gear": "Iron nasal helmet, padded gambeson, arming sword, round shield"},
	"spear":  {"name": "Spear and shield", "sheet": "spearman", "dmg": 6, "armour": 3, "shield": true, "reach": true,
		"gear": "Kettle hat, padded gambeson, ash spear, small round shield"},
	"dagger": {"name": "Dagger", "sheet": "thief", "dmg": 5, "armour": 2,
		"gear": "Capuchon hood, plain tunic, dagger"},
	"bow":    {"name": "Longbow", "sheet": "ranger", "dmg": 5, "armour": 2, "two_hand": true, "reach": true,
		"gear": "Wool hood, leather jerkin, longbow, quiver"},
	"staff":  {"name": "Knotted staff", "sheet": "mage", "dmg": 3, "armour": 1, "two_hand": true, "reach": true,
		"gear": "Plain wool robe, satchel, knotted staff"},
	"holy":   {"name": "Walking staff", "sheet": "priest", "dmg": 3, "armour": 1, "reach": true,
		"gear": "Brown wool habit, wooden cross, walking staff"},
}

############################### Derived Numbers (GDD 4.2) ####################################

# Maximums from attributes (tune). a = attribute value.
#   health   HP_BASE + Vitality x HP_PER_VIT + class hp
#   stamina  STAMINA_BASE + (Vitality + Agility) x STAMINA_PER
#   mana     Intellect x MANA_PER        (only races that have Mana)
#   faith    Will x FAITH_PER            (only races that have Faith)
#   qi       (Intellect + Will) x QI_PER (beastfolk)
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
	"hunger":    {"stages": ["Fed", "Hungry", "Starving"], "at": [2, 4]},
	"thirst":    {"stages": ["Watered", "Thirsty", "Dehydrated"], "at": [2, 4]},
	"tiredness": {"stages": ["Rested", "Tired", "Exhausted"], "at": [4, 7]},
}
const NEED_ORDER := ["hunger", "thirst", "tiredness"]
# What raises them (tune). A ration feeds and waters one person for one road (7.4).
const ROAD_NEEDS := {"hunger": 1.0, "thirst": 1.0, "tiredness": 1.0}
const BATTLE_NEEDS := {"thirst": 0.5, "tiredness": 1.0}
const RATION_EASES := {"hunger": 1.0, "thirst": 1.0}   # per road, when everyone eats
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
const MIND_LOSS := {"ally_down": 8, "ally_dies": 15, "hub_breached": 10, "terror": 6, "darkness": 3}
const MIND_GAIN := {"victory": 8, "camp": 15, "hub_rest": 100}

# --- Death and Time Rewind (4.5).
const STATES := ["alive", "dead", "ash"]
const REWINDS := 3                  # the leader's temporal anchor (tune)

################################ Company and Treasury (GDD 3, 6) #############################

const PARTY_MAX := 6                # leader + up to 5 (3.1)
const RESERVE_MAX := 2              # tavern reserve
const START_GOLD := 20
const START_MATERIALS := 0
const START_SUPPLIES := {"rations": 12, "medicine": 2, "camp_kits": 1, "torches": 4}
const SUPPLY_NAMES := {"rations": "Rations", "medicine": "Medicine", "camp_kits": "Camp kits", "torches": "Torches"}
const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 2

######################################## Prologue ############################################

# --- Character creation: humans only until the other races have class sprites (RACES.ready).
#     A look = sex + appearance preset; the kit decides the gear.
const SEXES := {"m": "Man", "f": "Woman"}
const PRESETS := {"light": "White", "dark": "Black", "asian": "East Asian"}
const PRESET_ORDER := ["light", "dark", "asian"]
const DEFAULT_NAMES := {"m": "Aldric", "f": "Wren"}
const NAME_MAX := 14
# Swatch shown in the menu for each preset (the sheets themselves are recoloured offline).
const PRESET_SWATCH := {"light": Color("f0bca8"), "dark": Color("784e36"), "asian": Color("e2ba80")}

# --- Founding companions (GDD 3.5): chosen villagers, not childhood friends.
#     id, name, class, kit, sex, preset, origin, what they say when asked.
const COMPANIONS_MAX := 3           # how many you can ask along in the prologue (tune)
const CANDIDATES := [
	{"id": "bertram", "name": "Bertram", "cls": "warrior", "kit": "sword", "sex": "m", "preset": "light", "origin": "Village guard",
		"lines": ["Bertram, gate watch. Twelve winters on that wall and nothing worse than wolves.", "If you're going looking for trouble, I'd rather be beside you than hear about it after."]},
	{"id": "maren", "name": "Maren", "cls": "warrior", "kit": "spear", "sex": "f", "preset": "dark", "origin": "Farmer's daughter",
		"lines": ["Maren. My father taught me the spear before he taught me to read.", "Keep them at the end of this and they never reach you. Want me along?"]},
	{"id": "jun", "name": "Jun", "cls": "ranger", "kit": "bow", "sex": "m", "preset": "asian", "origin": "Hunter",
		"lines": ["Jun. I hunt the eastern woods - or did. Nothing's left there to hunt.", "The deer fled three days ago. Whatever scared them, I want to see it first."]},
	{"id": "isolde", "name": "Isolde", "cls": "mage", "kit": "staff", "sex": "f", "preset": "light", "origin": "Mage apprentice",
		"lines": ["Isolde, the tower-keeper's apprentice. He's away and I'm alone with his books.", "I can light a fire at forty paces. Mostly on purpose. Shall I come?"]},
	{"id": "anselm", "name": "Brother Anselm", "cls": "priest", "kit": "holy", "sex": "m", "preset": "dark", "origin": "Chapel acolyte",
		"lines": ["Peace on you. I am Anselm; I keep the chapel and bind the wounds.", "If there is darkness in the woods, you will want someone to pray - and to stitch."]},
	{"id": "sela", "name": "Sela", "cls": "thief", "kit": "dagger", "sex": "f", "preset": "asian", "origin": "Local scout",
		"lines": ["Sela. Don't ask what I do for coin and I won't ask what you do.", "Quiet feet are worth more than a sword out there. I'll come, if you'll have me."]},
	{"id": "tomas", "name": "Tomas", "cls": "warrior", "kit": "sword", "sex": "m", "preset": "asian", "origin": "Blacksmith apprentice",
		"lines": ["Tomas, smith's apprentice. Good with a hammer, fair with a sword.", "And if a gate needs mending I know which end of the nail goes in. Need a hand?"]},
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
# Impact frames (0-based): sword 4, spear 4, club 4, brute 4. The player's hit (hit_at 0.45) lands on frame 4.
const CHAR_DIR := "res://assets/sprites/characters/"
const ANIM_CELL := 80          # square cell size of every character sheet
const ANIM_FEET := 70          # pixel row the feet stand on inside a cell (entries can override with "cell" / "feet")
const SWORD_ATTACK := [80, 90, 100, 100, 90, 120, 130, 140]
const SPEAR_ATTACK := [100, 110, 110, 80, 140, 120, 110, 130]
const CLUB_ATTACK := [110, 120, 130, 140, 80, 150, 130, 140]
const BRUTE_ATTACK := [120, 130, 130, 150, 80, 150, 150, 160]
const BOW_ATTACK := [90, 110, 110, 120, 70, 90, 100, 110]     # nock, draw, full draw, release (frame 4), lower
const CAST_ATTACK := [90, 100, 110, 130, 130, 110, 100, 100]  # mage staff thrust / priestess staff sweep
const PRAY_ATTACK := [90, 100, 130, 140, 140, 120, 100, 90]   # priest raises both hands
const DAGGER_ATTACK := [70, 80, 60, 60, 90, 100, 110, 120]    # rogue lunge and cross-cut
const GRUNT_ATTACK := [90, 100, 110, 70, 120, 110, 100, 100]  # club up overhead, hack down (frame 4)
const BERSERK_ATTACK := [80, 90, 110, 70, 110, 100, 90, 90]   # axe overhead, chop (frame 4)
# Brute slam: slow heave, a long hang at the top, a very fast drop, then he stays down on it.
const BRUTE_SLAM := [140, 170, 230, 60, 260, 200, 170, 170]
# height = how tall the character is in pixels (places the health bar).
# Every combat sheet: rows walk (8), attack (8), idle (4), hurt (2), death (6); human sheets add block (4).
# Human sheets (one per class x sex x appearance preset, all from the same base bodies so they
# match) are built by anim_def() below rather than listed here.
const HUMAN_DIR := CHAR_DIR + "humans/"
const HUMAN_ATTACK := {"warrior": SWORD_ATTACK, "spearman": SPEAR_ATTACK, "ranger": BOW_ATTACK,
	"mage": CAST_ATTACK, "priest": PRAY_ATTACK, "thief": DAGGER_ATTACK}
# The human sheets that exist (one per kit's "sheet"; see KITS).
const SHEET_CLASSES := ["warrior", "spearman", "ranger", "mage", "priest", "thief"]


# Townsfolk sheets (h_...) wear their kit's helmets and hoods; hero sheets (hero_...) are
# bareheaded with one fixed haircut per sex, so your character keeps the same head in every class.
static func human_key(sheet: String, sex: String, preset: String, hero := false) -> String:
	return "%s_%s_%s_%s" % ["hero" if hero else "h", sheet, sex, preset]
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


# The sheet definition for any key: a fixed entry in ANIMS, or a human sheet
# "h_<class>_<sex>_<preset>" (8 x 6 cells: walk, attack, idle, hurt, death, block).
static func anim_def(key: String) -> Dictionary:
	if ANIMS.has(key):
		return ANIMS[key]
	var p := key.split("_")
	var dir: String = HUMAN_DIR + ("hero/" if p[0] == "hero" else "")
	return {"file": dir + "%s_%s_%s.png" % [p[1], p[2], p[3]], "cols": 8, "rows": 6, "motion": p[1],
		"height": 50 if p[2] == "m" else 48,
		"walk": [0, 8, 0.1], "attack": [1, HUMAN_ATTACK[p[1]]], "block": 5,
		"idle": [2, 4, 0.32], "hurt": [3, 2, 0.1], "death": [4, 6, 0.11]}


static func all_anim_keys() -> Array:
	var out: Array = ANIMS.keys()
	for c in SHEET_CLASSES:
		for sx in SEXES:
			for pr in PRESET_ORDER:
				out.append(human_key(c, sx, pr))
				out.append(human_key(c, sx, pr, true))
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
const ATTACK_MOTION := {"warrior": [1, 3], "spearman": [1, 4], "thief": [1, 3], "ranger": [0, -1],
	"mage": [1, 2], "priest": [0, 1], "thrall": [1, 3], "warclan": [2, 4],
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
