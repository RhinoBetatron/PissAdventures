extends Node

const loading_screen_scene: PackedScene = preload("res://Scenes/Menu/loading_screen.tscn")

var loading_screen: LoadingScreen

var is_loading: bool = false

func _enter_tree() -> void:
	loading_screen = loading_screen_scene.instantiate() as LoadingScreen
	add_sibling.call_deferred(loading_screen)

func load_scene(path: String) -> void:
	is_loading = true
	loading_screen.activate()
	await loading_screen.activated
	get_tree().paused = false
	Global.reset()
	get_tree().change_scene_to_file(path)
	while get_tree().current_scene == null:
		await get_tree().process_frame
	loading_screen.deactivate()
	is_loading = false

