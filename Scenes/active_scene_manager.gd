extends Node
class_name MenuScenesManager

@export var initial_menu: Control
signal switch_active_scene(cur_scene: MenuBase, new_scene: MenuBase)
signal set_game_paused(paused: bool)
signal start_game(cur_scene: MenuBase)
signal end_game(cur_scene: MenuBase, go_to_main_menu: bool)

@onready var menus: Node = $Menus
@onready var pause_menu: PauseMenu = $Menus/PauseMenu
@onready var death_screen: DeathScreen = $Menus/DeathScreen
@onready var main_menu: MainMenu = $Menus/MainMenu
@onready var main_menu_background: TextureRect = $MainMenuBackground

## Reference to currently active menu
var current_active_menu: MenuBase

## Once created, stores the main game scene
var main_game: Node2D
const MAIN_GAME = preload("res://Scenes/main_game.tscn")

@onready var level_transition_anim_player: AnimationPlayer = $LevelTransitionFade/AnimationPlayer

## Whether we are in a menu, so game is paused
var game_paused : bool = true
## Whether the pause key can be pressed to pause the game
var can_pause : bool = false

## Whether the dev console is open
var console_is_open: bool = false
func on_console_opened() -> void:
	console_is_open = true
func on_console_closed() -> void:
	console_is_open = false
# TODO can't press q in the console terminal even if it's rebound off quit??
# TODO add "give" command to give player upgrades/items
# TODO use fuzzy search and autofill for different spawn options?

func _ready() -> void:
	Console.console_opened.connect(on_console_opened)
	Console.console_closed.connect(on_console_closed)
	var dev_skip_menu: bool = GlobalSettings.DEVELOPER_MODE and GlobalSettings.DEV_SKIP_MAIN_MENU
	assert(initial_menu, "Must set initial menu")
	for c: MenuBase in menus.get_children():
		assert(c is MenuBase)
		c.toggle_visible(c == initial_menu && !dev_skip_menu)
	if !dev_skip_menu:
		_toggle_pause(true, false)  # start paused, but don't show pause menu
	switch_active_scene.connect(_switch_menu_scene)
	set_game_paused.connect(_toggle_pause)
	start_game.connect(_start_game)
	end_game.connect(_end_game)
	# if dev setting active, immediately start the game
	if dev_skip_menu:
		_start_game(initial_menu, true)


func _input(event: InputEvent) -> void:
	if console_is_open: return
	if event.is_action_pressed("pause") and can_pause:
		set_game_paused.emit(not game_paused)
	elif event.is_action_pressed("dev_force_quit") and GlobalSettings.DEVELOPER_MODE:
		get_tree().quit()  # kill the game

## Pause or un-pause the game
## @param pause True to pause, False to unpause
## @param show_pause_menu Whether to show the pause menu if pausing during game
func _toggle_pause(paused: bool, show_pause_menu: bool = true) -> void:
	game_paused = paused
	if game_paused:
		Engine.time_scale = 0
		TimeManager.process_mode = Node.PROCESS_MODE_DISABLED
		if main_game:
			main_game.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
			pause_menu.toggle_visible(show_pause_menu)
	else:
		Engine.time_scale = 1
		TimeManager.process_mode = Node.PROCESS_MODE_INHERIT
		if main_game:
			main_game.process_mode = Node.PROCESS_MODE_INHERIT
			if current_active_menu and current_active_menu != pause_menu:
				current_active_menu.toggle_visible(false)
			pause_menu.toggle_visible(false)

## Fade out, init the MainGame, fade in, start time
## @param cur_scene Current scene to fade out and disable first
## @param skip_fade_out (optional) skip fading out first (e.g., for dev
##                      testing to boot straight into the game)
func _start_game(cur_scene: MenuBase, skip_fade_out: bool = false) -> void:
	if not skip_fade_out:
		level_transition_anim_player.play("fade_out")
		await level_transition_anim_player.animation_finished
	main_menu_background.visible = false
	cur_scene.toggle_visible(false)
	main_game = MAIN_GAME.instantiate()
	var world_gen: WorldGeneration = main_game.find_child("WorldGeneration")
	world_gen.level_transition_anim_player = level_transition_anim_player
	self.add_child(main_game)
	_toggle_pause(false)
	TimeManager.start_game_time()
	# once the game instance has started, we can get the player and connect its death signal
	var player: Player = get_tree().get_first_node_in_group("player")
	player.player_death.connect(_death_screen)
	can_pause = true
	# connect the pause signal to the player hud / crafting menu
	var player_hud: PlayerHUD = get_tree().get_first_node_in_group("player_hud")
	set_game_paused.connect(player_hud.toggle_pause)

## Switch the active scene, handling visibility and process mode
func _switch_menu_scene(cur_scene: MenuBase, new_scene: MenuBase) -> void:
	cur_scene.toggle_visible(false)
	new_scene.toggle_visible(true)

## Kill the MainGame and go back to the main menu
## @param cur_scene Previous scene to disable
## @param go_to_main_menu True to switch to main menu, False to exit
func _end_game(cur_scene: MenuBase, go_to_main_menu: bool = false) -> void:
	can_pause = false
	level_transition_anim_player.play("fade_out")
	await level_transition_anim_player.animation_finished
	cur_scene.toggle_visible(false)
	_toggle_pause(true, false)  # pause game, but don't show pause menu
	if main_game:
		main_game.queue_free()
	# TODO stop all audio
	if go_to_main_menu:
		# switch back to main menu
		main_menu_background.visible = true
		main_menu.toggle_visible(true)
		level_transition_anim_player.play_backwards("fade_out")
	else:
		# exit the game
		get_tree().quit()

## On death, call this to open the DeathScreen
func _death_screen() -> void:
	can_pause = false
	_toggle_pause(true, false)  # pause game, but don't show pause menu
	death_screen.toggle_visible(true)
