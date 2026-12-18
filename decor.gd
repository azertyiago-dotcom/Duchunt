extends Node2D
class_name Decor

# ============================================================
# Decor - Dessine le décor de fond
# 7 décors : forêt, lac, rivière, désert, montagne, plage, nuit
# ============================================================

const GROUND_HEIGHT: float = 120.0
const DECOR_FOREST: int = 0
const DECOR_LAKE: int = 1
const DECOR_RIVER: int = 2
const DECOR_DESERT: int = 3
const DECOR_SNOW: int = 4
const DECOR_BEACH: int = 5
const DECOR_NIGHT: int = 6
const DECOR_COUNT: int = 7

# --- Couleurs ---
const COL_SKY_FOREST: Color = Color(0.45, 0.75, 0.95)
const COL_SKY_LAKE: Color = Color(0.6, 0.8, 1.0)
const COL_SKY_RIVER: Color = Color(0.5, 0.78, 0.98)
const COL_SKY_DESERT: Color = Color(0.95, 0.75, 0.45)
const COL_SKY_SNOW: Color = Color(0.75, 0.82, 0.9)
const COL_SKY_BEACH: Color = Color(0.5, 0.85, 0.95)
const COL_SKY_NIGHT: Color = Color(0.05, 0.08, 0.2)
const COL_CLOUD: Color = Color.WHITE
const COL_CLOUD_NIGHT: Color = Color(0.3, 0.35, 0.5)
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
# Désert
const COL_SAND: Color = Color(0.9, 0.75, 0.45)
const COL_SAND_DARK: Color = Color(0.8, 0.65, 0.35)
const COL_CACTUS: Color = Color(0.2, 0.55, 0.25)
const COL_SUN: Color = Color(1.0, 0.85, 0.3)
# Neige
const COL_SNOW_GROUND: Color = Color(0.95, 0.97, 1.0)
const COL_SNOW_MOUNTAIN: Color = Color(0.85, 0.9, 0.98)
const COL_SNOW_MOUNTAIN_DARK: Color = Color(0.7, 0.78, 0.88)
const COL_PINE: Color = Color(0.12, 0.35, 0.2)
const COL_PINE_SNOW: Color = Color(0.9, 0.95, 1.0)
const COL_FLAKE: Color = Color(1, 1, 1, 0.8)
# Plage
const COL_SEA: Color = Color(0.2, 0.65, 0.85)
const COL_SEA_LIGHT: Color = Color(0.55, 0.85, 0.95)
const COL_SAND_BEACH: Color = Color(0.95, 0.9, 0.7)
const COL_PALM_TRUNK: Color = Color(0.45, 0.3, 0.15)
const COL_PALM_LEAF: Color = Color(0.15, 0.6, 0.25)
# Nuit
const COL_STAR: Color = Color(1, 1, 1)
const COL_MOON: Color = Color(0.95, 0.95, 0.8)
const COL_NIGHT_HILL: Color = Color(0.08, 0.15, 0.1)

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
		DECOR_DESERT:
			_draw_desert(screen)
		DECOR_SNOW:
			_draw_snow(screen)
		DECOR_BEACH:
			_draw_beach(screen)
		DECOR_NIGHT:
			_draw_night(screen)


# ============================================================
# Décors existants
# ============================================================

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


# ============================================================
# Nouveaux décors
# ============================================================

func _draw_desert(screen: Vector2) -> void:
	# Ciel orangé
	draw_rect(Rect2(Vector2.ZERO, screen), COL_SKY_DESERT)
	# Soleil écrasant
	draw_circle(Vector2(screen.x * 0.75, 110), 55, COL_SUN)
	# Dunes défilantes
	var dune_offset := fmod(scroll * 0.5, 400.0)
	for i in range(4):
		var dx := i * 400.0 - dune_offset
		if dx < -400.0 or dx > screen.x + 200.0:
			continue
		draw_colored_polygon(PackedVector2Array([
			Vector2(dx - 200, screen.y - GROUND_HEIGHT),
			Vector2(dx + 100, screen.y - GROUND_HEIGHT - 120),
			Vector2(dx + 400, screen.y - GROUND_HEIGHT)
		]), COL_SAND_DARK)
	# Cactus
	var cactus_offset := fmod(scroll * 0.8, 350.0)
	for i in range(4):
		var cx := i * 350.0 - cactus_offset + 80.0
		if cx < -50.0 or cx > screen.x + 50.0:
			continue
		var ch := 90.0 + (i % 2) * 30.0
		draw_rect(Rect2(cx, screen.y - GROUND_HEIGHT - ch, 18.0, ch), COL_CACTUS)
		draw_rect(Rect2(cx - 20.0, screen.y - GROUND_HEIGHT - ch + 30.0, 12.0, 30.0), COL_CACTUS)
		draw_rect(Rect2(cx + 24.0, screen.y - GROUND_HEIGHT - ch + 40.0, 12.0, 25.0), COL_CACTUS)
	# Sol sable
	draw_rect(Rect2(0, screen.y - GROUND_HEIGHT, screen.x, GROUND_HEIGHT), COL_SAND)
	# Petites rides de sable
	for i in range(8):
		var ry := screen.y - GROUND_HEIGHT + 20.0 + i * 12.0
		var rx := fmod(scroll * 2.0 + i * 160.0, screen.x + 100.0) - 100.0
		draw_rect(Rect2(rx, ry, 50.0, 2.0), COL_SAND_DARK)


func _draw_snow(screen: Vector2) -> void:
	# Ciel gris-bleu
	draw_rect(Rect2(Vector2.ZERO, screen), COL_SKY_SNOW)
	# Montagnes enneigées
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, screen.y - GROUND_HEIGHT),
		Vector2(250, screen.y - GROUND_HEIGHT - 320),
		Vector2(500, screen.y - GROUND_HEIGHT)
	]), COL_SNOW_MOUNTAIN)
	draw_colored_polygon(PackedVector2Array([
		Vector2(250, screen.y - GROUND_HEIGHT - 320),
		Vector2(350, screen.y - GROUND_HEIGHT - 260),
		Vector2(380, screen.y - GROUND_HEIGHT - 220),
		Vector2(250, screen.y - GROUND_HEIGHT - 240),
		Vector2(120, screen.y - GROUND_HEIGHT - 220),
		Vector2(150, screen.y - GROUND_HEIGHT - 260)
	]), COL_SNOW_MOUNTAIN_DARK)
	draw_colored_polygon(PackedVector2Array([
		Vector2(700, screen.y - GROUND_HEIGHT),
		Vector2(1000, screen.y - GROUND_HEIGHT - 350),
		Vector2(1280, screen.y - GROUND_HEIGHT)
	]), COL_SNOW_MOUNTAIN)
	draw_colored_polygon(PackedVector2Array([
		Vector2(1000, screen.y - GROUND_HEIGHT - 350),
		Vector2(1100, screen.y - GROUND_HEIGHT - 280),
		Vector2(1120, screen.y - GROUND_HEIGHT - 230),
		Vector2(1000, screen.y - GROUND_HEIGHT - 260),
		Vector2(880, screen.y - GROUND_HEIGHT - 230),
		Vector2(900, screen.y - GROUND_HEIGHT - 280)
	]), COL_SNOW_MOUNTAIN_DARK)
	# Sapins
	var pine_offset := fmod(scroll, 220.0)
	for i in range(6):
		var px := i * 220.0 - pine_offset + 60.0
		if px < -60.0 or px > screen.x + 60.0:
			continue
		var ph := 130.0 + (i % 2) * 30.0
		draw_rect(Rect2(px - 6.0, screen.y - GROUND_HEIGHT - ph + 40.0, 12.0, ph), COL_PINE)
		draw_colored_polygon(PackedVector2Array([
			Vector2(px - 35.0, screen.y - GROUND_HEIGHT - ph + 60.0),
			Vector2(px, screen.y - GROUND_HEIGHT - ph - 20.0),
			Vector2(px + 35.0, screen.y - GROUND_HEIGHT - ph + 60.0)
		]), COL_PINE)
		draw_colored_polygon(PackedVector2Array([
			Vector2(px - 28.0, screen.y - GROUND_HEIGHT - ph + 100.0),
			Vector2(px, screen.y - GROUND_HEIGHT - ph + 40.0),
			Vector2(px + 28.0, screen.y - GROUND_HEIGHT - ph + 100.0)
		]), COL_PINE)
		# Neige sur le sapin
		draw_circle(Vector2(px, screen.y - GROUND_HEIGHT - ph - 10.0), 8.0, COL_PINE_SNOW)
	# Sol enneigé
	draw_rect(Rect2(0, screen.y - GROUND_HEIGHT, screen.x, GROUND_HEIGHT), COL_SNOW_GROUND)
	# Flocons
	for i in range(25):
		var fx := fmod(scroll * 1.5 + i * 97.0, screen.x)
		var fy := fmod(i * 53.0 + scroll * 0.7, screen.y - 20.0) + 10.0
		draw_circle(Vector2(fx, fy), 2.5, COL_FLAKE)


func _draw_beach(screen: Vector2) -> void:
	# Ciel turquoise
	draw_rect(Rect2(Vector2.ZERO, screen), COL_SKY_BEACH)
	# Soleil
	draw_circle(Vector2(150, 110), 50, COL_SUN)
	# Mer
	draw_rect(Rect2(0, screen.y - GROUND_HEIGHT - 60.0, screen.x, 60.0), COL_SEA)
	# Vagues
	for i in range(10):
		var wx := fmod(scroll * 2.0 + i * 140.0, screen.x + 120.0) - 120.0
		var wy := screen.y - GROUND_HEIGHT - 50.0 + (i % 3) * 15.0
		draw_rect(Rect2(wx, wy, 80.0, 4.0), COL_SEA_LIGHT)
	# Sable
	draw_rect(Rect2(0, screen.y - GROUND_HEIGHT, screen.x, GROUND_HEIGHT), COL_SAND_BEACH)
	# Palmiers
	var palm_offset := fmod(scroll, 400.0)
	for i in range(3):
		var px := i * 400.0 - palm_offset + 150.0
		if px < -80.0 or px > screen.x + 80.0:
			continue
		var ph := 200.0
		# Tronc
		draw_rect(Rect2(px - 6.0, screen.y - GROUND_HEIGHT - ph, 12.0, ph), COL_PALM_TRUNK)
		# Feuilles
		for j in range(5):
			var angle := -PI + j * (PI / 4.0)
			var leaf_x := px + cos(angle) * 70.0
			var leaf_y := screen.y - GROUND_HEIGHT - ph + sin(angle) * 40.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(px, screen.y - GROUND_HEIGHT - ph),
				Vector2(leaf_x, leaf_y - 8.0),
				Vector2(leaf_x, leaf_y + 8.0)
			]), COL_PALM_LEAF)
		# Noix de coco
		draw_circle(Vector2(px, screen.y - GROUND_HEIGHT - ph + 10.0), 7.0, COL_DIRT)


func _draw_night(screen: Vector2) -> void:
	# Ciel bleu nuit
	draw_rect(Rect2(Vector2.ZERO, screen), COL_SKY_NIGHT)
	# Étoiles fixes (ne défilent pas)
	for i in range(40):
		var sx := fmod(i * 173.0, screen.x)
		var sy := fmod(i * 91.0, 300.0) + 20.0
		draw_circle(Vector2(sx, sy), 1.5, COL_STAR)
	# Lune
	draw_circle(Vector2(screen.x - 180, 130), 45, COL_MOON)
	draw_circle(Vector2(screen.x - 160, 120), 38, COL_SKY_NIGHT)
	# Collines nocturnes
	var hill_offset := fmod(scroll * 0.6, 500.0)
	for i in range(3):
		var hx := i * 500.0 - hill_offset - 100.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(hx, screen.y - GROUND_HEIGHT),
			Vector2(hx + 250, screen.y - GROUND_HEIGHT - 160),
			Vector2(hx + 500, screen.y - GROUND_HEIGHT)
		]), COL_NIGHT_HILL)
	# Sol sombre
	draw_rect(Rect2(0, screen.y - GROUND_HEIGHT, screen.x, GROUND_HEIGHT), Color(0.05, 0.1, 0.08))
	# Brins d'herbe nocturne
	for i in range(12):
		var gx := fmod(scroll * 1.2 + i * 110.0, screen.x)
		var gy := screen.y - GROUND_HEIGHT + 10.0
		draw_rect(Rect2(gx, gy, 3.0, 30.0), Color(0.1, 0.2, 0.15))
