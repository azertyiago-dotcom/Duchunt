extends Node2D

# Variables de jeu
var score: int = 0
var round_num: int = 1
var ammo: int = 3
var ducks_hit_in_round: int = 0
var ducks_spawned_in_round: int = 0
const DUCKS_PER_ROUND: int = 5

# État de la cible actuelle
var duck_pos: Vector2 = Vector2.ZERO
var duck_vel: Vector2 = Vector2.ZERO
var duck_alive: bool = false
var duck_falling: bool = false
var duck_escaped: bool = false
var duck_radius: float = 48.0
var wing_timer: float = 0.0

# Effet visuel de tir
var flash_alpha: float = 0.0
var last_tap_pos: Vector2 = Vector2.ZERO
var game_over: bool = false

func _ready() -> void:
	randomize()
	start_round()

func start_round() -> void:
	ducks_hit_in_round = 0
	ducks_spawned_in_round = 0
	spawn_duck()

func spawn_duck() -> void:
	if ducks_spawned_in_round >= DUCKS_PER_ROUND:
		# Vérification fin de manche (minimum 3 canards touchés sur 5)
		if ducks_hit_in_round >= 3:
			round_num += 1
			start_round()
		else:
			game_over = true
		return

	ducks_spawned_in_round += 1
	ammo = 3
	duck_alive = true
	duck_falling = false
	duck_escaped = false

	var screen = get_viewport_rect().size
	duck_pos = Vector2(randf_range(150.0, screen.x - 150.0), screen.y - 140.0)
	
	# Vitesse progressive selon la manche
	var base_speed = 280.0 + (round_num - 1) * 55.0
	var dir_x = -1.0 if randf() < 0.5 else 1.0
	duck_vel = Vector2(dir_x * base_speed, -base_speed * 0.75)

func _process(delta: float) -> void:
	wing_timer += delta * 12.0
	if flash_alpha > 0.0:
		flash_alpha = max(0.0, flash_alpha - delta * 4.0)

	if game_over:
		queue_redraw()
		return

	var screen = get_viewport_rect().size

	if duck_alive:
		duck_pos += duck_vel * delta
		
		# Rebonds sur les bords gauche/droit et plafond (sauf si plus de balles)
		if duck_pos.x < 60.0:
			duck_pos.x = 60.0
			duck_vel.x = abs(duck_vel.x)
		elif duck_pos.x > screen.x - 60.0:
			duck_pos.x = screen.x - 60.0
			duck_vel.x = -abs(duck_vel.x)
			
		if not duck_escaped:
			if duck_pos.y < 80.0:
				duck_pos.y = 80.0
				duck_vel.y = abs(duck_vel.y)
			elif duck_pos.y > screen.y - 150.0:
				duck_pos.y = screen.y - 150.0
				duck_vel.y = -abs(duck_vel.y)
		else:
			# Le canard s'enfuit vers le haut
			duck_vel = Vector2(0, -450.0)
			if duck_pos.y < -80.0:
				duck_alive = false
				spawn_duck()

	elif duck_falling:
		duck_pos.y += 550.0 * delta
		if duck_pos.y > screen.y - 110.0:
			duck_falling = false
			spawn_duck()

	queue_redraw()

func _input(event: InputEvent) -> void:
	# Support tactile (Android) et clic souris (test PC)
	var tapped = false
	if event is InputEventScreenTouch and event.pressed:
		last_tap_pos = event.position
		tapped = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		last_tap_pos = event.position
		tapped = true

	if not tapped:
		return

	if game_over:
		score = 0
		round_num = 1
		game_over = false
		start_round()
		return

	if duck_alive and not duck_escaped and ammo > 0:
		ammo -= 1
		flash_alpha = 0.65
		
		# Vérification de la touche (marge généreuse adaptée aux doigts sur mobile)
		if last_tap_pos.distance_to(duck_pos) <= duck_radius * 1.4:
			duck_alive = false
			duck_falling = true
			ducks_hit_in_round += 1
			score += 100 * round_num
		elif ammo == 0:
			duck_escaped = true

func _draw() -> void:
	var screen = get_viewport_rect().size
	var font = ThemeDB.fallback_font

	# 1. Ciel bleu rétro
	draw_rect(Rect2(Vector2.ZERO, screen), Color(0.24, 0.74, 0.98))

	# 2. Nuages décoratifs
	draw_circle(Vector2(220, 140), 40, Color.WHITE)
	draw_circle(Vector2(260, 140), 50, Color.WHITE)
	draw_circle(Vector2(300, 140), 38, Color.WHITE)
	draw_circle(Vector2(920, 180), 45, Color.WHITE)
	draw_circle(Vector2(970, 180), 55, Color.WHITE)

	# 3. Dessin du canard
	if duck_alive or duck_falling:
		var dir = -1.0 if duck_vel.x < 0 else 1.0
		# Corps
		draw_circle(duck_pos, 32, Color(0.45, 0.25, 0.1))
		# Tête verte
		draw_circle(duck_pos + Vector2(24 * dir, -18), 18, Color(0.05, 0.55, 0.15))
		# Bec jaune
		var beak = PackedVector2Array([
			duck_pos + Vector2(38 * dir, -22),
			duck_pos + Vector2(56 * dir, -16),
			duck_pos + Vector2(38 * dir, -10)
		])
		draw_colored_polygon(beak, Color(1.0, 0.85, 0.0))
		# Aile battante
		var wing_y = sin(wing_timer) * 18.0 if duck_alive else 0.0
		var wing = PackedVector2Array([
			duck_pos + Vector2(-10 * dir, -5),
			duck_pos + Vector2(12 * dir, -5),
			duck_pos + Vector2(0, -25 + wing_y)
		])
		draw_colored_polygon(wing, Color(0.85, 0.85, 0.85))

	# 4. Sol et herbe au premier plan
	draw_rect(Rect2(0, screen.y - 120, screen.x, 120), Color(0.15, 0.68, 0.18))
	draw_rect(Rect2(0, screen.y - 80, screen.x, 80), Color(0.55, 0.35, 0.15))

	# 5. Interface HUD (Manche, Score, Balles)
	draw_string(font, Vector2(40, 55), "MANCHE " + str(round_num), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)
	draw_string(font, Vector2(screen.x - 320, 55), "SCORE: " + str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)

	# Icônes de balles restantes
	for i in range(3):
		var col = Color(1.0, 0.85, 0.1) if i < ammo else Color(0.3, 0.3, 0.3, 0.5)
		draw_rect(Rect2(45 + i * 35, screen.y - 60, 18, 38), col)

	# Progression des canards de la manche
	for i in range(DUCKS_PER_ROUND):
		var col = Color(0.9, 0.2, 0.2) if i < ducks_hit_in_round else Color(0.2, 0.2, 0.2, 0.6)
		draw_circle(Vector2(screen.x / 2.0 - 80 + i * 40, screen.y - 42), 14, col)

	# 6. Flash blanc lors du tir
	if flash_alpha > 0.0:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(1, 1, 1, flash_alpha))
		draw_circle(last_tap_pos, 22, Color(1, 0.2, 0.2, flash_alpha))

	# 7. Écran Game Over
	if game_over:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, 0.7))
		draw_string(font, Vector2(screen.x / 2.0 - 180, screen.y / 2.0 - 30), "GAME OVER", HORIZONTAL_ALIGNMENT_CENTER, 360, 54, Color(1, 0.3, 0.3))
		draw_string(font, Vector2(screen.x / 2.0 - 220, screen.y / 2.0 + 40), "Touchez l'écran pour rejouer", HORIZONTAL_ALIGNMENT_CENTER, 440, 30, Color.WHITE)
