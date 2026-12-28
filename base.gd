class_name CityBase
extends StaticBody2D

signal player_nearby_changed(is_nearby: bool)

const AudioManagerScript := preload("res://audio_manager.gd")
const FloatingTextScript := preload("res://floating_text.gd")
const ProjectileScene := preload("res://projectile.tscn")

const MAX_LEVEL: int = 10
const BASE_TARGET_DIM: float = 166.0

const LEVEL_CONFIGS: Array[Dictionary] = [
	{
		"level": 1,
		"title": "Perkemahan Kayu",
		"max_hp": 50,
		"defense": 0,
		"wave_regen": 0,
		"auto_damage": 0,
		"auto_fire_rate": 0.0,
		"auto_range": 0.0,
		"upgrade_cost": 80,
	},
	{
		"level": 2,
		"title": "Pos Jaga Kayu",
		"max_hp": 90,
		"defense": 1,
		"wave_regen": 5,
		"auto_damage": 0,
		"auto_fire_rate": 0.0,
		"auto_range": 0.0,
		"upgrade_cost": 150,
	},
	{
		"level": 3,
		"title": "Benteng Batu Awal",
		"max_hp": 140,
		"defense": 2,
		"wave_regen": 8,
		"auto_damage": 0,
		"auto_fire_rate": 0.0,
		"auto_range": 0.0,
		"upgrade_cost": 250,
	},
	{
		"level": 4,
		"title": "Menara Pengawas",
		"max_hp": 200,
		"defense": 3,
		"wave_regen": 12,
		"auto_damage": 0,
		"auto_fire_rate": 0.0,
		"auto_range": 0.0,
		"upgrade_cost": 400,
	},
	{
		"level": 5,
		"title": "Kastil Penjaga",
		"max_hp": 280,
		"defense": 4,
		"wave_regen": 16,
		"auto_damage": 0,
		"auto_fire_rate": 0.0,
		"auto_range": 0.0,
		"upgrade_cost": 600,
	},
	{
		"level": 6,
		"title": "Benteng Balista",
		"max_hp": 380,
		"defense": 6,
		"wave_regen": 22,
		"auto_damage": 14,
		"auto_fire_rate": 1.1,
		"auto_range": 320.0,
		"upgrade_cost": 850,
	},
	{
		"level": 7,
		"title": "Kastil Artileri",
		"max_hp": 500,
		"defense": 8,
		"wave_regen": 28,
		"auto_damage": 20,
		"auto_fire_rate": 1.35,
		"auto_range": 345.0,
		"upgrade_cost": 1150,
	},
	{
		"level": 8,
		"title": "Kubu Pertahanan",
		"max_hp": 650,
		"defense": 10,
		"wave_regen": 36,
		"auto_damage": 28,
		"auto_fire_rate": 1.6,
		"auto_range": 370.0,
		"upgrade_cost": 1500,
	},
	{
		"level": 9,
		"title": "Benteng Kerajaan",
		"max_hp": 850,
		"defense": 13,
		"wave_regen": 45,
		"auto_damage": 38,
		"auto_fire_rate": 1.9,
		"auto_range": 395.0,
		"upgrade_cost": 2000,
	},
	{
		"level": 10,
		"title": "Citadel Legendaris",
		"max_hp": 1100,
		"defense": 16,
		"wave_regen": 60,
		"auto_damage": 52,
		"auto_fire_rate": 2.3,
		"auto_range": 425.0,
		"upgrade_cost": 0,
	},
]

var base_level: int = 1
var combat_enabled: bool = false
var projectiles_container: Node2D = null

var _player_nearby: bool = false
var _fire_cooldown: float = 0.0
var _alternating_tower: int = 0
var _base_scale: Vector2 = Vector2(0.32, 0.32)
var _mobs_in_range: Array[Node2D] = []
var _flash_tween: Tween = null
var _bounce_tween: Tween = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var interact_area: Area2D = $InteractArea
@onready var defense_range_area: Area2D = $DefenseRangeArea
@onready var defense_range_shape: CollisionShape2D = $DefenseRangeArea/CollisionShape2D
@onready var world_hp_bar: ProgressBar = $WorldHpBar
@onready var level_badge: Label = $LevelBadge
@onready var interact_prompt: Label = $InteractPrompt

func _ready() -> void:
	interact_area.body_entered.connect(_on_interact_body_entered)
	interact_area.body_exited.connect(_on_interact_body_exited)
	defense_range_area.body_entered.connect(_on_defense_body_entered)
	defense_range_area.body_exited.connect(_on_defense_body_exited)
	interact_prompt.visible = false
	set_base_level(base_level, false)

static func get_level_config(lv: int) -> Dictionary:
	var idx: int = clampi(lv, 1, MAX_LEVEL) - 1
	return LEVEL_CONFIGS[idx]

static func load_base_texture(lv: int) -> Texture2D:
	var clamped: int = clampi(lv, 1, MAX_LEVEL)
	var candidates: Array[String] = [
		"res://art/base/base_lv%02d.png" % clamped,
		"res://art/base/base_lv%d.png" % clamped,
		"res://art/tower/base_lv%02d.png" % clamped,
		"res://art/tower/base_lv%d.png" % clamped,
		"res://art/tower/menara_kota.png",
	]
	for path in candidates:
		if ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			if tex != null:
				return tex
	return null

func set_projectiles_container(container: Node2D) -> void:
	projectiles_container = container

func set_combat_enabled(enabled: bool) -> void:
	combat_enabled = enabled
	_refresh_interact_prompt()

func set_base_level(lv: int, play_fx: bool = false) -> void:
	base_level = clampi(lv, 1, MAX_LEVEL)
	var cfg: Dictionary = get_level_config(base_level)

	var tex := load_base_texture(base_level)
	if tex != null and is_instance_valid(sprite):
		sprite.texture = tex
		var tex_size := tex.get_size()
		var max_side := maxf(tex_size.x, tex_size.y)
		if max_side > 0.0:
			_base_scale = Vector2.ONE * (BASE_TARGET_DIM / max_side)
			sprite.scale = _base_scale

	if is_instance_valid(level_badge):
		level_badge.text = "Markas Lv.%d" % base_level

	var auto_range: float = float(cfg.get("auto_range", 0.0))
	var auto_dmg: int = int(cfg.get("auto_damage", 0))
	if is_instance_valid(defense_range_area) and is_instance_valid(defense_range_shape):
		if base_level >= 6 and auto_dmg > 0 and auto_range > 0.0:
			var circle := CircleShape2D.new()
			circle.radius = auto_range
			defense_range_shape.shape = circle
			defense_range_area.monitoring = true
		else:
			defense_range_area.monitoring = false
			_mobs_in_range.clear()

	if play_fx:
		play_upgrade_fx()

func sync_hp(current_hp: int, max_hp: int) -> void:
	if not is_instance_valid(world_hp_bar):
		return
	world_hp_bar.max_value = maxi(1, max_hp)
	world_hp_bar.value = clampi(current_hp, 0, maxi(1, max_hp))

func is_player_nearby() -> bool:
	return _player_nearby

func contains_world_point(world_pos: Vector2) -> bool:
	return global_position.distance_to(world_pos) <= 84.0

func play_hit_flash() -> void:
	if not is_instance_valid(sprite):
		return
	if is_instance_valid(_flash_tween) and _flash_tween.is_valid():
		_flash_tween.kill()
	sprite.modulate = Color(1.4, 0.5, 0.5)
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.18)

func play_upgrade_fx() -> void:
	if is_instance_valid(sprite):
		if is_instance_valid(_bounce_tween) and _bounce_tween.is_valid():
			_bounce_tween.kill()
		sprite.scale = _base_scale * 1.18
		_bounce_tween = create_tween()
		_bounce_tween.tween_property(sprite, "scale", _base_scale, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		if is_instance_valid(_flash_tween) and _flash_tween.is_valid():
			_flash_tween.kill()
		sprite.modulate = Color(1.5, 1.38, 0.8)
		_flash_tween = create_tween()
		_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)

	if is_inside_tree():
		FloatingTextScript.spawn(
			get_tree(),
			global_position + Vector2(0.0, -56.0),
			"BASE UPGRADED! LV. %d" % base_level,
			Color(1.0, 0.92, 0.35),
			18
		)

func _physics_process(delta: float) -> void:
	if not combat_enabled or base_level < 6:
		return

	var cfg: Dictionary = get_level_config(base_level)
	var auto_dmg: int = int(cfg.get("auto_damage", 0))
	var auto_rate: float = float(cfg.get("auto_fire_rate", 0.0))
	var auto_range: float = float(cfg.get("auto_range", 0.0))
	if auto_dmg <= 0 or auto_rate <= 0.0 or auto_range <= 0.0:
		return

	if _fire_cooldown > 0.0:
		_fire_cooldown -= delta
	if _fire_cooldown > 0.0:
		return

	var target := _find_nearest_mob(auto_range)
	if is_instance_valid(target):
		_fire_auto_defense(target, auto_dmg, auto_range)
		_fire_cooldown = 1.0 / maxf(0.2, auto_rate)

func _find_nearest_mob(max_range: float) -> Node2D:
	var best: Node2D = null
	var best_dist_sq: float = max_range * max_range

	var valid_mobs: Array[Node2D] = []
	for m in _mobs_in_range:
		if is_instance_valid(m) and not m.is_queued_for_deletion():
			if m is Mob and (m as Mob).is_dead:
				continue
			valid_mobs.append(m)
	_mobs_in_range = valid_mobs

	for m in _mobs_in_range:
		var d_sq := global_position.distance_squared_to(m.global_position)
		if d_sq <= best_dist_sq:
			best_dist_sq = d_sq
			best = m

	if best == null and is_inside_tree():
		for node in get_tree().get_nodes_in_group("monster"):
			if not is_instance_valid(node) or node.is_queued_for_deletion() or not (node is Node2D):
				continue
			if node is Mob and (node as Mob).is_dead:
				continue
			var mob_node := node as Node2D
			var d_sq := global_position.distance_squared_to(mob_node.global_position)
			if d_sq <= best_dist_sq:
				best_dist_sq = d_sq
				best = mob_node
	return best

func _fire_auto_defense(target: Node2D, dmg: int, max_range: float) -> void:
	var target_parent: Node = projectiles_container if is_instance_valid(projectiles_container) else get_parent()
	if not is_instance_valid(target_parent):
		return

	var proj := ProjectileScene.instantiate() as Projectile
	if proj == null:
		return

	_alternating_tower = 1 - _alternating_tower
	var muzzle_offset := Vector2(54.0, -44.0 if _alternating_tower == 0 else 44.0)
	var spawn_pos := global_position + muzzle_offset
	var dir_vec := target.global_position - spawn_pos
	var dir := dir_vec.normalized() if dir_vec.length_squared() > 0.001 else Vector2.RIGHT

	var style := Projectile.Style.CANNONBALL if base_level >= 9 else Projectile.Style.SPEAR
	var splash := 48.0 if base_level >= 9 else 0.0
	var proj_speed := 520.0 if base_level >= 9 else 640.0

	proj.global_position = spawn_pos
	proj.setup(dir, dmg, proj_speed, style, splash, target.global_position, max_range + 40.0)
	target_parent.add_child(proj)

	AudioManagerScript.play_sfx("cannon" if base_level >= 9 else "shoot", 0.08, -4.0)

func _on_interact_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_nearby = true
		_refresh_interact_prompt()
		player_nearby_changed.emit(true)

func _on_interact_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_nearby = false
		_refresh_interact_prompt()
		player_nearby_changed.emit(false)

func _on_defense_body_entered(body: Node2D) -> void:
	if body.is_in_group("monster") and not _mobs_in_range.has(body):
		_mobs_in_range.append(body)

func _on_defense_body_exited(body: Node2D) -> void:
	_mobs_in_range.erase(body)

func _refresh_interact_prompt() -> void:
	if is_instance_valid(interact_prompt):
		interact_prompt.visible = combat_enabled and _player_nearby
