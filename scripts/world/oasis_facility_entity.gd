class_name OasisFacilityEntity
extends Node2D

const TEX_FRUIT := preload("res://assets/sprites/buildings/spirit_fruit.png")

var building_data: BuildingData
var segment_index: int = 0
var sea_world: Node2D

var _sprite: Sprite2D
var _syn_badge: Label
var _fire_timer: float = 1.8
var _fruit_timer: float = 3.0
var _fruits: Array[Sprite2D] = []
var _is_launching: bool = false


func _ready() -> void:
	_sprite = Sprite2D.new()
	if building_data != null:
		if building_data.anim_sheet != null and building_data.anim_hframes > 1:
			_sprite.texture = building_data.anim_sheet
			_sprite.hframes = building_data.anim_hframes
			_sprite.frame = 0
		else:
			_sprite.texture = building_data.sprite_texture
	_sprite.scale = Vector2(0.95, 0.95)
	add_child(_sprite)

	_syn_badge = Label.new()
	_syn_badge.position = Vector2(-46.0, -76.0)
	_syn_badge.size = Vector2(92.0, 20.0)
	_syn_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_syn_badge.add_theme_font_size_override("font_size", 12)
	_syn_badge.add_theme_color_override("font_color", Color(1.0, 0.90, 0.44, 1.0))
	_syn_badge.add_theme_color_override("font_outline_color", Color(0.20, 0.13, 0.06, 0.95))
	_syn_badge.add_theme_constant_override("outline_size", 3)
	add_child(_syn_badge)

	refresh_synergy_badge()
	EventBus.building_purchased.connect(func(_id: StringName, _c: int, _s: int) -> void: refresh_synergy_badge())
	EventBus.relics_changed.connect(refresh_synergy_badge)


func play_spawn_pop() -> void:
	_sprite.scale = Vector2(0.1, 0.1)
	var tw := create_tween()
	tw.tween_property(_sprite, "scale", Vector2(0.95, 0.95), 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func refresh_synergy_badge() -> void:
	if building_data == null:
		return
	var mult := GameState.get_facility_synergy_mult(segment_index, building_data)
	_syn_badge.visible = mult > 1.05
	if _syn_badge.visible:
		_syn_badge.text = "协同 ×%.1f" % mult


func _process(delta: float) -> void:
	if building_data == null or sea_world == null:
		return

	var syn_mult := GameState.get_facility_synergy_mult(segment_index, building_data)

	if building_data.effect_type == GameEnums.BuildingEffectType.CATAPULT:
		_fire_timer -= delta * syn_mult
		if _fire_timer <= 0.0 and not _is_launching:
			_fire_timer = 3.2
			_fire_catapult()
	elif building_data.effect_type == GameEnums.BuildingEffectType.ORCHARD:
		_fruit_timer -= delta * syn_mult
		if _fruit_timer <= 0.0 and _fruits.size() < 3:
			_fruit_timer = 4.2
			_spawn_fruit()
		_check_fruit_hover_harvest()


func _fire_catapult() -> void:
	_is_launching = true
	if building_data.anim_sheet != null and building_data.anim_hframes > 1:
		var tw := create_tween()
		tw.tween_callback(func() -> void: _sprite.frame = 1)
		tw.tween_interval(0.08)
		tw.tween_callback(func() -> void:
			_sprite.frame = 2
			_launch_catapult_boulder()
		)
		tw.tween_interval(0.14)
		tw.tween_callback(func() -> void: _sprite.frame = 3)
		tw.tween_interval(0.14)
		tw.tween_callback(func() -> void:
			_sprite.frame = 0
			_is_launching = false
		)
	else:
		_launch_catapult_boulder()
		_is_launching = false


func _launch_catapult_boulder() -> void:
	var mat := GameState.get_equipped_material()
	var mat_fill := mat.base_fill_amount if mat != null else 2.0
	var mat_wp := mat.willpower_per_fill if mat != null else 1.0
	var syn_mult := GameState.get_facility_synergy_mult(segment_index, building_data)
	var fill_amt := mat_fill * building_data.effect_value * syn_mult
	var wp_gain := fill_amt * mat_wp * EconomyCalculator.get_multiplicative_bonus(
		GameEnums.StatType.WILLPOWER_MULT,
		GameState.upgrade_levels,
		ContentRegistry.get_all_upgrades()
	)
	var drop_pos: Vector2 = sea_world.get_active_segment_drop_pos() + Vector2(randf_range(-34.0, 34.0), randf_range(-6.0, 8.0))
	sea_world.spawn_falling_stone(
		global_position + Vector2(18.0, -34.0),
		drop_pos,
		mat.sprite_texture if mat != null else null,
		fill_amt,
		wp_gain,
		0.55
	)


func _spawn_fruit() -> void:
	var sp := Sprite2D.new()
	sp.texture = TEX_FRUIT
	sp.position = Vector2(randf_range(-32.0, 32.0), randf_range(-42.0, -8.0))
	sp.scale = Vector2(0.1, 0.1)
	add_child(sp)
	_fruits.append(sp)
	var tw := create_tween()
	tw.tween_property(sp, "scale", Vector2(0.75, 0.75), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _check_fruit_hover_harvest() -> void:
	if _fruits.is_empty():
		return
	var mouse_pos := get_global_mouse_position()
	for i in range(_fruits.size() - 1, -1, -1):
		var f := _fruits[i]
		if not is_instance_valid(f):
			_fruits.remove_at(i)
			continue
		if mouse_pos.distance_to(f.global_position) <= 38.0:
			_fruits.remove_at(i)
			var syn_mult := GameState.get_facility_synergy_mult(segment_index, building_data)
			var wp_gain := maxf(building_data.effect_value, GameState.get_recent_willpower_per_sec() * 2.5) * syn_mult
			GameState.grant_bonus_willpower(wp_gain)
			var tw := f.create_tween().set_parallel(true)
			tw.tween_property(f, "position:y", f.position.y - 36.0, 0.28).set_ease(Tween.EASE_OUT)
			tw.tween_property(f, "scale", Vector2(1.2, 1.2), 0.28)
			tw.tween_property(f, "modulate:a", 0.0, 0.28)
			tw.chain().tween_callback(f.queue_free)
