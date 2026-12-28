extends Node2D

const TEX_MULAI: Texture2D = preload("res://art/ui/tombol_mulai.png")
const TEX_HENTIKAN: Texture2D = preload("res://art/ui/tombol_hentikan.png")
const FONT_BOLD: FontFile = preload("res://fonts/LiberationSans-Bold.ttf")
const WAVE_PREP_DURATION: float = 10.0
const RELIC_TAG_MAP: Dictionary = {
	"sepatu_angin": "ANG",
	"batu_asah": "ASH",
	"magnet_emas": "MAG",
	"penguat_turret": "TUR",
	"zirah_menara": "ZIR",
	"batu_perbaikan": "REG",
}
const RELIC_CHIP_NAMES: Dictionary = {
	"sepatu_angin": "Angin",
	"batu_asah": "Asah",
	"magnet_emas": "Magnet",
	"penguat_turret": "Turret",
	"zirah_menara": "Zirah",
	"batu_perbaikan": "Regen",
}

enum ShopTab { BERTAHAN, SENJATA, RELIK }

@export var mob_scene: PackedScene = preload("res://mob.tscn")
@export var coin_scene: PackedScene = preload("res://coin.tscn")
@export var obstacle_scene: PackedScene = preload("res://obstacle.tscn")
@export var trap_scene: PackedScene = preload("res://trap.tscn")
@export var auto_sync_player_with_base: bool = false

var base_level: int = 1
var player_level: int = 1
var base_hp: int = 50
var max_base_hp: int = 50
var coins: int = 136
var wave: int = 1
var kills: int = 0

var game_started: bool = false
var game_over: bool = false
var wave_active: bool = false
var wave_paused: bool = false
var game_speed_multiplier: float = 1.0

var mobs_to_spawn: int = 0
var active_mobs: int = 0
var _last_prep_seconds: int = -1
var _wave_spawn_queue: Array[String] = []

var selected_shop_tab: ShopTab = ShopTab.BERTAHAN
var relic_levels: Dictionary = {}
var _cached_relic_bonuses: Dictionary = {}
var _applied_max_hp_bonus: int = 0
var selected_build_item: ObstacleData = null
var build_mode: bool = false
var occupied_cells: Dictionary = {}
var selected_obstacle_cell: Vector2i = Vector2i(-1, -1)
var _last_action_panel_key: String = ""
var _shop_cards: Array[Dictionary] = []
var _banner_tween: Tween = null

@onready var balai_kota: CityBase = $BalaiKota
@onready var goa_spawn: Sprite2D = $GoaSpawn
@onready var player: Player = $Player
@onready var build_preview: BuildPreview = $BuildPreview
@onready var obstacles_container: Node2D = $ObstaclesContainer
@onready var coins_container: Node2D = $CoinsContainer
@onready var mobs_container: Node2D = $MobsContainer
@onready var projectiles_container: Node2D = $ProjectilesContainer
@onready var mob_timer: Timer = $MobTimer
@onready var wave_rest_timer: Timer = $WaveRestTimer

@onready var start_menu: StartMenu = $HUD/StartMenu
@onready var gameplay_hud: Control = $HUD/GameplayHud
@onready var markas_button: Button = $HUD/GameplayHud/MarkasButton
@onready var status_label: Label = $HUD/GameplayHud/StatusLabel
@onready var wave_label: Label = $HUD/GameplayHud/WaveLabel
@onready var wave_preview_label: Label = $HUD/GameplayHud/WavePreviewLabel
@onready var build_hint_label: Label = $HUD/GameplayHud/BuildHintLabel
@onready var cancel_build_button: Button = $HUD/GameplayHud/CancelBuildButton
@onready var wave_toggle_button: TextureButton = $HUD/GameplayHud/WaveControlBox/WaveToggleButton
@onready var speed_button: Button = $HUD/GameplayHud/WaveControlBox/SpeedButton
@onready var mute_button: Button = $HUD/GameplayHud/WaveControlBox/MuteButton
@onready var wave_banner: PanelContainer = $HUD/GameplayHud/WaveBanner
@onready var wave_banner_label: Label = $HUD/GameplayHud/WaveBanner/WaveBannerLabel
@onready var relic_hud_bar: HBoxContainer = $HUD/GameplayHud/RelicHudBar
@onready var coin_label: Label = $HUD/GameplayHud/CoinHud/CoinLabel
@onready var base_hp_bar: ProgressBar = $HUD/GameplayHud/BaseHpControl/BaseHpBar
@onready var hp_label: Label = $HUD/GameplayHud/BaseHpControl/HpLabel

@onready var shop_panel: PanelContainer = $HUD/GameplayHud/ShopPanel
@onready var shop_coin_label: Label = $HUD/GameplayHud/ShopPanel/Margin/VBox/Header/ShopCoinLabel
@onready var tab_blok_button: TextureButton = $HUD/GameplayHud/ShopPanel/Margin/VBox/Tabs/TabBlok
@onready var tab_senjata_button: TextureButton = $HUD/GameplayHud/ShopPanel/Margin/VBox/Tabs/TabSenjata
@onready var tab_relik_button: TextureButton = $HUD/GameplayHud/ShopPanel/Margin/VBox/Tabs/TabRelik
@onready var item_grid: GridContainer = $HUD/GameplayHud/ShopPanel/Margin/VBox/ItemGrid

@onready var base_upgrade_panel: PanelContainer = $HUD/GameplayHud/BaseUpgradePanel
@onready var base_upgrade_coin_label: Label = $HUD/GameplayHud/BaseUpgradePanel/Margin/VBox/Header/CoinLabel
@onready var base_card_level_label: Label = $HUD/GameplayHud/BaseUpgradePanel/Margin/VBox/Columns/BaseCard/Margin/VBox/LevelLabel
@onready var base_card_preview: TextureRect = $HUD/GameplayHud/BaseUpgradePanel/Margin/VBox/Columns/BaseCard/Margin/VBox/Preview
@onready var base_card_stats_label: Label = $HUD/GameplayHud/BaseUpgradePanel/Margin/VBox/Columns/BaseCard/Margin/VBox/StatsLabel
@onready var base_card_upgrade_button: Button = $HUD/GameplayHud/BaseUpgradePanel/Margin/VBox/Columns/BaseCard/Margin/VBox/UpgradeButton
@onready var player_card_level_label: Label = $HUD/GameplayHud/BaseUpgradePanel/Margin/VBox/Columns/PlayerCard/Margin/VBox/LevelLabel
@onready var player_card_preview: TextureRect = $HUD/GameplayHud/BaseUpgradePanel/Margin/VBox/Columns/PlayerCard/Margin/VBox/Preview
@onready var player_card_stats_label: Label = $HUD/GameplayHud/BaseUpgradePanel/Margin/VBox/Columns/PlayerCard/Margin/VBox/StatsLabel
@onready var player_card_upgrade_button: Button = $HUD/GameplayHud/BaseUpgradePanel/Margin/VBox/Columns/PlayerCard/Margin/VBox/UpgradeButton

@onready var obstacle_action_panel: PanelContainer = $HUD/GameplayHud/ObstacleActionPanel
@onready var action_title_label: Label = $HUD/GameplayHud/ObstacleActionPanel/Margin/VBox/Header/TitleLabel
@onready var action_stats_label: Label = $HUD/GameplayHud/ObstacleActionPanel/Margin/VBox/StatsLabel
@onready var repair_button: Button = $HUD/GameplayHud/ObstacleActionPanel/Margin/VBox/Buttons/RepairButton
@onready var upgrade_button: Button = $HUD/GameplayHud/ObstacleActionPanel/Margin/VBox/Buttons/UpgradeButton
@onready var sell_button: Button = $HUD/GameplayHud/ObstacleActionPanel/Margin/VBox/Buttons/SellButton

@onready var game_over_overlay: Control = $HUD/GameplayHud/GameOverOverlay
@onready var game_over_stats_label: Label = $HUD/GameplayHud/GameOverOverlay/CenterBox/Panel/Margin/VBox/StatsLabel

func _ready() -> void:
	randomize()
	game_speed_multiplier = 1.0
	Engine.time_scale = 1.0
	player.can_control = false
	balai_kota.set_projectiles_container(projectiles_container)
	balai_kota.set_combat_enabled(false)
	balai_kota.set_base_level(base_level, false)
	player.set_player_level(player_level, false)
	gameplay_hud.visible = false
	start_menu.visible = true
	shop_panel.visible = false
	base_upgrade_panel.visible = false
	obstacle_action_panel.visible = false
	game_over_overlay.visible = false
	build_hint_label.visible = false
	wave_preview_label.visible = false
	cancel_build_button.visible = false
	wave_toggle_button.visible = false
	wave_banner.visible = false
	wave_toggle_button.texture_normal = TEX_MULAI

	_apply_all_relic_bonuses()
	base_hp = max_base_hp
	_refresh_relic_hud_bar()
	_update_hud()
	_update_speed_button()
	_update_mute_button()
	_rebuild_shop_cards()

func _process(_delta: float) -> void:
	if game_started and not game_over and not wave_active and not wave_rest_timer.is_stopped():
		_update_prep_status_label()
	if build_mode and not game_over:
		build_preview.update_cursor(get_global_mouse_position(), occupied_cells)
	if obstacle_action_panel.visible and selected_obstacle_cell != Vector2i(-1, -1) and not game_over:
		var sel_node := _get_valid_obstacle_at(selected_obstacle_cell)
		if sel_node == null:
			_clear_selected_obstacle()
		else:
			var info := _get_obstacle_info(sel_node)
			if not info.is_empty():
				var state_key := _build_action_panel_key(info)
				if state_key != _last_action_panel_key:
					_refresh_obstacle_action_panel()

func _unhandled_input(event: InputEvent) -> void:
	if not game_started or game_over:
		return

	if event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if key_ev.keycode == KEY_ESCAPE:
				if build_mode:
					_cancel_build_mode()
					get_viewport().set_input_as_handled()
					return
				elif shop_panel.visible:
					shop_panel.visible = false
					player.is_building = false
					get_viewport().set_input_as_handled()
					return
				elif base_upgrade_panel.visible:
					_on_close_base_upgrade_pressed()
					get_viewport().set_input_as_handled()
					return
				elif selected_obstacle_cell != Vector2i(-1, -1):
					_clear_selected_obstacle()
					get_viewport().set_input_as_handled()
					return
			elif key_ev.keycode == KEY_E:
				if base_upgrade_panel.visible or balai_kota.is_player_nearby():
					_on_markas_button_pressed()
					get_viewport().set_input_as_handled()
					return
			elif key_ev.keycode == KEY_B:
				if base_upgrade_panel.visible:
					base_upgrade_panel.visible = false
				if build_mode:
					_cancel_build_mode()
					_clear_selected_obstacle()
					shop_panel.visible = true
					player.is_building = true
					_refresh_shop_affordability()
					AudioManager.play_sfx("ui_click", 0.04)
				else:
					_on_tombol_toko_pressed()
				get_viewport().set_input_as_handled()
				return
			elif int(key_ev.keycode) >= int(KEY_1) and int(key_ev.keycode) <= int(KEY_8):
				var idx: int = int(key_ev.keycode) - int(KEY_1)
				if _handle_number_shortcut(idx):
					get_viewport().set_input_as_handled()
					return

	if event is InputEventMouseButton:
		var mouse_ev := event as InputEventMouseButton
		if mouse_ev.pressed:
			if build_mode:
				if mouse_ev.button_index == MOUSE_BUTTON_LEFT:
					_try_place_obstacle(get_global_mouse_position())
					get_viewport().set_input_as_handled()
				elif mouse_ev.button_index == MOUSE_BUTTON_RIGHT:
					_cancel_build_mode()
					get_viewport().set_input_as_handled()
			elif not shop_panel.visible and not base_upgrade_panel.visible and mouse_ev.button_index == MOUSE_BUTTON_RIGHT:
				var cell: Vector2i = build_preview.world_to_cell(get_global_mouse_position())
				if _get_valid_obstacle_at(cell) != null:
					_select_obstacle_at(cell)
					get_viewport().set_input_as_handled()
				elif selected_obstacle_cell != Vector2i(-1, -1) or obstacle_action_panel.visible:
					_clear_selected_obstacle()
					get_viewport().set_input_as_handled()

# --- Start Menu & Wave Flow ---

func _on_start_menu_start_pressed() -> void:
	if game_started:
		return
	game_started = true
	start_menu.visible = false
	gameplay_hud.visible = true
	player.can_control = true
	balai_kota.set_combat_enabled(true)
	_enter_wave_prep(1)

func _enter_wave_prep(next_wave: int) -> void:
	if game_over:
		return
	wave = next_wave
	wave_active = false
	wave_paused = false
	mob_timer.stop()
	wave_rest_timer.wait_time = WAVE_PREP_DURATION
	wave_rest_timer.start()
	_last_prep_seconds = -1
	wave_toggle_button.texture_normal = TEX_MULAI
	wave_toggle_button.tooltip_text = "Mulai Gelombang Sekarang"
	wave_toggle_button.visible = game_started and not game_over
	wave_preview_label.text = "Berikutnya: %s" % MobCatalog.get_wave_preview_text(next_wave, base_level)
	wave_preview_label.visible = game_started and not game_over and not build_mode
	_update_hud()
	_update_prep_status_label()

func _update_prep_status_label() -> void:
	if wave_rest_timer.is_stopped():
		return
	var seconds_left: int = ceili(wave_rest_timer.time_left)
	if seconds_left > 0 and seconds_left != _last_prep_seconds:
		_last_prep_seconds = seconds_left
		status_label.text = "Persiapan Gelombang %d — Mulai dalam %d dtk" % [wave, seconds_left]

func _start_wave(wave_number: int) -> void:
	if game_over:
		return
	wave = wave_number
	wave_active = true
	wave_paused = false
	_last_prep_seconds = -1
	wave_rest_timer.stop()
	wave_preview_label.visible = false
	_wave_spawn_queue = MobCatalog.build_wave_queue(wave, base_level)
	mobs_to_spawn = _wave_spawn_queue.size()
	mob_timer.wait_time = MobCatalog.get_dynamic_spawn_interval(base_level)
	mob_timer.start()

	wave_toggle_button.texture_normal = TEX_HENTIKAN
	wave_toggle_button.tooltip_text = "Hentikan / Jeda Gelombang"
	wave_toggle_button.visible = game_started and not game_over
	if wave % 5 == 0:
		status_label.text = "PERINGATAN BOSS! Raja Monster menyerbu pangkalan!"
		AudioManager.play_sfx("boss", 0.02)
		_show_wave_banner("GELOMBANG %d — BOS DATANG!" % wave_number, true)
	else:
		status_label.text = "Pertahankan pangkalan Anda!"
		AudioManager.play_sfx("wave_start", 0.03)
		_show_wave_banner("GELOMBANG %d" % wave_number, false)
	_update_hud()

func _on_wave_toggle_button_pressed() -> void:
	if not game_started or game_over:
		return
	AudioManager.play_sfx("ui_click", 0.04)
	if not wave_active:
		wave_rest_timer.stop()
		_start_wave(wave)
		return

	if wave_paused:
		wave_paused = false
		wave_toggle_button.texture_normal = TEX_HENTIKAN
		wave_toggle_button.tooltip_text = "Hentikan / Jeda Gelombang"
		status_label.text = "Pertahankan pangkalan Anda!"
		if mobs_to_spawn > 0:
			mob_timer.start()
	else:
		wave_paused = true
		mob_timer.stop()
		wave_toggle_button.texture_normal = TEX_MULAI
		wave_toggle_button.tooltip_text = "Lanjutkan Gelombang"
		status_label.text = "Gelombang dijeda — Tekan Mulai untuk melanjutkan"

func _on_speed_button_pressed() -> void:
	if not game_started or game_over:
		return
	AudioManager.play_sfx("ui_click", 0.04)
	game_speed_multiplier = 2.0 if is_equal_approx(game_speed_multiplier, 1.0) else 1.0
	Engine.time_scale = game_speed_multiplier
	_update_speed_button()

func _update_speed_button() -> void:
	var is_fast: bool = game_speed_multiplier > 1.5
	speed_button.text = "Kecepatan: 2x" if is_fast else "Kecepatan: 1x"
	speed_button.modulate = Color(1.0, 0.88, 0.42) if is_fast else Color.WHITE

func _on_mute_button_pressed() -> void:
	var next_muted: bool = not AudioManager.is_muted()
	AudioManager.set_muted(next_muted)
	_update_mute_button()
	if not next_muted:
		AudioManager.play_sfx("ui_click", 0.04)

func _update_mute_button() -> void:
	var is_muted: bool = AudioManager.is_muted()
	mute_button.text = "Suara: OFF" if is_muted else "Suara: ON"
	mute_button.modulate = Color(0.85, 0.55, 0.55) if is_muted else Color.WHITE

## Menampilkan banner gelombang animasi fade-in, tahan, dan fade-out di tengah atas arena.
func _show_wave_banner(text_str: String, is_boss: bool) -> void:
	if _banner_tween != null and is_instance_valid(_banner_tween):
		_banner_tween.kill()
		_banner_tween = null

	var accent_color: Color = Color(0.95, 0.24, 0.26, 1.0) if is_boss else Color(0.95, 0.78, 0.24, 1.0)
	var text_color: Color = Color(1.0, 0.42, 0.42, 1.0) if is_boss else Color(1.0, 0.92, 0.45, 1.0)

	wave_banner_label.text = text_str
	wave_banner_label.add_theme_color_override("font_color", text_color)
	var panel_style := wave_banner.get_theme_stylebox("panel") as StyleBoxFlat
	if panel_style != null:
		panel_style.border_color = accent_color

	wave_banner.modulate.a = 0.0
	wave_banner.visible = true

	_banner_tween = create_tween()
	_banner_tween.tween_property(wave_banner, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_interval(1.1)
	_banner_tween.tween_property(wave_banner, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_banner_tween.tween_callback(func() -> void:
		if is_instance_valid(wave_banner):
			wave_banner.visible = false
	)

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

	var mob := mob_scene.instantiate() as Mob
	if mob == null:
		active_mobs = max(0, active_mobs - 1)
		return

	var spawn_x: float = goa_spawn.global_position.x + randf_range(-28.0, 20.0)
	var spawn_y: float = clampf(goa_spawn.global_position.y + randf_range(-165.0, 165.0), 178.0, 542.0)
	mob.global_position = Vector2(spawn_x, spawn_y)

	var lane_y: float = randf_range(196.0, 532.0)
	var mob_id: String = MobCatalog.pick_random_mob_id(base_level)
	if not _wave_spawn_queue.is_empty():
		mob_id = str(_wave_spawn_queue.pop_front())
	var mob_data: MobData = MobCatalog.get_by_id(mob_id)
	if mob_data == null:
		mob_data = MobCatalog.get_by_id("goblin")

	var mults: Dictionary = MobCatalog.get_base_level_multipliers(base_level)
	var wave_hp_factor: float = 1.0 + float(wave - 1) * 0.08
	var mob_hp: int = maxi(1, roundi(float(mob_data.base_hp) * float(mults["hp_multiplier"]) * wave_hp_factor))
	var mob_speed: float = minf(225.0, mob_data.base_speed * float(mults["speed_multiplier"]))
	var mob_damage: int = maxi(1, roundi(float(mob_data.base_damage) * float(mults["damage_multiplier"])))
	var mob_reward: int = maxi(1, roundi(float(mob_data.base_coin) * float(mults["coin_multiplier"])))
	var is_elite: bool = (not mob_data.is_boss) and randf() < MobCatalog.get_elite_chance(base_level)

	mob.setup(balai_kota.global_position, mob_hp, mob_speed, mob_damage, mob_reward, lane_y, mob_data, is_elite)
	mob.reached_base.connect(_on_mob_reached_base)
	mob.died.connect(_on_mob_died)
	mobs_container.add_child(mob)

	if mobs_to_spawn <= 0:
		mob_timer.stop()
	else:
		var base_iv: float = MobCatalog.get_dynamic_spawn_interval(base_level)
		mob_timer.wait_time = clampf(base_iv * randf_range(0.80, 1.20), 0.45, 2.6)
		mob_timer.start()

func _on_mob_reached_base(damage: int) -> void:
	active_mobs = max(0, active_mobs - 1)
	if game_over:
		return
	var base_cfg: Dictionary = CityBase.get_level_config(base_level)
	var defense: int = int(base_cfg.get("defense", 0))
	var actual_damage: int = maxi(1, damage - defense)
	base_hp = max(0, base_hp - actual_damage)
	_flash_base_hit()
	AudioManager.play_sfx("base_hit", 0.04)
	FloatingText.spawn(
		get_tree(),
		balai_kota.global_position + Vector2(0.0, -32.0),
		"-%d" % actual_damage,
		Color(1.0, 0.38, 0.38),
		16
	)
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
	var coin := coin_scene.instantiate() as Coin
	if coin == null:
		return
	var value_mult: float = float(_cached_relic_bonuses.get("coin_value_mult", 1.0))
	var magnet_mult: float = float(_cached_relic_bonuses.get("coin_magnet_mult", 1.0))
	coin.global_position = pos
	coin.value = maxi(1, roundi(float(reward) * value_mult))
	coin.collected.connect(_on_coin_collected)
	coins_container.add_child(coin)
	coin.apply_bonuses(player.pickup_radius, magnet_mult)

func _on_coin_collected(amount: int) -> void:
	coins += amount
	_update_hud()
	if shop_panel.visible:
		_refresh_shop_affordability()
	if obstacle_action_panel.visible:
		_refresh_obstacle_action_panel()

func _check_wave_completed() -> void:
	if not wave_active or game_over:
		return
	if mobs_to_spawn <= 0 and active_mobs <= 0:
		wave_active = false
		wave_paused = false
		mob_timer.stop()

		for c in coins_container.get_children():
			if is_instance_valid(c) and c is Coin:
				(c as Coin).force_collect_to_player()

		var completed_wave: int = wave
		var bonus: int = 20 + completed_wave * 10 + (base_level - 1) * 8
		coins += bonus
		FloatingText.spawn(
			get_tree(),
			balai_kota.global_position + Vector2(0.0, -45.0),
			"+$%d Bonus" % bonus,
			Color(1.0, 0.88, 0.28),
			18
		)
		var base_cfg: Dictionary = CityBase.get_level_config(base_level)
		var base_regen: int = int(base_cfg.get("wave_regen", 0))
		var relic_regen: int = int(_cached_relic_bonuses.get("wave_regen_hp", 0))
		var regen: int = base_regen + relic_regen
		if regen > 0 and base_hp < max_base_hp:
			var healed: int = mini(max_base_hp - base_hp, regen)
			base_hp = mini(max_base_hp, base_hp + regen)
			FloatingText.spawn(
				get_tree(),
				balai_kota.global_position + Vector2(0.0, -72.0),
				"+%d HP" % healed,
				Color(0.4, 0.95, 0.52),
				17
			)
		wave += 1
		_update_hud()
		if shop_panel.visible:
			_refresh_shop_affordability()
		if obstacle_action_panel.visible:
			_refresh_obstacle_action_panel()

		_enter_wave_prep(wave)

func _flash_base_hit() -> void:
	balai_kota.play_hit_flash()

func _trigger_game_over() -> void:
	game_over = true
	wave_active = false
	wave_paused = false
	mob_timer.stop()
	wave_rest_timer.stop()
	_wave_spawn_queue.clear()
	wave_preview_label.visible = false
	if _banner_tween != null and is_instance_valid(_banner_tween):
		_banner_tween.kill()
		_banner_tween = null
	wave_banner.visible = false
	player.can_control = false
	balai_kota.set_combat_enabled(false)
	shop_panel.visible = false
	base_upgrade_panel.visible = false
	wave_toggle_button.visible = false
	_clear_selected_obstacle()
	_cancel_build_mode()
	game_speed_multiplier = 1.0
	Engine.time_scale = 1.0
	_update_speed_button()
	AudioManager.play_sfx("game_over", 0.0)

	var containers: Array[Node2D] = [
		mobs_container,
		obstacles_container,
		projectiles_container,
		coins_container,
	]
	for container in containers:
		for child in container.get_children():
			if is_instance_valid(child):
				child.set_physics_process(false)
				child.set_process(false)

	status_label.text = "Pangkalan Hancur! Game Over"
	game_over_stats_label.text = "Menara Kota Telah Hancur!\nGelombang Tercapai: %d  |  Monster Dikalahkan: %d" % [wave, kills]
	game_over_overlay.visible = true

func _on_restart_button_pressed() -> void:
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()

# --- Toko & Build Mode ---

func _on_tombol_toko_pressed() -> void:
	if not game_started or game_over:
		return
	AudioManager.play_sfx("ui_click", 0.04)
	if build_mode:
		_cancel_build_mode()
	base_upgrade_panel.visible = false
	shop_panel.visible = not shop_panel.visible
	player.is_building = shop_panel.visible
	if shop_panel.visible:
		_clear_selected_obstacle()
		_refresh_shop_affordability()

func _on_close_shop_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.04)
	shop_panel.visible = false
	if not build_mode and not base_upgrade_panel.visible:
		player.is_building = false

func _on_tab_blok_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.04)
	if selected_shop_tab == ShopTab.BERTAHAN:
		return
	selected_shop_tab = ShopTab.BERTAHAN
	_rebuild_shop_cards()

func _on_tab_senjata_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.04)
	if selected_shop_tab == ShopTab.SENJATA:
		return
	selected_shop_tab = ShopTab.SENJATA
	_rebuild_shop_cards()

func _on_tab_relik_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.04)
	if selected_shop_tab == ShopTab.RELIK:
		return
	selected_shop_tab = ShopTab.RELIK
	_rebuild_shop_cards()

## Menangani shortcut angka 1-8 untuk memilih item toko atau quick-build langsung.
func _handle_number_shortcut(idx: int) -> bool:
	if shop_panel.visible:
		if idx < _shop_cards.size():
			var card: Dictionary = _shop_cards[idx]
			if str(card.get("card_type", "obstacle")) == "relic":
				var relic := card.get("relic") as RelicData
				if relic != null:
					_on_relic_purchased(relic)
			else:
				var item := card.get("item") as ObstacleData
				if item != null:
					_on_shop_item_selected(item)
		return true

	if selected_shop_tab != ShopTab.RELIK:
		var category: ObstacleData.Category = (
			ObstacleData.Category.BERTAHAN
			if selected_shop_tab == ShopTab.BERTAHAN
			else ObstacleData.Category.SENJATA
		)
		var items: Array[ObstacleData] = ObstacleCatalog.get_by_category(category)
		if idx < items.size():
			_on_shop_item_selected(items[idx])
		return true

	return false

func _rebuild_shop_cards() -> void:
	tab_blok_button.modulate = Color.WHITE if selected_shop_tab == ShopTab.BERTAHAN else Color(0.65, 0.65, 0.65)
	tab_senjata_button.modulate = Color.WHITE if selected_shop_tab == ShopTab.SENJATA else Color(0.65, 0.65, 0.65)
	tab_relik_button.modulate = Color.WHITE if selected_shop_tab == ShopTab.RELIK else Color(0.65, 0.65, 0.65)

	_shop_cards.clear()
	for child in item_grid.get_children():
		item_grid.remove_child(child)
		child.queue_free()

	if selected_shop_tab == ShopTab.RELIK:
		for relic in RelicCatalog.get_all():
			var card := _create_relic_card(relic)
			var btn := card["button"] as Button
			item_grid.add_child(btn)
			_shop_cards.append(card)
	else:
		var category: ObstacleData.Category = (
			ObstacleData.Category.BERTAHAN
			if selected_shop_tab == ShopTab.BERTAHAN
			else ObstacleData.Category.SENJATA
		)
		var items: Array[ObstacleData] = ObstacleCatalog.get_by_category(category)
		for item in items:
			var card := _create_shop_card(item)
			var btn := card["button"] as Button
			item_grid.add_child(btn)
			_shop_cards.append(card)

	_refresh_shop_affordability()

func _refresh_shop_affordability() -> void:
	shop_coin_label.text = "Koin Anda: $%d" % coins
	for card in _shop_cards:
		var btn := card.get("button") as Button
		if not is_instance_valid(btn):
			continue
		var card_type: String = str(card.get("card_type", "obstacle"))
		if card_type == "relic":
			var relic := card.get("relic") as RelicData
			if relic == null:
				continue
			var current_lv: int = clampi(int(relic_levels.get(relic.id, 0)), 0, relic.max_level)
			var is_maxed: bool = current_lv >= relic.max_level
			var cost: int = relic.get_cost_for_level(current_lv)
			var can_afford: bool = (not is_maxed) and coins >= cost
			var relic_state: int = current_lv * 10 + (2 if is_maxed else (1 if can_afford else 0))
			if int(card.get("affordable_state", -1)) == relic_state:
				continue
			card["affordable_state"] = relic_state
			_apply_relic_card_state(card, current_lv, relic.max_level, cost, can_afford, is_maxed)
		else:
			var item := card.get("item") as ObstacleData
			if item == null:
				continue
			var can_afford: bool = coins >= item.cost
			var affordable_state: int = 1 if can_afford else 0
			if int(card.get("affordable_state", -1)) == affordable_state:
				continue
			card["affordable_state"] = affordable_state
			_apply_card_affordability(card, can_afford)

func _apply_card_affordability(card: Dictionary, can_afford: bool) -> void:
	var normal_style := card["normal_style"] as StyleBoxFlat
	var hover_style := card["hover_style"] as StyleBoxFlat
	var icon := card["icon"] as TextureRect
	var price_lbl := card["price_label"] as Label

	normal_style.bg_color = Color(0.16, 0.2, 0.18, 0.96) if can_afford else Color(0.14, 0.14, 0.16, 0.85)
	normal_style.border_color = Color(0.42, 0.72, 0.45, 1.0) if can_afford else Color(0.45, 0.28, 0.28, 0.8)

	hover_style.bg_color = Color(0.22, 0.29, 0.25, 1.0) if can_afford else Color(0.2, 0.16, 0.16, 0.9)
	hover_style.border_color = Color(0.95, 0.82, 0.35, 1.0) if can_afford else Color(0.75, 0.35, 0.35, 1.0)

	icon.modulate = Color.WHITE if can_afford else Color(0.6, 0.6, 0.6, 0.85)
	price_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28) if can_afford else Color(1.0, 0.42, 0.42))

func _apply_relic_card_state(
	card: Dictionary,
	current_lv: int,
	max_lv: int,
	cost: int,
	can_afford: bool,
	is_maxed: bool
) -> void:
	var btn := card["button"] as Button
	var normal_style := card["normal_style"] as StyleBoxFlat
	var hover_style := card["hover_style"] as StyleBoxFlat
	var disabled_style := card["disabled_style"] as StyleBoxFlat
	var emblem := card["emblem"] as Control
	var level_lbl := card["level_label"] as Label
	var price_lbl := card["price_label"] as Label

	level_lbl.text = "Lv %d/%d" % [current_lv, max_lv]
	if is_maxed:
		btn.disabled = true
		btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
		normal_style.bg_color = Color(0.20, 0.17, 0.08, 0.96)
		normal_style.border_color = Color(0.98, 0.82, 0.28, 1.0)
		hover_style.bg_color = normal_style.bg_color
		hover_style.border_color = normal_style.border_color
		disabled_style.bg_color = normal_style.bg_color
		disabled_style.border_color = normal_style.border_color
		emblem.modulate = Color.WHITE
		level_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32))
		price_lbl.text = "MAKS"
		price_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32))
	else:
		btn.disabled = false
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		normal_style.bg_color = Color(0.16, 0.2, 0.18, 0.96) if can_afford else Color(0.14, 0.14, 0.16, 0.85)
		normal_style.border_color = Color(0.42, 0.72, 0.45, 1.0) if can_afford else Color(0.45, 0.28, 0.28, 0.8)
		hover_style.bg_color = Color(0.22, 0.29, 0.25, 1.0) if can_afford else Color(0.2, 0.16, 0.16, 0.9)
		hover_style.border_color = Color(0.95, 0.82, 0.35, 1.0) if can_afford else Color(0.75, 0.35, 0.35, 1.0)
		emblem.modulate = Color.WHITE if can_afford else Color(0.6, 0.6, 0.6, 0.85)
		level_lbl.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
		price_lbl.text = "$%d" % cost
		price_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28) if can_afford else Color(1.0, 0.42, 0.42))

## Membuat kerangka Button + StyleBox + VBox bersama untuk kartu toko.
func _create_card_shell() -> Dictionary:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(178, 174)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var normal_style := StyleBoxFlat.new()
	normal_style.set_border_width_all(2)
	normal_style.set_corner_radius_all(10)

	var hover_style := normal_style.duplicate() as StyleBoxFlat
	var disabled_style := normal_style.duplicate() as StyleBoxFlat

	btn.add_theme_stylebox_override("normal", normal_style)
	btn.add_theme_stylebox_override("hover", hover_style)
	btn.add_theme_stylebox_override("pressed", hover_style)
	btn.add_theme_stylebox_override("disabled", disabled_style)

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

	return {
		"button": btn,
		"normal_style": normal_style,
		"hover_style": hover_style,
		"disabled_style": disabled_style,
		"vbox": vbox,
	}

func _create_shop_card(item: ObstacleData) -> Dictionary:
	var shell := _create_card_shell()
	var btn := shell["button"] as Button
	var vbox := shell["vbox"] as VBoxContainer

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(68, 68)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(item.texture_path):
		icon.texture = load(item.texture_path) as Texture2D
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
	price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(price_lbl)

	btn.pressed.connect(_on_shop_item_selected.bind(item))
	return {
		"card_type": "obstacle",
		"item": item,
		"button": btn,
		"normal_style": shell["normal_style"],
		"hover_style": shell["hover_style"],
		"icon": icon,
		"price_label": price_lbl,
		"affordable_state": -1,
	}

## Membuat kartu toko untuk pembelian/upgrade Relic permanen.
func _create_relic_card(relic: RelicData) -> Dictionary:
	var shell := _create_card_shell()
	var btn := shell["button"] as Button
	var vbox := shell["vbox"] as VBoxContainer
	vbox.add_theme_constant_override("separation", 3)

	var emblem_center := CenterContainer.new()
	emblem_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(emblem_center)

	var emblem_frame := PanelContainer.new()
	emblem_frame.custom_minimum_size = Vector2(56, 46)
	emblem_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.08, 0.09, 0.11, 0.95)
	frame_style.border_color = relic.accent_color.lightened(0.25)
	frame_style.set_border_width_all(2)
	frame_style.set_corner_radius_all(8)
	frame_style.set_content_margin_all(3)
	emblem_frame.add_theme_stylebox_override("panel", frame_style)
	emblem_center.add_child(emblem_frame)

	var emblem_rect := ColorRect.new()
	emblem_rect.color = relic.accent_color
	emblem_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem_frame.add_child(emblem_rect)

	var tag_lbl := Label.new()
	tag_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	tag_lbl.text = str(RELIC_TAG_MAP.get(relic.id, relic.id.substr(0, 3).to_upper()))
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag_lbl.add_theme_font_override("font", FONT_BOLD)
	tag_lbl.add_theme_font_size_override("font_size", 15)
	tag_lbl.add_theme_color_override("font_color", Color.WHITE)
	tag_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.08, 0.98))
	tag_lbl.add_theme_constant_override("outline_size", 4)
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem_rect.add_child(tag_lbl)

	var name_lbl := Label.new()
	name_lbl.text = relic.display_name
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_override("font", FONT_BOLD)
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", Color.WHITE)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(name_lbl)

	var level_lbl := Label.new()
	level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_lbl.add_theme_font_override("font", FONT_BOLD)
	level_lbl.add_theme_font_size_override("font_size", 11)
	level_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(level_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = relic.description
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_lbl.add_theme_font_size_override("font_size", 11)
	desc_lbl.add_theme_color_override("font_color", Color(0.8, 0.86, 0.82))
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(desc_lbl)

	var price_lbl := Label.new()
	price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_lbl.add_theme_font_override("font", FONT_BOLD)
	price_lbl.add_theme_font_size_override("font_size", 15)
	price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(price_lbl)

	btn.pressed.connect(_on_relic_purchased.bind(relic))
	return {
		"card_type": "relic",
		"relic": relic,
		"button": btn,
		"normal_style": shell["normal_style"],
		"hover_style": shell["hover_style"],
		"disabled_style": shell["disabled_style"],
		"emblem": emblem_frame,
		"level_label": level_lbl,
		"price_label": price_lbl,
		"affordable_state": -1,
	}

func _on_relic_purchased(relic: RelicData) -> void:
	if not game_started or game_over or relic == null:
		return
	var current_lv: int = clampi(int(relic_levels.get(relic.id, 0)), 0, relic.max_level)
	if current_lv >= relic.max_level:
		return
	var cost: int = relic.get_cost_for_level(current_lv)
	if cost <= 0 or coins < cost:
		status_label.text = "Koin tidak cukup untuk %s ($%d)!" % [relic.display_name, cost]
		return

	coins -= cost
	var next_lv: int = current_lv + 1
	relic_levels[relic.id] = next_lv
	_apply_all_relic_bonuses()
	_refresh_relic_hud_bar()
	_update_hud()
	AudioManager.play_sfx("upgrade", 0.04)
	FloatingText.spawn(
		get_tree(),
		balai_kota.global_position + Vector2(0.0, -40.0),
		"%s Lv%d" % [relic.display_name, next_lv],
		relic.accent_color.lightened(0.25),
		17
	)
	status_label.text = "Relik %s ditingkatkan ke Lv %d/%d!" % [relic.display_name, next_lv, relic.max_level]
	_rebuild_shop_cards()

## Menghitung ulang dan menerapkan seluruh bonus Relic ke Balai Kota, Player, Turret, dan Koin.
func _apply_all_relic_bonuses() -> void:
	_cached_relic_bonuses = RelicCatalog.compute_bonuses(relic_levels)
	var base_cfg: Dictionary = CityBase.get_level_config(base_level)
	var base_lv_max_hp: int = int(base_cfg.get("max_hp", 50))
	var new_hp_bonus: int = int(_cached_relic_bonuses.get("base_max_hp_bonus", 0))
	var hp_bonus_delta: int = new_hp_bonus - _applied_max_hp_bonus
	_applied_max_hp_bonus = new_hp_bonus
	max_base_hp = base_lv_max_hp + new_hp_bonus
	if hp_bonus_delta > 0:
		base_hp = mini(max_base_hp, base_hp + hp_bonus_delta)
	else:
		base_hp = mini(max_base_hp, base_hp)

	if is_instance_valid(player):
		player.apply_relic_bonuses(
			float(_cached_relic_bonuses.get("player_speed_mult", 1.0)),
			int(_cached_relic_bonuses.get("player_damage_bonus", 0)),
			float(_cached_relic_bonuses.get("player_cooldown_mult", 1.0))
		)

	var turret_dmg_mult: float = float(_cached_relic_bonuses.get("turret_damage_mult", 1.0))
	var turret_rate_mult: float = float(_cached_relic_bonuses.get("turret_fire_rate_mult", 1.0))
	for child in obstacles_container.get_children():
		if is_instance_valid(child) and child is Obstacle:
			(child as Obstacle).apply_relic_bonuses(turret_dmg_mult, turret_rate_mult)

	_refresh_coin_bonuses()

func _refresh_coin_bonuses() -> void:
	var coin_magnet_mult: float = float(_cached_relic_bonuses.get("coin_magnet_mult", 1.0))
	var p_radius: float = player.pickup_radius if is_instance_valid(player) else 72.0
	for child in coins_container.get_children():
		if is_instance_valid(child) and child is Coin:
			(child as Coin).apply_bonuses(p_radius, coin_magnet_mult)

## Memperbarui badge Relic aktif di pojok kiri bawah HUD.
func _refresh_relic_hud_bar() -> void:
	for child in relic_hud_bar.get_children():
		relic_hud_bar.remove_child(child)
		child.queue_free()

	var any_active: bool = false
	for relic in RelicCatalog.get_all():
		var lv: int = clampi(int(relic_levels.get(relic.id, 0)), 0, relic.max_level)
		if lv <= 0:
			continue
		any_active = true
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER

		var chip_style := StyleBoxFlat.new()
		chip_style.bg_color = Color(0.10, 0.13, 0.14, 0.88)
		chip_style.border_color = relic.accent_color
		chip_style.set_border_width_all(2)
		chip_style.set_corner_radius_all(6)
		chip_style.content_margin_left = 6
		chip_style.content_margin_right = 6
		chip_style.content_margin_top = 3
		chip_style.content_margin_bottom = 3
		chip.add_theme_stylebox_override("panel", chip_style)

		var short_name: String = str(RELIC_CHIP_NAMES.get(relic.id, relic.display_name))
		var lbl := Label.new()
		lbl.text = "%s Lv%d" % [short_name, lv]
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_override("font", FONT_BOLD)
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", relic.accent_color.lightened(0.35))
		lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.08, 0.95))
		lbl.add_theme_constant_override("outline_size", 3)
		chip.add_child(lbl)

		relic_hud_bar.add_child(chip)

	relic_hud_bar.visible = any_active

func _on_shop_item_selected(item: ObstacleData) -> void:
	if coins < item.cost:
		status_label.text = "Koin tidak cukup untuk %s ($%d)!" % [item.display_name, item.cost]
		return

	shop_panel.visible = false
	_enter_build_mode(item)

func _on_cancel_build_button_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.04)
	_cancel_build_mode()

func _enter_build_mode(item: ObstacleData) -> void:
	_clear_selected_obstacle()
	selected_build_item = item
	build_mode = true
	player.is_building = true
	build_preview.activate(item)
	build_preview.update_cursor(get_global_mouse_position(), occupied_cells)
	build_hint_label.text = "Mode Pasang: %s ($%d) — Klik Kiri: Pasang | Klik Kanan / ESC: Batal" % [item.display_name, item.cost]
	build_hint_label.visible = true
	wave_preview_label.visible = false
	cancel_build_button.visible = true

func _cancel_build_mode() -> void:
	build_mode = false
	selected_build_item = null
	player.is_building = false
	build_preview.deactivate()
	build_hint_label.visible = false
	cancel_build_button.visible = false
	wave_preview_label.visible = game_started and not game_over and not wave_active

func _try_place_obstacle(world_pos: Vector2) -> void:
	if not build_mode or selected_build_item == null:
		return

	var cell: Vector2i = build_preview.world_to_cell(world_pos)
	var inside: bool = build_preview.is_cell_inside_arena(cell)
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

	var snapped_pos: Vector2 = build_preview.cell_to_world(cell)
	var placed_node: Node2D = null
	if selected_build_item.is_trap():
		var trap := trap_scene.instantiate() as Trap
		if trap == null:
			return
		trap.global_position = snapped_pos
		trap.setup(selected_build_item, cell)
		trap.destroyed.connect(_on_obstacle_destroyed)
		obstacles_container.add_child(trap)
		placed_node = trap
	else:
		var obstacle := obstacle_scene.instantiate() as Obstacle
		if obstacle == null:
			return
		obstacle.global_position = snapped_pos
		obstacle.setup(selected_build_item, cell, projectiles_container)
		obstacle.destroyed.connect(_on_obstacle_destroyed)
		obstacles_container.add_child(obstacle)
		obstacle.apply_relic_bonuses(
			float(_cached_relic_bonuses.get("turret_damage_mult", 1.0)),
			float(_cached_relic_bonuses.get("turret_fire_rate_mult", 1.0))
		)
		placed_node = obstacle

	coins -= selected_build_item.cost
	occupied_cells[cell] = placed_node
	AudioManager.play_sfx("build", 0.05)

	_update_hud()
	build_preview.update_cursor(world_pos, occupied_cells)

	if coins < selected_build_item.cost:
		status_label.text = "%s terpasang! Koin tersisa tidak cukup." % selected_build_item.display_name
		_cancel_build_mode()

func _on_obstacle_destroyed(grid_cell: Vector2i) -> void:
	occupied_cells.erase(grid_cell)
	if grid_cell == selected_obstacle_cell:
		_clear_selected_obstacle()
	if build_mode:
		build_preview.update_cursor(get_global_mouse_position(), occupied_cells)

# --- Seleksi, Repair, Upgrade & Jual Obstacle ---

func consume_arena_click(world_pos: Vector2) -> bool:
	if not game_started or game_over or build_mode or shop_panel.visible or base_upgrade_panel.visible:
		return false

	if not _has_alive_monster_near(world_pos, 36.0):
		if balai_kota.contains_world_point(world_pos):
			_open_base_upgrade_panel()
			AudioManager.play_sfx("ui_click", 0.04)
			return true
		var cell: Vector2i = build_preview.world_to_cell(world_pos)
		if _get_valid_obstacle_at(cell) != null:
			_select_obstacle_at(cell)
			return true

	var click_cell: Vector2i = build_preview.world_to_cell(world_pos)
	if selected_obstacle_cell != Vector2i(-1, -1) and not occupied_cells.has(click_cell):
		_clear_selected_obstacle()
		return false

	return false

func _has_alive_monster_near(world_pos: Vector2, radius: float) -> bool:
	var mobs := get_tree().get_nodes_in_group("monster")
	for m in mobs:
		if not is_instance_valid(m) or not (m is Node2D):
			continue
		if m.is_queued_for_deletion():
			continue
		if m is Mob and (m as Mob).is_dead:
			continue
		if (m as Node2D).global_position.distance_to(world_pos) <= radius:
			return true
	return false

func _get_valid_obstacle_at(cell: Vector2i) -> Node2D:
	if not occupied_cells.has(cell):
		return null
	var node := occupied_cells.get(cell) as Node2D
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		occupied_cells.erase(cell)
		return null
	return node

func _get_obstacle_info(node: Node2D) -> Dictionary:
	if is_instance_valid(node) and node.has_method("get_info_summary"):
		var raw: Variant = node.call("get_info_summary")
		if raw is Dictionary:
			return raw as Dictionary
	return {}

func _build_action_panel_key(info: Dictionary) -> String:
	return "%d|%d|%d|%d" % [
		int(info.get("hp", 0)),
		int(info.get("max_hp", 0)),
		int(info.get("level", 1)),
		coins,
	]

func _select_obstacle_at(cell: Vector2i) -> void:
	var node := _get_valid_obstacle_at(cell)
	if node == null:
		_clear_selected_obstacle()
		return
	selected_obstacle_cell = cell
	_refresh_obstacle_action_panel()

func _clear_selected_obstacle() -> void:
	selected_obstacle_cell = Vector2i(-1, -1)
	_last_action_panel_key = ""
	obstacle_action_panel.visible = false
	build_preview.clear_selection()

func _refresh_obstacle_action_panel() -> void:
	if selected_obstacle_cell == Vector2i(-1, -1):
		_clear_selected_obstacle()
		return

	var node := _get_valid_obstacle_at(selected_obstacle_cell)
	if node == null:
		_clear_selected_obstacle()
		return

	var info := _get_obstacle_info(node)
	if info.is_empty():
		_clear_selected_obstacle()
		return

	var obs_name: String = str(info.get("name", "Bangunan"))
	var level_val: int = int(info.get("level", 1))
	var hp_val: int = int(info.get("hp", 0))
	var max_hp_val: int = int(info.get("max_hp", 0))
	var dmg_val: int = int(info.get("damage", 0))
	var fire_rate_val: float = float(info.get("fire_rate", 0.0))
	var range_val: float = float(info.get("attack_range", 0.0))
	var is_blocking_val: bool = bool(info.get("is_blocking", false))
	var is_trap_val: bool = bool(info.get("is_trap", false))

	action_title_label.text = "%s (Lv %d)" % [obs_name, level_val]

	var stat_parts: Array[String] = []
	if is_trap_val:
		stat_parts.append("Jebakan")
		if dmg_val > 0:
			stat_parts.append("DMG: %d" % dmg_val)
		if fire_rate_val > 0.0:
			stat_parts.append("Rate: %.1f/dtk" % fire_rate_val)
	else:
		stat_parts.append("HP: %d/%d" % [hp_val, max_hp_val])
		if dmg_val > 0:
			stat_parts.append("DMG: %d" % dmg_val)
		if range_val > 0.0:
			stat_parts.append("Jangkauan: %d" % roundi(range_val))
		elif is_blocking_val:
			stat_parts.append("Penghalang")
	action_stats_label.text = " | ".join(stat_parts)

	var can_rep: bool = bool(info.get("can_repair", false))
	var rep_cost: int = int(info.get("repair_cost", 0))
	if not can_rep:
		repair_button.disabled = true
		repair_button.text = "-" if is_trap_val else "HP Penuh"
	else:
		repair_button.text = "Perbaiki ($%d)" % rep_cost
		repair_button.disabled = coins < rep_cost

	var can_upg: bool = bool(info.get("can_upgrade", false))
	var upg_cost: int = int(info.get("upgrade_cost", 0))
	if not can_upg:
		upgrade_button.disabled = true
		upgrade_button.text = "Maks Lv"
	else:
		upgrade_button.text = "Upgrade ($%d)" % upg_cost
		upgrade_button.disabled = coins < upg_cost

	var sell_val: int = int(info.get("sell_value", 0))
	sell_button.disabled = false
	sell_button.text = "Jual (+$%d)" % sell_val

	_last_action_panel_key = _build_action_panel_key(info)
	obstacle_action_panel.visible = true
	build_preview.set_selection(selected_obstacle_cell, range_val)

func _on_close_action_panel_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.04)
	_clear_selected_obstacle()

func _on_repair_obstacle_pressed() -> void:
	if not game_started or game_over or selected_obstacle_cell == Vector2i(-1, -1):
		return
	var node := _get_valid_obstacle_at(selected_obstacle_cell)
	if node == null:
		_clear_selected_obstacle()
		return
	if not node.has_method("can_repair") or not bool(node.call("can_repair")):
		_refresh_obstacle_action_panel()
		return

	var cost: int = int(node.call("get_repair_cost")) if node.has_method("get_repair_cost") else 0
	if coins < cost:
		status_label.text = "Koin tidak cukup untuk perbaikan ($%d)!" % cost
		_refresh_obstacle_action_panel()
		return

	coins -= cost
	if node.has_method("repair"):
		node.call("repair")
	var info := _get_obstacle_info(node)
	AudioManager.play_sfx("repair", 0.04)
	FloatingText.spawn(get_tree(), node.global_position, "Pulih!", Color(0.4, 0.95, 0.55), 16)
	status_label.text = "%s diperbaiki (-$%d)" % [str(info.get("name", "Bangunan")), cost]
	_update_hud()
	if shop_panel.visible:
		_refresh_shop_affordability()
	_refresh_obstacle_action_panel()

func _on_upgrade_obstacle_pressed() -> void:
	if not game_started or game_over or selected_obstacle_cell == Vector2i(-1, -1):
		return
	var node := _get_valid_obstacle_at(selected_obstacle_cell)
	if node == null:
		_clear_selected_obstacle()
		return
	if not node.has_method("can_upgrade") or not bool(node.call("can_upgrade")):
		_refresh_obstacle_action_panel()
		return

	var cost: int = int(node.call("get_upgrade_cost")) if node.has_method("get_upgrade_cost") else 0
	if coins < cost:
		status_label.text = "Koin tidak cukup untuk upgrade ($%d)!" % cost
		_refresh_obstacle_action_panel()
		return

	if node.has_method("upgrade") and bool(node.call("upgrade")):
		coins -= cost
		var info := _get_obstacle_info(node)
		var new_level: int = int(info.get("level", 1))
		AudioManager.play_sfx("upgrade", 0.04)
		FloatingText.spawn(get_tree(), node.global_position, "Lv %d!" % new_level, Color(0.45, 0.94, 1.0), 17)
		status_label.text = "%s di-upgrade ke Lv %d!" % [str(info.get("name", "Bangunan")), new_level]
		_update_hud()
		if shop_panel.visible:
			_refresh_shop_affordability()
		_refresh_obstacle_action_panel()

func _on_sell_obstacle_pressed() -> void:
	if not game_started or game_over or selected_obstacle_cell == Vector2i(-1, -1):
		return
	var cell := selected_obstacle_cell
	var node := _get_valid_obstacle_at(cell)
	if node == null:
		_clear_selected_obstacle()
		return

	var info := _get_obstacle_info(node)
	var obs_name: String = str(info.get("name", "Bangunan"))
	var sell_pos: Vector2 = node.global_position
	var refund: int = int(node.call("sell")) if node.has_method("sell") else 0
	coins += refund
	if occupied_cells.has(cell):
		occupied_cells.erase(cell)
	_clear_selected_obstacle()
	AudioManager.play_sfx("sell", 0.04)
	FloatingText.spawn(get_tree(), sell_pos, "+$%d" % refund, Color(1.0, 0.88, 0.3), 17)
	status_label.text = "%s dijual seharga +$%d" % [obs_name, refund]
	_update_hud()
	if shop_panel.visible:
		_refresh_shop_affordability()

func _on_markas_button_pressed() -> void:
	if not game_started or game_over:
		return
	AudioManager.play_sfx("ui_click", 0.04)
	if base_upgrade_panel.visible:
		_on_close_base_upgrade_pressed()
	else:
		_open_base_upgrade_panel()

func _open_base_upgrade_panel() -> void:
	if build_mode:
		_cancel_build_mode()
	shop_panel.visible = false
	_clear_selected_obstacle()
	base_upgrade_panel.visible = true
	player.is_building = true
	_refresh_base_upgrade_panel()

func _on_close_base_upgrade_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.04)
	base_upgrade_panel.visible = false
	if not build_mode and not shop_panel.visible:
		player.is_building = false

func _on_upgrade_base_pressed() -> void:
	if not game_started or game_over or base_level >= CityBase.MAX_LEVEL:
		return
	var cur_cfg: Dictionary = CityBase.get_level_config(base_level)
	var cost: int = int(cur_cfg.get("upgrade_cost", 0))
	if cost <= 0 or coins < cost:
		status_label.text = "Koin tidak cukup untuk Upgrade Base ($%d)!" % cost
		_refresh_base_upgrade_panel()
		return

	coins -= cost
	base_level += 1
	balai_kota.set_base_level(base_level, true)

	var new_cfg: Dictionary = CityBase.get_level_config(base_level)
	var relic_hp_bonus: int = int(_cached_relic_bonuses.get("base_max_hp_bonus", 0))
	max_base_hp = int(new_cfg.get("max_hp", 50)) + relic_hp_bonus
	base_hp = max_base_hp

	if auto_sync_player_with_base and player_level < base_level:
		player_level = base_level
		player.set_player_level(player_level, true)
		_refresh_coin_bonuses()

	if wave_active and not wave_paused and mobs_to_spawn > 0:
		var base_iv: float = MobCatalog.get_dynamic_spawn_interval(base_level)
		mob_timer.wait_time = clampf(base_iv * randf_range(0.80, 1.20), 0.45, 2.6)

	AudioManager.play_sfx("upgrade", 0.03)
	status_label.text = "Base ditingkatkan ke Lv.%d (%s)!" % [base_level, str(new_cfg.get("title", ""))]
	_update_hud()

func _on_upgrade_player_pressed() -> void:
	if not game_started or game_over or player_level >= Player.MAX_LEVEL:
		return
	if player_level >= base_level:
		status_label.text = "Upgrade Base ke Lv.%d terlebih dahulu!" % (player_level + 1)
		_refresh_base_upgrade_panel()
		return

	var cur_cfg: Dictionary = Player.get_level_config(player_level)
	var cost: int = int(cur_cfg.get("upgrade_cost", 0))
	if cost <= 0 or coins < cost:
		status_label.text = "Koin tidak cukup untuk Upgrade Kesatria ($%d)!" % cost
		_refresh_base_upgrade_panel()
		return

	coins -= cost
	player_level += 1
	player.set_player_level(player_level, true)
	_refresh_coin_bonuses()

	var new_cfg: Dictionary = Player.get_level_config(player_level)
	AudioManager.play_sfx("upgrade", 0.05)
	status_label.text = "Kesatria berevolusi ke Lv.%d (%s)!" % [player_level, str(new_cfg.get("title", ""))]
	_update_hud()

func _refresh_base_upgrade_panel() -> void:
	base_upgrade_coin_label.text = "Koin Anda: $%d" % coins

	var cur_b: Dictionary = CityBase.get_level_config(base_level)
	base_card_level_label.text = "Lv. %d / %d — %s" % [base_level, CityBase.MAX_LEVEL, str(cur_b.get("title", ""))]
	base_card_preview.texture = CityBase.load_base_texture(base_level)
	var relic_hp_bonus: int = int(_cached_relic_bonuses.get("base_max_hp_bonus", 0))
	var cur_max_hp: int = int(cur_b.get("max_hp", 50)) + relic_hp_bonus
	var cur_def: int = int(cur_b.get("defense", 0))
	var cur_reg: int = int(cur_b.get("wave_regen", 0))
	var cur_auto: int = int(cur_b.get("auto_damage", 0))
	var cur_rate: float = float(cur_b.get("auto_fire_rate", 0.0))

	if base_level >= CityBase.MAX_LEVEL:
		base_card_stats_label.text = "Max HP: %d (MAKS)\nDefense: %d  |  Regen/Wave: +%d\nMeriam Base: %d DMG (%.1f/dtk)" % [
			cur_max_hp, cur_def, cur_reg, cur_auto, cur_rate
		]
		base_card_upgrade_button.disabled = true
		base_card_upgrade_button.text = "MAX LEVEL"
	else:
		var nxt_b: Dictionary = CityBase.get_level_config(base_level + 1)
		var nxt_max_hp: int = int(nxt_b.get("max_hp", 50)) + relic_hp_bonus
		var nxt_def: int = int(nxt_b.get("defense", 0))
		var nxt_reg: int = int(nxt_b.get("wave_regen", 0))
		var nxt_auto: int = int(nxt_b.get("auto_damage", 0))
		var nxt_rate: float = float(nxt_b.get("auto_fire_rate", 0.0))
		var auto_line: String
		if nxt_auto <= 0:
			auto_line = "Pertahanan Otomatis: Terbuka Lv.6"
		elif cur_auto <= 0:
			auto_line = "Pertahanan Otomatis: AKTIF (%d DMG, %.1f/dtk)" % [nxt_auto, nxt_rate]
		else:
			auto_line = "Meriam Base: %d -> %d DMG (%.1f -> %.1f/dtk)" % [cur_auto, nxt_auto, cur_rate, nxt_rate]

		base_card_stats_label.text = "Max HP: %d -> %d (+Pulih Penuh)\nDefense: %d -> %d  |  Regen: +%d -> +%d\n%s" % [
			cur_max_hp, nxt_max_hp, cur_def, nxt_def, cur_reg, nxt_reg, auto_line
		]
		var cost: int = int(cur_b.get("upgrade_cost", 0))
		base_card_upgrade_button.text = "Upgrade Base ($%d)" % cost
		base_card_upgrade_button.disabled = coins < cost

	var cur_p: Dictionary = Player.get_level_config(player_level)
	player_card_level_label.text = "Lv. %d / %d — %s" % [player_level, Player.MAX_LEVEL, str(cur_p.get("title", ""))]
	player_card_preview.texture = Player.get_preview_frame(player_level)
	var cur_spd: int = roundi(float(cur_p.get("speed", 280.0)))
	var cur_dmg: int = int(cur_p.get("damage", 12))
	var cur_rad: int = roundi(float(cur_p.get("pickup_radius", 72.0)))

	if player_level >= Player.MAX_LEVEL:
		player_card_stats_label.text = "Kecepatan: %d (MAKS)\nSerangan: %d DMG\nRadius Koin: %d px" % [
			cur_spd, cur_dmg, cur_rad
		]
		player_card_upgrade_button.disabled = true
		player_card_upgrade_button.text = "MAX LEVEL"
	else:
		var nxt_p: Dictionary = Player.get_level_config(player_level + 1)
		var nxt_spd: int = roundi(float(nxt_p.get("speed", 280.0)))
		var nxt_dmg: int = int(nxt_p.get("damage", 12))
		var nxt_rad: int = roundi(float(nxt_p.get("pickup_radius", 72.0)))
		player_card_stats_label.text = "Kecepatan: %d -> %d\nSerangan: %d -> %d DMG\nRadius Koin: %d -> %d px" % [
			cur_spd, nxt_spd, cur_dmg, nxt_dmg, cur_rad, nxt_rad
		]
		var p_cost: int = int(cur_p.get("upgrade_cost", 0))
		if auto_sync_player_with_base:
			player_card_upgrade_button.disabled = true
			player_card_upgrade_button.text = "Auto-Sync Base"
		elif player_level >= base_level:
			player_card_upgrade_button.disabled = true
			player_card_upgrade_button.text = "Butuh Base Lv.%d" % (player_level + 1)
		else:
			player_card_upgrade_button.text = "Upgrade Kesatria ($%d)" % p_cost
			player_card_upgrade_button.disabled = coins < p_cost

func _update_hud() -> void:
	base_hp_bar.max_value = max_base_hp
	base_hp_bar.value = base_hp
	hp_label.text = "%d / %d HP" % [base_hp, max_base_hp]
	coin_label.text = "$%d" % coins
	wave_label.text = "Gelombang %d" % wave
	balai_kota.sync_hp(base_hp, max_base_hp)

	if base_level >= CityBase.MAX_LEVEL:
		markas_button.text = "Markas Lv.%d\nMAX LEVEL" % base_level
		markas_button.modulate = Color(1.0, 0.9, 0.5)
	else:
		var b_cfg: Dictionary = CityBase.get_level_config(base_level)
		var b_cost: int = int(b_cfg.get("upgrade_cost", 0))
		markas_button.text = "Upgrade Markas [E]\nLv.%d ($%d)" % [base_level, b_cost]
		markas_button.modulate = Color(1.0, 0.96, 0.6) if coins >= b_cost else Color.WHITE

	if base_upgrade_panel.visible:
		_refresh_base_upgrade_panel()
	if shop_panel.visible:
		_refresh_shop_affordability()
	if obstacle_action_panel.visible:
		_refresh_obstacle_action_panel()
