# Unclaimed

A dark fantasy, side-view pixel-art RPG made in Godot 4 (GDScript). One company of survivors,
two campaigns: the Demon War above, fought place by place on a war map, and the Abyss below, a
prison explored square by square. Both use the same turn-based party battle. It is planned for
mobile first, then Steam; this prototype is played with a keyboard.

**Status:** the prologue, all of Act 1 with its ending, and the first two Abyss floors can be played from start
to finish. What changed and when is in [CHANGELOG.md](CHANGELOG.md).

## Run it
1. Install Godot 4.7 or newer (the standard build, not .NET).
2. Open Godot, press Import and pick `project.godot` in this folder.
3. Press F5. The game saves by itself; the next start offers Continue.

## What can be played
- **Your leader:** five peoples, sixteen classes, a man or a woman of each, a name and one free
  attribute point. Every class belongs to one people and has a role and three skills.
- **The prologue:** your village, the forest, the demons' war camp, the raid, and what happens after you die.
- **Morrowgard, the capital:** eight streets with a guild, a tavern, a smithy, shops and a cathedral.
- **The war map of Act 1:** thirteen places with missions, contracts, hunts, ambushes, people met on
  the road and night camps, up to the Raid Captain. Later places need levels, gear and rest.
- **The Abyss:** two floors on a map of squares, with torches, wanderers, chests, other delvers,
  a rescue and two bosses. What you find is yours only once you climb back out.
- **The company:** up to five in the party. Others join in the village or by quest.
- **Growing stronger:** levels 1 to 10, weapon improvements, armour, two trinkets each, bounties.
- **Staying alive:** hunger, thirst, tiredness, stress and wounds. The dead can be called back in
  the cathedral, but not always.

| People | Classes |
|---|---|
| Lowlander | Oathsworn, Arbalister, Alchemist, Dawnpriest |
| Sylvan | Archer, Arcanist, Druid |
| Mountain Dweller | Shieldbearer, Runesmith |
| Tideborn | Tidespear, Tidecaller, Stalker |
| Beastfolk | Monk, Ninja, Slinger, Talisman |

**Not built yet:** Abyss floor 3 and below, Acts 2 to 7, garrisons and hub building, sprite
animations, the phone layout.

## Controls
| Key | Action |
|---|---|
| Arrows or WASD | Walk; choose a place, a card or an answer |
| E or Enter | Talk, look, enter, set out, confirm |
| 1 to 6 | Pick a card or an answer directly (5 in battle: Retreat) |
| Esc | Back; where there is nothing to go back from, the settings |
| I | The pack: eat, drink, treat wounds, make camp |
| L | Level up: spend the points of a new level |
| Q | The quest book: what to do next, for whom, what it pays |
| G | Gear, levels and attribute points |
| C, then R | The company screen; R moves someone to the front or back row |
| H | Hunt demons at a place that is already won (war map) |
| M, T | The large map; light a torch (Abyss) |
| T | Skip the lessons |
| O or Esc, or the cog at the top | Settings: sound, brightness, full screen, text and battle speed, save, all keys, quit |
| F11, or Cmd + F (Ctrl + F) | Full screen on or off |

## Code
| Folder | What is in it |
|---|---|
| `scripts/core/` | `main.gd` starts everything and leads from screen to screen; `cfg.gd` holds the tuning numbers and content lists |
| `scripts/data/` | Rules and content without pictures: people, party, save file, skills, gear, levels, missions, bounties, guild, city, village, Abyss |
| `scripts/battle/` | `rules.gd` is the battle itself, `battle.gd` lets you play it, `battle_scene.gd` and `fighter.gd` draw it |
| `scripts/world/` | The places you walk through, the war map, camps and scripted scenes |
| `scripts/ui/` | Character creation, dialogue, cards, pack, gear, company screen, maps, shared look |
| `assets/shaders/` | Scene light, cast shadows, demonblood glow, mist, portal, torchlight |
| `tests/` | See below |

Section numbers in code comments, such as "GDD 6.9", refer to the Game Design Document. The current
one is Revision 154 (25 Dec 2026); it and the Lore Book are kept outside this repository.

The first, real-time version of the prologue is kept as the git tag `realtime-prologue-v0.5`.

## Tests
Old saves must open in every new version. Before you change what a save holds, read the top of `scripts/data/save_steps.gd`,
and add saves of each release to `tests/saves/`.

Tests write to the save file, so give them a scratch folder as `HOME` to keep your own save safe.
```
export HOME=/tmp/unclaimed-test && mkdir -p $HOME

godot --headless --path . --script tests/test_company.gd     # people, needs, injuries, saving
godot --headless --path . --script tests/test_battle.gd      # battle rules and skills
godot --headless --path . --script tests/test_effects.gd     # every skill, attack and monster skill on screen
godot --headless --path . --script tests/test_growth.gd      # levels and experience
godot --headless --path . --script tests/test_gear.gd        # equipment and the smithy
godot --headless --path . --script tests/test_ending.gd      # the end of Act 1
godot --headless --path . --script tests/test_missions.gd    # Act 1, place by place
godot --headless --path . --script tests/test_bounties.gd    # the guild's papers
godot --headless --path . --script tests/test_guild.gd       # recruits and their quests
godot --headless --path . --script tests/test_labyrinth.gd   # the floors, fights and bosses
godot --headless --path . --script tests/test_sound.gd      # every sound, voice and piece of music
godot --headless --path . --script tests/test_files.gd       # opens every file of the game
godot --headless --path . --script tests/test_fuzz.gd        # every character with every move
godot --headless --fixed-fps 30 --path . --script tests/monkey.gd       # presses random keys

DW_AUTOTEST=1 godot --headless --fixed-fps 30 --path .                      # plays the story by itself
DW_AUTOTEST=1 DW_FROM=act1 DW_LAB=1 godot --headless --fixed-fps 30 --path .  # plays Act 1 and trains below
```
`DW_HERO=druid,f` picks the leader for the last two. More settings are explained at the top of
`tests/autotest.gd`.

## Credits
The font Grenze is used under the SIL Open Font License (`assets/fonts/grenze_OFL.txt`). The quest book and the board use
a changed copy of Almendra Bold under the same licence (`assets/fonts/unclaimed_hand_OFL.txt`).
Music and recorded sounds, with their authors and licences, are listed in [CREDITS.md](CREDITS.md).
