# The Demon War & The Abyssal Descent (rework in progress)

Original Godot 4 code (GDScript). A dark fantasy side-view pixel-art RPG: one company of
survivors, two campaigns. The war above is played as roguelite expeditions on a persistent
war map; the Abyss below is twenty fixed floors with a dangerous way back. Both use one
side-view, turn-based party battle. Mobile first, then Steam; the prototype uses the keyboard.

Design source: *Game Design Document, Revision 25* (15 Dec 2026). Section numbers in code
comments refer to it.

The old real-time prologue (squad combat on a walkable village lane) is kept in git as the tag
`realtime-prologue-v0.5`.

## Run it
1. Install Godot 4.3 or newer (standard build, not .NET). Base resolution is 640x360.
2. Open Godot, press Import, pick `project.godot` in this folder.
3. Press F5.

## What works now
1. **Create your leader**: name, sex, colour, class and the human gift (+1 to one attribute).
   Classes use the race's own names (a human warrior is a Soldier; soldiers choose sword or spear).
   Humans only until the other races have class sprites.
2. **Choose founding villagers**: up to 3 of the 7 candidates.
3. **The company screen**: the party in its front and back rows, each member's Health, Stamina,
   Mana / Faith / Qi, Mind, attributes, injuries and gear; gold, supplies and the party's needs.
   Everything is saved to `user://save.json` at once; the next start offers Continue.

## Controls
| Key | Action |
|---|---|
| Up / Down, Left / Right | Choose and change (creation); choose a member (company screen) |
| Typing | Your name (creation) |
| Number keys / Enter | Choose in menus |
| R | Move the chosen member to the other row |
| Click | Choose a member |

## Rework plan (GDD 10.4)
1. **Shared data** - done: characters, party, needs, injuries, save (`scripts/data`).
2. **Turn-based battle** - next: front and back rows, Attack / Skill / Item / Defend, turn order by
   Agility, injuries and Mind in battle, bodies to carry.
3. **War map** - Act 1 region: nodes and roads, click travel, still area scenes with Continue,
   rations, alert, Scout / Burn / Rescue, Hold the line with the garrison.
4. **Prologue** - rebuilt in the war's format: still village scenes, the portal choice,
   preparations, the invasion as Hold the line, the escape as a small map.
5. Abyss, hubs, the Grand City.

## Code
- `scripts/core/cfg.gd` - every tuning number and content list (races, classes, kits, needs,
  injuries, companions, sprite sheets).
- `scripts/data/` - `character_data.gd` (one person), `party_state.gd` (rows, reserve, supplies,
  needs), `company.gd` (treasury, rewinds, story flags, save file).
- `scripts/ui/` - character creation, the company screen, the choice menu, speech bubbles, UI kit.
- `scripts/world/` - sky, landscape, ground, foliage, portal: scenery for the still scenes.

## Tests
```
godot --headless --path . --script tests/test_company.gd   # rules: races, classes, needs, injuries, save
godot --headless --path . --script tests/check_anims.gd    # every sprite sheet loads and has its rows
DW_AUTOTEST=1 godot --headless --path .                    # creation -> companions -> company screen -> save
```
