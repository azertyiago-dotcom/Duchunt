extends Node2D

# ============================================================
# DuckHuntAndroid - Chef d'orchestre
# Godot 4.3 - 2D procédural, 100 niveaux
# Version sans class_name (compatible tous projets)
# ============================================================

const MAX_LEVEL: int = 100
const DUCKS_PER_ROUND_BASE: int = 5
const AMMO_PER_DUCK: int = 6
const DUCK_RADIUS: float = 48.0
const HIT_RADIUS_FACTOR: float = 1.4
const TAP_COOLDOWN_SEC: float = 0.12
const ROUND_BANNER_DURATION: float = 1.4

const SAVE_PATH: String = "user://save.cfg"
const SAVE_SECTION: String = "progress"
var _best_score: int = 0
var _has_save: bool = false

var score: int = 0
var round_num: int = 1
var ammo: int = AMMO_PER_DUCK
var ducks_hit_in_round: int = 0
var ducks_spawned_in_round: int = 0
var ducks_per_round: int = DUCKS_PER_ROUND_BASE
var ducks_to_pass: int = 3
var game_over: bool = false
var game_started: bool = false
var game_paused: bool = false

var flash_alpha: float = 0.0
var tap_mark_alpha: float = 0.0
var last_tap_pos: Vector2 = Vector2.ZERO

var _last_tap_time: float = -100.0
var _last_input_frame: int = -1

var _screen_size: Vector2 = Vector2(1280.0, 720.0)
var _screen_ready: bool = false

var _audio_shoot: AudioStreamPlayer
var _audio_hit: AudioStreamPlayer
var _audio_round_ok: AudioStreamPlayer
var _audio_round_fail: AudioStreamPlayer

# --- Debug overlay ---
var _debug_lines: Array = []
const DEBUG_MAX_LINES: int = 8
const DEBUG_DURATION: float = 4.0

@onready var decor: Node2D = $Decor
@onready var duck: Node2D = $Duck
@onready var hud: Node2D = $HUD
@onready var start_button: Button = $UILayer/StartButton
@onready var pause_button: Button = $UILayer/PauseButton
@onready var restart_button: Button = $UILayer/RestartButton
@onready var save_quit_button: Button = $UILayer/SaveQuitButton


func _ready() -> void:
	_log("_ready")
	randomize()
	await get_tree().process_frame
	_update_screen_size()
	get_viewport().size_changed.connect(_update_screen_size)
	_screen_ready = true

	_audio_shoot = _make_audio("res://shoot.wav")
	_audio_hit = _make_audio("res://hit.wav")
	_audio_round_ok = _make_audio("res://round_ok.wav")
	_audio_round_fail = _make_audio("res://round_fail.wav")

	if duck:
		duck.duck_escaped.connect(_on_duck_escaped)
		duck.duck_fell.connect(_on_duck_fell)
		duck.duck_hit.connect(_on_duck_hit)

	_log("decor=" + str(decor != null))
	_log("duck=" + str(duck != null))
	_log("hud=" + str(hud != null))
	_log("start_button=" + str(start_button != null))
	_log("pause_button=" + str(pause_button != null))
	_log("restart_button=" + str(restart_button != null))
	_log("save_quit_button=" + str(save_quit_button != null))

	if start_button:
		start_button.pressed.connect(_on_start_pressed)
	if pause_button:
		pause_button.pressed.connect(_on_pause_pressed)
	if restart_button:
		restart_button.pressed.connect(_on_restart_pressed)
	if save_quit_button:
		save_quit_button.pressed.connect(_on_save_quit_pressed)

	_load_save()

	game_started = false
	game_paused = false
	if start_button:
		start_button.visible = true
	if pause_button:
		pause_button.visible = false
	if restart_button:
		restart_button.visible = true
	if save_quit_button:
		save_quit_button.visible = true
	if decor:
		decor.paused = true
	queue_redraw()


func _log(msg: String) -> void:
	print("[Main] ", msg)
	_debug_lines.append({"text": msg, "time": DEBUG_DURATION})
	while _debug_lines.size() > DEBUG_MAX_LINES:
		_debug_lines.pop_front()


func _make_audio(path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	if ResourceLoader.exists(path):
		p.stream = load(path)
	return p


func _play(sfx: AudioStreamPlayer) -> void:
	if sfx and sfx.stream:
		sfx.play()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED \
		or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if game_started and not game_over and not game_paused:
			game_paused = true
			if decor:
				decor.paused = true
			if pause_button:
				pause_button.text = "Reprendre"


func _update_screen_size() -> void:
	var s := get_viewport().get_visible_rect().size
	if s.x > 0.0 and s.y > 0.0:
		_screen_size = s


# ============================================================
# Sauvegarde
# ============================================================

func _load_save() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(SAVE_PATH)
	if err == OK:
		_has_save = true
		_best_score = cfg.get_value(SAVE_SECTION, "best_score", 0)
		round_num = cfg.get_value(SAVE_SECTION, "round_num", 1)
		score = cfg.get_value(SAVE_SECTION, "score", 0)
		round_num = clampi(round_num, 1, MAX_LEVEL)
		score = maxi(score, 0)
	else:
		_has_save = false
		_best_score = 0
		round_num = 1
		score = 0


func _save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	_best_score = maxi(_best_score, score)
	cfg.set_value(SAVE_SECTION, "best_score", _best_score)
	cfg.set_value(SAVE_SECTION, "round_num", round_num)
	cfg.set_value(SAVE_SECTION, "score", score)
	cfg.save(SAVE_PATH)
	_has_save = true


func _delete_save() -> void:
	var dir := DirAccess.open("user://")
	if dir and dir.file_exists("save.cfg"):
		dir.remove("save.cfg")
	_has_save = false


func _on_save_quit_pressed() -> void:
	_log("save_quit pressed")
	_save_progress()
	game_started = false
	game_paused = false
	game_over = false
	if decor:
		decor.paused = true
	if start_button:
		start_button.visible = true
	if pause_button:
		pause_button.visible = false
		pause_button.text = "Pause"
	if save_quit_button:
		save_quit_button.visible = true
	queue_redraw()


# ============================================================
# Boutons
# ============================================================

func _on_start_pressed() -> void:
	_log("start pressed, game_started=" + str(game_started))
	if not game_started:
		_load_save()
		game_started = true
		game_paused = false
		game_over = false
		if decor:
			decor.paused = false
		if start_button:
			start_button.visible = false
		if pause_button:
			pause_button.visible = true
			pause_button.text = "Pause"
		if save_quit_button:
			save_quit_button.visible = true
		start_round()
	else:
		game_paused = false
		if decor:
			decor.paused = false
		if pause_button:
			pause_button.text = "Pause"


func _on_pause_pressed() -> void:
	_log("pause pressed")
	if not game_started:
		return
	game_paused = not game_paused
	if decor:
		decor.paused = game_paused
	if pause_button:
		pause_button.text = "Reprendre" if game_paused else "Pause"


func _on_restart_pressed() -> void:
	_log("restart pressed")
	_delete_save()
	score = 0
	round_num = 1
	game_started = true
	game_paused = false
	game_over = false
	if decor:
		decor.paused = false
	if start_button:
		start_button.visible = false
	if pause_button:
		pause_button.visible = true
		pause_button.text = "Pause"
	if save_quit_button:
		save_quit_button.visible = true
	start_round()


# ============================================================
# Manches
# ============================================================

func start_round() -> void:
	ducks_per_round = DUCKS_PER_ROUND_BASE + (round_num - 1) / 10
	ducks_to_pass = maxi(3, ducks_per_round - 2)
	ducks_hit_in_round = 0
	ducks_spawned_in_round = 0
	if decor:
		# 7 décors : on utilise le modulo 7 en dur pour éviter la dépendance à Decor.DECOR_COUNT
		decor.set_decor((round_num - 1) % 7)
	spawn_duck()


func spawn_duck() -> void:
	if ducks_spawned_in_round >= ducks_per_round:
		_end_round()
		return

	ducks_spawned_in_round += 1
	ammo = AMMO_PER_DUCK
	if duck:
		duck.spawn(round_num)
	if hud:
		hud.update(score, round_num, ammo, ducks_hit_in_round, ducks_per_round)


func _end_round() -> void:
	if ducks_hit_in_round >= ducks_to_pass:
		if round_num >= MAX_LEVEL:
			game_over = true
			_save_progress()
		else:
			if hud:
				hud.show_banner("MANCHE RÉUSSIE !", Color(0.2, 0.9, 0.3))
			_play(_audio_round_ok)
			round_num += 1
			_save_progress()
			start_round()
	else:
		game_over = true
		if hud:
			hud.show_banner("MANCHE RATÉE", Color(1.0, 0.3, 0.3))
		_play(_audio_round_fail)
		_save_progress()


func _on_duck_escaped() -> void:
	spawn_duck()


func _on_duck_fell() -> void:
	spawn_duck()


func _on_duck_hit() -> void:
	ducks_hit_in_round += 1
	score += 100 * round_num
	if hud:
		hud.update(score, round_num, ammo, ducks_hit_in_round, ducks_per_round)
	_play(_audio_hit)


# ============================================================
# Boucle de jeu
# ============================================================

func _process(delta: float) -> void:
	if not _screen_ready:
		return

	for line in _debug_lines:
		line["time"] -= delta
	while _debug_lines.size() > 0 and _debug_lines[0]["time"] <= 0.0:
		_debug_lines.pop_front()

	if hud and hud.banner_alpha > 0.0:
		hud.set_banner_alpha(hud.banner_alpha - delta / ROUND_BANNER_DURATION)
		hud.queue_redraw()

	if game_paused:
		queue_redraw()
		return

	if flash_alpha > 0.0:
		flash_alpha = maxf(0.0, flash_alpha - delta * 4.0)
	if tap_mark_alpha > 0.0:
		tap_mark_alpha = maxf(0.0, tap_mark_alpha - delta * 3.0)

	if not game_started or game_over:
		queue_redraw()
		return

	queue_redraw()


# ============================================================
# Entrées de tir
# ============================================================

func _input(event: InputEvent) -> void:
	if not _screen_ready or not game_started or game_paused or game_over:
		return
	if duck == null:
		return

	var frame := Engine.get_process_frames()
	if frame == _last_input_frame:
		return

	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_tap_time < TAP_COOLDOWN_SEC:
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

	if duck.alive and not duck.escaped and ammo > 0:
		ammo -= 1
		if hud:
			hud.update(score, round_num, ammo, ducks_hit_in_round, ducks_per_round)
		flash_alpha = 0.65
		tap_mark_alpha = 1.0
		_play(_audio_shoot)

		if last_tap_pos.distance_to(duck.pos) <= DUCK_RADIUS * HIT_RADIUS_FACTOR:
			duck.hit()
		elif ammo == 0:
			duck.escape()


# ============================================================
# Dessin (overlays)
# ============================================================

func _draw() -> void:
	if not _screen_ready:
		return

	var screen := _screen_size
	var font := ThemeDB.fallback_font

	if flash_alpha > 0.0:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(1, 1, 1, flash_alpha))

	if tap_mark_alpha > 0.0:
		var c := Color(1, 0.2, 0.2, tap_mark_alpha)
		draw_arc(last_tap_pos, 26.0, 0.0, TAU, 24, c, 3.0)
		draw_line(last_tap_pos + Vector2(-18, 0), last_tap_pos + Vector2(-8, 0), c, 3.0)
		draw_line(last_tap_pos + Vector2(8, 0), last_tap_pos + Vector2(18, 0), c, 3.0)
		draw_line(last_tap_pos + Vector2(0, -18), last_tap_pos + Vector2(0, -8), c, 3.0)
		draw_line(last_tap_pos + Vector2(0, 8), last_tap_pos + Vector2(0, 18), c, 3.0)

	if game_over:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, 0.7))
		var title := "VICTOIRE !" if round_num >= MAX_LEVEL else "GAME OVER"
		draw_string(font, Vector2(screen.x / 2.0 - 180, screen.y / 2.0 - 60), title, HORIZONTAL_ALIGNMENT_CENTER, 360, 54, Color(1, 0.3, 0.3))
		draw_string(font, Vector2(screen.x / 2.0 - 260, screen.y / 2.0 - 10), "Score : " + str(score), HORIZONTAL_ALIGNMENT_CENTER, 520, 30, Color.WHITE)
		draw_string(font, Vector2(screen.x / 2.0 - 260, screen.y / 2.0 + 30), "Meilleur score : " + str(_best_score), HORIZONTAL_ALIGNMENT_CENTER, 520, 26, Color(0.9, 0.9, 0.9))

	if not game_started:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, 0.5))
		draw_string(font, Vector2(screen.x / 2.0 - 260, screen.y / 2.0 - 120), "DUCK HUNT ANDROID", HORIZONTAL_ALIGNMENT_CENTER, 520, 48, Color.WHITE)
		draw_string(font, Vector2(screen.x / 2.0 - 260, screen.y / 2.0 - 60), "100 niveaux - 7 décors", HORIZONTAL_ALIGNMENT_CENTER, 520, 26, Color(0.9, 0.9, 0.9))
		if _has_save:
			draw_string(font, Vector2(screen.x / 2.0 - 260, screen.y / 2.0 - 20), "Sauvegarde : niveau " + str(round_num) + " - score " + str(score), HORIZONTAL_ALIGNMENT_CENTER, 520, 24, Color(1.0, 0.9, 0.4))
			draw_string(font, Vector2(screen.x / 2.0 - 260, screen.y / 2.0 + 20), "Meilleur score : " + str(_best_score), HORIZONTAL_ALIGNMENT_CENTER, 520, 24, Color(0.9, 0.9, 0.9))

	# --- Overlay de debug ---
	if _debug_lines.size() > 0:
		var y := 20.0
		for line in _debug_lines:
			var alpha: float = clampf(line["time"], 0.0, 1.0)
			draw_rect(Rect2(10, y - 4, 500, 26), Color(0, 0, 0, 0.5 * alpha))
			draw_string(font, Vector2(15, y + 18), line["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 0.3, alpha))
			y += 28.0
