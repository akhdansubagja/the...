class_name FloatingText
extends Node2D

const FONT_BOLD: FontFile = preload("res://fonts/LiberationSans-Bold.ttf")

var _label: Label = null
var _text_str: String = ""
var _color: Color = Color.WHITE
var _font_size: int = 16
var _configured: bool = false
var _started: bool = false

func _ready() -> void:
	z_index = 9
	_ensure_label()
	_apply_label_props()
	if _configured and not _started:
		_start_animation()

## Mengatur teks, warna, dan ukuran font sebelum memulai animasi melayang.
func setup(text_str: String, color: Color = Color.WHITE, font_size: int = 16) -> void:
	_text_str = text_str
	_color = color
	_font_size = font_size
	_configured = true
	_ensure_label()
	_apply_label_props()
	if is_inside_tree() and not _started:
		_start_animation()

## Memunculkan teks melayang pada posisi dunia di layer floating_text_layer atau current_scene.
static func spawn(tree: SceneTree, world_pos: Vector2, text_str: String, color: Color = Color.WHITE, font_size: int = 16) -> void:
	if tree == null:
		return
	var target_parent: Node = tree.get_first_node_in_group("floating_text_layer")
	if not is_instance_valid(target_parent) or not target_parent.is_inside_tree():
		target_parent = tree.current_scene
	if not is_instance_valid(target_parent) or not target_parent.is_inside_tree():
		return

	var ft := new()
	ft.z_index = 9
	var spawn_pos: Vector2 = world_pos + Vector2(randf_range(-10.0, 10.0), -18.0)
	target_parent.add_child(ft)
	if target_parent is Node2D:
		ft.global_position = spawn_pos
	else:
		ft.position = spawn_pos
	ft.setup(text_str, color, font_size)

func _ensure_label() -> void:
	if is_instance_valid(_label):
		return
	_label = Label.new()
	_label.name = "Label"
	_label.position = Vector2(-80.0, -16.0)
	_label.size = Vector2(160.0, 32.0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if FONT_BOLD != null:
		_label.add_theme_font_override("font", FONT_BOLD)
	_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 0.98))
	_label.add_theme_constant_override("outline_size", 4)
	add_child(_label)

func _apply_label_props() -> void:
	if not is_instance_valid(_label):
		return
	_label.text = _text_str
	_label.add_theme_font_size_override("font_size", _font_size)
	_label.add_theme_color_override("font_color", _color)

func _start_animation() -> void:
	_started = true
	var start_y: float = position.y
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "position:y", start_y - 28.0, 0.62).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
