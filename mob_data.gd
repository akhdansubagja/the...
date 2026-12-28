class_name MobData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var sprite_id: String = "normal"
@export var base_hp: int = 20
@export var base_speed: float = 95.0
@export var base_damage: int = 5
@export var base_coin: int = 10
@export var hp_mult: float = 1.0
@export var speed_mult: float = 1.0
@export var damage_mult: float = 1.0
@export var reward_mult: float = 1.0
@export var visual_scale: float = 1.0
@export var tint: Color = Color.WHITE
@export var min_base_level: int = 1
@export var weight: int = 20
@export var attacks_weapons: bool = false
@export var is_boss: bool = false

static func from_dict(entry: Dictionary) -> MobData:
	var data := MobData.new()
	data.id = String(entry.get("id", ""))
	data.display_name = String(entry.get("display_name", entry.get("name", "")))
	data.sprite_id = String(entry.get("sprite_id", data.id))
	data.base_hp = int(entry.get("base_hp", 20))
	data.base_speed = float(entry.get("base_speed", 95.0))
	data.base_damage = int(entry.get("base_damage", 5))
	data.base_coin = int(entry.get("base_coin", 10))
	data.hp_mult = float(entry.get("hp_mult", 1.0))
	data.speed_mult = float(entry.get("speed_mult", 1.0))
	data.damage_mult = float(entry.get("damage_mult", 1.0))
	data.reward_mult = float(entry.get("reward_mult", 1.0))
	data.visual_scale = float(entry.get("visual_scale", 1.0))
	var tint_val: Variant = entry.get("tint", Color.WHITE)
	if tint_val is Color:
		data.tint = tint_val as Color
	elif tint_val is String:
		data.tint = Color(tint_val as String)
	else:
		data.tint = Color.WHITE
	data.min_base_level = int(entry.get("min_base_level", 1))
	data.weight = int(entry.get("weight", 20))
	data.attacks_weapons = bool(entry.get("attacks_weapons", false))
	data.is_boss = bool(entry.get("is_boss", false))
	return data
