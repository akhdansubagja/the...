extends CharacterBody2D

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

var _reached_entry_lane: bool = false
var _blocking_target: Node2D = null
var _attack_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var hp_bar_bg: ColorRect = $HpBarBg
@onready var hp_bar_fill: ColorRect = $HpBarBg/HpBarFill

func setup(
	p_base_pos: Vector2,
	p_max_hp: int,
	p_speed: float,
	p_damage: int,
	p_reward: int,
	p_lane_y: float
) -> void:
	target_position = p_base_pos
	max_hp = p_max_hp
	hp = p_max_hp
	speed = p_speed
	damage = p_damage
	coin_reward = p_reward
	lane_y = p_lane_y

func _ready() -> void:
	hp = max_hp
	_update_hp_bar()

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	# Jika sedang terhalang blok/blokade, berhenti dan serang hingga hancur
	if is_instance_valid(_blocking_target) and not _blocking_target.is_queued_for_deletion():
		if _blocking_target.has_method("is_blocking") and _blocking_target.is_blocking():
			if global_position.distance_to(_blocking_target.global_position) <= 70.0:
				_attack_blocking_obstacle(delta)
				return
		_blocking_target = null
	else:
		_blocking_target = null

	var nav_target := _get_current_nav_target()
	var direction := (nav_target - global_position).normalized()
	velocity = direction * speed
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
		return Vector2(target_position.x, clampf(lane_y, 240.0, 440.0))
	return target_position

func _attack_blocking_obstacle(delta: float) -> void:
	velocity = Vector2.ZERO
	_attack_timer -= delta
	if _attack_timer <= 0.0:
		_attack_timer = attack_interval
		if is_instance_valid(_blocking_target) and _blocking_target.has_method("take_damage"):
			_blocking_target.take_damage(damage)
			var dir := (_blocking_target.global_position - global_position).normalized()
			var tween := create_tween()
			tween.tween_property(sprite, "position", dir * 7.0, 0.07)
			tween.tween_property(sprite, "position", Vector2.ZERO, 0.09)

func take_damage(amount: int) -> void:
	if is_dead:
		return
	hp = max(0, hp - amount)
	_update_hp_bar()

	sprite.modulate = Color(1.5, 0.55, 0.55)
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)

	if hp <= 0:
		is_dead = true
		died.emit(global_position, coin_reward)
		queue_free()

func _update_hp_bar() -> void:
	if max_hp <= 0 or hp >= max_hp:
		hp_bar_bg.visible = false
		return
	hp_bar_bg.visible = true
	var ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
	hp_bar_fill.size.x = 40.0 * ratio
