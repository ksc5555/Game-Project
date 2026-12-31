extends RefCounted
# Levels. Won fights on the war map and in the Abyss teach everybody who is still standing.
# Every level gives Health and Attack by role (ROLES), a little Stamina (or magic), stronger healing,
# shields and poison (SKILL), and points for attributes that the player chooses on the level-up
# screen (scripts/ui/level_up.gd, key L) or the equipment screen (G). The look never changes. The rules are made to reach level 50; MAX is how far the game goes now.
#
#   XP          what one demon teaches; a stronger place teaches more, a place far below us little
#   NEED        experience from one level to the next
#   toughness() how strong the demons of a place are, by its level (missions.gd NODES.level)

const Cfg = preload("res://scripts/core/cfg.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Gear = preload("res://scripts/data/gear.gd")
const MAX := 10
const NEED := [30, 50, 75, 105, 140, 180, 225, 275, 330]
# [Health, Attack] each level, besides the points. Somebody with two roles gets the middle of both.
const ROLES := {"Tank": [6.5, 0.55], "Damage": [2.5, 0.7], "Healer": [3.0, 0.4], "Support": [3.0, 0.4], "Control": [3.0, 0.5]}
const SKILL := 0.06                 # healing, shields and poison: this much stronger with every level
const POOL := 1
const POINTS := 2                   # to spend, each level up to EARLY; one a level after that
const EARLY := 10
const MOST_LATE := 20               # after EARLY an attribute may go this high (before: Cfg.ATTR_MOST)
const TOUGH := 0.195               # demons: this much stronger with every level of the place
const LATE := 0.1                   # and this much after EARLY, when people grow more slowly too
const XP := {"imp": 4, "hound": 5, "thrall": 5, "goblin": 6, "orc": 12, "cleaver": 14, "ironclad": 16, "drummer": 12, "ogre": 22, "ironogre": 28, "captain": 80, "vorgath": 120, "twinblade": 16,
	"dreg": 4, "swallower": 30, "rat": 4, "snuffer": 6, "moth": 4, "face": 12, "weeper": 14, "hollow": 16, "mother": 60, "unremembered": 90}


static func toughness(place_level: int) -> float:
	return 1.0 + TOUGH * (mini(place_level, EARLY) - 1) + LATE * maxi(0, place_level - EARLY)


static func company_level(company) -> int:       # the middle of those who are alive, rounded down
	var all: Array = company.party.living()
	var sum := 0
	for c in all:
		sum += c.level
	return maxi(1, sum / maxi(1, all.size()))


# What one level brings by role: 0 = Health, 1 = Attack.
static func each(c, i: int) -> float:
	var r: PackedStringArray = c.class_def().role.split(" / ")
	var sum := 0.0
	for k in r:
		sum += ROLES[k][i]
	return sum / r.size()


static func skill(level: int) -> float:
	return 1.0 + SKILL * (level - 1)


static func points_at(level: int) -> int:
	return POINTS if level <= EARLY else 1


static func most(c, k: String) -> int:
	if k == "spd":
		return int(c.class_def().spd) + Cfg.SPEED_MOST
	return Cfg.ATTR_MOST if c.level <= EARLY else MOST_LATE


# What these foes teach somebody of this level.
static func worth(foes: Array, place_level: int, level: int) -> int:
	var v := 0.0
	for f in foes:
		v += XP.get(f, 0)
	v *= 1.0 + 0.15 * (place_level - 1)
	var above := level - place_level
	return int(round(v * (0.2 if above >= 4 else (0.5 if above >= 2 else 1.0))))


# Everybody alive learns from a fight. Returns what to say about it.
static func learn(company, foes: Array, place_level: int) -> Array:
	return _teach(company, func(c): return worth(foes, place_level, c.level))


# A finished quest: much more than a fight, the same for everybody, and only once.
static func reward(company, xp: int) -> Array:
	return _teach(company, func(c): return xp if c.level < MAX else 0) if xp > 0 else []


# Who will reach a new level by this fight, and which: the battle shows it at the moment of the win.
static func rising(company, foes: Array, place_level: int) -> Dictionary:
	var up := {}
	for c in company.party.living():
		var lvl := level_with(c, worth(foes, place_level, c.level))
		if lvl > c.level:
			up[c] = lvl
	return up


# The level somebody stands at once they have learned n more.
static func level_with(c, n: int) -> int:
	return after(c, n)[0]


# [level, experience towards the next one] once they have learned n more.
static func after(c, n: int) -> Array:
	var lvl: int = c.level
	var xp: int = c.xp + n
	while lvl < MAX and xp >= NEED[lvl - 1]:
		xp -= NEED[lvl - 1]
		lvl += 1
	return [lvl, xp if lvl < MAX else 0]


# What this fight teaches everybody who is alive: who -> experience. The battle fills their bars with it.
static func taught(company, foes: Array, place_level: int) -> Dictionary:
	var out := {}
	for c in company.party.living():
		out[c] = worth(foes, place_level, c.level) if c.level < MAX else 0
	return out


# How full the bar is (0 to 1), and what it says.
static func share(level: int, xp: int) -> float:
	return 1.0 if level >= MAX else float(xp) / NEED[level - 1]


static func bar_words(level: int, xp: int) -> String:
	return "highest level" if level >= MAX else "%d / %d XP" % [xp, NEED[level - 1]]


static func _teach(company, how_much: Callable) -> Array:
	var up: Array = []
	var most := 0
	for c in company.party.living():
		var n: int = how_much.call(c)
		most = maxi(most, n)
		var before: int = c.level
		if gain(c, n):
			company.risen[c.id] = mini(before, company.risen.get(c.id, before))
			up.append(c)
	var out: Array = ["Experience: %d." % most] if most > 0 else []
	if up.size() == company.party.living().size() and up.size() > 1 and up.all(func(c): return c.level == up[0].level):
		out.append("Everyone reaches level %d! There are points to spend." % up[0].level)
	else:
		for c in up:
			out.append("%s reaches level %d! There are points to spend." % [c.name, c.level])
	return out


static func gain(c, n: int) -> bool:
	if c.level >= MAX:
		return false
	c.xp += n
	var was: int = c.level
	while c.level < MAX and c.xp >= NEED[c.level - 1]:
		c.xp -= NEED[c.level - 1]
		_raise(c)
	if c.level >= MAX:
		c.xp = 0
	return c.level > was


static func _raise(c) -> void:
	var was: int = c.max_hp()
	c.level += 1
	c.points += points_at(c.level)
	c.hp += c.max_hp() - was if c.hp > 0 else 0          # learning something does not lift anybody off the ground
	c.stamina += POOL
	if c.magic_pool() != "":
		c.magic += POOL


# One point into an attribute. What it adds to Health and the rest is there at once.
static func spend(c, k: String) -> bool:
	if c.points <= 0 or not c.attrs.has(k) or c.attrs[k] >= most(c, k):
		return false
	var was := [c.max_hp(), c.max_stamina(), c.max_magic(), c.max_mind()]
	c.points -= 1
	c.attrs[k] += 1
	c.hp += c.max_hp() - was[0] if c.hp > 0 else 0
	c.stamina += c.max_stamina() - was[1]
	c.magic += c.max_magic() - was[2]
	c.mind += c.max_mind() - was[3]
	return true


# Straight to a level (only for tests: in the game everybody new starts at level 1).
static func catch_up(c, level: int) -> void:
	while c.level < mini(level, MAX):
		_raise(c)
	c.restore()


# What one more point would bring: ["Health +4", ...]. Only what is true for this class.
static func brings(c, k: String) -> Array:
	var was: Dictionary = Gear.sheet(c)
	c.attrs[k] += 1
	var now: Dictionary = Gear.sheet(c)
	c.attrs[k] -= 1
	var out: Array = []
	for n in now:
		var d := snappedf(now[n] - was[n], 0.01)
		if d != 0.0:
			d = maxf(0.1, snappedf(d, 0.1))
			out.append("%s +%s%s" % [n, str(int(d)) if d == floorf(d) else str(d), "%" if n in ["Accuracy", "Dodge", "Critical"] else ""])
	var skills: Array = Skills.SKILLS.get(c.cls, [])
	if k == "int" and skills.any(func(s): return s.kind in ["heal", "healall"] or s.has("mends")):
		out.append("Healing +%d%%" % roundi(Cfg.MIGHT * 100.0))
	if k == "wil":
		out.append("Resist +%d%%" % roundi(Cfg.RESIST * 100.0))
	if Cfg.ATTR_ALSO.has(k):
		out.append(Cfg.ATTR_ALSO[k])
	return out


# Does this attribute do nothing at all for this class? (An archer's Intellect.) They may still raise it; the pages say so.
static func useless(c, k: String) -> bool:
	return k in ["str", "int"] and brings(c, k).is_empty()


# A sensible way to spend every point (only for tests: the player always chooses).
# Never Speed: that is for the player to want.
static func auto(c) -> void:
	while c.points > 0:
		var wish: Array = [c.class_def().main[0], "end", c.class_def().main[1], c.class_def().main[0]]
		var k: String = wish[(c.points + 2 * (c.level % 2)) % 4]      # level by level it comes out the same as all at once
		for q in [k, c.class_def().main[0], "end", c.class_def().main[1], "wil", "lck", "dex", "str", "int"]:
			if spend(c, q):
				break
		if Cfg.ATTRS.all(func(q): return q == "spd" or c.attrs[q] >= most(c, q)):      # nothing left to learn
			return
