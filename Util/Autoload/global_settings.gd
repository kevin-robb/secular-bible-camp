extends Node

## Globally accessible options


## Preloaded scenes
const MAIN_SCENE: PackedScene = preload("res://Scenes/main.tscn")
const MAIN_MENU: PackedScene = preload("res://UI/Scenes/main_menu.tscn")

#var MAIN_SCENE = load("res://Scenes/main.tscn").instantiate()
#var MAIN_MENU = load("res://UI/Scenes/main_menu.tscn").instantiate()
#var OPTIONS_MENU = load("res://UI/Scenes/options_menu.tscn").instantiate()
#var current_scene = null
#
#func _ready():
	#switch_scene(MAIN_MENU)
#
#func switch_scene(new_scene):
	#if new_scene.is_inside_tree():
		#return
#
	##Add new scene below old scene to keep 
	##the same index once old_scene is removed
	#if current_scene and current_scene.is_inside_tree():
		##add_child_below_node(new_scene, current_scene)
		#add_sibling(new_scene)
		#remove_child(current_scene)
	#else:
		#add_child(new_scene)
	#current_scene = new_scene
