class_name RelicData
extends Resource

## Data definisi untuk sebuah Relic permanen sepanjang run.
@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var base_cost: int = 50
@export var cost_step: int = 25
@export var max_level: int = 3
@export var accent_color: Color = Color(0.95, 0.8, 0.35)

## Membuat instance RelicData dari entry Dictionary katalog.
static func from_dict(entry: Dictionary) -> RelicData:
	var data := RelicData.new()
	data.id = String(entry.get("id", ""))
	data.display_name = String(entry.get("display_name", entry.get("name", "")))
	data.description = String(entry.get("description", ""))
	data.base_cost = int(entry.get("base_cost", 50))
	data.cost_step = int(entry.get("cost_step", 25))
	data.max_level = int(entry.get("max_level", 3))
	var color_val: Variant = entry.get("accent_color", Color(0.95, 0.8, 0.35))
	if color_val is Color:
		data.accent_color = color_val as Color
	elif color_val is String:
		data.accent_color = Color.from_string(String(color_val), Color(0.95, 0.8, 0.35))
	return data

## Mengembalikan biaya koin untuk naik ke level berikutnya, atau 0 jika sudah maks.
func get_cost_for_level(current_level: int) -> int:
	if current_level >= max_level:
		return 0
	return base_cost + maxi(0, current_level) * cost_step
