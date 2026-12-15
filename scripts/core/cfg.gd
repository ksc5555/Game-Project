extends RefCounted
################################################################################################
# Every tuning number in the prototype lives in this one file.
# Change a value, press F5, feel the difference.
################################################################################################

######################################## World and Look ########################################

# --- World (pixels; x grows to the right, ground is y = 0) ---
const WORLD_LEFT := -3000.0       # the west wall closes the village; room beyond it to explore
const WORLD_RIGHT := 2680.0
const SPAWN_X := 2520.0         # demons come out of the hell portal (PORTAL_X)

# --- Building for free (testing): holding E builds and recruits without coins.
const FREE_BUILD := false     # every building already stands at the start; only recruiting costs coins

# --- Colour grade over the whole picture (dark fantasy look). 1.0 = untouched.
# Kept gentle: the art is already drab, so a heavy grade made everything grey and dim.
const GRADE_SATURATION := 0.9
const GRADE_CONTRAST := 1.03
const GRADE_BRIGHTNESS := 1.02
const GRADE_TINT := Color(0.99, 0.99, 1.0)

# --- Time of day (the prologue drives the clock: morning in the village, dusk while
#     preparing, night for the invasion). Lengths used by the sky colours.
const DAY_LEN := 60.0
const NIGHT_LEN := 70.0
const SUN_BURN := 7.0           # damage per second to demons caught by daylight

###################################### Economy and Squad #######################################

# --- Treasury and logistics (no coin drops: gold equips people, it does not create them) ---
const START_GOLD := 12
const START_MATERIALS := 10     # Reclamation Materials: barricades, gate work, repairs
const START_MEDICINE := 1
const START_RATIONS := 3
const REPAIR_HP_PER_MATERIAL := 40.0

# --- Squad readiness ---
const MORALE_START := 70.0
const MORALE_ALLY_DIES := 8.0
const MORALE_WALL_FALLS := 20.0
const MORALE_VILLAGER_DIES := 4.0 # each villager the demons cut down
const MORALE_RALLY := 30.0
const RALLY_CD := 25.0
const MORALE_PANIC := 15.0      # below this the garrison falls back on its own
const FATIGUE_COMBAT := 1.1     # per second while demons are near the squad
const SHIELD_WALL_BLOCK := 0.6  # damage taken off while in shield wall
const SHIELD_WALL_SLOW := 1.4   # attack cooldown multiplier in shield wall
const SPEAR_HOLD_REACH := 12.0  # extra reach for spears holding still
const INJURY_CHANCE := 0.25     # named characters: a heavy hit may cause an injury
const INJURIES := {
	"head": "Head wound: skills recover slower",
	"body": "Body wound: less maximum health",
	"arm": "Arm wound: weaker attacks",
	"leg": "Leg wound: slower movement",
}

########################################### The Hero ###########################################

# --- The leader (you). Base numbers; the class chosen at character creation overrides them.
const PLAYER := {
	"hp": 70.0, "walk": 58.0, "sprint": 98.0,
	"dmg": 7.0, "atk_cd": 0.55, "hit_at": 0.45, "atk_range": 28.0, "knock": 5.0, "max_hits": 2,
	"regen": 1.0, "respawn": 6.0,
}

# --- Character creation: humans only for now. A look = sex + appearance preset; the class
#     decides the basic gear, so every preset wears exactly that class's kit.
#     kind: melee (hits what is in front), arrow (shoots the nearest demon ahead),
#     fireball (exploding bolt), smite (holy strike; heals a wounded ally when nothing is near).
# --- The hero's stamina and mana (HUD bars: health red, mana blue, stamina green).
# Every swing or shot costs stamina; mages and priests pay for their spells with mana instead.
# Sprinting drains stamina; a blocked blow costs stamina, and an empty bar breaks the guard.
# Both refill once you stop spending for a moment.
const STAMINA := {"max": 100.0, "regen": 30.0, "delay": 0.7, "sprint": 18.0, "block_hit": 14.0,
	"guard_break": 0.8}           # seconds the guard stays down after it breaks
const ATTACK_STAMINA := {"warrior": 16.0, "spearman": 18.0, "thief": 11.0, "ranger": 13.0}
const MANA := {"max": 100.0, "regen": 10.0, "delay": 1.0}
const ATTACK_MANA := {"mage": 22.0, "priest": 16.0}
const CLASSES := {
	"warrior":  {"name": "Warrior", "role": "soldier", "gear": "Iron nasal helmet, padded gambeson, arming sword, round shield",
		"kind": "melee", "hp": 70.0, "dmg": 7.0, "atk_cd": 0.55, "atk_range": 28.0, "knock": 5.0, "max_hits": 2},
	"spearman": {"name": "Spearman", "role": "spear", "gear": "Kettle hat, padded gambeson, ash spear, small round shield",
		"kind": "melee", "hp": 66.0, "dmg": 7.0, "atk_cd": 0.7, "atk_range": 42.0, "knock": 9.0, "max_hits": 3},
	"ranger":   {"name": "Ranger", "role": "archer", "gear": "Wool hood, leather jerkin, longbow, quiver",
		"kind": "arrow", "hp": 54.0, "dmg": 6.0, "atk_cd": 0.8, "atk_range": 170.0},
	"mage":     {"name": "Mage", "role": "mage", "gear": "Plain wool robe, satchel, knotted staff",
		"kind": "fireball", "hp": 48.0, "dmg": 8.0, "atk_cd": 1.15, "atk_range": 170.0, "radius": 24.0},
	"priest":   {"name": "Priest", "role": "priest", "gear": "Brown wool habit, wooden cross, walking staff",
		"kind": "smite", "hp": 58.0, "dmg": 6.0, "atk_cd": 0.9, "atk_range": 120.0, "heal": 6.0},
	"thief":    {"name": "Thief", "role": "thief", "gear": "Capuchon hood, plain tunic, dagger",
		"kind": "melee", "hp": 56.0, "dmg": 5.0, "atk_cd": 0.38, "atk_range": 24.0, "knock": 3.0, "max_hits": 1,
		"walk": 64.0, "sprint": 108.0},
}
const CLASS_ORDER := ["warrior", "spearman", "ranger", "mage", "priest", "thief"]
const SEXES := {"m": "Man", "f": "Woman"}
const PRESETS := {"light": "White", "dark": "Black", "asian": "East Asian"}
const PRESET_ORDER := ["light", "dark", "asian"]
const DEFAULT_NAMES := {"m": "Aldric", "f": "Wren"}
const NAME_MAX := 14
# Swatch shown in the menu for each preset (the sheets themselves are recoloured offline).
const PRESET_SWATCH := {"light": Color("f0bca8"), "dark": Color("784e36"), "asian": Color("e2ba80")}
# Which class sheet each garrison role wears.
const ROLE_CLASS := {"soldier": "warrior", "spear": "spearman", "archer": "ranger", "mage": "mage", "priest": "priest", "thief": "thief"}


# Townsfolk sheets (h_...) wear their class's helmets and hoods; hero sheets (hero_...) are
# bareheaded with one fixed haircut per sex, so your character keeps the same head in every class.
static func human_key(cls: String, sex: String, preset: String, hero := false) -> String:
	return "%s_%s_%s_%s" % ["hero" if hero else "h", cls, sex, preset]


############################### Companions, Garrison and Skills ################################

# --- Founding companions. They idle in the village; talk to them (E) to ask them along.
#     id, name, class, sex, preset, where they wait (x), what they say.
const PARTY_SIZE := 3
const CANDIDATES := [
	{"id": "bertram", "name": "Bertram", "cls": "warrior", "sex": "m", "preset": "light", "x": -470.0,
		"lines": ["Bertram, gate watch. Twelve winters on that wall and nothing worse than wolves.", "If you're going looking for trouble, I'd rather be beside you than hear about it after."]},
	{"id": "maren", "name": "Maren", "cls": "spearman", "sex": "f", "preset": "dark", "x": -610.0,
		"lines": ["Maren. My father taught me the spear before he taught me to read.", "Keep them at the end of this and they never reach you. Want me along?"]},
	{"id": "jun", "name": "Jun", "cls": "ranger", "sex": "m", "preset": "asian", "x": -1360.0,
		"lines": ["Jun. I hunt the eastern woods - or did. Nothing's left there to hunt.", "The deer fled three days ago. Whatever scared them, I want to see it first."]},
	{"id": "isolde", "name": "Isolde", "cls": "mage", "sex": "f", "preset": "light", "x": -1215.0,
		"lines": ["Isolde, the tower-keeper's apprentice. He's away and I'm alone with his books.", "I can light a fire at forty paces. Mostly on purpose. Shall I come?"]},
	{"id": "anselm", "name": "Brother Anselm", "cls": "priest", "sex": "m", "preset": "dark", "x": -880.0,
		"lines": ["Peace on you. I am Anselm; I keep the chapel and bind the wounds.", "If there is darkness in the woods, you will want someone to pray - and to stitch."]},
	{"id": "sela", "name": "Sela", "cls": "thief", "sex": "f", "preset": "asian", "x": -1730.0,
		"lines": ["Sela. Don't ask what I do for coin and I won't ask what you do.", "Quiet feet are worth more than a sword out there. I'll come, if you'll have me."]},
	{"id": "tomas", "name": "Tomas", "cls": "warrior", "sex": "m", "preset": "asian", "x": 330.0,
		"lines": ["Tomas, smith's apprentice. Good with a hammer, fair with a sword.", "And if a gate needs mending I know which end of the nail goes in. Need a hand?"]},
]
# Each volunteer waits by their building; talking during the preparation hires them
# (gold for the kit). They are the village's manpower: once hired, they are gone.
const VOLUNTEERS := [
	{"role": "soldier", "x": -600.0}, {"role": "soldier", "x": -540.0}, {"role": "spear", "x": -420.0},
	{"role": "archer", "x": -1480.0}, {"role": "archer", "x": -1400.0},
	{"role": "priest", "x": -975.0}, {"role": "mage", "x": -1130.0}, {"role": "thief", "x": -1810.0},
]
# What volunteers say before and during the preparation, per role.
const VOLUNTEER_LINES := {
	"soldier": ["Quiet morning. If it ever comes to it, I can hold a shield.", "Demons at the gate? Then arm me. Pay for the kit and I'll hold the line."],
	"spear": ["Fields first, then drill. That's the order of things.", "Give me a spear and a place in the line. I won't step back."],
	"archer": ["Mind the butts - I'm still sighting this bow.", "From the wall I can drop them before they reach the gate. Hire me?"],
	"priest": ["The chapel bell needs a new rope. Again.", "Someone must tend the wounded tonight. Let me."],
	"mage": ["Don't touch the jars. Any of the jars.", "Fire is what they fear. I can give them plenty."],
	"thief": ["Looking for something? I might know where it is.", "Coin up front and I'll be wherever they least expect."],
}
const PARTY_HP_MULT := 1.2

# --- Garrison troops: recruiting needs gold (equipment) AND a free villager (manpower). ---
const UNITS := {
	"soldier": {"hp": 40.0, "speed": 44.0, "cost": 2, "cap": 6},
	"spear":   {"hp": 36.0, "speed": 44.0, "cost": 2, "cap": 4},
	"archer":  {"hp": 22.0, "speed": 46.0, "cost": 2, "cap": 4},
	"priest":  {"hp": 22.0, "speed": 40.0, "cost": 3, "cap": 2},
	"mage":    {"hp": 20.0, "speed": 40.0, "cost": 3, "cap": 2},
	"thief":   {"hp": 24.0, "speed": 54.0, "cost": 2, "cap": 2},
}
# Roles that carry a shield (they can form a shield wall).
const SHIELD_ROLES := ["soldier", "spear"]

# --- Skills. Garrison units only use the first one. Party members pick
#     at random from whatever is off cooldown and has a valid target. ---
const SKILLS := {
	"soldier": [
		{"name": "Strike", "kind": "melee", "cd": 1.0, "dmg": 6.0, "rng": 30.0},
		{"name": "Shield Bash", "kind": "bash", "cd": 6.0, "dmg": 4.0, "rng": 26.0, "knock": 26.0, "stun": 1.2},
		{"name": "Cleave", "kind": "cleave", "cd": 7.0, "dmg": 6.0, "rng": 30.0},
	],
	"spear": [
		{"name": "Thrust", "kind": "melee", "cd": 1.1, "dmg": 6.0, "rng": 40.0},
		{"name": "Brace", "kind": "bash", "cd": 7.0, "dmg": 5.0, "rng": 40.0, "knock": 30.0, "stun": 1.0},
	],
	"thief": [
		{"name": "Stab", "kind": "melee", "cd": 0.7, "dmg": 4.0, "rng": 24.0},
		{"name": "Hamstring", "kind": "bash", "cd": 6.0, "dmg": 6.0, "rng": 24.0, "knock": 6.0, "stun": 1.6},
	],
	"archer": [
		{"name": "Shot", "kind": "arrow", "cd": 1.5, "dmg": 6.0, "rng": 150.0},
		{"name": "Volley", "kind": "volley", "cd": 7.0, "dmg": 5.0, "rng": 150.0, "count": 3},
		{"name": "Piercing Shot", "kind": "pierce", "cd": 9.0, "dmg": 8.0, "rng": 130.0},
	],
	"priest": [
		{"name": "Heal", "kind": "heal", "cd": 2.6, "amt": 9.0, "rng": 110.0},
		{"name": "Blessing", "kind": "bless", "cd": 10.0, "amt": 6.0, "radius": 70.0},
		{"name": "Smite", "kind": "smite", "cd": 4.5, "dmg": 7.0, "rng": 120.0},
	],
	"mage": [
		{"name": "Fireball", "kind": "fireball", "cd": 3.4, "dmg": 9.0, "rng": 170.0, "radius": 24.0},
		{"name": "Frost", "kind": "frost", "cd": 9.0, "dmg": 3.0, "rng": 150.0, "radius": 36.0, "dur": 3.0},
	],
}
const TOWER_RANGE_BONUS := 35.0

#################################### Demons and the Nights #####################################

# --- Demons ---
const DEMONS := {
	"thrall":  {"sprite": "anim:thrall",  "hp": 20.0, "speed": 34.0, "dmg": 5.0, "atk_cd": 0.9, "reach": 14.0, "struct_mult": 0.7, "coins": 0, "coin_chance": 0.0},
	"warclan": {"sprite": "anim:warclan", "hp": 110.0, "speed": 21.0, "dmg": 14.0, "atk_cd": 1.4, "reach": 16.0, "struct_mult": 2.5, "coins": 0, "coin_chance": 0.0},
	# red demon orcs
	"grunt":     {"sprite": "anim:orc_grunt", "hp": 26.0, "speed": 40.0, "dmg": 6.0, "atk_cd": 0.9, "reach": 14.0, "struct_mult": 0.8, "coins": 0, "coin_chance": 0.0},
	"berserker": {"sprite": "anim:orc_berserk", "hp": 48.0, "speed": 36.0, "dmg": 9.0, "atk_cd": 0.8, "reach": 15.0, "struct_mult": 1.2, "coins": 0, "coin_chance": 0.0},
	"brute":     {"sprite": "anim:orc_brute", "hp": 170.0, "speed": 18.0, "dmg": 18.0, "atk_cd": 1.6, "reach": 18.0, "struct_mult": 3.5, "coins": 0, "coin_chance": 0.0},
}

# --- The prologue's finite enemy force: three opening detachments, then the full invasion.
#     The last one cannot be beaten: it is the signal to escape west.
# Orcs come in sparingly: one grunt the first night, two the second, two and a berserker the third.
const DETACHMENTS := [
	{"thrall": 8, "grunt": 1, "warclan": 0},
	{"thrall": 9, "grunt": 2, "warclan": 1},
	{"thrall": 10, "grunt": 2, "berserker": 1, "warclan": 2},
]
# The escape: the whole horde with its brutes. Far more than any garrison can hold.
const FINAL_ASSAULT := {"thrall": 48, "grunt": 16, "berserker": 9, "warclan": 9, "brute": 3}
const FINAL_ASSAULT_SPREAD := 30.0         # seconds over which the full horde pours out
# After that the portal keeps feeding packs until you escape: holding the village is impossible.
const COLLAPSE_REINFORCE := {"thrall": 5, "grunt": 2, "berserker": 1, "warclan": 1}
const COLLAPSE_REINFORCE_EVERY := 7.0      # seconds between packs
const MAX_LIVE_DEMONS := 90                # no new packs while this many are on the field or queued
const PATROL := {"thrall": 3}              # met in the forest on the way to the portal

########################################### Prologue ###########################################

# --- Prologue choices ---
const PREP_POINTS := 4                     # worker-hours before nightfall
const PREP_TIME := 50.0                    # seconds of dusk to prepare (N starts the night early)
const DISCOVERY := [
	{"id": "return", "text": "Return at once and warn the village", "prep": 2, "risk": 0.0},
	{"id": "formation", "text": "Study the demon formation (know what is coming)", "prep": -1, "risk": 0.0},
	{"id": "runes", "text": "Study the portal runes (arcane clue, risky)", "prep": -1, "risk": 0.4},
	{"id": "sabotage", "text": "Sabotage their staging (smaller first wave, risky)", "prep": -1, "risk": 0.5},
]
const PREP := [
	{"id": "warn", "text": "Warn the villagers to pack and leave early", "cost": 1, "mat": 0},
	{"id": "gate", "text": "Reinforce the east gate", "cost": 2, "mat": 4},
	{"id": "barricade", "text": "Raise a barricade outside the gate", "cost": 2, "mat": 3},
	{"id": "militia", "text": "Organise the militia (+3 volunteers, +2 guards)", "cost": 1, "mat": 0},
	{"id": "trail", "text": "Clear an escape trail to the west", "cost": 1, "mat": 0},
	{"id": "relic", "text": "Secure the chapel relic", "cost": 1, "mat": 0},
	{"id": "tools", "text": "Save the blacksmith's tools", "cost": 1, "mat": 0},
	{"id": "medicine", "text": "Gather medicines (+2)", "cost": 1, "mat": 0},
]
const RECOVERY := [
	{"id": "treat", "text": "Treat the wounded (uses medicine if any)"},
	{"id": "repair", "text": "Repair the gate (2 materials)"},
	{"id": "rest", "text": "Rest and eat (uses 1 ration)"},
]
const COMPANY_SAVE := "user://company.json"

##################################### Buildings and Props ######################################

# --- Buildings. "art" = PNG in assets/sprites/buildings (bottom-centre sits on the ground).
#     Buildings without art are drawn as placeholder boxes.
#     levels = one entry per level: coin cost, hit points, height (placeholders only), build seconds.
#     post = where a unit stands on top: [x offset from centre, height above ground].
#     recruit = the unit this building sells for coins once it is built (cost and cap in UNITS).
const BUILD_REPAIR_RATE := 14.0
# A building looks battered below the first fraction of its hit points and ruined below the second.
const DAMAGE_STAGES := [0.66, 0.33]
const BUILDINGS := {
	"keep": {"name": "Tavern (Keep)", "x": -110.0, "art": "tavern", "blocks": true, "start_built": true,
		"levels": [{"cost": 0, "hp": 500.0, "h": 0.0, "time": 0.0}]},
	# The gate: a stone gate tower like the archer tower, its lower half a wooden gate;
	# walk = height of its archer platform.
	"wall": {"name": "East Gate", "x": 860.0, "art": "wall", "start_built": true, "blocks": true, "walk": 171.0,
		"levels": [
			{"cost": 3, "hp": 140.0, "h": 0.0, "time": 4.0},
			{"cost": 6, "hp": 320.0, "h": 0.0, "time": 6.0},
			{"cost": 10, "hp": 600.0, "h": 0.0, "time": 8.0}]},
	"wall_w": {"name": "West Gate", "x": -2776.0, "art": "wall", "start_built": true,
		"levels": [{"cost": 0, "hp": 600.0, "h": 184.0, "time": 0.0}]},
	# Village homes (thatched, timber-framed): lived in, not recruiting buildings.
	"cottage": {"name": "Cottage", "x": -2087.0, "art": "cottage", "start_built": true,
		"levels": [{"cost": 0, "hp": 200.0, "h": 0.0, "time": 0.0}]},
	"longhouse": {"name": "Longhouse", "x": -2487.0, "art": "longhouse", "start_built": true,
		"levels": [{"cost": 0, "hp": 240.0, "h": 0.0, "time": 0.0}]},
	"barricade": {"name": "Barricade", "x": 1040.0, "art": "barricade", "locked": true, "blocks": true,
		"levels": [{"cost": 0, "hp": 160.0, "h": 0.0, "time": 9.0}]},
	"blacksmith": {"name": "Blacksmith", "x": 276.0, "art": "blacksmith", "start_built": true,
		"levels": [{"cost": 0, "hp": 250.0, "h": 0.0, "time": 0.0}]},
	"archer_tower": {"name": "Archer Tower", "x": 700.0, "art": "archer_tower", "start_built": true, "blocks": true, "slots": 1, "post": [0.0, 171.0],
		"levels": [{"cost": 4, "hp": 160.0, "h": 0.0, "time": 6.0}]},
	"mage_tower": {"name": "Mage Tower", "x": -1167.0, "art": "mage_tower", "start_built": true, "blocks": true, "slots": 0,
		"levels": [{"cost": 6, "hp": 160.0, "h": 0.0, "time": 8.0}]},
	"barracks": {"name": "Barracks", "x": -529.0, "art": "barracks", "start_built": true,
		"levels": [{"cost": 3, "hp": 200.0, "h": 0.0, "time": 5.0}]},
	"church": {"name": "Church", "x": -932.0, "art": "church", "start_built": true,
		"levels": [{"cost": 4, "hp": 200.0, "h": 0.0, "time": 6.0}]},
	"range": {"name": "Archery Range", "x": -1448.0, "art": "range", "start_built": true,
		"levels": [{"cost": 3, "hp": 200.0, "h": 0.0, "time": 5.0}]},
	"guild": {"name": "Thieves' Guild", "x": -1783.0, "art": "guild", "start_built": true,
		"levels": [{"cost": 6, "hp": 200.0, "h": 0.0, "time": 6.0}]},
}
# Village props: [name, x] (PNG in assets/sprites/props, bottom-centre on the ground).
const PROPS := [
	["stall_b", -279.0], ["well", -705.0], ["cart", -1084.0], ["barrels", -1646.0], ["stall_c", -1921.0],
	["lamp", -1870.0], ["stall_a", -2253.0], ["wagon", -2560.0], ["crates", -20.0], ["campfire", 54.0], ["lamp", 480.0],
]
# Villagers: sprite names (ANIMS) spawned at the start; they wander inside VILLAGE_BOUNDS by day
# and shelter in the keep at night.
const VILLAGERS := ["villager_man", "villager_woman", "villager_boy", "villager_girl", "villager_man2", "villager_woman2"]
const VILLAGER_HP := 16.0         # villagers can be cut down when caught outside the tavern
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
# Demons rush through the woods (x RUSH_MULT) until they are within RUSH_DIST of the east wall.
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
const RUSH_MULT := 2.6
const RUSH_DIST := 350.0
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
	for c in CLASS_ORDER:
		for sx in SEXES:
			for pr in PRESET_ORDER:
				out.append(human_key(c, sx, pr))
				out.append(human_key(c, sx, pr, true))
	return out


######################################### Combat Feel ##########################################

const DEATH_LINGER := 2.5     # seconds a body lies on the ground before fading
const BLOCK_REDUCTION := 0.75   # damage blocked while holding the block key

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
