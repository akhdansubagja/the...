class_name RelicCatalog
extends RefCounted

## Katalog seluruh Relic beserta helper agregasi bonus per level.
const ENTRIES: Array[Dictionary] = [
	{
		"id": "sepatu_angin",
		"display_name": "Sepatu Angin",
		"description": "+15% gerak Player per level",
		"base_cost": 45,
		"cost_step": 25,
		"max_level": 3,
		"accent_color": Color(0.36, 0.86, 0.92),
	},
	{
		"id": "batu_asah",
		"display_name": "Batu Asah",
		"description": "+5 DMG & -10% jeda serang Player",
		"base_cost": 50,
		"cost_step": 30,
		"max_level": 3,
		"accent_color": Color(0.96, 0.46, 0.30),
	},
	{
		"id": "magnet_emas",
		"display_name": "Magnet Emas",
		"description": "+50% magnet koin & +20% nilai koin",
		"base_cost": 40,
		"cost_step": 25,
		"max_level": 3,
		"accent_color": Color(0.98, 0.82, 0.24),
	},
	{
		"id": "penguat_turret",
		"display_name": "Penguat Turret",
		"description": "+12% DMG & +12% laju tembak turret",
		"base_cost": 65,
		"cost_step": 35,
		"max_level": 3,
		"accent_color": Color(0.68, 0.52, 0.98),
	},
	{
		"id": "zirah_menara",
		"display_name": "Zirah Menara",
		"description": "+25 Max HP & pulih +25 HP Balai Kota",
		"base_cost": 55,
		"cost_step": 30,
		"max_level": 3,
		"accent_color": Color(0.45, 0.72, 0.96),
	},
	{
		"id": "batu_perbaikan",
		"display_name": "Batu Perbaikan",
		"description": "+8 HP Balai Kota tiap akhir wave",
		"base_cost": 50,
		"cost_step": 30,
		"max_level": 3,
		"accent_color": Color(0.38, 0.86, 0.52),
	},
]

static var _cache: Dictionary = {}

static func _ensure_cache() -> void:
	if not _cache.is_empty():
		return
	for entry in ENTRIES:
		var data := RelicData.from_dict(entry)
		_cache[data.id] = data

static func _get_level(relic_levels: Dictionary, relic_id: String) -> int:
	var data := get_by_id(relic_id)
	var max_lv: int = data.max_level if data != null else 3
	return clampi(int(relic_levels.get(relic_id, 0)), 0, max_lv)

## Mengembalikan seluruh RelicData sesuai urutan katalog.
static func get_all() -> Array[RelicData]:
	_ensure_cache()
	var result: Array[RelicData] = []
	for entry in ENTRIES:
		var id_str: String = String(entry["id"])
		var item := _cache.get(id_str, null) as RelicData
		if item != null:
			result.append(item)
	return result

## Mengembalikan RelicData berdasarkan id, atau null jika tidak ditemukan.
static func get_by_id(relic_id: String) -> RelicData:
	_ensure_cache()
	return _cache.get(relic_id, null) as RelicData

## Menghitung seluruh modifier aktif dari dictionary level relic (id -> level).
static func compute_bonuses(relic_levels: Dictionary) -> Dictionary:
	var lv_sepatu := _get_level(relic_levels, "sepatu_angin")
	var lv_batu_asah := _get_level(relic_levels, "batu_asah")
	var lv_magnet := _get_level(relic_levels, "magnet_emas")
	var lv_turret := _get_level(relic_levels, "penguat_turret")
	var lv_zirah := _get_level(relic_levels, "zirah_menara")
	var lv_perbaikan := _get_level(relic_levels, "batu_perbaikan")

	return {
		"player_speed_mult": 1.0 + 0.15 * float(lv_sepatu),
		"player_damage_bonus": 5 * lv_batu_asah,
		"player_cooldown_mult": pow(0.9, float(lv_batu_asah)),
		"coin_magnet_mult": 1.0 + 0.50 * float(lv_magnet),
		"coin_value_mult": 1.0 + 0.20 * float(lv_magnet),
		"turret_damage_mult": 1.0 + 0.12 * float(lv_turret),
		"turret_fire_rate_mult": 1.0 + 0.12 * float(lv_turret),
		"base_max_hp_bonus": 25 * lv_zirah,
		"wave_regen_hp": 8 * lv_perbaikan,
	}
