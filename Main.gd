extends Node2D

# ============================================================
# DuckHuntAndroid - Script principal
# Godot 4.3 - 2D procédural, 100 niveaux
# ============================================================

# --- Constantes de gameplay ---
const MAX_LEVEL: int = 100
const DUCKS_PER_ROUND_BASE: int = 5
const AMMO_PER_DUCK: int = 6
const DUCK_RADIUS: float = 48.0
const HIT_RADIUS_FACTOR: float = 1.4

# --- Constantes de mise en page ---
const GROUND_HEIGHT: float = 120.0
const SPAWN_MARGIN_X: float = 150.0
const SPAWN_MARGIN_TOP: float = 80.0
const SPAWN_MARGIN_BOTTOM: float = 150.0

# --- Constantes de mouvement ---
const BASE_SPEED: float = 260.0
const SPEED_PER_LEVEL: float = 4.0
const FALL_SPEED: float = 550.0
const ESCAPE_SPEED: float = 450.0

# --- Décors ---
const DECOR_FOREST: int = 0
const DECOR_LAKE: int = 1
const DECOR_RIVER: int = 2
const DECOR_COUNT: int = 3

# --- État de jeu ---
var score: int = 0
var round_num: int = 1
var ammo: int = AMMO_PER_DUCK
var ducks_hit_in_round: int = 0
var ducks_spawned_in_round: int = 0
var ducks_per_round: int = DUCKS_PER_ROUND_BASE
var ducks_to_pass: int = 3

# --- État du canard ---
var duck_pos: Vector2 = Vector2.ZERO
var duck_vel: Vector2 = Vector2.ZERO
var duck_alive: bool = false
var duck_falling: bool = false
var duck_escaped: bool = false
var wing_timer: float = 0.0

# --- Effets visuels ---
var flash_alpha: float = 0.0
var last_tap_pos: Vector2 = Vector2.ZERO
var game_over: bool = false
var game_started: bool = false
var game_paused: bool = false

# --- Décor ---
var current_decor: int = DECOR_FOREST
var decor_scroll: float = 0.0
var decor_scroll_speed: float = 40.0

# --- Cache écran ---
var _screen_size: Vector2 = Vector2(1280.0, 720.0)
var _screen_ready: bool = false

# --- Références UI ---
@onready var ui_layer: CanvasLayer = $UILayer
@onready var start_button: Button = $UILayer/StartButton
@onready var pause_button: Button = $UILayer/PauseButton
@onready var restart_button: Button = $UILayer/RestartButton


# ============================================================
# Cycle de vie
# ============================================================

func _ready() -> void:
	randomize()
	await get_tree().process_frame
	_update_screen_size()
	get_viewport().size_changed.connect(_update_screen_size)
	_screen_ready = true

	# Connexions des boutons
	start_button.pressed.connect(_on_start_pressed)
	pause_button.pressed.connect(_on_pause_pressed)
	restart_button.pressed.connect(_on_restart_pressed)

	# État initial : en attente de démarrage
	game_started = false
	game_paused = false
	start_button.visible = true
	pause_button.visible = false
	restart_button.visible = true
	queue_redraw()


func _update_screen_size() -> void:
	var s := get_viewport().get_visible_rect().size
	if s.x > 0.0 and s.y > 0.0:
		_screen_size = s


# ============================================================
# Boutons
# ============================================================

func _on_start_pressed() -> void:
	if not game_started:
		game_started = true
		game_paused = false
		start_button.visible = false
		pause_button.visible = true
		restart_button.visible = true
		score = 0
		round_num = 1
		start_round()
	else:
		game_paused = false
		pause_button.text = "Pause"


func _on_pause_pressed() -> void:
	if not game_started:
		return
	game_paused = not game_paused
	pause_button.text = "Reprendre" if game_paused else "Pause"


func _on_restart_pressed() -> void:
	game_started = true
	game_paused = false
	game_over = false
	score = 0
	round_num = 1
	start_button.visible = false
	pause_button.visible = true
	pause_button.text = "Pause"
	restart_button.visible = true
	start_round()


# ============================================================
# Gestion des manches
# ============================================================

func start_round() -> void:
	# Difficulté progressive
	ducks_per_round = DUCKS_PER_ROUND_BASE + (round_num - 1) / 10
	ducks_to_pass = maxi(3, ducks_per_round - 2)
	ducks_hit_in_round = 0
	ducks_spawned_in_round = 0
	current_decor = (round_num - 1) % DECOR_COUNT
	spawn_duck()


func spawn_duck() -> void:
	if ducks_spawned_in_round >= ducks_per_round:
		_end_round()
		return

	ducks_spawned_in_round += 1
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
	if ducks_hit_in_round >= ducks_to_pass:
		if round_num >= MAX_LEVEL:
			# Victoire finale
			game_over = true
			duck_alive = false
			duck_falling = false
			duck_escaped = false
		else:
			round_num += 1
			start_round()
	else:
		game_over = true
		duck_alive = false
		duck_falling = false
		duck_escaped = false


# ============================================================
# Boucle de jeu
# ============================================================

func _process(delta: float) -> void:
	if not _screen_ready:
		return

	# Défilement du décor (toujours actif, même en pause pour l'ambiance)
	if game_started and not game_over:
		decor_scroll += delta * decor_scroll_speed * (0.3 if game_paused else 1.0)

	if game_paused:
		queue_redraw()
		return

	wing_timer += delta * 12.0
	if flash_alpha > 0.0:
		flash_alpha = maxf(0.0, flash_alpha - delta * 4.0)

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


# ============================================================
# Entrées (tactile + souris)
# ============================================================

var _last_input_frame: int = -1

func _input(event: InputEvent) -> void:
	if not _screen_ready or not game_started or game_paused or game_over:
		return

	# Anti-double événement : sur Android, ScreenTouch + MouseButton
	# peuvent arriver dans la même frame. On ne traite qu'un seul.
	var frame := Engine.get_process_frames()
	if frame == _last_input_frame:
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

	if duck_alive and not duck_escaped and ammo > 0:
		ammo -= 1
		flash_alpha = 0.65

		if last_tap_pos.distance_to(duck_pos) <= DUCK_RADIUS * HIT_RADIUS_FACTOR:
			duck_alive = false
			duck_falling = true
			ducks_hit_in_round += 1
			score += 100 * round_num
		elif ammo == 0:
			duck_escaped = true


# ============================================================
# Dessin
# ============================================================

func _draw() -> void:
	if not _screen_ready:
		return

	var screen := _screen_size
	var font := ThemeDB.fallback_font

	_draw_decor(screen)
	_draw_duck()
	_draw_hud(screen, font)

	if flash_alpha > 0.0:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(1, 1, 1, flash_alpha))
		draw_circle(last_tap_pos, 22, Color(1, 0.2, 0.2, flash_alpha))

	if game_over:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, 0.7))
		var title := "VICTOIRE !" if round_num >= MAX_LEVEL else "GAME OVER"
		draw_string(font, Vector2(screen.x / 2.0 - 180, screen.y / 2.0 - 30), title, HORIZONTAL_ALIGNMENT_CENTER, 360, 54, Color(1, 0.3, 0.3))
		draw_string(font, Vector2(screen.x / 2.0 - 220, screen.y / 2.0 + 40), "Score final : " + str(score), HORIZONTAL_ALIGNMENT_CENTER, 440, 30, Color.WHITE)

	if not game_started:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, 0.5))
		draw_string(font, Vector2(screen.x / 2.0 - 260, screen.y / 2.0 - 100), "DUCK HUNT ANDROID", HORIZONTAL_ALIGNMENT_CENTER, 520, 48, Color.WHITE)
		draw_string(font, Vector2(screen.x / 2.0 - 260, screen.y / 2.0 - 40), "100 niveaux - Forêt, Lac, Rivière", HORIZONTAL_ALIGNMENT_CENTER, 520, 26, Color(0.9, 0.9, 0.9))


func _draw_decor(screen: Vector2) -> void:
	match current_decor:
		DECOR_FOREST:
			_draw_forest(screen)
		DECOR_LAKE:
			_draw_lake(screen)
		DECOR_RIVER:
			_draw_river(screen)


func _draw_forest(screen: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, screen), Color(0.45, 0.75, 0.95))
	var cloud_offset := fmod(decor_scroll * 0.3, screen.x + 300.0)
	for i in range(3):
		var cx := fmod(cloud_offset + i * 500.0, screen.x + 300.0) - 150.0
		draw_circle(Vector2(cx, 120), 40, Color.WHITE)
		draw_circle(Vector2(cx + 40, 120), 50, Color.WHITE)
		draw_circle(Vector2(cx + 80, 120), 38, Color.WHITE)
	var tree_offset := fmod(decor_scroll, 200.0)
	for i in range(8):
		var tx := i * 200.0 - tree_offset
		if tx < -100.0 or tx > screen.x + 100.0:
			continue
		var th := 180.0 + (i % 3) * 40.0
		draw_rect(Rect2(tx - 15.0, screen.y - GROUND_HEIGHT - th, 30.0, th), Color(0.35, 0.22, 0.1))
		draw_circle(Vector2(tx, screen.y - GROUND_HEIGHT - th - 30.0), 70.0, Color(0.1, 0.5, 0.15))
		draw_circle(Vector2(tx - 40.0, screen.y - GROUND_HEIGHT - th - 10.0), 50.0, Color(0.15, 0.6, 0.2))
		draw_circle(Vector2(tx + 40.0, screen.y - GROUND_HEIGHT - th - 10.0), 50.0, Color(0.15, 0.6, 0.2))
	draw_rect(Rect2(0, screen.y - GROUND_HEIGHT, screen.x, GROUND_HEIGHT), Color(0.15, 0.55, 0.18))
	draw_rect(Rect2(0, screen.y - 80, screen.x, 80), Color(0.55, 0.35, 0.15))


func _draw_lake(screen: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, screen), Color(0.6, 0.8, 1.0))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, screen.y - GROUND_HEIGHT),
		Vector2(200, screen.y - GROUND_HEIGHT - 250),
		Vector2(400, screen.y - GROUND_HEIGHT)
	]), Color(0.5, 0.55, 0.65))
	draw_colored_polygon(PackedVector2Array([
		Vector2(350, screen.y - GROUND_HEIGHT),
		Vector2(600, screen.y - GROUND_HEIGHT - 300),
		Vector2(850, screen.y - GROUND_HEIGHT)
	]), Color(0.55, 0.6, 0.7))
	draw_colored_polygon(PackedVector2Array([
		Vector2(800, screen.y - GROUND_HEIGHT),
		Vector2(1050, screen.y - GROUND_HEIGHT - 260),
		Vector2(1280, screen.y - GROUND_HEIGHT)
	]), Color(0.5, 0.55, 0.65))
	var lake_rect := Rect2(0, screen.y - GROUND_HEIGHT, screen.x, GROUND_HEIGHT)
	draw_rect(lake_rect, Color(0.2, 0.5, 0.75))
	for i in range(12):
		var ry := screen.y - GROUND_HEIGHT + 10.0 + i * 9.0
		var rx := fmod(decor_scroll * 2.0 + i * 120.0, screen.x + 100.0) - 100.0
		draw_rect(Rect2(rx, ry, 60.0, 3.0), Color(0.4, 0.7, 0.9, 0.6))
	for i in range(10):
		var rx2 := i * 140.0 + 40.0
		draw_rect(Rect2(rx2, screen.y - GROUND_HEIGHT - 80.0, 6.0, 80.0), Color(0.3, 0.5, 0.2))


func _draw_river(screen: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, screen), Color(0.5, 0.78, 0.98))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, screen.y - GROUND_HEIGHT),
		Vector2(300, screen.y - GROUND_HEIGHT - 180),
		Vector2(600, screen.y - GROUND_HEIGHT)
	]), Color(0.3, 0.55, 0.3))
	draw_colored_polygon(PackedVector2Array([
		Vector2(500, screen.y - GROUND_HEIGHT),
		Vector2(900, screen.y - GROUND_HEIGHT - 220),
		Vector2(1280, screen.y - GROUND_HEIGHT)
	]), Color(0.25, 0.5, 0.25))
	var river_rect := Rect2(0, screen.y - GROUND_HEIGHT, screen.x, GROUND_HEIGHT)
	draw_rect(river_rect, Color(0.25, 0.6, 0.85))
	for i in range(15):
		var ry := screen.y - GROUND_HEIGHT + 5.0 + i * 8.0
		var rx := fmod(decor_scroll * 3.0 + i * 90.0, screen.x + 80.0) - 80.0
		draw_rect(Rect2(rx, ry, 40.0, 3.0), Color(0.6, 0.85, 1.0, 0.7))
	draw_rect(Rect2(0, screen.y - 80, screen.x, 80), Color(0.5, 0.35, 0.2))


func _draw_duck() -> void:
	if not (duck_alive or duck_falling):
		return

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


func _draw_hud(screen: Vector2, font: Font) -> void:
	draw_string(font, Vector2(40, 55), "NIVEAU " + str(round_num) + "/" + str(MAX_LEVEL), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)
	draw_string(font, Vector2(screen.x - 320, 55), "SCORE: " + str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)

	for i in range(AMMO_PER_DUCK):
		var col := Color(1.0, 0.85, 0.1) if i < ammo else Color(0.3, 0.3, 0.3, 0.5)
		draw_rect(Rect2(45 + i * 30, screen.y - 60, 18, 38), col)

	for i in range(ducks_per_round):
		var col := Color(0.9, 0.2, 0.2) if i < ducks_hit_in_round else Color(0.2, 0.2, 0.2, 0.6)
		draw_circle(Vector2(screen.x / 2.0 - (ducks_per_round * 20.0) + i * 40, screen.y - 42), 14, col)
