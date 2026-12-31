# What every attack, skill and status looks like: which painted pieces, where, and when.
# Drawn by effects2.py, effects3.py and effects4.py (Race Sprites/_tier1_tools); played by effects.gd.

######################################### Pieces #############################################

# piece: [frames, the point of it that stands on the spot, frames a second]
const PIECES := {
	"burst_blood": [9, Vector2(46, 40), 18.0],
	"slash_steel": [9, Vector2(52, 48), 22.0], "slash_demon": [9, Vector2(52, 48), 22.0], "slash_violet": [9, Vector2(52, 48), 22.0],

	"burst_dust": [9, Vector2(46, 40), 18.0],
	"burst_demon": [9, Vector2(46, 40), 18.0], "burst_violet": [9, Vector2(46, 40), 18.0], "burst_gold": [9, Vector2(46, 40), 18.0],
	"burst_forge": [9, Vector2(46, 40), 18.0], "burst_water": [9, Vector2(46, 40), 18.0], "burst_leaf": [9, Vector2(46, 40), 18.0],
	"burst_acid": [9, Vector2(46, 40), 18.0], "burst_steel": [9, Vector2(46, 40), 18.0], "claws_demon": [9, Vector2(44, 42), 20.0],
	"rise_gold_front": [20, Vector2(42, 92), 16.0], "rise_gold_back": [20, Vector2(42, 92), 16.0],
	"rise_forge_front": [20, Vector2(42, 92), 16.0], "rise_forge_back": [20, Vector2(42, 92), 16.0],
	 "rise_demon_front": [20, Vector2(42, 92), 16.0], "rise_demon_back": [20, Vector2(42, 92), 16.0],
	"host": [26, Vector2(82, 100), 15.0], "drawn_in": [18, Vector2(70, 70), 17.0], "brood_eyes": [28, Vector2(118, 100), 15.0],      # skill_fx6.py: the bosses
	"tremor": [20, Vector2(70, 76), 20.0],
	"rise_acid_front": [20, Vector2(42, 92), 16.0], "rise_acid_back": [20, Vector2(42, 92), 16.0],
	"rise_leaf_front": [20, Vector2(42, 92), 16.0], "rise_leaf_back": [20, Vector2(42, 92), 16.0], "rise_petal_front": [20, Vector2(42, 92), 16.0],
	"rise_petal_back": [20, Vector2(42, 92), 16.0], "rise_blossom_front": [20, Vector2(42, 92), 16.0],
	"rise_blossom_back": [20, Vector2(42, 92), 16.0], "burst_blossom": [9, Vector2(46, 40), 18.0], "shell_gold_front": [20, Vector2(46, 89), 16.0], "shell_gold_back": [20, Vector2(46, 89), 16.0],
	"shell_stone_front": [20, Vector2(46, 89), 16.0], "shell_stone_back": [20, Vector2(46, 89), 16.0], "shell_leaf_front": [20, Vector2(46, 89), 16.0],
	"shell_leaf_back": [20, Vector2(46, 89), 16.0], "shell_water_front": [20, Vector2(46, 89), 16.0], "shell_water_back": [20, Vector2(46, 89), 16.0],
	"shell_steel_front": [20, Vector2(46, 89), 16.0], "shell_steel_back": [20, Vector2(46, 89), 16.0], "ring_dust": [12, Vector2(88, 22), 18.0],
	"ring_demon": [12, Vector2(88, 22), 18.0], "ring_gold": [12, Vector2(88, 22), 18.0], "ring_water": [12, Vector2(88, 22), 18.0],
	"ring_violet": [12, Vector2(88, 22), 18.0], "cloud_ink": [16, Vector2(54, 76), 15.0], "cloud_dust": [16, Vector2(54, 76), 15.0],
	"cloud_acid": [16, Vector2(54, 76), 15.0],
	 "comet_leaf": [6, Vector2(22, 11), 12.0], "comet_forge": [6, Vector2(22, 11), 12.0],
	"waterball": [6, Vector2(26, 11), 12.0], "rain": [22, Vector2(116, 156), 18.0],
	"arrowfall": [20, Vector2(68, 136), 18.0], "arrow": [1, Vector2(14, 2), 8.0], "bolt": [1, Vector2(9, 1), 8.0],
	"pebble": [4, Vector2(6, 6), 14.0], "boulder": [4, Vector2(10, 10), 12.0], "daze": [12, Vector2(26, 10), 12.0],
	"flask_acid": [4, Vector2(6, 6), 14.0], "flask_mend": [4, Vector2(6, 6), 14.0], "stones": [16, Vector2(62, 65), 14.0],
	"stones_front": [16, Vector2(62, 65), 14.0],
	"split_honey": [11, Vector2(62, 56), 20.0], "cloud_honey": [16, Vector2(54, 74), 13.0],
	"draught_front": [20, Vector2(46, 91), 14.0], "draught_back": [20, Vector2(46, 91), 14.0],      # draught_effects.py
	"roots": [18, Vector2(56, 69), 14.0], "roots_front": [18, Vector2(56, 69), 14.0],      # druid_effects.py
	"greenbloom_front": [22, Vector2(50, 91), 14.0], "greenbloom_back": [22, Vector2(50, 91), 14.0],
	"frost": [18, Vector2(56, 51), 14.0], "frost_front": [18, Vector2(56, 51), 14.0],      # winter_effects.py
	"winterbloom_front": [22, Vector2(50, 91), 14.0], "winterbloom_back": [22, Vector2(50, 91), 14.0],
	"snowshell_front": [20, Vector2(46, 89), 16.0], "snowshell_back": [20, Vector2(46, 89), 16.0],
	"slash_frost": [9, Vector2(52, 48), 22.0], "burst_frost": [9, Vector2(46, 40), 18.0],
	# blows with weight and spells that split (effects5.py)
	"smash_steel": [8, Vector2(80, 68), 28.0],
	"smash_demon": [8, Vector2(80, 68), 28.0],

	"smash_forge": [8, Vector2(80, 68), 28.0],
	"crack_dust": [10, Vector2(62, 52), 20.0],
	"crack_demon": [10, Vector2(62, 52), 20.0],


	"crack_forge": [10, Vector2(62, 52), 20.0],
	"split_forge": [11, Vector2(62, 56), 19.0],

	"split_gold": [11, Vector2(62, 56), 19.0],
	"split_water": [11, Vector2(62, 56), 19.0],


	"split_acid": [11, Vector2(62, 56), 19.0],
	"stab_steel": [9, Vector2(80, 30), 20.0],



	"palm_gold": [10, Vector2(36, 38), 20.0], "beads_front": [20, Vector2(46, 91), 16.0], "beads_back": [20, Vector2(46, 91), 16.0],      # bead_fx.py
	"bead_gold": [2, Vector2(4, 4), 10.0],                                               # bead_poses.py
	"rune_a": [4, Vector2(6, 7), 8.0], "rune_b": [4, Vector2(6, 7), 8.0], "rune_c": [4, Vector2(6, 7), 8.0], "rune_d": [4, Vector2(6, 7), 8.0], "rune_e": [4, Vector2(6, 7), 8.0], "rune_f": [4, Vector2(6, 7), 8.0],
	"shot_stone": [4, Vector2(27, 7), 18.0], "shot_rock": [6, Vector2(44, 13), 14.0],      # skill_fx.py
	"chips": [11, Vector2(42, 41), 18.0], "shatter": [15, Vector2(78, 71), 17.0], "crater": [16, Vector2(62, 18), 12.0],
	"ofuda": [6, Vector2(14, 15), 12.0], "sealfire": [19, Vector2(48, 58), 17.0], "bind_front": [20, Vector2(46, 51), 17.0], "bind_back": [20, Vector2(46, 51), 17.0],
	"hush_moon": [22, Vector2(30, 104), 14.0], "ripple_moon": [16, Vector2(76, 24), 14.0],
	"guard_shield": [18, Vector2(-1, 66), 13.0], "clang": [10, Vector2(30, 26), 20.0],      # skill_fx2.py
	"iron_m": [20, Vector2(56, 105), 13.0], "iron_f": [20, Vector2(56, 105), 13.0], "steam": [20, Vector2(-20, 58), 14.0], "hoof_dust": [15, Vector2(50, 32), 16.0], "horn_hit": [11, Vector2(34, 34), 16.0],
	"through": [9, Vector2(72, 20), 24.0], "poison_cut": [20, Vector2(28, 22), 16.0],
	"sunbeam": [24, Vector2(32, 118), 13.0], "calm_glow": [24, Vector2(28, 28), 14.0],
	"leafcloak_front": [24, Vector2(36, 88), 15.0], "leafcloak_back": [24, Vector2(36, 88), 15.0], "threadcut": [16, Vector2(40, 32), 18.0], "oilfire": [20, Vector2(42, 82), 15.0], "scutes": [22, Vector2(2, 74), 14.0], "bubbles": [24, Vector2(30, 88), 14.0],
	"pin_dirt": [22, Vector2(24, 27), 15.0], "venom_drops": [24, Vector2(32, 24), 17.0], "twocuts": [11, Vector2(39, 32), 22.0],      # skill_fx3.py

	"cleave_long": [16, Vector2(112, 78), 22.0], "twin_cut": [10, Vector2(60, 50), 18.0], "black_cut": [14, Vector2(100, 72), 24.0], "aura_cut": [4, Vector2(44, 43), 16.0], "aura_nick": [8, Vector2(25, 25), 20.0],       # skill_fx7.py
	"moth_dust": [22, Vector2(66, 44), 20.0], "under_front": [30, Vector2(68, 104), 18.0], "under_back": [30, Vector2(68, 100), 18.0],      # skill_fx8.py: its own flesh and arms
	"wisp": [8, Vector2(10, 8), 12.0],
	"faces": [34, Vector2(132, 118), 17.0], "crack_dark": [10, Vector2(62, 52), 20.0],
	"jagged": [10, Vector2(36, 38), 22.0], "scrabble": [13, Vector2(36, 38), 22.0], "paw": [10, Vector2(32, 28), 22.0], "talons": [13, Vector2(56, 54), 20.0], "fist_air": [10, Vector2(30, 32), 24.0], "fist_iron": [12, Vector2(50, 52), 22.0], "jabs": [9, Vector2(40, 24), 22.0], "grip": [9, Vector2(26, 25), 20.0], "empty_palm": [14, Vector2(34, 34), 18.0], "names": [36, Vector2(32, 96), 17.0],      # skill_fx9.py: a blow for everybody
	"tide_bolt": [4, Vector2(50, 13), 16.0], "tide_hit": [9, Vector2(22, 26), 18.0],      # skill_fx10.py
	"sunrise_gold": [32, Vector2(160, 188), 13.0], "sunwall_gold": [24, Vector2(30, 108), 14.0], "motes_gold": [20, Vector2(32, 84), 14.0], "gather_gold": [10, Vector2(36, 32), 20.0], "burn_gold": [18, Vector2(95, 25), 14.0], "smite_gold": [15, Vector2(40, 160), 15.0], "lightcrack_gold": [8, Vector2(24, 24), 15.0],      # skill_fx11.py: light of her staff, the sun itself only for Hail the Dawn
	"dawnray": [18, Vector2(52, 104), 18.0], "shot_leaf": [6, Vector2(31, 12), 14.0], "leafhit": [20, Vector2(36, 32), 19.0],      # skill_fx5.py
	"shot_blood": [6, Vector2(28, 10), 12.0], "shot_ink": [6, Vector2(28, 10), 12.0], "splat_blood": [16, Vector2(36, 36), 20.0], "splat_violet": [16, Vector2(36, 36), 20.0], "shout": [18, Vector2(6, 32), 20.0], "shout_steel": [18, Vector2(6, 32), 20.0],
	"splash": [16, Vector2(36, 36), 20.0], "ripples": [20, Vector2(42, 11), 15.0],
	"whirl_front": [26, Vector2(44, 56), 17.0], "whirl_back": [26, Vector2(44, 56), 17.0],
	"shield_glint": [18, Vector2(19, 66), 17.0], "arrow_wind": [6, Vector2(52, 6), 20.0], "pierce": [18, Vector2(32, 28), 18.0], "thorns_front": [24, Vector2(32, 34), 18.0], "thorns_back": [24, Vector2(32, 34), 18.0],
	"leaffall": [28, Vector2(75, 108), 15.0], "snare_front": [22, Vector2(42, 34), 15.0], "snare_back": [22, Vector2(42, 34), 15.0],
	"rune_ring": [14, Vector2(60, 18), 13.0], "rune_fly": [9, Vector2(60, 56), 16.0],      # rune_fx.py
	"lamp_front": [20, Vector2(46, 91), 14.0], "lamp_back": [20, Vector2(46, 91), 14.0], "flask_oil": [4, Vector2(6, 6), 14.0],      # lamplighter.py
	"slash_steel_up": [9, Vector2(52, 48), 22.0],
	"drops_blood": [9, Vector2(24, 24), 18.0], "drops_demon": [9, Vector2(24, 24), 18.0], "drops_violet": [9, Vector2(24, 24), 18.0],
}

# the light each colour throws on people and ground
const LIGHT := {"steel": Color(0.8, 0.78, 0.7), "demon": Color(0.62, 0.26, 0.22), "violet": Color(0.62, 0.45, 0.85), "gold": Color(1.0, 0.8, 0.45),
	"water": Color(0.5, 0.74, 0.8), "leaf": Color(0.62, 0.72, 0.38), "forge": Color(1.0, 0.58, 0.28), "dust": Color(0.66, 0.58, 0.5),
	"stone": Color(0.6, 0.56, 0.52), "acid": Color(0.6, 0.72, 0.3), "ink": Color(0.4, 0.38, 0.42), "petal": Color(0.95, 0.68, 0.6),
	"blossom": Color(0.95, 0.66, 0.7), "honey": Color(0.9, 0.72, 0.42), "moon": Color(0.62, 0.74, 0.76),
	"frost": Color(0.72, 0.78, 0.78)}


######################################### Looks ##############################################
# col   = the colour of its light                     move = strike (walk up), leap, blink (vanish, appear behind them), cast (stay), still
# fly   = [piece, height of the arc, seconds]         own  = pieces on the one who does it, at the start
# body  = stab (draws back, darts in) or smash (rears up, slams down)
# swing = pieces on everyone it is meant for          hit  = pieces on those it really reaches
# area  = pieces once, in the middle of them          lag  = seconds from the swing to the blow
# pull  = dragged towards the one who strikes, in pixels; far = how much further away they stop
# dim   = how dark the backdrop goes (1 = not at all) shake, rest = seconds before stepping back
# A piece is [name, place, delay]. Places: chest, head, mouth, hand, feet (in front), behind, ground. "blood" takes the colour of who bleeds.

const HIT := ["blood", "chest", 0.0]
const ATTACKS := {
	"oathsworn": {"col": "steel", "move": "strike", "swing": [["slash_steel", "chest", 0.0]], "hit": [HIT]},
	"rosamund": {"col": "steel", "move": "strike", "body": "stab", "swing": [["stab_steel", "chest", 0.0]], "hit": [HIT]},
	"wystan": {"col": "steel", "move": "strike", "swing": [["slash_steel", "chest", 0.0]], "hit": [HIT]},
	"godwin": {"col": "steel", "move": "strike", "swing": [["slash_steel", "chest", 0.0]], "hit": [HIT]},
	"arbalister": {"col": "steel", "move": "cast", "fly": ["bolt", 0.0, 0.16], "hit": [HIT]},
	"alchemist": {"col": "acid", "move": "cast", "fly": ["flask_acid", 40.0, 0.4], "hit": [["split_acid", "chest", 0.0]]},
	"dawnpriest": {"col": "gold", "move": "cast", "swing": [["dawnray", "chest", 0.0]], "hit": [], "lag": 0.16, "dim": 0.85, "rest": 0.6},
	"archer": {"col": "steel", "move": "cast", "fly": ["arrow_wind", 8.0, 0.22], "hit": [HIT, ["pierce", "chest", 0.0]]},
	"arcanist": {"col": "honey", "move": "cast", "fly": ["verse", 10.0, 0.32], "hit": [HIT]},
	"druid": {"col": "leaf", "move": "cast", "fly": ["shot_leaf", 12.0, 0.34], "hit": [["leafhit", "chest", 0.0]]},
	"shieldbearer": {"col": "dust", "move": "strike", "body": "stab", "hit": [["crack_dust", "chest", 0.0], ["chips", "chest", 0.03], ["cloud_dust", "feet", 0.05]]},
	"forgepriest": {"col": "forge", "move": "cast", "fly": ["comet_forge", 8.0, 0.3], "hit": [["split_forge", "chest", 0.0]]},
	"runesmith": {"col": "steel", "move": "strike", "body": "smash", "swing": [["smash_steel", "chest", 0.0]], "hit": [["crack_dust", "chest", 0.0], ["ring_dust", "ground", 0.0]], "shake": 4.0},
	"tidespear": {"col": "steel", "move": "strike", "body": "stab", "swing": [["stab_steel", "chest", 0.0]], "hit": [HIT]},
	"tidecaller": {"col": "water", "move": "cast", "fly": ["waterball", 12.0, 0.34], "hit": [["splash", "chest", 0.0]]},
	"stalker": {"col": "steel", "move": "strike", "body": "stab", "swing": [["jabs", "chest", 0.0]], "hit": [HIT]},
	"monk": {"col": "dust", "move": "strike", "body": "stab", "hit": [["fist_air", "chest", 0.0], ["burst_dust", "chest", 0.0], ["ring_dust", "ground", 0.0]], "shake": 4.0},
	"beadkeeper": {"col": "dust", "move": "strike", "body": "stab", "hit": [["crack_dust", "chest", 0.0], ["ring_dust", "ground", 0.0]], "shake": 3.0},
	"ninja": {"col": "steel", "move": "strike", "swing": [["twocuts", "chest", 0.0]], "lag": 0.12, "hit": [HIT]},
	"slinger": {"col": "dust", "move": "cast", "fly": ["shot_stone", 6.0, 0.2], "hit": [["chips", "chest", 0.0]], "shake": 2.0},
	"talisman": {"col": "forge", "move": "cast", "fly": ["ofuda", 8.0, 0.3], "swing": [["sealfire", "chest", 0.0]], "lag": 0.36, "hit": [], "rest": 0.5},
	"saintess": {"col": "gold", "move": "strike", "body": "smash", "hero": true, "hit": [["lightcrack_gold", "chest", 0.0], ["motes_gold", "feet", 0.05]], "dim": 0.75, "shake": 4.0, "rest": 0.7},
	"lamplighter": {"col": "forge", "move": "strike", "body": "smash", "swing": [["smash_forge", "chest", 0.0]], "hit": [["crack_dust", "chest", 0.0]], "shake": 3.0},
	"niamh": {"col": "frost", "move": "strike", "swing": [["slash_frost", "chest", 0.0]], "hit": [HIT, ["burst_frost", "chest", 0.03]]},
	# demons
	"imp": {"col": "demon", "move": "cast", "fly": ["shot_blood", 14.0, 0.34], "hit": [["splat_blood", "chest", 0.0]]},
	"hound": {"col": "demon", "move": "strike", "swing": [["claws_demon", "chest", 0.0]], "hit": [HIT]},
	"thrall": {"col": "demon", "move": "strike", "swing": [["scrabble", "chest", 0.0]], "lag": 0.2, "hit": [HIT]},
	"goblin": {"col": "demon", "move": "strike", "swing": [["jagged", "chest", 0.0]], "hit": [HIT]},
	"orc": {"col": "demon", "move": "strike", "body": "smash", "hit": [["crack_dark", "chest", 0.0], HIT, ["cloud_dust", "feet", 0.05]], "shake": 4.0},
	"ironclad": {"col": "demon", "move": "strike", "body": "smash", "hit": [["crack_dark", "chest", 0.0], ["burst_steel", "chest", 0.0], HIT, ["cloud_dust", "feet", 0.05]], "shake": 4.0},
	"cleaver": {"col": "demon", "move": "strike", "swing": [["slash_demon", "chest", 0.0]], "hit": [HIT]},
	"drummer": {"col": "demon", "move": "strike", "body": "smash", "hit": [["crack_dark", "chest", 0.0], ["burst_demon", "chest", 0.0]]},
	"ogre": {"col": "dust", "move": "strike", "hit": [["ring_dust", "ground", 0.0], ["cloud_dust", "feet", 0.0]], "shake": 8.0, "lag": 0.06, "rest": 0.6},
	"ironogre": {"col": "demon", "move": "strike", "body": "stab", "hit": [["fist_iron", "chest", 0.0], ["crack_dark", "chest", 0.0], ["ring_dust", "ground", 0.0], ["cloud_dust", "feet", 0.05]], "shake": 7.0, "rest": 0.6},
	"captain": {"col": "demon", "move": "strike", "swing": [["cleave_long", "chest", 0.0]], "hit": [HIT, ["ring_demon", "ground", 0.0], ["cloud_dust", "feet", 0.05]], "dim": 0.75, "rest": 0.6, "shake": 6.0},
	"vorgath": {"col": "demon", "move": "strike", "body": "smash", "hit": [["crack_dark", "chest", 0.0], HIT, ["ring_dust", "ground", 0.0], ["cloud_dust", "feet", 0.05]], "dim": 0.75, "rest": 0.6, "shake": 7.0},
	"twinblade": {"col": "demon", "move": "strike", "swing": [["twin_cut", "chest", 0.0]], "lag": 0.2, "hit": [HIT, ["ring_demon", "ground", 0.0], ["cloud_dust", "feet", 0.05]], "shake": 6.0},
	"knight": {"col": "demon", "move": "strike", "body": "great", "own": [], "swing": [["black_cut", "chest", 0.0]], "hit": [HIT, ["ring_demon", "ground", 0.0]], "dim": 0.55, "shake": 7.0, "lag": 0.16},
	"knight_aura": {"col": "demon", "move": "strike", "body": "great", "own": [], "swing": [["black_cut", "chest", 0.0]], "hit": [HIT, ["ring_demon", "ground", 0.0]], "dim": 0.55, "shake": 7.0, "lag": 0.16},
	"yue": {"col": "dust", "move": "strike", "body": "stab", "hit": [["crack_dust", "chest", 0.0], ["ring_dust", "ground", 0.0]], "shake": 4.0},
	# the Abyss
	"dreg": {"col": "violet", "move": "strike", "hit": [["splat_violet", "chest", 0.0]]},
	"swallower": {"col": "violet", "move": "strike", "body": "smash", "hit": [["splat_violet", "chest", 0.0], ["cloud_dust", "feet", 0.05]], "shake": 4.0},
	"rat": {"col": "violet", "move": "strike", "swing": [["paw", "chest", 0.0]], "hit": [HIT]},
	"snuffer": {"col": "violet", "move": "cast", "fly": ["shot_ink", 18.0, 0.4], "hit": [["cloud_ink", "feet", 0.0]]},
	"moth": {"col": "violet", "move": "cast", "swing": [["moth_dust", "chest", 0.0]], "lag": 0.4, "hit": [], "rest": 0.7},
	"face": {"col": "violet", "move": "strike", "swing": [["grip", "chest", 0.0]], "lag": 0.2, "hit": [], "rest": 0.7},
	"hollow": {"col": "violet", "move": "strike", "swing": [["empty_palm", "chest", 0.0]], "lag": 0.2, "hit": [], "dim": 0.8, "rest": 0.7},
	"weeper": {"col": "violet", "move": "cast", "hit": [["ring_violet", "ground", 0.0]], "dim": 0.7, "rest": 0.7},
	"unremembered": {"col": "violet", "move": "cast", "own": [["cloud_ink", "feet", 0.0]], "swing": [["under", "feet", 0.0]], "lag": 0.68, "rest": 1.0, "hit": [["ring_violet", "ground", 0.0]], "dim": 0.7, "shake": 6.0},
	"mother": {"col": "violet", "move": "strike", "swing": [["talons", "chest", 0.0]], "lag": 0.12, "hit": [HIT, ["cloud_dust", "feet", 0.05]], "dim": 0.75, "shake": 5.0},
}

# What monsters do besides striking.
const MOVES := {
	"rears": {"col": "demon", "move": "still", "omen": 0.6, "own": [["ring_dust", "ground", 0.1]], "dim": 0.6, "shake": 2.0, "rest": 0.9},
	"rears_violet": {"col": "violet", "move": "still", "omen": 0.6, "own": [["ring_dust", "ground", 0.1]], "dim": 0.6, "shake": 2.0, "rest": 0.9},
	"cleaver_heavy": {"col": "demon", "move": "leap", "swing": [["slash_demon", "chest", 0.0]], "hit": [HIT, ["cloud_dust", "feet", 0.05]], "dim": 0.6, "shake": 5.0, "rest": 0.5},
	"mother_heavy": {"col": "violet", "move": "leap", "swing": [["talons", "chest", 0.0]], "hit": [HIT], "area": [["ring_violet", "ground", 0.0], ["stones", "behind", 0.0], ["stones_front", "feet", 0.0], ["dust_roll", "feet", 0.0]], "dim": 0.5, "shake": 8.0, "rest": 0.7},
	"drums": {"col": "demon", "move": "still", "own": [["ring_demon", "ground", 0.0], ["ring_demon", "ground", 0.28], ["cloud_dust", "feet", 0.0]], "hit": [["tremor", "feet", 0.1]], "dim": 0.7, "shake": 3.5, "lag": 0.3, "rest": 0.8},
	"murmurs": {"col": "violet", "move": "still", "own": [["ring_violet", "ground", 0.0], ["faces", "behind", 0.0]], "area": [["names", "feet", 0.0]], "dim": 0.45, "shake": 2.0, "lag": 0.95, "rest": 1.1},
	"weeps": {"col": "violet", "move": "still", "own": [["ring_violet", "ground", 0.0]], "hit": [], "dim": 0.5, "shake": 1.0, "lag": 0.6, "rest": 0.9},
	"borrowed": {"col": "violet", "move": "strike", "own": [["cloud_ink", "feet", 0.0]], "swing": [["slash_violet", "chest", 0.0]], "hit": [HIT, ["ring_violet", "ground", 0.0]], "dim": 0.65},
	# --- one skill each (Skills.FOE_MOVES)
	"cackle": {"col": "demon", "move": "still", "own": [["ring_demon", "ground", 0.0]], "swing": [["rise_demon", "feet", 0.0]], "dim": 0.75, "lag": 0.35, "rest": 0.7},
	"howl": {"col": "demon", "move": "still", "own": [["shout", "mouth", 0.0], ["shout", "mouth", 0.4], ["ring_dust", "ground", 0.1]], "dim": 0.6, "shake": 2.5, "lag": 0.3, "rest": 0.8},
	"cling": {"col": "dust", "move": "strike", "hit": [["cloud_dust", "feet", 0.0], ["burst_dust", "chest", 0.0]], "rest": 0.6},
	"dirty_cut": {"col": "demon", "move": "strike", "swing": [["jagged", "chest", 0.0]], "hit": [HIT, ["blood", "chest", 0.16]]},
	"war_cry": {"col": "demon", "move": "still", "omen": 0.85, "roar": "demon_roar", "own": [["shout", "mouth", 0.0], ["shout", "mouth", 0.3], ["cloud_dust", "feet", 0.0], ["ring_demon", "ground", 0.05]], "dim": 0.4, "shake": 6.0, "rest": 0.9},
	"slam": {"col": "dust", "move": "leap", "swing": [["stones", "behind", 0.0], ["stones_front", "feet", 0.0]], "area": [["ring_dust", "ground", 0.0]], "hit": [["cloud_dust", "feet", 0.0]], "lag": 0.04, "dim": 0.6, "shake": 9.0, "rest": 0.8},
	"bad_dream": {"col": "violet", "move": "strike", "swing": [["cloud_ink", "chest", 0.0]], "hit": [["splat_violet", "chest", 0.0]], "dim": 0.7, "lag": 0.2, "rest": 0.7},
	"swallow": {"col": "violet", "move": "strike", "swing": [["cloud_ink", "feet", 0.0]], "hit": [["splat_violet", "chest", 0.0]], "dim": 0.7, "shake": 3.0, "lag": 0.2, "rest": 0.7},
	"wave": {"col": "violet", "move": "still", "own": [["ring_violet", "ground", 0.0]], "dim": 0.7, "lag": 0.5, "rest": 0.9},
	"filthy_bite": {"col": "acid", "move": "strike", "swing": [["paw", "chest", 0.0]], "hit": [HIT, ["cloud_acid", "feet", 0.1]], "rest": 0.6},
	# --- bosses
	"banner": {"col": "demon", "move": "still", "omen": 0.95, "gather": [["host", "behind", 0.0]], "growl": "omen_host", "roar": "demon_roar", "own": [["shout", "mouth", 0.0], ["ring_demon", "ground", 0.0], ["ring_demon", "ground", 0.25], ["cloud_dust", "feet", 0.0]], "hit": [["tremor", "feet", 0.0]], "dim": 0.45, "shake": 4.0, "lag": 0.3, "rest": 1.0},
	"hammer_fall": {"col": "dust", "move": "leap", "swing": [["stones", "behind", 0.0], ["stones_front", "feet", 0.0]], "area": [["ring_dust", "ground", 0.0]], "hit": [["cloud_dust", "feet", 0.0]], "lag": 0.04, "dim": 0.6, "shake": 9.0, "rest": 0.8},
	"rage": {"col": "demon", "move": "still", "omen": 0.85, "roar": "vorgath_roar", "own": [["shout", "mouth", 0.0], ["shout", "mouth", 0.3], ["cloud_dust", "feet", 0.0], ["ring_demon", "ground", 0.05]], "dim": 0.4, "shake": 6.0, "rest": 0.9},
	"rise_again": {"col": "demon", "move": "still", "omen": 0.85, "roar": "vorgath_roar", "own": [["shout", "mouth", 0.0], ["shout", "mouth", 0.3], ["cloud_dust", "feet", 0.0], ["ring_demon", "ground", 0.05]], "dim": 0.4, "shake": 6.0, "rest": 0.9},
	"execute": {"col": "demon", "move": "still", "own": [["ring_dust", "ground", 0.1]], "dim": 0.4, "shake": 2.5, "rest": 1.2},
	"trophy": {"col": "demon", "move": "still", "own": [["ring_dust", "ground", 0.1]], "dim": 0.4, "shake": 2.5, "rest": 1.2},
	"brood": {"col": "violet", "move": "still", "omen": 0.95, "gather": [["brood_eyes", "behind", 0.0]], "growl": "omen_brood", "roar": "brood_scream", "own": [["ring_violet", "ground", 0.0], ["ring_violet", "ground", 0.25], ["cloud_dust", "feet", 0.0]], "hit": [["cloud_dust", "feet", 0.25]], "dim": 0.3, "shake": 5.0, "lag": 0.35, "rest": 1.0},
	"forget": {"col": "violet", "move": "cast", "wait": 0.0, "memories": 54, "lag": 0.75, "hit": [], "dim": 0.4, "rest": 1.7},
	"dread": {"col": "demon", "move": "still", "omen": 1.15, "gather": [], "growl": "", "own": [["ring_demon", "ground", 0.1], ["ring_demon", "ground", 0.35]], "swing": [["ring_demon", "ground", 0.2]], "dim": 0.3, "shake": 2.0, "lag": 0.5, "rest": 0.7},
	"sweep": {"col": "demon", "move": "strike", "body": "great", "own": [], "swing": [["black_cut", "chest", 0.0]], "area": [["ring_demon", "ground", 0.0], ["dust_roll", "feet", 0.0]], "hit": [HIT], "dim": 0.5, "shake": 7.0},
	"aura_shell": {"col": "demon", "move": "still", "omen": 1.0, "gather": [["drawn_in", "chest", 0.0]], "growl": "omen_black", "roar": "black_shut", "own": [["ring_demon", "ground", 0.0], ["ring_demon", "ground", 0.3]], "dim": 0.35, "shake": 3.0, "lag": 0.4, "rest": 0.9},
	"aura_break": {"col": "demon", "move": "strike", "body": "great", "own": [], "swing": [["smash_demon", "chest", 0.0]], "hit": [HIT, ["crack_demon", "ground", 0.0], ["cloud_dust", "feet", 0.05]], "dim": 0.4, "shake": 8.0, "lag": 0.16},
	"aura_wave": {"col": "demon", "move": "strike", "body": "great", "own": [], "through": "aura_cut", "lag": 0.1, "area": [["dust_roll", "feet", 0.0]], "hit": [["aura_nick", "chest", 0.0], HIT], "dim": 0.4, "shake": 7.0},
	"item": {"col": "gold", "move": "still", "hit": [["rise_gold", "feet", 0.0]], "rest": 0.7},
}

const SKILLS := {
	# --- Lowlanders
	"Shield bash": {"col": "steel", "move": "strike", "body": "stab", "hit": [["clang", "chest", 0.0], ["cloud_dust", "feet", 0.05]], "shake": 6.0, "dim": 0.75},
	"Sworn Shield": {"col": "steel", "move": "still", "own": [["shield_glint", "feet", 0.0], ["ring_dust", "ground", 0.12]], "dim": 0.75, "shake": 1.5, "rest": 0.9},
	"Rally": {"col": "steel", "move": "still", "own": [["shout_steel", "mouth", 0.0], ["shout_steel", "mouth", 0.4], ["ring_dust", "ground", 0.05]], "hit": [], "dim": 0.75, "shake": 1.5, "lag": 0.4, "rest": 0.9},
	"Piercing bolt": {"col": "steel", "move": "cast", "fly": ["bolt", 0.0, 0.12], "swing": [["through", "chest", 0.0]], "hit": [HIT], "lag": 0.04, "dim": 0.6, "shake": 6.0, "rest": 0.5},
	"Sure aim": {"col": "steel", "move": "cast", "own": [["shell_steel", "feet", 0.0]], "wait": 0.4, "fly": ["bolt", 0.0, 0.14], "hit": [HIT, ["burst_steel", "chest", 0.03]], "dim": 0.6},
	"Acid flask": {"col": "acid", "move": "cast", "fly": ["flask_acid", 56.0, 0.45], "hit": [["split_acid", "chest", 0.0], ["cloud_acid", "feet", 0.04], ["rise_acid", "feet", 0.15]], "dim": 0.65, "rest": 0.9},
	"Healing draught": {"col": "honey", "move": "cast", "fly": ["flask_mend", 40.0, 0.4], "hit": [["split_honey", "chest", 0.0], ["cloud_honey", "behind", 0.05], ["draught", "feet", 0.05]], "dim": 0.75, "rest": 1.0},
	"Dawnlight": {"col": "honey", "move": "cast", "swing": [["sunbeam", "feet", 0.0]], "hit": [], "lag": 0.55, "dim": 0.6, "rest": 1.2},
	"Morning ward": {"col": "gold", "move": "cast", "own": [["ring_gold", "ground", 0.2]], "hit": [["shell_gold", "feet", 0.0]], "dim": 0.6, "rest": 1.0},
	"Steady hearts": {"col": "honey", "move": "cast", "swing": [["calm_glow", "chest", 0.0]], "hit": [], "lag": 0.6, "dim": 0.7, "rest": 1.1},
	# --- Sylvans
	"Twin Thorns": {"col": "blossom", "move": "cast", "fly": ["arrow_wind", 8.0, 0.2], "times": 2, "hit": [HIT, ["pierce", "chest", 0.0], ["thorns", "chest", 0.05]], "dim": 0.75, "rest": 1.1},
	"Falling Leaves": {"col": "blossom", "move": "cast", "area": [["arrowfall", "feet", 0.0], ["leaffall", "feet", 0.0]], "hit": [HIT], "lag": 0.32, "dim": 0.6, "rest": 1.3},
	"Hand shot": {"col": "steel", "move": "cast", "fly": ["arrow_wind", 4.0, 0.18], "hit": [["clang", "chest", 0.0], HIT, ["pierce", "chest", 0.0]], "dim": 0.8},
	"Cutting Verse": {"col": "honey", "move": "cast", "hit": [HIT, ["threadcut", "chest", 0.0]], "dim": 0.7, "shake": 3.0, "rest": 0.6},
	"Snaring Chorus": {"col": "honey", "move": "cast", "swing": [["snare", "feet", 0.0]], "hit": [], "lag": 0.62, "dim": 0.6, "shake": 3.0, "rest": 0.8},
	"Rising Roots": {"col": "leaf", "move": "cast", "own": [["ring_dust", "ground", 0.1]], "swing": [["roots", "behind", 0.0], ["roots_front", "feet", 0.0]], "hit": [["crack_dust", "chest", 0.0]], "dim": 0.6, "shake": 5.0, "lag": 0.24, "rest": 1.0},
	"Cloak of Leaves": {"col": "leaf", "move": "cast", "swing": [["leafcloak", "feet", 0.0]], "hit": [], "lag": 0.8, "dim": 0.7, "rest": 1.0},
	"Full Bloom": {"col": "leaf", "move": "cast", "hit": [["greenbloom", "feet", 0.0]], "dim": 0.7, "rest": 1.4},
	# --- Mountain Dwellers
	"Mountain Wall": {"col": "stone", "runes": 6, "move": "still", "own": [["rune_ring", "behind", 0.0], ["stones", "behind", 0.0], ["stones_front", "feet", 0.0], ["ring_dust", "ground", 0.0], ["cloud_dust", "behind", 0.0]], "dim": 0.7, "shake": 4.0, "rest": 1.0},
	"Rockslide": {"col": "dust", "runes": 4, "move": "strike", "body": "stab", "own": [["cloud_dust", "feet", 0.0]], "hit": [["rune_fly", "chest", 0.0], ["crack_dust", "chest", 0.0], ["stones", "behind", 0.0], ["dust_roll", "feet", 0.0]], "dim": 0.65, "shake": 7.0},
	"Dig in": {"col": "stone", "runes": 3, "move": "still", "own": [["rune_ring", "behind", 0.0], ["stones", "behind", 0.0], ["stones_front", "feet", 0.0], ["ring_dust", "ground", 0.0], ["cloud_dust", "feet", 0.0]], "dim": 0.75, "shake": 3.0, "rest": 0.9},
	"Stoneskin": {"col": "stone", "move": "cast", "own": [["ring_dust", "ground", 0.1]], "hit": [["stones_front", "feet", 0.0], ["shell_stone", "feet", 0.08]], "dim": 0.65, "shake": 2.0, "rest": 1.0},
	"Forge-fire": {"col": "forge", "move": "cast", "fly": ["comet_forge", 26.0, 0.4], "hit": [["rise_forge", "feet", 0.0], ["burst_forge", "chest", 0.0]], "dim": 0.6, "rest": 1.0},
	"Hot iron": {"col": "forge", "move": "cast", "own": [["burst_forge", "chest", 0.15], ["ring_gold", "ground", 0.15]], "hit": [["rise_forge", "feet", 0.0]], "dim": 0.6, "shake": 2.5, "rest": 1.0},
	"Breaking rune": {"col": "forge", "runes": 3, "cracks": true, "move": "strike", "body": "smash", "swing": [["smash_forge", "chest", 0.0]], "hit": [["rune_fly", "chest", 0.0], ["crack_forge", "chest", 0.0], ["slabs_front", "feet", 0.0], ["cloud_dust", "feet", 0.05]], "dim": 0.6, "shake": 6.0},
	"Raised stone": {"col": "stone", "runes": 4, "move": "cast", "own": [["rune_ring", "behind", 0.0]], "swing": [["stones", "behind", 0.0], ["stones_front", "feet", 0.0]], "hit": [["rune_fly", "chest", 0.0], ["crack_dust", "chest", 0.0]], "dim": 0.6, "shake": 7.0, "lag": 0.02, "rest": 0.9},
	# --- Tideborn
	"Tide Thrust": {"col": "water", "move": "strike", "body": "stab", "through": "tide_bolt", "lag": 0.05, "hit": [["tide_hit", "chest", 0.0]], "dim": 0.75, "shake": 3.0, "rest": 0.6},
	"Into the shell": {"col": "honey", "move": "still", "own": [["scutes", "feet", 0.0], ["ring_dust", "ground", 0.3]], "dim": 0.7, "lag": 0.3, "shake": 2.0, "rest": 1.0},
	"Hook": {"col": "steel", "move": "strike", "body": "stab", "pull": 17.0, "far": 34.0, "swing": [["stab_steel", "chest", 0.0]], "hit": [HIT], "dim": 0.8, "lag": 0.1, "rest": 1.0},
	"Dance of the Undertow": {"col": "water", "move": "cast", "pull": 14.0, "swing": [["ripples", "ground", 0.0], ["whirl", "feet", 0.08]], "hit": [["splash", "chest", 0.0]], "lag": 0.6, "dim": 0.6, "shake": 4.0, "rest": 1.0},
	"Dance of Dusk Rain": {"col": "water", "move": "cast", "area": [["rain", "feet", 0.0], ["rain", "behind", 0.18]], "hit": [["splash", "chest", 0.0], ["ripples", "ground", 0.05]], "lag": 0.5, "dim": 0.45, "rest": 1.0},
	"Poisoned cut": {"col": "acid", "move": "strike", "hit": [["poison_cut", "chest", 0.0], HIT, ["venom_drops", "chest", 0.08]], "dim": 0.75, "rest": 1.0},
	"From the wall": {"col": "steel", "move": "drop", "swing": [["jabs", "chest", 0.0]], "hit": [HIT, ["venom_drops", "chest", 0.06]], "dim": 0.6, "shake": 5.0, "rest": 0.7},
	"Dust in the eyes": {"col": "dust", "move": "cast", "swing": [["cloud_dust", "feet", 0.0]], "hit": [["burst_dust", "head", 0.0]], "lag": 0.18, "dim": 0.8, "rest": 0.8},
	# --- Beastfolk
	"Ox charge": {"col": "dust", "move": "strike", "own": [["hoof_dust", "feet", 0.0], ["hoof_dust", "feet", 0.12]], "hit": [["horn_hit", "chest", 0.0], ["ring_dust", "ground", 0.0], ["cloud_dust", "feet", 0.0]], "dim": 0.6, "shake": 9.0},
	"Ox Breath": {"col": "honey", "move": "still", "own": [["steam", "feet", 0.0], ["steam", "feet", 0.75]], "dim": 0.7, "lag": 0.5, "rest": 1.3},
	"Silent cut": {"col": "steel", "move": "blink", "own": [["cloud_ink", "feet", 0.0]], "swing": [["slash_steel", "chest", 0.0]], "hit": [HIT, ["burst_steel", "chest", 0.04]], "dim": 0.45, "shake": 6.0},
	"Twin knives": {"col": "steel", "move": "strike", "swing": [["slash_steel", "chest", 0.0], ["slash_steel_up", "chest", 0.13]], "hit": [HIT, ["blood", "chest", 0.13]], "dim": 0.8},
	"Smoke Veil": {"col": "ink", "move": "cast", "own": [["cloud_ink", "feet", 0.1]], "swing": [["cloud_ink", "feet", 0.0], ["cloud_ink", "behind", 0.1]], "lag": 0.3, "dim": 0.6, "rest": 0.9},
	"Ram's Knock": {"col": "dust", "move": "cast", "fly": ["shot_stone", 3.0, 0.15], "hit": [["chips", "head", 0.0], ["ring_dust", "ground", 0.05]], "dim": 0.7, "shake": 5.0, "rest": 0.6},
	"Mountain Stone": {"col": "stone", "move": "cast", "fly": ["shot_rock", 40.0, 0.42], "hit": [["shatter", "chest", 0.0], ["crater", "ground", 0.0], ["dust_roll", "feet", 0.0]], "dim": 0.55, "shake": 10.0, "rest": 1.0},
	"Skipping stone": {"col": "dust", "move": "cast", "fly": ["shot_stone", 14.0, 0.2], "skip": true, "hit": [["ring_dust", "ground", 0.0]], "dim": 0.75, "shake": 3.0, "rest": 0.6},
	"Sealing charm": {"col": "forge", "move": "cast", "fly": ["ofuda", 14.0, 0.34], "swing": [["bind", "chest", 0.0]], "area": [["sealfire", "body", 0.34]], "hit": [], "lag": 0.7, "dim": 0.55, "shake": 3.0, "rest": 0.9},
	"Quiet charm": {"col": "moon", "move": "cast", "own": [["ripple_moon", "behind", 0.0]], "swing": [["hush_moon", "feet", 0.0]], "hit": [], "lag": 1.05, "dim": 0.6, "rest": 0.9},
	# --- people of the story
	"Show the Way": {"col": "gold", "move": "cast", "own": [["ring_gold", "ground", 0.05]], "swing": [["lamp", "feet", 0.0]], "lag": 0.45, "dim": 0.45, "rest": 1.0},
	"Lamp Oil": {"col": "forge", "move": "cast", "fly": ["flask_oil", 44.0, 0.42], "hit": [["oilfire", "feet", 0.0]], "dim": 0.6, "shake": 3.0, "rest": 1.1},
	"Grow Back": {"col": "honey", "move": "still", "own": [["bubbles", "feet", 0.0]], "dim": 0.7, "lag": 0.6, "rest": 1.1},
	"Long thrust": {"col": "steel", "move": "strike", "body": "stab", "swing": [["stab_steel", "chest", 0.0]], "hit": [HIT], "shake": 4.0, "dim": 0.75},
	"Keep away!": {"col": "steel", "move": "strike", "body": "stab", "swing": [["stab_steel", "chest", 0.0]], "hit": [HIT, ["cloud_dust", "feet", 0.05]], "dim": 0.75},
	"For Ashford!": {"col": "gold", "move": "still", "own": [["shout_steel", "mouth", 0.0]], "hit": [["motes_gold", "feet", 0.1]], "dim": 0.75, "lag": 0.3, "rest": 0.9},
	"Great swing": {"col": "steel", "move": "strike", "swing": [["slash_steel", "chest", 0.0]], "hit": [HIT], "shake": 5.0, "dim": 0.75},
	"Split the iron": {"col": "steel", "move": "strike", "body": "smash", "hit": [["clang", "chest", 0.0], ["cloud_dust", "feet", 0.05]], "shake": 6.0, "dim": 0.75},
	"Come and get me!": {"col": "steel", "move": "still", "own": [["shout_steel", "mouth", 0.0], ["ring_dust", "ground", 0.12]], "dim": 0.75, "shake": 1.5, "rest": 0.9},
	"Shield of the Dawn": {"col": "gold", "move": "still", "own": [["shield_glint", "feet", 0.0], ["ring_dust", "ground", 0.12]], "hit": [["motes_gold", "feet", 0.1]], "dim": 0.75, "shake": 1.5, "rest": 0.9},
	"Break the Iron": {"col": "steel", "move": "strike", "body": "smash", "hit": [["clang", "chest", 0.0], ["cloud_dust", "feet", 0.05]], "shake": 6.0, "dim": 0.75},
	"On Your Feet!": {"col": "gold", "move": "still", "own": [["shout_steel", "mouth", 0.0]], "hit": [["motes_gold", "feet", 0.1]], "dim": 0.75, "lag": 0.3, "rest": 0.9},
	"Dawnstrike": {"col": "gold", "move": "cast", "hero": true, "own": [["gather_gold", "hand", 0.0]], "wait": 0.42, "swing": [["smite_gold", "feet", 0.0]], "lag": 0.16, "hit": [["motes_gold", "feet", 0.15]], "dim": 0.35, "shake": 8.0, "rest": 1.0},
	"Hail the Dawn": {"col": "gold", "move": "cast", "hero": true, "sky": true, "own": [["gather_gold", "hand", 0.0]], "wait": 0.4, "area": [["sunrise_gold", "behind", 0.0]], "lag": 0.75, "hit": [["motes_gold", "feet", 0.0]], "dim": 0.35, "rest": 1.6},
	"Hold the line": {"col": "gold", "move": "still", "hero": true, "own": [["sunwall_gold", "before", 0.0], ["burn_gold", "behind", 0.0], ["motes_gold", "feet", 0.15]], "dim": 0.45, "rest": 1.1},
	"Frost Sweep": {"col": "frost", "move": "strike", "swing": [["slash_frost", "chest", 0.0]], "hit": [["burst_frost", "chest", 0.03], ["frost", "behind", 0.05], ["frost_front", "feet", 0.05]], "dim": 0.65, "shake": 4.0, "rest": 1.1},
	"Frostbark": {"col": "frost", "move": "cast", "hit": [["snowshell", "feet", 0.0], ["burst_frost", "chest", 0.55]], "dim": 0.7, "rest": 1.2},
	"Winter Bloom": {"col": "frost", "move": "still", "own": [["winterbloom", "feet", 0.0], ["snowshell", "feet", 0.2]], "dim": 0.7, "rest": 1.4},
}
