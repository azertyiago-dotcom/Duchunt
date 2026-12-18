extends Node2D

# ============================================================
# DuckHuntAndroid - Version minimale fonctionnelle
# Godot 4.3 - Tout dans un seul fichier
# ============================================================

const MAX_LEVEL: int = 100
const DUCKS_PER_ROUND: int = 5
const AMMO_PER_DUCK: int = 6
const DUCK_RADIUS: float = 48.0
const HIT_RADIUS_FACTOR: float = 1.4
const GROUND_HEIGHT: float = 120.0
const SPAWN_MARGIN_X: float = 150.0
const SPAWN_MARGIN_TOP: float = 80.0
const SPAWN_MARGIN_BOTTOM: float = 150.0
const BASE_SPEED: float = 260.0
const SPEED_PER_LEVEL: float = 4.0
const FALL_SPEED: float = 550.0
const ESCAPE_SPEED: float = 450.0
const TAP_COOLDOWN: float = 0.12

var score: int = 0
var round_num: int = 1
var ammo: int = AMMO_PER_DUCK
var ducks_hit: int = 0
var ducks_spawned: int = 0
var game_started: bool = false
var game_over: bool = false
var game_paused: bool = false

var duck_pos: Vector2 = Vector2.ZERO
var duck_vel: Vector2 = Vector2.ZERO
var duck_alive: bool = false
var duck_falling: bool = false
var duck_escaped: bool = false
var wing_timer: float = 0.0

var flash_alpha: float = 0.0
var tap_mark_alpha: float = 0.0
var last_tap_pos: Vector2 = Vector2.ZERO

var _last_tap_time: float = -100.0
var _last_input_frame: int = -1
var _screen_size: Vector2 = Vector2(1280.0, 720.0)
var _screen_ready: bool = false

@onready var start_button: Button = $UILayer/StartButton
@onready var pause_button: Button = $UILayer/PauseButton
@onready var restart_button: Button = $UILayer/RestartButton


func _ready() -> void:
	print("[Main] _ready")
	randomize()
	await get_tree().process_frame
	var s := get_viewport().get_visible_rect().size
	if s.x > 0.0 and s.y > 0.0:
		_screen_size = s
	_screen_ready = true

	print("[Main] start_button=", start_button)
	if start_button:
		start_button.pressed.connect(_on_start_pressed)
	if pause_button:
		pause_button.pressed.connect(_on_pause_pressed)
	if restart_button:
		restart_button.pressed.connect(_on_restart_pressed)

	start_button.visible = true
	pause_button.visible = false
	restart_button.visible = true
	queue_redraw()


func _on_start_pressed() -> void:
	print("[Main] START pressed")
	if not game_started:
		game_started = true
		game_over = false
		game_paused = false
		start_button.visible = false
		pause_button.visible = true
		pause_button.text = "Pause"
		score = 0
		round_num = 1
		start_round()
	else:
		game_paused = false
		pause_button.text = "Pause"


func _on_pause_pressed() -> void:
	print("[Main] PAUSE pressed")
	if not game_started:
		return
	game_paused = not game_paused
	pause_button.text = "Reprendre" if game_paused else "Pause"


func _on_restart_pressed() -> void:
	print("[Main] RESTART pressed")
	game_started = true
	game_paused = false
	game_over = false
	score = 0
	round_num = 1
	start_button.visible = false
	pause_button.visible = true
	pause_button.text = "Pause"
	start_round()


func start_round() -> void:
	ducks_hit = 0
	ducks_spawned = 0
	spawn_duck()


func spawn_duck() -> void:
	if ducks_spawned >= DUCKS_PER_ROUND:
		_end_round()
		return
	ducks_spawned += 1
	ammo = AMMO_PER_DUCK
	duck_alive = true
	duck_falling = false
	duck_escaped = false
	var min_x := SPAWN_MARGIN_X
	var max_x := maxf(min_x + 1.0, _screen_size.x - SPAWN_MARGIN_X)
	duck_pos = Vector2(randf_range(min_x, max_x), _screen_size.y - 140.0)
	var base_speed := BASE_SPEED + (round_num - 1) * SPEED_PER_LEVEL
	var dir_x := -1.0 if randf() < 0.5 else 1.0
	duck_vel = Vector2(dir_x * base_speed, -base_speed * 0.75)


func _end_round() -> void:
	if ducks_hit >= 3:
		if round_num >= MAX_LEVEL:
			game_over = true
		else:
			round_num += 1
			start_round()
	else:
		game_over = true
		duck_alive = false
		duck_falling = false
		duck_escaped = false


func _process(delta: float) -> void:
	if not _screen_ready:
		return

	if game_paused:
		queue_redraw()
		return

	wing_timer += delta * 12.0
	if flash_alpha > 0.0:
		flash_alpha = maxf(0.0, flash_alpha - delta * 4.0)
	if tap_mark_alpha > 0.0:
		tap_mark_alpha = maxf(0.0, tap_mark_alpha - delta * 3.0)

	if not game_started or game_over:
		queue_redraw()
		return

	if duck_alive:
		duck_pos += duck_vel * delta
		if duck_pos.x < 60.0:
			duck_pos.x = 60.0
			duck_vel.x = absf(duck_vel.x)
		elif duck_pos.x > _screen_size.x - 60.0:
			duck_pos.x = _screen_size.x - 60.0
			duck_vel.x = -absf(duck_vel.x)
		if not duck_escaped:
			if duck_pos.y < SPAWN_MARGIN_TOP:
				duck_pos.y = SPAWN_MARGIN_TOP
				duck_vel.y = absf(duck_vel.y)
			elif duck_pos.y > _screen_size.y - SPAWN_MARGIN_BOTTOM:
				duck_pos.y = _screen_size.y - SPAWN_MARGIN_BOTTOM
				duck_vel.y = -absf(duck_vel.y)
		else:
			duck_vel = Vector2(0.0, -ESCAPE_SPEED)
			if duck_pos.y < -80.0:
				duck_alive = false
				spawn_duck()
	elif duck_falling:
		duck_pos.y += FALL_SPEED * delta
		if duck_pos.y > _screen_size.y - GROUND_HEIGHT + 10.0:
			duck_falling = false
			spawn_duck()

	queue_redraw()


func _input(event: InputEvent) -> void:
	if not _screen_ready or not game_started or game_paused or game_over:
		return
	var frame := Engine.get_process_frames()
	if frame == _last_input_frame:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_tap_time < TAP_COOLDOWN:
		return

	var tapped := false
	if event is InputEventScreenTouch and event.pressed:
		last_tap_pos = event.position
		tapped = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		last_tap_pos = event.position
		tapped = true
	if not tapped:
		return

	_last_input_frame = frame
	_last_tap_time = now

	if duck_alive and not duck_escaped and ammo > 0:
		ammo -= 1
		flash_alpha = 0.65
		tap_mark_alpha = 1.0
		if last_tap_pos.distance_to(duck_pos) <= DUCK_RADIUS * HIT_RADIUS_FACTOR:
			duck_alive = false
			duck_falling = true
			ducks_hit += 1
			score += 100 * round_num
		elif ammo == 0:
			duck_escaped = true


func _draw() -> void:
	if not _screen_ready:
		return

	var screen := _screen_size
	var font := ThemeDB.fallback_font

	# Ciel
	draw_rect(Rect2(Vector2.ZERO, screen), Color(0.45, 0.75, 0.95))
	# Nuages
	draw_circle(Vector2(220, 140), 40, Color.WHITE)
	draw_circle(Vector2(260, 140), 50, Color.WHITE)
	draw_circle(Vector2(300, 140), 38, Color.WHITE)
	draw_circle(Vector2(920, 180), 45, Color.WHITE)
	draw_circle(Vector2(970, 180), 55, Color.WHITE)
	# Sol
	draw_rect(Rect2(0, screen.y - GROUND_HEIGHT, screen.x, GROUND_HEIGHT), Color(0.15, 0.55, 0.18))
	draw_rect(Rect2(0, screen.y - 80, screen.x, 80), Color(0.55, 0.35, 0.15))

	# Canard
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
		draw_circle(duck_pos + Vector2(28 * dir, -22), 4, Color.BLACK)

	# HUD
	draw_string(font, Vector2(40, 55), "NIVEAU " + str(round_num), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)
	draw_string(font, Vector2(screen.x - 320, 55), "SCORE: " + str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)

	# Cartouches
	for i in range(AMMO_PER_DUCK):
		var col := Color(1.0, 0.85, 0.1) if i < ammo else Color(0.3, 0.3, 0.3, 0.5)
		draw_rect(Rect2(45 + i * 30, screen.y - 60, 18, 38), col)

	# Flash
	if flash_alpha > 0.0:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(1, 1, 1, flash_alpha))

	# Réticule
	if tap_mark_alpha > 0.0:
		var c := Color(1, 0.2, 0.2, tap_mark_alpha)
		draw_arc(last_tap_pos, 26.0, 0.0, TAU, 24, c, 3.0)
		draw_line(last_tap_pos + Vector2(-18, 0), last_tap_pos + Vector2(-8, 0), c, 3.0)
		draw_line(last_tap_pos + Vector2(8, 0), last_tap_pos + Vector2(18, 0), c, 3.0)
		draw_line(last_tap_pos + Vector2(0, -18), last_tap_pos + Vector2(0, -8), c, 3.0)
		draw_line(last_tap_pos + Vector2(0, 8), last_tap_pos + Vector2(0, 18), c, 3.0)

	# Game Over
	if game_over:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, 0.7))
		var title := "VICTOIRE !" if round_num >= MAX_LEVEL else "GAME OVER"
		draw_string(font, Vector2(screen.x / 2.0 - 180, screen.y / 2.0 - 30), title, HORIZONTAL_ALIGNMENT_CENTER, 360, 54, Color(1, 0.3, 0.3))
		draw_string(font, Vector2(screen.x / 2.0 - 220, screen.y / 2.0 + 40), "Score : " + str(score), HORIZONTAL_ALIGNMENT_CENTER, 440, 30, Color.WHITE)

	# Écran d'accueil
	if not game_started:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, 0.5))
		draw_string(font, Vector2(screen.x / 2.0 - 260, screen.y / 2.0 - 100), "DUCK HUNT ANDROID", HORIZONTAL_ALIGNMENT_CENTER, 520, 48, Color.WHITE)
		draw_string(font, Vector2(screen.x / 2.0 - 260, screen.y / 2.0 - 40), "Cliquez sur Démarrer", HORIZONTAL_ALIGNMENT_CENTER, 520, 26, Color(0.9, 0.9, 0.9))
