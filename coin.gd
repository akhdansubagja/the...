extends Area2D

signal collected(amount: int)

@export var value: int = 10
@export var magnet_radius: float = 72.0
@export var magnet_speed: float = 240.0

var _picked: bool = false
var _time_alive: float = 0.0
var _base_sprite_y: float = 0.0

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

	# Magnet ringan saat pemain mendekat
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var player := players[0] as Node2D
		if is_instance_valid(player):
			var dist := global_position.distance_to(player.global_position)
			if dist <= magnet_radius:
				var dir := (player.global_position - global_position).normalized()
				global_position += dir * magnet_speed * delta
				if dist <= 24.0:
					_collect()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_collect()

func _collect() -> void:
	if _picked:
		return
	_picked = true
	set_deferred("monitoring", false)
	collected.emit(value)

	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "global_position:y", global_position.y - 20.0, 0.14)
	tween.tween_property(self, "modulate:a", 0.0, 0.14)
	tween.chain().tween_callback(queue_free)
