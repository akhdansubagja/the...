extends Node2D

const TEX_MULAI: Texture2D = preload("res://art/ui/tombol_mulai.png")
const TEX_HENTIKAN: Texture2D = preload("res://art/ui/tombol_hentikan.png")
const FONT_BOLD: FontFile = preload("res://fonts/LiberationSans-Bold.ttf")

@export var mob_scene: PackedScene = preload("res://mob.tscn")
@export var coin_scene: PackedScene = preload("res://coin.tscn")
@export var obstacle_scene: PackedScene = preload("res://obstacle.tscn")
@export var trap_scene: PackedScene = preload("res://trap.tscn")

var base_hp: int = 50
var max_base_hp: int = 50
var coins: int = 136
var wave: int = 1
var kills: int = 0

var game_started: bool = false
var game_over: bool = false
var wave_active: bool = false
var wave_paused: bool = false
var auto_wave: bool = false

var mobs_to_spawn: int = 0
var active_mobs: int = 0

var selected_shop_category: ObstacleData.Category = ObstacleData.Category.BERTAHAN
var selected_build_item: ObstacleData = null
var build_mode: bool = false
var occupied_cells: Dictionary = {}

@onready var balai_kota: Sprite2D = $BalaiKota
@onready var goa_spawn: Sprite2D = $GoaSpawn
@onready var player: CharacterBody2D = $Player
@onready var build_preview: Node2D = $BuildPreview
@onready var obstacles_container: Node2D = $ObstaclesContainer
@onready var coins_container: Node2D = $CoinsContainer
@onready var mobs_container: Node2D = $MobsContainer
@onready var mob_timer: Timer = $MobTimer
@onready var wave_rest_timer: Timer = $WaveRestTimer

@onready var start_menu: Control = $HUD/StartMenu
@onready var gameplay_hud: Control = $HUD/GameplayHud
@onready var status_label: Label = $HUD/GameplayHud/StatusLabel
@onready var wave_label: Label = $HUD/GameplayHud/WaveLabel
@onready var build_hint_label: Label = $HUD/GameplayHud/BuildHintLabel
@onready var wave_toggle_button: TextureButton = $HUD/GameplayHud/WaveControlBox/WaveToggleButton
@onready var auto_wave_button: Button = $HUD/GameplayHud/WaveControlBox/AutoWaveButton
@onready var coin_label: Label = $HUD/GameplayHud/CoinHud/CoinLabel
@onready var base_hp_bar: ProgressBar = $HUD/GameplayHud/BaseHpControl/BaseHpBar
@onready var hp_label: Label = $HUD/GameplayHud/BaseHpControl/HpLabel

@onready var shop_panel: PanelContainer = $HUD/GameplayHud/ShopPanel
@onready var shop_coin_label: Label = $HUD/GameplayHud/ShopPanel/Margin/VBox/Header/ShopCoinLabel
@onready var tab_blok_button: TextureButton = $HUD/GameplayHud/ShopPanel/Margin/VBox/Tabs/TabBlok
@onready var tab_senjata_button: TextureButton = $HUD/GameplayHud/ShopPanel/Margin/VBox/Tabs/TabSenjata
@onready var item_grid: GridContainer = $HUD/GameplayHud/ShopPanel/Margin/VBox/ItemGrid

@onready var game_over_overlay: Control = $HUD/GameplayHud/GameOverOverlay
@onready var game_over_stats_label: Label = $HUD/GameplayHud/GameOverOverlay/CenterBox/Panel/Margin/VBox/StatsLabel

func _ready() -> void:
	randomize()
	player.can_control = false
	gameplay_hud.visible = false
	start_menu.visible = true
	shop_panel.visible = false
	game_over_overlay.visible = false
	build_hint_label.visible = false

	_update_hud()
	_update_auto_wave_button()
	_populate_shop()

func _process(_delta: float) -> void:
	if build_mode and not game_over:
		build_preview.call("update_cursor", get_global_mouse_position(), occupied_cells)

func _unhandled_input(event: InputEvent) -> void:
	if not game_started or game_over:
		return

	if event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_ESCAPE:
			if build_mode:
				_cancel_build_mode()
				get_viewport().set_input_as_handled()
				return
			elif shop_panel.visible:
				shop_panel.visible = false
				player.is_building = false
				get_viewport().set_input_as_handled()
				return

	if build_mode and event is InputEventMouseButton:
		var mouse_ev := event as InputEventMouseButton
		if mouse_ev.pressed:
			if mouse_ev.button_index == MOUSE_BUTTON_LEFT:
				_try_place_obstacle(get_global_mouse_position())
				get_viewport().set_input_as_handled()
			elif mouse_ev.button_index == MOUSE_BUTTON_RIGHT:
				_cancel_build_mode()
				get_viewport().set_input_as_handled()

# --- Start Menu & Wave Flow ---

func _on_start_menu_start_pressed() -> void:
	if game_started:
		return
	game_started = true
	start_menu.visible = false
	gameplay_hud.visible = true
	player.can_control = true
	_start_wave(wave)

func _start_wave(wave_number: int) -> void:
	if game_over:
		return
	wave = wave_number
	wave_active = true
	wave_paused = false
	mobs_to_spawn = 4 + wave * 2
	mob_timer.wait_time = maxf(0.85, 2.2 - float(wave - 1) * 0.12)
	mob_timer.start()

	wave_toggle_button.texture_normal = TEX_HENTIKAN
	status_label.text = "Pertahankan pangkalan Anda!"
	_update_hud()

func _on_wave_toggle_button_pressed() -> void:
	if not game_started or game_over:
		return

	if wave_active:
		if wave_paused:
			wave_paused = false
			wave_toggle_button.texture_normal = TEX_HENTIKAN
			status_label.text = "Pertahankan pangkalan Anda!"
			if mobs_to_spawn > 0:
				mob_timer.start()
		else:
			wave_paused = true
			mob_timer.stop()
			wave_toggle_button.texture_normal = TEX_MULAI
			status_label.text = "Gelombang dijeda — Tekan Mulai untuk melanjutkan"
	else:
		wave_rest_timer.stop()
		_start_wave(wave)

func _on_auto_wave_button_pressed() -> void:
	if not game_started or game_over:
		return
	auto_wave = not auto_wave
	_update_auto_wave_button()
	if auto_wave and not wave_active and wave_rest_timer.is_stopped():
		wave_rest_timer.start()

func _update_auto_wave_button() -> void:
	auto_wave_button.text = "Otomatis: HIDUP" if auto_wave else "Otomatis: MATI"
	auto_wave_button.modulate = Color(0.65, 1.0, 0.7) if auto_wave else Color.WHITE

func _on_wave_rest_timer_timeout() -> void:
	if game_started and not game_over and not wave_active:
		_start_wave(wave)

# --- Monster Spawning & Combat Events ---

func _on_mob_timer_timeout() -> void:
	if not game_started or game_over or not wave_active or wave_paused:
		return
	if mobs_to_spawn <= 0:
		mob_timer.stop()
		return

	mobs_to_spawn -= 1
	active_mobs += 1

	var mob := mob_scene.instantiate()
	var spawn_pos: Vector2 = goa_spawn.global_position + Vector2(-18.0, randf_range(-28.0, 28.0))
	mob.global_position = spawn_pos

	var lane_y := randf_range(206.0, 526.0)
	var mob_hp := 20 + (wave - 1) * 12
	var mob_speed := minf(155.0, 92.0 + float(wave - 1) * 5.0)
	var mob_damage := 5 + int((wave - 1) / 2)
	var mob_reward := 10 + (wave - 1) * 2

	mob.call("setup", balai_kota.global_position, mob_hp, mob_speed, mob_damage, mob_reward, lane_y)
	mob.reached_base.connect(_on_mob_reached_base)
	mob.died.connect(_on_mob_died)
	mobs_container.add_child(mob)

	if mobs_to_spawn <= 0:
		mob_timer.stop()

func _on_mob_reached_base(damage: int) -> void:
	active_mobs = max(0, active_mobs - 1)
	if game_over:
		return
	base_hp = max(0, base_hp - damage)
	_flash_base_hit()
	_update_hud()

	if base_hp <= 0:
		_trigger_game_over()
	else:
		_check_wave_completed()

func _on_mob_died(death_pos: Vector2, reward: int) -> void:
	active_mobs = max(0, active_mobs - 1)
	kills += 1
	_spawn_coin(death_pos, reward)
	_check_wave_completed()

func _spawn_coin(pos: Vector2, reward: int) -> void:
	var coin := coin_scene.instantiate()
	coin.global_position = pos
	coin.set("value", reward)
	coin.collected.connect(_on_coin_collected)
	coins_container.add_child(coin)

func _on_coin_collected(amount: int) -> void:
	coins += amount
	_update_hud()
	if shop_panel.visible:
		_populate_shop()

func _check_wave_completed() -> void:
	if not wave_active or game_over:
		return
	if mobs_to_spawn <= 0 and active_mobs <= 0:
		wave_active = false
		wave_paused = false
		mob_timer.stop()

		var completed_wave := wave
		var bonus := 20 + completed_wave * 10
		coins += bonus
		wave += 1
		_update_hud()
		if shop_panel.visible:
			_populate_shop()

		if auto_wave:
			wave_toggle_button.texture_normal = TEX_HENTIKAN
			status_label.text = "Gelombang %d selesai! Bonus +$%d — Gelombang %d segera dimulai..." % [completed_wave, bonus, wave]
			wave_rest_timer.start()
		else:
			wave_toggle_button.texture_normal = TEX_MULAI
			status_label.text = "Gelombang %d selesai! Bonus +$%d — Klik Mulai untuk Gelombang %d" % [completed_wave, bonus, wave]

func _flash_base_hit() -> void:
	balai_kota.modulate = Color(1.4, 0.5, 0.5)
	var tween := create_tween()
	tween.tween_property(balai_kota, "modulate", Color.WHITE, 0.18)

func _trigger_game_over() -> void:
	game_over = true
	wave_active = false
	mob_timer.stop()
	wave_rest_timer.stop()
	player.can_control = false
	shop_panel.visible = false
	_cancel_build_mode()

	for m in mobs_container.get_children():
		if is_instance_valid(m):
			m.set_physics_process(false)

	status_label.text = "Pangkalan Hancur! Game Over"
	game_over_stats_label.text = "Menara Kota Telah Hancur!\nGelombang Tercapai: %d  |  Monster Dikalahkan: %d" % [wave, kills]
	game_over_overlay.visible = true

func _on_restart_button_pressed() -> void:
	get_tree().reload_current_scene()

# --- Toko & Build Mode ---

func _on_tombol_toko_pressed() -> void:
	if not game_started or game_over:
		return
	if build_mode:
		_cancel_build_mode()
	shop_panel.visible = not shop_panel.visible
	player.is_building = shop_panel.visible
	if shop_panel.visible:
		_populate_shop()

func _on_close_shop_pressed() -> void:
	shop_panel.visible = false
	if not build_mode:
		player.is_building = false

func _on_tab_blok_pressed() -> void:
	selected_shop_category = ObstacleData.Category.BERTAHAN
	_populate_shop()

func _on_tab_senjata_pressed() -> void:
	selected_shop_category = ObstacleData.Category.SENJATA
	_populate_shop()

func _populate_shop() -> void:
	shop_coin_label.text = "Koin Anda: $%d" % coins
	tab_blok_button.modulate = Color.WHITE if selected_shop_category == ObstacleData.Category.BERTAHAN else Color(0.65, 0.65, 0.65)
	tab_senjata_button.modulate = Color.WHITE if selected_shop_category == ObstacleData.Category.SENJATA else Color(0.65, 0.65, 0.65)

	for child in item_grid.get_children():
		child.queue_free()

	var items := ObstacleCatalog.get_by_category(selected_shop_category)
	for item in items:
		var card := _create_shop_card(item)
		item_grid.add_child(card)

func _create_shop_card(item: ObstacleData) -> Control:
	var can_afford := coins >= item.cost
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(178, 174)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var normal_style := StyleBoxFlat.new()
	normal_style.bg_color = Color(0.16, 0.2, 0.18, 0.96) if can_afford else Color(0.14, 0.14, 0.16, 0.85)
	normal_style.border_width_left = 2
	normal_style.border_width_top = 2
	normal_style.border_width_right = 2
	normal_style.border_width_bottom = 2
	normal_style.border_color = Color(0.42, 0.72, 0.45, 1.0) if can_afford else Color(0.45, 0.28, 0.28, 0.8)
	normal_style.set_corner_radius_all(10)

	var hover_style := normal_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color(0.22, 0.29, 0.25, 1.0) if can_afford else Color(0.2, 0.16, 0.16, 0.9)
	hover_style.border_color = Color(0.95, 0.82, 0.35, 1.0) if can_afford else Color(0.75, 0.35, 0.35, 1.0)

	btn.add_theme_stylebox_override("normal", normal_style)
	btn.add_theme_stylebox_override("hover", hover_style)
	btn.add_theme_stylebox_override("pressed", hover_style)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	btn.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 4)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vbox)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(68, 68)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(item.texture_path):
		icon.texture = load(item.texture_path) as Texture2D
	if not can_afford:
		icon.modulate = Color(0.6, 0.6, 0.6, 0.85)
	vbox.add_child(icon)

	var name_lbl := Label.new()
	name_lbl.text = item.display_name
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_override("font", FONT_BOLD)
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", Color.WHITE)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(name_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = item.description
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 11)
	desc_lbl.add_theme_color_override("font_color", Color(0.8, 0.86, 0.82))
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(desc_lbl)

	var price_lbl := Label.new()
	price_lbl.text = "$%d" % item.cost
	price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_lbl.add_theme_font_override("font", FONT_BOLD)
	price_lbl.add_theme_font_size_override("font_size", 16)
	price_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28) if can_afford else Color(1.0, 0.42, 0.42))
	price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(price_lbl)

	btn.pressed.connect(_on_shop_item_selected.bind(item))
	return btn

func _on_shop_item_selected(item: ObstacleData) -> void:
	if coins < item.cost:
		status_label.text = "Koin tidak cukup untuk %s ($%d)!" % [item.display_name, item.cost]
		return

	shop_panel.visible = false
	_enter_build_mode(item)

func _enter_build_mode(item: ObstacleData) -> void:
	selected_build_item = item
	build_mode = true
	player.is_building = true
	build_preview.call("activate", item)
	build_hint_label.text = "Mode Pasang: %s ($%d) — Klik Kiri: Pasang | Klik Kanan / ESC: Batal" % [item.display_name, item.cost]
	build_hint_label.visible = true

func _cancel_build_mode() -> void:
	build_mode = false
	selected_build_item = null
	player.is_building = false
	build_preview.call("deactivate")
	build_hint_label.visible = false

func _try_place_obstacle(world_pos: Vector2) -> void:
	if not build_mode or selected_build_item == null:
		return

	var cell: Vector2i = build_preview.call("world_to_cell", world_pos)
	var inside: bool = build_preview.call("is_cell_inside_arena", cell)
	if not inside:
		status_label.text = "Obstacle hanya bisa dipasang di dalam garis putus-putus!"
		return

	if occupied_cells.has(cell):
		status_label.text = "Kotak tersebut sudah terisi obstacle lain!"
		return

	if coins < selected_build_item.cost:
		status_label.text = "Koin tidak cukup!"
		_cancel_build_mode()
		return

	coins -= selected_build_item.cost
	var snapped_pos: Vector2 = build_preview.call("cell_to_world", cell)
	var scene_to_spawn := trap_scene if selected_build_item.is_trap() else obstacle_scene
	var obstacle := scene_to_spawn.instantiate()
	obstacle.global_position = snapped_pos
	obstacle.call("setup", selected_build_item, cell)
	obstacle.destroyed.connect(_on_obstacle_destroyed)
	obstacles_container.add_child(obstacle)
	occupied_cells[cell] = obstacle

	_update_hud()
	build_preview.call("update_cursor", world_pos, occupied_cells)

	if coins < selected_build_item.cost:
		status_label.text = "%s terpasang! Koin tersisa tidak cukup." % selected_build_item.display_name
		_cancel_build_mode()

func _on_obstacle_destroyed(grid_cell: Vector2i) -> void:
	occupied_cells.erase(grid_cell)
	if build_mode:
		build_preview.call("update_cursor", get_global_mouse_position(), occupied_cells)

func _update_hud() -> void:
	base_hp_bar.max_value = max_base_hp
	base_hp_bar.value = base_hp
	hp_label.text = "%d / %d HP" % [base_hp, max_base_hp]
	coin_label.text = "$%d" % coins
	wave_label.text = "Gelombang %d" % wave
