class_name Roomba extends Enemy

## Ignores you and hoovers up whatever is lying on the floor: XP, coupons,
## hearts, keys. Kill it and everything spills back out, so it's a race to
## grab the loot before it does.

@export var move_speed: float = 28.0
## how far away it notices something to hoover up
@export var sniff_range: float = 220.0
@export var blink_fps: float = 2.5

## seconds between looks for the nearest pickup
const SNIFF_INTERVAL: float = 0.3
## about its own width, so it can reach pickups lying against a wall
const HOOVER_DISTANCE: float = 12.0

var target: Pickup
var sniff_timer: float = 0.0
var animation_time: float = 0.0
## [kind, value, on_collect] for everything it has hoovered up
var bag: Array = []

func _physics_process(delta: float) -> void:
	sniff_timer -= delta
	if sniff_timer <= 0.0 or !is_instance_valid(target):
		sniff_timer = SNIFF_INTERVAL
		target = find_pickup()
	if is_instance_valid(target):
		velocity = global_position.direction_to(target.global_position) * move_speed
		if global_position.distance_to(target.global_position) < HOOVER_DISTANCE:
			hoover(target)
	else:
		# nothing to eat, so it bumbles towards you instead
		var player: Player = PlayerRegistry.get_nearest_player(global_position)
		velocity = global_position.direction_to(player.global_position) * move_speed * 0.6 if player != null else Vector2.ZERO
	move_with_knockback(delta)
	animation_time += delta
	sprite.frame = int(animation_time * blink_fps) % sprite.hframes

## the nearest pickup that isn't already flying to a player
func find_pickup() -> Pickup:
	var best: Pickup = null
	var best_distance: float = sniff_range
	for node in get_tree().get_nodes_in_group(Pickup.GROUP):
		var pickup := node as Pickup
		if pickup == null or pickup.is_attracted or pickup.is_queued_for_deletion(): continue
		var distance: float = global_position.distance_to(pickup.global_position)
		if distance < best_distance:
			best = pickup
			best_distance = distance
	return best

func hoover(pickup: Pickup) -> void:
	bag.append([pickup.kind, pickup.value, pickup.on_collect])
	pickup.remove_from_group(Pickup.GROUP)
	pickup.queue_free()
	target = null
	Audio.play(&"hoover")

func die() -> void:
	spill()
	super()

func spill() -> void:
	for entry in bag:
		var pickup := Pickup.create(entry[0], entry[1], entry[2])
		pickup.position = global_position
		get_parent().add_child.call_deferred(pickup)
	bag.clear()
