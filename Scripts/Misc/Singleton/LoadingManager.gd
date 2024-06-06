extends Node

var loading_screen: LoadingScreen

var is_loading: bool = false

func load_scene(path: String) -> void:
	is_loading = true
	loading_screen = get_loading_screen()
	loading_screen.activate()
	await loading_screen.activated
	get_tree().paused = false
	Global.reset()
	get_tree().change_scene_to_file(path)
	while get_tree().current_scene == null:
		await get_tree().process_frame
	loading_screen = get_loading_screen()
	loading_screen.deactivate()
	is_loading = false

func get_loading_screen() -> LoadingScreen:
	return get_tree().get_first_node_in_group(&"loading_screen")
