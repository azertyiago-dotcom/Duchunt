extends Node2D
class_name Duck

# ============================================================
# Duck - Physique et dessin du canard
# ============================================================

const GROUND_HEIGHT: float = 120.0
const SPAWN_MARGIN_X: float = 150.0
const SPAWN_MARGIN_TOP: float = 80.0
const SPAWN_MARGIN_BOTTOM: float = 150.0
const BASE_SPEED: float = 260.0
const SPEED_PER_LEVEL: float = 4.0
const FALL_SPEED: float = 550.0
const ESCAPE_SPEED: float = 450.0
const DUCK_RADIUS: float = 48.0

# --- Couleurs ---
const COL_BODY: Color = Color(0.45, 0.25, 0.1)
const COL_HEAD: Color = Color(0.05, 0.55, 0.15)
const COL_BEAK: Color = Color(1.0, 0.85, 0.0)
const COL_WING: Color = Color(0.85, 0.85, 0.85)
const COL_EYE: Color = Color.BLACK

# --- Signaux ---
signal duck_escaped
signal duck_fell
signal duck_hit

# --- État ---
var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var alive: bool = false
var falling: bool = false
var escaped: bool = false
var wing_timer: float = 0.0
var round_num: int = 1

var _screen_size: Vector2 = Vector2(1280.0, 720.0)


func _ready() -> void:
	_screen_size = get_viewport().get_visible_rect().size
	get_viewport().size_changed.connect(_on_resized)


func _on_resized() -> void:
	var s := get_viewport().get_visible_rect().size
	if s.x > 0.0 and s.y > 0.0:
		_screen_size = s


func spawn(level: int) -> void:
	round_num = level
	alive = true
	falling = false
	escaped = false

	var min_x := SPAWN_MARGIN_X
	var max_x := maxf(min_x + 1.0, _screen_size.x - SPAWN_MARGIN_X)
	pos = Vector2(randf_range(min_x, max_x), _screen_size.y - 140.0)

	var base_speed := BASE_SPEED + (level - 1) * SPEED_PER_LEVEL
	var dir_x := -1.0 if randf() < 0.5 else 1.0
	vel = Vector2(dir_x * base_speed, -base_speed * 0.75)
	queue_redraw()


func hit() -> bool:
	if not alive or escaped:
		return false
	alive = false
	falling = true
	emit_signal("duck_hit")
	return true


func escape() -> void:
	if alive and not escaped:
		escaped = true


func is_active() -> bool:
	return alive or falling


func _process(delta: float) -> void:
	wing_timer += delta * 12.0

	if alive:
		pos += vel * delta

		if pos.x < 60.0:
			pos.x = 60.0
			vel.x = absf(vel.x)
		elif pos.x > _screen_size.x - 60.0:
			pos.x = _screen_size.x - 60.0
			vel.x = -absf(vel.x)

		if not escaped:
			if pos.y < SPAWN_MARGIN_TOP:
				pos.y = SPAWN_MARGIN_TOP
				vel.y = absf(vel.y)
			elif pos.y > _screen_size.y - SPAWN_MARGIN_BOTTOM:
				pos.y = _screen_size.y - SPAWN_MARGIN_BOTTOM
				vel.y = -absf(vel.y)
		else:
			vel = Vector2(0.0, -ESCAPE_SPEED)
			if pos.y < -80.0:
				alive = false
				emit_signal("duck_escaped")

	elif falling:
		pos.y += FALL_SPEED * delta
		if pos.y > _screen_size.y - GROUND_HEIGHT + 10.0:
			falling = false
			emit_signal("duck_fell")

	queue_redraw()


func _draw() -> void:
	if not is_active():
		return

	var dir := -1.0 if vel.x < 0.0 else 1.0

	draw_circle(pos, 32, COL_BODY)
	draw_circle(pos + Vector2(24 * dir, -18), 18, COL_HEAD)
	var beak := PackedVector2Array([
		pos + Vector2(38 * dir, -22),
		pos + Vector2(56 * dir, -16),
		pos + Vector2(38 * dir, -10)
	])
	draw_colored_polygon(beak, COL_BEAK)
	var wing_y := sin(wing_timer) * 18.0 if alive else 0.0
	var wing := PackedVector2Array([
		pos + Vector2(-10 * dir, -5),
		pos + Vector2(12 * dir, -5),
		pos + Vector2(0, -25 + wing_y)
	])
	draw_colored_polygon(wing, COL_WING)
	draw_circle(pos + Vector2(28 * dir, -22), 4, COL_EYE)
