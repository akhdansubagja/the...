extends Control

const VIEW_W: float = 1280.0
const VIEW_H: float = 720.0
const GROUND_Y: float = 638.0

var _time: float = 0.0
var _clouds: Array[Dictionary] = []
var _stars: Array[Dictionary] = []
var _grass_tufts: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_init_stars()
	_init_clouds()
	_init_grass()
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	for cloud in _clouds:
		cloud["x"] = float(cloud["x"]) + float(cloud["speed"]) * delta
		if float(cloud["x"]) > VIEW_W + 180.0:
			cloud["x"] = -220.0
	queue_redraw()

func _init_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4021
	_stars.clear()
	for i in range(46):
		_stars.append({
			"pos": Vector2(rng.randf_range(16.0, VIEW_W - 16.0), rng.randf_range(16.0, 410.0)),
			"size": 3.0 if rng.randf() > 0.72 else 2.0,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(1.6, 3.6),
		})

func _init_clouds() -> void:
	_clouds = [
		{"x": 128.0, "y": 146.0, "scale": 1.18, "speed": 9.0},
		{"x": 1110.0, "y": 116.0, "scale": 1.04, "speed": 7.0},
		{"x": 255.0, "y": 64.0, "scale": 0.58, "speed": 5.5},
		{"x": 985.0, "y": 218.0, "scale": 0.62, "speed": 6.5},
	]

func _init_grass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	_grass_tufts.clear()
	var x: float = 0.0
	while x < VIEW_W:
		var h: float = rng.randf_range(8.0, 18.0)
		var w: float = rng.randf_range(6.0, 12.0)
		_grass_tufts.append({
			"x": x,
			"w": w,
			"h": h,
			"shade": rng.randi_range(0, 2),
			"has_flower": rng.randf() > 0.84,
			"flower_col": Color(1.0, 0.9, 0.35) if rng.randf() > 0.45 else Color(1.0, 0.58, 0.85),
		})
		x += w + rng.randf_range(2.0, 8.0)

func _draw() -> void:
	# 1. Langit ungu senja retro bertingkat (pixel bands seperti referensi)
	var sky_bands: Array[Dictionary] = [
		{"y": 0.0, "h": 150.0, "col": Color(0.18, 0.07, 0.38)},
		{"y": 150.0, "h": 140.0, "col": Color(0.22, 0.09, 0.45)},
		{"y": 290.0, "h": 140.0, "col": Color(0.27, 0.11, 0.52)},
		{"y": 430.0, "h": 130.0, "col": Color(0.32, 0.14, 0.58)},
		{"y": 560.0, "h": 90.0, "col": Color(0.38, 0.18, 0.62)},
	]
	for band in sky_bands:
		draw_rect(Rect2(0.0, float(band["y"]), VIEW_W, float(band["h"])), band["col"] as Color)

	# 2. Bintang piksel berkelip lembut
	for star in _stars:
		var pulse := 0.45 + 0.55 * sin(_time * float(star["speed"]) + float(star["phase"]))
		var s: float = float(star["size"])
		var p: Vector2 = star["pos"] as Vector2
		draw_rect(Rect2(p.x, p.y, s, s), Color(1.0, 0.92, 0.72, 0.75 * pulse))

	# 3. Awan piksel merah muda/lavender (mengikuti gaya referensi)
	for cloud in _clouds:
		_draw_pixel_cloud(Vector2(float(cloud["x"]), float(cloud["y"])), float(cloud["scale"]))

	# 4. Siluet bukit & benteng jauh di cakrawala
	var far_hills := PackedVector2Array([
		Vector2(0, GROUND_Y),
		Vector2(0, 520), Vector2(110, 495), Vector2(220, 525),
		Vector2(360, 510), Vector2(490, 540), Vector2(650, 515),
		Vector2(820, 535), Vector2(960, 495), Vector2(1120, 520),
		Vector2(1280, 490), Vector2(1280, GROUND_Y)
	])
	draw_colored_polygon(far_hills, Color(0.16, 0.08, 0.34, 0.92))

	var near_hills := PackedVector2Array([
		Vector2(0, GROUND_Y),
		Vector2(0, 565), Vector2(150, 550), Vector2(310, 575),
		Vector2(510, 560), Vector2(680, 582), Vector2(880, 558),
		Vector2(1080, 572), Vector2(1280, 550), Vector2(1280, GROUND_Y)
	])
	draw_colored_polygon(near_hills, Color(0.12, 0.22, 0.28, 0.96))

	# 5. Tanah & rumput piksel hijau di bagian bawah
	draw_rect(Rect2(0.0, GROUND_Y, VIEW_W, VIEW_H - GROUND_Y), Color(0.13, 0.35, 0.16))
	draw_rect(Rect2(0.0, GROUND_Y, VIEW_W, 24.0), Color(0.20, 0.56, 0.23))
	draw_rect(Rect2(0.0, GROUND_Y, VIEW_W, 8.0), Color(0.32, 0.74, 0.30))

	# Pita rumput piksel bergerigi + bunga kecil
	var tuft_colors: Array[Color] = [
		Color(0.36, 0.78, 0.32),
		Color(0.26, 0.64, 0.26),
		Color(0.46, 0.85, 0.38),
	]
	for tuft in _grass_tufts:
		var tx: float = float(tuft["x"])
		var tw: float = float(tuft["w"])
		var th: float = float(tuft["h"])
		var col: Color = tuft_colors[int(tuft["shade"])]
		draw_rect(Rect2(tx, GROUND_Y - th * 0.45, tw, th), col)
		if bool(tuft["has_flower"]):
			draw_rect(Rect2(tx + 2.0, GROUND_Y - th * 0.45 - 5.0, 4.0, 4.0), tuft["flower_col"] as Color)

	# Tekstur bata/rumput piksel di bagian tanah bawah
	for bx in range(0, int(VIEW_W), 32):
		var offset_y := 674.0 if (bx / 32) % 2 == 0 else 694.0
		draw_rect(Rect2(float(bx) + 6.0, offset_y, 14.0, 6.0), Color(0.10, 0.26, 0.12))

func _draw_pixel_cloud(origin: Vector2, s: float) -> void:
	var shadow_col := Color(0.68, 0.34, 0.82, 0.92)
	var mid_col := Color(0.92, 0.58, 0.98, 0.95)
	var hi_col := Color(1.0, 0.82, 1.0, 0.98)

	# Blok bayangan bawah
	var blocks_shadow: Array[Rect2] = [
		Rect2(-90, 6, 180, 20),
		Rect2(-115, 14, 230, 14),
		Rect2(-56, -12, 112, 22),
	]
	for r in blocks_shadow:
		draw_rect(Rect2(origin + r.position * s, r.size * s), shadow_col)

	# Blok badan awan pink-lavender
	var blocks_mid: Array[Rect2] = [
		Rect2(-82, 0, 164, 20),
		Rect2(-104, 10, 208, 12),
		Rect2(-50, -22, 74, 28),
		Rect2(12, -16, 54, 22),
	]
	for r in blocks_mid:
		draw_rect(Rect2(origin + r.position * s, r.size * s), mid_col)

	# Blok highlight terang atas
	var blocks_hi: Array[Rect2] = [
		Rect2(-42, -22, 56, 10),
		Rect2(18, -16, 38, 8),
		Rect2(-76, 0, 44, 8),
	]
	for r in blocks_hi:
		draw_rect(Rect2(origin + r.position * s, r.size * s), hi_col)
