class_name ObstacleData
extends Resource

enum Category { BERTAHAN, SENJATA }
enum Behavior {
	SOLID_BLOCK,
	FLOOR_TRAP,
	FAST_PROJECTILE,
	SPLASH_PROJECTILE,
	TESLA_ZAP,
	EIGHT_WAY_SPIKE,
	SPINNING_AXE,
}

@export var id: String = ""
@export var display_name: String = ""
@export var category: Category = Category.BERTAHAN
@export var behavior: Behavior = Behavior.SOLID_BLOCK
@export var texture_path: String = ""
@export var cost: int = 20
@export var max_hp: int = 100
@export var damage: int = 0
@export var fire_rate: float = 0.0
@export var attack_range: float = 0.0
@export var splash_radius: float = 0.0
@export var projectile_speed: float = 420.0
@export var description: String = ""

static func from_dict(entry: Dictionary) -> ObstacleData:
	var data := ObstacleData.new()
	data.id = String(entry.get("id", ""))
	data.display_name = String(entry.get("name", ""))
	data.category = int(entry.get("category", Category.BERTAHAN)) as Category
	data.behavior = int(entry.get("behavior", Behavior.SOLID_BLOCK)) as Behavior
	data.texture_path = String(entry.get("texture", ""))
	data.cost = int(entry.get("cost", 20))
	data.max_hp = int(entry.get("hp", 100))
	data.damage = int(entry.get("damage", 0))
	data.fire_rate = float(entry.get("fire_rate", 0.0))
	data.attack_range = float(entry.get("range", 0.0))
	data.splash_radius = float(entry.get("splash_radius", 0.0))
	data.projectile_speed = float(entry.get("projectile_speed", 420.0))
	data.description = String(entry.get("description", ""))
	return data

func get_category_name() -> String:
	return "Bertahan" if category == Category.BERTAHAN else "Senjata"

func is_trap() -> bool:
	return behavior == Behavior.FLOOR_TRAP

func is_blocking() -> bool:
	return behavior == Behavior.SOLID_BLOCK
