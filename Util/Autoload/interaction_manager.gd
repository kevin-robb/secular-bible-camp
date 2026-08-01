extends Node2D

@onready var player: Player
@onready var label: Label = $Label

var base_text: String

## All interaction areas will register themselves with the manager
## when the player enters the area, and unregister when the player leaves.
var active_areas: Array[Area2D] = []
## Flag to prevent interaction while processing a previous interaction.
var can_interact: bool = true


## Read the config keybinding for "interact" to set the base interact prompt text.
## This will be called by keybindings_menu.gd on startup, and anytime the keybind is changed.
func set_base_text() -> void:
	var events: Array = InputMap.action_get_events("interact")
	var interact_key: String = "-" if events.is_empty() else events[0].as_text().trim_suffix(" (Physical)")
	base_text = "[" + interact_key + "] "
	# TODO fix dynamic text replacement later
	base_text = "[E / A] "


func register_area(area: InteractionArea) -> void:
	active_areas.push_back(area)


func unregister_area(area: InteractionArea) -> void:
	var index: int = active_areas.find(area)
	if index != -1:
		active_areas.remove_at(index)


func _process(_delta: float) -> void:
	if not player:
		return # wait for the game to be active
	if active_areas.size() > 0 and can_interact and not DialogManager.is_dialog_active:
		active_areas.sort_custom(_sort_by_distance_to_player)
		label.text = base_text + active_areas[0].action_name
		label.global_position = active_areas[0].global_position
		label.global_position.y -= 36
		label.global_position.x -= label.size.x / 2 * label.scale.x
		label.show()
	else:
		label.hide()


func _sort_by_distance_to_player(area1: InteractionArea, area2: InteractionArea) -> bool:
	var area1_to_player: float = player.global_position.distance_to(area1.global_position)
	var area2_to_player: float = player.global_position.distance_to(area2.global_position)
	return area1_to_player < area2_to_player


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and can_interact:
		if active_areas.size() > 0:
			can_interact = false
			label.hide()
			await active_areas[0].interact.call()
			can_interact = true
