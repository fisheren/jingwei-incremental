class_name BirdEntity
extends Node2D

var bird_data: BirdData
var sea_world: Node2D

var _state: GameEnums.BirdState = GameEnums.BirdState.FLY_TO_MOUNTAIN
var _state_timer: float = 0.0
var _flap_phase: float = 0.0
var _anim_accum: float = 0.0
var _altitude_offset: float = 0.0
var _carried_material: MaterialData

# Bezier flight interpolation
var _flight_start: Vector2
var _flight_ctrl: Vector2
var _flight_end: Vector2
var _flight_duration: float = 1.0
var _flight_elapsed: float = 0.0
var _facing_x: float = 1.0
var _target_facing_x: float = 1.0

var _visual_root: Node2D
var _body_sprite: Sprite2D
var _beak_material_sprite: Sprite2D
var _trail: Line2D
var _trail_points: Array[Vector2] = []


func _ready() -> void:
	_flap_phase = randf() * TAU
	_altitude_offset = randf_range(-95.0, 45.0)

	_trail = Line2D.new()
	_trail.top_level = true
	_trail.width = 4.0
	_trail.default_color = Color(1.0, 0.96, 0.84, 0.45)
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.96, 0.84, 0.0))
	grad.set_color(1, Color(1.0, 0.94, 0.72, 0.48))
	_trail.gradient = grad
	add_child(_trail)

	_visual_root = Node2D.new()
	add_child(_visual_root)

	_body_sprite = Sprite2D.new()
	if bird_data != null:
		if bird_data.anim_sheet != null and bird_data.anim_hframes > 1:
			_body_sprite.texture = bird_data.anim_sheet
			_body_sprite.hframes = bird_data.anim_hframes
			_body_sprite.frame = randi() % bird_data.anim_hframes
		elif bird_data.sprite_texture != null:
			_body_sprite.texture = bird_data.sprite_texture
			_body_sprite.hframes = 1
	_body_sprite.scale = Vector2(0.82, 0.82)
	_visual_root.add_child(_body_sprite)

	_beak_material_sprite = Sprite2D.new()
	if bird_data != null:
		_beak_material_sprite.position = bird_data.beak_offset * 0.82
	_beak_material_sprite.scale = Vector2(0.55, 0.55)
	_beak_material_sprite.visible = false
	_visual_root.add_child(_beak_material_sprite)

	_begin_flight_to_mountain()


func _process(delta: float) -> void:
	if bird_data == null or sea_world == null:
		return

	var speed_mult := GameState.get_bird_speed_mult()
	var frenzy := GameState.is_frenzy_active()

	# Frame-by-frame wing-flapping animation when a spritesheet is configured
	if bird_data.anim_sheet != null and bird_data.anim_hframes > 1:
		var fps := maxf(1.0, bird_data.anim_fps) * (1.28 if frenzy else 1.0)
		_anim_accum += delta * fps
		if _anim_accum >= 1.0:
			var step := int(floorf(_anim_accum))
			_anim_accum -= float(step)
			_body_sprite.frame = (_body_sprite.frame + step) % bird_data.anim_hframes

	# Rhythmic wing-flap breathing + smooth facing turn
	_flap_phase += delta * (5.6 if frenzy else 4.2)
	var flap_sin := sin(_flap_phase)
	_facing_x = lerpf(_facing_x, _target_facing_x, clampf(delta * 10.0, 0.0, 1.0))
	if absf(_facing_x) < 0.08:
		_facing_x = 0.08 * signf(_target_facing_x)

	var squash_amp := 0.025 if (bird_data.anim_sheet != null and bird_data.anim_hframes > 1) else 0.065
	_visual_root.scale = Vector2(_facing_x, 1.0 + flap_sin * squash_amp)
	_visual_root.position.y = flap_sin * 6.5

	# Update golden/ink trail
	_trail.width = 7.0 if frenzy else 3.5
	_trail.modulate = Color(1.0, 0.86, 0.36, 0.85) if frenzy else Color(1.0, 0.97, 0.88, 0.55)
	_trail_points.append(global_position + Vector2(0.0, _visual_root.position.y))
	if _trail_points.size() > (18 if frenzy else 11):
		_trail_points.pop_front()
	_trail.points = PackedVector2Array(_trail_points)

	match _state:
		GameEnums.BirdState.FLY_TO_MOUNTAIN:
			if _step_bezier_flight(delta * speed_mult):
				_state = GameEnums.BirdState.PICK_STONE
				_state_timer = 0.14
				_play_peck_tween()
		GameEnums.BirdState.PICK_STONE:
			_state_timer -= delta
			_visual_root.rotation = lerpf(_visual_root.rotation, 0.16 * _target_facing_x, delta * 12.0)
			if _state_timer <= 0.0:
				_carried_material = GameState.get_equipped_material()
				if _carried_material != null:
					_beak_material_sprite.texture = _carried_material.sprite_texture
					_beak_material_sprite.visible = true
				_begin_flight_to_sea()
		GameEnums.BirdState.FLY_TO_SEA:
			if _step_bezier_flight(delta * speed_mult):
				_state = GameEnums.BirdState.DROP_STONE
				_state_timer = 0.10
				_release_stone(sea_world.get_active_segment_drop_pos())
		GameEnums.BirdState.DROP_STONE:
			_state_timer -= delta
			_visual_root.rotation = lerpf(_visual_root.rotation, -0.18 * _target_facing_x, delta * 12.0)
			if _state_timer <= 0.0:
				_begin_flight_to_mountain()


func _begin_flight_to_mountain() -> void:
	_state = GameEnums.BirdState.FLY_TO_MOUNTAIN
	_flight_start = global_position
	var pick_base: Vector2 = sea_world.get_supply_pick_pos()
	_flight_end = pick_base + Vector2(randf_range(-18.0, 18.0), randf_range(-14.0, 10.0))
	var mid := (_flight_start + _flight_end) * 0.5
	var arc_lift := clampf(_flight_start.distance_to(_flight_end) * 0.28, 70.0, 210.0)
	_flight_ctrl = Vector2(mid.x, minf(_flight_start.y, _flight_end.y) - arc_lift + _altitude_offset * 0.35)
	_flight_duration = maxf(0.45, _flight_start.distance_to(_flight_end) / maxf(80.0, bird_data.base_speed_px_per_sec))
	_flight_elapsed = 0.0
	_target_facing_x = -1.0 if _flight_end.x < _flight_start.x else 1.0


func _begin_flight_to_sea() -> void:
	_state = GameEnums.BirdState.FLY_TO_SEA
	_flight_start = global_position
	var drop_anchor: Vector2 = sea_world.get_active_segment_drop_pos()
	_flight_end = Vector2(drop_anchor.x + randf_range(-24.0, 24.0), drop_anchor.y - 165.0 + _altitude_offset * 0.55)
	var mid := (_flight_start + _flight_end) * 0.5
	var arc_lift := clampf(_flight_start.distance_to(_flight_end) * 0.32, 95.0, 250.0)
	_flight_ctrl = Vector2(mid.x, minf(_flight_start.y, _flight_end.y) - arc_lift)
	_flight_duration = maxf(0.45, _flight_start.distance_to(_flight_end) / maxf(80.0, bird_data.base_speed_px_per_sec))
	_flight_elapsed = 0.0
	_target_facing_x = 1.0 if _flight_end.x >= _flight_start.x else -1.0


func _step_bezier_flight(scaled_delta: float) -> bool:
	_flight_elapsed += scaled_delta
	var t := clampf(_flight_elapsed / _flight_duration, 0.0, 1.0)
	# Smooth ease-in-out cubic blend so departures & arrivals feel natural
	var eased := t * t * (3.0 - 2.0 * t)
	var one_minus := 1.0 - eased
	var next_pos := (one_minus * one_minus) * _flight_start + (2.0 * one_minus * eased) * _flight_ctrl + (eased * eased) * _flight_end
	var vel := next_pos - global_position
	global_position = next_pos

	if vel.length_squared() > 0.2:
		var pitch := clampf(vel.y / maxf(1.0, absf(vel.x)), -0.32, 0.32)
		_visual_root.rotation = lerpf(_visual_root.rotation, pitch * signf(_target_facing_x) * 0.55, 0.22)

	return t >= 1.0


func _play_peck_tween() -> void:
	var tween := create_tween()
	tween.tween_property(_body_sprite, "position:y", 8.0, 0.07).set_ease(Tween.EASE_OUT)
	tween.tween_property(_body_sprite, "position:y", 0.0, 0.07).set_ease(Tween.EASE_IN)


func _release_stone(drop_anchor: Vector2) -> void:
	_beak_material_sprite.visible = false
	var mat := _carried_material if _carried_material != null else GameState.get_equipped_material()
	var result := EconomyCalculator.calc_bird_drop(
		bird_data,
		mat,
		GameState.get_current_stage(),
		GameState.upgrade_levels,
		ContentRegistry.get_all_upgrades(),
		GameState.is_frenzy_active()
	)
	var launch_pos := _beak_material_sprite.global_position
	var jitter_target := drop_anchor + Vector2(randf_range(-24.0, 24.0), randf_range(-6.0, 8.0))
	sea_world.spawn_falling_stone(
		launch_pos,
		jitter_target,
		mat.sprite_texture if mat else null,
		float(result["fill_amount"]),
		float(result["willpower_gain"]),
		0.34
	)
