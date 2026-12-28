class_name MobCatalog
extends RefCounted

const ENTRIES: Array[Dictionary] = [
	# --- Tier Base Lv 1-2 ---
	{
		"id": "slime",
		"display_name": "Slime",
		"sprite_id": "sprinter",
		"base_hp": 14,
		"base_speed": 118.0,
		"base_damage": 4,
		"base_coin": 8,
		"visual_scale": 0.80,
		"tint": Color(0.58, 1.25, 0.72),
		"min_base_level": 1,
		"weight": 26,
		"attacks_weapons": false,
		"is_boss": false,
	},
	{
		"id": "goblin",
		"display_name": "Goblin",
		"sprite_id": "normal",
		"base_hp": 22,
		"base_speed": 95.0,
		"base_damage": 5,
		"base_coin": 10,
		"visual_scale": 1.0,
		"tint": Color.WHITE,
		"min_base_level": 1,
		"weight": 34,
		"attacks_weapons": false,
		"is_boss": false,
	},
	{
		"id": "skeleton",
		"display_name": "Skeleton",
		"sprite_id": "sapper",
		"base_hp": 18,
		"base_speed": 108.0,
		"base_damage": 6,
		"base_coin": 12,
		"visual_scale": 0.94,
		"tint": Color(1.22, 1.22, 1.32),
		"min_base_level": 1,
		"weight": 24,
		"attacks_weapons": false,
		"is_boss": false,
	},
	# --- Tier Base Lv 3-4 ---
	{
		"id": "orc_brute",
		"display_name": "Orc Brute",
		"sprite_id": "tank",
		"base_hp": 54,
		"base_speed": 68.0,
		"base_damage": 9,
		"base_coin": 20,
		"visual_scale": 1.22,
		"tint": Color.WHITE,
		"min_base_level": 3,
		"weight": 22,
		"attacks_weapons": false,
		"is_boss": false,
	},
	{
		"id": "spider",
		"display_name": "Spider",
		"sprite_id": "sprinter",
		"base_hp": 17,
		"base_speed": 144.0,
		"base_damage": 5,
		"base_coin": 14,
		"visual_scale": 0.85,
		"tint": Color(0.75, 0.56, 1.08),
		"min_base_level": 3,
		"weight": 20,
		"attacks_weapons": false,
		"is_boss": false,
	},
	{
		"id": "zombie",
		"display_name": "Zombie",
		"sprite_id": "normal",
		"base_hp": 42,
		"base_speed": 74.0,
		"base_damage": 7,
		"base_coin": 16,
		"visual_scale": 1.08,
		"tint": Color(0.65, 0.96, 0.68),
		"min_base_level": 3,
		"weight": 22,
		"attacks_weapons": false,
		"is_boss": false,
	},
	# --- Tier Base Lv 5-7 ---
	{
		"id": "shadow_bat",
		"display_name": "Shadow Bat",
		"sprite_id": "sprinter",
		"base_hp": 26,
		"base_speed": 135.0,
		"base_damage": 8,
		"base_coin": 18,
		"visual_scale": 0.92,
		"tint": Color(0.58, 0.62, 0.98),
		"min_base_level": 5,
		"weight": 18,
		"attacks_weapons": true,
		"is_boss": false,
	},
	{
		"id": "dark_cultist",
		"display_name": "Dark Cultist",
		"sprite_id": "sapper",
		"base_hp": 32,
		"base_speed": 98.0,
		"base_damage": 11,
		"base_coin": 22,
		"visual_scale": 1.04,
		"tint": Color(1.05, 0.45, 0.78),
		"min_base_level": 5,
		"weight": 16,
		"attacks_weapons": true,
		"is_boss": false,
	},
	{
		"id": "stone_golem",
		"display_name": "Stone Golem",
		"sprite_id": "tank",
		"base_hp": 84,
		"base_speed": 58.0,
		"base_damage": 13,
		"base_coin": 30,
		"visual_scale": 1.34,
		"tint": Color(0.84, 0.88, 0.96),
		"min_base_level": 5,
		"weight": 14,
		"attacks_weapons": false,
		"is_boss": false,
	},
	# --- Tier Base Lv 8-10 ---
	{
		"id": "hellhound",
		"display_name": "Hellhound",
		"sprite_id": "sprinter",
		"base_hp": 46,
		"base_speed": 136.0,
		"base_damage": 14,
		"base_coin": 34,
		"visual_scale": 1.12,
		"tint": Color(1.38, 0.48, 0.36),
		"min_base_level": 8,
		"weight": 18,
		"attacks_weapons": true,
		"is_boss": false,
	},
	# --- Wave Boss ---
	{
		"id": "boss",
		"display_name": "Raja Orc",
		"sprite_id": "boss",
		"base_hp": 140,
		"base_speed": 62.0,
		"base_damage": 16,
		"base_coin": 50,
		"visual_scale": 1.48,
		"tint": Color.WHITE,
		"min_base_level": 99,
		"weight": 0,
		"attacks_weapons": true,
		"is_boss": true,
	},
]

const LEGACY_ALIASES: Dictionary = {
	"normal": "goblin",
	"sprinter": "slime",
	"tank": "orc_brute",
	"sapper": "dark_cultist",
}

static var _cache: Dictionary = {}

static func _ensure_cache() -> void:
	if not _cache.is_empty():
		return
	for entry in ENTRIES:
		var data := MobData.from_dict(entry)
		_cache[data.id] = data

static func get_by_id(mob_id: String) -> MobData:
	_ensure_cache()
	if _cache.has(mob_id):
		return _cache[mob_id] as MobData
	if LEGACY_ALIASES.has(mob_id):
		var alias_id: String = str(LEGACY_ALIASES[mob_id])
		return _cache.get(alias_id, null) as MobData
	return _cache.get("goblin", null) as MobData

static func get_unlocked_pool(base_level: int) -> Array[MobData]:
	_ensure_cache()
	var safe_lv: int = clampi(base_level, 1, 10)
	var pool: Array[MobData] = []
	for entry in ENTRIES:
		var id_str: String = String(entry["id"])
		var data := _cache.get(id_str, null) as MobData
		if data == null or data.is_boss:
			continue
		if data.min_base_level <= safe_lv and data.weight > 0:
			pool.append(data)
	return pool

static func pick_random_mob_id(base_level: int) -> String:
	var pool := get_unlocked_pool(base_level)
	if pool.is_empty():
		return "goblin"
	var total_weight: int = 0
	for data in pool:
		total_weight += data.weight
	var roll: int = randi_range(1, maxi(1, total_weight))
	var acc: int = 0
	for data in pool:
		acc += data.weight
		if roll <= acc:
			return data.id
	return pool[pool.size() - 1].id

static func get_base_level_multipliers(base_level: int) -> Dictionary:
	var safe_lv: int = clampi(base_level, 1, 10)
	var lv_minus_1: float = float(safe_lv - 1)
	var hp_mult: float = 1.0 + lv_minus_1 * 0.45 + pow(lv_minus_1, 1.35) * 0.15
	var damage_mult: float = 1.0 + lv_minus_1 * 0.30
	var speed_mult: float = minf(1.0 + lv_minus_1 * 0.05, 1.55)
	var coin_mult: float = 1.0 + lv_minus_1 * 0.35
	return {
		"hp_multiplier": hp_mult,
		"damage_multiplier": damage_mult,
		"speed_multiplier": speed_mult,
		"coin_multiplier": coin_mult,
	}

static func get_elite_chance(base_level: int) -> float:
	if base_level >= 8:
		return 0.28
	if base_level >= 6:
		return 0.10
	return 0.0

static func get_dynamic_spawn_interval(base_level: int) -> float:
	var safe_lv: int = clampi(base_level, 1, 10)
	return maxf(0.55, lerpf(2.2, 0.55, float(safe_lv - 1) / 9.0))

static func build_wave_queue(wave_number: int, base_level: int = 1) -> Array[String]:
	var safe_wave: int = maxi(1, wave_number)
	var total_count: int = 5 + safe_wave * 2 + floori(float(maxi(1, base_level) - 1) * 0.8)
	var boss_count: int = 0
	if safe_wave % 5 == 0:
		boss_count = 1 + floori(float(safe_wave) / 10.0)

	var remaining: int = maxi(0, total_count - boss_count)
	var queue: Array[String] = []
	for _i in range(remaining):
		queue.append(pick_random_mob_id(base_level))

	if boss_count > 0:
		var non_boss_size: int = queue.size()
		var final_third_start: int = floori(float(non_boss_size) * 0.67)
		var span: int = maxi(1, non_boss_size - final_third_start)
		for b in range(boss_count - 1, -1, -1):
			var ratio: float = float(b + 1) / float(boss_count + 1)
			var base_idx: int = final_third_start + roundi(float(span) * ratio)
			var insert_idx: int = clampi(base_idx + randi_range(-1, 1), final_third_start, queue.size())
			queue.insert(insert_idx, "boss")

	return queue

static func get_wave_preview_text(wave_number: int, base_level: int = 1) -> String:
	var safe_wave: int = maxi(1, wave_number)
	var total_count: int = 5 + safe_wave * 2 + floori(float(maxi(1, base_level) - 1) * 0.8)
	var pool := get_unlocked_pool(base_level)
	var names: Array[String] = []
	for d in pool:
		names.append(d.display_name)
	var boss_prefix: String = ""
	if safe_wave % 5 == 0:
		var boss_count: int = 1 + floori(float(safe_wave) / 10.0)
		boss_prefix = "BOSS + " if boss_count == 1 else "%d BOSS + " % boss_count
	var pool_summary: String = "%d tipe terbuka" % pool.size()
	if base_level >= 8:
		pool_summary += " + Peluang Elite"
	return "%s%d Monster Acak (%s)" % [boss_prefix, total_count, pool_summary]
