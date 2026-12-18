class_name BuildPreview
extends Node2D

const GRID_SIZE: float = 64.0
const GRID_ORIGIN: Vector2 = Vector2(256.0, 174.0)
const GRID_COLS: int = 12
const GRID_ROWS: int = 6

var active: bool = false
var selected_data: ObstacleData = null
var current_cell: Vector2i = Vector2i(-1, -1)
var current_valid: bool = false
var selected_cell: Vector2i = Vector2i(-1, -1)
var selected_range: float = 0.0

@onready var preview_sprite: Sprite2D = $PreviewSprite

func _ready() -> void:
	visible = false
	preview_sprite.visible = false

func activate(data: ObstacleData) -> void:
	selected_data = data
	active = true
	selected_cell = Vector2i(-1, -1)
	selected_range = 0.0
	visible = true
	preview_sprite.visible = true
	if data != null and ResourceLoader.exists(data.texture_path):
		var tex := load(data.texture_path) as Texture2D
		if tex != null:
			preview_sprite.texture = tex
			var tex_size := tex.get_size()
			var max_side := maxf(tex_size.x, tex_size.y)
			if max_side > 0.0:
				var target_dim := 64.0 if data.category == ObstacleData.Category.SENJATA else 60.0
				preview_sprite.scale = Vector2.ONE * (target_dim / max_side)
	update_cursor(get_global_mouse_position(), {})

func deactivate() -> void:
	active = false
	selected_data = null
	preview_sprite.visible = false
	visible = selected_cell != Vector2i(-1, -1)
	queue_redraw()

func set_selection(cell: Vector2i, p_range: float = 0.0) -> void:
	if is_cell_inside_arena(cell):
		selected_cell = cell
		selected_range = maxf(0.0, p_range)
	else:
		selected_cell = Vector2i(-1, -1)
		selected_range = 0.0
	if active:
		visible = true
	else:
		preview_sprite.visible = false
		visible = selected_cell != Vector2i(-1, -1)
	queue_redraw()

func clear_selection() -> void:
	selected_cell = Vector2i(-1, -1)
	selected_range = 0.0
	if not active:
		preview_sprite.visible = false
		visible = false
	queue_redraw()

func world_to_cell(world_pos: Vector2) -> Vector2i:
	return Vector2i(
		floori((world_pos.x - GRID_ORIGIN.x) / GRID_SIZE),
		floori((world_pos.y - GRID_ORIGIN.y) / GRID_SIZE)
	)

func cell_to_world(cell: Vector2i) -> Vector2:
	return GRID_ORIGIN + Vector2((float(cell.x) + 0.5) * GRID_SIZE, (float(cell.y) + 0.5) * GRID_SIZE)

func is_cell_inside_arena(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < GRID_COLS and cell.y >= 0 and cell.y < GRID_ROWS

func update_cursor(world_pos: Vector2, occupied_cells: Dictionary) -> void:
	if not active:
		return
	current_cell = world_to_cell(world_pos)
	var snapped := cell_to_world(current_cell)
	preview_sprite.global_position = snapped
	current_valid = is_cell_inside_arena(current_cell) and not occupied_cells.has(current_cell)
	preview_sprite.modulate = Color(0.65, 1.0, 0.7, 0.65) if current_valid else Color(1.0, 0.4, 0.4, 0.65)
	queue_redraw()

func _draw() -> void:
	if active:
		if not preview_sprite.visible:
			preview_sprite.visible = true

		# Gambar grid 64x64 di dalam area pertahanan garis putus-putus
		var total_w := float(GRID_COLS) * GRID_SIZE
		var total_h := float(GRID_ROWS) * GRID_SIZE
		var grid_line_col := Color(1.0, 1.0, 1.0, 0.18)

		for c in range(GRID_COLS + 1):
			var x := GRID_ORIGIN.x + float(c) * GRID_SIZE
			draw_line(Vector2(x, GRID_ORIGIN.y), Vector2(x, GRID_ORIGIN.y + total_h), grid_line_col, 1.0)
		for r in range(GRID_ROWS + 1):
			var y := GRID_ORIGIN.y + float(r) * GRID_SIZE
			draw_line(Vector2(GRID_ORIGIN.x, y), Vector2(GRID_ORIGIN.x + total_w, y), grid_line_col, 1.0)

		# Sorot sel kursor yang ter-snap
		var cell_top_left := GRID_ORIGIN + Vector2(float(current_cell.x) * GRID_SIZE, float(current_cell.y) * GRID_SIZE)
		var rect := Rect2(cell_top_left, Vector2(GRID_SIZE, GRID_SIZE))
		var fill_col := Color(0.2, 0.95, 0.35, 0.25) if current_valid else Color(0.95, 0.25, 0.25, 0.28)
		var border_col := Color(0.3, 1.0, 0.45, 0.85) if current_valid else Color(1.0, 0.35, 0.35, 0.85)
		draw_rect(rect, fill_col, true)
		draw_rect(rect, border_col, false, 2.5)

		# Tampilkan jangkauan serangan jika senjata/jebakan memiliki range
		if selected_data != null and selected_data.attack_range > 0.0:
			var center := cell_to_world(current_cell)
			var range_col := Color(0.45, 0.9, 1.0, 0.12) if current_valid else Color(1.0, 0.4, 0.4, 0.12)
			var range_border := Color(0.45, 0.92, 1.0, 0.55) if current_valid else Color(1.0, 0.4, 0.4, 0.55)
			draw_circle(center, selected_data.attack_range, range_col)
			draw_arc(center, selected_data.attack_range, 0.0, TAU, 48, range_border, 2.0)
	elif selected_cell != Vector2i(-1, -1):
		var cell_top_left := GRID_ORIGIN + Vector2(float(selected_cell.x) * GRID_SIZE, float(selected_cell.y) * GRID_SIZE)
		var rect := Rect2(cell_top_left, Vector2(GRID_SIZE, GRID_SIZE))
		var fill_col := Color(1.0, 0.84, 0.25, 0.16)
		var border_col := Color(1.0, 0.88, 0.28, 0.95)
		draw_rect(rect, fill_col, true)
		draw_rect(rect, border_col, false, 3.0)

		if selected_range > 0.0:
			var center := cell_to_world(selected_cell)
			var range_col := Color(0.45, 0.9, 1.0, 0.12)
			var range_border := Color(0.45, 0.92, 1.0, 0.55)
			draw_circle(center, selected_range, range_col)
			draw_arc(center, selected_range, 0.0, TAU, 48, range_border, 2.0)
