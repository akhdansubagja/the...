class_name Mob
extends CharacterBody2D

const AudioManagerScript := preload("res://audio_manager.gd")
const FloatingTextScript := preload("res://floating_text.gd")
const BASE_COLLISION_RADIUS: float = 22.0
const WEAPON_SCAN_RADIUS: float = 64.0
const FRAME_COUNT: int = 4

static var _sprite_frames_cache: Dictionary = {}

signal reached_base(damage: int)
signal died(death_pos: Vector2, reward: int)

@export var speed: float = 95.0
@export var max_hp: int = 20
@export var damage: int = 5
@export var coin_reward: int = 10
@export var attack_interval: float = 0.85

var hp: int = 20
var target_position: Vector2 = Vector2(210, 340)
var lane_y: float = 340.0
var is_dead: bool = false
var mob_data: MobData = null
var attacks_weapons: bool = false
var is_boss: bool = false
var is_elite: bool = false

var _reached_entry_lane: bool = false
var _blocking_target: Node2D = null
var _attack_timer: float = 0.0
var _slow_timer: float = 0.0
var _slow_factor: float = 1.0
var _bleed_timer: float = 0.0
var _bleed_tick_timer: float = 0.0
var _bleed_damage: int = 0
var _variant_tint: Color = Color.WHITE
var _base_tint: Color = Color.WHITE
var _base_sprite_scale: Vector2 = Vector2(0.32, 0.32)
var _base_anim_speed: float = 1.0
var _hp_bar_fill_width: float = 40.0
var _damage_tween: Tween = null

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hp_bar_bg: ColorRect = $HpBarBg
@onready var hp_bar_fill: ColorRect = $HpBarBg/HpBarFill
@onready var boss_label: Label = get_node_or_null("BossLabel") as Label

func setup(
	p_base_pos: Vector2,
	p_max_hp: int,
	p_speed: float,
	p_damage: int,
	p_reward: int,
	p_lane_y: float,
	p_mob_data: MobData = null,
	p_is_elite: bool = false
) -> void:
	target_position = p_base_pos
	lane_y = p_lane_y
	mob_data = p_mob_data
	is_elite = p_is_elite and (p_mob_data == null or not p_mob_data.is_boss)
	if p_mob_data != null:
		max_hp = maxi(1, p_max_hp)
		speed = p_speed
		damage = maxi(1, p_damage)
		coin_reward = maxi(1, p_reward)
		attacks_weapons = p_mob_data.attacks_weapons
		is_boss = p_mob_data.is_boss
		_variant_tint = p_mob_data.tint
	else:
		max_hp = p_max_hp
		speed = p_speed
		damage = p_damage
		coin_reward = p_reward
		attacks_weapons = false
		is_boss = false
		_variant_tint = Color.WHITE

	if is_elite:
		max_hp = maxi(1, max_hp * 3)
		damage = maxi(1, roundi(float(damage) * 1.4))
		coin_reward = maxi(1, coin_reward * 4)
		_variant_tint = _variant_tint * Color(1.32, 0.86, 0.52)

	hp = max_hp
	if is_node_ready():
		_apply_variant_visuals()
		_update_hp_bar()

func _ready() -> void:
	hp = max_hp
	_apply_variant_visuals()
	_update_hp_bar()

static func _get_variant_sprite_frames(mob_id: String, sprite_fallback: String = "normal") -> SpriteFrames:
	var cache_key := "%s|%s" % [mob_id, sprite_fallback]
	if _sprite_frames_cache.has(cache_key):
		return _sprite_frames_cache[cache_key] as SpriteFrames

	var chosen_key := sprite_fallback if sprite_fallback in ["normal", "sprinter", "tank", "sapper", "boss"] else "normal"
	var direct_walk := "res://art/monster/mob_%s_walk.png" % mob_id
	var direct_single := "res://art/monster/%s.png" % mob_id
	if ResourceLoader.exists(direct_walk):
		chosen_key = mob_id

	var sf := SpriteFrames.new()
	if sf.has_animation(&"default"):
		sf.remove_animation(&"default")

	var walk_path := "res://art/monster/mob_%s_walk.png" % chosen_key
	var attack_path := "res://art/monster/mob_%s_attack.png" % chosen_key
	if ResourceLoader.exists(walk_path):
		_add_strip_anim(sf, &"walk", walk_path, 8.5, true)
		if ResourceLoader.exists(attack_path):
			_add_strip_anim(sf, &"attack", attack_path, 12.0, false)
		else:
			_add_strip_anim(sf, &"attack", walk_path, 12.0, false)
	elif ResourceLoader.exists(direct_single):
		_add_single_frame_anim(sf, &"walk", direct_single)
		_add_single_frame_anim(sf, &"attack", direct_single)
	else:
		_add_single_frame_anim(sf, &"walk", "res://art/monster/monster.png")
		_add_single_frame_anim(sf, &"attack", "res://art/monster/monster.png")

	_sprite_frames_cache[cache_key] = sf
	return sf

static func _add_single_frame_anim(sf: SpriteFrames, anim_name: StringName, path: String) -> void:
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, 1.0)
	sf.set_animation_loop(anim_name, false)
	if ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		if tex != null:
			sf.add_frame(anim_name, tex)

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

func _apply_variant_visuals() -> void:
	var scale_mult: float = mob_data.visual_scale if mob_data != null else 1.0
	if is_elite:
		scale_mult *= 1.4
	var variant_id: String = mob_data.id if mob_data != null else "goblin"
	var sprite_id: String = mob_data.sprite_id if mob_data != null else "normal"
	if sprite_id == "sprinter":
		_base_anim_speed = 1.25
	elif sprite_id in ["tank", "boss"]:
		_base_anim_speed = 0.85
	else:
		_base_anim_speed = 1.0

	if is_instance_valid(sprite):
		sprite.scale = _base_sprite_scale * scale_mult
		sprite.sprite_frames = _get_variant_sprite_frames(variant_id, sprite_id)
		sprite.speed_scale = _base_anim_speed * _slow_factor
		sprite.play(&"walk")

	if is_instance_valid(collision_shape) and collision_shape.shape is CircleShape2D:
		var circle := (collision_shape.shape as CircleShape2D).duplicate() as CircleShape2D
		circle.radius = clampf(BASE_COLLISION_RADIUS * clampf(scale_mult, 0.82, 1.35), 18.0, 30.0)
		collision_shape.shape = circle

	var bar_bottom: float = -36.0 if is_equal_approx(scale_mult, 1.0) else (-37.5 * scale_mult - 4.0)
	if is_boss or is_elite:
		bar_bottom = minf(bar_bottom, -60.0)
		_hp_bar_fill_width = 62.0 if is_boss else 54.0
		var half_w: float = 32.0 if is_boss else 28.0
		hp_bar_bg.offset_left = -half_w
		hp_bar_bg.offset_right = half_w
		hp_bar_bg.offset_top = bar_bottom - 8.0
		hp_bar_bg.offset_bottom = bar_bottom
		hp_bar_fill.offset_left = 1.0
		hp_bar_fill.offset_top = 1.0
		hp_bar_fill.offset_right = _hp_bar_fill_width + 1.0
		hp_bar_fill.offset_bottom = 7.0
		_ensure_boss_label()
		boss_label.text = "BOSS" if is_boss else "ELITE"
		boss_label.add_theme_color_override(
			"font_color",
			Color(1.0, 0.85, 0.25) if is_boss else Color(1.0, 0.56, 0.22)
		)
		boss_label.position = Vector2(-34.0, hp_bar_bg.offset_top - 18.0)
		boss_label.size = Vector2(68.0, 18.0)
		boss_label.visible = true
	else:
		_hp_bar_fill_width = 40.0
		hp_bar_bg.offset_left = -21.0
		hp_bar_bg.offset_right = 21.0
		hp_bar_bg.offset_top = bar_bottom - 6.0
		hp_bar_bg.offset_bottom = bar_bottom
		hp_bar_fill.offset_left = 1.0
		hp_bar_fill.offset_top = 1.0
		hp_bar_fill.offset_right = 41.0
		hp_bar_fill.offset_bottom = 5.0
		if is_instance_valid(boss_label):
			boss_label.visible = false

	_refresh_sprite_tint()

func _ensure_boss_label() -> void:
	if is_instance_valid(boss_label):
		return
	boss_label = Label.new()
	boss_label.name = "BossLabel"
	boss_label.text = "BOSS"
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	boss_label.add_theme_font_size_override("font_size", 12)
	boss_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	boss_label.add_theme_color_override("font_outline_color", Color(0.15, 0.03, 0.03, 0.98))
	boss_label.add_theme_constant_override("outline_size", 4)
	boss_label.z_index = 4
	boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_label)

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	_update_status_effects(delta)
	if is_dead:
		return

	# Jika sedang terhalang blok/blokade atau menarget turret, berhenti dan serang hingga hancur
	var attack_reach: float = 78.0 if (is_boss or is_elite) else 70.0
	if is_instance_valid(_blocking_target) and _is_valid_attack_target(_blocking_target):
		if global_position.distance_to(_blocking_target.global_position) <= attack_reach:
			_attack_blocking_obstacle(delta)
			return
	_blocking_target = null

	var nav_target := _get_current_nav_target()
	var direction := (nav_target - global_position).normalized()
	var sep := _compute_separation()
	if sep != Vector2.ZERO:
		var blended := direction + sep * 0.65
		if blended.length_squared() > 0.0001:
			direction = blended.normalized()
	velocity = direction * speed * _slow_factor
	if is_instance_valid(sprite):
		sprite.speed_scale = _base_anim_speed * _slow_factor
		if sprite.animation != &"walk" and not (sprite.animation == &"attack" and sprite.is_playing()):
			sprite.play(&"walk")
	move_and_slide()

	if absf(direction.x) > 0.05:
		sprite.flip_h = direction.x > 0.0

	# Cek tumbukan dengan obstacle Blok/Blokade
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if is_instance_valid(collider) and collider is Node2D:
			if collider.has_method("is_blocking") and collider.is_blocking():
				_blocking_target = collider as Node2D
				_attack_timer = 0.15
				return

	# Monster tipe agresif / Boss dapat menyerang senjata/obstacle terdekat
	if attacks_weapons and _blocking_target == null:
		var nearby_obs := _find_nearby_weapon_obstacle()
		if nearby_obs != null:
			_blocking_target = nearby_obs
			_attack_timer = 0.15
			return

	if global_position.distance_to(target_position) < 76.0:
		is_dead = true
		reached_base.emit(damage)
		queue_free()

func _get_current_nav_target() -> Vector2:
	if not _reached_entry_lane:
		var entry_point := Vector2(960.0, lane_y)
		if global_position.distance_to(entry_point) <= 28.0 or global_position.x <= 955.0:
			_reached_entry_lane = true
		else:
			return entry_point

	if global_position.x > 330.0:
		return Vector2(target_position.x, lane_y)
	return target_position

func _compute_separation() -> Vector2:
	const SEPARATION_RADIUS := 38.0
	var sep := Vector2.ZERO
	for node in get_tree().get_nodes_in_group("monster"):
		if node == self or not is_instance_valid(node) or not (node is Mob):
			continue
		var other := node as Mob
		if other.is_dead or other.is_queued_for_deletion():
			continue
		var offset := global_position - other.global_position
		var dist := offset.length()
		if dist > 0.01 and dist < SEPARATION_RADIUS:
			sep += offset.normalized() * ((SEPARATION_RADIUS - dist) / SEPARATION_RADIUS)
	return sep

func _is_valid_attack_target(node: Variant) -> bool:
	if not is_instance_valid(node) or not (node is Node2D):
		return false
	var target := node as Node2D
	if target.is_queued_for_deletion():
		return false
	if target.has_method("is_blocking") and target.is_blocking():
		return true
	if attacks_weapons and target is Obstacle and not (target as Obstacle)._is_destroyed:
		return true
	return false

func _find_nearby_weapon_obstacle() -> Obstacle:
	var best: Obstacle = null
	var best_dist_sq: float = WEAPON_SCAN_RADIUS * WEAPON_SCAN_RADIUS
	for node in get_tree().get_nodes_in_group("obstacle"):
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		if not (node is Obstacle):
			continue
		var obs := node as Obstacle
		if obs._is_destroyed:
			continue
		var dist_sq: float = global_position.distance_squared_to(obs.global_position)
		if dist_sq <= best_dist_sq:
			best_dist_sq = dist_sq
			best = obs
	return best

func _attack_blocking_obstacle(delta: float) -> void:
	velocity = Vector2.ZERO
	if is_instance_valid(_blocking_target):
		var face_dx: float = _blocking_target.global_position.x - global_position.x
		if absf(face_dx) > 2.0:
			sprite.flip_h = face_dx > 0.0
	_attack_timer -= delta
	if _attack_timer <= 0.0:
		_attack_timer = attack_interval
		if is_instance_valid(_blocking_target) and _blocking_target.has_method("take_damage"):
			if is_instance_valid(sprite):
				sprite.speed_scale = _base_anim_speed * _slow_factor
				sprite.frame = 0
				sprite.play(&"attack")
			_blocking_target.take_damage(damage)
			var offset: Vector2 = _blocking_target.global_position - global_position
			var dir := offset.normalized() if offset.length_squared() > 0.0001 else Vector2.LEFT
			var tween := create_tween()
			tween.tween_property(sprite, "position", dir * 7.0, 0.07)
			tween.tween_property(sprite, "position", Vector2.ZERO, 0.09)

func apply_slow(factor: float, duration: float) -> void:
	if is_dead or duration <= 0.0:
		return
	var clamped_factor := clampf(factor, 0.25, 1.0)
	if _slow_timer > 0.0:
		_slow_factor = minf(_slow_factor, clamped_factor)
		_slow_timer = maxf(_slow_timer, duration)
	else:
		_slow_factor = clamped_factor
		_slow_timer = duration
	_refresh_sprite_tint()

func apply_bleed(tick_damage: int, duration: float) -> void:
	if is_dead or tick_damage <= 0 or duration <= 0.0:
		return
	if _bleed_timer > 0.0:
		_bleed_damage = maxi(_bleed_damage, tick_damage)
		_bleed_timer = maxf(_bleed_timer, duration)
	else:
		_bleed_damage = tick_damage
		_bleed_timer = duration
		_bleed_tick_timer = 0.5
	_refresh_sprite_tint()

func _update_status_effects(delta: float) -> void:
	var tint_dirty := false
	if _slow_timer > 0.0:
		_slow_timer -= delta
		if _slow_timer <= 0.0:
			_slow_timer = 0.0
			_slow_factor = 1.0
			tint_dirty = true

	if _bleed_timer > 0.0:
		_bleed_timer -= delta
		_bleed_tick_timer -= delta
		while _bleed_tick_timer <= 0.0 and _bleed_damage > 0:
			_bleed_tick_timer += 0.5
			take_damage(_bleed_damage, true)
			if is_dead:
				return
		if _bleed_timer <= 0.0:
			_bleed_timer = 0.0
			_bleed_tick_timer = 0.0
			_bleed_damage = 0
			tint_dirty = true

	if tint_dirty:
		_refresh_sprite_tint()

func _get_status_tint() -> Color:
	var slowed := _slow_timer > 0.0
	var bleeding := _bleed_timer > 0.0
	if slowed and bleeding:
		return _variant_tint * Color(0.85, 0.62, 1.15)
	if slowed:
		return _variant_tint * Color(0.6, 0.85, 1.3)
	if bleeding:
		return _variant_tint * Color(1.25, 0.65, 0.65)
	return _variant_tint

func _refresh_sprite_tint() -> void:
	_base_tint = _get_status_tint()
	if not is_instance_valid(sprite):
		return
	if is_instance_valid(_damage_tween) and _damage_tween.is_valid() and _damage_tween.is_running():
		return
	sprite.modulate = _base_tint

func _on_damage_flash_finished() -> void:
	_damage_tween = null
	_refresh_sprite_tint()

func take_damage(amount: int, is_bleed: bool = false) -> void:
	if is_dead or amount <= 0:
		return
	hp = max(0, hp - amount)
	_update_hp_bar()

	if is_inside_tree():
		var txt_color := Color.WHITE
		var txt_size := 16
		if is_bleed:
			txt_color = Color(1.0, 0.45, 0.45)
			txt_size = 14
		elif amount >= 20:
			txt_color = Color(1.0, 0.72, 0.2)
			txt_size = 18
		FloatingTextScript.spawn(get_tree(), global_position, "-%d" % amount, txt_color, txt_size)
		if not is_bleed:
			AudioManagerScript.play_sfx("hit", 0.08)

	if is_instance_valid(_damage_tween) and _damage_tween.is_valid():
		_damage_tween.kill()
	if is_instance_valid(sprite):
		sprite.modulate = Color(1.5, 0.55, 0.55)
	if hp <= 0:
		is_dead = true
		died.emit(global_position, coin_reward)
		queue_free()
		return

	_base_tint = _get_status_tint()
	if is_inside_tree() and is_instance_valid(sprite):
		_damage_tween = create_tween()
		_damage_tween.tween_property(sprite, "modulate", _base_tint, 0.1)
		_damage_tween.finished.connect(_on_damage_flash_finished)

func _update_hp_bar() -> void:
	if not is_instance_valid(hp_bar_bg) or not is_instance_valid(hp_bar_fill):
		return
	if not is_boss and not is_elite and (max_hp <= 0 or hp >= max_hp):
		hp_bar_bg.visible = false
		return
	hp_bar_bg.visible = true
	var ratio := clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	hp_bar_fill.size.x = _hp_bar_fill_width * ratio
