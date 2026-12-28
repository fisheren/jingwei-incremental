class_name SeaSegmentView
extends Node2D

const TEX_DEEP_SEA := preload("res://assets/sprites/environment/seg_deep_sea.png")
const TEX_SHOAL := preload("res://assets/sprites/environment/seg_shoal.png")
const TEX_REEF := preload("res://assets/sprites/environment/seg_reef.png")
const TEX_OASIS := preload("res://assets/sprites/environment/seg_oasis.png")

var segment_index: int = 0
var _current_phase: int = -1
var _bob_phase: float = 0.0

var _sprite: Sprite2D
var _building_sprite: Sprite2D
var _progress_bg: ColorRect
var _progress_fill: ColorRect
var _phase_label: Label


func _ready() -> void:
	_bob_phase = float(segment_index) * 0.65

	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture = TEX_DEEP_SEA
	add_child(_sprite)

	_building_sprite = Sprite2D.new()
	_building_sprite.position = Vector2(64.0, 62.0)
	_building_sprite.scale = Vector2(0.85, 0.85)
	_building_sprite.visible = false
	add_child(_building_sprite)

	_progress_bg = ColorRect.new()
	_progress_bg.position = Vector2(10.0, 290.0)
	_progress_bg.size = Vector2(108.0, 14.0)
	_progress_bg.color = Color(0.16, 0.13, 0.10, 0.82)
	add_child(_progress_bg)

	_progress_fill = ColorRect.new()
	_progress_fill.position = Vector2(12.0, 292.0)
	_progress_fill.size = Vector2(0.0, 10.0)
	_progress_fill.color = Color(0.95, 0.78, 0.34, 0.96)
	add_child(_progress_fill)

	_phase_label = Label.new()
	_phase_label.position = Vector2(0.0, 260.0)
	_phase_label.size = Vector2(128.0, 26.0)
	_phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_label.add_theme_font_size_override("font_size", 16)
	_phase_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86, 0.98))
	_phase_label.add_theme_color_override("font_outline_color", Color(0.16, 0.12, 0.09, 0.95))
	_phase_label.add_theme_constant_override("outline_size", 4)
	add_child(_phase_label)


func _process(delta: float) -> void:
	_bob_phase += delta * 2.1
	if _current_phase != GameEnums.SegmentPhase.OASIS:
		_sprite.position.y = sin(_bob_phase) * 2.5
	else:
		_sprite.position.y = lerpf(_sprite.position.y, 0.0, clampf(delta * 6.0, 0.0, 1.0))


func update_visual(current_fill: float, max_fill: float, phase: int, is_active: bool) -> void:
	var ratio: float = clampf(current_fill / max_fill, 0.0, 1.0) if max_fill > 0.0 else 1.0
	_progress_fill.size.x = 104.0 * ratio
	_progress_bg.visible = is_active or (ratio > 0.0 and ratio < 1.0)
	_progress_fill.visible = _progress_bg.visible
	_phase_label.visible = is_active
	if is_active:
		_phase_label.text = "%d%%" % int(roundf(ratio * 100.0))

	if phase != _current_phase:
		var was_initialized := _current_phase != -1
		_current_phase = phase
		match phase:
			GameEnums.SegmentPhase.DEEP_SEA:
				_sprite.texture = TEX_DEEP_SEA
			GameEnums.SegmentPhase.SHOAL:
				_sprite.texture = TEX_SHOAL
			GameEnums.SegmentPhase.REEF:
				_sprite.texture = TEX_REEF
			GameEnums.SegmentPhase.OASIS:
				_sprite.texture = TEX_OASIS
		if was_initialized:
			_play_phase_pop()


func set_building(building: BuildingData, animate: bool = false) -> void:
	if building == null or building.sprite_texture == null:
		_building_sprite.visible = false
		return
	_building_sprite.texture = building.sprite_texture
	_building_sprite.visible = true
	if animate:
		_building_sprite.scale = Vector2(0.1, 0.1)
		var tween := create_tween()
		tween.tween_property(_building_sprite, "scale", Vector2(0.88, 0.88), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_impact_wobble() -> void:
	var tween := create_tween()
	tween.tween_property(_sprite, "scale", Vector2(1.02, 0.97), 0.06)
	tween.tween_property(_sprite, "scale", Vector2.ONE, 0.14).set_ease(Tween.EASE_OUT)


func _play_phase_pop() -> void:
	var tween := create_tween()
	_sprite.scale = Vector2(1.08, 0.92)
	tween.tween_property(_sprite, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func get_drop_anchor_global() -> Vector2:
	return global_position + Vector2(64.0, 100.0)


func get_supply_anchor_global() -> Vector2:
	return global_position + Vector2(64.0, 48.0)
