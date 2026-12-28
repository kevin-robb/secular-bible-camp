@tool
class_name AnimationSound
extends Resource
## A sound that plays when an entity's animation reaches a frame, e.g. the swing of an attack
## (see EntityStats.animation_sounds)

## Name of the animation, e.g. "attack", "preparing_attack", "walk_right"
@export var animation: StringName = &"attack"
## Frame of the animation, starting from 0
@export_range(0, 100, 1, "or_greater") var frame: int = 0
@export var sound: SoundEffect
