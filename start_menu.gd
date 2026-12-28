class_name StartMenu
extends Control

signal start_pressed

const AudioManagerScript := preload("res://audio_manager.gd")

@onready var start_button: TextureButton = $UI/TitleVBox/StartButton
@onready var hero_anim: AnimatedSprite2D = $DioramaLayer/HeroAnim
@onready var goblin_anim: AnimatedSprite2D = $DioramaLayer/GoblinAnim
@onready var tank_anim: AnimatedSprite2D = $DioramaLayer/TankAnim
@onready var sprinter_anim: AnimatedSprite2D = $DioramaLayer/SprinterAnim

var _anim_time: float = 0.0
var _button_hovered: bool = false

func _ready() -> void:
	start_button.pressed.connect(_on_start_button_pressed)
	start_button.mouse_entered.connect(_on_start_hover.bind(true))
	start_button.mouse_exited.connect(_on_start_hover.bind(false))
	start_button.pivot_offset = start_button.custom_minimum_size * 0.5
	_setup_diorama_animations()
	visibility_changed.connect(_on_visibility_changed)

func _process(delta: float) -> void:
	if not visible:
		return
	_anim_time += delta
	if is_instance_valid(start_button) and not _button_hovered:
		var pulse := 1.0 + 0.025 * sin(_anim_time * 3.2)
		start_button.scale = Vector2(pulse, pulse)

func _on_visibility_changed() -> void:
	set_process(visible)

func _setup_diorama_animations() -> void:
	_setup_player_hero_anim()
	_setup_static_mob_sprite(goblin_anim, "res://art/monster/mob_normal_walk.png")
	_setup_static_mob_sprite(tank_anim, "res://art/monster/mob_tank_walk.png")
	_setup_static_mob_sprite(sprinter_anim, "res://art/monster/mob_sprinter_walk.png")

func _setup_player_hero_anim() -> void:
	if not is_instance_valid(hero_anim):
		return
	var tex := load("res://art/player/player_lv10_sheet.png") as Texture2D
	if tex == null:
		tex = load("res://art/player/player_lv01_sheet.png") as Texture2D
	if tex == null:
		return
	var sf := SpriteFrames.new()
	sf.add_animation(&"walk_right")
	sf.set_animation_speed(&"walk_right", 8.0)
	sf.set_animation_loop(&"walk_right", true)
	var cw: int = maxi(1, int(tex.get_width() / 4))
	var ch: int = maxi(1, int(tex.get_height() / 4))
	for col in range(4):
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(col * cw, 3 * ch, cw, ch)
		sf.add_frame(&"walk_right", atlas)
	hero_anim.sprite_frames = sf
	hero_anim.play(&"walk_right")

func _setup_static_mob_sprite(target: AnimatedSprite2D, path: String) -> void:
	if not is_instance_valid(target) or not ResourceLoader.exists(path):
		return
	var tex := load(path) as Texture2D
	if tex == null:
		return
	var sf := SpriteFrames.new()
	sf.add_animation(&"idle")
	sf.set_animation_speed(&"idle", 1.0)
	sf.set_animation_loop(&"idle", false)
	var fw: int = maxi(1, int(tex.get_width() / 4))
	var fh: int = maxi(1, tex.get_height())
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = Rect2(0, 0, fw, fh)
	sf.add_frame(&"idle", atlas)
	target.sprite_frames = sf
	target.animation = &"idle"
	target.stop()
	target.frame = 0

func _on_start_button_pressed() -> void:
	AudioManagerScript.play_sfx("ui_click", 0.04)
	start_pressed.emit()

func _on_start_hover(hovered: bool) -> void:
	_button_hovered = hovered
	var target_scale := Vector2(1.08, 1.08) if hovered else Vector2.ONE
	var target_mod := Color(1.12, 1.12, 1.12) if hovered else Color.WHITE
	var tween := create_tween().set_parallel(true)
	tween.tween_property(start_button, "scale", target_scale, 0.1)
	tween.tween_property(start_button, "modulate", target_mod, 0.1)
