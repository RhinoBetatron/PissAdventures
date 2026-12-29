class_name FinalBill extends Enemy

## The last boss: a cash register printing a giant receipt. Every attack is
## a line item, printed above it before it fires, so you can read what's
## coming. The longer the run took, the more the bill has added on. At half
## health it offers to end the fight for all your coupons; turn it down (or
## be too broke) and it gets faster.

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")
const RACCOON: PackedScene = preload("res://Scenes/Entities/Enemies/raccoon.tscn")
const ROOMBA: PackedScene = preload("res://Scenes/Entities/Enemies/roomba.tscn")

enum Move {
	## a ring of bullets
	SERVICE_CHARGE,
	## fans of bullets aimed at you
	LATE_FEE,
	## a spinning spiral
	PAPER_CUTS,
	## a wall of bullets sweeping across the room, with one gap
	TAX,
	## calls in a raccoon and a roomba, who go after your coupons
	SUBTOTAL,
}

const LINE_ITEM: Dictionary = {
	Move.SERVICE_CHARGE: "SERVICE CHARGE",
	Move.LATE_FEE: "LATE FEE",
	Move.PAPER_CUTS: "PAPER CUTS",
	Move.TAX: "TAX",
	Move.SUBTOTAL: "SUBTOTAL",
}
const MOVES: Array[Move] = [Move.SERVICE_CHARGE, Move.LATE_FEE, Move.TAX, Move.PAPER_CUTS, Move.SUBTOTAL]

@export var boss_name: String = "THE FINAL BILL"
@export var move_speed: float = 10.0
## rest between line items
@export var pattern_gap: float = 1.3
## how long a line item is shown before it fires
@export var telegraph_time: float = 0.8
@export var ring_bullets: int = 14
@export var fan_bullets: int = 5
@export var fan_spread: float = 0.18
@export var fan_volleys: int = 3
@export var spiral_time: float = 2.0
@export var spiral_interval: float = 0.08
@export var wall_spacing: float = 10.0
## bullets left out of the swept wall so there's a way through
@export var wall_gap: int = 3
## every this many minutes of run time adds a line item to the bill
@export var minutes_per_line: float = 5.0
@export var max_extra_lines: int = 4
## the pay-off at half health costs all your coupons, but at least this many
@export var min_payment: int = 30
## how long the pay-off offer stays open
@export var payment_window: float = 6.0
@export var enraged_speedup: float = 1.4
@export var print_fps: float = 6.0

var health: HealthComponent
var hitbox: HitboxComponent
var extra_lines: int = 0
var is_busy: bool = false
var is_enraged: bool = false
var has_offered_payment: bool = false
var is_paid: bool = false
var speed_factor: float = 1.0
var pattern_timer: float
var move_index: int = 0
var animation_time: float = 0.0
var payment: BillPayment
## the line item about to fire, shown under the receipt and on the boss
## bar until it does
var line_label: Label
var current_line_item: String = ""
## set by the RoomDirector so summons and the tax wall fit the boss room
var spawner: EnemySpawner
var spawn_positions: SpawnPositions
var room: FloorPlan.Room

signal enraged

func _ready() -> void:
	super()
	health = $HealthComponent
	hitbox = $HitboxComponent
	pattern_timer = pattern_gap
	line_label = make_line_label()
	add_child(line_label)
	extra_lines = get_extra_lines(RunState.run_time)
	# every extra line makes each item a bit worse
	ring_bullets += 2 * extra_lines
	fan_bullets += extra_lines
	fan_volleys += extra_lines / 2
	if extra_lines > 0:
		print_line("+%d ITEMS (%d MIN)" % [extra_lines, int(RunState.run_time / 60.0)], Color("#f66"), -68)

func get_extra_lines(run_time: float) -> int:
	return mini(int(run_time / (minutes_per_line * 60.0)), max_extra_lines)

func _process(delta: float) -> void:
	animation_time += delta
	sprite.frame = int(animation_time * print_fps * (2.0 if is_busy else 1.0)) % sprite.hframes

func _physics_process(delta: float) -> void:
	var target: Player = PlayerRegistry.get_nearest_player(global_position)
	if is_busy or target == null or is_paid:
		velocity = Vector2.ZERO
	else:
		velocity = global_position.direction_to(target.global_position) * move_speed * speed_factor
	move_with_knockback(delta)
	if !has_offered_payment and health.health <= health.MAX_HEALTH * 0.5:
		offer_payment()
	if !is_busy and target != null and !is_paid:
		pattern_timer -= delta * speed_factor
		if pattern_timer <= 0.0:
			do_next_move()

func do_next_move() -> void:
	var move: Move = MOVES[move_index % MOVES.size()]
	move_index += 1
	is_busy = true
	current_line_item = "%s ..... %d.00" % [LINE_ITEM[move], randi_range(5, 99)]
	line_label.text = current_line_item
	line_label.show()
	Audio.play(&"spawn_warning", 0.0, 6.0)
	await get_tree().create_timer(telegraph_time / speed_factor, false).timeout
	line_label.hide()
	current_line_item = ""
	if !is_inside_tree() or is_paid: return
	match move:
		Move.SERVICE_CHARGE:
			fire_ring(0.0)
			if is_enraged:
				await get_tree().create_timer(0.3, false).timeout
				fire_ring(PI / ring_bullets)
		Move.LATE_FEE:
			await late_fee()
		Move.PAPER_CUTS:
			await paper_cuts()
		Move.TAX:
			tax()
		Move.SUBTOTAL:
			subtotal()
	is_busy = false
	pattern_timer = pattern_gap

func make_line_label() -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(160, 10)
	label.position = Vector2(-80, 4)
	label.z_index = 5
	label.label_settings = LabelSettings.new()
	label.label_settings.font = FONT
	label.label_settings.font_size = 8
	label.label_settings.font_color = Color("#fbf236")
	label.label_settings.outline_size = 2
	label.label_settings.outline_color = Color.BLACK
	label.hide()
	return label

## a one-off message floating up from the receipt
func print_line(text: String, color: Color, height: float = -56.0) -> void:
	DamageNumbers.display_text(text, global_position + Vector2(0, height), color)

#region Line items
func fire_bullet(at: Vector2, angle: float) -> void:
	var bullet: Attack = attack_scene.instantiate() as Attack
	bullet.rotation = angle
	# placed before it enters the tree so its first wall check starts here
	bullet.position = at
	get_parent().add_child(bullet)

func get_muzzle() -> Vector2:
	return global_position + Vector2(0, -30)

func fire_ring(offset: float) -> void:
	Audio.play(&"enemy_shot", 0.06, 4.0)
	for i in ring_bullets:
		fire_bullet(get_muzzle(), offset + TAU * i / ring_bullets)

func late_fee() -> void:
	for volley in fan_volleys:
		var target: Player = PlayerRegistry.get_nearest_player(global_position)
		if target == null or !is_inside_tree(): return
		var aim: float = get_muzzle().direction_to(target.global_position).angle()
		Audio.play(&"enemy_shot")
		for i in fan_bullets:
			fire_bullet(get_muzzle(), aim + fan_spread * (i - (fan_bullets - 1) / 2.0))
		await get_tree().create_timer(0.35 / speed_factor, false).timeout

func paper_cuts() -> void:
	var angle: float = randf() * TAU
	var time: float = 0.0
	while time < spiral_time and is_inside_tree() and !is_paid:
		fire_bullet(get_muzzle(), angle)
		fire_bullet(get_muzzle(), angle + PI)
		angle += 0.45
		time += spiral_interval
		await get_tree().create_timer(spiral_interval, false).timeout

## a wall of bullets from one side of the room to the other, with a gap
func tax() -> void:
	if room == null: return
	var rect: Rect2 = get_room_world_rect()
	var from_left: bool = randf() < 0.5
	var x: float = rect.position.x + 4.0 if from_left else rect.end.x - 4.0
	var count: int = int(rect.size.y / wall_spacing)
	var gap_start: int = randi_range(1, maxi(count - wall_gap - 1, 1))
	Audio.play(&"enemy_shot", 0.0, 4.0)
	for i in count:
		if i >= gap_start and i < gap_start + wall_gap: continue
		var at := Vector2(x, rect.position.y + (i + 0.5) * wall_spacing)
		if room.has_tile(SpawnPositions.world_to_tile(at)):
			fire_bullet(at, 0.0 if from_left else PI)

func get_room_world_rect() -> Rect2:
	var top_left: Vector2 = SpawnPositions.tile_to_world(room.rect.position) - Vector2.ONE * SpawnPositions.TILE_SIZE / 2.0
	return Rect2(top_left, Vector2(room.rect.size) * SpawnPositions.TILE_SIZE)

func subtotal() -> void:
	if spawner == null: return
	for scene in [RACCOON, ROOMBA]:
		var enemy: Enemy = scene.instantiate()
		spawner.scale_enemy_for_floor(enemy)
		spawner.make_aggressive(enemy)
		var at: Vector2 = global_position + Vector2(randf_range(-30, 30), 20)
		if spawn_positions != null and room != null:
			at = spawn_positions.get_random_position_in_room(room, [global_position], 24.0)
		spawner.spawn_extra_enemy(enemy, at)
#endregion

#region Payment
func get_payment_price() -> int:
	return maxi(RunState.coupons, min_payment)

## half health: "PAYMENT DUE", pay everything you have to end the fight now
func offer_payment() -> void:
	has_offered_payment = true
	print_line("PAYMENT DUE", Color("#9be35a"))
	Audio.play(&"boss_intro")
	payment = BillPayment.create(self)
	get_parent().add_child(payment)
	payment.global_position = get_payment_position()
	await get_tree().create_timer(payment_window, false).timeout
	if is_paid or !is_inside_tree(): return
	if is_instance_valid(payment):
		payment.queue_free()
	enrage()

func get_payment_position() -> Vector2:
	if room != null:
		return SpawnPositions.tile_to_world(room.get_center())
	return global_position + Vector2(0, 40)

## called by the BillPayment when a player pays: the fight ends here
func pay_off() -> void:
	is_paid = true
	print_line("PAID IN FULL", Color("#9be35a"))
	Audio.play(&"buy")
	health.damage(health.health)
	hitbox.check_if_dead()

func enrage() -> void:
	is_enraged = true
	speed_factor = enraged_speedup
	ring_bullets += 4
	print_line("OVERDUE", Color("#f66"))
	Audio.play(&"boss_intro")
	GameFeel.shake(0.5)
	enraged.emit()
#endregion
