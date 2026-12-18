class_name Obstacle
extends StaticBody2D

signal destroyed(grid_cell: Vector2i)

const AudioManagerScript := preload("res://audio_manager.gd")
const ProjectileScene := preload("res://projectile.tscn")
const MAX_LEVEL: int = 3
const TESLA_CHAIN_RADIUS: float = 135.0
const TESLA_CHAIN_RATIOS: Array[float] = [1.0, 0.7, 0.5]

@export var nama_obstacle: String = "Blok Metal"
@export_enum("Bertahan", "Senjata") var jenis: String = "Bertahan"
@export var max_hp: int = 50
@export var damage: int = 0
@export var fire_rate: float = 0.0
@export var attack_range: float = 0.0

var hp: int = 50
var level: int = 1
var invested_coins: int = 0
var grid_cell: Vector2i = Vector2i(-1, -1)
var data: ObstacleData
var projectiles_container: Node2D = null

var _fire_cooldown: float = 0.0
var _zap_timer: float = 0.0
var _is_destroyed: bool = false
var _mobs_in_range: Array[Node2D] = []
var _base_scale: Vector2 = Vector2.ONE
var _recoil_tween: Tween = null
var _damage_tween: Tween = null
var _zap_lines: Array[Line2D] = []
var _level_label: Label = null
var _relic_damage_mult: float = 1.0
var _relic_fire_rate_mult: float = 1.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var range_area: Area2D = $RangeArea
@onready var range_shape: CollisionShape2D = $RangeArea/CollisionShape2D
@onready var zap_line: Line2D = $ZapLine
@onready var hp_bar_bg: ColorRect = $HpBarBg
@onready var hp_bar_fill: ColorRect = $HpBarBg/HpBarFill

func setup(p_data: ObstacleData, p_cell: Vector2i, p_projectiles_container: Node2D = null) -> void:
	data = p_data
	grid_cell = p_cell
	projectiles_container = p_projectiles_container
	nama_obstacle = p_data.display_name
	jenis = p_data.get_category_name()
	max_hp = p_data.max_hp
	damage = p_data.damage
	fire_rate = p_data.fire_rate
	attack_range = p_data.attack_range
	invested_coins = p_data.cost

func _ready() -> void:
	if data == null:
		data = ObstacleCatalog.get_by_id("blok_metal")
	if data != null and invested_coins <= 0:
		invested_coins = data.cost

	_recalculate_stats(false)
	hp = max_hp
	_setup_zap_lines()
	_create_level_label()
	_apply_visuals()
	_configure_physics_and_range()
	_update_hp_bar()
	_update_level_label()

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
	_base_scale = sprite.scale
	_hide_zap_lines()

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
		if attack_range <= 0.0 and data != null:
			attack_range = data.attack_range
		if attack_range > 0.0:
			var circle := CircleShape2D.new()
			circle.radius = attack_range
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
			_hide_zap_lines()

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
		_fire_cooldown = 1.0 / maxf(0.1, fire_rate)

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
			AudioManagerScript.play_sfx("shoot", 0.06)
		ObstacleData.Behavior.SPLASH_PROJECTILE:
			var style := _get_splash_style()
			var aim_pos := target.global_position
			if data.id == "mortar_logam":
				var est_time := clampf(global_position.distance_to(target.global_position) / maxf(120.0, data.projectile_speed), 0.35, 1.35)
				var target_vel := (target as CharacterBody2D).velocity if target is CharacterBody2D else Vector2.ZERO
				aim_pos = (target.global_position + target_vel * est_time * 0.85).clamp(Vector2(140.0, 140.0), Vector2(1140.0, 590.0))
			var dir_vec := aim_pos - global_position
			var dir := dir_vec.normalized() if dir_vec.length_squared() > 0.0001 else Vector2.RIGHT
			_spawn_projectile(dir, style, data.splash_radius, aim_pos)
			_play_recoil_anim()
			AudioManagerScript.play_sfx("cannon", 0.06)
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
	var target_parent: Node = projectiles_container if is_instance_valid(projectiles_container) else get_parent()
	if not is_instance_valid(target_parent):
		return
	var proj := ProjectileScene.instantiate() as Projectile
	if proj == null:
		return
	var spawn_offset := dir * 20.0
	if style_id == int(Projectile.Style.MORTAR):
		spawn_offset = Vector2(0.0, -14.0)
	proj.global_position = global_position + spawn_offset
	proj.setup(dir, damage, data.projectile_speed, style_id as Projectile.Style, splash, target_pos, attack_range + 24.0)
	target_parent.add_child(proj)

func _fire_tesla_zap(target: Node2D) -> void:
	_hide_zap_lines()
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		return
	if target is Mob and (target as Mob).is_dead:
		return

	var chain_targets: Array[Node2D] = [target]
	var second := _find_nearest_unhit_mob(target.global_position, chain_targets, TESLA_CHAIN_RADIUS)
	if second != null:
		chain_targets.append(second)
		var third := _find_nearest_unhit_mob(second.global_position, chain_targets, TESLA_CHAIN_RADIUS)
		if third != null:
			chain_targets.append(third)

	var prev_local := Vector2(0.0, -18.0)
	for i in range(chain_targets.size()):
		var mob_node := chain_targets[i]
		var dest_local := mob_node.global_position - global_position
		if i < _zap_lines.size():
			_draw_jagged_line(_zap_lines[i], prev_local, dest_local)
		prev_local = dest_local

	for i in range(chain_targets.size()):
		var mob_node := chain_targets[i]
		if not is_instance_valid(mob_node) or mob_node.is_queued_for_deletion():
			continue
		var hit_damage := damage if i == 0 else maxi(1, roundi(float(damage) * TESLA_CHAIN_RATIOS[i]))
		if mob_node.has_method("take_damage"):
			mob_node.take_damage(hit_damage)
		if is_instance_valid(mob_node) and not mob_node.is_queued_for_deletion():
			if not (mob_node is Mob and (mob_node as Mob).is_dead) and mob_node.has_method("apply_slow"):
				mob_node.apply_slow(0.75, 0.45)

	_zap_timer = 0.14
	AudioManagerScript.play_sfx("zap", 0.08)

func _find_nearest_unhit_mob(origin_pos: Vector2, exclude: Array[Node2D], max_dist: float) -> Node2D:
	var best: Node2D = null
	var best_dist_sq := max_dist * max_dist
	for node in get_tree().get_nodes_in_group("monster"):
		if not is_instance_valid(node) or not (node is Mob):
			continue
		var mob := node as Mob
		if mob.is_dead or mob.is_queued_for_deletion() or exclude.has(mob):
			continue
		var dist_sq := origin_pos.distance_squared_to(mob.global_position)
		if dist_sq <= best_dist_sq:
			best_dist_sq = dist_sq
			best = mob
	return best

func _draw_jagged_line(line: Line2D, from_local: Vector2, to_local: Vector2) -> void:
	var points := PackedVector2Array()
	points.append(from_local)
	var delta_vec := to_local - from_local
	var perp := delta_vec.normalized().orthogonal() if delta_vec.length_squared() > 0.001 else Vector2.UP
	var segments := 5
	for i in range(1, segments):
		var t := float(i) / float(segments)
		var pt := from_local.lerp(to_local, t)
		pt += perp * randf_range(-11.0, 11.0)
		points.append(pt)
	points.append(to_local)
	line.points = points
	line.visible = true

func _setup_zap_lines() -> void:
	_zap_lines.clear()
	_zap_lines.append(zap_line)
	for i in range(2):
		var extra_line := Line2D.new()
		extra_line.width = zap_line.width
		extra_line.default_color = zap_line.default_color
		extra_line.z_index = 5
		extra_line.visible = false
		add_child(extra_line)
		_zap_lines.append(extra_line)

func _hide_zap_lines() -> void:
	for line in _zap_lines:
		if is_instance_valid(line):
			line.visible = false

func _fire_eight_way_spikes() -> void:
	for i in range(8):
		var angle := float(i) * (PI / 4.0)
		var dir := Vector2.RIGHT.rotated(angle)
		_spawn_projectile(dir, 2, 0.0, global_position + dir * attack_range)
	sprite.rotation += PI / 8.0
	_play_recoil_anim()
	AudioManagerScript.play_sfx("shoot", 0.08)

func _damage_all_mobs_in_range() -> void:
	_prune_invalid_mobs()
	var hit_any := false
	for mob in _mobs_in_range.duplicate():
		if is_instance_valid(mob) and not (mob is Mob and (mob as Mob).is_dead) and mob.has_method("take_damage"):
			mob.take_damage(damage)
			hit_any = true
	if hit_any:
		AudioManagerScript.play_sfx("slash", 0.10)

func _play_recoil_anim() -> void:
	if is_instance_valid(_recoil_tween) and _recoil_tween.is_valid():
		_recoil_tween.kill()
	sprite.scale = _base_scale
	_recoil_tween = create_tween()
	_recoil_tween.tween_property(sprite, "scale", _base_scale * 1.12, 0.05)
	_recoil_tween.tween_property(sprite, "scale", _base_scale, 0.08)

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

func _create_level_label() -> void:
	_level_label = Label.new()
	_level_label.position = Vector2(-24.0, -29.0)
	_level_label.size = Vector2(48.0, 16.0)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.add_theme_font_size_override("font_size", 11)
	_level_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35))
	_level_label.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.1, 0.95))
	_level_label.add_theme_constant_override("outline_size", 3)
	_level_label.z_index = 4
	_level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level_label.visible = false
	add_child(_level_label)

func _update_level_label() -> void:
	if not is_instance_valid(_level_label):
		return
	if level > 1:
		_level_label.text = "Lv%d" % level
		_level_label.visible = true
	else:
		_level_label.visible = false

func _play_upgrade_anim() -> void:
	if is_instance_valid(_recoil_tween) and _recoil_tween.is_valid():
		_recoil_tween.kill()
	sprite.scale = _base_scale * 1.18
	_recoil_tween = create_tween()
	_recoil_tween.tween_property(sprite, "scale", _base_scale, 0.16)

	if is_instance_valid(_damage_tween) and _damage_tween.is_valid():
		_damage_tween.kill()
	sprite.modulate = Color(1.35, 1.25, 0.75)
	_damage_tween = create_tween()
	_damage_tween.tween_property(sprite, "modulate", Color.WHITE, 0.18)

func get_sell_value() -> int:
	return int(floor(float(invested_coins) * 0.5))

func can_repair() -> bool:
	return not _is_destroyed and hp < max_hp

func get_repair_cost() -> int:
	if not can_repair() or data == null:
		return 0
	return maxi(5, ceili(float(max_hp - hp) / float(maxi(1, max_hp)) * float(data.cost) * 0.45))

func repair() -> void:
	if not can_repair():
		return
	hp = max_hp
	_update_hp_bar()
	if is_instance_valid(_damage_tween) and _damage_tween.is_valid():
		_damage_tween.kill()
	sprite.modulate = Color(0.75, 1.35, 0.75)
	_damage_tween = create_tween()
	_damage_tween.tween_property(sprite, "modulate", Color.WHITE, 0.18)

func can_upgrade() -> bool:
	return not _is_destroyed and level < MAX_LEVEL

func get_upgrade_cost() -> int:
	if not can_upgrade() or data == null:
		return 0
	if level == 1:
		return maxi(10, roundi(float(data.cost) * 0.75))
	return maxi(15, roundi(float(data.cost) * 1.15))

## Menghitung ulang max_hp, damage, dan fire_rate dari level & modifier Relic.
func _recalculate_stats(heal_delta: bool = false) -> void:
	if data == null:
		return
	var old_max_hp := max_hp
	if data.is_blocking():
		max_hp = roundi(float(data.max_hp) * (1.0 + 0.45 * float(level - 1)))
	else:
		max_hp = roundi(float(data.max_hp) * (1.0 + 0.25 * float(level - 1)))
		if data.damage > 0:
			damage = maxi(1, roundi(float(data.damage) * (1.0 + 0.35 * float(level - 1)) * _relic_damage_mult))
		else:
			damage = 0
		fire_rate = data.fire_rate * (1.0 + 0.15 * float(level - 1)) * _relic_fire_rate_mult
	if heal_delta:
		hp = mini(max_hp, hp + maxi(0, max_hp - old_max_hp))
	else:
		hp = mini(max_hp, hp)
	if fire_rate > 0.0 and _fire_cooldown > 0.0:
		_fire_cooldown = minf(_fire_cooldown, 1.0 / maxf(0.1, fire_rate))
	if is_node_ready() and is_instance_valid(hp_bar_bg):
		_update_hp_bar()

## Menerapkan modifier damage dan fire_rate dari Relic secara aman tanpa menimpa upgrade.
func apply_relic_bonuses(dmg_mult: float, rate_mult: float) -> void:
	if data == null or _is_destroyed:
		return
	_relic_damage_mult = maxf(1.0, dmg_mult)
	_relic_fire_rate_mult = maxf(1.0, rate_mult)
	_recalculate_stats(false)

func upgrade() -> bool:
	if not can_upgrade() or data == null:
		return false
	var up_cost := get_upgrade_cost()
	level += 1
	invested_coins += up_cost
	_recalculate_stats(true)
	_update_level_label()
	_play_upgrade_anim()
	return true

func sell() -> int:
	if _is_destroyed:
		return 0
	var value := get_sell_value()
	_is_destroyed = true
	destroyed.emit(grid_cell)
	queue_free()
	return value

func get_info_summary() -> Dictionary:
	return {
		"name": nama_obstacle,
		"level": level,
		"max_level": MAX_LEVEL,
		"hp": hp,
		"max_hp": max_hp,
		"damage": damage,
		"fire_rate": fire_rate,
		"attack_range": attack_range,
		"is_blocking": is_blocking(),
		"is_trap": false,
		"can_repair": can_repair(),
		"repair_cost": get_repair_cost(),
		"can_upgrade": can_upgrade(),
		"upgrade_cost": get_upgrade_cost(),
		"sell_value": get_sell_value(),
	}

func is_blocking() -> bool:
	return data != null and data.is_blocking() and not _is_destroyed

func take_damage(amount: int) -> void:
	if _is_destroyed:
		return
	hp = max(0, hp - amount)
	_update_hp_bar()

	if is_instance_valid(_damage_tween) and _damage_tween.is_valid():
		_damage_tween.kill()
	sprite.modulate = Color(1.4, 0.65, 0.65)
	_damage_tween = create_tween()
	_damage_tween.tween_property(sprite, "modulate", Color.WHITE, 0.12)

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
