extends Node

## Whether the dev console is open
var console_is_open: bool = false


func on_console_opened() -> void:
	console_is_open = true


func on_console_closed() -> void:
	console_is_open = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # this node will run while game is paused or unpaused
	if GlobalSettings.WIN_CAPTURE_FOCUS:
		get_window().grab_focus()
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED
	Console.console_opened.connect(on_console_opened)
	Console.console_closed.connect(on_console_closed)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen") and not GlobalSettings.is_window_embedded():
		# toggle between windowed and full-screen, keeping the choice in sync with the options menu
		var index: int = GlobalSettings.WINDOW_MODES.FULLSCREEN
		if GlobalSettings.is_fullscreen_window_mode(GlobalSettings.get_current_window_mode_index()):
			index = GlobalSettings.WINDOW_MODES.WINDOWED
		GlobalSettings.set_window_mode(index)
		ConfigFileHandler.save_setting("video", "window_mode", index)
	elif not console_is_open and event.is_action_pressed("dev_toggle_visible_collisions") and GlobalSettings.DEVELOPER_MODE:
		## (this keybind disabled while typing in the dev console)
		toggle_2d_collision_shape_visibility()
	elif event.is_action_pressed("screenshot"):
		var img: Image = get_viewport().get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(GlobalSettings.SCREENSHOTS_DIR)
		img.save_png(GlobalSettings.SCREENSHOTS_DIR + "/" + GlobalSettings.datetime() + ".png")


# Currently godot can't toggle visibility of 2D collision shapes at runtime, this is a workaround.
# https://github.com/godotengine/godot-proposals/issues/11790#issuecomment-2663234347
# See https://github.com/godotengine/godot-proposals/issues/2072
func toggle_2d_collision_shape_visibility() -> void:
	var tree: SceneTree = get_tree() # core.get_tree()
	tree.debug_collisions_hint = not tree.debug_collisions_hint
	# Traverse tree to call queue_redraw on instances of CollisionShape2D and CollisionPolygon2D.
	var node_stack: Array[Node] = [tree.get_root()]
	while not node_stack.is_empty():
		var node: Node = node_stack.pop_back()
		if is_instance_valid(node):
			if node is TileMapLayer:
				if tree.debug_collisions_hint:
					@warning_ignore("unsafe_property_access")
					node.collision_visibility_mode = TileMapLayer.DebugVisibilityMode.DEBUG_VISIBILITY_MODE_FORCE_SHOW
				else:
					@warning_ignore("unsafe_property_access")
					node.collision_visibility_mode = TileMapLayer.DebugVisibilityMode.DEBUG_VISIBILITY_MODE_DEFAULT
			if node is CollisionShape2D or node is CollisionPolygon2D:
				@warning_ignore("unsafe_method_access")
				node.queue_redraw()
			node_stack.append_array(node.get_children())
	#core.notify("2D Debug Draw: " + str(tree.debug_collisions_hint))
	Console.print_line("2D Debug Draw: " + str(tree.debug_collisions_hint))


## Set pause state for a subtree
## @param root - Root node of subtree
## @param pause - Whether to pause or unpause subtree
## @param stop_gui - Whether to also stop GUI interactivity (e.g., buttons) while paused
func set_pause_subtree(root: Node, pause: bool, stop_gui: bool = false) -> void:
	var process_setters: Array[StringName] = [
		"set_process",
		"set_physics_process",
		"set_process_input",
		"set_process_unhandled_input",
		"set_process_unhandled_key_input",
		"set_process_shortcut_input",
	]
	for setter: StringName in process_setters:
		root.propagate_call(setter, [!pause])
	if stop_gui:
		root.propagate_call("set", ["mouse_filter", Control.MOUSE_FILTER_IGNORE if pause else Control.MOUSE_FILTER_PASS])
