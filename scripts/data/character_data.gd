extends RefCounted
# One named person in the company (GDD 3, 4.2, 5, 10.2 CharacterData): the leader, a founding
# companion, a recruit. The same object serves the war and the Abyss, so everything that has to
# persist between runs lives here: attributes, current Health / Stamina / magic / Mind,
# body-part injuries, Corruption, tier, alive / dead / ash.
#
# Maximums are never stored: max_hp(), max_mind() ... are worked out from the attributes,
# the class, the race and current injuries every time, so a cathedral mending an arm or a
# head wound changes them at once. Party-wide needs (hunger, thirst, tiredness) live in
# party_state.gd, because the GDD tracks them for the whole party (5.1).
#
# make(...) builds a new character; to_dict() / from_dict() are the save format.

const Cfg = preload("res://scripts/core/cfg.gd")

var id := ""                 # unique in the company (e.g. "leader", "bertram", "r3")
var name := ""
var race := "human"
var cls := "warrior"
var kit := "sword"           # gear set (Cfg.KITS); decides weapon, armour and sprite sheet
var sex := "m"
var preset := "light"        # appearance preset (skin and hair colour)
var origin := ""             # what they were before the fall ("Village guard")
var is_leader := false
var tier := "blooded"
var gift := ""               # humans: the attribute that got the free point
var attrs := {}              # rolled/assigned attributes (race and class already added)
var hp := 0
var stamina := 0
var magic := 0               # current Mana, Faith or Qi, whichever magic_pool() says
var mind := 0
var injuries := {}           # location -> "untreated" | "offset"
var corruption := 0
var marks: Array = []        # Abyss Corruption Marks (GDD 8.4)
var traits: Array = []
var xp := 0
var kills := 0
var state := "alive"         # alive | dead | ash


######################################## Making One ##########################################

# A new character with full Health, Stamina, magic and Mind.
static func make(id_: String, name_: String, race_: String, cls_: String, kit_: String,
		sex_: String, preset_: String, gift_ := "", tier_ := "blooded"):
	var c = load("res://scripts/data/character_data.gd").new()
	c.id = id_
	c.name = name_
	c.race = race_
	c.cls = cls_
	c.kit = kit_ if kit_ != "" else default_kit(race_, cls_)
	c.sex = sex_
	c.preset = preset_
	c.tier = tier_
	c.gift = gift_ if race_ == "human" else ""
	c.attrs = start_attrs(race_, cls_, c.gift)
	c.restore()
	return c


# Attributes before any growth: base + class main + race + signature + human gift.
static func start_attrs(race_: String, cls_: String, gift_: String) -> Dictionary:
	var a := {}
	for k in Cfg.ATTRS:
		a[k] = Cfg.ATTR_BASE
	var c: Dictionary = Cfg.CLASSES[cls_]
	for k in c.main:
		a[k] += Cfg.CLASS_MAIN_BONUS
	var r: Dictionary = Cfg.RACES[race_]
	for k in r.bonus:
		a[k] += int(r.bonus[k])
	if cls_ in Cfg.SIGNATURE.get(race_, []):
		a[c.main[0]] += Cfg.SIGNATURE_BONUS
	if race_ == "human" and gift_ in Cfg.ATTRS:
		a[gift_] += Cfg.HUMAN_GIFT
	return a


# The first kit the race has for that class (only humans have kits yet).
static func default_kit(race_: String, cls_: String) -> String:
	var kits: Dictionary = Cfg.CLASSES[cls_].kits
	if kits.has(race_):
		return kits[race_][0]
	return kits.human[0]


# Back to full Health, Stamina, magic and Mind (a rest at a hub; a fresh character).
func restore() -> void:
	hp = max_hp()
	stamina = max_stamina()
	magic = max_magic()
	mind = max_mind()


##################################### Who They Are ###########################################

# The race's own name for the class: a human warrior is a Soldier, a dwarf priest a Forge Priest.
func class_title() -> String:
	return Cfg.CLASSES[cls].names.get(race, Cfg.CLASSES[cls].name)


func race_name() -> String:
	return Cfg.RACES[race].name


func is_signature() -> bool:
	return cls in Cfg.SIGNATURE.get(race, [])


# "Bertram, Human Soldier" - Nameless adventurers are shown by race and class only (GDD 3.6).
func title() -> String:
	if tier == "nameless":
		return "%s %s" % [race_name(), class_title()]
	return "%s, %s %s" % [name, race_name(), class_title()]


func kit_def() -> Dictionary:
	return Cfg.KITS[kit]


# Sheet key for Cfg.anim_def(): the leader wears the bareheaded hero sheets.
func sheet() -> String:
	return Cfg.human_key(kit_def().sheet, sex, preset, is_leader)


func default_row() -> String:
	return Cfg.CLASSES[cls].row


######################################## Magic ###############################################

# What the class's skills spend, after race: "" (Stamina only), "mana", "faith" or "qi".
# Beastfolk have only Qi; dwarves have no Mana, so a dwarf mage (Runesmith) casts with Faith.
func magic_pool() -> String:
	var want: String = Cfg.CLASSES[cls].magic
	if want == "":
		return ""
	var pools: Array = Cfg.RACES[race].pools
	if want in pools:
		return want
	if "qi" in pools:
		return "qi"
	return "faith"


func magic_name() -> String:
	return {"": "", "mana": "Mana", "faith": "Faith", "qi": "Qi"}[magic_pool()]


################################## Maximums (GDD 4.2) ########################################

func max_hp() -> int:
	var v := Cfg.HP_BASE + int(attrs.vit) * Cfg.HP_PER_VIT + int(Cfg.CLASSES[cls].hp)
	return maxi(1, int(v * mult("max_hp")))


func max_stamina() -> int:
	return maxi(1, Cfg.STAMINA_BASE + (int(attrs.vit) + int(attrs.agi)) * Cfg.STAMINA_PER)


# Size of the magic pool the class uses (0 for Stamina-only classes).
func max_magic() -> int:
	match magic_pool():
		"mana":
			return int(int(attrs.int) * Cfg.MANA_PER * mult("max_mana"))
		"faith":
			return int(attrs.wil) * Cfg.FAITH_PER
		"qi":
			return int((int(attrs.int) + int(attrs.wil)) * Cfg.QI_PER * mult("max_qi"))
	return 0


func max_mind() -> int:
	return Cfg.MIND_BASE + int(attrs.wil) * Cfg.MIND_PER


func carry_slots() -> int:
	return Cfg.CARRY_BASE + int(int(attrs.str) * Cfg.CARRY_PER_STR)


func accuracy() -> float:
	return (Cfg.ACCURACY_BASE + int(attrs.agi) * Cfg.ACCURACY_PER_AGI) * mult("accuracy")


func evasion() -> float:
	return (int(attrs.agi) * Cfg.EVASION_PER_AGI + int(attrs.lck) * Cfg.EVASION_PER_LCK) * mult("evasion")


func speed() -> float:
	return int(attrs.agi) * mult("speed")


func attack() -> float:
	return (int(attrs.str) / 2.0 + int(kit_def().dmg)) * mult("phys_dmg")


func defence() -> float:
	return int(kit_def().armour) + int(attrs.vit) / 4.0


######################################## Injuries ############################################

# Product of every current injury's multiplier for a stat ("max_hp", "accuracy", ...).
func mult(stat: String) -> float:
	var m := 1.0
	for loc in injuries:
		var e: Dictionary = Cfg.INJURY_EFFECTS[loc][injuries[loc]]
		if e.has(stat) and typeof(e[stat]) == TYPE_FLOAT:
			m *= float(e[stat])
	return m


# True if any injury sets this flag ("no_two_hand", "no_shield").
func has_flag(flag: String) -> bool:
	for loc in injuries:
		if Cfg.INJURY_EFFECTS[loc][injuries[loc]].get(flag, false):
			return true
	return false


# A new wound at a body location. Meridians only exist for beastfolk; a second wound at the
# same place reopens it (back to untreated). Current values are clamped to the new maximums.
func injure(loc: String) -> bool:
	if loc == "meridian" and race != "beastfolk":
		return false
	injuries[loc] = "untreated"
	_clamp()
	return true


# Field treatment (medicine): offsets every untreated wound. Returns how many it treated.
func treat() -> int:
	var n := 0
	for loc in injuries:
		if injuries[loc] == "untreated":
			injuries[loc] = "offset"
			n += 1
	return n


# A cathedral (or ancestor shrine) mends everything.
func mend() -> void:
	injuries.clear()


func _clamp() -> void:
	hp = mini(hp, max_hp())
	magic = mini(magic, max_magic())


###################################### Damage and Mind #######################################

func alive() -> bool:
	return state == "alive"


# Health loss. Returns true when this blow brought them to 0 (the battle decides if that is
# "down" or dead, and whether a heavy hit also injures).
func hurt(amount: int) -> bool:
	if not alive():
		return false
	hp = maxi(0, hp - amount)
	return hp == 0


func heal(amount: int) -> void:
	if alive():
		hp = mini(max_hp(), hp + amount)


# Mind loss after the race's modifier (elves lose it more slowly).
func lose_mind(amount: int) -> void:
	var m: float = float(Cfg.RACES[race].mods.get("mind_loss", 1.0))
	mind = maxi(0, mind - int(round(amount * m)))


func gain_mind(amount: int) -> void:
	mind = mini(max_mind(), mind + amount)


func die() -> void:
	state = "dead"
	hp = 0


######################################### Save ###############################################

const _SAVED := ["id", "name", "race", "cls", "kit", "sex", "preset", "origin", "is_leader", "tier",
	"gift", "attrs", "hp", "stamina", "magic", "mind", "injuries", "corruption", "marks", "traits",
	"xp", "kills", "state"]


func to_dict() -> Dictionary:
	var d := {}
	for k in _SAVED:
		var v = get(k)
		d[k] = v.duplicate(true) if v is Dictionary or v is Array else v
	return d


static func from_dict(d: Dictionary):
	var c = load("res://scripts/data/character_data.gd").new()
	for k in _SAVED:
		if d.has(k):
			c.set(k, d[k])
	# JSON turns every number into a float: make the counted values whole again.
	for k in c.attrs:
		c.attrs[k] = int(c.attrs[k])
	for k in ["hp", "stamina", "magic", "mind", "corruption", "xp", "kills"]:
		c.set(k, int(c.get(k)))
	return c
