class_name Player
extends CharacterBody2D

const AudioManagerScript := preload("res://audio_manager.gd")
const FloatingTextScript := preload("res://floating_text.gd")

const MAX_LEVEL: int = 10
const GRID_COLS: int = 4
const GRID_ROWS: int = 4
const WALK_FPS: float = 9.0
const DIR_ANIM_NAMES: Array[StringName] = [&"walk_down", &"walk_up", &"walk_left", &"walk_right"]

const LEVEL_CONFIGS: Array[Dictionary] = [
	{"level": 1, "title": "Peasant", "speed": 280.0, "damage": 12, "pickup_radius": 72.0, "upgrade_cost": 60},
	{"level": 2, "title": "Penebang", "speed": 296.0, "damage": 17, "pickup_radius": 84.0, "upgrade_cost": 110},
	{"level": 3, "title": "Pengintai", "speed": 312.0, "damage": 23, "pickup_radius": 96.0, "upgrade_cost": 180},
	{"level": 4, "title": "Milisi", "speed": 326.0, "damage": 30, "pickup_radius": 108.0, "upgrade_cost": 280},
	{"level": 5, "title": "Prajurit", "speed": 340.0, "damage": 39, "pickup_radius": 120.0, "upgrade_cost": 420},
	{"level": 6, "title": "Kesatria", "speed": 354.0, "damage": 50, "pickup_radius": 135.0, "upgrade_cost": 600},
	{"level": 7, "title": "Paladin", "speed": 368.0, "damage": 64, "pickup_radius": 150.0, "upgrade_cost": 820},
	{"level": 8, "title": "Jawara", "speed": 382.0, "damage": 82, "pickup_radius": 165.0, "upgrade_cost": 1100},
	{"level": 9, "title": "Pengawal Raja", "speed": 396.0, "damage": 105, "pickup_radius": 185.0, "upgrade_cost": 1450},
	{"level": 10, "title": "Knight King", "speed": 415.0, "damage": 135, "pickup_radius": 210.0, "upgrade_cost": 0},
]

static var _level_frames_cache: Dictionary = {}
static var _preview_cache: Dictionary = {}

@export var speed: float = 280.0
@export var attack_damage: int = 12
@export var attack_cooldown: float = 0.32
@export var attack_range: float = 86.0
@export var pickup_radius: float = 72.0

var player_level: int = 1
var can_control: bool = false
var is_building: bool = false
var facing_dir: Vector2 = Vector2.DOWN

var _last_dir_name: StringName = &"walk_down"
var _attack_timer: float = 0.0
var _slash_timer: float = 0.0
var _slash_angle: float = 0.0
var _holding_mouse_attack: bool = false

var _level_speed: float = 280.0
var _level_damage: int = 12
var _base_attack_cooldown: float = 0.32
var _relic_speed_mult: float = 1.0
var _relic_damage_bonus: int = 0
var _relic_cooldown_mult: float = 1.0

var _fx_tween: Tween = null

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	_base_attack_cooldown = attack_cooldown
	set_player_level(player_level, false)

static func get_level_config(lv: int) -> Dictionary:
	var idx: int = clampi(lv, 1, MAX_LEVEL) - 1
	return LEVEL_CONFIGS[idx]

static func _find_player_sheet_texture(lv: int) -> Texture2D:
	var clamped: int = clampi(lv, 1, MAX_LEVEL)
	var candidates: Array[String] = [
		"res://art/player/player_lv%02d_sheet.png" % clamped,
		"res://art/player/player_lv%d_sheet.png" % clamped,
		"res://art/player_lv%02d_sheet.png" % clamped,
		"res://art/player_lv%d_sheet.png" % clamped,
	]
	for path in candidates:
		if ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			if tex != null:
				return tex
	return null

static func get_preview_frame(lv: int) -> Texture2D:
	var clamped: int = clampi(lv, 1, MAX_LEVEL)
	if _preview_cache.has(clamped):
		return _preview_cache[clamped] as Texture2D
	var tex := _find_player_sheet_texture(clamped)
	if tex == null:
		return null
	var cw: int = maxi(1, int(tex.get_width() / GRID_COLS))
	var ch: int = maxi(1, int(tex.get_height() / GRID_ROWS))
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = Rect2(0, 0, cw, ch)
	_preview_cache[clamped] = atlas
	return atlas

static func _build_level_sprite_frames(lv: int) -> SpriteFrames:
	var clamped: int = clampi(lv, 1, MAX_LEVEL)
	if _level_frames_cache.has(clamped):
		return _level_frames_cache[clamped] as SpriteFrames

	var sf := SpriteFrames.new()
	if sf.has_animation(&"default"):
		sf.remove_animation(&"default")

	var tex := _find_player_sheet_texture(clamped)
	if tex != null:
		var cell_w: int = maxi(1, int(tex.get_width() / GRID_COLS))
		var cell_h: int = maxi(1, int(tex.get_height() / GRID_ROWS))

		for row_idx in range(GRID_ROWS):
			var anim_name: StringName = DIR_ANIM_NAMES[row_idx]
			sf.add_animation(anim_name)
			sf.set_animation_speed(anim_name, WALK_FPS)
			sf.set_animation_loop(anim_name, true)

			var col_sequence: Array[int] = [0, 1, 2, 3]
			if clamped <= 2 and row_idx == 0:
				col_sequence = [0, 1, 2, 1]

			for col_idx in col_sequence:
				var atlas := AtlasTexture.new()
				atlas.atlas = tex
				atlas.region = Rect2(col_idx * cell_w, row_idx * cell_h, cell_w, cell_h)
				sf.add_frame(anim_name, atlas)

	_level_frames_cache[clamped] = sf
	return sf

## Memotong sprite sheet 4x4 untuk level Player tertentu dan menerapkannya ke AnimatedSprite2D.
func load_player_level_animations(level: int) -> void:
	var clamped: int = clampi(level, 1, MAX_LEVEL)
	if not is_instance_valid(sprite):
		return
	var was_playing: bool = sprite.is_playing()
	var prev_anim: StringName = _last_dir_name
	sprite.flip_h = false
	sprite.sprite_frames = _build_level_sprite_frames(clamped)
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(prev_anim):
		sprite.animation = prev_anim
	else:
		sprite.animation = &"walk_down"
	if was_playing and can_control:
		sprite.play(sprite.animation)
	else:
		sprite.stop()
		sprite.frame = 0

func set_player_level(lv: int, play_fx: bool = false) -> void:
	player_level = clampi(lv, 1, MAX_LEVEL)
	var cfg: Dictionary = get_level_config(player_level)
	_level_speed = float(cfg.get("speed", 280.0))
	_level_damage = int(cfg.get("damage", 12))
	pickup_radius = float(cfg.get("pickup_radius", 72.0))
	_reapply_stats()
	load_player_level_animations(player_level)

	if play_fx:
		_play_upgrade_fx()

func _play_upgrade_fx() -> void:
	if is_instance_valid(sprite):
		if is_instance_valid(_fx_tween) and _fx_tween.is_valid():
			_fx_tween.kill()
		sprite.modulate = Color(1.5, 1.4, 0.75)
		_fx_tween = create_tween()
		_fx_tween.tween_property(sprite, "modulate", Color.WHITE, 0.28)
	if is_inside_tree():
		var cfg := get_level_config(player_level)
		FloatingTextScript.spawn(
			get_tree(),
			global_position + Vector2(0.0, -40.0),
			"LV.%d %s!" % [player_level, str(cfg.get("title", "Knight"))],
			Color(0.55, 0.96, 1.0),
			17
		)

func _reapply_stats() -> void:
	speed = _level_speed * maxf(0.1, _relic_speed_mult)
	attack_damage = maxi(1, _level_damage + _relic_damage_bonus)
	attack_cooldown = maxf(0.14, _base_attack_cooldown * _relic_cooldown_mult)

## Menerapkan modifier Relic ke stat dasar pemain secara non-destruktif.
func apply_relic_bonuses(speed_mult: float, damage_bonus: int, cooldown_mult: float) -> void:
	_relic_speed_mult = speed_mult
	_relic_damage_bonus = damage_bonus
	_relic_cooldown_mult = cooldown_mult
	_reapply_stats()

func _physics_process(delta: float) -> void:
	if _attack_timer > 0.0:
		_attack_timer -= delta
	if _slash_timer > 0.0:
		_slash_timer -= delta
		queue_redraw()

	if not can_control:
		_holding_mouse_attack = false
		velocity = Vector2.ZERO
		_stop_on_idle_frame()
		return

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir.length_squared() > 0.0001:
		var move_dir := input_dir.normalized() if input_dir.length() > 1.0 else input_dir
		velocity = move_dir * speed
		facing_dir = move_dir.normalized()
		_update_directional_walk_animation(input_dir)
	else:
		velocity = Vector2.ZERO
		_stop_on_idle_frame()

	move_and_slide()

	# Batasi posisi pemain di dalam layar arena
	var screen_size := get_viewport_rect().size
	position.x = clampf(position.x, 40.0, screen_size.x - 40.0)
	position.y = clampf(position.y, 85.0, screen_size.y - 60.0)

	if is_building or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_holding_mouse_attack = false

	if can_control and not is_building and _attack_timer <= 0.0:
		if Input.is_key_pressed(KEY_SPACE):
			_try_attack(facing_dir)
		elif _holding_mouse_attack:
			_aim_toward(get_global_mouse_position())
			_try_attack(facing_dir)

func _dir_to_anim_name(dir: Vector2) -> StringName:
	if absf(dir.x) >= absf(dir.y):
		return &"walk_right" if dir.x > 0.0 else &"walk_left"
	return &"walk_down" if dir.y > 0.0 else &"walk_up"

func _update_directional_walk_animation(input_dir: Vector2) -> void:
	if not is_instance_valid(sprite) or sprite.sprite_frames == null:
		return
	sprite.flip_h = false
	var target_anim := _dir_to_anim_name(input_dir)
	_last_dir_name = target_anim
	if sprite.sprite_frames.has_animation(target_anim):
		if sprite.animation != target_anim or not sprite.is_playing():
			sprite.play(target_anim)

func _stop_on_idle_frame() -> void:
	if not is_instance_valid(sprite) or sprite.sprite_frames == null:
		return
	sprite.flip_h = false
	if sprite.sprite_frames.has_animation(_last_dir_name):
		if sprite.animation != _last_dir_name:
			sprite.animation = _last_dir_name
	sprite.stop()
	sprite.frame = 0

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_ev := event as InputEventMouseButton
		if mouse_ev.button_index == MOUSE_BUTTON_LEFT and not mouse_ev.pressed:
			_holding_mouse_attack = false

func _unhandled_input(event: InputEvent) -> void:
	if not can_control or is_building:
		_holding_mouse_attack = false
		return

	if event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_SPACE:
			_try_attack(facing_dir)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mouse_ev := event as InputEventMouseButton
		if mouse_ev.button_index == MOUSE_BUTTON_LEFT:
			if mouse_ev.pressed:
				var p := get_parent()
				if is_instance_valid(p) and p.has_method("consume_arena_click") and bool(p.call("consume_arena_click", get_global_mouse_position())):
					get_viewport().set_input_as_handled()
					return
				_holding_mouse_attack = true
				_aim_toward(get_global_mouse_position())
				_try_attack(facing_dir)
			else:
				_holding_mouse_attack = false

func _aim_toward(target_pos: Vector2) -> void:
	var aim_dir := (target_pos - global_position).normalized()
	if aim_dir.length() > 0.05:
		facing_dir = aim_dir
		_last_dir_name = _dir_to_anim_name(aim_dir)
		if is_instance_valid(sprite) and velocity.length_squared() <= 0.0025:
			_stop_on_idle_frame()

func _try_attack(dir: Vector2) -> void:
	if _attack_timer > 0.0:
		return
	_attack_timer = attack_cooldown
	_slash_timer = 0.16
	_slash_angle = dir.angle()
	queue_redraw()
	AudioManagerScript.play_sfx("slash", 0.07)

	# Animasi dorongan serangan singkat pada sprite
	if is_instance_valid(sprite):
		var punch_offset := dir * 8.0
		var tween := create_tween()
		tween.tween_property(sprite, "position", punch_offset, 0.06)
		tween.tween_property(sprite, "position", Vector2.ZERO, 0.09)

	# Serang monster di sekitar pemain (terutama arah serangan)
	var strike_center := global_position + dir * 24.0
	var mobs := get_tree().get_nodes_in_group("monster")
	for m in mobs:
		if is_instance_valid(m) and m is Node2D and m.has_method("take_damage"):
			var mob_node := m as Node2D
			if mob_node.global_position.distance_to(strike_center) <= attack_range or mob_node.global_position.distance_to(global_position) <= 62.0:
				m.take_damage(attack_damage)

func _draw() -> void:
	if _slash_timer <= 0.0:
		return
	var alpha := clampf(_slash_timer / 0.16, 0.0, 1.0)
	var arc_color := Color(1.0, 0.92, 0.55, 0.9 * alpha)
	draw_arc(Vector2.ZERO, 54.0, _slash_angle - 0.85, _slash_angle + 0.85, 16, arc_color, 6.0)
	draw_arc(Vector2.ZERO, 44.0, _slash_angle - 0.65, _slash_angle + 0.65, 12, Color(1.0, 1.0, 1.0, 0.85 * alpha), 3.0)
