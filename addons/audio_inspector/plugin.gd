@tool
extends EditorPlugin
## Adds audio controls to the inspector (see audio_inspector_plugin.gd)

const AudioInspectorPlugin = preload("audio_inspector_plugin.gd")

var _inspector_plugin: EditorInspectorPlugin
var _player: AudioStreamPlayer


func _enter_tree() -> void:
	_player = AudioStreamPlayer.new()
	_player.finished.connect(func() -> void: _player.stream = null) # don't keep the file loaded
	add_child(_player)
	_inspector_plugin = AudioInspectorPlugin.new()
	_inspector_plugin.player = _player
	add_inspector_plugin(_inspector_plugin)


func _exit_tree() -> void:
	remove_inspector_plugin(_inspector_plugin)
	_inspector_plugin = null
	_player.queue_free()
