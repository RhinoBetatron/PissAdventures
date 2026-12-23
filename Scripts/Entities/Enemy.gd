class_name Enemy extends CharacterBody2D

@export var sprite: Sprite2D
@export var experience: int
@export var score: int
@export var attack_scene: PackedScene

@export var attack_cooldown: float = 1.5
var is_attack_on_cooldown: bool

var id: int

enum SpriteDirection {
	LEFT,
	RIGHT,
	UP,
	DOWN
}
var sprite_direction: int = SpriteDirection.LEFT

signal _die(experience: int)
signal die_no_args()

func spawn_attack(spawn_offset: Vector2 = Vector2.ZERO) -> void:
	if !is_instance_valid(Global.player): return
	is_attack_on_cooldown = true
	var target_position: Vector2 = Global.player.global_position
	var attack_starting_point = Vector2(global_position.x, global_position.y)
	var exit_angle = (target_position - attack_starting_point).angle()
	var instantiated_attack: Attack = attack_scene.instantiate() as Attack
	instantiated_attack.rotation = exit_angle
	add_child(instantiated_attack)
	instantiated_attack.global_position = attack_starting_point + spawn_offset
	await get_tree().create_timer(attack_cooldown).timeout
	is_attack_on_cooldown = false

func die():
	_on_death()
	_die.emit(experience)
	die_no_args.emit()
	queue_free()
	
func _on_death():
	EnemyStore.enemies.erase(self)
