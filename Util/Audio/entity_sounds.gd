class_name EntitySounds
extends Node
## Plays an entity's occasional idle sounds, aggro sound, and animation sounds (see the Sounds group in
## EntityStats). Added by the Entity itself, if it has any of these.

## Don't repeat the aggro sound within this time, e.g. if it keeps losing sight of the player [s]
const AGGRO_COOLDOWN: float = 5.0

var entity: Entity
var _time_to_idle_sound: float = 0.0
var _last_aggro_ticks: int = -1000000
## Whether frame 0 of the animation that just started was already handled
var _first_frame_done: bool = false


static func is_needed(stats: EntityStats) -> bool:
	return stats.idle_sound != null or stats.aggro_sound != null or not stats.animation_sounds.is_empty()


func _init(p_entity: Entity) -> void:
	entity = p_entity
	name = "EntitySounds"


func _ready() -> void:
	# somewhere within the interval, so entities that spawn together don't all sound off together
	_time_to_idle_sound = randf_range(0.0, entity.stats.idle_sound_interval.y)
	set_process(entity.stats.idle_sound != null)
	if entity.stats.animation_sounds:
		entity.animated_sprite_2d.frame_changed.connect(_on_frame_changed)
		entity.animated_sprite_2d.animation_changed.connect(_on_animation_changed)


func _process(delta: float) -> void:
	if not is_calm():
		return
	_time_to_idle_sound -= delta
	if _time_to_idle_sound <= 0.0:
		var interval: Vector2 = entity.stats.idle_sound_interval
		_time_to_idle_sound = randf_range(interval.x, maxf(interval.x, interval.y))
		SoundManager.play_at(entity.stats.idle_sound, entity.global_position, SoundManager.GROUP_ENTITY)


## Whether it's just wandering or standing around
func is_calm() -> bool:
	if not entity.alive or entity.stunned or entity.talking or entity.attacking:
		return false
	var machine: EntityStateMachine = entity.state_machine if is_instance_valid(entity.state_machine) else null
	return not machine or not machine.current_state or machine.current_state.name in [&"Wander", &"Idle"]


func play_aggro() -> void:
	var ticks: int = Time.get_ticks_msec()
	if entity.alive and ticks - _last_aggro_ticks >= AGGRO_COOLDOWN * 1000.0:
		_last_aggro_ticks = ticks
		SoundManager.play_at(entity.stats.aggro_sound, entity.global_position, SoundManager.GROUP_ENTITY)


func _on_frame_changed() -> void:
	if entity.animated_sprite_2d.frame == 0:
		_first_frame_done = true
	_play_for_frame(entity.animated_sprite_2d.frame)


## An animation that starts while the last one was also on frame 0 doesn't change the frame, so check for that
func _on_animation_changed() -> void:
	_first_frame_done = false
	_check_first_frame.call_deferred()


func _check_first_frame() -> void:
	if not _first_frame_done and entity.animated_sprite_2d.frame == 0:
		_first_frame_done = true
		_play_for_frame(0)


func _play_for_frame(frame: int) -> void:
	for s in entity.stats.animation_sounds:
		if s and s.frame == frame and s.animation == entity.animated_sprite_2d.animation:
			SoundManager.play_at(s.sound, entity.global_position, SoundManager.GROUP_ENTITY)
