class_name MeleeWeaponArea
extends Node2D

@export var hurtbox: Hurtbox

## Stats for the weapon that generated this attack area
var stats: WeaponStats

var current_lifetime: float = 0.0


func _ready() -> void:
	assert(stats)
	if hurtbox:
		hurtbox.hit_enemy.connect(on_enemy_hit)
	assert(stats.damage >= 0)


func _process(delta: float) -> void:
	current_lifetime += delta
	if current_lifetime >= stats.lifetime:
		remove()


## Callback from hurtbox when hitting an enemy
func on_enemy_hit(_attack: Attack) -> void:
	HitPause.slow_down_timer(DevSettings.current.hit_pause_speed, DevSettings.current.hit_pause_time)

## Signal emitted when we've reached end of life and are about to be deleted
signal expired()


## Called when object should be freed, e.g., after lifespan timeout
func remove() -> void:
	expired.emit()
	queue_free()
