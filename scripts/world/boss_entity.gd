class_name BossEntity
extends Node2D

const TEX_RIPPLE := preload("res://assets/sprites/effects/ripple.png")
const TEX_SPLASH := preload("res://assets/sprites/effects/splash.png")

var _sprite: Sprite2D
var _particles: CPUParticles2D
var _name_label: Label
var _hp_bg: ColorRect
var _hp_fill: ColorRect
var _hp_text: Label
var _skill_bg: ColorRect
var _skill_fill: ColorRect
var _skill_label: Label

var _base_pos: Vector2
var _age: float = 0.0
var _max_hp: float = 100.0
var _hframes: int = 1
var _fps: float = 4.5
var _anim_accum: float = 0.0


func _ready() -> void:
	_base_pos = global_position

	var ripple := Sprite2D.new()
	ripple.texture = TEX_RIPPLE
	ripple.position = Vector2(0.0, 92.0)
	ripple.scale = Vector2(1.85, 1.35)
	ripple.modulate = Color(0.75, 0.94, 1.0, 0.85)
	add_child(ripple)

	_sprite = Sprite2D.new()
	add_child(_sprite)

	_particles = CPUParticles2D.new()
	_particles.texture = TEX_SPLASH
	_particles.position = Vector2(0.0, 76.0)
	_particles.amount = 18
	_particles.lifetime = 1.0
	_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_particles.emission_rect_extents = Vector2(92.0, 14.0)
	_particles.direction = Vector2(-0.35, -1.0)
	_particles.spread = 58.0
	_particles.gravity = Vector2(0.0, 145.0)
	_particles.initial_velocity_min = 45.0
	_particles.initial_velocity_max = 110.0
	_particles.scale_amount_min = 0.08
	_particles.scale_amount_max = 0.18
	_particles.color = Color(0.88, 0.97, 1.0, 0.72)
	add_child(_particles)

	var ui_root := Node2D.new()
	ui_root.z_index = 25
	add_child(ui_root)

	_name_label = Label.new()
	_name_label.position = Vector2(-150.0, -184.0)
	_name_label.size = Vector2(300.0, 30.0)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.add_theme_font_size_override("font_size", 22)
	_name_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 1.0))
	_name_label.add_theme_color_override("font_outline_color", Color(0.18, 0.08, 0.06, 0.96))
	_name_label.add_theme_constant_override("outline_size", 5)
	ui_root.add_child(_name_label)

	_hp_bg = ColorRect.new()
	_hp_bg.position = Vector2(-110.0, -150.0)
	_hp_bg.size = Vector2(220.0, 18.0)
	_hp_bg.color = Color(0.14, 0.09, 0.08, 0.88)
	ui_root.add_child(_hp_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.position = Vector2(-107.0, -147.0)
	_hp_fill.size = Vector2(214.0, 12.0)
	_hp_fill.color = Color(0.86, 0.28, 0.22, 0.96)
	ui_root.add_child(_hp_fill)

	_hp_text = Label.new()
	_hp_text.position = Vector2(-110.0, -130.0)
	_hp_text.size = Vector2(220.0, 20.0)
	_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_text.add_theme_font_size_override("font_size", 13)
	_hp_text.add_theme_color_override("font_color", Color(0.98, 0.95, 0.88, 0.96))
	_hp_text.add_theme_color_override("font_outline_color", Color(0.14, 0.10, 0.08, 0.92))
	_hp_text.add_theme_constant_override("outline_size", 3)
	ui_root.add_child(_hp_text)

	# Skill charge bar right below HP
	_skill_bg = ColorRect.new()
	_skill_bg.position = Vector2(-95.0, -106.0)
	_skill_bg.size = Vector2(190.0, 10.0)
	_skill_bg.color = Color(0.12, 0.16, 0.20, 0.85)
	ui_root.add_child(_skill_bg)

	_skill_fill = ColorRect.new()
	_skill_fill.position = Vector2(-93.0, -104.0)
	_skill_fill.size = Vector2(0.0, 6.0)
	_skill_fill.color = Color(0.42, 0.82, 0.96, 0.96)
	ui_root.add_child(_skill_fill)

	_skill_label = Label.new()
	_skill_label.position = Vector2(-110.0, -94.0)
	_skill_label.size = Vector2(220.0, 18.0)
	_skill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skill_label.add_theme_font_size_override("font_size", 12)
	_skill_label.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0, 0.96))
	_skill_label.add_theme_color_override("font_outline_color", Color(0.10, 0.14, 0.18, 0.92))
	_skill_label.add_theme_constant_override("outline_size", 3)
	ui_root.add_child(_skill_label)

	EventBus.boss_skill_cast.connect(_on_skill_cast)


func setup(boss_data: Dictionary) -> void:
	_name_label.text = str(boss_data.get("name", "东海海妖"))
	_skill_label.text = "蓄力技能: %s" % str(boss_data.get("skill_name", "巨浪回推"))
	_max_hp = maxf(1.0, float(boss_data.get("max_hp", 100.0)))

	var sheet_path := str(boss_data.get("sheet", ""))
	var sprite_path := str(boss_data.get("sprite", ""))
	_hframes = maxi(1, int(boss_data.get("hframes", 1)))
	_fps = maxf(1.0, float(boss_data.get("fps", 4.5)))

	if sheet_path != "" and ResourceLoader.exists(sheet_path) and _hframes > 1:
		_sprite.texture = load(sheet_path)
		_sprite.hframes = _hframes
		_sprite.frame = 0
	elif sprite_path != "" and ResourceLoader.exists(sprite_path):
		_sprite.texture = load(sprite_path)
		_sprite.hframes = 1
		_hframes = 1

	update_hp(float(boss_data.get("hp", _max_hp)), _max_hp)
	_sprite.scale = Vector2(0.1, 0.1)
	var tw := create_tween()
	tw.tween_property(_sprite, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func update_hp(current_hp: float, max_hp: float) -> void:
	_max_hp = maxf(1.0, max_hp)
	var ratio := clampf(current_hp / _max_hp, 0.0, 1.0)
	_hp_fill.size.x = 214.0 * ratio
	_hp_text.text = "守海气血: %s / %s" % [NumberFormatter.format_number(current_hp), NumberFormatter.format_number(_max_hp)]


func play_hit_flash() -> void:
	var tw := create_tween().set_parallel(true)
	_sprite.modulate = Color(1.4, 0.85, 0.75, 1.0)
	_sprite.position.x = 8.0
	tw.tween_property(_sprite, "modulate", _get_idle_tint(), 0.14)
	tw.tween_property(_sprite, "position:x", 0.0, 0.14).set_ease(Tween.EASE_OUT)


func _get_idle_tint() -> Color:
	if float(GameState.active_boss.get("shield_left", 0.0)) > 0.0:
		return Color(0.82, 0.96, 1.25, 1.0)
	return Color.WHITE


func _on_skill_cast(_boss_name: String, _skill_name: String, _pushback: float) -> void:
	# Dramatic lunge-left pushback wave animation!
	var tw := create_tween()
	tw.tween_property(_sprite, "position:x", -46.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sprite, "position:x", 0.0, 0.35).set_ease(Tween.EASE_IN_OUT)

	var blast := Sprite2D.new()
	blast.texture = TEX_SPLASH
	blast.global_position = global_position + Vector2(-90.0, 20.0)
	blast.scale = Vector2(0.6, 0.6)
	blast.modulate = Color(0.75, 0.95, 1.0, 0.95)
	get_parent().add_child(blast)
	var btw := blast.create_tween().set_parallel(true)
	btw.tween_property(blast, "position:x", blast.global_position.x - 160.0, 0.45).set_ease(Tween.EASE_OUT)
	btw.tween_property(blast, "scale", Vector2(1.7, 1.3), 0.45)
	btw.tween_property(blast, "modulate:a", 0.0, 0.48)
	btw.chain().tween_callback(blast.queue_free)


func _process(delta: float) -> void:
	_age += delta
	global_position.y = _base_pos.y + sin(_age * 2.4) * 10.0
	_sprite.rotation = sin(_age * 1.7) * 0.035

	if _hframes > 1:
		_anim_accum += delta * _fps
		if _anim_accum >= 1.0:
			var step := int(floorf(_anim_accum))
			_anim_accum -= float(step)
			_sprite.frame = (_sprite.frame + step) % _hframes

	if GameState.has_active_boss():
		var cd := maxf(1.0, float(GameState.active_boss.get("skill_cd", 8.0)))
		var ch := clampf(float(GameState.active_boss.get("skill_charge", 0.0)) / cd, 0.0, 1.0)
		_skill_fill.size.x = 186.0 * ch
		var sh := float(GameState.active_boss.get("shield_left", 0.0))
		if sh > 0.0:
			_skill_label.text = "铁甲护盾减伤中 (%.1fs)" % sh
		else:
			_skill_label.text = "蓄力技能: %s" % str(GameState.active_boss.get("skill_name", "巨浪回推"))
