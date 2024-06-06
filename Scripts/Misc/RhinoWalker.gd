class_name Walker extends RefCounted

const directions: Array[Vector2i] = [Vector2i.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]

var size: int
var distance: int
var iterations: int
var start_position: Vector2i

func _init(_size: int = 12, _distance: int = 100, _iterations: int = 5, _start_position: Vector2i = Vector2i.ZERO) -> void:
	size = _size
	distance = _distance
	iterations = _iterations
	start_position = _start_position

func get_map() -> Array[Vector2i]:
	var positions: Array[Vector2i] = []
	var position: Vector2i
	for i in iterations:
		for step in distance:
			if step == 0: position = start_position
			
			position = next_position(position, [])
			
			# check for duplicates
			if !positions.has(position):
				positions.append(position)
	
	positions = post_process(positions)
	
	return positions

func next_position(position: Vector2i, remove_directions: Array[Vector2i]) -> Vector2i:
	var new_pos: Vector2i
	
	remove_directions = remove_directions.duplicate()
	
	var dir: Array[Vector2i] = directions.duplicate()
	for remove_dir in remove_directions:
		if dir.has(remove_dir):
			dir.erase(remove_dir)
	dir.shuffle()
	var random_direction: Vector2i = dir[0]
	
	new_pos = position + random_direction
	
	# respect map bounds / size
	var length_sq: int = roundi((new_pos - start_position).length_squared())
	if length_sq > roundi(pow(size, 2.0)):
		remove_directions.append(random_direction)
		new_pos = next_position(position, remove_directions)
	
	return new_pos

func post_process(positions: Array[Vector2i]) -> Array[Vector2i]:
	var processed: Array[Vector2i] = positions.duplicate()
	
	return processed
