# Entities

`entity.tscn` and `entity.gd` form one generic scene used for every creature, enemy, and world
object (trees, rocks, chests, etc). Everything that makes one entity different from another
lives in its **EntityStats** resource in `res://Resources/EntityStats/`. You never need a new scene
or script for a new entity unless it needs genuinely new behavior.

## 1. Add the art

Put the sprite sheets in the assets submodule (see `res://Assets/README.md`), e.g.
`Assets/<Author>/<pack_name>/`, and let Godot import them. For pixel art, set the texture filter to
Nearest in the import settings if the project default doesn't already do so.

## 2. Create the EntityStats resource

1. In the FileSystem dock, right-click `Resources/EntityStats/` → **Create New → Resource… →
   EntityStats**, named in `snake_case` (e.g. `ball_and_chain_bot.tres`). Alternatively, duplicate a
   similar existing one (a cow for a creature, a rock pile for a breakable object) and modify it.
2. **Register it** in `Util/Registry/registry.gd`. **Append** a value to the end of `enum EntityID`
   (never insert or reorder, since that changes the IDs of the others), then add its path to
   `ENTITY_PATHS`. The enum key becomes its name (`BALL_AND_CHAIN_BOT` → `ball_and_chain_bot`).
   Until it's registered, the game logs "Entity file is not in the registry".

## 3. Set the parameters

Work through the inspector groups. The ones that matter most:

| Group                       | Key settings                                                                                    |
|-----------------------------|-------------------------------------------------------------------------------------------------|
| (top)                       | `category`: BREAKABLE / INDESTRUCTABLE / TREE / CHEST special hit behavior                      |
| Behavior                    | `can_move` (creature/enemy vs. static object), `player_response`, `aggro_on_hit`                |
| Health & Combat             | `breakable`, `max_health`, `death_loot_table`; `do_contact_damage` + `damage` for enemies       |
| Melee Attack                | `has_melee_attack`, `melee_attack_range`, wind-up/cooldown, damage, area (see below)            |
| Interactivity               | `interactible`, `interact_behavior`, `interact_loot_table`, `LINES` (for TALK)                  |
| On-Hit Effects              | `stunnable`, `stun_time`                                                                        |
| Movement / Vision Ranges    | speeds, `detection_radius` / `chase_radius` (only used if `can_move`)                           |
| World Placement & Collision | `width/height_in_tiles` (footprint world generation reserves), `has_collision`, `blocks_player` |

Set these **before** creating the sprite frames (next step), because they decide which animations
are required.

## 4. Set up the sprites

1. Under **Visuals → sprite_frames**, choose **New SpriteFrames**. It is filled automatically with
   the empty animations this entity needs, with the correct loop modes:

| When                                     | Animation (loop)                                       |
|------------------------------------------|--------------------------------------------------------|
| always                                   | `idle` (loops)                                         |
| `breakable` or `can_move`                | `death` (once)                                         |
| `can_move`                               | `walk_right` (loops); `stunned` (loops) if `stunnable` |
| `interactible` + DROP_LOOT               | `interact` (once), `interact_done` (either)            |
| `interactible` + DROP_LOOT_AND_DISAPPEAR | `interact` (once)                                      |
| `interactible` + TALK                    | `talking` (loops)                                      |
| `can_move` + `has_melee_attack`          | `attack` (once); `preparing_attack` (loops)\*          |

   Optional, used if present: `walk_left/up/down`, `run_right/left/up/down`,
   `idle_right/left/up/down`, `start_preparing_attack` (once). Without `walk_left`, `walk_right`
   is mirrored. \*Optional animations left with no frames are removed when the game loads the entity,
   so the default is used instead (e.g. `idle` instead of an empty `preparing_attack`).
2. Click the SpriteFrames value to open the **SpriteFrames** panel, select each animation, and use
   **Add frames from sprite sheet** (grid icon) to pick its frames. Adjust FPS as needed (default 5).
3. Changed the settings later? Press **Add Missing Animations** (below `sprite_frames`). It adds
   newly required animations and fixes loop modes, without removing anything.

Other Visuals options:
- `atlas_texture_variants`: same-layout recolors picked at random, e.g. cow colors
- `pick_random_static_idle_frame`: each `idle` frame is a different look, e.g. pebbles
- `flip_sprite_randomly`: intended only for static objects
- `death_anim_offset`: if sprite cells don't line up well visually
- `z_index`: e.g., if a sprite should hover/fly above others

Startup validation logs a warning for any required animation that's missing and an error for a wrong
loop mode (once per entity type), so check the console after the first test.

## 5. Configure the collision shapes

Each entity has four optional areas, each a `Shape2D` plus a position offset in the stats:

| Stats field            | Node in entity.tscn                | Purpose                                                                                                                                         | Needed when                          |
|------------------------|------------------------------------|-------------------------------------------------------------------------------------------------------------------------------------------------|--------------------------------------|
| `floor_collision_area` | `FloorCollision`                   | physics body; keep it to the **footprint at the base** so the player can walk behind the top half                                               | `has_collision`                      |
| `hitbox_area`          | `Hitbox/CollisionShape2D`          | where the player's attacks can **hit this entity**                                                                                              | `breakable` (or should take hits)    |
| `hurtbox_area`         | `Hurtbox/CollisionShape2D`         | touching it **hurts the player**                                                                                                                | `do_contact_damage` / `aggro_on_hit` |
| `interaction_area`     | `InteractionArea/CollisionShape2D` | standing in it shows the interact prompt                                                                                                        | `interactible`                       |
| `melee_attack_area`    | `MeleeHurtbox/CollisionShape2D`    | hurts the player during the active frames of `attack`; draw it for the **unflipped** sprite (it's mirrored when the entity faces the other way) | `has_melee_attack`                   |

The entity's origin (0, 0) should be at the **bottom-middle** (its "feet"), because that's what
y-sorting and world placement use.

**Procedure** (`Entity` is a `@tool` script, so it previews the stats live and writes positions back):
1. Create all needed shapes in the EntityStats inspector (NOT IN THE ENTITY OR EDITOR SCENE)
2. Open `entity_editor.tscn` and swap the scratch Entity's stats for the one to edit
    - Alternatively, make new scratch scene (Scene → New Scene, root Node2D), drag `entity.tscn` into it, and set the
   instance's `stats` to your new resource. The sprite and shapes appear. Then Right-click the Entity and select
   **Editable Children** so its child nodes can be selected.
3. Drag the nodes and shape handles in the 2D view:
   - select **AnimatedSprite2D** and move it so the entity is centered and the feet sit on the origin.
   - select each **CollisionShape2D** and move/resize it.
   - to edit the Melee attack shapes, you can first select **AnimatedSprite2D** and change the displayed
     animation & frame to make it easier to line up the attack hurtbox

   Positions are copied into the stats continuously, and since the shapes are the stats' own
   resources, resizing edits them directly.
4. **Save the EntityStats**: select the `.tres` and click the save icon in the inspector, or use
   Ctrl+S, which saves edited resources too. Confirm with `git diff` that the `.tres` changed. The
   scratch scene doesn't need saving.

Don't do this by setting `stats` on `entity.tscn` itself; if you do, clear it again before saving
that scene, or every entity would get your new one as its default.

## Melee attacks

For an enemy that swings a weapon (e.g. `ball_and_chain_bot`), set `has_melee_attack` (it also needs
`can_move` and `player_response` = CHASE; that combination makes it hostile even without
`do_contact_damage`). Then:

1. Chase until in position (`melee_attack_targeting`), then enter the **Attacking** state:
   - **OVERLAP** (default): chase to the nearer of the two spots beside the player where
     `melee_attack_area` (facing the player) covers the player's hitbox, and attack once it does.
     Use this for attacks that only reach one way, like a side swing.
   - **DISTANCE**: attack once within `melee_attack_range`, from any direction (for attacks that
     reach all around).
2. `start_preparing_attack` once (if present) → `preparing_attack` for `melee_attack_windup_time`.
3. `attack`: `melee_attack_area` is active during each hit window in `melee_attack_active_frames`,
   given as (first, last) frame pairs, 0-based, where last = -1 means the end of the animation.
   Each window can hit the player once, for `melee_attack_damage` / `melee_attack_knockback`.
   For example, `[(0, 0), (4, 4)]` is a double hit on frames 0 and 4, and `[(0, 1), (4, 5)]` is two
   hits lasting 2 frames each. Later hits in a swing ignore the invincibility the player got from
   earlier ones.
4. If the player is still in range: `preparing_attack` for `melee_attack_cooldown`, then attack
   again. If not: back to Chase. A swing always finishes; the start and preparing animations are
   interrupted as soon as the player leaves. For OVERLAP, "leaves" means no longer covered by the
   area and more than `melee_reposition_distance` from the attack spot; for DISTANCE, beyond
   `melee_attack_range` × 1.25.

Getting hit still stuns it (if `stunnable`), which cancels the attack. `do_contact_damage` works
independently, so an enemy can have both.

## 6. Make it appear in the game

- **Test it:** in-game, open the dev console and run `spawn <name>`, e.g. `spawn ball_and_chain_bot`.
  It spawns at the player.
- **World generation:** add it to one or more biomes in `Resources/Biomes/*.tres`. Use `objects` for
  objects or `enemies` for enemies (chance per free cell; enemies are scaled by the level's
  `LevelStats.enemy_spawn_multiplier`), or `landmarks` for a single one placed in the middle of each
  instance of that biome.
- **Level transitions** (e.g. the well) are configured per level in `LevelStats.transitions`, not in
  the entity.
