class_name MortarMarker
extends Node2D

var radius: float = 105.0
var duration: float = 0.7
var _elapsed: float = 0.0

func setup(p_radius: float, p_duration: float) -> void:
	radius = maxf(12.0, p_radius)
	duration = maxf(0.1, p_duration)
	z_index = 0
	queue_redraw()

func _ready() -> void:
	z_index = 0
	queue_redraw()

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var t := clampf(_elapsed / duration, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(_elapsed * 18.0)
	var fill_alpha := lerpf(0.10, 0.24, pulse) * (0.65 + 0.35 * t)
	var ring_alpha := lerpf(0.55, 0.92, pulse)
	var fill_col := Color(1.0, 0.32, 0.14, fill_alpha)
	var ring_col := Color(1.0, 0.45, 0.18, ring_alpha)
	var inner_col := Color(1.0, 0.72, 0.3, ring_alpha * 0.75)

	draw_circle(Vector2.ZERO, radius, fill_col)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, ring_col, 2.5)
	var shrinking_r := lerpf(radius, 8.0, t)
	draw_arc(Vector2.ZERO, shrinking_r, 0.0, TAU, 28, inner_col, 1.8)
	draw_line(Vector2(-10.0, 0.0), Vector2(10.0, 0.0), ring_col, 1.8)
	draw_line(Vector2(0.0, -10.0), Vector2(0.0, 10.0), ring_col, 1.8)
