extends Area2D

signal destroyed(grid_cell: Vector2i)

@export var nama_obstacle: String = "Duri Kayu"
@export var damage: int = 6
@export var fire_rate: float = 1.4
@export var max_hp: int = 60

var hp: int = 60
var grid_cell: Vector2i = Vector2i(-1, -1)
var data: ObstacleData
var _cooldown_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D

func setup(p_data: ObstacleData, p_cell: Vector2i) -> void:
	data = p_data
	grid_cell = p_cell
	nama_obstacle = p_data.display_name
	damage = p_data.damage
	fire_rate = maxf(0.2, p_data.fire_rate)
	max_hp = p_data.max_hp
	hp = max_hp

func _ready() -> void:
	if data != null and ResourceLoader.exists(data.texture_path):
		var tex := load(data.texture_path) as Texture2D
		if tex != null:
			sprite.texture = tex
			var tex_size := tex.get_size()
			var max_side := maxf(tex_size.x, tex_size.y)
			if max_side > 0.0:
				sprite.scale = Vector2.ONE * (58.0 / max_side)
	hp = max_hp
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
	if _cooldown_timer <= 0.0:
		_damage_overlapping_mobs()

func _on_body_entered(body: Node2D) -> void:
	if _cooldown_timer <= 0.0 and body.is_in_group("monster"):
		_damage_overlapping_mobs()

func _damage_overlapping_mobs() -> void:
	var bodies := get_overlapping_bodies()
	var hit_any := false
	for body in bodies:
		if is_instance_valid(body) and body.is_in_group("monster") and body.has_method("take_damage"):
			body.take_damage(damage)
			hit_any = true
	if hit_any:
		_cooldown_timer = 1.0 / maxf(0.2, fire_rate)
		_flash_trigger()

func _flash_trigger() -> void:
	sprite.modulate = Color(1.25, 1.05, 0.9)
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.14)

func is_blocking() -> bool:
	return false

func take_damage(_amount: int) -> void:
	# Jebakan lantai tidak diserang monster
	pass
