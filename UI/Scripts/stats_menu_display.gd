extends Control

class_name StatsMenuDisplay

@onready var v_box_container: VBoxContainer = $VBoxContainer
## Keyed references to all child nodes created during initialization.
var stat_icon_nodes: Dictionary[String, StatsMenuEntry] = { }

## Player health node, used to set max health stat display
@export var health_node: Health
## Player movement node, used to set speed stat display
@export var player_movement: Node


func _ready() -> void:
	for child in v_box_container.get_children():
		if child is StatsMenuEntry:
			stat_icon_nodes[child.stat_key] = child

	# init all the stats
	var initial_stat_value: float = 0.0
	for stat_key: String in stat_icon_nodes.keys():
		set_stat_value(stat_key, initial_stat_value)
	if health_node:
		set_stat_value("Health", health_node.max_health)
	if player_movement:
		set_stat_value("PlayerSpeed", player_movement.max_speed)

	UpgradeManager.update_stat_menu_entry.connect(update_stat)


## Get the current value of given stat
func get_stat_value(stat_key: String) -> float:
	return stat_icon_nodes[stat_key].stat_value


## Set the value of given stat
func set_stat_value(stat_key: String, stat_value: float) -> void:
	stat_icon_nodes[stat_key].stat_value = stat_value


## Increase/decrease the value of given stat
func update_stat(stat_key: String, stat_value_increase: float) -> void:
	stat_icon_nodes[stat_key].stat_value += stat_value_increase
