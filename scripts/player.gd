## The escapee. Top-down: we see the top of their head and shoulders.
extends CharacterBody2D

const Lights = preload("res://scripts/lights.gd")

const SPEED := 130.0
const RADIUS := 9.0

var facing := 0.0
var frozen := false


func _ready() -> void:
	collision_layer = 2  # player
	collision_mask = 1   # walls

	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	add_child(shape)

	# Faint glow so you can see yourself in the dark. Doesn't affect detection.
	var glow := PointLight2D.new()
	glow.texture = Lights.radial(128)
	glow.texture_scale = 0.9
	glow.energy = 0.45
	glow.color = Color(0.7, 0.8, 1.0)
	add_child(glow)

	var cam := Camera2D.new()
	cam.zoom = Vector2(2, 2)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	add_child(cam)


func _physics_process(_delta: float) -> void:
	if frozen:
		velocity = Vector2.ZERO
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * SPEED
	move_and_slide()
	if dir != Vector2.ZERO:
		facing = dir.angle()
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, facing)
	# Shoulders (green fatigues), wider than they are deep.
	draw_colored_polygon(_ellipse(Vector2.ZERO, Vector2(RADIUS * 0.8, RADIUS * 1.1)), Color(0.3, 0.5, 0.25))
	# Head (dark hair), offset slightly forward.
	draw_circle(Vector2(1.5, 0), RADIUS * 0.55, Color(0.22, 0.15, 0.1))
	# Nose tip so you can tell which way you're facing.
	draw_circle(Vector2(RADIUS * 0.6, 0), 1.5, Color(0.9, 0.75, 0.6))


static func _ellipse(c: Vector2, r: Vector2, steps := 16) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps:
		var a := TAU * i / steps
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts
