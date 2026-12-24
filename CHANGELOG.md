# Changelog

## 23 December 2026: sound, music and one tone for everyone

### Sound
- **Music** for home, the road, dark places and battle, kept in the background.
- **A sound for every skill, attack and monster skill.** Mountain Dwellers, Tideborn and Beastfolk are built
  from real recordings: anvil and stone, river and frogs, temple bell, drum, bison, bamboo and paper.
- **Talking** is soft notes, different for each people; gods, demons and the black knight murmur.
- **Monster voices:** a real wolf's howl, chains for thralls, a bison for orcs, drawn-in air for the faceless.
- Backgrounds for every kind of place. The Labyrinth is dry stone.
- An options screen with separate volumes for music, sounds and voices.
- All sources and licences are in `CREDITS.md`.

### Look
- Demons are a darker ash grey, so they sit in the scene; their eyes, horns and veins stay red.
- Labyrinth creatures, the villagers, Niamh and the Dawnlit Staff are toned down like the heroes.

### Tests
- `test_sound.gd` checks that every sound exists, and who and what makes it.

## 23 December 2026: skill effects and monster skills

### Battle
- **Effects** for all 51 class skills and for the attacks of every class and enemy: hand-drawn pieces in
  layers behind and in front of the fighters, light on the ground, and a dimmed backdrop. Each people
  has its own colours of magic.
- **Monster skills:** every ordinary monster has one and every boss has two. Hounds howl, goblins open
  wounds, ogres slam the ground, dregs leave bad dreams; the Raid Captain raises his banner and marks
  the weakest for execution, the Gnaw-mother calls her brood, the Unremembered makes heroes forget.
- New troubles in battle: bleeding, bad dreams, and a turn without skills. Medicine closes wounds.

### Look
- The War clan shares one muted red: dark arms with thin veins, and matching horns and skin.
- The Gnaw-mother's den has plain dark cracks, without purple or cyan.

### Tests
- `test_effects.gd` plays every effect in a real battle, `test_battle.gd` covers the monster skills, and
  `preview.gd` shows every scene and fight for a few seconds.

## 23 December 2026: prologue, Act 1 and two Labyrinth floors

### New to play
- **Prologue:** a walkable village with neighbours to recruit, four forest screens to the portal, the
  raid in waves, the black knight who cannot be beaten, the first return, the escape and the trek.
- **Grand City:** eight streets, guild, tavern and cathedral; shops, a smithy, beds and healers.
- **War map:** thirteen places from the queen's fields to the Raid Captain's camp, each with a scene, a
  choice and up to three fights in a row; contracts, hunts, ambushes, meetings and night camps.
- **Labyrinth:** The Worn Stair and The Empty Cells on a map of squares, with torches, wanderers,
  chests, delvers who give advice, the rescue of Mulu, and the bosses Gnaw-mother and the Unremembered.

### Characters
- Seventeen classes, each belonging to one of five peoples, replace the five shared classes. Every
  class has a role (damage, tank, healer, support, control, or a mix of two) and three skills.
- Recruits by story, by quest (Tekle, Shi Yue, Mulu) and for gold; a hidden sixth place in battle for
  story characters such as Niamh and the Dawnlit Staff.
- Levels 1 to 10, attribute points, weapon improvements, armour in three weights, two trinkets.
- Names follow each people's culture, and dialogue was rewritten throughout.

### Battle and survival
- Turn-based battles with two rows, cards for every choice, and automatic play for the tests.
- Whoever is knocked down stays down until the whole fight is over; only medicine helps. The dead can be
  called back in the cathedral, at a rising price and with shrinking odds.
- Hunger, thirst, tiredness, stress and injuries matter in battle. The map warns when the party would
  arrive worn out.
- Gold comes from bounties, contracts, missions and chests; demons carry none. Quests teach the most.

### Look and speed
- Painted backdrops in layers, scene light, cast shadows and mist for every place.
- New sprites for all classes, the War clan, the Labyrinth's creatures, story characters and townsfolk.
- New interface, icons, portraits and font. Lighter drawing on high-resolution screens.

### Tests
- Rule tests for every system, a check of every file and every character, a random key presser, and a
  self-player that finishes the prologue, Act 1 and the Labyrinth.

## 15 December 2026: start of the rework
- The real-time battle was retired (kept as the tag `realtime-prologue-v0.5`) and replaced by shared data
  for people, party and company, with one save file, new character creation and a company screen.
- Before that: prologue v0.5, the first interface kit, and a tidier asset folder.

## 17 November 2026
- Siege prototype v0.3, soldier animations v4 and v5, demon animations.
