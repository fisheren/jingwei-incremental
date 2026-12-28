class_name SeaWorld
extends Node2D

const TEX_DEEP_SEA := preload("res://assets/sprites/environment/sea_deep_seamless.png")
const TEX_LAND_SOIL := preload("res://assets/sprites/environment/land_soil_seamless.png")
const TEX_GRASS_TOP := preload("res://assets/sprites/environment/land_grass_top.png")
const SHADER_UNDERWATER := preload("res://assets/shaders/underwater_sway.gdshader")
const SHADER_GRASS_BREEZE := preload("res://assets/shaders/grass_breeze.gdshader")
const TEX_SEA_OVERLAY := preload("res://assets/sprites/environment/sea_water_overlay.png")
const TEX_CLOUD := preload("res://assets/sprites/environment/cloud_drift.png")
const TEX_RIPPLE := preload("res://assets/sprites/effects/ripple.png")
const TEX_PEAK := preload("res://assets/sprites/materials/mat_taihang_peak.png")

const SEA_START_X := 390.0
const SEA_TOP_Y := 600.0
const SEA_BOTTOM_Y := 1080.0
const SEGMENT_WIDTH := 128.0
const VIEWPORT_WIDTH := 1920.0
const VIEWPORT_HEIGHT := 1080.0
const CLICK_COOLDOWN_SEC := 0.18
const CAMERA_PAN_SPEED := 720.0
const HF_STEP_PX := 14.0
const HF_MAX_SLOPE := 0.044 # Natural angle-of-repose per 14px column (~38 deg)

var _sky_layer: CanvasLayer
var _sky_rect: TextureRect
var _camera: Camera2D
var _clouds_container: Node2D
var _deep_sea_sprite: Sprite2D
var _land_polygon: Polygon2D
var _slope_rim: Line2D
var _grass_strip: Sprite2D
var _grass_mat: ShaderMaterial
var _buildings_container: Node2D
var _treasures_container: Node2D
var _sea_overlay_sprite: Sprite2D
var _mountain_sprite: Sprite2D
var _boss_container: Node2D
var _stones_container: Node2D
var _birds_container: Node2D
var _events_container: Node2D
var _effects_container: Node2D

var _clouds: Array[Dictionary] = []
var _treasure_views: Dictionary = {} # int segment -> SeabedTreasureView
var _spawned_bird_counts: Dictionary = {} # StringName -> int
var _active_boss_node: BossEntity = null
var _wave_time: float = 0.0
var _click_cooldown: float = 0.0
var _event_timer: float = 15.0
var _barrage_shot_timer: float = 0.0
var _wind_fx_timer: float = 0.0

var _fx_accum_timer: float = 0.0
var _fx_pending_fill: float = 0.0
var _fx_pending_wp: float = 0.0
var _fx_pending_crit: bool = false
var _fx_pending_pos: Vector2 = Vector2.ZERO
var _fx_pending_count: int = 0

var _world_width: float = VIEWPORT_WIDTH
var _target_cam_x: float = VIEWPORT_WIDTH * 0.5
var _display_progress: float = 0.0
var _grass_growth_px: float = 0.0
var _is_dragging_cam: bool = false
var _last_drag_screen_x: float = 0.0

# 1D heightfield (0.0 = seabed, 1.0 = full reclaimed land surface) for real granular stone piling & avalanching!
var _hf_start_x: float = 220.0
var _hf_cols: int = 0
var _hf: PackedFloat32Array = PackedFloat32Array()
var _hf_noise: PackedFloat32Array = PackedFloat32Array()
var _hf_dirty: bool = true


func _ready() -> void:
	_build_layers()
	_spawn_drifting_clouds()
	_connect_events()
	_rebuild_world_from_state()


func _build_layers() -> void:
	_sky_layer = CanvasLayer.new()
	_sky_layer.layer = -10
	add_child(_sky_layer)

	_sky_rect = TextureRect.new()
	_sky_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sky_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sky_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky_layer.add_child(_sky_rect)

	_camera = Camera2D.new()
	_camera.position = Vector2(VIEWPORT_WIDTH * 0.5, VIEWPORT_HEIGHT * 0.5)
	_camera.enabled = true
	add_child(_camera)

	_clouds_container = Node2D.new()
	add_child(_clouds_container)

	# 1. Continuous deep seamless ocean (480px deep, tucked cleanly behind West Mountain!)
	_deep_sea_sprite = Sprite2D.new()
	_deep_sea_sprite.centered = false
	_deep_sea_sprite.texture = TEX_DEEP_SEA
	_deep_sea_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_deep_sea_sprite.region_enabled = true
	_deep_sea_sprite.position = Vector2(180.0, SEA_TOP_Y)
	var sea_mat := ShaderMaterial.new()
	sea_mat.shader = SHADER_UNDERWATER
	_deep_sea_sprite.material = sea_mat
	add_child(_deep_sea_sprite)

	# 2. Continuous organic rising landmass (Polygon2D with seamless soil texture)
	_land_polygon = Polygon2D.new()
	_land_polygon.texture = TEX_LAND_SOIL
	_land_polygon.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(_land_polygon)

	# 2b. Fine hand-inked sepia outline along the advancing slope edge (matches watercolor line art)
	_slope_rim = Line2D.new()
	_slope_rim.width = 2.8
	_slope_rim.default_color = Color(0.28, 0.21, 0.16, 0.62)
	_slope_rim.antialiased = true
	_slope_rim.joint_mode = Line2D.LINE_JOINT_ROUND
	_slope_rim.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_slope_rim.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(_slope_rim)

	# 3. Continuous seamless grass top strip with gradual organic sprouting shader
	_grass_strip = Sprite2D.new()
	_grass_strip.centered = false
	_grass_strip.texture = TEX_GRASS_TOP
	_grass_strip.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_grass_strip.region_enabled = true
	_grass_strip.position = Vector2(SEA_START_X - 24.0, SEA_TOP_Y - 40.0)
	_grass_mat = ShaderMaterial.new()
	_grass_mat.shader = SHADER_GRASS_BREEZE
	_grass_mat.set_shader_parameter("tex_width_px", float(TEX_GRASS_TOP.get_width()))
	_grass_strip.material = _grass_mat
	add_child(_grass_strip)

	# 4. Oasis buildings & Seabed treasures containers
	_treasures_container = Node2D.new()
	add_child(_treasures_container)

	_buildings_container = Node2D.new()
	add_child(_buildings_container)

	# 5. Overlay disabled because sea_deep_seamless.png renders clean hand-painted waves
	_sea_overlay_sprite = Sprite2D.new()
	_sea_overlay_sprite.visible = false
	add_child(_sea_overlay_sprite)

	# 6. West Mountain cliff on the left
	_mountain_sprite = Sprite2D.new()
	_mountain_sprite.centered = false
	_mountain_sprite.position = Vector2(-20.0, 260.0)
	_mountain_sprite.scale = Vector2(1.04, 1.08)
	add_child(_mountain_sprite)

	_boss_container = Node2D.new()
	add_child(_boss_container)

	_stones_container = Node2D.new()
	add_child(_stones_container)

	_birds_container = Node2D.new()
	add_child(_birds_container)

	_events_container = Node2D.new()
	add_child(_events_container)

	_effects_container = Node2D.new()
	add_child(_effects_container)


func _spawn_drifting_clouds() -> void:
	var presets := [
		{"pos": Vector2(480.0, 170.0), "speed": 14.0, "scale": 1.15, "alpha": 0.65},
		{"pos": Vector2(1150.0, 130.0), "speed": 10.0, "scale": 0.92, "alpha": 0.55},
		{"pos": Vector2(1820.0, 215.0), "speed": 18.0, "scale": 1.05, "alpha": 0.50},
		{"pos": Vector2(2520.0, 160.0), "speed": 12.0, "scale": 1.10, "alpha": 0.58},
		{"pos": Vector2(3150.0, 200.0), "speed": 15.0, "scale": 0.95, "alpha": 0.52},
	]
	for p in presets:
		var sp := Sprite2D.new()
		sp.texture = TEX_CLOUD
		sp.position = p["pos"]
		sp.scale = Vector2.ONE * float(p["scale"])
		sp.modulate.a = float(p["alpha"])
		_clouds_container.add_child(sp)
		_clouds.append({"node": sp, "speed": float(p["speed"])})


func _connect_events() -> void:
	EventBus.state_loaded.connect(_rebuild_world_from_state)
	EventBus.stage_changed.connect(func(_id: StringName) -> void: _rebuild_stage_visuals())
	EventBus.segment_updated.connect(_on_segment_updated)
	EventBus.bird_purchased.connect(_on_bird_purchased)
	EventBus.building_purchased.connect(_on_building_purchased)
	EventBus.stone_dropped.connect(_on_stone_dropped)
	EventBus.boss_spawned.connect(_on_boss_spawned)
	EventBus.boss_damaged.connect(_on_boss_damaged)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.skill_activated.connect(_on_skill_activated)
	EventBus.thunder_struck.connect(_on_thunder_struck)
	EventBus.pangu_combo_triggered.connect(_on_pangu_combo)
	EventBus.treasure_claimed.connect(_on_treasure_claimed)


func _process(delta: float) -> void:
	_wave_time += delta
	_update_camera(delta)
	_update_smooth_terrain(delta)

	for c in _clouds:
		var sp: Sprite2D = c["node"]
		sp.position.x += float(c["speed"]) * delta
		if sp.position.x > _world_width + 220.0:
			sp.position.x = -200.0

	_sea_overlay_sprite.visible = false

	if _click_cooldown > 0.0:
		_click_cooldown -= delta

	# Active Skill 1: 万石齐发 continuous stone barrage!
	if GameState.barrage_time_left > 0.0:
		_barrage_shot_timer -= delta
		if _barrage_shot_timer <= 0.0:
			_barrage_shot_timer = 0.13
			_fire_barrage_stone()

	# Active Skill 3: 借东风 wind streaks!
	if GameState.east_wind_time_left > 0.0:
		_wind_fx_timer -= delta
		if _wind_fx_timer <= 0.0:
			_wind_fx_timer = 0.16
			_spawn_wind_streak()

	# Flush aggregated splash / floating-number effects cleanly (max ~6/sec so screen stays crisp!)
	_fx_accum_timer += delta
	if _fx_pending_count > 0 and _fx_accum_timer >= 0.16:
		_flush_pending_fx()

	if not GameState.is_stage_completed and not GameState.has_active_boss() and _events_container.get_child_count() == 0:
		_event_timer -= delta
		if _event_timer <= 0.0:
			_spawn_random_sea_event()
			_event_timer = randf_range(26.0, 42.0)


func _calc_target_continuous_progress() -> float:
	var count := GameState.segment_fills.size()
	if count == 0:
		return 0.0
	var total := 0.0
	for i in range(count):
		var max_val := GameState.get_segment_max_fill(i)
		if max_val > 0.0:
			total += clampf(GameState.segment_fills[i] / max_val, 0.0, 1.0)
	return total


func _update_smooth_terrain(delta: float) -> void:
	var target := _calc_target_continuous_progress()
	var prev_display := _display_progress
	if absf(_display_progress - target) > 0.0005:
		_display_progress = lerpf(_display_progress, target, clampf(delta * 5.0, 0.0, 1.0))
		if absf(_display_progress - target) <= 0.0005:
			_display_progress = target

	# Synchronize heightfield volume smoothly with GameState progress (handles Boss pushback & overflow)
	if _hf_cols > 0:
		var target_vol := _calc_target_hf_volume(_display_progress)
		var cur_vol := _calc_current_hf_volume()
		var vol_diff := target_vol - cur_vol
		if absf(vol_diff) > 0.02:
			if vol_diff > 0.0:
				# Deposit gentle grains near the active slope shoulder when catching up
				var pour_x := get_active_segment_drop_pos().x + randf_range(-28.0, 28.0)
				_deposit_grain_at_x(pour_x, vol_diff * clampf(delta * 7.5, 0.08, 0.55))
			else:
				# Boss tidal erosion washes material off the active slope face!
				_erode_front_slope(-vol_diff * clampf(delta * 6.0, 0.1, 0.5))

		# Run cellular angle-of-repose avalanche passes so stones visibly tumble & settle down the slope!
		if _relax_heightfield_avalanche(4):
			_hf_dirty = true

	if _hf_dirty or absf(_display_progress - prev_display) > 0.0005:
		_hf_dirty = false
		_rebuild_landmass_mesh()

	# Grass & wildflowers sprout gradually behind stabilized reclaimed land (h >= 0.96)
	var crest_x := _find_reclaimed_crest_x()
	var target_grass_px := maxf(0.0, crest_x - (SEA_START_X - 24.0) + 8.0) if crest_x > SEA_START_X else 0.0

	if _grass_growth_px < target_grass_px:
		_grass_growth_px = minf(target_grass_px, _grass_growth_px + maxf(42.0, (target_grass_px - _grass_growth_px) * 0.45) * delta)
	elif _grass_growth_px > target_grass_px:
		_grass_growth_px = lerpf(_grass_growth_px, target_grass_px, clampf(delta * 4.0, 0.0, 1.0))

	# Keep calm deep sea world-locked across the ocean expanse
	_deep_sea_sprite.position.x = 180.0
	_deep_sea_sprite.region_rect = Rect2(0.0, 0.0, _world_width + 1400.0, SEA_BOTTOM_Y - SEA_TOP_Y)

	_grass_strip.visible = _grass_growth_px > 4.0
	if _grass_strip.visible:
		var region_w := maxf(240.0, _grass_growth_px + 60.0)
		_grass_strip.region_rect = Rect2(0.0, 0.0, region_w, float(TEX_GRASS_TOP.get_height()))
		_grass_mat.set_shader_parameter("strip_width_px", region_w)
		_grass_mat.set_shader_parameter("growth_px", _grass_growth_px)


func _init_heightfield_from_progress(prog: float) -> void:
	_hf_start_x = 220.0
	_hf_cols = maxi(20, int(ceilf((_world_width + 200.0 - _hf_start_x) / HF_STEP_PX)))
	_hf.resize(_hf_cols)
	_hf_noise.resize(_hf_cols)
	for i in range(_hf_cols):
		var wx := _hf_start_x + float(i) * HF_STEP_PX
		# Subtle deterministic rocky micro-texture per world column (anchored in world space, never slides!)
		_hf_noise[i] = sin(wx * 0.031) * 0.018 + cos(wx * 0.073) * 0.010
		_hf[i] = 0.0

	var base_cliff_cols := int(ceilf((SEA_START_X - _hf_start_x) / HF_STEP_PX))
	for i in range(mini(base_cliff_cols, _hf_cols)):
		_hf[i] = 1.0

	var total_vol := _calc_target_hf_volume(prog)
	var cur := _calc_current_hf_volume()
	if total_vol > cur:
		var remaining := total_vol - cur
		var col := base_cliff_cols
		while remaining > 0.0 and col < _hf_cols:
			var add := minf(1.0, remaining)
			_hf[col] = add
			remaining -= add
			col += 1
	# Settle into a natural angle-of-repose slope immediately on load
	_relax_heightfield_avalanche(60)
	_hf_dirty = true


func _calc_target_hf_volume(prog: float) -> float:
	var base_cliff_cols := (SEA_START_X - _hf_start_x) / HF_STEP_PX
	var sea_cols_per_seg := SEGMENT_WIDTH / HF_STEP_PX
	return base_cliff_cols + maxf(0.0, prog) * sea_cols_per_seg


func _calc_current_hf_volume() -> float:
	var sum := 0.0
	for i in range(_hf_cols):
		sum += _hf[i]
	return sum


func _deposit_grain_at_x(world_x: float, volume: float) -> void:
	if _hf_cols == 0 or volume <= 0.0:
		return
	var center := clampi(int(roundf((world_x - _hf_start_x) / HF_STEP_PX)), 2, _hf_cols - 3)
	# Spread localized impact mound across 5 neighboring columns (Gaussian-like pebble pile)
	var weights: Array[float] = [0.12, 0.22, 0.32, 0.22, 0.12]
	var overflow := 0.0
	for k in range(-2, 3):
		var ci := clampi(center + k, 0, _hf_cols - 1)
		var added: float = volume * weights[k + 2]
		_hf[ci] += added
		if _hf[ci] > 1.0:
			overflow += _hf[ci] - 1.0
			_hf[ci] = 1.0
	# Roll any excess above surface height slightly seaward so stones spill over the edge naturally
	var c_push := center + 1
	while overflow > 0.001 and c_push < _hf_cols:
		var space := maxf(0.0, 1.0 - _hf[c_push])
		var take := minf(space, overflow)
		_hf[c_push] += take
		overflow -= take
		c_push += 1
	_hf_dirty = true


func _erode_front_slope(volume: float) -> void:
	if _hf_cols == 0 or volume <= 0.0:
		return
	var base_cliff_cols := int(ceilf((SEA_START_X - _hf_start_x) / HF_STEP_PX))
	var rem := volume
	for i in range(_hf_cols - 1, base_cliff_cols, -1):
		if _hf[i] > 0.02:
			var take := minf(_hf[i] * 0.28, rem)
			_hf[i] -= take
			rem -= take
			if rem <= 0.001:
				break
	_hf_dirty = true


func _relax_heightfield_avalanche(iterations: int) -> bool:
	var changed := false
	var base_cliff_cols := int(ceilf((SEA_START_X - _hf_start_x) / HF_STEP_PX))
	for _it in range(iterations):
		for i in range(maxi(1, base_cliff_cols - 1), _hf_cols - 1):
			# Local rockiness varies repose slightly per world column for organic ledges
			var local_repose := HF_MAX_SLOPE + _hf_noise[i] * 0.35
			var diff := _hf[i] - _hf[i + 1]
			if diff > local_repose:
				var transfer := (diff - local_repose) * 0.42
				_hf[i] -= transfer
				_hf[i + 1] += transfer
				changed = true
			elif -diff > local_repose * 1.15 and i >= base_cliff_cols:
				# Prevent unnatural backwards overhangs if a stone landed far ahead on the slope
				var back_t := (-diff - local_repose * 1.15) * 0.38
				_hf[i + 1] -= back_t
				_hf[i] += back_t
				changed = true
	return changed


func _find_reclaimed_crest_x() -> float:
	var crest_x := _hf_start_x
	for i in range(_hf_cols):
		if _hf[i] >= 0.94:
			crest_x = _hf_start_x + float(i) * HF_STEP_PX
		elif _hf[i] < 0.70:
			break
	return crest_x


func _update_camera(delta: float) -> void:
	var pan_dir := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		pan_dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		pan_dir += 1.0
	if pan_dir != 0.0:
		_target_cam_x += pan_dir * CAMERA_PAN_SPEED * delta

	var vp_w := get_viewport_rect().size.x
	var half_vp := maxf(VIEWPORT_WIDTH * 0.5, vp_w * 0.5)
	var min_cam := half_vp
	var max_cam := maxf(min_cam, _world_width - half_vp)
	_target_cam_x = clampf(_target_cam_x, min_cam, max_cam)
	_camera.position.x = lerpf(_camera.position.x, _target_cam_x, clampf(delta * 8.5, 0.0, 1.0))


func focus_camera_on_frontier() -> void:
	var frontier_x := get_active_segment_drop_pos().x
	_target_cam_x = frontier_x + 140.0


func _get_reclaimed_shore_x() -> float:
	return SEA_START_X + maxf(0.0, _display_progress) * SEGMENT_WIDTH


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_is_dragging_cam = event.pressed
			_last_drag_screen_x = event.position.x
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_target_cam_x += 180.0
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_target_cam_x -= 180.0
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_RIGHT and event.pressed:
			_target_cam_x += 140.0
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_LEFT and event.pressed:
			_target_cam_x -= 140.0
			return
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var click_pos := get_global_mouse_position()
			for child in _events_container.get_children():
				if child is SeaEventEntity and child.try_hit(click_pos):
					_spawn_click_ring(click_pos)
					return
			if _click_cooldown > 0.0:
				return
			_click_cooldown = CLICK_COOLDOWN_SEC
			_spawn_click_ring(click_pos)
			GameState.register_manual_click(click_pos)
			_trigger_manual_click_drop(click_pos)
	elif event is InputEventMouseMotion and _is_dragging_cam:
		var dx: float = event.position.x - _last_drag_screen_x
		_last_drag_screen_x = event.position.x
		_target_cam_x -= dx * 1.4
	elif event is InputEventPanGesture:
		_target_cam_x += event.delta.x * 38.0


func _spawn_click_ring(pos: Vector2) -> void:
	var ring := Sprite2D.new()
	ring.texture = TEX_RIPPLE
	ring.global_position = pos
	ring.scale = Vector2(0.2, 0.2)
	ring.modulate = Color(1.0, 0.92, 0.62, 0.85)
	_effects_container.add_child(ring)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(0.85, 0.85), 0.32).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, 0.32)
	tw.chain().tween_callback(ring.queue_free)


func _spawn_random_sea_event() -> void:
	var evt := SeaEventEntity.new()
	var frontier_x := get_active_segment_drop_pos().x
	if randf() < 0.60:
		evt.kind = SeaEventEntity.EventKind.SEA_PEARL
		evt.clicks_needed = 1
		evt.global_position = Vector2(clampf(frontier_x + randf_range(120.0, 420.0), 620.0, _world_width - 140.0), randf_range(440.0, 560.0))
	else:
		evt.kind = SeaEventEntity.EventKind.TIDAL_WAVE
		evt.clicks_needed = 4
		evt.global_position = Vector2(clampf(frontier_x + 170.0, 560.0, _world_width - 140.0), SEA_TOP_Y + 46.0)
	_events_container.add_child(evt)


func _trigger_manual_click_drop(click_pos: Vector2) -> void:
	var mat := GameState.get_equipped_material()
	var result := EconomyCalculator.calc_click_drop(
		mat,
		GameState.get_current_stage(),
		GameState.upgrade_levels,
		ContentRegistry.get_all_upgrades(),
		GameState.is_frenzy_active()
	)
	var drop_target := get_active_segment_drop_pos() + Vector2(randf_range(-28.0, 28.0), randf_range(-8.0, 8.0))
	var start_pos := Vector2(clampf(click_pos.x, 300.0, _world_width - 40.0), minf(click_pos.y, drop_target.y - 190.0))
	spawn_falling_stone(
		start_pos,
		drop_target,
		mat.sprite_texture if mat else null,
		float(result["fill_amount"]),
		float(result["willpower_gain"]),
		0.28
	)


func _rebuild_world_from_state() -> void:
	_rebuild_stage_visuals()
	_rebuild_birds()
	_sync_boss_from_state()


func _rebuild_stage_visuals() -> void:
	var stage := GameState.get_current_stage()
	if stage != null:
		if stage.sky_texture != null:
			_sky_rect.texture = stage.sky_texture
		if stage.mountain_texture != null:
			_mountain_sprite.texture = stage.mountain_texture

	var count := maxi(1, GameState.segment_fills.size())
	_world_width = maxf(VIEWPORT_WIDTH, SEA_START_X + float(count) * SEGMENT_WIDTH + 320.0)
	_deep_sea_sprite.region_rect = Rect2(0.0, 0.0, _world_width + 1400.0, SEA_BOTTOM_Y - SEA_TOP_Y)

	_display_progress = _calc_target_continuous_progress()
	_init_heightfield_from_progress(_display_progress)
	var crest_x := _find_reclaimed_crest_x()
	_grass_growth_px = maxf(0.0, crest_x - (SEA_START_X - 24.0) + 8.0) if crest_x > SEA_START_X else 0.0
	_rebuild_landmass_mesh()
	_rebuild_treasures()
	_rebuild_buildings()
	focus_camera_on_frontier()


func _rebuild_landmass_mesh() -> void:
	if _hf_cols == 0:
		_land_polygon.polygon = PackedVector2Array()
		_slope_rim.points = PackedVector2Array()
		_grass_strip.visible = false
		return

	var surface_y := SEA_TOP_Y + 22.0
	var seabed_y := SEA_BOTTOM_Y - 6.0

	# Find furthest active toe column where height > 0.005
	var toe_col := 2
	for i in range(_hf_cols - 1, 1, -1):
		if _hf[i] > 0.005:
			toe_col = mini(_hf_cols - 1, i + 1)
			break

	var pts := PackedVector2Array()
	var rim_pts := PackedVector2Array()
	pts.append(Vector2(_hf_start_x, SEA_BOTTOM_Y))

	var crest_col := 0
	for i in range(toe_col + 1):
		var wx := _hf_start_x + float(i) * HF_STEP_PX
		var h_val := clampf(_hf[i], 0.0, 1.0)
		if h_val >= 0.94:
			crest_col = i
		# World-anchored micro-relief so terrain texture never slides rigidly!
		var relief := _hf_noise[i] * 140.0 * sin(clampf(h_val, 0.0, 1.0) * PI)
		var wy := clampf(lerpf(seabed_y, surface_y, h_val) + relief, surface_y - 3.0, seabed_y)
		var pt := Vector2(wx, wy)
		pts.append(pt)
		if i >= maxi(0, crest_col - 1) and h_val < 0.985:
			rim_pts.append(pt)

	var toe_x := _hf_start_x + float(toe_col) * HF_STEP_PX
	pts.append(Vector2(toe_x, SEA_BOTTOM_Y))

	_land_polygon.polygon = pts
	_slope_rim.points = rim_pts


func _rebuild_treasures() -> void:
	for child in _treasures_container.get_children():
		child.queue_free()
	_treasure_views.clear()
	for node in GameState.SEABED_NODES:
		var seg := int(node["segment"])
		if bool(GameState.claimed_treasures.get(seg, false)):
			continue
		var tv := SeabedTreasureView.new()
		tv.segment_index = seg
		tv.kind = str(node["kind"])
		tv.display_name = str(node["name"])
		var tx := SEA_START_X + (float(seg) + 0.5) * SEGMENT_WIDTH
		var ty := (SEA_TOP_Y + 34.0) if tv.kind == "vortex" else (SEA_BOTTOM_Y - 76.0)
		tv.position = Vector2(tx, ty)
		_treasures_container.add_child(tv)
		_treasure_views[seg] = tv


func _on_treasure_claimed(seg_idx: int, _kind: String) -> void:
	if _treasure_views.has(seg_idx):
		var tv: SeabedTreasureView = _treasure_views[seg_idx]
		_treasure_views.erase(seg_idx)
		if is_instance_valid(tv):
			tv.play_claim_and_free()


func _on_skill_activated(skill_id: StringName) -> void:
	if skill_id == &"mountain":
		_drop_giant_taihang_mountain()


func _fire_barrage_stone() -> void:
	var mat := GameState.get_equipped_material()
	var result := EconomyCalculator.calc_click_drop(
		mat,
		GameState.get_current_stage(),
		GameState.upgrade_levels,
		ContentRegistry.get_all_upgrades(),
		GameState.is_frenzy_active()
	)
	var drop_target := get_active_segment_drop_pos() + Vector2(randf_range(-56.0, 56.0), randf_range(-8.0, 10.0))
	var start_pos := Vector2(drop_target.x - randf_range(260.0, 440.0), randf_range(160.0, 340.0))
	spawn_falling_stone(
		start_pos,
		drop_target,
		mat.sprite_texture if mat != null else null,
		float(result["fill_amount"]) * 1.4,
		float(result["willpower_gain"]) * 1.4,
		0.32
	)


func _drop_giant_taihang_mountain() -> void:
	var mat := GameState.get_equipped_material()
	var result := EconomyCalculator.calc_click_drop(
		mat,
		GameState.get_current_stage(),
		GameState.upgrade_levels,
		ContentRegistry.get_all_upgrades(),
		GameState.is_frenzy_active()
	)
	var target := get_active_segment_drop_pos()
	var peak := Sprite2D.new()
	peak.texture = TEX_PEAK
	peak.scale = Vector2(2.6, 2.6)
	peak.global_position = Vector2(target.x, target.y - 520.0)
	_effects_container.add_child(peak)
	var tw := peak.create_tween()
	tw.tween_property(peak, "global_position", target, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		GameState.apply_drop(float(result["fill_amount"]) * 40.0, float(result["willpower_gain"]) * 40.0, target, true)
		_spawn_click_ring(target)
		var fade := peak.create_tween().set_parallel(true)
		fade.tween_property(peak, "scale", Vector2(3.2, 1.2), 0.30)
		fade.tween_property(peak, "modulate:a", 0.0, 0.32)
		fade.chain().tween_callback(peak.queue_free)
	)


func _spawn_wind_streak() -> void:
	var line := Line2D.new()
	line.width = 4.0
	line.default_color = Color(0.76, 0.96, 0.94, 0.65)
	var start_x := _camera.position.x - 980.0
	var y := randf_range(180.0, 560.0)
	line.points = PackedVector2Array([Vector2(start_x, y), Vector2(start_x + 180.0, y)])
	_effects_container.add_child(line)
	var tw := line.create_tween().set_parallel(true)
	tw.tween_property(line, "position:x", 1800.0, 0.55)
	tw.tween_property(line, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(line.queue_free)


func _on_thunder_struck(world_pos: Vector2, _bonus_fill: float) -> void:
	var bolt := Line2D.new()
	bolt.width = 6.0
	bolt.default_color = Color(1.0, 0.94, 0.56, 0.95)
	var pts := PackedVector2Array()
	var top_y := 80.0
	for k in range(7):
		var u := float(k) / 6.0
		var jx := randf_range(-24.0, 24.0) if (k > 0 and k < 6) else 0.0
		pts.append(Vector2(world_pos.x + jx, lerpf(top_y, world_pos.y, u)))
	bolt.points = pts
	_effects_container.add_child(bolt)
	var tw := bolt.create_tween()
	tw.tween_property(bolt, "modulate:a", 0.0, 0.28)
	tw.tween_callback(bolt.queue_free)


func _on_pangu_combo(_world_pos: Vector2) -> void:
	for _i in range(6):
		_fire_barrage_stone()


func _rebuild_buildings() -> void:
	for child in _buildings_container.get_children():
		child.queue_free()
	for p in GameState.placed_buildings:
		var seg_idx := int(p["segment"])
		var b := ContentRegistry.get_building(StringName(p["building_id"]))
		if b != null:
			_spawn_building_sprite(b, seg_idx, false)


func _spawn_building_sprite(b: BuildingData, seg_idx: int, animate: bool) -> void:
	var fac := OasisFacilityEntity.new()
	fac.building_data = b
	fac.segment_index = seg_idx
	fac.sea_world = self
	fac.position = Vector2(SEA_START_X + (float(seg_idx) + 0.5) * SEGMENT_WIDTH, SEA_TOP_Y - 12.0)
	_buildings_container.add_child(fac)
	if animate:
		fac.play_spawn_pop()


func _rebuild_birds() -> void:
	for child in _birds_container.get_children():
		child.queue_free()
	_spawned_bird_counts.clear()

	for b: BirdData in ContentRegistry.get_all_birds():
		var target_count := GameState.get_bird_count(b.id)
		_spawned_bird_counts[b.id] = 0
		for _i in range(target_count):
			_spawn_bird(b)


func _spawn_bird(bird_data: BirdData) -> void:
	var bird := BirdEntity.new()
	bird.bird_data = bird_data
	bird.sea_world = self
	bird.global_position = get_supply_pick_pos() + Vector2(randf_range(-40.0, 90.0), randf_range(-120.0, 40.0))
	_birds_container.add_child(bird)
	_spawned_bird_counts[bird_data.id] = int(_spawned_bird_counts.get(bird_data.id, 0)) + 1


func _sync_boss_from_state() -> void:
	if _active_boss_node != null and is_instance_valid(_active_boss_node):
		_active_boss_node.queue_free()
		_active_boss_node = null
	if GameState.has_active_boss():
		_on_boss_spawned(GameState.active_boss)


func _on_boss_spawned(boss_data: Dictionary) -> void:
	if _active_boss_node != null and is_instance_valid(_active_boss_node):
		_active_boss_node.queue_free()
	_active_boss_node = BossEntity.new()
	var shore_x := _get_reclaimed_shore_x()
	_active_boss_node.global_position = Vector2(clampf(shore_x + 170.0, 620.0, _world_width - 140.0), SEA_TOP_Y + 34.0)
	_boss_container.add_child(_active_boss_node)
	_active_boss_node.setup(boss_data)
	focus_camera_on_frontier()


func _on_boss_damaged(current_hp: float, max_hp: float) -> void:
	if _active_boss_node != null and is_instance_valid(_active_boss_node):
		_active_boss_node.update_hp(current_hp, max_hp)
		_active_boss_node.play_hit_flash()


func _on_boss_defeated(_boss_name: String, _essence_reward: int) -> void:
	if _active_boss_node != null and is_instance_valid(_active_boss_node):
		var node := _active_boss_node
		_active_boss_node = null
		var tw := node.create_tween().set_parallel(true)
		tw.tween_property(node, "modulate:a", 0.0, 0.45)
		tw.tween_property(node, "scale", Vector2(1.4, 0.2), 0.45)
		tw.chain().tween_callback(node.queue_free)
	_rebuild_landmass_mesh()


func _on_bird_purchased(bird_id: StringName, new_count: int) -> void:
	var bird_data := ContentRegistry.get_bird(bird_id)
	if bird_data == null:
		return
	var current_spawned := int(_spawned_bird_counts.get(bird_id, 0))
	while current_spawned < new_count:
		_spawn_bird(bird_data)
		current_spawned += 1


func _on_building_purchased(building_id: StringName, _new_count: int, placed_segment: int) -> void:
	var b := ContentRegistry.get_building(building_id)
	if b != null and b.sprite_texture != null:
		_spawn_building_sprite(b, placed_segment, true)


func _on_segment_updated(_segment_index: int, _current_fill: float, _max_fill: float, _phase: int) -> void:
	_rebuild_landmass_mesh()
	var frontier_x := get_active_segment_drop_pos().x
	if frontier_x > _camera.position.x + 320.0:
		focus_camera_on_frontier()


func _on_stone_dropped(segment_index: int, fill_amount: float, willpower_gain: float, world_pos: Vector2, is_crit: bool) -> void:
	# Physically deposit a localized mound right where the stone splashed down!
	if not GameState.has_active_boss() and _hf_cols > 0:
		var seg_max := maxf(1.0, GameState.get_segment_max_fill(segment_index))
		var grain_vol := clampf((fill_amount / seg_max) * (SEGMENT_WIDTH / HF_STEP_PX), 0.06, 2.5)
		_deposit_grain_at_x(world_pos.x, grain_vol)

	_fx_pending_fill += fill_amount
	_fx_pending_wp += willpower_gain
	_fx_pending_crit = _fx_pending_crit or is_crit
	_fx_pending_pos = world_pos
	_fx_pending_count += 1
	if _fx_accum_timer >= 0.16:
		_flush_pending_fx()


func _flush_pending_fx() -> void:
	_fx_accum_timer = 0.0
	var fx := SplashEffect.new()
	fx.global_position = _fx_pending_pos + Vector2(randf_range(-52.0, 52.0), randf_range(-16.0, 12.0))
	fx.fill_amount = _fx_pending_fill
	fx.willpower_gain = _fx_pending_wp
	fx.is_crit = _fx_pending_crit
	_effects_container.add_child(fx)
	_fx_pending_fill = 0.0
	_fx_pending_wp = 0.0
	_fx_pending_crit = false
	_fx_pending_count = 0


func spawn_falling_stone(
	start_pos: Vector2,
	target_pos: Vector2,
	tex: Texture2D,
	fill_amount: float,
	willpower_gain: float,
	duration_sec: float
) -> void:
	var stone := FallingStone.new()
	stone.start_pos = start_pos
	stone.target_pos = target_pos
	stone.material_texture = tex
	stone.fill_amount = fill_amount
	stone.willpower_gain = willpower_gain
	stone.duration_sec = duration_sec
	_stones_container.add_child(stone)


func get_mountain_pick_pos() -> Vector2:
	return Vector2(290.0, 620.0)


func get_supply_pick_pos() -> Vector2:
	var post_seg := GameState.get_furthest_post_segment()
	if post_seg >= 0:
		return Vector2(SEA_START_X + (float(post_seg) + 0.5) * SEGMENT_WIDTH, SEA_TOP_Y - 26.0)
	return get_mountain_pick_pos()


func get_active_segment_drop_pos() -> Vector2:
	if _active_boss_node != null and is_instance_valid(_active_boss_node):
		return _active_boss_node.global_position + Vector2(0.0, 10.0)
	var crest_x := _find_reclaimed_crest_x()
	var drop_x := clampf(crest_x + randf_range(18.0, 96.0), SEA_START_X + 20.0, _world_width - 80.0)
	return Vector2(drop_x, SEA_TOP_Y + 26.0)
