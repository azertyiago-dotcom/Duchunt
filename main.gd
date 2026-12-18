extends Node2D

const DUCK_RADIUS: float = 48.0
const HIT_FACTOR: float = 1.4
const GROUND_H: float = 120.0
const AMMO_MAX: int = 6

var score: int = 0
var ammo: int = AMMO_MAX
var game_started: bool = false
var game_over: bool = false

var duck_pos: Vector2 = Vector2.ZERO
var duck_vel: Vector2 = Vector2.ZERO
var duck_alive: bool = false
var duck_falling: bool = false
var wing_timer: float = 0.0

var flash_alpha: float = 0.0
var tap_alpha: float = 0.0
var tap_pos: Vector2 = Vector2.ZERO

var _last_tap_time: float = -100.0
var _last_frame: int = -1
var _screen: Vector2 = Vector2(1280.0, 720.0)
var _ready_done: bool = false

@onready var start_button: Button = $UILayer/StartButton


func _ready() -> void:
	randomize()
	await get_tree().process_frame
	var s := get_viewport().get_visible_rect().size
	if s.x > 0.0 and s.y > 0.0:
		_screen = s
	_ready_done = true
	if start_button:
		start_button.pressed.connect(_on_start)
		start_button.visible = true
	queue_redraw()


func _on_start() -> void:
	if game_started:
		return
	game_started = true
	game_over = false
	score = 0
	ammo = AMMO_MAX
	if start_button:
		start_button.visible = false
	_spawn_duck()


func _spawn_duck() -> void:
	duck_alive = true
	duck_falling = false
	ammo = AMMO_MAX
	var min_x := 150.0
	var max_x := maxf(min_x + 1.0, _screen.x - 150.0)
	duck_pos = Vector2(randf_range(min_x, max_x), _screen.y - 140.0)
	var speed := 260.0
	var dir_x := -1.0 if randf() < 0.5 else 1.0
	duck_vel = Vector2(dir_x * speed, -speed * 0.75)


func _process(delta: float) -> void:
	if not _ready_done:
		return
	wing_timer += delta * 12.0
	if flash_alpha > 0.0:
		flash_alpha = maxf(0.0, flash_alpha - delta * 4.0)
	if tap_alpha > 0.0:
		tap_alpha = maxf(0.0, tap_alpha - delta * 3.0)

	if not game_started or game_over:
		queue_redraw()
		return

	if duck_alive:
		duck_pos += duck_vel * delta
		if duck_pos.x < 60.0:
			duck_pos.x = 60.0
			duck_vel.x = absf(duck_vel.x)
		elif duck_pos.x > _screen.x - 60.0:
			duck_pos.x = _screen.x - 60.0
			duck_vel.x = -absf(duck_vel.x)
		if duck_pos.y < 80.0:
			duck_pos.y = 80.0
			duck_vel.y = absf(duck_vel.y)
		elif duck_pos.y > _screen.y - 150.0:
			duck_pos.y = _screen.y - 150.0
			duck_vel.y = -absf(duck_vel.y)
	elif duck_falling:
		duck_pos.y += 550.0 * delta
		if duck_pos.y > _screen.y - GROUND_H + 10.0:
			duck_falling = false
			_spawn_duck()

	queue_redraw()


func _input(event: InputEvent) -> void:
	if not _ready_done or not game_started or game_over:
		return
	var frame := Engine.get_process_frames()
	if frame == _last_frame:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_tap_time < 0.12:
		return

	var tapped := false
	if event is InputEventScreenTouch and event.pressed:
		tap_pos = event.position
		tapped = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tap_pos = event.position
		tapped = true
	if not tapped:
		return

	_last_frame = frame
	_last_tap_time = now

	if duck_alive and ammo > 0:
		ammo -= 1
		flash_alpha = 0.65
		tap_alpha = 1.0
		if tap_pos.distance_to(duck_pos) <= DUCK_RADIUS * HIT_FACTOR:
			duck_alive = false
			duck_falling = true
			score += 100


func _draw() -> void:
	if not _ready_done:
		return
	var screen := _screen
	var font := ThemeDB.fallback_font

	draw_rect(Rect2(Vector2.ZERO, screen), Color(0.45, 0.75, 0.95))
	draw_circle(Vector2(220, 140), 40, Color.WHITE)
	draw_circle(Vector2(260, 140), 50, Color.WHITE)
	draw_circle(Vector2(300, 140), 38, Color.WHITE)
	draw_rect(Rect2(0, screen.y - GROUND_H, screen.x, GROUND_H), Color(0.15, 0.55, 0.18))
	draw_rect(Rect2(0, screen.y - 80, screen.x, 80), Color(0.55, 0.35, 0.15))

	if duck_alive or duck_falling:
		var dir := -1.0 if duck_vel.x < 0.0 else 1.0
		draw_circle(duck_pos, 32, Color(0.45, 0.25, 0.1))
		draw_circle(duck_pos + Vector2(24 * dir, -18), 18, Color(0.05, 0.55, 0.15))
		var beak := PackedVector2Array([
			duck_pos + Vector2(38 * dir, -22),
			duck_pos + Vector2(56 * dir, -16),
			duck_pos + Vector2(38 * dir, -10)
		])
		draw_colored_polygon(beak, Color(1.0, 0.85, 0.0))
		var wing_y := sin(wing_timer) * 18.0 if duck_alive else 0.0
		var wing := PackedVector2Array([
			duck_pos + Vector2(-10 * dir, -5),
			duck_pos + Vector2(12 * dir, -5),
			duck_pos + Vector2(0, -25 + wing_y)
		])
		draw_colored_polygon(wing, Color(0.85, 0.85, 0.85))

	draw_string(font, Vector2(40, 55), "SCORE: " + str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)
	for i in range(AMMO_MAX):
		var col := Color(1.0, 0.85, 0.1) if i < ammo else Color(0.3, 0.3, 0.3, 0.5)
		draw_rect(Rect2(45 + i * 30, screen.y - 60, 18, 38), col)

	if flash_alpha > 0.0:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(1, 1, 1, flash_alpha))

	if tap_alpha > 0.0:
		var c := Color(1, 0.2, 0.2, tap_alpha)
		draw_arc(tap_pos, 26.0, 0.0, TAU, 24, c, 3.0)

	if not game_started:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, 0.5))
		draw_string(font, Vector2(screen.x / 2.0 - 260, screen.y / 2.0 - 80), "DUCK HUNT ANDROID", HORIZONTAL_ALIGNMENT_CENTER, 520, 48, Color.WHITE)
