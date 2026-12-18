extends Node2D
class_name HUD

# ============================================================
# HUD - Affiche niveau, score, cartouches, progression, bannières
# ============================================================

const MAX_LEVEL: int = 100
const AMMO_PER_DUCK: int = 6

# --- Couleurs ---
const COL_TEXT: Color = Color.WHITE
const COL_AMMO_ACTIVE: Color = Color(1.0, 0.85, 0.1)
const COL_AMMO_EMPTY: Color = Color(0.3, 0.3, 0.3, 0.5)
const COL_PROGRESS_HIT: Color = Color(0.9, 0.2, 0.2)
const COL_PROGRESS_MISS: Color = Color(0.2, 0.2, 0.2, 0.6)
const COL_BANNER_OK: Color = Color(0.2, 0.9, 0.3)
const COL_BANNER_FAIL: Color = Color(1.0, 0.3, 0.3)

# --- État ---
var score: int = 0
var round_num: int = 1
var ammo: int = AMMO_PER_DUCK
var ducks_hit_in_round: int = 0
var ducks_per_round: int = 5
var banner_text: String = ""
var banner_alpha: float = 0.0
var banner_color: Color = COL_BANNER_OK

var _screen_size: Vector2 = Vector2(1280.0, 720.0)
var _font: Font = null


func _ready() -> void:
	_screen_size = get_viewport().get_visible_rect().size
	_font = ThemeDB.fallback_font
	get_viewport().size_changed.connect(_on_resized)


func _on_resized() -> void:
	var s := get_viewport().get_visible_rect().size
	if s.x > 0.0 and s.y > 0.0:
		_screen_size = s
		queue_redraw()


func update(score: int, round_num: int, ammo: int, ducks_hit: int, ducks_per_round: int) -> void:
	self.score = score
	self.round_num = round_num
	self.ammo = ammo
	self.ducks_hit_in_round = ducks_hit
	self.ducks_per_round = ducks_per_round
	queue_redraw()


func show_banner(text: String, color: Color, alpha: float = 1.0) -> void:
	banner_text = text
	banner_color = color
	banner_alpha = alpha
	queue_redraw()


func set_banner_alpha(a: float) -> void:
	banner_alpha = maxf(0.0, a)


func _draw() -> void:
	var screen := _screen_size
	var font := _font
	if font == null:
		return

	# Niveau et score
	draw_string(font, Vector2(40, 55), "NIVEAU " + str(round_num) + "/" + str(MAX_LEVEL), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, COL_TEXT)
	draw_string(font, Vector2(screen.x - 320, 55), "SCORE: " + str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, COL_TEXT)

	# Cartouches
	for i in range(AMMO_PER_DUCK):
		var col := COL_AMMO_ACTIVE if i < ammo else COL_AMMO_EMPTY
		draw_rect(Rect2(45 + i * 30, screen.y - 60, 18, 38), col)

	# Progression des canards
	for i in range(ducks_per_round):
		var col := COL_PROGRESS_HIT if i < ducks_hit_in_round else COL_PROGRESS_MISS
		draw_circle(Vector2(screen.x / 2.0 - (ducks_per_round * 20.0) + i * 40, screen.y - 42), 14, col)

	# Bannière
	if banner_alpha > 0.0:
		var bc := Color(banner_color.r, banner_color.g, banner_color.b, banner_alpha)
		draw_string(font, Vector2(screen.x / 2.0 - 220, 140), banner_text, HORIZONTAL_ALIGNMENT_CENTER, 440, 44, bc)
