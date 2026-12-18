class_name Projectile
extends Area2D

enum Style { BULLET, SPEAR, SPIKE, ROCK, CANNONBALL, MORTAR }

const AudioManagerScript := preload("res://audio_manager.gd")
const MortarMarkerClass := preload("res://mortar_marker.gd")

var style: Style = Style.BULLET
var damage: int = 10
var speed: float = 450.0
var direction: Vector2 = Vector2.RIGHT
var splash_radius: float = 0.0
var max_distance: float = 650.0

# Untuk proyektil mortar yang melengkung ke titik target
var is_mortar: bool = false
var start_pos: Vector2 = Vector2.ZERO
var target_pos: Vector2 = Vector2.ZERO
var _mortar_duration: float = 0.7
var _mortar_elapsed: float = 0.0
var _mortar_marker: MortarMarkerClass = null

var _traveled: float = 0.0
var _hit: bool = false

func setup(
	p_direction: Vector2,
	p_damage: int,
	p_speed: float,
	p_style: Style,
	p_splash_radius: float = 0.0,
	p_target_pos: Vector2 = Vector2.ZERO,
	p_max_distance: float = 650.0
) -> void:
	direction = p_direction.normalized()
	damage = p_damage
	speed = p_speed
	style = p_style
	splash_radius = p_splash_radius
	is_mortar = (style == Style.MORTAR)
	target_pos = p_target_pos
	max_distance = maxf(64.0, p_max_distance)
	rotation = direction.angle()

func _ready() -> void:
	start_pos = global_position
	if is_mortar:
		set_deferred("monitoring", false)
		var dist := maxf(32.0, start_pos.distance_to(target_pos))
		_mortar_duration = clampf(dist / maxf(120.0, speed), 0.35, 1.35)
		var parent_node := get_parent()
		if is_instance_valid(parent_node):
			var marker := MortarMarkerClass.new()
			parent_node.add_child(marker)
			marker.global_position = target_pos
			marker.setup(splash_radius, _mortar_duration)
			_mortar_marker = marker
	else:
		body_entered.connect(_on_body_entered)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if _hit:
		return

	if is_mortar:
		_mortar_elapsed += delta
		var t := clampf(_mortar_elapsed / _mortar_duration, 0.0, 1.0)
		var flat_pos := start_pos.lerp(target_pos, t)
		var arc_offset := -sin(t * PI) * 55.0
		global_position = flat_pos + Vector2(0.0, arc_offset)
		var arc_scale := 1.0 + sin(t * PI) * 0.55
		scale = Vector2(arc_scale, arc_scale)
		if t >= 1.0:
			global_position = target_pos
			scale = Vector2.ONE
			_detonate()
		return

	var step := direction * speed * delta
	global_position += step
	_traveled += step.length()
	if _traveled >= max_distance:
		if splash_radius > 0.0:
			_detonate()
		else:
			queue_free()

func _on_body_entered(body: Node2D) -> void:
	if _hit:
		return
	if body.is_in_group("monster") and body.has_method("take_damage"):
		if splash_radius > 0.0:
			_detonate()
		else:
			_hit = true
			body.take_damage(damage)
			queue_free()

func _detonate() -> void:
	if _hit:
		return
	_hit = true
	set_deferred("monitoring", false)
	AudioManagerScript.play_sfx("cannon", 0.12, -3.5)
	if is_instance_valid(_mortar_marker) and not _mortar_marker.is_queued_for_deletion():
		_mortar_marker.queue_free()
	_mortar_marker = null

	var parent_node := get_parent()
	if is_instance_valid(parent_node):
		var fx := ExplosionEffect.new()
		fx.global_position = global_position
		var fx_color := Color(0.75, 0.65, 0.5, 0.9) if style == Style.ROCK else Color(1.0, 0.5, 0.15, 0.95)
		fx.setup(splash_radius, fx_color)
		parent_node.add_child(fx)

	var mobs := get_tree().get_nodes_in_group("monster")
	for m in mobs:
		if is_instance_valid(m) and m is Node2D and m.has_method("take_damage"):
			if (m as Node2D).global_position.distance_to(global_position) <= splash_radius:
				m.take_damage(damage)

	queue_free()

func _exit_tree() -> void:
	if is_instance_valid(_mortar_marker) and not _mortar_marker.is_queued_for_deletion():
		_mortar_marker.queue_free()
	_mortar_marker = null

func _draw() -> void:
	match style:
		Style.BULLET:
			draw_line(Vector2(-8, 0), Vector2(6, 0), Color(1.0, 0.85, 0.2), 4.0)
			draw_circle(Vector2(6, 0), 3.0, Color(1.0, 0.95, 0.65))
		Style.SPEAR:
			draw_line(Vector2(-14, 0), Vector2(8, 0), Color(0.55, 0.35, 0.18), 3.0)
			var tip := PackedVector2Array([Vector2(15, 0), Vector2(5, -4.5), Vector2(5, 4.5)])
			draw_colored_polygon(tip, Color(0.85, 0.9, 0.96))
		Style.SPIKE:
			var spike := PackedVector2Array([Vector2(11, 0), Vector2(-6, -4), Vector2(-4, 0), Vector2(-6, 4)])
			draw_colored_polygon(spike, Color(0.78, 0.82, 0.88))
		Style.ROCK:
			var rock := PackedVector2Array([
				Vector2(8, -2), Vector2(3, -8), Vector2(-6, -6),
				Vector2(-9, 1), Vector2(-4, 8), Vector2(5, 6)
			])
			draw_colored_polygon(rock, Color(0.55, 0.52, 0.48))
		Style.CANNONBALL:
			draw_circle(Vector2.ZERO, 8.0, Color(0.18, 0.2, 0.24))
			draw_circle(Vector2(-2.5, -2.5), 2.5, Color(0.45, 0.48, 0.54))
		Style.MORTAR:
			draw_circle(Vector2.ZERO, 10.0, Color(0.15, 0.16, 0.2))
			draw_circle(Vector2(0, -10), 3.5, Color(1.0, 0.55, 0.1))
