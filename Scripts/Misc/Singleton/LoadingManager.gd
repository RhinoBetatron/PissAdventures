extends Node

signal progress_changed(new_value)
signal loading_done

var loading_screen_scene = "res://Scenes/Menu/loading_screen.tscn"
var loading_screen = load(loading_screen_scene)
var loaded_resource: PackedScene

var scene_path: String
var progress: Array = []
var use_sub_threads: bool = true

func load_scene(_scene_path: String) -> void:
	scene_path = _scene_path
	var new_loading_screen: LoadingScreen = loading_screen.instantiate() as LoadingScreen
	get_tree().get_root().add_child(new_loading_screen)
	
	loading_done.connect(new_loading_screen.handle_finished_loading)
	
	await Signal(new_loading_screen, "is_ready")
	
	start_load()
	
func start_load() -> void:
	var state = ResourceLoader.load_threaded_request(scene_path, "", false)
	if state == OK:
		set_process(true)

func _process(delta: float) -> void:
	var load_status = ResourceLoader.load_threaded_get_status(scene_path, progress)
	match load_status:
		0, 2: #? THREAD_LOAD_INVALID_RESOURCE, THREAD_LOAD_FAILED
			print('error')
			set_process(false)
			return
		1: #? THREAD_LOAD_IN_PROGRESS
			print("in progress")
			emit_signal("progress_changed", progress[0])
		3: #? THREAD_LOAD_LOADED
			print("loaded")
			loaded_resource = ResourceLoader.load_threaded_get(scene_path)
			emit_signal("progress_changed", 1.0)
			emit_signal("loading_done")
			get_tree().change_scene_to_packed(loaded_resource)
