class_name Trap
extends Area2D

signal destroyed(grid_cell: Vector2i)

const AudioManagerScript := preload("res://audio_manager.gd")
const MAX_LEVEL: int = 3

@export var nama_obstacle: String = "Duri Kayu"
@export var damage: int = 6
@export var fire_rate: float = 1.4
@export var max_hp: int = 60
@export var attack_range: float = 0.0

var hp: int = 60
var level: int = 1
var invested_coins: int = 0
var grid_cell: Vector2i = Vector2i(-1, -1)
var data: ObstacleData
var _cooldown_timer: float = 0.0
var _is_destroyed: bool = false
var _base_scale: Vector2 = Vector2.ONE
var _flash_tween: Tween = null
var _scale_tween: Tween = null
var _level_label: Label = null

@onready var sprite: Sprite2D = $Sprite2D

func setup(p_data: ObstacleData, p_cell: Vector2i) -> void:
	data = p_data
	grid_cell = p_cell
	nama_obstacle = p_data.display_name
	damage = p_data.damage
	fire_rate = maxf(0.2, p_data.fire_rate)
	max_hp = p_data.max_hp
	hp = max_hp
	attack_range = p_data.attack_range
	invested_coins = p_data.cost

func _ready() -> void:
	if data == null:
		data = ObstacleCatalog.get_by_id("duri_kayu")
	if data != null and invested_coins <= 0:
		invested_coins = data.cost
		attack_range = data.attack_range
	if data != null and ResourceLoader.exists(data.texture_path):
		var tex := load(data.texture_path) as Texture2D
		if tex != null:
			sprite.texture = tex
			var tex_size := tex.get_size()
			var max_side := maxf(tex_size.x, tex_size.y)
			if max_side > 0.0:
				sprite.scale = Vector2.ONE * (58.0 / max_side)
	_base_scale = sprite.scale
	hp = max_hp
	_create_level_label()
	_update_level_label()
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if _is_destroyed:
		return
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
	if _cooldown_timer <= 0.0:
		_damage_overlapping_mobs()

func _on_body_entered(body: Node2D) -> void:
	if _is_destroyed:
		return
	if _cooldown_timer <= 0.0 and body.is_in_group("monster"):
		_damage_overlapping_mobs()

func _damage_overlapping_mobs() -> void:
	if _is_destroyed:
		return
	var bodies := get_overlapping_bodies()
	var hit_any := false
	for body in bodies:
		if is_instance_valid(body) and body.is_in_group("monster") and body.has_method("take_damage"):
			if body is Mob and (body as Mob).is_dead:
				continue
			body.take_damage(damage)
			_apply_trap_effects(body)
			hit_any = true
	if hit_any:
		_cooldown_timer = 1.0 / maxf(0.2, fire_rate)
		_flash_trigger()
		AudioManagerScript.play_sfx("hit", 0.08)

func _apply_trap_effects(body: Node2D) -> void:
	if data == null or not is_instance_valid(body) or body.is_queued_for_deletion():
		return
	if body is Mob and (body as Mob).is_dead:
		return
	match data.id:
		"duri_kayu", "perangkap_batu":
			if body.has_method("apply_slow"):
				body.apply_slow(0.75, 1.1)
		"perangkap_berkarat", "perangkap_logam":
			if body.has_method("apply_bleed"):
				body.apply_bleed(maxi(2, roundi(float(damage) * 0.3)), 2.0)
		"jebakan_emas":
			if body.has_method("apply_slow"):
				body.apply_slow(0.65, 1.4)
			if body.has_method("apply_bleed"):
				body.apply_bleed(maxi(3, roundi(float(damage) * 0.35)), 2.2)

func _flash_trigger() -> void:
	if is_instance_valid(_flash_tween) and _flash_tween.is_valid():
		_flash_tween.kill()
	sprite.modulate = Color(1.25, 1.05, 0.9)
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.14)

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
	if is_instance_valid(_scale_tween) and _scale_tween.is_valid():
		_scale_tween.kill()
	sprite.scale = _base_scale * 1.18
	_scale_tween = create_tween()
	_scale_tween.tween_property(sprite, "scale", _base_scale, 0.16)

	if is_instance_valid(_flash_tween) and _flash_tween.is_valid():
		_flash_tween.kill()
	sprite.modulate = Color(1.35, 1.25, 0.75)
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.18)

func get_sell_value() -> int:
	return int(floor(float(invested_coins) * 0.5))

func can_repair() -> bool:
	return false

func get_repair_cost() -> int:
	return 0

func repair() -> void:
	if not can_repair():
		return
	hp = max_hp

func can_upgrade() -> bool:
	return not _is_destroyed and level < MAX_LEVEL

func get_upgrade_cost() -> int:
	if not can_upgrade() or data == null:
		return 0
	if level == 1:
		return maxi(10, roundi(float(data.cost) * 0.75))
	return maxi(15, roundi(float(data.cost) * 1.15))

func upgrade() -> bool:
	if not can_upgrade() or data == null:
		return false
	var up_cost := get_upgrade_cost()
	level += 1
	invested_coins += up_cost
	damage = maxi(1, roundi(float(data.damage) * (1.0 + 0.40 * (level - 1))))
	fire_rate = maxf(0.2, data.fire_rate * (1.0 + 0.15 * (level - 1)))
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
		"is_trap": true,
		"can_repair": can_repair(),
		"repair_cost": get_repair_cost(),
		"can_upgrade": can_upgrade(),
		"upgrade_cost": get_upgrade_cost(),
		"sell_value": get_sell_value(),
	}

func is_blocking() -> bool:
	return false

func take_damage(_amount: int) -> void:
	# Jebakan lantai tidak diserang monster
	pass
