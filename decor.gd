extends Node2D
class_name Decor

# ============================================================
# Decor - Dessine le décor de fond (forêt, lac, rivière)
# ============================================================

const GROUND_HEIGHT: float = 120.0
const DECOR_FOREST: int = 0
const DECOR_LAKE: int = 1
const DECOR_RIVER: int = 2
const DECOR_COUNT: int = 3

# --- Couleurs ---
const COL_SKY_FOREST: Color = Color(0.45, 0.75, 0.95)
const COL_SKY_LAKE: Color = Color(0.6, 0.8, 1.0)
const COL_SKY_RIVER: Color = Color(0.5, 0.78, 0.98)
const COL_CLOUD: Color = Color.WHITE
const COL_TREE_TRUNK: Color = Color(0.35, 0.22, 0.1)
const COL_TREE_LEAF_DARK: Color = Color(0.1, 0.5, 0.15)
const COL_TREE_LEAF_LIGHT: Color = Color(0.15, 0.6, 0.2)
const COL_GRASS: Color = Color(0.15, 0.55, 0.18)
const COL_DIRT: Color = Color(0.55, 0.35, 0.15)
const COL_MOUNTAIN_1: Color = Color(0.5, 0.55, 0.65)
const COL_MOUNTAIN_2: Color = Color(0.55, 0.6, 0.7)
const COL_LAKE_WATER: Color = Color(0.2, 0.5, 0.75)
const COL_LAKE_REFLECT: Color = Color(0.4, 0.7, 0.9, 0.6)
const COL_REED: Color = Color(0.3, 0.5, 0.2)
const COL_HILL_1: Color = Color(0.3, 0.55, 0.3)
const COL_HILL_2: Color = Color(0.25, 0.5, 0.25)
const COL_RIVER_WATER: Color = Color(0.25, 0.6, 0.85)
const COL_RIVER_REFLECT: Color = Color(0.6, 0.85, 1.0, 0.7)

# --- État ---
var current_decor: int = DECOR_FOREST
var scroll: float = 0.0
var scroll_speed: float = 40.0
var paused: bool = false

var _screen_size: Vector2 = Vector2(1280.0, 720.0)


func _ready() -> void:
	_screen_size = get_viewport().get_visible_rect().size
	get_viewport().size_changed.connect(_on_resized)


func _on_resized() -> void:
	var s := get_viewport().get_visible_rect().size
	if s.x > 0.0 and s.y > 0.0:
		_screen_size = s
		queue_redraw()


func set_decor(index: int) -> void:
	current_decor = index % DECOR_COUNT
	queue_redraw()


func _process(delta: float) -> void:
	if not paused:
		scroll += delta * scroll_speed
		queue_redraw()


func _draw() -> void:
	var screen := _screen_size
	match current_decor:
		DECOR_FOREST:
			_draw_forest(screen)
		DECOR_LAKE:
			_draw_lake(screen)
		DECOR_RIVER:
			_draw_river(screen)


func _draw_forest(screen: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, screen), COL_SKY_FOREST)
	var cloud_offset := fmod(scroll * 0.3, screen.x + 300.0)
	for i in range(3):
		var cx := fmod(cloud_offset + i * 500.0, screen.x + 300.0) - 150.0
		draw_circle(Vector2(cx, 120), 40, COL_CLOUD)
		draw_circle(Vector2(cx + 40, 120), 50, COL_CLOUD)
		draw_circle(Vector2(cx + 80, 120), 38, COL_CLOUD)
	var tree_offset := fmod(scroll, 200.0)
	for i in range(8):
		var tx := i * 200.0 - tree_offset
		if tx < -100.0 or tx > screen.x + 100.0:
			continue
		var th := 180.0 + (i % 3) * 40.0
		draw_rect(Rect2(tx - 15.0, screen.y - GROUND_HEIGHT - th, 30.0, th), COL_TREE_TRUNK)
		draw_circle(Vector2(tx, screen.y - GROUND_HEIGHT - th - 30.0), 70.0, COL_TREE_LEAF_DARK)
		draw_circle(Vector2(tx - 40.0, screen.y - GROUND_HEIGHT - th - 10.0), 50.0, COL_TREE_LEAF_LIGHT)
		draw_circle(Vector2(tx + 40.0, screen.y - GROUND_HEIGHT - th - 10.0), 50.0, COL_TREE_LEAF_LIGHT)
	draw_rect(Rect2(0, screen.y - GROUND_HEIGHT, screen.x, GROUND_HEIGHT), COL_GRASS)
	draw_rect(Rect2(0, screen.y - 80, screen.x, 80), COL_DIRT)


func _draw_lake(screen: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, screen), COL_SKY_LAKE)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, screen.y - GROUND_HEIGHT),
		Vector2(200, screen.y - GROUND_HEIGHT - 250),
		Vector2(400, screen.y - GROUND_HEIGHT)
	]), COL_MOUNTAIN_1)
	draw_colored_polygon(PackedVector2Array([
		Vector2(350, screen.y - GROUND_HEIGHT),
		Vector2(600, screen.y - GROUND_HEIGHT - 300),
		Vector2(850, screen.y - GROUND_HEIGHT)
	]), COL_MOUNTAIN_2)
	draw_colored_polygon(PackedVector2Array([
		Vector2(800, screen.y - GROUND_HEIGHT),
		Vector2(1050, screen.y - GROUND_HEIGHT - 260),
		Vector2(1280, screen.y - GROUND_HEIGHT)
	]), COL_MOUNTAIN_1)
	draw_rect(Rect2(0, screen.y - GROUND_HEIGHT, screen.x, GROUND_HEIGHT), COL_LAKE_WATER)
	for i in range(12):
		var ry := screen.y - GROUND_HEIGHT + 10.0 + i * 9.0
		var rx := fmod(scroll * 2.0 + i * 120.0, screen.x + 100.0) - 100.0
		draw_rect(Rect2(rx, ry, 60.0, 3.0), COL_LAKE_REFLECT)
	for i in range(10):
		var rx2 := i * 140.0 + 40.0
		draw_rect(Rect2(rx2, screen.y - GROUND_HEIGHT - 80.0, 6.0, 80.0), COL_REED)


func _draw_river(screen: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, screen), COL_SKY_RIVER)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, screen.y - GROUND_HEIGHT),
		Vector2(300, screen.y - GROUND_HEIGHT - 180),
		Vector2(600, screen.y - GROUND_HEIGHT)
	]), COL_HILL_1)
	draw_colored_polygon(PackedVector2Array([
		Vector2(500, screen.y - GROUND_HEIGHT),
		Vector2(900, screen.y - GROUND_HEIGHT - 220),
		Vector2(1280, screen.y - GROUND_HEIGHT)
	]), COL_HILL_2)
	draw_rect(Rect2(0, screen.y - GROUND_HEIGHT, screen.x, GROUND_HEIGHT), COL_RIVER_WATER)
	for i in range(15):
		var ry := screen.y - GROUND_HEIGHT + 5.0 + i * 8.0
		var rx := fmod(scroll * 3.0 + i * 90.0, screen.x + 80.0) - 80.0
		draw_rect(Rect2(rx, ry, 40.0, 3.0), COL_RIVER_REFLECT)
	draw_rect(Rect2(0, screen.y - 80, screen.x, 80), COL_DIRT)
