extends Node
# Everything you hear. Use it through a preload: Sound.play("hit_flesh"), Sound.place("tavern").
# It makes itself on first use and stays for the whole game.
#   play()   one sound: never the same version twice in a row, a little higher or lower each time
#   place()  the music, the background and the echo that belong to a scene
#   act()    somebody acts: until done() there is one sound as it begins and one as it lands, no more
#   fight()  the background is silent during a battle
#   say()    one note of somebody who talks (gods, demons and the black knight murmur)
#   mood()   the calm of the party: fear dulls the music and brings a heartbeat
# Volumes are kept in user://settings.cfg. The sounds are built by Game Project/Sound/build_sounds.py, then heavy.py.

const Cfg = preload("res://scripts/core/cfg.gd")
const DIR := "res://assets/audio/"
const SETTINGS := "user://settings.cfg"
const VOICES := 20                  # sounds at once
const FADE := 1.6                   # seconds from one music or background to the next
const MUSIC_DB := -9.0          # behind everything else
const MUSIC_TOP := 6000.0       # its brightest tones are taken off
const PLACE_DB := -11.0

# how a kind of place echoes: [room size, how much of it is heard]
const ECHO := {"open": [0.2, 0.03], "street": [0.4, 0.08], "room": [0.3, 0.06], "stone": [0.85, 0.2], "void": [0.95, 0.3]}

# scene (or the start of its name; the longest match wins) -> [music, background, echo]. "" = none
const PLACES := {
	"village": ["home", "wind", "open"], "village_dusk": ["deep", "night", "open"], "village_burning": ["battle", "burning", "open"],
	"village_left_burning": ["battle", "burning", "open"], "village_ruins": ["sad", "crows", "open"], "village_ruins_sun": ["sad", "edge", "open"],
	"forest": ["open", "woods", "open"], "forest_edge": ["birds", "edge", "open"], "forest_deep": ["wood", "deep", "open"], "forest_dead": ["wood", "deep", "open"], "forest_portal": ["wood", "portal", "open"],
	"night": ["", "night", "open"], "mountain_pass": ["", "snow", "open"], "city_hill": ["city", "wind", "open"],
	"void": ["", "void", "void"],
	"city": ["city", "city", "street"], "city_refugees": ["city", "city", "street"], "city_guildhall": ["city", "tavern", "room"], "tavern": ["tavern", "tavern", "room"],
	"tavern_room": ["tavern", "hearth", "room"], "shop_nell": ["city", "hearth", "room"], "shop_ottla": ["city", "hearth", "room"], "shop_hob": ["city", "hearth", "room"], "cathedral": ["church", "church", "stone"], "war_council": ["city", "hearth", "stone"],
	"laby": ["labyrinth", "labyrinth", "stone"], "laby_cells": ["labyrinth", "cells", "stone"], "laby_prison": ["labyrinth", "cells", "stone"], "old_mine": ["mine", "mine", "stone"], "mine_gate": ["mine", "mine", "stone"],
	"deadwood_edge": ["front", "deep", "open"], "captains_camp": ["wood", "portal", "open"], "ashford_yard": ["battle", "burning", "open"], "ashford_fire": ["battle", "burning", "open"], "ashford": ["home", "edge", "open"], "knights_hall": ["city", "hearth", "stone"], "broken_gate": ["wood", "portal", "open"], "broken_gate_shut": ["birds", "edge", "open"], "captains_camp_shut": ["birds", "edge", "open"], "burned_fields": ["", "burnt", "open"], "long_field": ["front", "crows", "open"], "frontier_fort": ["front", "wind", "open"],
	"queens_fields": ["birds", "farm", "open"], "roadside_chapel": ["birds", "chapel", "open"], "stone_bridge": ["", "river", "open"],
	"raider_depot": ["front", "hearth", "open"], "border_camp": ["front", "hearth", "open"], "map": ["open", "wind", "open"], "title": ["home", "wind", "open"],
	"": ["open", "wind", "open"],
}

# what a painted effect sounds like: its family, or family_colour (the longest match wins)
const PIECES := {
	"drops": "", "smash": "swing_heavy", "crack": "stone", "stab": "stab",
	"split_gold": "gold_hit", "split_forge": "fire", "split_water": "water", "split_acid": "acid_hit", 
	"slash": "swing", "slash_demon": "swing_heavy", "thrust": "thrust", "claws": "claws",
	"burst_blood": "hit_flesh", "burst_demon": "hit_demon", "burst_violet": "hit_violet", "burst_gold": "gold_hit", "burst_forge": "fire", "burst_water": "water",
	"burst_leaf": "leaf_hit", "burst_blossom": "leaf_hit", "burst_acid": "acid_hit", "burst_steel": "steel", "burst_dust": "dust",
	"host": "", "drawn_in": "", "tremor": "", "brood_eyes": "", "rise_gold": "magic_gold", "rise_forge": "magic_forge", "rise_demon": "magic_demon", "rise_acid": "magic_acid",
	"rise_leaf": "magic_leaf", "rise_petal": "magic_petal", "rise_blossom": "magic_petal",
	"shell_gold": "magic_gold", "shell_stone": "ward_stone", "shell_leaf": "ward_leaf", "shell_water": "magic_water", "shell_steel": "ward_steel",
	"ring": "boom", "ring_gold": "gold_hit", "ring_water": "water", "ring_violet": "violet_hit", "cloud_ink": "magic_violet", "cloud_dust": "dust", "cloud_acid": "acid_hit",
	"comet": "fire", "comet_leaf": "magic_leaf", 
	"rain": "wave", "arrowfall": "arrow_rain", "arrow": "bow", "bolt": "bow", "pebble": "sling", "boulder": "swing_heavy", "daze": "", "flask": "sling",
	"stones": "rocks", "stones_front": "", "roots": "", "roots_front": "", "frost": "", "burst_frost": "", "winterbloom": "", "snowshell": "", "draught": "", "split_honey": "", "cloud_honey": "", "greenbloom": "",
	"flask_bang": "fire", "flask_back": "", "flask_front": "", "verse": "paper", "song_back": "", "song_front": "", "slabs_back": "rocks", "slabs_front": "",
	"dust_roll": "boom", "tide_back": "wave", "tide_front": "", "charm": "paper", "charm_fire": "fire", "lamp": "", "rune_": "", "pin_dirt": "", "venom_drops": "", "twocuts": "swing", "leaffall": "", "arrow_wind": "bow", "whirl": "", "splash": "", "dawnray": "", "sunrise_gold": "", "sunwall_gold": "", "motes_gold": "", "gather_gold": "", "burn_gold": "", "smite_gold": "", "lightcrack_gold": "", "tide_bolt": "", "tide_hit": "", "jagged": "", "scrabble": "", "paw": "", "talons": "", "fist_air": "", "fist_iron": "", "jabs": "", "grip": "", "empty_palm": "", "names": "", "cleave_long": "swing_heavy", "twin_cut": "swing", "black_cut": "swing_heavy", "aura_cut": "swing_heavy", "aura_nick": "", "moth_dust": "", "under": "", "wisp": "", "faces": "", "shot_leaf": "", "leafhit": "", "shot_blood": "swing", "shot_ink": "magic_violet", "splat_blood": "hit_flesh", "splat_violet": "hit_violet", "shout": "", "ripples": "", "waterball": "", "shield_glint": "", "pierce": "", "thorns": "", "snare": "", "guard_shield": "", "clang": "steel", "iron_": "ward_steel", "steam": "", "hoof_dust": "", "horn_hit": "boom", "through": "stab", "poison_cut": "stab", "sunbeam": "magic_gold", "calm_glow": "", "scutes": "", "leafcloak": "", "threadcut": "", "oilfire": "fire", "bubbles": "", "shot": "sling", "chips": "stone", "shatter": "rocks", "crater": "", "ofuda": "paper", "sealfire": "fire", "bind": "paper", "hush": "", "ripple": "", "beads": "", "bead_gold": "", "palm_gold": "",
}

# start of a monster's picture -> [voice, pitch]. Bigger ones speak lower.
# In a fight, the only demons with a voice are the Raid Captain and the Black Knight.
const OFTEN := {"captain": 0.4, "vorgath": 0.4, "knight": 0.4, "knight_aura": 0.4}      # how often a blow comes with their voice; everybody else rarely
const THROATS := {
	"imp": ["", 1.0], "horned_hound": ["", 1.0], "thrall": ["", 1.0], "war_goblin": ["", 1.0], "war_orc": ["", 1.0], "orc": ["", 1.0],
	"war_drummer": ["", 1.0], "war_cleaver": ["", 1.0], "war_ironclad": ["", 1.0], "yue": ["", 1.0], "monk": ["", 1.0], "war_ogre": ["", 1.0], "war_ogre_iron": ["", 1.0], "raid_captain": ["captain", 1.0], "vorgath": ["vorgath", 1.0], "nameless_knight": ["knight", 1.0], "dreg": ["slime", 1.0], "swallower": ["slime", 0.7],
	"gnaw_rat": ["", 1.0], "gnaw_mother": ["", 1.0], "lamp_moth": ["moth", 1.0], "snuffer": ["ghost", 0.9], "borrowed_face": ["ghost", 1.1],
	"hollow_face": ["ghost", 1.0], "weeper": ["ghost", 1.2], "unremembered": ["ghost", 0.75],
}

# what a skill sounds like as it begins, besides what its picture brings
const MOVES := {"Cackle": "laugh", "Howl": "howl", "War cry": "", "Rage": "", "Rise again": "", "Bad dream": "murmur", "Raise the banner": "",
	"Call the brood": "", "Stolen memories": "murmur", "Dread": "dread", "Aura barrier": ""}

# skill, item or "attack:<class>" -> [sound as it begins, sound as it lands]
const ACTS := {
	"Sworn Shield": ["shield_up", ""], "Shield bash": ["", "shield_bash"], "Rally": ["rally_call", ""],
	"Piercing bolt": ["pierce", "bolt_through"], "Sure aim": ["aim", "bolt_in"], "Pinning shot": ["crossbow", "bolt_in"],
	"Fire flask": ["sling", "glass_fire"], "Acid flask": ["sling", "glass_acid"], "Healing draught": ["sling", "draught"],
	"Dawnlight": ["holy_heal", ""], "Morning ward": ["holy_ward", ""], "Steady hearts": ["calm_heart", ""],
	"Twin Thorns": ["bows", "arrows_in"], "Falling Leaves": ["bow", "arrow_rain"], "Hand shot": ["bow", "arrow_steel"],
	"Binding Song": ["song", ""], "Cutting Verse": ["verse", "thread_cut"], "Snaring Chorus": ["chorus", ""],
	"Rising Roots": ["roots", ""], "Cloak of Leaves": ["leaf_cloak", ""], "Full Bloom": ["leaf_wind", ""],
	"Mountain Wall": ["", "wall_stone"], "Rockslide": ["", "rockslide"], "Dig in": ["", "dig_in"],
	"Stoneskin": ["stoneskin", ""], "Forge-fire": ["forge_heal", ""], "Hot iron": ["hot_iron", ""],
	"Hammerfall": ["", "hammerfall"], "Breaking rune": ["", "rune"], "Raised stone": ["", "stone_rise"],
	"Tide Thrust": ["", "tide_thrust"], "Into the shell": ["shell_close", ""], "Hook": ["", "hook"],
	"Dance of the Wave": ["tide_wave", ""], "Dance of the Undertow": ["undertow", ""], "Dance of Dusk Rain": ["rainfall", ""],
	"Poisoned cut": ["venom_drip", "venom_cut"], "From the wall": ["wall_drop", "venom_stab"], "Dust in the eyes": ["grit", ""],
	"Iron body": ["iron_body", ""], "Ox charge": ["ox_charge", "ram"], "Ox Breath": ["ox_steam", ""],
	"Silent cut": ["silent", "knife_deep"], "Twin knives": ["", "knives"], "Smoke Veil": ["smoke", ""],
	"Ram's Knock": ["spin", "knock"], "Mountain Stone": ["spin", "mountain_stone"], "Skipping stone": ["spin", ""],
	"Sealing charm": ["charm_seal", "fire"], "Burning charms": ["paper", "charm_burn"], "Quiet charm": ["charm_quiet", ""],
	"Show the Way": ["lamp_on", ""], "Lamp Oil": ["sling", "oil_fire"], "Grow Back": ["grow_back", ""], "attack:lamplighter": ["", "lamp_pole"],
	"Open Palm": ["", "palm_big"], "Lead the Flock": ["", "flock"], "Count the Breath": ["", "breath_out"], "attack:beadkeeper": ["", "palm"],
	"Swallow": ["", "slime_big"], "Wave": ["voice_slime", ""], "attack:swallower": ["", "slime_big"],
	"Long thrust": ["", "stab"], "Keep away!": ["", "stab"], "For Ashford!": ["shield_up", ""], "Great swing": ["", "slash"], "Split the iron": ["heave", "shield_bash"], "Come and get me!": ["shield_up", ""],
	"Shield of the Dawn": ["shield_up", ""], "Break the Iron": ["heave", "shield_bash"], "On Your Feet!": ["godwin_call", ""],
	"Dawnstrike": ["", "smite"], "Hail the Dawn": ["holy_dawn", ""], "Hold the line": ["holy_wall", ""],
	"Frost Sweep": ["", "frost"], "Frostbark": ["frostbark", ""], "Winter Bloom": ["winter_bloom", ""],
	"rations": ["eat", ""], "water": ["drink", ""], "medicine": ["bandage", ""], "antidote": ["drink", ""], "bandages": ["bandage", ""], "salts": ["bandage", ""], "tea": ["eat", ""],
	"attack:arbalister": ["crossbow", "bolt_in"], "attack:alchemist": ["sling", "glass_acid"], "attack:dawnpriest": ["holy_spark", ""],
	"attack:arcanist": ["string", ""], "attack:druid": ["leaf_arrow", "leaf_hit"], "attack:tidecaller": ["", "water"],
	"attack:forgepriest": ["", "fire"], "attack:talisman": ["paper", "fire"], "attack:slinger": ["sling", "stone"], "attack:runesmith": ["", "hammer"],
	"attack:oathsworn": ["", "slash"], "attack:godwin": ["", "slash"], "attack:rosamund": ["", "stab"], "attack:wystan": ["", "slash"], "attack:archer": ["bow", "arrow_in"], "attack:shieldbearer": ["", "shield_blow"], "attack:tidespear": ["", "stab"], "attack:stalker": ["", "gecko_stab"],
	"attack:ninja": ["", "knife"], "attack:monk": ["", "fist"], "attack:saintess": ["", "staff_dawn"], "attack:niamh": ["", "ice_cut"],
	# what a monster strikes with, and the great blow it has raised its weapon for
	"attack:hound": ["", "hound_rake"], "attack:thrall": ["", "thrall_nails"], "attack:goblin": ["", "jag_cut"], "attack:orc": ["", "orc_hammer"], "attack:ironclad": ["", "iron_hammer"], "attack:vorgath": ["heave", "iron_hammer"], "attack:cleaver": ["", "cleave"], "attack:drummer": ["", "club"],
	"attack:ogre": ["heave", "ogre_blow"], "attack:ironogre": ["heave", "iron_fist"], "attack:captain": ["", "captain_chop"], "attack:twinblade": ["", "twin_cleave"], "attack:knight": ["", "greatsword"], "attack:knight_aura": ["", "greatsword"], "attack:yue": ["", "palm"], "attack:dreg": ["", "hit_violet"], "attack:rat": ["", "rat_paw"],
	"attack:moth": ["moth_wings", ""], "attack:mother": ["", "talons"], "attack:face": ["", "pale_grab"], "attack:hollow": ["", "hollow_palm"], "attack:weeper": ["sob", ""], "attack:unremembered": ["arms_rise", "slime_big"],
	"rears:cleaver": ["blade_raise", ""], "rears:mother": ["voice_mother", ""],
	"heavy:cleaver": ["", "cleave_down"], "heavy:captain": ["", "captain_split"], "heavy:vorgath": ["heave", "ground_slam"], "heavy:mother": ["", "talons"],
	"Cling": ["", "grab"], "Dirty cut": ["", "knife_dirty"], "Filthy claws": ["", "rat_paw"], "Ground slam": ["heave", "ground_slam"], "Sweeping cut": ["", "greatsword"], "Aura wave": ["", "greatsword"], "Armour breaker": ["heave", "greatsword"], "Execute": ["blade_raise", ""], "Trophy hunter": ["blade_raise", ""], "Hammer fall": ["heave", "ground_slam"],
}
# the blow itself: heard with a skill that has no landing sound of its own
const BODILY := ["burst_blood", "burst_demon", "burst_violet"]
const SHOTS := {"crossbow": 0.25, "bow": 0.25, "bows": 0.25, "sling": 0.12}      # seconds until the arm lets go
const AIR := {
	"orc_hammer": "swing_heavy", "iron_hammer": "swing_heavy", "iron_fist": "swing_heavy", "captain_chop": "swing_heavy", "captain_split": "swing_heavy", "twin_cleave": "swing_heavy", "talons": "swing_heavy", "hound_rake": "swing", "thrall_nails": "swing", "rat_paw": "swing", "jag_cut": "swing", "gecko_stab": "swing", "pale_grab": "swing", "hollow_palm": "swing","lamp_pole": "swing_heavy", "ogre_blow": "swing_heavy", "club": "swing_heavy", "fist_big": "swing_heavy", "hammer": "swing_heavy", "cleave": "swing_heavy", "cleave_down": "swing_heavy", "greatsword": "swing_heavy", "claws_big": "swing_heavy",
	"shield_blow": "swing_heavy", "shield_bash": "swing_heavy", "slash": "swing", "glaive": "swing", "ice_cut": "swing", "palm": "swing", "palm_big": "swing_heavy", "knife": "swing", "knife_deep": "swing", "knife_dirty": "swing", "venom_cut": "swing", "venom_stab": "swing", "knives": "swing",
	"rockslide": "swing_heavy", "rune": "swing_heavy", "stab": "swing", "hook": "swing", "claws": "swing", "bite": "swing", "fist": "swing", "staff_dawn": "swing", "grab": "swing", "slime_big": "swing_heavy", "hit_violet": "swing",
	"arrow_in": "swing", "bolt_in": "swing", "arrows_in": "swing", "arrow_steel": "swing", "bolt_through": "swing", "thread_cut": "swing", "ram": "swing_heavy"}      # what is left of a blow that misses
const FALLING := 0.24                # seconds until somebody who goes down hits the ground
const PER_ACT := 2                  # sounds of one action
const STEP_GAP := 300               # ms between footsteps, however many people walk

# a picture (its start) -> [voice, pitch]: who sounds like which people
const TALKERS := {
	"": ["plain_m", 1.0], "niamh": ["air_f", 1.04], "saintess": ["plain_f", 0.95], "the_ledger": ["ledger", 1.0], "the_hour": ["hour", 1.0],
	"nameless_knight": ["helm", 1.0], "raid_captain": ["demon", 0.9], "vorgath": ["demon", 0.72], "war_": ["demon", 1.1], "unremembered": ["god", 1.3],
	"elder": ["plain_m", 0.84], "farmer": ["plain_f", 0.96], "weaver": ["plain_f", 0.84], "boy": ["plain_f", 1.36], "girl": ["plain_f", 1.5], "kid_": ["plain_f", 1.42],
	"blacksmith": ["plain_m", 0.88], "queen": ["plain_f", 0.88], "bishop": ["plain_f", 0.82], "guildmaster": ["plain_f", 0.9], "nell": ["plain_f", 1.08],
	"archmage": ["air_m", 0.86], "brunna": ["rough_f", 1.0], "innkeeper": ["growl_m", 0.86], "bodyguard": ["plain_m", 0.86],
	"woman": ["plain_f", 1.0], "man": ["plain_m", 1.0], "guard": ["plain_m", 0.98], "knight_captain": ["plain_m", 0.88], "knight_rowan": ["plain_m", 0.84], "knight_rosamund": ["plain_f", 1.02], "knight_wystan": ["plain_m", 1.04], "knight_maude": ["rough_f", 0.92], "knight_hamo": ["plain_m", 0.9], "knight_sabine": ["plain_f", 0.94], "knight_avice": ["plain_f", 1.06], "dawn_": ["plain_m", 0.92],
	"dwarf": ["rough_m", 1.0], "elf": ["air_m", 0.96], "deer": ["growl_m", 1.1], "rabbit": ["growl_f", 1.18], "frog": ["water_f", 1.0], "gecko": ["water_m", 1.08],
	"yue": ["growl_f", 1.0], "adv_boar": ["growl_m", 0.8], "adv_duellist": ["plain_f", 0.96], "adv_hunter": ["plain_f", 1.02], "adv_mercenary": ["plain_m", 0.92],
	"adv_scout": ["water_m", 1.0], "adv_tunneller": ["rough_m", 0.95],
}
const SPEECH := {"lowlander": "plain", "sylvan": "air", "mountain_dweller": "rough", "tideborn": "water", "beastfolk": "growl"}
const BUILDS := {"tidespear": 0.88, "monk": 0.86, "ninja": 1.16, "stalker": 1.1, "slinger": 1.05}      # big and small people of the same folk
const SLOW := {"god": [0.3, 26.0], "ledger": [0.36, 25.0], "hour": [0.4, 25.0], "helm": [0.16, 40.0], "demon": [0.13, 46.0]}      # seconds from syllable to syllable, letters a second
const GODS := ["ledger", "hour"]
const UNDER := {"hour": ["tick", 2]}      # goes on under what they say: every second syllable
const VOWELS := "aeiouy"
# Everybody else speaks in soft notes, an instrument for each people. All in A minor, like the music.
# Strings for humans, wind for elves, stone for dwarves, water for lizardfolk, wood for beastfolk.
const NOTES := {"plain": "note_lute", "air": "note_flute", "rough": "note_stone", "water": "note_drop", "growl": "note_block"}
# How they talk: the seconds from one note to the next, round and round. Everybody else is even.
const RHYTHM := {"rough": [0.36], "growl": [0.13, 0.13, 0.42]}
const EVEN := [0.22]
const FLAT := ["rough"]          # their voice hardly goes up and down
const EFFECTS_DB := -3.0        # blows sit in the music, not on top of it

static var _me: Node = null
static var log_on := false          # the test listens here
static var heard: Array = []
static var here := ""               # the scene we are in

var volumes := {"Music": 0.7, "Sounds": 0.8, "Voices": 0.7}
var _pool: Array = []
var _next := 0
var _made := {}                     # sound -> its versions
var _last := {}                     # sound -> the version heard last
var _when := {}                     # sound -> when (ms)
var _tracks := {"music": ["", null], "places": ["", null]}
var _duck: Tween
var _low: AudioEffectLowPassFilter
var _echo: AudioEffectReverb
var _fear := 0.0
var _beat := 0.0


########################################### Making #############################################

static func me() -> Node:
	if not is_instance_valid(_me):
		_me = load("res://scripts/core/sound.gd").new()
		_me.name = "Sound"
		_me.process_mode = Node.PROCESS_MODE_ALWAYS
		_me._build()
		Engine.get_main_loop().root.add_child.call_deferred(_me)
	return _me


func _build() -> void:
	for b in ["Music", "Places", "Effects", "UI", "Voices", "Talk"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	_low = AudioEffectLowPassFilter.new()
	_low.cutoff_hz = MUSIC_TOP
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), _low)
	var calm := AudioEffectEQ6.new()            # less rumble, and room in the middle for blows and talk
	for i in 6:                                 # 32, 100, 320, 1000, 3200, 10000 Hz
		calm.set_band_gain_db(i, [-9.0, -3.5, -1.0, -2.5, -4.0, -4.0][i])
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), calm)
	var even := AudioEffectCompressor.new()     # its loud passages stay near its quiet ones
	even.threshold = -34.0
	even.ratio = 2.5
	even.attack_us = 20000.0
	even.release_ms = 600.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), even)
	_echo = AudioEffectReverb.new()
	_echo.dry = 1.0
	_echo.damping = 0.75
	_echo.hipass = 0.15
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Effects"), _echo)
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Voices"), _echo)
	for b in ["Music", "Places"]:               # a heavy blow pushes the rest back for a moment
		var press := AudioEffectCompressor.new()
		press.sidechain = "Effects"
		press.threshold = -26.0
		press.ratio = 3.0
		press.attack_us = 4000.0
		press.release_ms = 260.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index(b), press)
	var glue := AudioEffectCompressor.new()     # everything through one gentle press: one world, not many files
	glue.threshold = -16.0
	glue.ratio = 2.0
	glue.attack_us = 12000.0
	glue.release_ms = 180.0
	AudioServer.add_bus_effect(0, glue)
	var limit := AudioEffectHardLimiter.new()
	limit.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limit)
	for i in VOICES:
		var p := AudioStreamPlayer2D.new()
		p.max_distance = 100000.0
		p.attenuation = 0.0
		p.panning_strength = 0.55
		add_child(p)
		_pool.append(p)
	for folder in ["sfx/", "skills/", "voices/"]:
		for f in ResourceLoader.list_directory(DIR + folder):
			var stem: String = f.get_basename()
			var n := stem.substr(0, stem.rfind("_"))
			if not _made.has(n):
				_made[n] = []
			_made[n].append(DIR + folder + f)
	for n in _made:
		_made[n].sort()
	var c := ConfigFile.new()
	if c.load(SETTINGS) == OK:
		for k in volumes:
			volumes[k] = clampf(float(c.get_value("sound", k, volumes[k])), 0.0, 1.0)
	_set_volumes()


func _exit_tree() -> void:
	if _me == self:
		_me = null


########################################### Sounds #############################################

# at_x: where on the 640 px wide screen it happens (below 0 = in the middle). db: louder or softer.
static func play(sound: String, at_x := -1.0, db := 0.0, pitch := 1.0, wait := 0.0) -> void:
	if sound != "":
		me()._play(sound, at_x, db, pitch, wait)


static func ui(sound: String) -> void:
	me()._play(sound, -2.0, 0.0, 1.0, 0.0)


func _play(sound: String, at_x: float, db: float, pitch: float, wait: float, which := -1) -> void:
	if not _made.has(sound):
		push_error("no such sound: " + sound)
		return
	if wait > 0.0 and is_inside_tree():
		get_tree().create_timer(wait, false).timeout.connect(_play.bind(sound, at_x, db, pitch, 0.0, which))
		return
	if log_on:
		heard.append(sound)
	var now := Time.get_ticks_msec()
	if which < 0 and now - _when.get(sound, -1000) < 45:      # the same blow on five people is one sound
		return
	_when[sound] = now
	if not is_inside_tree():
		return
	var all: Array = _made[sound]
	var i := randi() % all.size()
	if all.size() > 1 and i == _last.get(sound, -1):
		i = (i + 1) % all.size()
	if which >= 0:
		i = which % all.size()
	_last[sound] = i
	var p: AudioStreamPlayer2D = _pool[_next]
	for k in VOICES:                            # a free one, or else the oldest
		var q: AudioStreamPlayer2D = _pool[(_next + k) % VOICES]
		if not q.playing:
			p = q
			_next = (_next + k) % VOICES
			break
	_next = (_next + 1) % VOICES
	var full := get_viewport().get_visible_rect().size
	p.stream = load(all[i])
	p.bus = "Talk" if at_x < -3.5 else "Voices" if at_x < -2.5 else ("UI" if at_x < -1.5 else "Effects")
	p.position = Vector2(full.x * (0.5 if at_x < 0.0 else clampf(at_x / 640.0, 0.0, 1.0)), full.y / 2.0)
	p.volume_db = db + randf_range(-1.2, 0.6)
	p.pitch_scale = maxf(0.05, pitch * (randf_range(0.94, 1.06) if which < 0 else 1.0))
	p.play()


static func _longest(table: Dictionary, word: String) -> String:
	var best := ""
	for k in table:
		if word.begins_with(k) and k.length() > best.length():
			best = k
	return best


# The sound of a painted effect.
static func piece_sound(kind: String) -> String:
	return PIECES.get(_longest(PIECES, kind), "")


static func piece(kind: String, at_x: float) -> void:
	var sound := piece_sound(kind)
	if sound == "" or _left == 0:
		return
	if _act.is_empty() or (_act[1] == "" and BODILY.any(func(b): return kind.begins_with(b))):
		_left -= 1
		play(sound, at_x)


# what: a skill, an item or "attack:<class>". Without an entry the pictures speak for themselves.
static func act(what: String, at_x: float) -> void:
	_left = PER_ACT
	_act = ACTS.get(what, [MOVES[what], ""] if MOVES.has(what) else [])
	if not _act.is_empty():
		_left = 1
		play(_act[0], at_x, 0.0, 1.0, SHOTS.get(_act[0], 0.0))


static func landed(at_x: float, hit := true, iron := false) -> void:
	if iron:                            # the blow does little, whatever it was: only dull metal
		play("iron_skin", at_x)
		return
	if not _act.is_empty():
		play(_act[1] if hit else AIR.get(_act[1], _act[1]), at_x)


static func done() -> void:
	_act = []
	_left = -1


# How somebody sounds: [voice, pitch]. name: a little different for everyone.
static func talker(file: String, name_ := "") -> Array:
	var f := file.get_file().get_basename()
	var t: Array = TALKERS[_longest(TALKERS, f)]
	if "/roster/" in file:
		var cls := f.get_slice("_", 0)
		t = [SPEECH[Cfg.CLASSES[cls].race] + "_" + f.get_slice("_", 1), BUILDS.get(cls, 1.0)]
	return [t[0], t[1] * (0.96 + 0.08 * float(absi(name_.hash()) % 100) / 100.0)]


# One syllable. vowel: a letter of VOWELS. up: steps above or below their usual note. db: quieter as they go on.
static func say(t: Array, vowel: String, up: int, db: float) -> void:
	if t[0] in SLOW:
		me()._play("say_" + t[0], -3.0, db, t[1] * (1.0 + 0.035 * up), 0.0, VOWELS.find(vowel))
	else:
		me()._play(NOTES[t[0].get_slice("_", 0)], -4.0, db, 1.0, 0.0, clampi(usual(t) + up, 0, 14))


# The note somebody comes back to: men lower than women, children higher, elders lower.
static func usual(t: Array) -> int:
	return (4 if t[0].ends_with("_m") else 7) + roundi(6.0 * log(t[1]) / log(2.0))


# Somebody dies: only a body falling, no cry. big: a heavy one falls lower.
static func fall(at_x: float, big := false, file := "") -> void:
	var soft: bool = throat(file)[0] in ["slime", "ghost"]
	play("fall_big" if big else ("fall_soft" if soft else "fall"), at_x, 0.0, 1.0, FALLING)


static func throat(file: String) -> Array:
	return THROATS.get(_longest(THROATS, file.get_file()), ["", 1.0])


# A monster's voice. file: its picture.
static func voice(file: String, at_x: float, db := 0.0, pitch := 1.0) -> void:
	var t := throat(file)
	if t[0] != "":
		play("voice_" + t[0], at_x, db, t[1] * pitch)


# Something in the Abyss repeats somebody's voice: their own notes, too low and too slow.
static func whisper(file: String, name_: String) -> void:
	var t := talker(file, name_)
	if t[0] in SLOW:
		return
	for i in 3:
		me()._play(NOTES[t[0].get_slice("_", 0)], -4.0, -9.0 - 2.0 * i, 0.7, 0.34 * i, clampi(usual(t) - [0, 1, 3][i], 0, 14))


# One more foot comes down, after everybody has stopped.
static func late_step() -> void:
	play("step_stone", 90.0, -5.0, 0.86)


# One foot down: earth outside, stone in the city and below.
static func step(at_x: float) -> void:
	if Time.get_ticks_msec() - _stepped < STEP_GAP:
		return
	_stepped = Time.get_ticks_msec()
	var stone: bool = PLACES[_longest(PLACES, here)][2] in ["street", "room", "stone"] and here != "old_mine"
	play("step_stone" if stone else "step_earth", at_x, -4.0)


# Through a door (below ground there are none).
static func door() -> void:
	if not here.begins_with("laby"):
		play("door")


######################################## Places and Music ######################################

static func place(scene: String) -> void:
	here = scene
	var p: Array = PLACES[_longest(PLACES, scene)]
	var m := me()
	m._change("music", p[0])
	m._change("places", p[1])
	m._echo.room_size = ECHO[p[2]][0]
	m._echo.wet = ECHO[p[2]][1]


# The music of a battle: the black knight and the three bosses have their own.
const BOSSES := ["captain", "vorgath", "mother", "unremembered"]

static func battle_music(foes: Array, scene: String) -> String:
	if foes.has("knight") or foes.has("knight_aura"):
		return "knight"
	if foes.any(func(f): return BOSSES.has(f)):
		return "boss"
	return "deep" if scene.begins_with("laby") else "battle"


# Another music for the same place: a battle. "" = silence.
static func music(track: String) -> void:
	me()._change("music", track)


func _change(what: String, to: String) -> void:
	var now: Array = _tracks[what]
	if now[0] == to:
		return
	if not is_inside_tree():                    # asked for on the very first frame
		_change.call_deferred(what, to)
		return
	if now[1] != null:
		var old: AudioStreamPlayer = now[1]
		var out := create_tween()
		out.tween_property(old, "volume_db", -50.0, FADE).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
		out.tween_callback(old.queue_free)
	_tracks[what] = [to, null]
	if to == "":
		return
	var p := AudioStreamPlayer.new()
	var s: AudioStreamOggVorbis = load(DIR + what + "/" + to + ".ogg")
	s.loop = true
	p.stream = s
	p.bus = "Music" if what == "music" else "Places"
	p.volume_db = -40.0
	add_child(p)
	p.play()
	create_tween().tween_property(p, "volume_db", MUSIC_DB if what == "music" else PLACE_DB, FADE).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_tracks[what] = [to, p]


# The music makes room: a little under somebody's words, almost gone when someone dies.
static func hush(db: float, secs: float) -> void:
	var m := me()
	if not m.is_inside_tree():
		return
	if m._duck:
		m._duck.kill()
	m._duck = m.create_tween()
	m._duck.tween_method(m._lower, m._ducked, db, 0.12)
	m._duck.tween_interval(secs)
	m._duck.tween_method(m._lower, db, 0.0, 1.4)


var _ducked := 0.0
var _soft := 0.0
static var _act := []                # the sounds of the skill that is being done
static var _left := -1               # how many more sounds this action may make (-1 = no limit)
static var _stepped := 0             # when the last footstep was (ms)
var _fights := {}
var _hush: Tween
var _still := 0.0                    # the background, quieter (dB)
static var talking := false          # somebody speaks: the music steps back
static var awe := false              # a god speaks: the whole world does
var _awed := 0.0

func _lower(db: float) -> void:
	_ducked = db
	_set_volumes()


# A battle: no wind, rain or crowd behind it.
# who: the battle, since the next one can begin before the last one is gone.
static func fight(who: Node, on: bool) -> void:
	var m := me()
	if on:
		m._fights[who.get_instance_id()] = true
	else:
		m._fights.erase(who.get_instance_id())
	if m._hush:
		m._hush.kill()
	if m.is_inside_tree():
		m._hush = m.create_tween()
		m._hush.tween_method(func(v): m._still = v; m._set_volumes(), m._still, 0.0 if m._fights.is_empty() else -50.0, FADE)


# fear: 0 = calm, 1 = the worst.
static func mood(fear: float) -> void:
	me()._fear = clampf(fear, 0.0, 1.0)


# The War clan's drummer: two beats on his turn.
static func drummer() -> void:
	play("drum", 480.0, -4.0)
	play("drum", 480.0, -7.0, 1.0, 0.43)


func _process(dt: float) -> void:
	# Godot 4.7 can crash when a fading sound's old volume is thrown away while it is still being mixed (godot issue
	# 124217). Waiting here for the mixer once a frame keeps the two apart. Can go when the engine is fixed.
	AudioServer.lock()
	AudioServer.unlock()
	var soft := move_toward(_soft, -5.0 if talking else 0.0, dt * 9.0)
	var awed := move_toward(_awed, -11.0 if talking and awe else 0.0, dt * 14.0)
	if soft != _soft or awed != _awed:
		_soft = soft
		_awed = awed
		_set_volumes()
	var dull := smoothstep(0.35, 0.95, _fear)
	_low.cutoff_hz = lerpf(_low.cutoff_hz, lerpf(MUSIC_TOP, 900.0, sqrt(dull)), minf(1.0, dt * 1.5))
	if get_tree().paused:
		return
	if dull > 0.6:                              # only when it is really bad
		_beat -= dt
		if _beat <= 0.0:
			_beat = lerpf(1.9, 1.1, dull)
			_play("heart", -1.0, lerpf(-12.0, -4.0, dull), 1.0, 0.0)


########################################### Volume #############################################

static func volume(what: String, to := -1.0) -> float:
	var m := me()
	if to >= 0.0:
		m.volumes[what] = clampf(snappedf(to, 0.1), 0.0, 1.0)
		m._set_volumes()
		var c := ConfigFile.new()
		c.load(SETTINGS)
		for k in m.volumes:
			c.set_value("sound", k, m.volumes[k])
		c.save(SETTINGS)
	return m.volumes[what]


func _set_volumes() -> void:
	for b in {"Music": "Music", "Places": "Sounds", "Effects": "Sounds", "UI": "Sounds", "Voices": "Voices", "Talk": "Voices"}:
		var v: float = volumes[{"Music": "Music", "Voices": "Voices", "Talk": "Voices"}.get(b, "Sounds")]
		var i := AudioServer.get_bus_index(b)
		AudioServer.set_bus_mute(i, v < 0.05)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001)) + 3.0 + (_ducked + _soft if b == "Music" else (EFFECTS_DB if b == "Effects" else (_still + _awed if b == "Places" else 0.0))))
