extends Node

## Tracks every player in the current run. Use this instead of assuming a single player.

var players: Array[Player] = []

## how far a player can get from the rest of the group
var tether_radius: float = 110.0
## enemy health multiplier by player count
const HEALTH_SCALE: Array[float] = [1.0, 1.0, 1.7, 2.3, 2.8]

signal player_registered(player: Player)
signal player_unregistered(player: Player)
signal all_players_down

func register(player: Player) -> void:
	if players.has(player): return
	players.append(player)
	player.tree_exiting.connect(unregister.bind(player), CONNECT_ONE_SHOT)
	player.on_death.connect(_on_player_death_animation_finished)
	player_registered.emit(player)

func unregister(player: Player) -> void:
	if !players.has(player): return
	players.erase(player)
	player_unregistered.emit(player)

## true if anyone carries an item with this special effect in their backpack
func any_player_has(special: StringName) -> bool:
	for player in players:
		if is_instance_valid(player) and player.backpack != null:
			for item in player.backpack.items:
				if item.data.special == special:
					return true
	return false

func get_living_players() -> Array[Player]:
	return players.filter(func(p: Player): return is_instance_valid(p) and p.alive)

## nearest living player, or null if everyone is dead
func get_nearest_player(position: Vector2) -> Player:
	var nearest: Player = null
	var min_distance_sq: float = INF
	for player in get_living_players():
		var distance_sq: float = position.distance_squared_to(player.global_position)
		if distance_sq < min_distance_sq:
			min_distance_sq = distance_sq
			nearest = player
	return nearest

## average position of the other living players (or `exclude`'s own position if alone)
func get_group_center(exclude: Player = null) -> Vector2:
	var others: Array[Player] = get_living_players().filter(func(p): return p != exclude)
	if others.is_empty():
		return exclude.global_position if exclude != null else Vector2.ZERO
	var sum := Vector2.ZERO
	for player in others:
		sum += player.global_position
	return sum / others.size()

func get_enemy_health_scale() -> float:
	return HEALTH_SCALE[clampi(players.size(), 0, HEALTH_SCALE.size() - 1)]

var is_team_wiped: bool = false

## the last player fell: downed players die for real too
func down_all_players() -> void:
	for player in players:
		if is_instance_valid(player):
			player.finish_dying()

## the run ends once a death animation finishes and nobody is left standing or downed
func _on_player_death_animation_finished() -> void:
	if is_team_wiped: return
	if get_living_players().is_empty() and !players.any(func(p): return is_instance_valid(p) and p.is_downed):
		is_team_wiped = true
		all_players_down.emit()

func reset() -> void:
	players.clear()
	is_team_wiped = false
