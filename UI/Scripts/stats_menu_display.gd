extends Control


var item_slots : Array[ItemSlot] = []

@onready var v_box_container: VBoxContainer = $VBoxContainer
## Keyed references to all child nodes created during initialization.
var stat_icon_nodes: Dictionary[String, StatsMenuEntry] = {}


func _ready():
	for child in v_box_container.get_children():
		if child is StatsMenuEntry:
			stat_icon_nodes[child.stat_key] = child
			#stat_icon_nodes.append(child)

	# init all the stats
	var initial_stat_value: float = 0.0
	for stat_key in stat_icon_nodes.keys():
		update_stat(stat_key, initial_stat_value)

## Update the value of given stat
func update_stat(stat_key: String, stat_value: float) -> void:
	stat_icon_nodes[stat_key].stat_value = stat_value
