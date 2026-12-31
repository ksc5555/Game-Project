extends RefCounted
# What everyone can do in battle besides Attack: three skills per class, and the numbers of the
# demons and guests. All numbers are first guesses (tune).
#
# SKILLS  cost  = Stamina, or the class's own pool if it has one (Mana, Faith, Qi)
#         icon  = file in assets/sprites/ui/icons
#         kind  = hit     strike one enemy            row   strike everyone in one enemy row
#                 all     strike every enemy          heal  mend one ally (self: only themselves)
#                 healall mend the whole party        guard take the blows meant for the others
#                 ward    harden one ally's skin      edge  one ally strikes harder
#                 calm    ease the whole party's stress
#                 lead    a friend gets another turn, at once
#         power = x normal damage (hits), or how much is mended, hardened or eased
#         hits, pierce (ignores armour), sure (never misses), anyrow (slips past the front row),
#         stun (chance to lose the next turn), poison (damage each turn, two turns),
#         mends (ward, edge: and mends this much),
#         weak (chance: strikes more softly for two turns; with brittle it is frost, and is called Brittle), bare (armour lost for two turns, and what is more than that is extra harm),
#         counter (answers blows, x normal damage),
#         lifts (wardall: x harm while hardened), soaks (the next blow does Rules.SOAKED harm), calms (edgeall: and eases this much stress),
#         cover = takes the blows meant for ONE friend until their next turn, raise = gets a fallen friend up (once a fight)
#         guards (ward: and takes the blows meant for the others)
#         beads = how many full beads it takes (beadkeeper), bead = more power for each full one; healall spends them all
#         deals = what kind of blow, if not the class's own (DEALS)
#         bleed, burn = chance to leave an open cut or to set them on fire (AFTER), seals (heal: closes cuts too)
#
# DEALS and BODY: a sword bites into bare flesh and slides off iron; a hammer does not care about iron.
#   Numbers: x harm. What is not listed is x1. An enemy without "body" is bare flesh. Broken armour is flesh too.

const DEALS := {"oathsworn": "cut", "godwin": "cut", "wystan": "cut", "rosamund": "pierce", "ninja": "cut", "niamh": "cut", "arbalister": "pierce", "archer": "pierce", "tidespear": "pierce", "stalker": "pierce",
	"runesmith": "blunt", "shieldbearer": "blunt", "monk": "blunt", "saintess": "blunt", "slinger": "stone", "lamplighter": "blunt", "beadkeeper": "blunt",
	"forgepriest": "fire", "talisman": "fire"}      # everyone else: magic
# What goes on hurting after the blow, every turn, as a part of the striker's strength. Any critical hit
# with something sharp leaves a cut. Armour and slime do not bleed; fire goes through armour.
#   bleeding ends with medicine, a bandage or Forge-fire; fire ends with water, medicine or by defending.
#   poison in our own people stays until it is cured (rules.gd FESTER); in monsters it lasts two turns.
const AFTER := {"cut": {"part": 0.25, "turns": 2}, "burn": {"part": 0.3, "turns": 2}}
# What a critical blow does besides (the party's only): iron cracks under something heavy, magic saps the arm.
const CRACK := {"bare": 4, "turns": 1}
const SAP := 1
const SHARP := ["goblin", "hound", "cleaver", "captain", "twinblade", "knight", "knight_aura", "rat", "mother"]     # monsters with blades, claws or teeth
const FIERY := {"forgepriest": 0.2, "talisman": 0.2}                       # their plain attack is fire: chance to burn
const HUNTS := {"imp": 0.25}          # their plain attack marks with blood: chance (rules.gd choose_foe)

const BODY := {
	"flesh": {"name": "Flesh", "cut": 1.25, "stone": 1.25},
	"armour": {"name": "Armour", "blunt": 1.25, "cut": 0.75, "stone": 0.75},
	"hide": {"name": "Hide", "pierce": 1.25, "fire": 1.25, "blunt": 0.75},
	"slime": {"name": "Slime", "magic": 1.25, "blunt": 1.25, "stone": 1.25, "pierce": 0.75},
}

const SKILLS := {
	"beadkeeper": [
		{"name": "Open Palm", "cost": 7, "kind": "hit", "icon": "fist", "power": 0.95, "bead": 0.17, "text": "A calm push. The more beads are full, the harder it hits."},
		{"name": "Lead the Flock", "cost": 9, "kind": "lead", "icon": "ail_again", "beads": 2, "text": "One friend gets another turn right away, and hits harder in it."},
		{"name": "Count the Breath", "cost": 10, "kind": "healall", "icon": "heart", "beads": 1, "power": 3, "bead": 4.0, "calms": 2, "text": "Spends every bead. The whole party heals and grows calmer."},
	],
	"lamplighter": [
		{"name": "Show the Way", "cost": 8, "kind": "show", "icon": "lantern", "text": "Turn the lantern on one enemy. Nobody misses it for two turns."},
		{"name": "Lamp Oil", "deals": "fire", "cost": 10, "kind": "hit", "icon": "fire", "power": 1.9, "burn": 0.75, "text": "Oil first, then the flame."},
		{"name": "Grow Back", "cost": 10, "kind": "heal", "self": true, "icon": "heart", "power": 28, "again": 9, "text": "Whatever is missing comes back. Only for himself."},
	],
	"oathsworn": [
		{"name": "Sworn Shield", "cost": 8, "kind": "guard", "icon": "shield", "text": "Take every blow meant for the others."},
		{"name": "Shield bash", "deals": "blunt", "cost": 9, "kind": "hit", "icon": "stun", "power": 0.8, "stun": 0.35, "text": "A blow with the shield. It may stun."},
		{"name": "Rally", "cost": 12, "kind": "edgeall", "icon": "sun", "calms": 11, "text": "Everyone grows calmer and strikes harder."},
	],
	"arbalister": [
		{"name": "Piercing bolt", "cost": 11, "kind": "hit", "icon": "crossbow", "power": 2.07, "pierce": true, "text": "One heavy bolt, straight through armour."},
		{"name": "Sure aim", "cost": 9, "kind": "hit", "icon": "arrows", "power": 1.25, "sure": true, "text": "Slow and careful. Never misses."},
		{"name": "Pinning shot", "cost": 8, "kind": "hit", "icon": "bone", "power": 0.9, "weak": 0.75, "stun": 0.40, "text": "A bolt through the foot: weaker blows, or none at all."},
	],
	"alchemist": [
		{"name": "Fire flask", "deals": "fire", "cost": 12, "kind": "all", "icon": "fire", "power": 0.64, "burn": 0.45, "text": "Burns every enemy, and may set them on fire."},
		{"name": "Acid flask", "cost": 9, "kind": "hit", "icon": "poison", "power": 1.1, "bare": 8, "text": "Eats armour. Everyone hits that enemy harder."},
		{"name": "Healing draught", "cost": 9, "kind": "heal", "icon": "medicine", "power": 24, "cures": ["poison"], "text": "Bitter, but it mends one ally and ends poison."},
	],
	"dawnpriest": [
		{"name": "Dawnlight", "cost": 9, "kind": "heal", "icon": "heart", "power": 30, "text": "Mends one ally."},
		{"name": "Morning ward", "cost": 9, "kind": "wardall", "icon": "shield", "power": 7, "text": "Morning light softens the blows on everyone."},
		{"name": "Steady hearts", "cost": 9, "kind": "calm", "icon": "sun", "power": 16, "text": "A prayer. Everyone grows calmer."},
	],
	"archer": [
		{"name": "Twin Thorns", "cost": 10, "kind": "hit", "icon": "arrows", "power": 0.9, "hits": 2, "text": "Two shots at one enemy."},
		{"name": "Falling Leaves", "cost": 13, "kind": "row", "icon": "arrows", "power": 0.85, "text": "Arrows fall on a whole enemy row."},
		{"name": "Hand shot", "cost": 8, "kind": "hit", "icon": "bone", "power": 0.8, "weak": 0.9, "text": "Hits the hand that holds the weapon."},
	],
	"arcanist": [
		{"name": "Binding Song", "cost": 8, "kind": "hit", "icon": "book", "power": 0.8, "stun": 0.58, "text": "A low song ties an enemy up: it may lose its turn."},
		{"name": "Cutting Verse", "cost": 13, "kind": "hit", "icon": "sword", "power": 1.6, "pierce": true, "text": "One sharp verse, and the threads cut through armour."},
		{"name": "Snaring Chorus", "cost": 14, "kind": "row", "icon": "stun", "power": 0.5, "stun": 0.27, "text": "The song's threads trip a whole enemy row."},
	],
	"druid": [
		{"name": "Rising Roots", "cost": 12, "kind": "all", "icon": "staff", "power": 0.45, "weak": 0.6, "text": "Roots seize every enemy. They strike more softly."},
		{"name": "Cloak of Leaves", "cost": 9, "kind": "ward", "icon": "shield", "power": 6, "mends": 16, "text": "Leaves wrap one ally: wounds close, and blows land more softly."},
		{"name": "Full Bloom", "cost": 13, "kind": "healall", "icon": "heart", "power": 8, "again": 4, "text": "Mends the whole party now, and a little more each turn."},
	],
	"shieldbearer": [
		{"name": "Mountain Wall", "cost": 7, "kind": "guard", "icon": "shield", "counter": 0.5, "text": "Take every blow meant for the others, and hit back."},
		{"name": "Rockslide", "cost": 10, "kind": "hit", "icon": "stun", "power": 1.0, "stun": 0.15, "text": "The whole shield, at once. It may stun."},
		{"name": "Dig in", "cost": 7, "kind": "ward", "icon": "stone", "power": 6, "self": true, "text": "Heels down. Blows hardly land."},
	],
	"forgepriest": [
		{"name": "Stoneskin", "cost": 11, "kind": "wardall", "icon": "stone", "power": 6, "lifts": 1.1, "text": "Everyone's skin turns hard as stone, and they hit harder."},
		{"name": "Forge-fire", "cost": 10, "kind": "heal", "icon": "fire", "power": 24, "seals": true, "text": "Seals the wounds of one ally, and stops bleeding."},
		{"name": "Hot iron", "cost": 11, "kind": "edgeall", "icon": "hammer", "text": "Blesses every weapon: the whole party strikes harder."},
	],
	"runesmith": [
		{"name": "Hammerfall", "cost": 12, "kind": "hit", "icon": "hammer", "power": 1.7, "text": "One enormous blow."},
		{"name": "Breaking rune", "cost": 9, "kind": "hit", "icon": "bone", "power": 1.0, "bare": 7, "text": "Cracks armour. Everyone hits that enemy harder."},
		{"name": "Raised stone", "cost": 13, "kind": "row", "icon": "stone", "power": 0.8, "stun": 0.2, "text": "The ground hits a whole enemy row. It may stun."},
	],
	"tidespear": [
		{"name": "Tide Thrust", "cost": 12, "kind": "row", "icon": "spear", "power": 0.75, "stun": 0.15, "text": "Runs through a whole enemy row. It may knock them down."},
		{"name": "Into the shell", "cost": 11, "kind": "guard", "icon": "shield", "text": "Take every blow meant for the others."},
		{"name": "Hook", "cost": 9, "kind": "hit", "icon": "glaive", "power": 2.4, "anyrow": true, "weak": 0.5, "bleed": 0.5, "text": "Reaches past the front row and wounds."},
	],
	"tidecaller": [
		{"name": "Dance of the Wave", "cost": 12, "kind": "row", "icon": "wave", "power": 0.85, "soaks": true, "text": "Water crashes over an enemy row. The next blow hurts them more."},
		{"name": "Dance of the Undertow", "cost": 10, "kind": "hit", "icon": "wave", "power": 1.15, "stun": 0.6, "text": "A pulling step drags one enemy off its feet."},
		{"name": "Dance of Dusk Rain", "cost": 14, "kind": "all", "icon": "water", "power": 0.8, "soaks": true, "text": "Cold rain falls on every enemy. The next blow hurts them more."},
	],
	"stalker": [
		{"name": "Poisoned cut", "deals": "cut", "cost": 8, "kind": "hit", "icon": "poison", "power": 1.0, "poison": 7, "text": "A small cut. The poison does the rest."},
		{"name": "From the wall", "cost": 11, "kind": "hit", "icon": "daggers", "power": 1.35, "poison": 3, "anyrow": true, "text": "Drops behind the front row. Leaves a little poison."},
		{"name": "Dust in the eyes", "deals": "magic", "cost": 9, "kind": "row", "icon": "stun", "power": 0.3, "weak": 0.85, "text": "A whole row strikes more softly."},
	],
	"monk": [
		{"name": "Iron body", "cost": 9, "kind": "guard", "icon": "stone", "counter": 0.85, "text": "Take the blows for others, and hit back."},
		{"name": "Ox charge", "cost": 11, "kind": "hit", "icon": "fist", "power": 1.5, "text": "Head down, and through."},
		{"name": "Ox Breath", "cost": 8, "kind": "ward", "icon": "moon", "power": 5, "self": true, "mends": 20, "text": "Breathe. Your wounds close, and blows land more softly."},
	],
	"ninja": [
		{"name": "Silent cut", "cost": 11, "kind": "hit", "icon": "daggers", "power": 1.6, "anyrow": true, "text": "Slip past the front row and strike hard."},
		{"name": "Twin knives", "cost": 9, "kind": "hit", "icon": "sword", "power": 0.8, "hits": 2, "bleed": 0.3, "text": "Two quick cuts at one enemy. It may bleed."},
		{"name": "Smoke Veil", "deals": "magic", "cost": 10, "kind": "all", "icon": "dread", "power": 0.25, "weak": 0.75, "text": "Every enemy strikes more softly."},
	],
	"slinger": [
		{"name": "Ram's Knock", "cost": 9, "kind": "hit", "icon": "stun", "power": 1.0, "stun": 0.5, "text": "A stone to the head. The enemy may lose its next turn."},
		{"name": "Mountain Stone", "cost": 11, "kind": "hit", "icon": "stone", "power": 1.9, "text": "The big one from the bottom of the bag."},
		{"name": "Skipping stone", "cost": 12, "kind": "row", "icon": "bone", "power": 1.0, "text": "Bounces along a whole enemy row."},
	],
	"talisman": [
		{"name": "Sealing charm", "cost": 9, "kind": "hit", "icon": "charm", "power": 1.0, "stun": 0.5, "burn": 0.5, "text": "A paper charm that burns and binds."},
		{"name": "Burning charms", "cost": 13, "kind": "all", "icon": "fire", "power": 0.65, "burn": 0.3, "text": "One for every enemy. They may catch fire."},
		{"name": "Quiet charm", "cost": 8, "kind": "calm", "icon": "moon", "power": 15, "text": "Everyone grows calmer."},
	],
	"godwin": [
		{"name": "Shield of the Dawn", "cost": 8, "kind": "cover", "icon": "shield", "counter": 0.6, "text": "Stand before one friend and take the blows meant for them."},
		{"name": "Break the Iron", "deals": "blunt", "cost": 9, "kind": "hit", "icon": "hammer", "power": 1.0, "bare": 7, "text": "A blow with the pommel. Armour breaks, and everyone hits harder."},
		{"name": "On Your Feet!", "cost": 10, "kind": "raise", "icon": "heart", "power": 24, "text": "Pull a fallen friend up again. Only once in a fight."},
	],
	"rosamund": [
		{"name": "Long thrust", "cost": 9, "kind": "hit", "icon": "spear", "power": 1.3, "text": "The spear goes in deep, where the armour is thin."},
		{"name": "Keep away!", "cost": 9, "kind": "hit", "icon": "spear", "power": 0.7, "weak": 0.8, "text": "She holds the enemy off. It will probably deal less damage."},
		{"name": "For Ashford!", "cost": 10, "kind": "calm", "icon": "heart", "power": 14, "text": "Everyone grows calmer."},
	],
	"wystan": [
		{"name": "Great swing", "cost": 11, "kind": "row", "icon": "sword", "power": 0.9, "text": "The battle axe sweeps through a whole enemy row."},
		{"name": "Split the iron", "deals": "blunt", "cost": 9, "kind": "hit", "icon": "hammer", "power": 1.0, "bare": 6, "text": "The back of the axe breaks armour."},
		{"name": "Come and get me!", "cost": 8, "kind": "guard", "icon": "shield", "text": "Take every blow meant for the others."},
	],
	"saintess": [
		{"name": "Dawnstrike", "deals": "magic", "cost": 10, "kind": "row", "icon": "sun", "power": 1.0, "text": "Holy light comes down on a whole enemy row."},
		{"name": "Hail the Dawn", "cost": 12, "kind": "healall", "icon": "sun", "power": 10, "text": "Her light mends the whole party."},
		{"name": "Hold the line", "cost": 8, "kind": "guard", "icon": "shield", "text": "Take every blow meant for the others."},
	],
	"niamh": [
		{"name": "Frost Sweep", "cost": 10, "kind": "row", "icon": "glaive", "power": 0.9, "weak": 0.5, "brittle": true, "text": "The glaive sweeps an enemy row with frost. Brittle enemies deal less damage."},
		{"name": "Frostbark", "cost": 10, "kind": "wardall", "icon": "frost", "power": 6, "text": "Frost hardens on everyone like bark. Blows land more softly."},
		{"name": "Winter Bloom", "cost": 8, "kind": "guard", "icon": "shield", "text": "Snow and frost bloom around her. She takes every blow meant for the others."},
	],
}

# What Attack looks like on its card.
const ATTACK_ICON := {"arbalister": "crossbow", "alchemist": "satchel", "dawnpriest": "sun", "archer": "arrows", "arcanist": "orb",
	"druid": "leaf", "forgepriest": "fire", "runesmith": "hammer", "tidespear": "spear", "rosamund": "spear", "tidecaller": "wave", "stalker": "daggers",
	"monk": "fist", "ninja": "daggers", "slinger": "stone", "talisman": "charm", "niamh": "glaive", "saintess": "sun", "lamplighter": "lantern", "beadkeeper": "fist"}

# From the pack in the middle of a fight (one each): health, stamina or magic, points off a need.
#   ends   the ailments it stops: poison, cut, burn, stun, mute (silenced), weak, dream
#   keeps  they cannot get those again in this fight       calms  calm given back
# Every ailment has its own cure; medicine mends, but it only slows poison.
const ITEMS := {
	"medicine": {"name": "Medicine", "icon": "medicine", "heal": 25, "ends": ["cut", "burn"], "text": "Heals 25. Gets the fallen up again."},
	"antidote": {"name": "Antidote", "icon": "antidote", "ends": ["poison"], "keeps": true, "text": "Cures poison, and keeps it away."},
	"bandages": {"name": "Bandage", "icon": "bandage", "heal": 6, "ends": ["cut"], "keeps": true, "text": "Stops bleeding and heals 6."},
	"salts":    {"name": "Salts", "icon": "salts", "ends": ["stun", "mute"], "keeps": true, "text": "Wakes the stunned and the silenced."},
	"tea":      {"name": "Herbs", "icon": "herbs", "ends": ["weak", "dream"], "keeps": true, "calms": 8, "text": "Ends weakness and bad dreams."},
	"rations":  {"name": "Ration", "icon": "bread", "heal": 10, "need": "hunger", "eases": 1.0, "text": "Heals 10. Eases hunger."},
	"water":    {"name": "Water", "icon": "water", "pool": 14, "ends": ["burn", "hunted"], "need": "thirst", "eases": 2.0, "text": "Gives 14 strength. Ends thirst, fire and blood marks."},
}

# stam = attack uses Strength; these fight with Intellect or Will instead
const STRIKES_WITH := {"oathsworn": "str", "shieldbearer": "str", "runesmith": "str", "tidespear": "str", "monk": "str",
	"arbalister": "dex", "archer": "dex", "stalker": "dex", "ninja": "dex", "slinger": "dex", "lamplighter": "dex", "beadkeeper": "wil"}      # all others: Intellect
# Chance of a foe to shake off a stun, poison, fire, a cut or weakness: strong bodies, and those who lead.
const STURDY := {"swallower": 0.2, "orc": 0.1, "cleaver": 0.1, "ironclad": 0.1, "twinblade": 0.1, "ogre": 0.1, "ironogre": 0.1, "captain": 0.4, "vorgath": 0.5, "mother": 0.4, "unremembered": 0.4, "knight": 0.4, "knight_aura": 0.4}
# What monsters can do besides striking: one skill each, two for a boss (a heavy blow, murmuring, a drum
# or borrowing counts as one). In FOES: "moves": {name: [on their turn number, then every so many turns]}.
# In one round only one monster does the same thing, so a pack of hounds does not howl six times.
#   kind  hit = a blow, front = a blow at the whole front row, scare = calm lost by everyone,
#         taunt = calm lost by one, edge = they strike harder themselves, edgeall = all of them do,
#         wind = a turn of warning, then a terrible blow at whoever is weakest, call = others join,
#         sweep = a blow at everybody, shell = less damage from every blow for a while,
#         rage = from now on two turns in every round (below: only under this part of their health; call has it, too),
#         forget = a blow, and that hero cannot use a skill on their next turn
const FOE_MOVES := {
	"cackle": {"name": "Cackle", "kind": "taunt", "calm": 7, "say": "The imp laughs at %s, and it does not stop."},
	"howl": {"name": "Howl", "kind": "scare", "calm": 2, "pack": 1, "say": "The hound howls. The more of them there are, the worse it sounds."},
	"cling": {"name": "Cling", "kind": "hit", "power": 0.7, "weak": 1.0, "say": "The thrall grabs at %s and tries to hold on."},
	"dirty_cut": {"name": "Dirty cut", "kind": "hit", "power": 0.8, "cut": 3, "say": "The goblin goes low, with a dirty cut at %s."},
	"war_cry": {"name": "War cry", "kind": "edge", "calm": 3, "say": "The orc roars. Its next blows will be harder."},
	"slam": {"name": "Ground slam", "kind": "front", "power": 0.55, "stun": 0.2, "say": "The ogre slams the ground under the whole front row."},
	"bad_dream": {"name": "Bad dream", "kind": "hit", "power": 0.6, "dream": 3, "say": "The dreg reaches for %s, whispering."},
	"filthy_bite": {"name": "Filthy claws", "kind": "hit", "power": 0.7, "poison": 2, "say": "The rat scratches %s with filthy claws."},
	# --- bosses
	"banner": {"name": "Raise the banner", "kind": "edgeall", "calm": 4, "say": "He raises the banner, and every demon strikes harder."},
	"execute": {"name": "Execute", "kind": "wind", "power": 2.3, "say": "He points his blade at %s. Defend, guard them, or stun him!"},
	"hammer_fall": {"name": "Hammer fall", "kind": "front", "power": 0.55, "stun": 0.15, "say": "The great hammer comes down in front of the whole front row."},
	"rise_again": {"name": "Rise again", "kind": "call", "who": "orc", "many": 2, "below": 0.85, "say": "Vorgath roars into the gate, and two of his orcs come out. While they stand, his skin is iron!"},
	"trophy": {"name": "Trophy hunter", "kind": "wind", "power": 2.2, "say": "He points his hammer at %s. Defend, guard them, or stun him!"},
	"rage": {"name": "Rage", "kind": "rage", "below": 0.5, "say": "Vorgath is hurt, and now he is angry. From now on, he strikes twice in every round!"},
	"swallow": {"name": "Swallow", "kind": "hit", "power": 0.9, "weak": 1.0, "say": "The slime closes over %s, up to the elbow."},
	"wave": {"name": "Wave", "kind": "taunt", "calm": 5, "say": "The arm waves at %s. It would be easier if it did not."},
	"brood": {"name": "Call the brood", "kind": "call", "who": "rat", "many": 2, "say": "The Gnaw-mother screams, and her young come running."},
	"forget": {"name": "Stolen memories", "kind": "forget", "power": 1.05, "calm": 3, "say": "It pulls the memories out of %s."},
	"dread": {"name": "Dread", "kind": "scare", "calm": 6, "say": "He only looks at you, and your courage runs out like water."},
	"aura_shell": {"name": "Aura barrier", "kind": "shell", "power": 9, "say": "Black Aura closes around him. Your blows hardly reach him."},
	"aura_break": {"name": "Armour breaker", "kind": "hit", "power": 1.1, "bare": 5, "say": "The Aura bites into the armour of %s and breaks it."},
	"aura_wave": {"name": "Aura wave", "kind": "sweep", "power": 0.45, "say": "The black Aura leaves his blade and cuts through everybody."},
	"sweep": {"name": "Sweeping cut", "kind": "front", "power": 0.5, "say": "The great sword sweeps through the whole front row."},
}

# What an enemy's ordinary blow is called on the name plate; "_heavy" = the great blow it raised its weapon for.
# What the line at the bottom says when they do it: "The rat" + this.
const BLOWS := {
	"oathsworn": "cuts at %s", "godwin": "cuts at %s", "rosamund": "thrusts the spear at %s", "wystan": "swings the axe at %s", "shieldbearer": "rams the shield into %s", "runesmith": "swings the hammer at %s", "arbalister": "shoots a bolt at %s", "archer": "shoots an arrow at %s",
	"slinger": "slings a stone at %s", "alchemist": "throws acid at %s", "dawnpriest": "calls sunlight down on %s", "druid": "sends sharp leaves at %s", "arcanist": "sings a sharp verse at %s",
	"talisman": "throws a burning charm at %s", "tidespear": "thrusts the spear at %s", "tidecaller": "throws water at %s", "stalker": "stabs at %s, twice", "ninja": "cuts at %s, twice",
	"monk": "punches %s", "beadkeeper": "pushes %s with an open palm", "lamplighter": "swings the lantern at %s", "saintess": "swings the staff at %s", "niamh": "cuts at %s with frost",
	"yue": "pushes %s with an open palm", "imp": "spits blood at %s", "hound": "rakes %s", "thrall": "claws at %s", "goblin": "cuts at %s", "orc": "swings the hammer at %s",
	"ironclad": "swings the iron hammer at %s", "cleaver": "chops at %s", "drummer": "hits %s with the back of the hand", "ogre": "stomps the ground under %s", "ironogre": "punches %s",
	"twinblade": "cuts at %s with both blades", "captain": "chops at %s", "vorgath": "swings the great hammer at %s", "knight": "cuts at %s", "knight_aura": "cuts at %s with black Aura", "dreg": "touches %s. It is cold",
	"swallower": "throws its whole weight at %s", "rat": "scratches %s", "snuffer": "spits darkness at %s", "moth": "blows dust at %s", "face": "grabs %s with a borrowed hand",
	"hollow": "lays an empty hand on %s", "weeper": "weeps over %s", "mother": "tears at %s", "unremembered": "drags %s down",
}
const STRIKES := {
	"oathsworn": "Sword cut", "godwin": "Captain's cut", "rosamund": "Spear thrust", "wystan": "Axe blow", "shieldbearer": "Shield blow", "runesmith": "Hammer blow", "arbalister": "Bolt", "archer": "Blossom arrow", "slinger": "Sling stone",
	"alchemist": "Acid splash", "dawnpriest": "Sunray", "druid": "Leaf shot", "arcanist": "Sung verse", "talisman": "Fire charm", "tidespear": "Spear thrust",
	"tidecaller": "Water ball", "stalker": "Knife stab", "ninja": "Crossing cuts", "monk": "Iron fist", "beadkeeper": "Palm strike", "lamplighter": "Lantern swing",
	"saintess": "Dawn staff", "niamh": "Frost cut",
	"imp": "Blood spit", "hound": "Rake", "thrall": "Clawing", "goblin": "Jagged cut", "orc": "Hammer blow", "ironclad": "Iron hammer",
	"cleaver": "Chop", "cleaver_heavy": "Splitting chop", "drummer": "Backhand", "ogre": "Stomp", "ironogre": "Heavy fist",
	"twinblade": "Twin chop", "captain": "Cleave", "captain_heavy": "Skullsplitter", "vorgath": "War hammer", "vorgath_heavy": "Trophy blow", "knight": "Black cut", "knight_heavy": "Execute", "knight_aura": "Aura cut", "yue": "Open palm",
	"dreg": "Cold touch", "swallower": "Body slam", "rat": "Scratch", "snuffer": "Spit darkness", "moth": "Wing dust", "face": "Borrowed hand", "hollow": "Empty hand",
	"weeper": "Sorrow", "mother": "Claws", "mother_heavy": "Crushing claws", "unremembered": "Hands from below",
}

# file = picture in the demons folder; row = where it likes to stand; melee demons only reach the front row
const FOES := {
	"yue": {"name": "Shi Yue", "file": "res://assets/sprites/characters/city/yue.png", "hp": 150, "atk": 20, "def": 1, "acc": 84, "eva": 5, "spd": 7, "row": "front", "reach": true},      # the duel at the guild
	"imp":    {"name": "Imp", "file": "imp", "looks": ["imp", "imp_b"], "hp": 18, "atk": 8, "def": 0, "acc": 84, "eva": 12, "spd": 9, "row": "back", "reach": true, "moves": {"cackle": [2, 3]}},
	"hound":  {"name": "Horned hound", "file": "horned_hound", "looks": ["horned_hound", "horned_hound_b", "horned_hound_c"], "hp": 24, "atk": 9, "def": 0, "acc": 86, "eva": 9, "spd": 10, "row": "front", "reach": false, "fear": 1, "moves": {"howl": [2, 3]}},
	"thrall": {"name": "Thrall", "file": "thrall_slave", "looks": ["thrall_slave", "thrall_slave_b"], "hp": 32, "atk": 9, "def": 0, "acc": 78, "eva": 2, "spd": 4, "row": "front", "reach": false, "fear": 1, "moves": {"cling": [2, 3]}},
	"goblin": {"name": "War goblin", "file": "war_goblin", "looks": ["war_goblin", "war_goblin_b"], "hp": 30, "atk": 10, "def": 1, "acc": 84, "eva": 7, "spd": 7, "row": "front", "reach": false, "fear": 1, "moves": {"dirty_cut": [2, 3]}},
	"ogre":   {"name": "War ogre", "body": "hide", "terror": true, "file": "war_ogre", "hp": 84, "atk": 16, "def": 3, "acc": 76, "eva": 0, "spd": 3, "row": "front", "reach": false, "fear": 4, "moves": {"slam": [2, 3]}},
	"ironogre": {"name": "Armoured ogre", "body": "armour", "terror": true, "file": "war_ogre_iron", "hp": 88, "atk": 16, "def": 7, "acc": 76, "eva": 0, "spd": 2, "row": "front", "reach": false, "fear": 4, "moves": {"slam": [2, 3]}},
	# more: extra health by how many of the company fight, where SCALE alone makes it too easy (or too hard).   harder: the same for the blows.
	# The black knight, twice: he can be beaten once. Then his Aura breaks out, and nobody wins that one ("fixed").
	"knight": {"name": "Black Knight", "body": "armour", "terror": true, "file": "nameless_knight", "hp": 150, "more": {1: 1.5, 2: 1.22, 3: 1.22, 4: 1.5}, "atk": 62, "def": 4, "acc": 86, "eva": 5, "spd": 8, "row": "front", "reach": true, "kneels": true, "winds": "grips his sword", "moves": {"dread": [1, 6], "sweep": [2, 2], "execute": [3, 4]}},
	"knight_aura": {"name": "Black Knight", "body": "armour", "terror": true, "file": "nameless_knight", "hp": 900, "atk": 20, "def": 10, "acc": 100, "eva": 12, "spd": 9, "row": "front", "reach": true, "grows": 24, "fixed": true, "aura": "knight", "moves": {"aura_shell": [1, 4], "aura_wave": [2, 3], "aura_break": [3, 3]}},
	"captain": {"name": "Baalzakar", "proper": true, "raises": "Baalzakar raises his blade. Defend, or stun him!", "body": "armour", "terror": true, "file": "raid_captain", "hp": 150, "more": {3: 0.55, 4: 0.8}, "harder": {3: 0.8}, "atk": 18, "def": 7, "acc": 84, "eva": 4, "spd": 7, "row": "front", "reach": false, "fear": 4, "moves": {"banner": [2, 5], "execute": [4, 5]}},
	# The General of the war demons: the last battle of Act 1. All iron, so hammers and magic hurt him most.
	# iron = x harm he takes as long as other demons stand beside him.
	"vorgath": {"name": "Vorgath", "proper": true, "iron": 0.5, "raises": "Vorgath lifts his hammer. Defend, or stun him!", "winds": "hammer raised", "body": "armour", "terror": true, "file": "vorgath", "hp": 240, "more": {1: 2.2, 2: 1.4, 3: 0.8, 4: 0.9}, "harder": {1: 1.6, 2: 1.15, 3: 0.85}, "atk": 19, "def": 7, "acc": 84, "eva": 0, "spd": 5, "row": "front", "reach": false, "fear": 4, "moves": {"rage": [1, 1], "rise_again": [2, 1], "trophy": [3, 4], "hammer_fall": [2, 3]}},
	# An orc with two cleavers, in furs, no iron.
	"twinblade": {"name": "Twin-blade orc", "body": "hide", "file": "raid_captain_b", "hp": 62, "atk": 14, "def": 3, "acc": 82, "eva": 2, "spd": 5, "row": "front", "reach": false, "fear": 2, "moves": {"war_cry": [2, 4]}},
	# The Abyss, floor 1: what leaks up from the Dreamer's sleep, and a rat that has gone wrong.
	"dreg":   {"name": "Dreg", "body": "slime", "file": "dreg", "looks": ["dreg", "dreg_b", "dreg_c", "dreg_d"], "hp": 22, "atk": 9, "def": 0, "acc": 82, "eva": 2, "spd": 4, "row": "front", "reach": false, "fear": 3, "moves": {"bad_dream": [2, 3]}},
	"swallower": {"name": "Swallower", "body": "slime", "file": "swallower", "hp": 184, "atk": 28, "def": 2, "acc": 84, "eva": 0, "spd": 4, "row": "front", "reach": false, "fear": 2, "moves": {"wave": [1, 4], "swallow": [2, 3]}},
	"rat":    {"name": "Gnaw-rat", "file": "gnaw_rat", "looks": ["gnaw_rat", "gnaw_rat_c", "gnaw_rat_d", "gnaw_rat_b"], "hp": 24, "atk": 12, "def": 0, "acc": 88, "eva": 10, "spd": 10, "row": "front", "reach": false, "moves": {"filthy_bite": [2, 3]}},
	"snuffer": {"name": "Snuffer", "body": "slime", "file": "snuffer", "looks": ["snuffer", "snuffer_b", "snuffer_c"], "hp": 28, "atk": 8, "def": 0, "acc": 90, "eva": 4, "spd": 6, "row": "back", "reach": true, "snuffs": true},
	"moth":   {"name": "Lamp-moth", "file": "lamp_moth", "looks": ["lamp_moth", "lamp_moth_b", "lamp_moth_c", "lamp_moth_d"], "hp": 16, "atk": 9, "def": 0, "acc": 86, "eva": 20, "spd": 12, "row": "back", "reach": true, "gnaws": 3},
	"face":   {"name": "Borrowed face", "body": "slime", "file": "borrowed_face", "looks": ["borrowed_face", "borrowed_face_b", "borrowed_face_c"], "hp": 46, "atk": 13, "def": 1, "acc": 84, "eva": 5, "spd": 6, "row": "front", "reach": true, "borrows": true, "fear": 2},
	"unremembered": {"name": "The Unremembered", "body": "slime", "terror": true, "file": "unremembered", "hp": 160, "atk": 19, "def": 1, "acc": 84, "eva": 0, "spd": 4, "row": "front", "reach": false, "murmurs": true, "fear": 3, "moves": {"forget": [2, 3]}},
	# heavy = she rears up for one turn and comes down on the next.
	"mother": {"name": "The Gnaw-mother", "filthy": 0.25, "body": "hide", "terror": true, "file": "gnaw_mother", "hp": 135, "atk": 16, "def": 1, "acc": 86, "eva": 4, "spd": 7, "row": "front", "reach": false, "heavy": 1.9, "rears": "The Gnaw-mother rears up. Defend, or stun her!", "moves": {"brood": [1, 1]}},
	# Floor 2: the same sleep, deeper down.
	"weeper": {"name": "Weeper", "body": "slime", "file": "weeper", "hp": 52, "atk": 11, "def": 1, "acc": 84, "eva": 0, "spd": 3, "row": "front", "reach": false, "murmurs": true, "fear": 2},
	"hollow": {"name": "Hollow face", "body": "slime", "file": "hollow_face", "looks": ["hollow_face", "hollow_face_b"], "hp": 58, "atk": 15, "def": 1, "acc": 86, "eva": 8, "spd": 8, "row": "front", "reach": true, "borrows": true, "fear": 3},
	"orc":    {"name": "War orc", "body": "hide", "file": "war_orc", "looks": ["war_orc", "war_orc_b"], "hp": 58, "atk": 14, "def": 2, "acc": 80, "eva": 2, "spd": 5, "row": "front", "reach": false, "fear": 2, "moves": {"war_cry": [2, 4]}},
	# The War clan gives its best fighters iron. The first one stands at the fort.
	"ironclad": {"name": "Ironclad orc", "body": "armour", "file": "war_ironclad", "hp": 54, "atk": 14, "def": 6, "acc": 80, "eva": 0, "spd": 4, "row": "front", "reach": false, "fear": 2, "moves": {"war_cry": [2, 4]}},
	# fear = calm that every blow of theirs takes from whoever it hits.
	# drums = the others hit harder with every beat, until it falls. heavy = one turn to raise the blade, the next to bring it down.
	"drummer": {"name": "War drummer", "body": "hide", "file": "war_drummer", "hp": 44, "atk": 10, "def": 1, "acc": 80, "eva": 2, "spd": 6, "row": "back", "reach": true, "drums": true},
	"cleaver": {"name": "Orc cleaver", "body": "hide", "file": "war_cleaver", "hp": 62, "atk": 13, "def": 3, "acc": 84, "eva": 0, "spd": 4, "row": "front", "reach": false, "fear": 3, "heavy": 2.0},
}


# Which picture each foe of a fight wears: two of a kind never look the same, and places differ.
static func looks(ids: Array, place: String) -> Array:
	var seen := {}
	return ids.map(func(id):
		var list: Array = FOES[id].get("looks", [FOES[id].file])
		seen[id] = int(seen.get(id, -1)) + 1
		return list[(posmod(place.hash(), 7) + seen[id]) % list.size()])

# Demons' health and damage by how many of the company fight (guests do not count), so the
# prologue can be won alone and still bites with a full party.
const SCALE := {1: 0.45, 2: 0.95, 3: 1.5, 4: 1.8, 5: 2.05}

# On the war map nobody like Niamh stands beside them, so the demons there are weaker by this much.
const MAP_EASE := 0.855              # a place of level 1; growth.gd toughness() adds the rest
# The prologue: the first fights anybody plays, one wave after another without a real rest.
const PROLOGUE_EASE := 0.85

# People who fight beside the party for a while.
const GUESTS := {
	"feldor": {"name": "Anurak", "cls": "lamplighter", "file": "res://assets/sprites/characters/city/adv_scout_a.png",
		"hp": 44, "atk": 11, "def": 1, "acc": 90, "eva": 8, "spd": 6, "stamina": 44, "row": "back", "reach": true,
		"grows": {"hp": 5.0, "atk": 1.2, "def": 0.3, "stamina": 1.5}},
	"tomas": {"name": "Tekle", "cls": "shieldbearer", "file": "res://assets/sprites/characters/roster/shieldbearer_m.png",
		"hp": 72, "atk": 10, "def": 4, "acc": 86, "eva": 2, "spd": 4, "stamina": 46, "row": "front", "reach": false,
		"grows": {"hp": 7.0, "atk": 1.0, "def": 0.5, "stamina": 1.5}},
	"saintess": {"name": "The Dawnlit Staff", "cls": "saintess", "file": "res://assets/sprites/characters/story/saintess.png",
		"hp": 84, "atk": 9, "def": 3, "acc": 92, "eva": 6, "spd": 7, "stamina": 42, "row": "front", "reach": true,
		"grows": {"hp": 7.0, "atk": 1.25, "def": 0.5, "spd": 0.25, "stamina": 2.0}},      # with every level of the company
	"godwin": {"name": "Captain Godwin", "cls": "godwin", "file": "res://assets/sprites/characters/city/dawn_captain.png",
		"hp": 78, "atk": 10, "def": 4, "acc": 88, "eva": 3, "spd": 5, "stamina": 44, "row": "front", "reach": false,
		"grows": {"hp": 7.0, "atk": 1.1, "def": 0.5, "stamina": 1.5}},
	"rosamund": {"name": "Dame Rosamund", "cls": "rosamund", "file": "res://assets/sprites/characters/city/knight_rosamund.png",
		"hp": 66, "atk": 12, "def": 3, "acc": 92, "eva": 7, "spd": 7, "stamina": 44, "row": "front", "reach": true,
		"grows": {"hp": 6.0, "atk": 1.2, "def": 0.4, "stamina": 1.5}},
	"wystan": {"name": "Sir Wystan", "cls": "wystan", "file": "res://assets/sprites/characters/city/knight_wystan.png",
		"hp": 74, "atk": 12, "def": 3, "acc": 86, "eva": 4, "spd": 5, "stamina": 44, "row": "front", "reach": false,
		"grows": {"hp": 6.5, "atk": 1.2, "def": 0.4, "stamina": 1.5}},
	"niamh": {"name": "Niamh", "cls": "niamh", "file": "res://assets/sprites/characters/story/niamh_prologue.png",
		"hp": 48, "atk": 12, "def": 2, "acc": 88, "eva": 10, "spd": 9, "stamina": 44, "row": "front", "reach": true,
		"grows": {"hp": 6.0, "atk": 1.2, "def": 0.5, "spd": 0.15, "stamina": 2.0}},      # with every level of the company: she is always about as strong as they are
}
