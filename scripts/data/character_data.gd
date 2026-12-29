extends RefCounted
# One named person in the company (GDD Parts 2 to 4): the leader, a founding
# companion, a recruit. The same object serves the war and the Abyss, so everything that has to
# persist between runs lives here: attributes, current Health / Stamina / magic / Mind,
# body-part injuries, alive / dead / ash.
#
# Maximums are never stored: max_hp(), max_mind() ... are worked out from the attributes,
# the class, the race and current injuries every time, so a cathedral mending an arm or a
# head wound changes them at once. Party-wide needs (hunger, thirst, tiredness) live in
# party_state.gd, because the GDD tracks them for the whole party (4.1).
#
# make(...) builds a new character; to_dict() / from_dict() are the save format.

const Cfg = preload("res://scripts/core/cfg.gd")
const Gear = preload("res://scripts/data/gear.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Skills = preload("res://scripts/data/skills.gd")

var id := ""                 # unique in the company (e.g. "leader", "bertram", "r3")
var name := ""
var race := "lowlander"
var cls := "oathsworn"       # one of the race's own classes (Cfg.CLASSES); decides the look and weapon
var sex := "m"
var armour := "heavy"        # armour weight (Cfg.ARMOUR), never seen on the sprite
var gear := Gear.NONE.duplicate()      # {weapon: level, armour, t1, t2: item ids} (gear.gd)
var origin := ""             # what they were before the fall ("Village guard")
var is_leader := false
var gift := ""               # Lowlanders: the attribute that got the free point
var attrs := {}              # rolled/assigned attributes (race and class already added)
var hp := 0
var stamina := 0
var magic := 0               # current Mana, Faith or Qi, whichever magic_pool() says
var mind := 0
var injuries := {}           # location -> "untreated" | "offset"
var level := 1               # growth.gd
var points := 0              # attribute points not spent yet
var xp := 0                  # since the last level
var state := "alive"         # alive | dead | ash
var away := 0                # ran from a fight: how many more fights without them; READY = they have found us (main._welcome)
var debts := 0               # how often they were called back (each time makes the next one less sure)


######################################## Making One ##########################################

# A new character with full Health, Stamina, magic and Mind. The class decides the race.
static func make(id_: String, name_: String, cls_: String, sex_: String, gift_ := ""):
	var c = load("res://scripts/data/character_data.gd").new()
	c.id = id_
	c.name = name_
	c.cls = cls_
	c.race = Cfg.CLASSES[cls_].race
	c.sex = sex_
	c.armour = Cfg.CLASSES[cls_].armour
	c.gift = gift_ if Cfg.RACES[c.race].get("free", false) else ""
	c.attrs = start_attrs(cls_, c.gift)
	c.restore()
	return c


# Attributes before any growth: base + class main + race + the Lowlander's free point.
static func start_attrs(cls_: String, gift_: String) -> Dictionary:
	var a := {}
	for k in Cfg.ATTRS:
		a[k] = Cfg.ATTR_BASE
	var c: Dictionary = Cfg.CLASSES[cls_]
	for k in c.main:
		a[k] += Cfg.CLASS_MAIN_BONUS
	var r: Dictionary = Cfg.RACES[c.race]
	for k in r.bonus:
		a[k] += int(r.bonus[k])
	a["spd"] = int(c.spd)
	if r.get("free", false) and gift_ in Cfg.ATTRS:
		a[gift_] += Cfg.FREE_POINT
	return a


# Back to full Health, Stamina, magic and Mind (a rest at a hub; a fresh character).
func restore() -> void:
	hp = max_hp()
	stamina = max_stamina()
	magic = max_magic()
	mind = max_mind()


##################################### Who They Are ###########################################

func class_title() -> String:
	return class_def().name


func class_def() -> Dictionary:
	return Cfg.CLASSES[cls]


func race_name() -> String:
	return Cfg.RACES[race].name


# "Bertram, Lowlander Oathsworn" - Nameless adventurers are shown by race and class only.
# Their picture: one look per class and sex.
func look() -> String:
	return Cfg.look(cls, sex)


func default_row() -> String:
	return Cfg.CLASSES[cls].row


######################################## Magic ###############################################

# What the class's skills spend: "" (Stamina only), "mana", "faith" or "qi".
func magic_pool() -> String:
	return class_def().magic


func magic_name() -> String:
	return {"": "", "mana": "Mana", "faith": "Faith", "qi": "Qi"}[magic_pool()]


################################## Maximums (GDD 3.2) ########################################

# An attribute with what the equipment adds to it.
func attr(k: String) -> int:
	return int(attrs[k]) + int(Gear.plus(self, k))


func max_hp() -> int:
	var v := Cfg.HP_BASE + attr("end") * Cfg.HP_PER_END + int(Cfg.CLASSES[cls].hp) + int(Gear.plus(self, "hp")) + int((level - 1) * Growth.each(self, 0))
	return maxi(1, int(v * mult("max_hp")))


func max_stamina() -> int:
	return maxi(1, Cfg.STAMINA_BASE + attr("end") * Cfg.STAMINA_PER + int(Gear.plus(self, "stamina")) + (level - 1) * Growth.POOL)


# Size of the magic pool the class uses (0 for Stamina-only classes).
func max_magic() -> int:
	match magic_pool():
		"mana":
			return int((attr("int") * Cfg.MANA_PER + int(class_def().get("pool", 0)) + Gear.plus(self, "magic") + (level - 1) * Growth.POOL) * mult("max_mana"))
		"faith":
			return attr("int") * Cfg.FAITH_PER + int(class_def().get("pool", 0)) + int(Gear.plus(self, "magic")) + (level - 1) * Growth.POOL
		"qi":
			return int((attr("end") * Cfg.QI_PER + int(class_def().get("pool", 0)) + Gear.plus(self, "magic") + (level - 1) * Growth.POOL) * mult("max_qi"))
	return 0


func max_mind() -> int:
	return Cfg.MIND_BASE + attr("wil") * Cfg.MIND_PER + int(Gear.plus(self, "mind"))


func accuracy() -> float:
	return (Cfg.ACCURACY_BASE + attr("dex") * Cfg.ACCURACY_PER_DEX + Gear.plus(self, "acc")) * mult("accuracy")


func evasion() -> float:
	return (float(Cfg.ARMOUR[Gear.weight(self)].eva) + attr("lck") * Cfg.EVASION_PER_LCK + Gear.plus(self, "eva")) * mult("evasion")


func speed() -> float:
	return maxf(1.0, float(attr("spd"))) * mult("speed")


# Points above the usual in the attribute that this class strikes with.
func skill() -> int:
	return attr(Skills.STRIKES_WITH.get(cls, "int")) - Cfg.ATTR_BASE


func defence() -> float:
	return Gear.soak(self) + attr("end") / 4.0


# What a blow or a spell of this class strikes with.
func power() -> float:
	var v: float = float(class_def().dmg) + Gear.plus(self, "atk") + (level - 1) * Growth.each(self, 1)
	return v * (1.0 + Cfg.MIGHT * skill()) * (1.0 if Skills.STRIKES_WITH.get(cls, "int") == "int" else mult("phys_dmg"))


func crit() -> float:
	return attr("lck") * Cfg.CRIT_PER_LCK + Gear.plus(self, "crit")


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


# The cathedral mends everything.
func mend() -> void:
	injuries.clear()


func _clamp() -> void:
	hp = mini(hp, max_hp())
	magic = mini(magic, max_magic())


###################################### Damage and Mind #######################################

func alive() -> bool:
	return state == "alive"


const READY := -1

# Back from where they ran to, and calmer.
func come_back() -> void:
	away = 0
	mind = maxi(mind, max_mind() / 2 + 1)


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


# How much of a fright reaches them: Sylvans and whoever wears the Bent halo lose less. In a fight, too (rules.gd).
func fear() -> float:
	return float(Cfg.RACES[race].mods.get("mind_loss", 1.0)) * (1.0 - minf(0.6, Gear.plus(self, "calm")))


func lose_mind(amount: int) -> void:
	mind = maxi(0, mind - int(round(amount * fear())))


func gain_mind(amount: int) -> void:
	mind = mini(max_mind(), mind + amount)


func die() -> void:
	state = "dead"
	hp = 0


# Called back at the cathedral: whole, but weak.
func call_back() -> void:
	state = "alive"
	debts += 1
	mend()
	hp = maxi(1, max_hp() / 2)
	stamina = max_stamina() / 2
	magic = max_magic() / 2
	mind = maxi(1, max_mind() / 2)


######################################### Save ###############################################

const _SAVED := ["id", "name", "race", "cls", "sex", "armour", "origin", "is_leader",
	"gift", "attrs", "hp", "stamina", "magic", "mind", "injuries",
	"level", "points", "xp", "state", "debts", "gear", "away"]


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
	var ox: bool = c.id == "yue" and c.cls == "monk"      # a save from when Shi Yue was an ox: her points are given back
	if ox:
		c.cls = "beadkeeper"
		c.sex = "f"
	var old: bool = c.attrs.has("vit") or ox
	if old:                   # a save from before Endurance, Dexterity and Will: every point is given back
		c.gift = str(c.class_def().main[0]) if c.gift != "" else ""
		c.attrs = start_attrs(c.cls, c.gift)
		c.points = (int(c.level) - 1) * Growth.POINTS
	if not c.attrs.has("spd"):         # a save from before points could go into Speed
		c.attrs["spd"] = int(c.class_def().spd)
	c.gear.weapon = int(c.gear.get("weapon", 0))
	for k in ["hp", "stamina", "magic", "mind", "level", "points", "xp", "debts", "away"]:
		c.set(k, int(c.get(k)))
	c.hp = clampi(c.hp, 0, c.max_hp())      # a class may have less than it had in an older version
	c.stamina = clampi(c.stamina, 0, c.max_stamina())
	if c.cls == "beadkeeper" and c.magic == 0:      # a save from when she used Stamina
		c.magic = int(c.max_magic() * float(c.stamina) / maxf(1.0, c.max_stamina()))
	c.magic = clampi(c.magic, 0, c.max_magic())
	c.mind = clampi(c.mind, 0, c.max_mind())
	return c
