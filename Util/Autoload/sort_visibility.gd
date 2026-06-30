extends Node2D
## Autoloaded singleton that runs all the time, sorting z-index
## for player and all enemies to enforce proper visibility.
## TODO this technically works but is horrible on performance, especially when all the trees are included

# https://www.reddit.com/r/godot/comments/11s237b/comment/m3gae2x/?utm_source=share&utm_medium=web3x&utm_name=web3xcss&utm_term=1&utm_content=share_button
# Global.fix_ordering($Interactives.get_children()+[$Player]+$NPCs.get_children(),0)

@onready var player: Player = get_tree().get_first_node_in_group("player")


func _ready() -> void:
	self.call_deferred("queue_free") # ENTIRE NODE IS DISABLED


func _process(_delta: float) -> void:
	return # DISABLED
	@warning_ignore("unreachable_code")
	var items = [player]
	for node in get_tree().root.get_children():
		if node is Enemy or node is BreakableObject:
			node.z_index = 2
			node.z_as_relative = false
			node.y_sort_enabled = true
			items.append(node)
	fix_ordering(items, 2)


func fix_ordering(items: Array, minimum: int) -> void:
	for item: Node in items:
		item.z_index = minimum

	var current_index: int = minimum
	var repeat: bool = true
	while repeat:
		repeat = false
		for j: int in range(len(items)):
			if j > 0:
				if items[j].global_position.y < items[j - 1].global_position.y:
					var tmp_item: Node = items[j]
					items[j] = items[j - 1]
					items[j - 1] = tmp_item
					repeat = true

	for item: Node in items:
		item.z_index = current_index
		current_index += 1
