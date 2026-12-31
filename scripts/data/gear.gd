extends RefCounted
# Equipment (GDD A.1 to A.3). Everybody has four slots, and nothing worn ever shows on the sprite:
#   weapon    the class's own; it is never swapped, only improved at the smithy (+0 to +3)
#   armour    one set, no heavier than the class can carry; "" = what they set out in
#   t1, t2    two trinkets
# What nobody wears lies in company.stash (item ids). Demon iron (company.iron) feeds the smithy.
#
# Every item:  name  slot  rank  price (0 = never sold)  icon  text  and what it adds:
#   str end dex int wil lck                  attributes, never more than 2 in all; everything worked out from them follows
#   hp stamina magic mind                    straight onto the maximum
#   atk acc eva spd crit                     straight onto the value in battle
#   soak       (armour) defence, instead of the weight's own       weight   light, medium, heavy
#   calm       share of stress that never arrives                  light    squares a torch burns longer

const Cfg = preload("res://scripts/core/cfg.gd")

const RANKS := ["Plain", "Fine", "Rare", "Relic"]
const RANK_COL := [Color(0.80, 0.76, 0.68), Color(0.52, 0.72, 0.50), Color(0.88, 0.70, 0.36), Color(0.70, 0.54, 0.92)]
const ITEMS := {
	# --- armour, light
	"quilted": {"name": "Quilted coat", "slot": "armour", "weight": "light", "soak": 2, "hp": 4, "rank": 0, "price": 21, "text": "This is three layers of old blanket. It is better than it looks."},
	"nightcloth": {"name": "Nightcloth cloak", "slot": "armour", "weight": "light", "soak": 1, "eva": 5, "spd": 1, "rank": 1, "price": 44, "text": "It is worn under the clothes, and it makes no sound at all."},
	"lining": {"name": "Warded lining", "slot": "armour", "weight": "light", "soak": 2, "magic": 8, "mind": 6, "rank": 1, "price": 48, "text": "Prayers are stitched inside, where nobody can see them."},
	"forty_one": {"name": "Coat of the forty-one", "slot": "armour", "weight": "light", "soak": 4, "hp": 8, "mind": 8, "wil": 1, "rank": 3, "price": 0, "text": "There are forty-one names inside the collar. The ink of the last one is still wet."},
	# --- armour, medium
	"leather": {"name": "Boiled leather", "slot": "armour", "weight": "medium", "soak": 3, "hp": 5, "rank": 0, "price": 25, "text": "It is stiff and honest, and it smells of the tannery."},
	"brigandine": {"name": "Scout's brigandine", "slot": "armour", "weight": "medium", "soak": 4, "dex": 1, "rank": 1, "price": 55, "text": "Small steel plates are sewn between two layers of cloth."},
	# --- armour, heavy
	"mail": {"name": "Riveted mail", "slot": "armour", "weight": "heavy", "soak": 4, "hp": 6, "rank": 0, "price": 32, "text": "Every ring was closed by hand. Almaz checks each one."},
	"plate": {"name": "Hold plate", "slot": "armour", "weight": "heavy", "soak": 6, "hp": 8, "spd": -1, "rank": 1, "price": 69, "text": "It was made to guard the gates of the mountain holds. It is slow, and very hard to argue with."},
	"bronze": {"name": "Old king's bronze", "slot": "armour", "weight": "heavy", "soak": 6, "hp": 6, "wil": 1, "rank": 2, "price": 0, "text": "Nobody remembers the king, but the bronze does."},
	# --- the good things: only the stronger demons of the east carry them
	"vestment": {"name": "Dawnlit vestment", "slot": "armour", "weight": "light", "soak": 4, "hp": 8, "magic": 10, "int": 1, "rank": 2, "price": 0, "text": "A priest wore this to the front. It still smells of candles."},
	"frontier": {"name": "Frontier coat", "slot": "armour", "weight": "medium", "soak": 6, "hp": 10, "dex": 1, "rank": 2, "price": 0, "text": "It has been mended so often that it is mostly mends. They all held."},
	"siege": {"name": "Siege plate", "slot": "armour", "weight": "heavy", "soak": 8, "hp": 12, "str": 1, "spd": -1, "rank": 2, "price": 0, "text": "It was made for whoever goes through the gate first."},
	# --- trinkets
	"drumskin": {"name": "Drum-hide band", "slot": "trinket", "str": 1, "end": 1, "hp": 4, "rank": 2, "price": 0, "text": "It was cut from a war drum. You can still feel the beat."},
	"arrowhead": {"name": "Old hunter's arrowhead", "slot": "trinket", "dex": 1, "acc": 3, "crit": 3, "rank": 2, "price": 0, "text": "It has been used many times, and it was always found again."},
	"starglass": {"name": "Star-glass shard", "slot": "trinket", "int": 2, "magic": 8, "rank": 2, "price": 0, "text": "It is cold, clear and older than the kingdom."},
	"horn": {"name": "Baalzakar's horn", "slot": "trinket", "atk": 2, "hp": 12, "rank": 3, "price": 0, "text": "Nobody will ever blow it again."},
	"tusks": {"name": "Tusk necklace", "slot": "trinket", "str": 1, "hp": 3, "rank": 0, "price": 30, "text": "The boar did not give them up easily."},
	"ox_heart": {"name": "Ox-heart amulet", "slot": "trinket", "end": 1, "hp": 4, "rank": 0, "price": 32, "text": "It beats a little when your own heart does not."},
	"feather": {"name": "Hawk feather", "slot": "trinket", "dex": 1, "acc": 2, "rank": 0, "price": 30, "text": "It is tied so that it always points into the wind."},
	"lens": {"name": "Scholar's lens", "slot": "trinket", "int": 1, "magic": 3, "rank": 0, "price": 30, "text": "It was scratched by someone who read too close to the fire."},
	"beads": {"name": "Prayer beads", "slot": "trinket", "wil": 1, "mind": 4, "rank": 0, "price": 30, "text": "They are worn smooth. One bead is missing, and it is always the one you need."},
	"coin": {"name": "Bent coin", "slot": "trinket", "lck": 2, "crit": 3, "rank": 1, "price": 41, "text": "It stopped an arrow once. You can ask its last owner, but not the one before."},
	"brooch": {"name": "Moth-wing brooch", "slot": "trinket", "eva": 4, "acc": 3, "rank": 1, "price": 41, "text": "Its dust comes off on your fingers and never seems to run out."},
	"salt": {"name": "Pouch of salt", "slot": "trinket", "stamina": 10, "rank": 0, "price": 23, "text": "Put some under your tongue on the long climbs."},
	"string": {"name": "Red string", "slot": "trinket", "hp": 10, "rank": 1, "price": 39, "text": "It was tied by somebody who wants you to come back."},
	"lantern": {"name": "Delver's lantern", "slot": "trinket", "light": 6, "acc": 2, "rank": 2, "price": 0, "text": "A torch burns longer behind this glass."},
	"halo": {"name": "Bent halo", "slot": "trinket", "calm": 0.3, "wil": 1, "rank": 2, "price": 0, "text": "It must have come off a statue. Surely it came off a statue."},
	# --- only the Abyss has these: the Gnaw-mother's, and the chests of floor 2
	"tooth": {"name": "Gnaw-mother's tooth", "slot": "trinket", "atk": 2, "crit": 4, "rank": 3, "price": 0, "text": "It is as long as a finger. Rats go quiet when they see it."},
	"shackle": {"name": "Open shackle", "slot": "trinket", "end": 1, "wil": 1, "hp": 6, "rank": 2, "price": 0, "text": "Somebody got out of it. There is no mark of a file or a key."},
	"tally": {"name": "Prisoner's tally", "slot": "trinket", "int": 1, "wil": 1, "atk": 1, "magic": 8, "rank": 2, "price": 0, "text": "There is one bead for every day. It is a very long string."},
	"warden": {"name": "Warden's coat", "slot": "armour", "weight": "medium", "soak": 6, "hp": 12, "mind": 8, "rank": 2, "price": 0, "text": "The buttons all have a lock on them. The keys are not in the pockets."},
	"ring": {"name": "Someone's ring", "slot": "trinket", "str": 1, "end": 1, "dex": 1, "int": 1, "wil": 1, "lck": 1, "rank": 3, "price": 0, "text": "It fits everyone who tries it on. There is a name inside, and you nearly know it."},
}
const SLOTS := ["weapon", "armour", "t1", "t2"]
const SLOT_NAMES := {"weapon": "Weapon", "armour": "Armour", "t1": "Trinket", "t2": "Trinket"}
const WEIGHTS := ["light", "medium", "heavy"]
const NONE := {"weapon": 0, "armour": "", "t1": "", "t2": ""}
const WEAPONS := {"oathsworn": ["Arming sword", "sword"], "arbalister": ["Crossbow", "crossbow"], "alchemist": ["Thrown flasks", "flask"], "dawnpriest": ["Dawn staff", "staff"],
	"archer": ["Longbow", "bow"], "arcanist": ["Amber orb", "orb"], "druid": ["Crook staff", "staff"], "shieldbearer": ["Rune shield", "shield"], "forgepriest": ["Hammer staff", "hammer"],
	"runesmith": ["Great warhammer", "hammer"], "tidespear": ["Long spear", "spear"], "tidecaller": ["Charm staff", "staff"], "stalker": ["Wavy kris", "kris"], "monk": ["Hand wraps", "gloves"],
	"ninja": ["Twin knives", "daggers"], "slinger": ["Sling", "sling"], "talisman": ["Ink brush", "brush"],
	"lamplighter": ["Lantern pole", "staff"], "beadkeeper": ["Prayer beads", "g_beads"]}
const CLOTHES := {"light": ["Travel clothes", "quilted"], "medium": ["Worn leather", "leather"], "heavy": ["Old mail", "mail"]}

# --- the smithy
const STOCK := ["quilted", "nightcloth", "lining", "leather", "brigandine", "mail", "plate", "tusks", "ox_heart", "feather", "lens", "beads", "salt"]
const STOCK_LATER := ["coin", "brooch", "string"]      # once the bridge is safe, traders come again
const BEST := 3
const COST := [[20, 1], [40, 3], [80, 6]]      # gold and demon iron for +1, +2, +3
const PER_LEVEL := 1.5              # attack for each level of the weapon
const SELL := 0.5

# --- what is found
const CHANCE := {"map": 0.35, "lab": 0.15}      # after a won fight, plus 5% for each level of the place above 1, plus 1% for each point of the party's best Luck above 5
const WEIGHT := [68.0, 29.0, 3.0, 0.0]          # plain, fine, rare, relic: near the city, ...
const WEIGHT_MID := [54.0, 38.0, 7.5, 0.5]     # ... from level 3 ...
const WEIGHT_EAST := [38.0, 45.0, 15.5, 1.5]    # ... and from level 5 on
const BOSS_PRIZE := "horn"          # only the Raid Captain has it
const DEEP := ["tooth", "shackle", "tally", "warden"]      # only from the Abyss
const WEIGHT_CHEST := [52.0, 38.0, 8.5, 1.5]
const IRON := {"goblin": 0.3, "orc": 1.0, "cleaver": 1.0, "drummer": 1.0, "ogre": 2.0, "ironogre": 3.0, "ironclad": 2.0, "captain": 3.0, "vorgath": 5.0, "twinblade": 1.0}      # demon iron on them; a part is a chance
const WORDS := {"str": "Strength", "end": "Endurance", "dex": "Dexterity", "int": "Intellect", "wil": "Will", "lck": "Luck", "hp": "Health", "stamina": "Stamina", "magic": "Mana, Faith or Qi",
	"mind": "Calm", "atk": "Attack", "acc": "Accuracy", "eva": "Dodge", "spd": "Speed", "crit": "Critical"}


####################################### On Somebody ##########################################

# Everything a person's equipment adds to one value.
static func plus(c, what: String) -> float:
	var v := 0.0
	for s in ["armour", "t1", "t2"]:
		if ITEMS.has(c.gear[s]):
			v += float(ITEMS[c.gear[s]].get(what, 0.0))
	if what == "atk":
		v += PER_LEVEL * int(c.gear.weapon)
	return v


static func soak(c) -> int:
	return int(ITEMS[c.gear.armour].soak) if ITEMS.has(c.gear.armour) else int(Cfg.ARMOUR[c.armour].soak)


static func weight(c) -> String:
	return str(ITEMS[c.gear.armour].weight) if ITEMS.has(c.gear.armour) else str(c.armour)


static func fits(c, slot: String, id: String) -> bool:
	if not ITEMS.has(id) or slot == "weapon":
		return false
	var it: Dictionary = ITEMS[id]
	if it.slot != ("armour" if slot == "armour" else "trinket"):
		return false
	return it.slot == "trinket" or WEIGHTS.find(it.weight) <= WEIGHTS.find(c.armour)


# Put something from the stash on ("" = take it off). What was worn goes back to the stash.
static func wear(company, c, slot: String, id: String) -> bool:
	if slot == "weapon" or (id != "" and (not id in company.stash or not fits(c, slot, id))):
		return false
	var was: String = c.gear[slot]
	if id != "":
		company.stash.erase(id)
	if was != "":
		company.stash.append(was)
	_change(c, slot, id)
	return true


# Health and the rest keep their share of the new maximum, so changing clothes never heals.
static func _change(c, slot: String, v) -> void:
	var pools := {"hp": c.max_hp(), "stamina": c.max_stamina(), "magic": c.max_magic(), "mind": c.max_mind()}
	c.gear[slot] = v
	var now := {"hp": c.max_hp(), "stamina": c.max_stamina(), "magic": c.max_magic(), "mind": c.max_mind()}
	for k in pools:
		var have := int(c.get(k))
		if have > 0 and pools[k] > 0:
			c.set(k, clampi(int(round(float(have) * now[k] / pools[k])), 1, now[k]))


# Someone leaves the party: what they wore stays with the company.
static func strip(company, c) -> void:
	for s in ["armour", "t1", "t2"]:
		wear(company, c, s, "")


# The numbers shown on the equipment screen; with slot and id: as they would be with that on.
static func sheet(c, slot := "", id = "") -> Dictionary:
	var was = c.gear.get(slot)
	if slot != "":
		c.gear[slot] = id
	var d := {"Health": c.max_hp()}
	d[c.magic_name() if c.magic_pool() != "" else "Stamina"] = c.max_magic() if c.magic_pool() != "" else c.max_stamina()
	d.merge({"Calm": c.max_mind(), "Attack": c.power(), "Defence": c.defence(), "Accuracy": c.accuracy(), "Dodge": c.evasion(), "Speed": c.speed(), "Critical": c.crit()})
	if slot != "":
		c.gear[slot] = was
	return d


# "+1 Endurance", "Defence 4" ... one line for each thing an item does.
static func effects(id: String) -> Array:
	var it: Dictionary = ITEMS[id]
	var out: Array = []
	if it.has("soak"):
		out.append("Defence %d" % it.soak)
	for k in WORDS:
		if it.has(k):
			out.append("%s%d %s" % ["+" if it[k] > 0 else "", it[k], WORDS[k]])
	if it.has("calm"):
		out.append("%d%% less fear" % int(it.calm * 100))
	if it.has("light"):
		out.append("Torches burn %d squares longer" % it.light)
	return out


static func weapon_name(c) -> String:
	return WEAPONS[c.cls][0] + (" +%d" % int(c.gear.weapon) if int(c.gear.weapon) > 0 else "")


static func worn_name(c, slot: String) -> String:
	if slot == "weapon":
		return weapon_name(c)
	if ITEMS.has(c.gear[slot]):
		return ITEMS[c.gear[slot]].name
	return CLOTHES[c.armour][0] if slot == "armour" else "Nothing"


static func worn_icon(c, slot: String) -> String:
	if slot == "weapon":
		return WEAPONS[c.cls][1]
	if ITEMS.has(c.gear[slot]):
		return "g_" + str(c.gear[slot])
	return "g_" + str(CLOTHES[c.armour][1]) if slot == "armour" else ""


######################################## The Smithy ##########################################

static func price(id: String) -> int:
	return int(ITEMS[id].price)


# What Almaz pays. Things nobody sells are worth more than she can say, so she guesses.
static func worth(id: String) -> int:
	return int(price(id) * SELL) if price(id) > 0 else [0, 20, 35, 60][int(ITEMS[id].rank)]


static func stock(company) -> Array:
	return STOCK + (STOCK_LATER if "bridge" in company.flags.get("map_won", []) else [])


static func buy(company, id: String) -> bool:
	if not id in stock(company) or company.gold < price(id):
		return false
	company.gold -= price(id)
	company.stash.append(id)
	return true


static func sell(company, id: String) -> bool:
	if not id in company.stash:
		return false
	company.stash.erase(id)
	company.gold += worth(id)
	return true


static func can_improve(company, c) -> bool:
	var n := int(c.gear.weapon)
	return n < BEST and company.gold >= COST[n][0] and company.iron >= COST[n][1]


static func improve(company, c) -> bool:
	if not can_improve(company, c):
		return false
	var n := int(c.gear.weapon)
	company.gold -= COST[n][0]
	company.iron -= COST[n][1]
	_change(c, "weapon", n + 1)
	return true


######################################### Finding ############################################

static func roll(rng: RandomNumberGenerator, weights: Array) -> String:
	var ids: Array = ITEMS.keys().filter(func(i): return weights[ITEMS[i].rank] > 0.0 and i != BOSS_PRIZE and not i in DEEP)
	var n := [0, 0, 0, 0]
	for i in ids:
		n[ITEMS[i].rank] += 1
	var all := 0.0
	for i in ids:
		all += weights[ITEMS[i].rank] / n[ITEMS[i].rank]
	var at := rng.randf() * all
	for i in ids:
		at -= weights[ITEMS[i].rank] / n[ITEMS[i].rank]
		if at <= 0.0:
			return i
	return ids[-1]


# After a won fight: an item id, or "".
static func drop(company, where: String, rng: RandomNumberGenerator, level := 1) -> String:
	var luck := 5
	for c in company.party.living():
		luck = maxi(luck, c.attr("lck"))
	return roll(rng, WEIGHT_EAST if level >= 5 else (WEIGHT_MID if level >= 3 else WEIGHT)) if rng.randf() < float(CHANCE[where]) + 0.05 * (level - 1) + 0.01 * (luck - 5) else ""


static func iron_on(foes: Array, rng: RandomNumberGenerator) -> int:
	var n := 0
	for f in foes:
		var v: float = IRON.get(f, 0.0)
		n += int(v) + (1 if rng.randf() < v - int(v) else 0)
	return n


# How many squares longer a torch burns for this party (the best lantern counts).
static func light(company) -> int:
	var v := 0
	for c in company.party.living():
		v = maxi(v, int(plus(c, "light")))
	return v
