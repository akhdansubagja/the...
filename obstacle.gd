extends StaticBody2D

signal destroyed(grid_cell: Vector2i)

const ProjectileScene := preload("res://projectile.tscn")

@export var nama_obstacle: String = "Blok Metal"
@export_enum("Bertahan", "Senjata") var jenis: String = "Bertahan"
@export var max_hp: int = 50
@export var damage: int = 0
@export var fire_rate: float = 0.0
@export var attack_range: float = 0.0

var hp: int = 50
var grid_cell: Vector2i = Vector2i(-1, -1)
var data: ObstacleData

var _fire_cooldown: float = 0.0
var _zap_timer: float = 0.0
var _is_destroyed: bool = false
var _mobs_in_range: Array[Node2D] = []

@onready var sprite: Sprite2D = $Sprite2D
@onready var range_area: Area2D = $RangeArea
@onready var range_shape: CollisionShape2D = $RangeArea/CollisionShape2D
@onready var zap_line: Line2D = $ZapLine
@onready var hp_bar_bg: ColorRect = $HpBarBg
@onready var hp_bar_fill: ColorRect = $HpBarBg/HpBarFill

func setup(p_data: ObstacleData, p_cell: Vector2i) -> void:
	data = p_data
	grid_cell = p_cell
	nama_obstacle = p_data.display_name
	jenis = p_data.get_category_name()
	max_hp = p_data.max_hp
	damage = p_data.damage
	fire_rate = p_data.fire_rate
	attack_range = p_data.attack_range

func _ready() -> void:
	if data == null:
		data = ObstacleCatalog.get_by_id("blok_metal")

	hp = max_hp
	_apply_visuals()
	_configure_physics_and_range()
	_update_hp_bar()

func _apply_visuals() -> void:
	if data != null and ResourceLoader.exists(data.texture_path):
		var tex := load(data.texture_path) as Texture2D
		if tex != null:
			sprite.texture = tex
			var tex_size := tex.get_size()
			var max_side := maxf(tex_size.x, tex_size.y)
			if max_side > 0.0:
				var target_dim := 64.0 if data.category == ObstacleData.Category.SENJATA else 60.0
				sprite.scale = Vector2.ONE * (target_dim / max_side)
	zap_line.visible = false

func _configure_physics_and_range() -> void:
	if data != null and data.is_blocking():
		add_to_group("blocking_obstacle")
		collision_layer = 1
		collision_mask = 0
		range_area.monitoring = false
		range_area.monitorable = false
	else:
		# Senjata tidak menghalangi monster seperti Blok/Blokade, hanya menembak dari tile-nya
		collision_layer = 8
		collision_mask = 0
		if data != null and data.attack_range > 0.0:
			var circle := CircleShape2D.new()
			circle.radius = data.attack_range
			range_shape.shape = circle
			range_area.monitoring = true
			range_area.body_entered.connect(_on_range_body_entered)
			range_area.body_exited.connect(_on_range_body_exited)
		else:
			range_area.monitoring = false

func _physics_process(delta: float) -> void:
	if _is_destroyed or data == null:
		return

	if _zap_timer > 0.0:
		_zap_timer -= delta
		if _zap_timer <= 0.0:
			zap_line.visible = false

	if data.category != ObstacleData.Category.SENJATA:
		return

	if data.behavior == ObstacleData.Behavior.SPINNING_AXE:
		sprite.rotation += 5.2 * delta

	if _fire_cooldown > 0.0:
		_fire_cooldown -= delta

	_prune_invalid_mobs()
	var target := _get_nearest_mob()

	# Arahkan turret yang memiliki laras/lengan ke target
	if is_instance_valid(target) and _should_rotate_towards_target():
		var desired_angle := (target.global_position - global_position).angle() + PI * 0.5
		sprite.rotation = lerp_angle(sprite.rotation, desired_angle, clampf(12.0 * delta, 0.0, 1.0))

	if _fire_cooldown <= 0.0 and is_instance_valid(target):
		_perform_weapon_attack(target)
		_fire_cooldown = 1.0 / maxf(0.1, data.fire_rate)

func _should_rotate_towards_target() -> bool:
	if data == null:
		return false
	return data.id in ["menara_senjata", "meriam_batu", "mortar_logam", "katapel"]

func _perform_weapon_attack(target: Node2D) -> void:
	match data.behavior:
		ObstacleData.Behavior.FAST_PROJECTILE:
			var style := ProjectileDataStyle()
			var dir := (target.global_position - global_position).normalized()
			_spawn_projectile(dir, style, 0.0, target.global_position)
			_play_recoil_anim()
		ObstacleData.Behavior.SPLASH_PROJECTILE:
			var style := _get_splash_style()
			var dir := (target.global_position - global_position).normalized()
			_spawn_projectile(dir, style, data.splash_radius, target.global_position)
			_play_recoil_anim()
		ObstacleData.Behavior.TESLA_ZAP:
			_fire_tesla_zap(target)
		ObstacleData.Behavior.EIGHT_WAY_SPIKE:
			_fire_eight_way_spikes()
		ObstacleData.Behavior.SPINNING_AXE:
			_damage_all_mobs_in_range()

func ProjectileDataStyle() -> int:
	if data.id == "tabung_tombak":
		return 1 # SPEAR
	return 0 # BULLET

func _get_splash_style() -> int:
	match data.id:
		"katapel":
			return 3 # ROCK
		"mortar_logam":
			return 5 # MORTAR
		_:
			return 4 # CANNONBALL

func _spawn_projectile(dir: Vector2, style_id: int, splash: float, target_pos: Vector2) -> void:
	var parent_node := get_parent()
	if not is_instance_valid(parent_node):
		return
	var proj := ProjectileScene.instantiate()
	var spawn_offset := dir * 20.0
	if style_id == 5: # MORTAR
		spawn_offset = Vector2(0.0, -14.0)
	proj.global_position = global_position + spawn_offset
	proj.call("setup", dir, data.damage, data.projectile_speed, style_id, splash, target_pos)
	parent_node.add_child(proj)

func _fire_tesla_zap(target: Node2D) -> void:
	if not is_instance_valid(target):
		return
	if target.has_method("take_damage"):
		target.take_damage(data.damage)

	var origin := Vector2(0.0, -18.0)
	var dest := target.global_position - global_position
	var points := PackedVector2Array()
	points.append(origin)
	var segments := 5
	for i in range(1, segments):
		var t := float(i) / float(segments)
		var pt := origin.lerp(dest, t)
		var perp := (dest - origin).normalized().orthogonal()
		pt += perp * randf_range(-11.0, 11.0)
		points.append(pt)
	points.append(dest)
	zap_line.points = points
	zap_line.visible = true
	_zap_timer = 0.14

func _fire_eight_way_spikes() -> void:
	for i in range(8):
		var angle := float(i) * (PI / 4.0)
		var dir := Vector2.RIGHT.rotated(angle)
		_spawn_projectile(dir, 2, 0.0, global_position + dir * data.attack_range)
	sprite.rotation += PI / 8.0
	_play_recoil_anim()

func _damage_all_mobs_in_range() -> void:
	_prune_invalid_mobs()
	for mob in _mobs_in_range.duplicate():
		if is_instance_valid(mob) and mob.has_method("take_damage"):
			mob.take_damage(data.damage)

func _play_recoil_anim() -> void:
	var base_scale := sprite.scale
	var tween := create_tween()
	tween.tween_property(sprite, "scale", base_scale * 1.12, 0.05)
	tween.tween_property(sprite, "scale", base_scale, 0.08)

func _on_range_body_entered(body: Node2D) -> void:
	if body.is_in_group("monster") and not _mobs_in_range.has(body):
		_mobs_in_range.append(body)

func _on_range_body_exited(body: Node2D) -> void:
	_mobs_in_range.erase(body)

func _prune_invalid_mobs() -> void:
	var valid_mobs: Array[Node2D] = []
	for mob in _mobs_in_range:
		if is_instance_valid(mob) and not mob.is_queued_for_deletion():
			valid_mobs.append(mob)
	_mobs_in_range = valid_mobs

func _get_nearest_mob() -> Node2D:
	var best: Node2D = null
	var best_dist := INF
	for mob in _mobs_in_range:
		if is_instance_valid(mob) and not mob.is_queued_for_deletion():
			var d := global_position.distance_squared_to(mob.global_position)
			if d < best_dist:
				best_dist = d
				best = mob
	return best

func is_blocking() -> bool:
	return data != null and data.is_blocking() and not _is_destroyed

func take_damage(amount: int) -> void:
	if _is_destroyed:
		return
	hp = max(0, hp - amount)
	_update_hp_bar()

	sprite.modulate = Color(1.4, 0.65, 0.65)
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.12)

	if hp <= 0:
		_is_destroyed = true
		destroyed.emit(grid_cell)
		queue_free()

func _update_hp_bar() -> void:
	if max_hp <= 0 or hp >= max_hp:
		hp_bar_bg.visible = false
		return
	hp_bar_bg.visible = true
	var ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
	hp_bar_fill.size.x = 46.0 * ratio
