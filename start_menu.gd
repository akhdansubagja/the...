class_name StartMenu
extends Control

signal start_pressed

@onready var start_button: TextureButton = $CenterBox/Panel/Margin/VBox/StartButton

func _ready() -> void:
	start_button.pressed.connect(_on_start_button_pressed)
	start_button.mouse_entered.connect(_on_start_hover.bind(true))
	start_button.mouse_exited.connect(_on_start_hover.bind(false))
	start_button.pivot_offset = start_button.custom_minimum_size * 0.5

func _on_start_button_pressed() -> void:
	start_pressed.emit()

func _on_start_hover(hovered: bool) -> void:
	var target_scale := Vector2(1.06, 1.06) if hovered else Vector2.ONE
	var target_mod := Color(1.1, 1.1, 1.1) if hovered else Color.WHITE
	var tween := create_tween().set_parallel(true)
	tween.tween_property(start_button, "scale", target_scale, 0.1)
	tween.tween_property(start_button, "modulate", target_mod, 0.1)
