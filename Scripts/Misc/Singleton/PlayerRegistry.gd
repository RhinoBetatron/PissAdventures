extends Node

## Tracks every player in the current run. Use this instead of assuming a single player.

var players: Array[Player] = []

signal player_registered(player: Player)
signal player_unregistered(player: Player)

func register(player: Player) -> void:
	if players.has(player): return
	players.append(player)
	player.tree_exiting.connect(unregister.bind(player), CONNECT_ONE_SHOT)
	player_registered.emit(player)

func unregister(player: Player) -> void:
	if !players.has(player): return
	players.erase(player)
	player_unregistered.emit(player)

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

func reset() -> void:
	players.clear()
