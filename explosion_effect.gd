class_name ExplosionEffect
extends Node2D

var max_radius: float = 75.0
var duration: float = 0.26
var color: Color = Color(1.0, 0.55, 0.15, 0.9)
var _elapsed: float = 0.0

func setup(p_radius: float, p_color: Color = Color(1.0, 0.55, 0.15, 0.9)) -> void:
	max_radius = p_radius
	color = p_color
	z_index = 4

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var t := clampf(_elapsed / duration, 0.0, 1.0)
	var current_radius := lerpf(10.0, max_radius, 1.0 - pow(1.0 - t, 2.0))
	var alpha := 1.0 - t
	var fill_col := Color(color.r, color.g, color.b, 0.35 * alpha)
	var ring_col := Color(1.0, 0.85, 0.4, 0.9 * alpha)
	draw_circle(Vector2.ZERO, current_radius, fill_col)
	draw_arc(Vector2.ZERO, current_radius, 0.0, TAU, 32, ring_col, 3.0)
