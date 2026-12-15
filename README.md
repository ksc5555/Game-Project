# The Demon War - Prologue: The Fall of Home (v0.5)

Original Godot 4 code (GDScript). Side-scrolling real-time squad combat in a dark fantasy,
central/western European setting. Kingdom (readable side view, autonomous units) and Sons of
Valhalla (leader combat plus squad orders and formations) are references for the feel only;
every system here is our own implementation. Design source: `Game_Design_Document_Red_War_Blue_Abyss.pdf`.

## Run it
1. Install Godot 4.3 or newer (standard build, not .NET). Base resolution is 640x360.
2. Open Godot, press Import, pick `project.godot` in this folder.
3. Press F5.

## The prologue
0. **Create your character** - name, man or woman, appearance (White, Black, East Asian) and class
   (Warrior, Spearman, Ranger, Mage, Priest, Thief). The class decides the basic gear; your character
   keeps one fixed head (one haircut per sex) in every class, the look only changes skin and hair colour.
1. **Gather companions** - founding companions idle around the village. Walk up and talk to them (E):
   they speak in speech bubbles and you can ask up to 3 to come with you.
2. **The village** - a quiet morning. Talk to the elder by the tavern (E). Humans only for now.
3. **The forest** - head east past the gate. A demon patrol, then the portal and an army massing.
   Choose: return at once (more preparation time), study their formation (know each raiding party),
   study the runes (a clue, risk of a head wound) or sabotage (a smaller first raid, risk of an arm wound).
4. **Prepare** - back home at dusk. Spend worker-hours (and materials) on: warning the villagers,
   reinforcing the gate, a barricade (work crews build it), organising the militia, an escape trail,
   the chapel relic, the blacksmith's tools, medicines. Volunteers wait by the barracks, range,
   chapel, mage tower and guild: talk to them (E) and hire them (gold for their kit) while there is
   light. N starts the night early.
5. **The invasion** - three finite raiding parties. Between them, one recovery action:
   treat the wounded, repair the gate (2 materials) or rest and eat (1 ration).
6. **The fall** - the whole horde pours out; the village cannot hold. Escape west (the trail
   shortens the run). Order 1 (Follow) brings the garrison with you.
7. **Aftermath** - who made it, their wounds, what you saved. The company is written to
   `user://company.json` for Act 1: Ashes of Home.

The village always falls. Your choices decide the condition you escape in.

## Controls
| Key | Action |
|---|---|
| A / D (or arrows) | Move |
| Shift | Sprint |
| Space (hold) | Attack |
| S (hold) | Block |
| E | Talk to someone / continue a speech bubble |
| 1 2 3 ... (in a speech bubble) | Answer (ask along, hire, ...) |
| 1 2 3 4 | Squad orders: Follow, Hold (here), Advance, Fall back |
| 5 | Rally (morale up, 25 s cooldown) |
| F | Shield wall on/off (shields block 60% while standing, attack slower) |
| N | Begin the night early (during preparation) |
| Number keys / Enter | Choose in menus |
| R | Play again after the aftermath |

## Rules
- **No endless anything.** Every attack is a defined force (Cfg.DETACHMENTS, FINAL_ASSAULT). Demons drop nothing.
- **Gold equips, people are finite.** Volunteers are real people waiting by the buildings; hiring one
  costs gold for their kit, and once hired they are gone from the pool.
- **Workers, materials, time.** Work crews build what preparation ordered and repair with materials,
  only while there is time to work (dusk and lulls). The blacksmith apprentice adds a worker.
- **Squad readiness.** One shared morale (falls when allies die or the gate breaks; Rally and
  victories raise it; below 15 the garrison falls back on its own) and fatigue (rises while fighting,
  slows attacks; resting resets it).
- **Formation.** Infantry hold a line in front of the gate, spears just behind the shields, priests
  behind them, archers and mages on the wall walk. Spears gain reach while holding still.
- **Persistent people.** Companions can take head / body / arm / leg wounds from heavy blows; downed
  companions are carried back wounded after each raid. Garrison troops gain experience (hit harder).
  All of it goes into the company save.

## Look
- Humans only for now (the beastfolk art stays in assets for later). Adults are ~58 px tall with
  realistic proportions; every human sheet comes from the same base bodies so the cast matches.
- Buildings and props are flat 2D elevations sharing one 64-colour palette; every door is taller
  than a person. The east gate is a stone gate tower whose lower half is the wooden gate.
- The demon camp around the portal (tents, bonfire, totem, weapon rack) has demons idling, patrolling
  and drilling; they are scenery and never join the raids.
- Gear is drab: wool, leather, mail and iron.

## Where things are
```
assets/
  sprites/
    characters/
      humans/       <class>_<m|f>_<light|dark|asian>.png  townsfolk (helmets, hoods): companions, volunteers
      humans/hero/  <class>_<m|f>_<light|dark|asian>.png  your character (fixed bareheaded head)
      beastfolk/    (unused for now)
      villagers/    man, woman, man2, woman2, boy, girl, elder (walk + idle)
      demons/       thrall, warclan
    buildings/      tavern (keep), barracks, church, mage_tower, archer_tower, blacksmith, range, guild,
                    cottage, longhouse (thatched homes), wall (east + west), barricade
    props/          campfire, market stalls a/b/c, well, cart, wagon, barrels, crates, lamp, portal,
                    demon_tent, demon_fire, demon_totem, demon_rack (the demon camp)
    foliage/        oaks, beech, birches, pines, spruces, tall and small trees, dead trees, bushes, ferns, rocks, stumps, tufts
    backgrounds/    cloud_1..4 (scattered at random heights), mountains, hills
    ui/             bubble (9-slice speech bubble), bubble_tail, bubble_cue
    tiles/ vfx/
  shaders/          flash, parallax, grade
scripts/
  core/             main.gd (lane, treasury, orders, readiness, talking and hiring), prologue.gd (the story and clock),
                    cfg.gd (every tuning number, candidates, choices, forces)
  units/            unit.gd (shared base), player (class attacks), ally (companions + garrison), npc (people you
                    talk to), demon (raids + camp life), builder, villager
  world/            building, backdrop, sky, parallax_layer, tree_band, cloud_band, foliage, foreground,
                    portal, ground, projectile, fx
  ui/               hud.gd, menu.gd (choice panels; pauses the game), dialogue.gd (speech bubbles),
                    create.gd (character creation)
tests/              autotest.gd (plays the whole prologue), check_anims.gd (validates every sheet)
```
Character sheets: 80 px cells, feet on row 70, facing right; rows walk (8), attack (8), idle (4),
hurt (2), death (6), block (4). Human sheets are built by `Cfg.anim_def()`; the rest are in `ANIMS`
in `scripts/core/cfg.gd`.

## Self-tests
- `DW_AUTOTEST=1 DW_SPEED=8 godot --headless --path .` plays the prologue and prints `RESULT: ESCAPED`.
  Options: `DW_HERO=ranger,f,dark` (class, sex, look), `DW_PICK=bertram,jun,anselm` (companions),
  `DW_RECRUIT=archer,priest,thief` (hire those volunteers at dusk).
  Screenshots: run with a window and `DW_SHOTS=/some/dir` (add `DW_CREATE=1` to include the creation
  screen, `DW_SLOWTALK=1` to leave speech bubbles up long enough to capture).
- `godot --headless --path . --script tests/check_anims.gd` prints `ANIM CHECK: PASS`.
