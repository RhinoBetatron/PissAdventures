class_name BotController extends PlayerController

## A stand-in player for automated playtests. Walks the floor with
## pathfinding, clears fight rooms by kiting and shooting the nearest enemy,
## grabs treasure, buys hearts when hurt, then heads for the exit.

enum Strategy {
	## clear every fight room before taking the exit
	CLEAR_ALL,
	## go straight for the exit room
	RUSH_EXIT,
}

const NO_DEVICE: int = 99
const WAYPOINT_REACHED: float = 5.0
const THREAT_RANGE: float = 120.0
## the bot likes to fight from about this far away: close enough that enemies
## notice it and its shots land, far enough to dodge
const PREFERRED_RANGE: float = 75.0
## how far ahead (seconds) it predicts bullets, and how close counts as a hit
const DODGE_LOOKAHEAD: float = 0.8
const DODGE_RADIUS: float = 14.0
const DIRECTIONS: Array[Vector2] = [
	Vector2.RIGHT, Vector2(1, 1), Vector2.DOWN, Vector2(-1, 1),
	Vector2.LEFT, Vector2(-1, -1), Vector2.UP, Vector2(1, -1),
]

var strategy: Strategy = Strategy.CLEAR_ALL
var player: Player
var main: Node
var director: RoomDirector
var floors: FloorManager
var generator: LevelGenerator

var direction: Vector2 = Vector2.ZERO
var aim: Vector2 = Vector2.RIGHT
var path: Array[Vector2i] = []
var path_target: Vector2i = Backpack.NO_CELL
var repath_timer: float = 0.0
var visited_treasure: Dictionary = {}
## targets it gave up on because it couldn't make progress towards them
var ignored: Dictionary = {}
var last_tile: Vector2i
var idle_time: float = 0.0
const GIVE_UP_TIME: float = 4.0

func _init() -> void:
	device = NO_DEVICE

func setup(_main: Node, _player: Player) -> void:
	main = _main
	player = _player
	director = main.get_node("RoomDirector")
	floors = main.get_node("FloorManager")
	generator = main.get_node("LevelGenerator")

#region PlayerController
func get_direction() -> Vector2:
	return direction

func get_aim_direction(_from: Vector2, _mouse_position: Vector2) -> Vector2:
	return aim

func is_attack_held() -> bool:
	return main != null and get_nearest_enemy(220.0) != null
#endregion

func _physics_process(delta: float) -> void:
	if main == null or player == null or !is_instance_valid(player) or director.plan == null:
		direction = Vector2.ZERO
		return
	var enemy: Enemy = get_nearest_enemy(1000.0)
	if enemy != null:
		# aim at the body like a player would, not at the feet
		aim = player.weapon_slot.global_position.direction_to(get_body_position(enemy))
	if director.active_room != null:
		fight()
	else:
		explore(delta)

#region Fighting
func get_enemies() -> Array:
	return main.get_children().filter(func(n): return n is Enemy and n.is_inside_tree() and !n.is_queued_for_deletion())

func get_nearest_enemy(max_distance: float) -> Enemy:
	var best: Enemy = null
	var best_distance: float = max_distance
	for enemy in get_enemies():
		var distance: float = player.global_position.distance_to(enemy.global_position)
		if distance < best_distance:
			best = enemy
			best_distance = distance
	return best

## picks the open direction that keeps the nearest enemy at a comfortable
## range, away from the rest and from bullets, and out of corners
func fight() -> void:
	var nearest: Enemy = get_nearest_enemy(1000.0)
	var threats: Array = get_enemies().map(func(e): return e.global_position)
	# enemy bullets as [position, velocity] to predict where they're going
	var bullets: Array = find_bullets().map(func(b): return [b.global_position, b.directional_speed])
	if nearest == null:
		direction = Vector2.ZERO
		return
	# can't see it: walk around the cover towards it
	if !can_see(nearest):
		var to: Vector2i = SpawnPositions.world_to_tile(nearest.global_position)
		if to != path_target or path.is_empty():
			path_target = to
			# the enemy may overlap a wall tile, so any tile right next to it will do
			path = find_path(SpawnPositions.world_to_tile(player.global_position), to, 1)
		follow_path()
		return
	var best: Vector2 = Vector2.ZERO
	var best_score: float = -INF
	for candidate in [Vector2.ZERO] + DIRECTIONS:
		var step: Vector2 = candidate.normalized() * 20.0
		var next: Vector2 = player.global_position + step
		if !is_walkable(next): continue
		var score: float = -absf(next.distance_to(nearest.global_position) - PREFERRED_RANGE) * 2.0
		for threat in threats:
			score += minf(next.distance_to(threat), THREAT_RANGE) * 0.5
		score -= get_bullet_danger(candidate.normalized(), bullets) * 20.0
		score -= get_spike_danger(next)
		# stay away from walls so there's always somewhere to go
		for probe in DIRECTIONS:
			if !is_walkable(next + probe * 16.0):
				score -= 6.0
		if score > best_score:
			best_score = score
			best = candidate.normalized()
	direction = best
	var closest: Enemy = get_nearest_enemy(22.0)
	var about_to_be_hit: bool = get_bullet_danger(Vector2.ZERO, bullets, 0.25) > 0.0
	if (closest != null or about_to_be_hit) and player.is_dash_ready and direction != Vector2.ZERO:
		player.try_dash()

## standing on spikes that are up (or about to be) is a bad idea; a player
## can see them, so the bot should too
func get_spike_danger(position: Vector2) -> float:
	var tile: Vector2i = SpawnPositions.world_to_tile(position)
	for field in director.spike_fields:
		if is_instance_valid(field) and field.room == director.active_room and field.tiles.has(tile):
			return 400.0 if field.phase != SpikeField.Phase.DOWN else 40.0
	return 0.0

## every enemy projectile in flight (eye bat shots ride along as its children)
func find_bullets() -> Array:
	return main.find_children("*", "Node2D", true, false).filter(
		func(n): return n is EnemyProjectileAttack and !n.is_queued_for_deletion())

## how badly bullets would hit if the bot walked in `move` for the next
## `lookahead` seconds: 0 when every bullet misses by at least DODGE_RADIUS
func get_bullet_danger(move: Vector2, bullets: Array, lookahead: float = DODGE_LOOKAHEAD) -> float:
	var danger: float = 0.0
	var speed: float = player.stats.move_speed
	for bullet in bullets:
		var closest: float = INF
		for step in 9:
			var t: float = lookahead * step / 8.0
			var me: Vector2 = player.global_position + move * speed * t
			closest = minf(closest, me.distance_to(bullet[0] + bullet[1] * t))
		danger += maxf(DODGE_RADIUS - closest, 0.0)
	return danger

func get_body_position(enemy: Enemy) -> Vector2:
	for child in enemy.get_children():
		if child is HitboxComponent:
			return child.global_position + child.get_child(0).position
	return enemy.global_position

func can_see(enemy: Enemy) -> bool:
	var query := PhysicsRayQueryParameters2D.create(player.weapon_slot.global_position, get_body_position(enemy), CollisionLayers.TERRAIN)
	return player.get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func is_walkable(position: Vector2) -> bool:
	var tile: Vector2i = SpawnPositions.world_to_tile(position)
	if !generator.map_lookup.has(tile): return false
	# locked doors are walls for now
	return director.active_room == null or !director.active_room.doors.has(tile)
#endregion

#region Exploring
func explore(delta: float) -> void:
	var tile: Vector2i = SpawnPositions.world_to_tile(player.global_position)
	idle_time = idle_time + delta if tile == last_tile else 0.0
	last_tile = tile
	if idle_time > GIVE_UP_TIME:
		ignored[path_target] = true
		idle_time = 0.0
	var target: Vector2i = pick_target()
	repath_timer -= delta
	if target != path_target or repath_timer <= 0.0 or path.is_empty():
		path_target = target
		path = find_path(SpawnPositions.world_to_tile(player.global_position), target)
		repath_timer = 1.0
	follow_path()

func follow_path() -> void:
	while !path.is_empty() and player.global_position.distance_to(SpawnPositions.tile_to_world(path[0])) < WAYPOINT_REACHED:
		path.pop_front()
	if path.is_empty():
		direction = Vector2.ZERO
		return
	direction = player.global_position.direction_to(SpawnPositions.tile_to_world(path[0]))

## where to go next: the portal if it's open, a heart when hurt, treasure,
## then the nearest fight room still to clear, the exit last
func pick_target() -> Vector2i:
	var plan: FloorPlan = director.plan
	if is_instance_valid(floors.portal):
		return SpawnPositions.world_to_tile(floors.portal.global_position)
	var health: HealthComponent = player.hitbox.health_component
	if health.health < health.MAX_HEALTH * 0.6:
		for offer in main.get_children():
			if offer is ShopOffer and offer.item == null and RunState.coupons >= offer.get_price() \
					and !ignored.has(SpawnPositions.world_to_tile(offer.global_position)):
				return SpawnPositions.world_to_tile(offer.global_position)
	# shops: buy whatever it can afford, like a player with coupons to burn
	for offer in main.get_children():
		if offer is ShopOffer and offer.item != null and RunState.coupons >= offer.get_price() \
				and !ignored.has(SpawnPositions.world_to_tile(offer.global_position)):
			return SpawnPositions.world_to_tile(offer.global_position)
	for room in plan.get_rooms_of_type(FloorPlan.RoomType.TREASURE):
		if !visited_treasure.has(room.id):
			if room.has_tile(SpawnPositions.world_to_tile(player.global_position)) and \
					!main.get_children().any(func(n): return n is ItemPickup and room.has_tile(SpawnPositions.world_to_tile(n.global_position))):
				visited_treasure[room.id] = true
			else:
				var pickups: Array = main.get_children().filter(func(n): return n is ItemPickup and room.has_tile(SpawnPositions.world_to_tile(n.global_position)))
				if !pickups.is_empty() and !ignored.has(SpawnPositions.world_to_tile(pickups[0].global_position)):
					return SpawnPositions.world_to_tile(pickups[0].global_position)
				visited_treasure[room.id] = true
	var todo: Array = plan.rooms.filter(func(r): return r.is_fight() and !director.is_cleared(r) and r != plan.exit_room)
	if strategy == Strategy.RUSH_EXIT or todo.is_empty():
		return plan.exit_room.get_center()
	var here: Vector2i = SpawnPositions.world_to_tile(player.global_position)
	todo.sort_custom(func(a, b): return Vector2(a.get_center()).distance_to(here) < Vector2(b.get_center()).distance_to(here))
	return todo[0].get_center()

## breadth-first search over walkable tiles, stopping within `slack` tiles
## (chessboard distance) of the goal
func find_path(from: Vector2i, to: Vector2i, slack: int = 0) -> Array[Vector2i]:
	var lookup: Dictionary = generator.map_lookup
	var came_from: Dictionary = {from: from}
	var queue: Array[Vector2i] = [from]
	var head: int = 0
	var goal: Vector2i = to
	var found: bool = false
	while head < queue.size():
		var tile: Vector2i = queue[head]
		head += 1
		if maxi(absi(tile.x - to.x), absi(tile.y - to.y)) <= slack:
			goal = tile
			found = true
			break
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = tile + offset
			if lookup.has(next) and !came_from.has(next):
				came_from[next] = tile
				queue.append(next)
	var result: Array[Vector2i] = []
	if !found: return result
	var step: Vector2i = goal
	while step != from:
		result.push_front(step)
		step = came_from[step]
	return result
#endregion
