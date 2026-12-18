extends CharacterBody2D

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

@onready var sprite: Sprite2D = $Sprite2D

func _physics_process(delta: float) -> void:
	if _attack_timer > 0.0:
		_attack_timer -= delta
	if _slash_timer > 0.0:
		_slash_timer -= delta
		queue_redraw()

	if not can_control:
		velocity = Vector2.ZERO
		return

	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()

	if direction.length() > 0.05:
		facing_dir = direction.normalized()
	if direction.x != 0.0:
		sprite.flip_h = direction.x < 0.0

	# Batasi posisi pemain di dalam layar arena
	var screen_size := get_viewport_rect().size
	position.x = clampf(position.x, 40.0, screen_size.x - 40.0)
	position.y = clampf(position.y, 85.0, screen_size.y - 60.0)

func _unhandled_input(event: InputEvent) -> void:
	if not can_control:
		return

	if event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_SPACE:
			_try_attack(facing_dir)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and not is_building:
		var mouse_ev := event as InputEventMouseButton
		if mouse_ev.pressed and mouse_ev.button_index == MOUSE_BUTTON_LEFT:
			var aim_dir := (get_global_mouse_position() - global_position).normalized()
			if aim_dir.length() > 0.05:
				facing_dir = aim_dir
				if aim_dir.x != 0.0:
					sprite.flip_h = aim_dir.x < 0.0
			_try_attack(facing_dir)

func _try_attack(dir: Vector2) -> void:
	if _attack_timer > 0.0:
		return
	_attack_timer = attack_cooldown
	_slash_timer = 0.16
	_slash_angle = dir.angle()
	queue_redraw()

	# Animasi pukulan singkat pada sprite pemain
	var punch_offset := dir * 10.0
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
