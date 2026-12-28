extends ProgressBar

class_name HealthBar

@onready var label: Label = $Label

@export var health: Health
const DEFAULT_COLOR := Color("f77664")
@export var color: Color = DEFAULT_COLOR
@export var y_offset: float = -17.405

@export var show_verbose_info: bool = false

var max_health: float = 0.0


func _ready() -> void:
	if health:
		health.health_changed.connect(on_health_changed)
		health.max_health_changed.connect(on_max_health_changed)
		health.died.connect(on_death)
	if color:
		self_modulate = color
	if y_offset:
		position.y = y_offset
	# don't need the label if verbose info is off
	if not show_verbose_info:
		label.queue_free()
	# initially invisible until taking damage
	visible = false


## Called when this owner's HealthComponent changes the current hp
func on_health_changed(new_health: float) -> void:
	value = new_health / max_health
	if show_verbose_info:
		#var health_str = "%.2f" % new_health
		label.text = "Health: " + str(int(new_health))
	# make health bar only visible when not at full health
	if new_health < max_health:
		visible = true


## Called when this owner's HealthComponent changes the max hp
func on_max_health_changed(new_max_health: float) -> void:
	self.max_health = new_max_health


## Called when this owner's HealthComponent reaches 0 hp
func on_death() -> void:
	# fade out the health bar and then free it
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.05).set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_OUT)
	tween.play()
