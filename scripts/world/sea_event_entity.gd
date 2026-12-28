class_name SeaEventEntity
extends Node2D

enum EventKind {
	SEA_PEARL,
	TIDAL_WAVE,
}

const TEX_PEARL := preload("res://assets/sprites/events/evt_sea_pearl.png")
const TEX_WAVE_SHEET := preload("res://assets/sprites/events/evt_tidal_wave_sheet.png")
const TEX_SPLASH := preload("res://assets/sprites/effects/splash.png")
const TEX_RIPPLE := preload("res://assets/sprites/effects/ripple.png")
const WAVE_HFRAMES := 6

var kind: EventKind = EventKind.SEA_PEARL
var clicks_needed: int = 1
var lifetime_sec: float = 16.0

var _clicks_done: int = 0
var _age: float = 0.0
var _base_pos: Vector2
var _current_wave_height: float = 0.1
var _target_wave_height: float = 1.0
var _sprite: Sprite2D
var _ripple_ring: Sprite2D
var _particles: CPUParticles2D
var _hint_label: Label
var _is_closing: bool = false


func _ready() -> void:
	_base_pos = global_position

	_ripple_ring = Sprite2D.new()
	_ripple_ring.texture = TEX_RIPPLE
	_ripple_ring.position = Vector2(0.0, 24.0)
	_ripple_ring.scale = Vector2(1.9, 1.1) if kind == EventKind.TIDAL_WAVE else Vector2(0.75, 0.75)
	_ripple_ring.modulate = Color(0.82, 0.96, 1.0, 0.85) if kind == EventKind.TIDAL_WAVE else Color(1.0, 0.94, 0.72, 0.75)
	add_child(_ripple_ring)

	_sprite = Sprite2D.new()
	if kind == EventKind.TIDAL_WAVE:
		# 6-frame hand-drawn tidal wave animation (swell -> peak -> crash -> subside!)
		_sprite.texture = TEX_WAVE_SHEET
		_sprite.hframes = WAVE_HFRAMES
		_sprite.frame = 0
		_sprite.centered = false
		_sprite.offset = Vector2(-130.0, -210.0)
		_sprite.scale = Vector2(1.35, 1.35)
		_current_wave_height = 1.0
		_target_wave_height = 1.0
	else:
		_sprite.texture = TEX_PEARL
		_sprite.scale = Vector2(0.1, 0.1)
		var pop := create_tween()
		pop.tween_property(_sprite, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	add_child(_sprite)

	_build_particles()

	_hint_label = Label.new()
	_hint_label.position = Vector2(-110.0, -228.0 if kind == EventKind.TIDAL_WAVE else -82.0)
	_hint_label.size = Vector2(220.0, 28.0)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 17)
	_hint_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.65, 1.0))
	_hint_label.add_theme_color_override("font_outline_color", Color(0.16, 0.11, 0.08, 0.95))
	_hint_label.add_theme_constant_override("outline_size", 4)
	add_child(_hint_label)
	_refresh_hint()


func _build_particles() -> void:
	_particles = CPUParticles2D.new()
	if kind == EventKind.TIDAL_WAVE:
		_particles.texture = TEX_SPLASH
		_particles.position = Vector2(-15.0, -110.0)
		_particles.amount = 18
		_particles.lifetime = 0.95
		_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_particles.emission_rect_extents = Vector2(95.0, 26.0)
		_particles.direction = Vector2(-0.75, -0.55)
		_particles.spread = 48.0
		_particles.gravity = Vector2(0.0, 190.0)
		_particles.initial_velocity_min = 60.0
		_particles.initial_velocity_max = 135.0
		_particles.scale_amount_min = 0.09
		_particles.scale_amount_max = 0.20
		_particles.color = Color(0.88, 0.97, 1.0, 0.82)
	else:
		_particles.position = Vector2(0.0, 4.0)
		_particles.amount = 14
		_particles.lifetime = 1.2
		_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		_particles.emission_sphere_radius = 34.0
		_particles.direction = Vector2(0.0, -1.0)
		_particles.spread = 40.0
		_particles.gravity = Vector2(0.0, -12.0)
		_particles.initial_velocity_min = 12.0
		_particles.initial_velocity_max = 32.0
		_particles.scale_amount_min = 3.0
		_particles.scale_amount_max = 6.0
		_particles.color = Color(1.0, 0.92, 0.56, 0.9)
	add_child(_particles)


func _process(delta: float) -> void:
	if _is_closing:
		return
	_age += delta

	if kind == EventKind.TIDAL_WAVE:
		# Drive the 6-frame hand-drawn wave sequence smoothly across its lifecycle (swell -> peak -> crash -> calm)
		var life_t := clampf(_age / lifetime_sec, 0.0, 1.0)
		var hp_ratio := clampf(1.0 - float(_clicks_done) / float(maxi(1, clicks_needed)), 0.0, 1.0)
		# Natural wave progression through frames 0..5 (staying longer near peak frames 1..3 so player can click!)
		var frame_idx := 0
		if life_t < 0.08:
			frame_idx = 0
		elif life_t < 0.18:
			frame_idx = 1
		elif life_t < 0.56:
			# Oscillate gently between towering peak (2) and crashing crest (3) while player fights it
			frame_idx = 2 if int(floorf(_age * 2.2)) % 2 == 0 else 3
		elif life_t < 0.78:
			frame_idx = 3
		elif life_t < 0.92:
			frame_idx = 4
		else:
			frame_idx = 5
		_sprite.frame = frame_idx

		_target_wave_height = 0.45 + 0.55 * hp_ratio
		_current_wave_height = lerpf(_current_wave_height, _target_wave_height, clampf(delta * 5.0, 0.0, 1.0))

		var surge := sin(_age * 2.6)
		global_position.x = _base_pos.x - _age * 10.0 + surge * 10.0
		_sprite.scale = Vector2(1.35, 1.35 * _current_wave_height)
		_particles.position.y = -130.0 * _current_wave_height
		_hint_label.position.y = -245.0 * maxf(0.55, _current_wave_height)
		_ripple_ring.scale = Vector2(1.75 + (1.0 - _current_wave_height) * 0.55, 1.05)
	else:
		global_position.y = _base_pos.y + sin(_age * 3.0) * 9.0
		global_position.x -= delta * 22.0
		_ripple_ring.scale = Vector2(0.70 + sin(_age * 2.6) * 0.14, 0.70 + sin(_age * 2.6) * 0.14)

	if _age >= lifetime_sec:
		_subside_and_free()


func try_hit(world_click: Vector2) -> bool:
	if _is_closing:
		return false
	var hit_center := global_position + (Vector2(0.0, -90.0 * _current_wave_height) if kind == EventKind.TIDAL_WAVE else Vector2.ZERO)
	var radius := 64.0 if kind == EventKind.SEA_PEARL else 145.0
	if world_click.distance_to(hit_center) > radius:
		return false

	_clicks_done += 1
	_spawn_hit_burst()

	var punch := create_tween()
	_sprite.modulate = Color(1.35, 1.35, 1.35, 1.0)
	punch.tween_property(_sprite, "modulate", Color.WHITE, 0.16)

	if _clicks_done >= clicks_needed:
		_claim_reward()
		_subside_and_free()
	else:
		_refresh_hint()
	return true


func _spawn_hit_burst() -> void:
	var burst := Sprite2D.new()
	burst.texture = TEX_SPLASH
	burst.global_position = global_position + Vector2(randf_range(-40.0, 40.0), -80.0 * _current_wave_height)
	burst.scale = Vector2(0.40, 0.40)
	get_parent().add_child(burst)
	var tw := burst.create_tween().set_parallel(true)
	tw.tween_property(burst, "scale", Vector2(1.15, 1.15), 0.34).set_ease(Tween.EASE_OUT)
	tw.tween_property(burst, "position:y", burst.global_position.y - 46.0, 0.34)
	tw.tween_property(burst, "modulate:a", 0.0, 0.36)
	tw.chain().tween_callback(burst.queue_free)


func _subside_and_free() -> void:
	_is_closing = true
	_particles.emitting = false
	var fade := create_tween().set_parallel(true)
	if kind == EventKind.TIDAL_WAVE:
		# Crash smoothly from high to flat sea level!
		fade.tween_property(_sprite, "scale:y", 0.02, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fade.tween_property(_sprite, "scale:x", 1.32, 0.45).set_ease(Tween.EASE_OUT)
		fade.tween_property(self, "modulate:a", 0.0, 0.48)
	else:
		fade.tween_property(self, "modulate:a", 0.0, 0.30)
		fade.tween_property(_sprite, "scale", Vector2(0.2, 0.2), 0.30)
	fade.chain().tween_callback(queue_free)


func _refresh_hint() -> void:
	if kind == EventKind.SEA_PEARL:
		_hint_label.text = "点击拾取 · 东海遗珠"
	else:
		_hint_label.text = "点击镇海 (%d/%d)" % [_clicks_done, clicks_needed]


func _claim_reward() -> void:
	var stage := GameState.get_current_stage()
	var stage_mult := stage.willpower_stage_mult if stage != null else 1.0
	var base_bonus := maxf(25.0, GameState.get_recent_willpower_per_sec() * 14.0) * stage_mult
	if kind == EventKind.SEA_PEARL:
		GameState.grant_bonus_willpower(base_bonus)
		GameState.trigger_frenzy(12.0)
	else:
		var big_bonus := base_bonus * 2.2
		GameState.grant_bonus_willpower(
			big_bonus,
			"镇海成功！",
			"平息东海怒涛，额外获得 +%s 愿力！" % NumberFormatter.format_number(big_bonus)
		)
