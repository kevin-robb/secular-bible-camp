extends Node
class_name MenuScenesManager

@export var initial_menu: Control
signal switch_active_scene(cur_scene: Control, new_scene: Control)
signal set_game_paused(paused: bool)
signal start_game(prev_scene: Control)

@onready var menus: Node = $Menus

## Once created, stores the main game scene
var main_game: Node2D
const MAIN_GAME = preload("res://Scenes/main_game.tscn")

@onready var level_transition_anim_player: AnimationPlayer = $LevelTransitionFade/AnimationPlayer

## Whether we are in a menu, so game is paused
var game_paused := true

func _ready() -> void:
	assert(initial_menu, "Must set initial menu")
	for c in menus.get_children():
		c.visible = false
		c.process_mode = Node.PROCESS_MODE_DISABLED
	initial_menu.visible = true
	initial_menu.process_mode = Node.PROCESS_MODE_INHERIT
	_toggle_pause(true)  # start paused
	switch_active_scene.connect(_switch_menu_scene)
	set_game_paused.connect(_toggle_pause)
	start_game.connect(_start_game)

## Pause or un-pause the game
func _toggle_pause(paused: bool) -> void:
	game_paused = paused
	if game_paused:
		Engine.time_scale = 0
		TimeManager.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		Engine.time_scale = 1
		TimeManager.start_game_time()
		TimeManager.process_mode = Node.PROCESS_MODE_INHERIT

func _start_game(prev_scene: Control) -> void:
	level_transition_anim_player.play("fade_out")
	await level_transition_anim_player.animation_finished
	prev_scene.visible = false
	prev_scene.process_mode = Node.PROCESS_MODE_DISABLED
	main_game = MAIN_GAME.instantiate()
	var world_gen = main_game.find_child("WorldGeneration")
	world_gen.level_transition_anim_player = level_transition_anim_player
	self.add_child(main_game)
	_toggle_pause(false)

## Switch the active scene, handling visibility and process mode
func _switch_menu_scene(cur_scene: Control, new_scene: Control):
	cur_scene.visible = false
	cur_scene.process_mode = Node.PROCESS_MODE_DISABLED
	new_scene.visible = true
	new_scene.process_mode = Node.PROCESS_MODE_INHERIT
