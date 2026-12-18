class_name Player
extends CharacterBody2D

const AudioManagerScript := preload("res://audio_manager.gd")
const FRAME_SIZE: int = 256
const FRAME_COUNT: int = 4

static var _cached_frames: SpriteFrames = null

@export var speed: float = 280.0
@export var attack_damage: int = 12
@export var attack_cooldown: float = 0.32
@export var attack_range: float = 86.0

var can_control: bool = false
var is_building: bool = false
var facing_dir: Vector2 = Vector2.RIGHT

var _attack_timer: float = 0.0
var _slash_timer: float = 0.0
var _slash_angle: float = 0.0
var _holding_mouse_attack: bool = false
var _base_speed: float = 280.0
var _base_attack_damage: int = 12
var _base_attack_cooldown: float = 0.32
var _bases_captured: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	_capture_base_stats()
	_setup_animations()

static func _get_sprite_frames() -> SpriteFrames:
	if _cached_frames != null:
		return _cached_frames
	var sf := SpriteFrames.new()
	if sf.has_animation(&"default"):
		sf.remove_animation(&"default")
	_add_strip_anim(sf, &"idle", "res://art/player/player_idle.png", 6.0, true)
	_add_strip_anim(sf, &"walk", "res://art/player/player_walk.png", 10.0, true)
	_add_strip_anim(sf, &"attack", "res://art/player/player_attack.png", 16.0, false)
	_cached_frames = sf
	return _cached_frames

static func _add_strip_anim(sf: SpriteFrames, anim_name: StringName, path: String, fps: float, should_loop: bool) -> void:
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, should_loop)
	var tex := load(path) as Texture2D
	if tex == null:
		return
	var fw: int = maxi(1, int(tex.get_width() / FRAME_COUNT))
	var fh: int = maxi(1, tex.get_height())
	for i in range(FRAME_COUNT):
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(i * fw, 0, fw, fh)
		sf.add_frame(anim_name, atlas)

func _setup_animations() -> void:
	if not is_instance_valid(sprite):
		return
	sprite.sprite_frames = _get_sprite_frames()
	if not sprite.animation_finished.is_connected(_on_sprite_animation_finished):
		sprite.animation_finished.connect(_on_sprite_animation_finished)
	sprite.play(&"idle")

func _on_sprite_animation_finished() -> void:
	if not is_instance_valid(sprite):
		return
	if sprite.animation == &"attack":
		sprite.play(&"walk" if velocity.length_squared() > 25.0 else &"idle")

func _capture_base_stats() -> void:
	if _bases_captured:
		return
	_base_speed = speed
	_base_attack_damage = attack_damage
	_base_attack_cooldown = attack_cooldown
	_bases_captured = true

## Menerapkan modifier Relic ke stat dasar pemain secara non-destruktif.
func apply_relic_bonuses(speed_mult: float, damage_bonus: int, cooldown_mult: float) -> void:
	_capture_base_stats()
	speed = _base_speed * maxf(0.1, speed_mult)
	attack_damage = maxi(1, _base_attack_damage + damage_bonus)
	attack_cooldown = maxf(0.14, _base_attack_cooldown * cooldown_mult)

func _physics_process(delta: float) -> void:
	if _attack_timer > 0.0:
		_attack_timer -= delta
	if _slash_timer > 0.0:
		_slash_timer -= delta
		queue_redraw()

	if not can_control:
		_holding_mouse_attack = false
		velocity = Vector2.ZERO
		if is_instance_valid(sprite) and sprite.animation != &"attack" and sprite.animation != &"idle":
			sprite.play(&"idle")
		return

	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()

	if direction.length() > 0.05:
		facing_dir = direction.normalized()
	if direction.x != 0.0:
		sprite.flip_h = direction.x < 0.0

	if is_instance_valid(sprite) and not (sprite.animation == &"attack" and sprite.is_playing()):
		var target_anim: StringName = &"walk" if direction.length_squared() > 0.0025 else &"idle"
		if sprite.animation != target_anim:
			sprite.play(target_anim)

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
		if aim_dir.x != 0.0:
			sprite.flip_h = aim_dir.x < 0.0

func _try_attack(dir: Vector2) -> void:
	if _attack_timer > 0.0:
		return
	_attack_timer = attack_cooldown
	_slash_timer = 0.16
	_slash_angle = dir.angle()
	queue_redraw()
	AudioManagerScript.play_sfx("slash", 0.07)

	# Animasi pukulan & tebasan pedang pada sprite Ksatria
	if is_instance_valid(sprite):
		sprite.frame = 0
		sprite.play(&"attack")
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
