## Builds the test level from an ASCII map, spawns the player and guards,
## and runs the caught / escaped rules.
extends Node2D

const Lights = preload("res://scripts/lights.gd")
const PlayerScript = preload("res://scripts/player.gd")
const GuardScript = preload("res://scripts/guard.gd")

const TILE := 32

# '#' wall   '.' floor   'P' player start   'E' exit
const MAP := [
	"####################",
	"#P.....#...........#",
	"#......#...........#",
	"#..##..#....####...#",
	"#..##..............#",
	"#......#....####...#",
	"###.####...........#",
	"#......#####.#######",
	"#..................#",
	"#.####.......####.E#",
	"#..................#",
	"####################",
]

# Tile coordinates. 2+ points = patrol loop, 1 point = sentry post.
const GUARDS := [
	# Loops around the pillars in the top-right room.
	{"path": [Vector2i(10, 2), Vector2i(17, 2), Vector2i(17, 6), Vector2i(10, 6)]},
	# Walks up and down the long corridor.
	{"path": [Vector2i(2, 8), Vector2i(16, 8)], "speed": 70.0},
	# Watches the bottom corridor near the exit, sweeping left and right.
	{"path": [Vector2i(18, 10)], "facing": 180.0, "sweep": 30.0},
]

const SUSPICION_DECAY := 0.6   # per second when nobody sees you

const FLOOR_COLOR := Color(0.55, 0.58, 0.5)
const FLOOR_ALT := Color(0.5, 0.53, 0.46)
const WALL_COLOR := Color(0.75, 0.75, 0.8)
const EXIT_COLOR := Color(0.3, 0.9, 0.4)

enum State { PLAYING, CAUGHT, ESCAPED }

var state := State.PLAYING
var suspicion := 0.0
var player: CharacterBody2D
var guards: Array = []
var exit_rect := Rect2()

var _bar_fill: ColorRect
var _message: Label


func _ready() -> void:
	_setup_input()

	# Darkness: everything not lit by a light is multiplied by this.
	var dark := CanvasModulate.new()
	dark.color = Color(0.1, 0.11, 0.15)
	add_child(dark)

	_build_level()
	_spawn_guards()
	_build_hud()


func _physics_process(delta: float) -> void:
	if state != State.PLAYING:
		return

	var seen := false
	for g in guards:
		var visible_now: bool = g.can_see(player.global_position)
		if visible_now:
			seen = true
			# Closer = you get noticed faster.
			var dist: float = g.global_position.distance_to(player.global_position)
			suspicion += delta * lerpf(4.0, 1.2, dist / g.view_range)
		g.alert = GuardScript.Alert.SUSPICIOUS if visible_now else GuardScript.Alert.NONE

	if not seen:
		suspicion = maxf(0.0, suspicion - SUSPICION_DECAY * delta)

	if suspicion >= 1.0:
		suspicion = 1.0
		for g in guards:
			if g.can_see(player.global_position):
				g.alert = GuardScript.Alert.CAUGHT
		_end(State.CAUGHT, "CAUGHT!\nPress R to try again")
	elif exit_rect.has_point(player.global_position):
		_end(State.ESCAPED, "ESCAPED!\nPress R to play again")

	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		get_tree().reload_current_scene()


func _end(new_state: State, text: String) -> void:
	state = new_state
	player.frozen = true
	for g in guards:
		g.frozen = true
		g.queue_redraw()
	_message.text = text
	_message.modulate = Color(1, 0.3, 0.3) if new_state == State.CAUGHT else Color(0.4, 1, 0.5)
	_message.visible = true
	_update_hud()


# ---------------------------------------------------------------- level

func _build_level() -> void:
	var walls := StaticBody2D.new()
	walls.collision_layer = 1
	add_child(walls)

	for y in MAP.size():
		var row: String = MAP[y]
		for x in row.length():
			var c := row[x]
			var rect := Rect2(x * TILE, y * TILE, TILE, TILE)
			if c == "#":
				var shape := CollisionShape2D.new()
				var box := RectangleShape2D.new()
				box.size = Vector2(TILE, TILE)
				shape.shape = box
				shape.position = rect.get_center()
				walls.add_child(shape)

				var occ := LightOccluder2D.new()
				var poly := OccluderPolygon2D.new()
				poly.polygon = PackedVector2Array([
					rect.position, rect.position + Vector2(TILE, 0),
					rect.end, rect.position + Vector2(0, TILE)])
				occ.occluder = poly
				add_child(occ)
			elif c == "P":
				_spawn_player(rect.get_center())
			elif c == "E":
				exit_rect = rect
				var lamp := PointLight2D.new()
				lamp.texture = Lights.radial(128)
				lamp.texture_scale = 0.8
				lamp.color = EXIT_COLOR
				lamp.energy = 0.8
				lamp.position = rect.get_center()
				add_child(lamp)
	queue_redraw()


func _draw() -> void:
	for y in MAP.size():
		var row: String = MAP[y]
		for x in row.length():
			var rect := Rect2(x * TILE, y * TILE, TILE, TILE)
			match row[x]:
				"#":
					draw_rect(rect, WALL_COLOR)
				"E":
					draw_rect(rect, EXIT_COLOR)
				_:
					draw_rect(rect, FLOOR_ALT if (x + y) % 2 == 0 else FLOOR_COLOR)


func _spawn_player(pos: Vector2) -> void:
	player = PlayerScript.new()
	player.position = pos
	add_child(player)


func _spawn_guards() -> void:
	for data in GUARDS:
		var g = GuardScript.new()
		var pts := PackedVector2Array()
		for t in data["path"]:
			pts.append(_tile_centre(t))
		g.waypoints = pts
		g.facing = deg_to_rad(data.get("facing", 0.0))
		g.sweep_deg = data.get("sweep", 0.0)
		g.speed = data.get("speed", g.speed)
		if pts.size() >= 2:
			g.facing = (pts[1] - pts[0]).angle()
		add_child(g)
		guards.append(g)


func _tile_centre(t: Vector2i) -> Vector2:
	return Vector2(t.x * TILE + TILE / 2.0, t.y * TILE + TILE / 2.0)


# ---------------------------------------------------------------- HUD

func _build_hud() -> void:
	var hud := CanvasLayer.new()  # not affected by the darkness
	add_child(hud)

	var help := Label.new()
	help.text = "WASD / arrows: move    R: restart\nReach the green exit. Stay out of the flashlights."
	help.position = Vector2(16, 12)
	hud.add_child(help)

	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0.15, 0.15, 0.15)
	bar_bg.position = Vector2(16, 64)
	bar_bg.size = Vector2(200, 12)
	hud.add_child(bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.position = bar_bg.position
	_bar_fill.size = Vector2(0, 12)
	hud.add_child(_bar_fill)

	var bar_label := Label.new()
	bar_label.text = "Detection"
	bar_label.position = Vector2(224, 58)
	hud.add_child(bar_label)

	_message = Label.new()
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message.add_theme_font_size_override("font_size", 48)
	_message.visible = false
	hud.add_child(_message)


func _update_hud() -> void:
	_bar_fill.size.x = 200.0 * suspicion
	_bar_fill.color = Color(1, 0.85, 0.2).lerp(Color(1, 0.2, 0.2), suspicion)


# ---------------------------------------------------------------- input

func _setup_input() -> void:
	var binds := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"restart": [KEY_R],
	}
	for action in binds:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in binds[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
