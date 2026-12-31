extends Node2D

const ThemeUI = preload("res://ui/atelier_theme.gd")
var art: TextureRect
var shadow: Polygon2D
var moving: bool = false
var suspended: bool = false
var walk_time: float = 0.0
var facing: float = 1.0

func setup(path: String) -> void:
	shadow = Polygon2D.new()
	var points := PackedVector2Array()
	for i in range(32):
		var a := TAU * float(i) / 32.0
		points.append(Vector2(cos(a) * 33.0, sin(a) * 7.0))
	shadow.polygon = points
	shadow.color = Color(0.03, 0.03, 0.04, 0.55)
	add_child(shadow)
	art = ThemeUI.picture(self, path, Rect2(-47, -154, 94, 159))
	art.pivot_offset = Vector2(47, 154)

func walk_toward(destination: Vector2) -> void:
	if absf(destination.x - position.x) > 2.0:
		facing = 1.0 if destination.x > position.x else -1.0
	moving = true

func stop() -> void:
	moving = false
	walk_time = 0.0
	art.position.y = -154
	art.rotation = 0.0

func _process(delta: float) -> void:
	if not is_instance_valid(art) or suspended:
		return
	art.scale.x = facing
	if moving:
		walk_time += delta * 17.0
		art.position.y = -154.0 - absf(sin(walk_time)) * 4.0
		art.rotation = sin(walk_time) * 0.035
	else:
		walk_time += delta * 1.7
		art.position.y = -154.0 + sin(walk_time) * 1.1
