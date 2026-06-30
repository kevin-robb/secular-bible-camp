extends Node

## Max distance to render visuals for parent node.
## Expressed as ratio of furthest dist on screen (player to corner)
@export var max_render_distance_visuals: float = 1.2
## Furthest distance (pixels squared) from the player to render entity visuals
var visuals_render_dist_thresh_px_sq: float

## Max distance to render physics/collision for parent node.
## Expressed as ratio of furthest dist on screen (player to corner)
@export var max_render_distance_physics: float = 3.0
## Furthest distance (pixels squared) from the player to render entity physics
var physics_render_dist_thresh_px_sq: float

## Backup of original process mode, so we can resore it when re-enabling the node.
var orig_process_mode: Node.ProcessMode
## Reference to the player node so we can compute distance to the player.
@onready var player: Player = get_tree().get_first_node_in_group("player")


func _ready() -> void:
	orig_process_mode = owner.process_mode
	@warning_ignore("unsafe_method_access")
	var dist_player_to_corner_px: float = (owner.get_viewport_rect().size * 0.5).length() * 0.5
	visuals_render_dist_thresh_px_sq = (dist_player_to_corner_px * max_render_distance_visuals) ** 2
	physics_render_dist_thresh_px_sq = (dist_player_to_corner_px * max_render_distance_physics) ** 2


func _physics_process(_delta: float) -> void:
	@warning_ignore("unsafe_property_access")
	var dist_to_player: float = owner.global_position.distance_squared_to(player.global_position)
	# Overall physics/collision render distance
	if dist_to_player > physics_render_dist_thresh_px_sq:
		owner.process_mode = Node.PROCESS_MODE_DISABLED
		@warning_ignore("unsafe_property_access")
		owner.visible = false
	else:
		owner.process_mode = orig_process_mode
		# Visibility render distance
		@warning_ignore("unsafe_property_access")
		owner.visible = dist_to_player < visuals_render_dist_thresh_px_sq
