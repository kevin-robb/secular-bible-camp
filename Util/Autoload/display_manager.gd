extends Node

## Whether the dev console is open
var console_is_open: bool = false
## Whether the player is typing in a menu's text field, so keys shouldn't do anything else
var is_typing: bool = false


## Typing keys taken out of ui_* actions while the console is open: [[action, event], ...]
var _suspended_ui_key_events: Array[Array] = []


func on_console_opened() -> void:
	console_is_open = true
	_suspend_ui_typing_keys()


func on_console_closed() -> void:
	console_is_open = false
	_restore_ui_typing_keys()


## Call when starting and when done typing in a text field, so that every key can be typed (see below)
func set_typing(on: bool) -> void:
	is_typing = on
	if on:
		_suspend_ui_typing_keys()
	elif not console_is_open:
		_restore_ui_typing_keys()


## Text fields react to the built-in ui_* actions (e.g. LineEdit stops editing on ui_cancel), so a
## typing key bound to one (like Q for ui_cancel) can't be typed into the console: it loses focus and
## the character is dropped. While the console is open, take such keys out of the ui_* actions.
func _suspend_ui_typing_keys() -> void:
	_restore_ui_typing_keys()
	for action: StringName in InputMap.get_actions():
		if not String(action).begins_with("ui_"):
			continue
		for event in InputMap.action_get_events(action):
			if _is_typing_key(event):
				InputMap.action_erase_event(action, event)
				_suspended_ui_key_events.append([action, event])


func _restore_ui_typing_keys() -> void:
	for entry in _suspended_ui_key_events:
		if InputMap.has_action(entry[0]) and not InputMap.action_has_event(entry[0], entry[1]):
			InputMap.action_add_event(entry[0], entry[1])
	_suspended_ui_key_events.clear()


## A key that types a character (letter, digit, symbol, space) without Ctrl/Alt/Meta
func _is_typing_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if not key or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return false
	var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	return code >= KEY_SPACE and code <= KEY_ASCIITILDE


func _exit_tree() -> void:
	_restore_ui_typing_keys() # don't leave the input map changed (e.g. if keybindings are saved on quit)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # this node will run while game is paused or unpaused
	if DevSettings.current.capture_mouse:
		get_window().grab_focus()
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED
	_apply_vsync()
	DevSettings.current.changed.connect(_apply_vsync)
	Console.console_opened.connect(on_console_opened)
	Console.console_closed.connect(on_console_closed)


func _apply_vsync() -> void:
	var mode: DisplayServer.VSyncMode = DisplayServer.VSYNC_ENABLED if DevSettings.current.vsync else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != mode:
		DisplayServer.window_set_vsync_mode(mode)


func _input(event: InputEvent) -> void:
	if is_typing:
		return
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
		DirAccess.make_dir_recursive_absolute(DevSettings.current.screenshots_dir)
		img.save_png(DevSettings.current.screenshots_dir + "/" + GlobalSettings.datetime() + ".png")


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
