# Layers

Objects in Godot have "layers" to describe what they interact with.

## Define project layers
Project Settings -> Layer Names -> 2D Physics
Assign meaningful names to the layers.
This project uses:
1. Player
2. Player Projectile
3. Enemy
4. Enemy Projectile
5. --
6. --
7. Object
8. Walls
9. Light Blockers (objects that cast shadows, see `PlayerLight`)

## Assign nodes to layers
Different nodes will have several collision shapes inside them.
The main types are:
- hitbox (something enters this to hurt the owner)
- hurtbox (when something enters this, it gets hurt)
- floor collision (stops the owner from moving into other objects)
- interaction area (when the player enters this area, they can interact with the object)

Each inheritor of CollisionObject2D will have two collision options:
- Layer: the layer(s) this object is in
- Mask: the layer(s) this object affects

So, in my project, key nodes have the following layer structure:

Player:  (highest-level node stats affect FloorCollision)
- Layer 1 and 3  (stopped by Player and Enemies)
- Mask 8  (stopped by walls)
Player.Hitbox:
- Layer 1  (signaled by things with Mask 1)
- Mask -

InteractionArea:
- Layer -  (doesn't trigger anything else)
- Mask 1  (can be interacted with by the player)

Bullet:  (only spawned by player's attack)
- Layer -
- Mask 8  (collides with walls)
Bullet.Hurtbox:
- Layer -
- Mask 3  (hurts things on Layer 3)

MeleeWeaponArea.Hurtbox:  (player's melee attacks)
- Layer -
- Mask 3  (hurts things on Layer 3)

AoEDamage:
- Layer 2  (this is a player projectile/attack)
- Mask 3  (this will trigger Enemy hitboxes)

BreakableObject:
- Layer 3 and 8
- Mask 3, 7, 8  (collide with enemies, objects, walls)
BreakableObject.Hitbox:
- Layer 3  (on enemy layer so player's attacks hit it just like Enemy)
- Mask -
BreakableObject.InteractionArea:
- Layer -
- Mask 1  (can be interacted with by Player)
BreakableObject.Hurtbox:
- Layer -
- Mask 1  (hurts the player's hitbox)

Enemy:
- Layer 3  (signaled by things with Mask 3)
- Mask 3, 7, 8  (collide with other enemies, objects, walls)
Enemy.Hitbox:
- Layer 3  (signaled by things with Mask 3)
- Mask -
Enemy.hurtbox:
- Layer -
- Mask 1  (triggers the player's hurtbox)
Enemy.InteractionArea:
- Layer -
- Mask 1  (can be interacted with by Player)

TileMapLayer:  (the backgrounds and whatnot)
- Layer 8
- Mask -


## Assigning collision layers in code
Each layer represents a binary digit. This allows a single integer to hold the information about all enabled layers.
Example:
```
collision_mask = 0  # nothing enabled
collision_mask = 1  # value 1 = bit 0 = Player
collision_mask = 4  # value 4 = bit 2 = Enemy
collision_mask = 5  # value 5 = bits 0 and 2 = Player and Enemy
```


## Draw order
Things in a level are y-sorted by their `position.y`, so that has to be where they touch the ground:
- Entities: a sprite whose feet are not at the entity's origin needs `EntityStats.ground_y` (e.g. chickens and cows).
- Bullets, item drops, and effects: `z_index` 2, above everything on the ground.

Don't use `top_level` for things in a level: it takes them out of the sorting.
Things that stand still should be on whole pixels (`Entity.snap_to_pixel()`), or they wobble as the camera moves.
