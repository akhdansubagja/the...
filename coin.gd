class_name Coin
extends Area2D

const AudioManagerScript := preload("res://audio_manager.gd")
const FloatingTextScript := preload("res://floating_text.gd")

signal collected(amount: int)

@export var value: int = 10
@export var magnet_radius: float = 72.0
@export var magnet_speed: float = 240.0

var _picked: bool = false
var _force_magnet: bool = false
var _time_alive: float = 0.0
var _base_sprite_y: float = 0.0
var _base_magnet_radius: float = 72.0
var _magnet_mult: float = 1.0

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	_base_sprite_y = sprite.position.y
	body_entered.connect(_on_body_entered)

	# Animasi jatuh memantul singkat saat koin muncul
	sprite.position.y = _base_sprite_y - 16.0
	sprite.scale = Vector2(0.12, 0.12)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(sprite, "position:y", _base_sprite_y, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "scale", Vector2(0.2, 0.2), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _physics_process(delta: float) -> void:
	if _picked:
		return
	_time_alive += delta
	sprite.position.y = _base_sprite_y + sin(_time_alive * 5.0) * 2.5

	# Magnet ringan saat pemain mendekat, atau tarik paksa saat gelombang selesai
	var player: Node2D = null
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var candidate := players[0]
		if is_instance_valid(candidate) and candidate is Node2D:
			player = candidate as Node2D

	if player == null:
		if _force_magnet:
			_collect()
		return

	var dist := global_position.distance_to(player.global_position)
	if _force_magnet or dist <= magnet_radius:
		var pull_speed := 480.0 if _force_magnet else magnet_speed
		var dir := (player.global_position - global_position).normalized()
		global_position += dir * minf(pull_speed * delta, dist)
		if global_position.distance_to(player.global_position) <= 24.0:
			_collect()

## Menerapkan radius pungut Player & pengganda magnet Relic secara non-destruktif.
func apply_bonuses(player_pickup_radius: float, magnet_mult: float) -> void:
	_base_magnet_radius = maxf(72.0, player_pickup_radius)
	_magnet_mult = maxf(1.0, magnet_mult)
	magnet_radius = _base_magnet_radius * _magnet_mult

## Alias kompatibilitas untuk Relic bonus.
func apply_relic_bonuses(magnet_mult: float) -> void:
	_magnet_mult = maxf(1.0, magnet_mult)
	magnet_radius = _base_magnet_radius * _magnet_mult

func force_collect_to_player() -> void:
	if _picked:
		return
	_force_magnet = true

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_collect()

func _collect() -> void:
	if _picked:
		return
	_picked = true
	set_deferred("monitoring", false)
	collected.emit(value)
	AudioManagerScript.play_sfx("coin", 0.05)
	if is_inside_tree():
		FloatingTextScript.spawn(get_tree(), global_position, "+$%d" % value, Color(1.0, 0.9, 0.3), 16)

	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "global_position:y", global_position.y - 20.0, 0.14)
	tween.tween_property(self, "modulate:a", 0.0, 0.14)
	tween.chain().tween_callback(queue_free)
