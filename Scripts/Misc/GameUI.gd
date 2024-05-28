class_name GameUI extends Control

@export var experience_hook: ExperienceHook
@export var progress_bar: ProgressBar

func _ready() -> void:
	progress_bar.global_position.x = 30
	progress_bar.global_position.y = 40

func _process(_delta: float) -> void:
	
	progress_bar.value = experience_hook.get_normalized_exp() 
