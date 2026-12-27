# What every attack, skill and status looks like: which painted pieces, where, and when.
# Drawn by effects2.py, effects3.py and effects4.py (Race Sprites/_tier1_tools); played by effects.gd.

######################################### Pieces #############################################

# piece: [frames, the point of it that stands on the spot, frames a second]
const PIECES := {
	"burst_blood": [9, Vector2(46, 40), 18.0],
	"slash_steel": [9, Vector2(52, 48), 22.0], "slash_demon": [9, Vector2(52, 48), 22.0], "slash_violet": [9, Vector2(52, 48), 22.0],
	"slash_gold": [9, Vector2(52, 48), 22.0], "slash_leaf": [9, Vector2(52, 48), 22.0], "thrust_steel": [8, Vector2(92, 22), 20.0],
	"thrust_water": [8, Vector2(92, 22), 20.0], "thrust_gold": [8, Vector2(92, 22), 20.0], "burst_dust": [9, Vector2(46, 40), 18.0],
	"burst_demon": [9, Vector2(46, 40), 18.0], "burst_violet": [9, Vector2(46, 40), 18.0], "burst_gold": [9, Vector2(46, 40), 18.0],
	"burst_forge": [9, Vector2(46, 40), 18.0], "burst_water": [9, Vector2(46, 40), 18.0], "burst_leaf": [9, Vector2(46, 40), 18.0],
	"burst_acid": [9, Vector2(46, 40), 18.0], "burst_steel": [9, Vector2(46, 40), 18.0], "claws_demon": [9, Vector2(44, 42), 20.0],
	"claws_violet": [9, Vector2(44, 42), 20.0], "rise_gold_front": [20, Vector2(42, 92), 16.0], "rise_gold_back": [20, Vector2(42, 92), 16.0],
	"rise_forge_front": [20, Vector2(42, 92), 16.0], "rise_forge_back": [20, Vector2(42, 92), 16.0], "rise_violet_front": [20, Vector2(42, 92), 16.0],
	"rise_violet_back": [20, Vector2(42, 92), 16.0], "rise_demon_front": [20, Vector2(42, 92), 16.0], "rise_demon_back": [20, Vector2(42, 92), 16.0],
	"rise_acid_front": [20, Vector2(42, 92), 16.0], "rise_acid_back": [20, Vector2(42, 92), 16.0], 
	"rise_leaf_front": [20, Vector2(42, 92), 16.0], "rise_leaf_back": [20, Vector2(42, 92), 16.0], "rise_petal_front": [20, Vector2(42, 92), 16.0],
	"rise_petal_back": [20, Vector2(42, 92), 16.0], "rise_blossom_front": [20, Vector2(42, 92), 16.0],
	"rise_blossom_back": [20, Vector2(42, 92), 16.0], "burst_blossom": [9, Vector2(46, 40), 18.0], "shell_gold_front": [20, Vector2(46, 89), 16.0], "shell_gold_back": [20, Vector2(46, 89), 16.0],
	"shell_stone_front": [20, Vector2(46, 89), 16.0], "shell_stone_back": [20, Vector2(46, 89), 16.0], "shell_leaf_front": [20, Vector2(46, 89), 16.0],
	"shell_leaf_back": [20, Vector2(46, 89), 16.0], "shell_water_front": [20, Vector2(46, 89), 16.0], "shell_water_back": [20, Vector2(46, 89), 16.0],
	"shell_steel_front": [20, Vector2(46, 89), 16.0], "shell_steel_back": [20, Vector2(46, 89), 16.0], "ring_dust": [12, Vector2(88, 22), 18.0],
	"ring_demon": [12, Vector2(88, 22), 18.0], "ring_gold": [12, Vector2(88, 22), 18.0], "ring_water": [12, Vector2(88, 22), 18.0],
	"ring_violet": [12, Vector2(88, 22), 18.0], "cloud_ink": [16, Vector2(54, 76), 15.0], "cloud_dust": [16, Vector2(54, 76), 15.0],
	"cloud_acid": [16, Vector2(54, 76), 15.0], "comet_demon": [6, Vector2(22, 11), 12.0],
	"comet_gold": [6, Vector2(22, 11), 12.0], "comet_leaf": [6, Vector2(22, 11), 12.0], "comet_forge": [6, Vector2(22, 11), 12.0],
	"comet_water": [6, Vector2(22, 11), 12.0], "comet_violet": [6, Vector2(22, 11), 12.0], "rain": [22, Vector2(116, 156), 18.0],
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
	"smash_gold": [8, Vector2(80, 68), 28.0],
	"smash_forge": [8, Vector2(80, 68), 28.0],
	"crack_dust": [10, Vector2(62, 52), 20.0],
	"crack_demon": [10, Vector2(62, 52), 20.0],
	"crack_gold": [10, Vector2(62, 52), 20.0],
	"crack_steel": [10, Vector2(62, 52), 20.0],
	"crack_forge": [10, Vector2(62, 52), 20.0],
	"split_forge": [11, Vector2(62, 56), 19.0],
	"split_demon": [11, Vector2(62, 56), 19.0],
	"split_gold": [11, Vector2(62, 56), 19.0],
	"split_water": [11, Vector2(62, 56), 19.0],
	"split_leaf": [11, Vector2(62, 56), 19.0],
	"split_violet": [11, Vector2(62, 56), 19.0],
	"split_acid": [11, Vector2(62, 56), 19.0],
	"stab_steel": [9, Vector2(80, 30), 20.0],
	"stab_water": [9, Vector2(80, 30), 20.0],
	"stab_gold": [9, Vector2(80, 30), 20.0],
	"stab_demon": [9, Vector2(80, 30), 20.0],
	"lamp_front": [20, Vector2(46, 91), 14.0], "lamp_back": [20, Vector2(46, 91), 14.0], "flask_oil": [4, Vector2(6, 6), 14.0],      # lamplighter.py
	"slash_steel_up": [9, Vector2(52, 48), 22.0],
	"drops_blood": [9, Vector2(24, 24), 18.0], "drops_demon": [9, Vector2(24, 24), 18.0], "drops_violet": [9, Vector2(24, 24), 18.0],
}

# the light each colour throws on people and ground
const LIGHT := {"steel": Color(0.8, 0.78, 0.7), "demon": Color(0.9, 0.35, 0.22), "violet": Color(0.62, 0.45, 0.85), "gold": Color(1.0, 0.8, 0.45),
	"water": Color(0.5, 0.74, 0.8), "leaf": Color(0.62, 0.72, 0.38), "forge": Color(1.0, 0.58, 0.28), "dust": Color(0.66, 0.58, 0.5),
	"stone": Color(0.6, 0.56, 0.52), "acid": Color(0.6, 0.72, 0.3), "ink": Color(0.4, 0.38, 0.42), "petal": Color(0.95, 0.68, 0.6),
	"blossom": Color(0.95, 0.66, 0.7), "honey": Color(0.9, 0.72, 0.42),
	"frost": Color(0.72, 0.78, 0.78)}


######################################### Looks ##############################################
# col   = the colour of its light                     move = strike (walk up), leap, blink (vanish, appear behind them), cast (stay), still
# fly   = [piece, height of the arc, seconds]         own  = pieces on the one who does it, at the start
# body  = stab (draws back, darts in) or smash (rears up, slams down)
# swing = pieces on everyone it is meant for          hit  = pieces on those it really reaches
# area  = pieces once, in the middle of them          lag  = seconds from the swing to the blow
# dim   = how dark the backdrop goes (1 = not at all) shake, rest = seconds before stepping back
# A piece is [name, place, delay]. Places: chest, head, hand, feet (in front), behind, ground. "blood" takes the colour of who bleeds.

const HIT := ["blood", "chest", 0.0]
const ATTACKS := {
	"oathsworn": {"col": "steel", "move": "strike", "swing": [["slash_steel", "chest", 0.0]], "hit": [HIT]},
	"arbalister": {"col": "steel", "move": "cast", "fly": ["bolt", 0.0, 0.16], "hit": [HIT]},
	"alchemist": {"col": "acid", "move": "cast", "fly": ["flask_acid", 40.0, 0.4], "hit": [["split_acid", "chest", 0.0]]},
	"dawnpriest": {"col": "gold", "move": "cast", "fly": ["comet_gold", 6.0, 0.28], "hit": [["split_gold", "chest", 0.0]]},
	"archer": {"col": "steel", "move": "cast", "fly": ["arrow", 8.0, 0.22], "hit": [HIT]},
	"arcanist": {"col": "gold", "move": "cast", "fly": ["verse", 10.0, 0.32], "hit": [["split_gold", "chest", 0.0]]},
	"druid": {"col": "leaf", "move": "cast", "fly": ["comet_leaf", 12.0, 0.3], "hit": [["split_leaf", "chest", 0.0]]},
	"shieldbearer": {"col": "dust", "move": "strike", "body": "stab", "hit": [["crack_dust", "chest", 0.0], ["cloud_dust", "feet", 0.05]]},
	"forgepriest": {"col": "forge", "move": "cast", "fly": ["comet_forge", 8.0, 0.3], "hit": [["split_forge", "chest", 0.0]]},
	"runesmith": {"col": "steel", "move": "strike", "body": "smash", "swing": [["smash_steel", "chest", 0.0]], "hit": [["crack_dust", "chest", 0.0], ["ring_dust", "ground", 0.0]], "shake": 4.0},
	"tidespear": {"col": "steel", "move": "strike", "body": "stab", "swing": [["stab_steel", "chest", 0.0]], "hit": [HIT]},
	"tidecaller": {"col": "water", "move": "cast", "fly": ["comet_water", 14.0, 0.32], "hit": [["split_water", "chest", 0.0]]},
	"stalker": {"col": "steel", "move": "strike", "body": "stab", "swing": [["stab_steel", "chest", 0.0]], "hit": [HIT]},
	"monk": {"col": "dust", "move": "strike", "body": "stab", "hit": [["crack_dust", "chest", 0.0], ["ring_dust", "ground", 0.0]], "shake": 4.0},
	"ninja": {"col": "steel", "move": "strike", "swing": [["slash_steel", "chest", 0.0]], "hit": [HIT]},
	"slinger": {"col": "dust", "move": "cast", "fly": ["pebble", 12.0, 0.24], "hit": [["crack_dust", "chest", 0.0]]},
	"talisman": {"col": "forge", "move": "cast", "fly": ["charm", 16.0, 0.32], "hit": [["split_forge", "chest", 0.0]]},
	"saintess": {"col": "gold", "move": "strike", "body": "smash", "swing": [["smash_gold", "chest", 0.0]], "hit": [["crack_gold", "chest", 0.0], HIT]},
	"lamplighter": {"col": "forge", "move": "strike", "body": "smash", "swing": [["smash_forge", "chest", 0.0]], "hit": [["crack_dust", "chest", 0.0]], "shake": 3.0},
	"niamh": {"col": "frost", "move": "strike", "swing": [["slash_frost", "chest", 0.0]], "hit": [HIT, ["burst_frost", "chest", 0.03]]},
	# demons
	"imp": {"col": "demon", "move": "cast", "fly": ["comet_demon", 14.0, 0.34], "hit": [["split_demon", "chest", 0.0]]},
	"hound": {"col": "demon", "move": "strike", "swing": [["claws_demon", "chest", 0.0]], "hit": [HIT]},
	"thrall": {"col": "demon", "move": "strike", "swing": [["claws_demon", "chest", 0.0]], "hit": [HIT]},
	"goblin": {"col": "demon", "move": "strike", "swing": [["slash_demon", "chest", 0.0]], "hit": [HIT]},
	"orc": {"col": "demon", "move": "strike", "body": "smash", "swing": [["smash_steel", "chest", 0.0]], "hit": [["crack_dust", "chest", 0.0], HIT, ["cloud_dust", "feet", 0.05]], "shake": 4.0},
	"ironclad": {"col": "demon", "move": "strike", "body": "smash", "swing": [["smash_steel", "chest", 0.0]], "hit": [["crack_dust", "chest", 0.0], HIT, ["cloud_dust", "feet", 0.05]], "shake": 4.0},
	"cleaver": {"col": "demon", "move": "strike", "swing": [["slash_demon", "chest", 0.0]], "hit": [HIT]},
	"drummer": {"col": "demon", "move": "strike", "body": "smash", "hit": [["crack_dust", "chest", 0.0]]},
	"ogre": {"col": "demon", "move": "strike", "body": "smash", "swing": [["smash_steel", "chest", 0.0]], "hit": [["crack_dust", "chest", 0.0], HIT, ["ring_dust", "ground", 0.0], ["cloud_dust", "feet", 0.05]], "shake": 6.0},
	"ironogre": {"col": "demon", "move": "strike", "body": "smash", "swing": [["smash_steel", "chest", 0.0]], "hit": [["crack_dust", "chest", 0.0], HIT, ["ring_dust", "ground", 0.0], ["cloud_dust", "feet", 0.05]], "shake": 6.0},
	"captain": {"col": "demon", "move": "strike", "swing": [["slash_demon", "chest", 0.0]], "hit": [HIT, ["ring_demon", "ground", 0.0], ["cloud_dust", "feet", 0.05]], "dim": 0.75, "shake": 6.0},
	"twinblade": {"col": "demon", "move": "strike", "swing": [["slash_demon", "chest", 0.0]], "hit": [HIT, ["ring_demon", "ground", 0.0], ["cloud_dust", "feet", 0.05]], "shake": 6.0},
	"knight": {"col": "demon", "move": "strike", "body": "great", "own": [["rise_demon", "feet", 0.0]], "swing": [["slash_demon", "chest", 0.0]], "hit": [HIT, ["ring_demon", "ground", 0.0]], "dim": 0.55, "shake": 7.0, "lag": 0.16},
	"knight_aura": {"col": "demon", "move": "strike", "body": "great", "own": [["rise_demon", "feet", 0.0]], "swing": [["slash_demon", "chest", 0.0]], "hit": [HIT, ["ring_demon", "ground", 0.0]], "dim": 0.55, "shake": 7.0, "lag": 0.16},
	"yue": {"col": "dust", "move": "strike", "body": "stab", "hit": [["crack_dust", "chest", 0.0], ["ring_dust", "ground", 0.0]], "shake": 4.0},
	# the Abyss
	"dreg": {"col": "violet", "move": "strike", "hit": [["burst_violet", "chest", 0.0]]},
	"swallower": {"col": "violet", "move": "strike", "body": "smash", "hit": [["split_violet", "chest", 0.0], ["cloud_dust", "feet", 0.05]], "shake": 4.0},
	"rat": {"col": "violet", "move": "strike", "swing": [["claws_violet", "chest", 0.0]], "hit": [HIT]},
	"snuffer": {"col": "violet", "move": "cast", "fly": ["comet_violet", 18.0, 0.4], "hit": [["cloud_ink", "feet", 0.0], ["split_violet", "chest", 0.0]]},
	"moth": {"col": "violet", "move": "strike", "swing": [["claws_violet", "chest", 0.0]], "hit": [HIT]},
	"face": {"col": "violet", "move": "strike", "swing": [["slash_violet", "chest", 0.0]], "hit": [HIT]},
	"hollow": {"col": "violet", "move": "strike", "swing": [["slash_violet", "chest", 0.0]], "hit": [HIT]},
	"weeper": {"col": "violet", "move": "strike", "hit": [["burst_violet", "chest", 0.0]]},
	"unremembered": {"col": "violet", "move": "strike", "own": [["rise_violet", "feet", 0.0]], "hit": [["split_violet", "chest", 0.0], ["ring_violet", "ground", 0.0]], "dim": 0.7, "shake": 6.0},
	"mother": {"col": "violet", "move": "strike", "swing": [["claws_violet", "chest", 0.0]], "hit": [HIT, ["cloud_dust", "feet", 0.05]], "dim": 0.75, "shake": 5.0},
}

# What monsters do besides striking.
const MOVES := {
	"rears": {"col": "demon", "move": "still", "own": [["rise_demon", "feet", 0.0], ["ring_dust", "ground", 0.1]], "dim": 0.6, "shake": 2.0, "rest": 0.9},
	"rears_violet": {"col": "violet", "move": "still", "own": [["rise_violet", "feet", 0.0], ["ring_dust", "ground", 0.1]], "dim": 0.6, "shake": 2.0, "rest": 0.9},
	"cleaver_heavy": {"col": "demon", "move": "leap", "swing": [["slash_demon", "chest", 0.0]], "hit": [HIT], "area": [["slabs_front", "feet", 0.0], ["slabs_back", "behind", 0.0], ["dust_roll", "feet", 0.0]], "dim": 0.5, "shake": 8.0, "rest": 0.7},
	"mother_heavy": {"col": "violet", "move": "leap", "swing": [["claws_violet", "chest", 0.0], ["claws_violet", "chest", 0.12]], "hit": [HIT], "area": [["ring_violet", "ground", 0.0], ["stones", "behind", 0.0], ["stones_front", "feet", 0.0], ["dust_roll", "feet", 0.0]], "dim": 0.5, "shake": 8.0, "rest": 0.7},
	"drums": {"col": "demon", "move": "still", "own": [["ring_demon", "ground", 0.0], ["ring_demon", "ground", 0.28], ["cloud_dust", "feet", 0.0]], "hit": [["rise_demon", "feet", 0.1]], "dim": 0.7, "shake": 3.5, "lag": 0.3, "rest": 0.8},
	"murmurs": {"col": "violet", "move": "still", "own": [["ring_violet", "ground", 0.0], ["rise_violet", "feet", 0.0]], "swing": [["rise_violet", "feet", 0.25]], "dim": 0.45, "shake": 2.0, "lag": 0.6, "rest": 0.8},
	"borrowed": {"col": "violet", "move": "strike", "own": [["rise_violet", "feet", 0.0]], "swing": [["slash_violet", "chest", 0.0]], "hit": [HIT, ["ring_violet", "ground", 0.0]], "dim": 0.65},
	# --- one skill each (Skills.FOE_MOVES)
	"cackle": {"col": "demon", "move": "still", "own": [["ring_demon", "ground", 0.0]], "swing": [["rise_demon", "feet", 0.0]], "dim": 0.75, "lag": 0.35, "rest": 0.7},
	"howl": {"col": "demon", "move": "still", "own": [["ring_demon", "ground", 0.0], ["ring_demon", "ground", 0.22], ["ring_dust", "ground", 0.4]], "dim": 0.6, "shake": 2.5, "lag": 0.3, "rest": 0.8},
	"cling": {"col": "dust", "move": "strike", "hit": [["cloud_dust", "feet", 0.0], ["burst_dust", "chest", 0.0]], "rest": 0.6},
	"dirty_cut": {"col": "demon", "move": "strike", "swing": [["slash_demon", "chest", 0.0]], "hit": [HIT, ["blood", "chest", 0.16]]},
	"war_cry": {"col": "demon", "move": "still", "own": [["ring_demon", "ground", 0.0], ["cloud_dust", "feet", 0.0], ["rise_demon", "feet", 0.1]], "dim": 0.65, "shake": 3.5, "rest": 0.9},
	"slam": {"col": "dust", "move": "leap", "area": [["ring_dust", "ground", 0.0], ["dust_roll", "feet", 0.0], ["stones_front", "feet", 0.0]], "hit": [["crack_dust", "chest", 0.0]], "dim": 0.6, "shake": 8.0, "rest": 0.7},
	"bad_dream": {"col": "violet", "move": "strike", "swing": [["rise_violet", "feet", 0.0]], "hit": [["split_violet", "chest", 0.0]], "dim": 0.7, "lag": 0.2, "rest": 0.7},
	"swallow": {"col": "violet", "move": "strike", "swing": [["rise_violet", "feet", 0.0]], "hit": [["split_violet", "chest", 0.0]], "dim": 0.7, "shake": 3.0, "lag": 0.2, "rest": 0.7},
	"wave": {"col": "violet", "move": "still", "own": [["ring_violet", "ground", 0.0]], "dim": 0.7, "lag": 0.5, "rest": 0.9},
	"filthy_bite": {"col": "acid", "move": "strike", "swing": [["claws_violet", "chest", 0.0]], "hit": [HIT, ["cloud_acid", "feet", 0.1]], "rest": 0.6},
	# --- bosses
	"banner": {"col": "demon", "move": "still", "own": [["ring_demon", "ground", 0.0], ["ring_demon", "ground", 0.25], ["cloud_dust", "feet", 0.0]], "hit": [["rise_demon", "feet", 0.0]], "dim": 0.45, "shake": 4.0, "lag": 0.3, "rest": 1.0},
	"execute": {"col": "demon", "move": "still", "own": [["rise_demon", "feet", 0.0], ["ring_dust", "ground", 0.1]], "dim": 0.4, "shake": 2.5, "rest": 1.2},
	"brood": {"col": "violet", "move": "still", "own": [["ring_violet", "ground", 0.0], ["ring_violet", "ground", 0.25], ["cloud_dust", "feet", 0.0]], "hit": [["cloud_dust", "feet", 0.25]], "dim": 0.45, "shake": 5.0, "lag": 0.35, "rest": 1.0},
	"forget": {"col": "violet", "move": "cast", "fly": ["comet_violet", 30.0, 0.45], "hit": [["split_violet", "head", 0.0], ["rise_violet", "feet", 0.0]], "dim": 0.4, "rest": 1.0},
	"dread": {"col": "demon", "move": "still", "own": [["rise_demon", "feet", 0.0], ["ring_demon", "ground", 0.1], ["ring_demon", "ground", 0.35]], "swing": [["ring_demon", "ground", 0.2]], "dim": 0.3, "shake": 2.0, "lag": 0.5, "rest": 0.9},
	"sweep": {"col": "demon", "move": "strike", "body": "great", "own": [["rise_demon", "feet", 0.0]], "swing": [["slash_demon", "chest", 0.0]], "area": [["ring_demon", "ground", 0.0], ["dust_roll", "feet", 0.0]], "hit": [HIT], "dim": 0.5, "shake": 7.0},
	"aura_shell": {"col": "demon", "move": "still", "own": [["rise_demon", "feet", 0.0], ["ring_demon", "ground", 0.0], ["ring_demon", "ground", 0.3]], "dim": 0.35, "shake": 3.0, "lag": 0.4, "rest": 0.9},
	"aura_break": {"col": "demon", "move": "strike", "body": "great", "own": [["rise_demon", "feet", 0.0]], "swing": [["smash_demon", "chest", 0.0]], "hit": [HIT, ["crack_demon", "ground", 0.0], ["cloud_dust", "feet", 0.05]], "dim": 0.4, "shake": 8.0, "lag": 0.16},
	"aura_wave": {"col": "demon", "move": "strike", "body": "great", "own": [["rise_demon", "feet", 0.0]], "swing": [["slash_demon", "chest", 0.0]], "area": [["ring_demon", "ground", 0.0], ["dust_roll", "feet", 0.0]], "hit": [HIT], "dim": 0.4, "shake": 7.0},
	"item": {"col": "petal", "move": "still", "hit": [["rise_petal", "feet", 0.0]], "rest": 0.7},
}

const SKILLS := {
	# --- Lowlanders
	"Shield bash": {"col": "steel", "move": "strike", "body": "stab", "hit": [["crack_steel", "chest", 0.0], ["cloud_dust", "feet", 0.05]], "shake": 5.0, "dim": 0.8},
	"Sworn Shield": {"col": "steel", "move": "still", "own": [["shell_steel", "feet", 0.0], ["ring_dust", "ground", 0.0]], "dim": 0.75, "shake": 2.0, "rest": 0.9},
	"Rally": {"col": "gold", "move": "still", "own": [["ring_gold", "ground", 0.0]], "hit": [["rise_forge", "feet", 0.0]], "dim": 0.7, "lag": 0.25, "rest": 1.0},
	"Piercing bolt": {"col": "steel", "move": "cast", "fly": ["bolt", 0.0, 0.12], "swing": [["stab_steel", "chest", 0.0]], "hit": [HIT, ["burst_steel", "chest", 0.04]], "dim": 0.6, "shake": 6.0},
	"Sure aim": {"col": "gold", "move": "cast", "own": [["shell_gold", "feet", 0.0]], "wait": 0.4, "fly": ["bolt", 0.0, 0.14], "hit": [HIT, ["burst_gold", "chest", 0.03]], "dim": 0.6},
	"Pinning shot": {"col": "steel", "move": "cast", "fly": ["bolt", 0.0, 0.15], "hit": [HIT, ["cloud_dust", "feet", 0.05]], "dim": 0.8},
	"Acid flask": {"col": "acid", "move": "cast", "fly": ["flask_acid", 56.0, 0.45], "hit": [["split_acid", "chest", 0.0], ["cloud_acid", "feet", 0.04], ["rise_acid", "feet", 0.15]], "dim": 0.65, "rest": 0.9},
	"Healing draught": {"col": "honey", "move": "cast", "fly": ["flask_mend", 40.0, 0.4], "hit": [["split_honey", "chest", 0.0], ["cloud_honey", "behind", 0.05], ["draught", "feet", 0.05]], "dim": 0.75, "rest": 1.0},
	"Dawnlight": {"col": "gold", "move": "cast", "hit": [["rise_gold", "feet", 0.0], ["ring_gold", "ground", 0.0]], "dim": 0.6, "rest": 1.0},
	"Morning ward": {"col": "gold", "move": "cast", "own": [["ring_gold", "ground", 0.2]], "hit": [["shell_gold", "feet", 0.0]], "dim": 0.6, "rest": 1.0},
	"Steady hearts": {"col": "gold", "move": "cast", "own": [["ring_gold", "ground", 0.1]], "hit": [["rise_gold", "feet", 0.0]], "dim": 0.75, "rest": 1.0},
	# --- Sylvans
	"Twin Thorns": {"col": "blossom", "move": "cast", "fly": ["arrow", 8.0, 0.2], "times": 2, "hit": [HIT, ["burst_blossom", "chest", 0.12]], "dim": 0.75},
	"Falling Leaves": {"col": "blossom", "move": "cast", "area": [["arrowfall", "feet", 0.0], ["rise_blossom", "feet", 0.3]], "hit": [HIT], "lag": 0.32, "dim": 0.6, "rest": 0.9},
	"Hand shot": {"col": "blossom", "move": "cast", "fly": ["arrow", 4.0, 0.18], "hit": [HIT, ["burst_blossom", "chest", 0.03]], "dim": 0.8},
	"Cutting Verse": {"col": "gold", "move": "cast", "fly": ["verse", 6.0, 0.28], "swing": [["slash_gold", "chest", 0.0]], "hit": [HIT, ["split_gold", "chest", 0.1]], "dim": 0.55, "shake": 5.0},
	"Snaring Chorus": {"col": "gold", "move": "cast", "swing": [["song", "feet", 0.0]], "hit": [["split_gold", "chest", 0.0]], "lag": 0.6, "dim": 0.6, "rest": 0.7},
	"Rising Roots": {"col": "leaf", "move": "cast", "own": [["ring_dust", "ground", 0.1]], "swing": [["roots", "behind", 0.0], ["roots_front", "feet", 0.0]], "hit": [["crack_dust", "chest", 0.0]], "dim": 0.6, "shake": 5.0, "lag": 0.24, "rest": 1.0},
	"Cloak of Leaves": {"col": "leaf", "move": "cast", "fly": ["comet_leaf", 11.0, 0.3], "hit": [["shell_leaf", "feet", 0.0], ["rise_leaf", "feet", 0.15]], "dim": 0.7, "rest": 1.0},
	"Full Bloom": {"col": "leaf", "move": "cast", "hit": [["greenbloom", "feet", 0.0]], "dim": 0.7, "rest": 1.4},
	# --- Mountain Dwellers
	"Mountain Wall": {"col": "stone", "move": "still", "own": [["stones", "behind", 0.0], ["stones_front", "feet", 0.0], ["ring_dust", "ground", 0.0], ["cloud_dust", "behind", 0.0]], "dim": 0.7, "shake": 4.0, "rest": 1.0},
	"Rockslide": {"col": "dust", "move": "strike", "body": "stab", "own": [["cloud_dust", "feet", 0.0]], "hit": [["crack_dust", "chest", 0.0], ["stones", "behind", 0.0], ["dust_roll", "feet", 0.0]], "dim": 0.65, "shake": 7.0},
	"Dig in": {"col": "stone", "move": "still", "own": [["stones", "behind", 0.0], ["stones_front", "feet", 0.0], ["ring_dust", "ground", 0.0], ["cloud_dust", "feet", 0.0]], "dim": 0.75, "shake": 3.0, "rest": 0.9},
	"Stoneskin": {"col": "stone", "move": "cast", "own": [["ring_dust", "ground", 0.1]], "hit": [["stones_front", "feet", 0.0], ["shell_stone", "feet", 0.08]], "dim": 0.65, "shake": 2.0, "rest": 1.0},
	"Forge-fire": {"col": "forge", "move": "cast", "fly": ["comet_forge", 26.0, 0.4], "hit": [["rise_forge", "feet", 0.0], ["burst_forge", "chest", 0.0]], "dim": 0.6, "rest": 1.0},
	"Hot iron": {"col": "forge", "move": "cast", "own": [["burst_forge", "chest", 0.15], ["ring_gold", "ground", 0.15]], "hit": [["rise_forge", "feet", 0.0]], "dim": 0.6, "shake": 2.5, "rest": 1.0},
	"Breaking rune": {"col": "forge", "move": "strike", "body": "smash", "swing": [["smash_forge", "chest", 0.0]], "hit": [["crack_forge", "chest", 0.0], ["slabs_front", "feet", 0.0], ["cloud_dust", "feet", 0.05]], "dim": 0.6, "shake": 6.0},
	"Raised stone": {"col": "stone", "move": "cast", "own": [["ring_dust", "ground", 0.2]], "swing": [["stones", "behind", 0.0], ["stones_front", "feet", 0.0]], "hit": [["crack_dust", "chest", 0.0]], "dim": 0.6, "shake": 7.0, "lag": 0.12, "rest": 0.9},
	# --- Tideborn
	"Tide Thrust": {"col": "water", "move": "strike", "body": "stab", "swing": [["stab_water", "chest", 0.0]], "area": [["tide_front", "feet", 0.0]], "hit": [["split_water", "chest", 0.0]], "dim": 0.6, "shake": 5.0},
	"Into the shell": {"col": "water", "move": "still", "own": [["shell_water", "feet", 0.0], ["ring_dust", "ground", 0.0]], "dim": 0.7, "shake": 2.0, "rest": 0.9},
	"Hook": {"col": "steel", "move": "strike", "body": "stab", "swing": [["stab_steel", "chest", 0.0], ["slash_steel", "chest", 0.1]], "hit": [HIT], "dim": 0.8, "lag": 0.16},
	"Dance of the Undertow": {"col": "water", "move": "cast", "swing": [["shell_water", "feet", 0.0], ["tide_front", "feet", 0.1]], "hit": [["split_water", "chest", 0.0], ["ring_water", "ground", 0.0]], "lag": 0.42, "dim": 0.6, "shake": 4.0, "rest": 0.8},
	"Dance of Dusk Rain": {"col": "water", "move": "cast", "area": [["rain", "feet", 0.0], ["rain", "behind", 0.18]], "hit": [["split_water", "chest", 0.0], ["ring_water", "ground", 0.0]], "lag": 0.5, "dim": 0.4, "rest": 0.9},
	"Frog poison": {"col": "acid", "move": "strike", "swing": [["slash_steel", "chest", 0.0]], "hit": [HIT, ["cloud_acid", "feet", 0.1], ["rise_acid", "feet", 0.12]], "dim": 0.75},
	"From the wall": {"col": "steel", "move": "blink", "own": [["cloud_dust", "feet", 0.0]], "swing": [["stab_steel", "chest", 0.0]], "hit": [HIT, ["burst_steel", "chest", 0.03]], "dim": 0.6, "shake": 5.0},
	"Dust in the eyes": {"col": "dust", "move": "cast", "swing": [["cloud_dust", "feet", 0.0]], "hit": [["burst_dust", "head", 0.0]], "lag": 0.18, "dim": 0.8, "rest": 0.8},
	# --- Beastfolk
	"Iron body": {"col": "stone", "move": "still", "own": [["shell_steel", "feet", 0.0], ["ring_dust", "ground", 0.0], ["cloud_dust", "feet", 0.0]], "dim": 0.7, "shake": 4.0, "rest": 0.9},
	"Ox charge": {"col": "dust", "move": "strike", "own": [["cloud_dust", "feet", 0.0], ["ring_dust", "ground", 0.0]], "hit": [["crack_dust", "chest", 0.0], ["ring_dust", "ground", 0.0], ["dust_roll", "feet", 0.0]], "dim": 0.6, "shake": 8.0},
	"Ox Breath": {"col": "petal", "move": "still", "own": [["rise_petal", "feet", 0.0], ["shell_stone", "feet", 0.1]], "dim": 0.7, "rest": 1.0},
	"Silent cut": {"col": "steel", "move": "blink", "own": [["cloud_ink", "feet", 0.0]], "swing": [["slash_steel", "chest", 0.0]], "hit": [HIT, ["burst_steel", "chest", 0.04]], "dim": 0.45, "shake": 6.0},
	"Twin knives": {"col": "steel", "move": "strike", "swing": [["slash_steel", "chest", 0.0], ["slash_steel_up", "chest", 0.13]], "hit": [HIT, ["blood", "chest", 0.13]], "dim": 0.8},
	"Smoke Veil": {"col": "ink", "move": "cast", "own": [["cloud_ink", "feet", 0.1]], "swing": [["cloud_ink", "feet", 0.0], ["cloud_ink", "behind", 0.1]], "lag": 0.3, "dim": 0.6, "rest": 0.9},
	"Ram's Knock": {"col": "dust", "move": "cast", "fly": ["pebble", 16.0, 0.22], "hit": [["crack_dust", "head", 0.0], ["ring_dust", "ground", 0.05]], "dim": 0.75, "shake": 4.0},
	"Mountain Stone": {"col": "stone", "move": "cast", "fly": ["boulder", 44.0, 0.42], "hit": [["crack_dust", "chest", 0.0], ["ring_dust", "ground", 0.0], ["dust_roll", "feet", 0.0]], "dim": 0.6, "shake": 8.0, "rest": 0.8},
	"Skipping stone": {"col": "dust", "move": "cast", "fly": ["pebble", 26.0, 0.26], "skip": true, "hit": [["crack_dust", "chest", 0.0]], "dim": 0.8},
	"Sealing charm": {"col": "forge", "move": "cast", "fly": ["charm", 24.0, 0.36], "swing": [["charm_fire", "chest", 0.0], ["shell_gold", "feet", 0.05]], "hit": [["split_forge", "chest", 0.0]], "lag": 0.42, "dim": 0.6, "rest": 0.8},
	"Quiet charm": {"col": "leaf", "move": "cast", "own": [["charm_fire", "hand", 0.0]], "hit": [["rise_leaf", "feet", 0.0]], "lag": 0.3, "dim": 0.75, "rest": 1.0},
	# --- people of the story
	"Show the Way": {"col": "gold", "move": "cast", "own": [["ring_gold", "ground", 0.05]], "swing": [["lamp", "feet", 0.0]], "lag": 0.45, "dim": 0.45, "rest": 1.0},
	"Lamp Oil": {"col": "forge", "move": "cast", "fly": ["flask_oil", 44.0, 0.42], "hit": [["split_forge", "chest", 0.0], ["rise_forge", "feet", 0.1]], "dim": 0.6, "shake": 3.0, "rest": 0.9},
	"Grow Back": {"col": "petal", "move": "still", "own": [["shell_water", "feet", 0.0], ["rise_petal", "feet", 0.35]], "dim": 0.7, "lag": 0.45, "rest": 1.0},
	"Dawnstrike": {"col": "gold", "move": "strike", "own": [["rise_gold", "feet", 0.0]], "swing": [["slash_gold", "chest", 0.0]], "area": [["ring_gold", "ground", 0.05]], "hit": [["split_gold", "chest", 0.0]], "dim": 0.45, "shake": 6.0},
	"Hail the Dawn": {"col": "gold", "move": "cast", "own": [["ring_gold", "ground", 0.1]], "hit": [["rise_gold", "feet", 0.0]], "dim": 0.5, "rest": 1.0},
	"Hold the line": {"col": "gold", "move": "still", "own": [["shell_gold", "feet", 0.0], ["ring_gold", "ground", 0.0]], "dim": 0.65, "rest": 0.9},
	"Frost Sweep": {"col": "frost", "move": "strike", "swing": [["slash_frost", "chest", 0.0]], "hit": [["burst_frost", "chest", 0.03], ["frost", "behind", 0.05], ["frost_front", "feet", 0.05]], "dim": 0.65, "shake": 4.0, "rest": 1.1},
	"Frostbark": {"col": "frost", "move": "cast", "hit": [["snowshell", "feet", 0.0], ["burst_frost", "chest", 0.55]], "dim": 0.7, "rest": 1.2},
	"Winter Bloom": {"col": "frost", "move": "still", "own": [["winterbloom", "feet", 0.0], ["snowshell", "feet", 0.2]], "dim": 0.7, "rest": 1.4},
}
