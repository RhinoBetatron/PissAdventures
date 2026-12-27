class_name PowerCut extends Node2D

## The POWER CUT floor event: the world goes dark and every player carries a
## small light. UI on its own canvas layers is unaffected.

const DARKNESS := Color(0.22, 0.2, 0.28)
const LIGHT_RADIUS: int = 128

var darkness: CanvasModulate
var light_texture: GradientTexture2D
## player -> their light
var lights: Dictionary = {}

func _ready() -> void:
	darkness = CanvasModulate.new()
	darkness.color = DARKNESS
	add_child(darkness)
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	light_texture = GradientTexture2D.new()
	light_texture.gradient = gradient
	light_texture.fill = GradientTexture2D.FILL_RADIAL
	light_texture.fill_from = Vector2(0.5, 0.5)
	light_texture.fill_to = Vector2(1.0, 0.5)
	light_texture.width = LIGHT_RADIUS * 2
	light_texture.height = LIGHT_RADIUS * 2

func _process(_delta: float) -> void:
	# players can join mid-floor, so check for new ones every frame
	for player in PlayerRegistry.players:
		if is_instance_valid(player) and !lights.has(player):
			var light := PointLight2D.new()
			light.texture = light_texture
			light.energy = 1.2
			player.add_child(light)
			lights[player] = light

func _exit_tree() -> void:
	for light in lights.values():
		if is_instance_valid(light):
			light.queue_free()
	lights.clear()
