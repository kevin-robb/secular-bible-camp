extends Node

## Whether to allow dev keypresses such as showing collision shapes
@export var allow_dev_actions: bool = true
## Whether the game will capture focus during gameplay
@export var capture_focus : bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # this node will run while game is paused or unpaused
	if capture_focus:
		get_window().grab_focus()
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED

func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("toggle_fullscreen"):
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	elif Input.is_action_just_pressed("ui_cancel"):
		get_tree().quit()  # kill the game on q/Escape
	elif Input.is_action_just_pressed("toggle_visible_collisions") and allow_dev_actions:
		toggle_2d_collision_shape_visibility()


# Currently godot can't toggle visibility of 2D collision shapes at runtime, this is a workaround.
# https://github.com/godotengine/godot-proposals/issues/11790#issuecomment-2663234347
# See https://github.com/godotengine/godot-proposals/issues/2072
func toggle_2d_collision_shape_visibility() -> void:
	var tree := get_tree()  # core.get_tree()
	tree.debug_collisions_hint = not tree.debug_collisions_hint
	# Traverse tree to call queue_redraw on instances of CollisionShape2D and CollisionPolygon2D.
	var node_stack: Array[Node] = [tree.get_root()]
	while not node_stack.is_empty():
		var node: Node = node_stack.pop_back()
		if is_instance_valid(node):
			if node is TileMapLayer:
				if tree.debug_collisions_hint:
					node.collision_visibility_mode = TileMapLayer.DebugVisibilityMode.DEBUG_VISIBILITY_MODE_FORCE_SHOW
				else:
					node.collision_visibility_mode = TileMapLayer.DebugVisibilityMode.DEBUG_VISIBILITY_MODE_DEFAULT
			if node is CollisionShape2D or node is CollisionPolygon2D:
				node.queue_redraw()
			node_stack.append_array(node.get_children())
	#core.notify("2D Debug Draw: " + str(tree.debug_collisions_hint))
	print("2D Debug Draw: " + str(tree.debug_collisions_hint))

	


## Set pause state for a subtree
## @param root - Root node of subtree
## @param pause - Whether to pause or unpause subtree
## @param stop_gui - Whether to also stop GUI interactivity (e.g., buttons) while paused
func set_pause_subtree(root: Node, pause: bool, stop_gui: bool = false) -> void:
	var process_setters = ["set_process",
	"set_physics_process",
	"set_process_input",
	"set_process_unhandled_input",
	"set_process_unhandled_key_input",
	"set_process_shortcut_input",]
	for setter in process_setters:
		root.propagate_call(setter, [!pause])
	if stop_gui:
		root.propagate_call("set", ["mouse_filter", Control.MOUSE_FILTER_IGNORE if pause else Control.MOUSE_FILTER_PASS])
