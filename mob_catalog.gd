class_name MobCatalog
extends RefCounted

const ENTRIES: Array[Dictionary] = [
	{
		"id": "normal",
		"display_name": "Goblin",
		"hp_mult": 1.0,
		"speed_mult": 1.0,
		"damage_mult": 1.0,
		"reward_mult": 1.0,
		"visual_scale": 1.0,
		"tint": Color.WHITE,
		"attacks_weapons": false,
		"is_boss": false,
	},
	{
		"id": "sprinter",
		"display_name": "Goblin Pelari",
		"hp_mult": 0.6,
		"speed_mult": 1.45,
		"damage_mult": 0.8,
		"reward_mult": 0.9,
		"visual_scale": 0.86,
		"tint": Color.WHITE,
		"attacks_weapons": false,
		"is_boss": false,
	},
	{
		"id": "tank",
		"display_name": "Orc Tank",
		"hp_mult": 2.4,
		"speed_mult": 0.68,
		"damage_mult": 1.8,
		"reward_mult": 1.8,
		"visual_scale": 1.22,
		"tint": Color.WHITE,
		"attacks_weapons": false,
		"is_boss": false,
	},
	{
		"id": "sapper",
		"display_name": "Goblin Sapper",
		"hp_mult": 1.25,
		"speed_mult": 1.05,
		"damage_mult": 1.25,
		"reward_mult": 1.4,
		"visual_scale": 0.95,
		"tint": Color.WHITE,
		"attacks_weapons": true,
		"is_boss": false,
	},
	{
		"id": "boss",
		"display_name": "Raja Orc",
		"hp_mult": 6.5,
		"speed_mult": 0.62,
		"damage_mult": 3.0,
		"reward_mult": 5.0,
		"visual_scale": 1.48,
		"tint": Color.WHITE,
		"attacks_weapons": true,
		"is_boss": true,
	},
]

static var _cache: Dictionary = {}

static func _ensure_cache() -> void:
	if not _cache.is_empty():
		return
	for entry in ENTRIES:
		var data := MobData.from_dict(entry)
		_cache[data.id] = data

static func get_by_id(mob_id: String) -> MobData:
	_ensure_cache()
	return _cache.get(mob_id, null) as MobData

static func build_wave_queue(wave_number: int) -> Array[String]:
	var safe_wave: int = maxi(1, wave_number)
	var total_count: int = 4 + safe_wave * 2
	var boss_count: int = 0
	if safe_wave % 5 == 0:
		boss_count = 1 + floori(float(safe_wave) / 10.0)

	var remaining: int = maxi(0, total_count - boss_count)
	var sprinter_count: int = 0
	var tank_count: int = 0
	var sapper_count: int = 0

	if safe_wave >= 2 and remaining > 0:
		sprinter_count = mini(remaining, maxi(1, roundi(float(remaining) * 0.28)))
	if safe_wave >= 3 and remaining - sprinter_count > 0:
		tank_count = mini(remaining - sprinter_count, maxi(1, roundi(float(remaining) * 0.18)))
	if safe_wave >= 4 and remaining - sprinter_count - tank_count > 0:
		sapper_count = mini(remaining - sprinter_count - tank_count, maxi(1, roundi(float(remaining) * 0.18)))

	var normal_count: int = maxi(0, remaining - sprinter_count - tank_count - sapper_count)

	var queue: Array[String] = []
	for i in range(normal_count):
		queue.append("normal")
	for i in range(sprinter_count):
		queue.append("sprinter")
	for i in range(tank_count):
		queue.append("tank")
	for i in range(sapper_count):
		queue.append("sapper")

	queue.shuffle()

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

static func get_wave_preview_text(wave_number: int) -> String:
	var queue: Array[String] = build_wave_queue(wave_number)
	var counts: Dictionary = {
		"boss": 0,
		"normal": 0,
		"sprinter": 0,
		"tank": 0,
		"sapper": 0,
	}
	for mob_id in queue:
		counts[mob_id] = int(counts.get(mob_id, 0)) + 1

	var parts: Array[String] = []
	var normal_count: int = int(counts["normal"])
	var sprinter_count: int = int(counts["sprinter"])
	var tank_count: int = int(counts["tank"])
	var sapper_count: int = int(counts["sapper"])
	var boss_count: int = int(counts["boss"])

	if normal_count > 0:
		parts.append("%d Monster" % normal_count)
	if sprinter_count > 0:
		parts.append("%d Sprinter" % sprinter_count)
	if tank_count > 0:
		parts.append("%d Tank" % tank_count)
	if sapper_count > 0:
		parts.append("%d Sapper" % sapper_count)

	var detail_text: String = ", ".join(parts)
	if boss_count > 0:
		var boss_prefix: String = "BOSS" if boss_count == 1 else "%d BOSS" % boss_count
		return "%s + %s" % [boss_prefix, detail_text] if not detail_text.is_empty() else boss_prefix
	return detail_text
