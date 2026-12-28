class_name EntityStateMachine
extends Node

@export var initial_state: EntityState

var current_state: EntityState
var states: Dictionary = { }


func _ready() -> void:
	for child in get_children():
		if child is EntityState:
			states[child.name.to_lower()] = child
			child.transitioned.connect(on_child_transition)

	if owner is Entity and owner.stats:
		if not owner.stats.can_move:
			if owner.stats.interact_behavior != EntityStats.INTERACT_BEHAVIOR.TALK:
				set_process(false)
				set_physics_process(false)
				return
			# Stationary talking entity stays in idle instead of wandering
			var idle_state: EntityState = states.get("idle")
			if idle_state:
				current_state = idle_state
				current_state.enter()
				return

	if initial_state:
		current_state = initial_state
		current_state.enter()


func _process(delta: float) -> void:
	if owner is Entity and not owner.alive:
		return
	if current_state:
		current_state.process_state(delta)


func _physics_process(delta: float) -> void:
	if owner is Entity and not owner.alive:
		return
	if current_state:
		current_state.physics_process_state(delta)


func on_child_transition(state: EntityState, new_state_name: String) -> void:
	if state != current_state:
		return

	var new_state: EntityState = states.get(new_state_name.to_lower())
	if !new_state:
		return

	if current_state:
		current_state.exit()

	# noticing the player, for entities that are always hostile (others: see Entity.enable_aggro)
	if owner is Entity and owner.aggro and owner.entity_sounds and state.name in [&"Wander", &"Idle"] and new_state.name == &"Chase":
		owner.entity_sounds.play_aggro()

	new_state.enter()
	current_state = new_state
