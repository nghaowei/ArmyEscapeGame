## A guard with a flashlight. Either patrols a list of waypoints
## or stands at a post and sweeps the beam left and right.
extends Node2D

const Lights = preload("res://scripts/lights.gd")

enum Alert { NONE, SUSPICIOUS, CAUGHT }

# Set these before adding the guard to the tree.
var waypoints := PackedVector2Array()  # 2+ points = patrol, 1 point = sentry post
var speed := 55.0
var view_range := 200.0
var fov_deg := 50.0                    # full width of the beam
var facing := 0.0                      # radians, 0 = right
var sweep_deg := 0.0                   # sentries only: how far the beam swings each side
var sweep_speed := 0.9
var wait_time := 0.8                   # pause at each waypoint

var alert := Alert.NONE
var frozen := false

var _target := 1
var _wait := 0.0
var _base_facing := 0.0
var _t := 0.0
var _light: PointLight2D


func _ready() -> void:
	if not waypoints.is_empty():
		position = waypoints[0]
	_base_facing = facing

	_light = PointLight2D.new()
	_light.texture = Lights.cone(256, fov_deg / 2.0)
	_light.texture_scale = view_range / 128.0  # texture radius is 128px
	_light.energy = 1.5
	_light.color = Color(1.0, 0.94, 0.72)
	_light.shadow_enabled = true
	_light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	_light.shadow_filter_smooth = 1.5
	add_child(_light)
	_light.rotation = facing


func _physics_process(delta: float) -> void:
	if frozen:
		return
	_t += delta
	if waypoints.size() >= 2:
		_patrol(delta)
	elif sweep_deg > 0.0:
		facing = _base_facing + sin(_t * sweep_speed) * deg_to_rad(sweep_deg)
	_light.rotation = facing
	queue_redraw()


func _patrol(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		return
	var target := waypoints[_target]
	var to := target - position
	if to.length() < 1.0:
		position = target
		_target = (_target + 1) % waypoints.size()
		_wait = wait_time
		return
	var desired := to.angle()
	facing = rotate_toward(facing, desired, 4.0 * delta)
	# Turn first, then walk, so the beam always leads the guard.
	if absf(angle_difference(facing, desired)) < 0.25:
		position += to.normalized() * minf(speed * delta, to.length())


## True if the point is inside the beam and no wall is in the way.
func can_see(point: Vector2) -> bool:
	var to := point - global_position
	if to.length() > view_range:
		return false
	if absf(angle_difference(facing, to.angle())) > deg_to_rad(fov_deg / 2.0):
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position, point, 1)  # walls only
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, facing)
	# Shoulders (darker uniform) and helmet.
	var body := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16
		body.append(Vector2(cos(a) * 8.0, sin(a) * 11.0))
	draw_colored_polygon(body, Color(0.35, 0.38, 0.22))
	draw_circle(Vector2(1.5, 0), 6.0, Color(0.25, 0.3, 0.18))
	# Torch held out front.
	draw_rect(Rect2(7, 3, 6, 3), Color(0.15, 0.15, 0.15))

	if alert != Alert.NONE:
		draw_set_transform(Vector2.ZERO, 0.0)
		var mark: String = "?" if alert == Alert.SUSPICIOUS else "!"
		var col: Color = Color(1, 0.85, 0.2) if alert == Alert.SUSPICIOUS else Color(1, 0.2, 0.2)
		draw_string(ThemeDB.fallback_font, Vector2(-4, -16), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col)
