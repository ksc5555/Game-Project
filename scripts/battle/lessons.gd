extends RefCounted
# The lessons of the first fights: one new thing each time it is our turn, and what was not explained
# yet stays dimmed. battle.gd asks which cards are open and what to say; main.gd starts it (due()).
#
# A lesson: from   the fight it may come in (1 and 2 = the two in the forest, 3 = the raid and later)
#           must   the only card that can be chosen until it was tried
#           read   nothing to do but read; Enter goes on
#           on     the next lesson follows in the same turn
#           say    the words, by what is on the screen (Battle.state). %s = whoever acts, %h = our own hero, %p = Stamina, Faith...
# What was learned is kept in company.flags.lessons. T skips them all.
# TIPS say when a skill is good, until it was used once: all game long, so newcomers are explained too.

const LIST := [
	{"id": "welcome", "from": 1, "read": true, "on": true, "title": "Your first battle", "say": {
		"read": "Everyone acts in turns. The small faces at the top right show who is next. Now it is %s's turn."}},
	{"id": "attack", "from": 1, "must": "attack", "title": "Attack", "say": {
		"menu": "This is an attack. It costs nothing. Press Enter, or click on the card.",
		"target": "Which demon do you want to hit? Choose with Left and Right, then press Enter. \"Hit\" is your chance to hit. \"Damage\" is how much health it takes."}},
	{"id": "health", "from": 1, "read": true, "title": "Health", "say": {
		"read": "The red bar is health. Every blow takes some of it away, and whoever has none left falls. Everyone has a red bar over their head, demons too."}},
	{"id": "skills", "from": 1, "must": "skills", "title": "Skills", "say": {
		"menu": "These are skills: special moves that only %s knows. Each one costs some %p. Open them and have a look.",
		"target": "Now choose who it is for."}},
	{"id": "defend", "from": 1, "must": "defend", "title": "Defend", "say": {
		"menu": "This is defending. Until your next turn you take less damage, and you get some %p back. It is good when you are hurt or tired."}},
	{"id": "pack", "from": 2, "must": "pack", "title": "The pack", "say": {
		"menu": "This is your pack. The whole party shares it. Open it and look inside.",
		"items": "Medicine heals a friend. Cures end things like poison and bleeding. Rations heal a little, and water gives strength back. Use one, or press Esc to go back.",
		"target": "Now choose who gets it."}},
	{"id": "hero", "from": 2, "read": true, "title": "Keep %h alive", "say": {
		"read": "%h is your own hero. A friend who falls can be helped up again. But if %h dies, the battle is lost."}},
	{"id": "ailments", "from": 2, "read": true, "pictures": true, "title": "Ailments", "say": {
		"read": "A small picture over somebody's head means that something is wrong with them. The line above the cards says what it does, and what in your pack cures it."}},
	{"id": "stress", "from": 2, "read": true, "title": "Stress", "say": {
		"read": "The third bar on the left is stress. Fear and pain fill it. When it is nearly full, people may panic or stop listening to you."}},
	{"id": "suits", "from": 3, "title": "Strong and weak", "say": {
		"target": "Some weapons suit some demons better. \"Strong\" means that you do more damage to this one. \"Weak\" means that you do less."}},
]
# When each skill is good. What it does stands before it, with real numbers (tells.gd).
const TIPS := {
	"Show the Way": "Good when your party keeps missing.",
	"Lamp Oil": "Good for finishing an enemy.",
	"Grow Back": "Use it before you are badly hurt.",
	"Sworn Shield": "Good when a friend is badly hurt.",
	"Shield bash": "Good against the most dangerous one.",
	"Rally": "Good at the start of a fight.",
	"Piercing bolt": "Good against armour.",
	"Sure aim": "Good against enemies that are hard to hit.",
	"Pinning shot": "Good against an enemy that hits hard.",
	"Fire flask": "Good when there are many.",
	"Acid flask": "Use it first, then attack that enemy together.",
	"Healing draught": "Good when a friend is hurt or poisoned.",
	"Dawnlight": "Good when a friend is badly hurt.",
	"Morning ward": "Good before a hard round.",
	"Steady hearts": "Good when somebody is shaken.",
	"Twin Thorns": "Each shot can hit or miss.",
	"Falling Leaves": "Good when they stand together.",
	"Hand shot": "Good against an enemy that hits hard.",
	"Binding Song": "Good against the most dangerous one.",
	"Cutting Verse": "Good against armour.",
	"Snaring Chorus": "Good when they stand together.",
	"Rising Roots": "Good at the start of a fight.",
	"Cloak of Leaves": "Good for a friend who is hurt and still being hit.",
	"Full Bloom": "Good when more than one of you is hurt.",
	"Mountain Wall": "Good when a friend is badly hurt.",
	"Rockslide": "Good against the most dangerous one.",
	"Dig in": "Use it before you take blows for your friends.",
	"Stoneskin": "Good before a hard round.",
	"Forge-fire": "Good when a friend is badly hurt.",
	"Hot iron": "Good at the start of a fight.",
	"Hammerfall": "Good for finishing it.",
	"Breaking rune": "Use it first, then attack that enemy together.",
	"Raised stone": "Good when they stand together.",
	"Tide Thrust": "Good when they stand together.",
	"Into the shell": "Good when a friend is badly hurt.",
	"Hook": "Good against those who hide behind the others.",
	"Dance of the Wave": "Good when they stand together.",
	"Dance of the Undertow": "Good against the most dangerous one.",
	"Dance of Dusk Rain": "Good when there are many.",
	"Frog poison": "Good against an enemy with a lot of health.",
	"From the wall": "Good against those who hide behind the others.",
	"Dust in the eyes": "Good at the start of a fight.",
	"Iron body": "Good when a friend is badly hurt.",
	"Ox charge": "Good for finishing an enemy.",
	"Ox Breath": "Use it before you are badly hurt.",
	"Silent cut": "Good against those who hide behind the others.",
	"Twin knives": "Each cut can hit or miss.",
	"Smoke Veil": "Good when there are many.",
	"Ram's Knock": "Good against the most dangerous one.",
	"Mountain Stone": "Good for finishing an enemy.",
	"Skipping stone": "Good when they stand together.",
	"Sealing charm": "Good against the most dangerous one.",
	"Burning charms": "Good when there are many.",
	"Quiet charm": "Good when somebody is shaken.",
	"Dawnstrike": "Good when they stand together.",
	"Hail the Dawn": "Good when more than one of you is hurt.",
	"Hold the line": "Good when a friend is badly hurt.",
	"Frost Sweep": "Good when they stand together.",
	"Frostbark": "Good before a hard round.",
	"Winter Bloom": "Good when a friend is badly hurt.",
}
const FOREST := {"forest_deep": 1, "forest_dead": 2}

var known: Array = []               # the same list as in company.flags
var now := {}                       # the lesson of this turn
var fight := 1
var hero := ""
var tried := false                  # the card of this lesson was opened


# The lessons for this fight, or null. The prologue teaches how to fight; after it only skills are explained.
# An old save that never had lessons is left alone.
static func due(company, place: String) -> RefCounted:
	var stage: String = company.flags.get("stage", "")
	if not company.flags.has("lessons"):
		if stage != "forest":
			return null
		company.flags["lessons"] = []
	var l = new()
	l.known = company.flags.lessons
	l.fight = FOREST.get(place, 3)
	l.hero = company.party.leader().name
	if not stage in ["forest", "raid", "stand"]:
		l._all()
		l.fight = 3
	return null if l.knows("skip") else l


func knows(id: String) -> bool:
	return id in known


# It is somebody's turn: what do they learn? closed = cards that cannot be used now (too tired, an empty pack).
func next(closed: Array) -> void:
	tried = false
	now = {}
	for l in LIST:
		if not knows(l.id) and l.from <= fight and l.id != "suits" and not l.id in closed:
			now = l
			return


# The bar that skills use up: explained just before the skills, and again for everyone who has another one (Mana, Faith, Qi).
func pool(named: String) -> bool:
	if not knows("health") or named == "" or knows("pool_" + named):
		return false
	var first: bool = not known.any(func(l): return l.begins_with("pool_"))
	now = {"id": "pool_" + named, "read": true, "on": not knows("skills"), "title": named, "say": {"read":
		"This bar is %p. Skills use it up. A little comes back every turn, and more when you defend. If it is too low for a skill, you can always attack: that is free." if first
		else "%s's skills use %p. It works the same way: a little comes back every turn, and more when you defend."}}
	return true


# Somebody has something that nobody has had before: [what, its name, what it does]. Only for people who know the pack,
# because the cure is in it. True = this is the lesson of this turn, and any other waits.
func ail(id: String, called: String, tells: String) -> bool:
	if not knows("pack") or knows("ail_" + id):
		return false
	now = {"id": "ail_" + id, "read": true, "picture": id, "title": called, "say": {"read": tells}}
	return true


# "Strong" or "weak" stands on a card for the first time.
func suits() -> void:
	if now.is_empty() and not knows("suits"):
		now = LIST[-1]


func done() -> void:
	if not now.is_empty() and not knows(now.id):
		known.append(now.id)
	now = {}


func skip() -> void:
	_all()
	known.append("skip")
	now = {}


func _all() -> void:
	for l in LIST:
		if not knows(l.id):
			known.append(l.id)


# When this skill is good, as long as nobody has used it yet; or "".
func tip(skill: String) -> String:
	return "" if knows(skill) or knows("skip") else str(TIPS.get(skill, ""))


func used(skill: String) -> void:
	if not knows(skill):
		known.append(skill)


func reading() -> bool:
	return now.get("read", false)


# May this card be chosen now?
func open(card: String) -> bool:
	if reading():
		return false
	if now.has("must") and not tried:
		return card == now.must
	return card == "attack" or knows(card) or card == now.get("must", "")


# Is this part of the screen explained, or being explained?
func lit(id: String) -> bool:
	return knows(id) or now.get("id", "") == id


func bodies() -> bool:                  # what demons are made of: not before the raid
	return fight >= 3


# [title, words] for what is on the screen, or [].
func words(state: String, who: String, pool: String) -> Array:
	if now.is_empty() or not now.say.has(state):
		return []
	return [now.title, now.say[state]].map(func(t): return t.replace("%s", who).replace("%h", hero).replace("%p", pool))
