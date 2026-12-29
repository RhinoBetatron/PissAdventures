class_name SpikeField extends Node2D

## A room's spike traps. While the room is locked they cycle: down, a red
## warning, then up and hurting anyone standing on them, players and enemies
## alike. Once the room is cleared they stay down for good.

const TEXTURE: Texture2D = preload("res://Assets/Entities/spikes.png")
const FRAME_SIZE: int = 16

enum Phase {
	DOWN,
	WARNING,
	UP,
}

const FRAME: Dictionary = {Phase.DOWN: 0, Phase.WARNING: 1, Phase.UP: 2}

@export var down_time: float = 1.6
@export var warning_time: float = 0.5
@export var up_time: float = 0.7
@export var player_damage: int = 10
@export var enemy_damage: int = 20

var room: FloorPlan.Room
var director: RoomDirector
var tiles: Dictionary = {}
var phase: Phase = Phase.DOWN
var timer: float = 0.0
## who has been stabbed during the current UP phase
var hit_this_cycle: Dictionary = {}
var player_attack: Attack
var enemy_attack: Attack

static func create(_room: FloorPlan.Room, _director: RoomDirector) -> SpikeField:
	var field := SpikeField.new()
	field.room = _room
	field.director = _director
	for tile in _room.spikes:
		field.tiles[tile] = true
	return field

func _ready() -> void:
	# above the floor tiles, below everything standing on them
	z_index = 0
	timer = down_time
	player_attack = make_attack(player_damage)
	enemy_attack = make_attack(enemy_damage)

## a stand-in attack for the hitbox system; never added to the tree
func make_attack(amount: int) -> Attack:
	var attack := Attack.new()
	attack.name = "Spikes"
	attack.damage = amount
	attack.lifetime = -1.0
	return attack

func _exit_tree() -> void:
	player_attack.free()
	enemy_attack.free()

func is_armed() -> bool:
	return director.active_room == room

func _physics_process(delta: float) -> void:
	if !is_armed():
		if phase != Phase.DOWN:
			set_phase(Phase.DOWN)
		return
	timer -= delta
	if timer <= 0.0:
		match phase:
			Phase.DOWN: set_phase(Phase.WARNING)
			Phase.WARNING: set_phase(Phase.UP)
			Phase.UP: set_phase(Phase.DOWN)
	if phase == Phase.UP:
		stab()

func set_phase(new_phase: Phase) -> void:
	phase = new_phase
	timer = {Phase.DOWN: down_time, Phase.WARNING: warning_time, Phase.UP: up_time}[phase]
	if phase == Phase.UP:
		hit_this_cycle.clear()
	queue_redraw()

func stab() -> void:
	Audio.play(&"spike")
	for player in PlayerRegistry.get_living_players():
		hit_if_on_spikes(player, player.hitbox, player_attack)
	for enemy in director.wave:
		if is_instance_valid(enemy) and enemy.is_inside_tree():
			for child in enemy.get_children():
				if child is HitboxComponent:
					hit_if_on_spikes(enemy, child, enemy_attack)

func hit_if_on_spikes(body: Node2D, hitbox: HitboxComponent, attack: Attack) -> void:
	if hit_this_cycle.has(body): return
	if !tiles.has(SpawnPositions.world_to_tile(body.global_position)): return
	# froggies in the air and dashing players jump the spikes
	if !hitbox.can_take_damage(): return
	hit_this_cycle[body] = true
	hitbox.take_damage(attack)

func _draw() -> void:
	var region := Rect2(FRAME[phase] * FRAME_SIZE, 0, FRAME_SIZE, FRAME_SIZE)
	for tile in tiles:
		draw_texture_rect_region(TEXTURE, Rect2(Vector2(tile) * FRAME_SIZE, Vector2.ONE * FRAME_SIZE), region)
