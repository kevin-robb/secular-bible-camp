extends Node
class_name MenuScenesManager

@export var initial_menu: Control
signal switch_active_scene(cur_scene: Control, new_scene: Control)
signal set_game_paused(paused: bool)
signal start_game(prev_scene: Control)
signal end_game

@onready var menus: Node = $Menus
@onready var pause_menu: PauseMenu = $Menus/PauseMenu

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
	pause_menu.toggle_visible(false)  # but don't start with pause menu up
	switch_active_scene.connect(_switch_menu_scene)
	set_game_paused.connect(_toggle_pause)
	start_game.connect(_start_game)
	end_game.connect(_end_game)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause(not game_paused)
	elif event.is_action_pressed("dev_force_quit"):
		get_tree().quit()  # kill the game


## Pause or un-pause the game
func _toggle_pause(paused: bool) -> void:
	game_paused = paused
	if game_paused:
		Engine.time_scale = 0
		TimeManager.process_mode = Node.PROCESS_MODE_DISABLED
		if main_game:
			main_game.process_mode = Node.PROCESS_MODE_DISABLED
			pause_menu.toggle_visible(true)
	else:
		Engine.time_scale = 1
		TimeManager.process_mode = Node.PROCESS_MODE_INHERIT
		if main_game:
			main_game.process_mode = Node.PROCESS_MODE_INHERIT
			pause_menu.toggle_visible(false)

## Fade out, init the MainGame, fade in, start time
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
	TimeManager.start_game_time()

## Switch the active scene, handling visibility and process mode
func _switch_menu_scene(cur_scene: Control, new_scene: Control):
	cur_scene.visible = false
	cur_scene.process_mode = Node.PROCESS_MODE_DISABLED
	new_scene.visible = true
	new_scene.process_mode = Node.PROCESS_MODE_INHERIT
	if "previous_menu" in new_scene and not new_scene.previous_menu:
		new_scene.previous_menu = cur_scene

## Kill the MainGame to prep to go back to the main menu
func _end_game() -> void:
	level_transition_anim_player.play("fade_out")
	await level_transition_anim_player.animation_finished
	_toggle_pause(true)
	if main_game:
		main_game.queue_free()
	# TODO stop all audio
