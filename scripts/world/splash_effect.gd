class_name SplashEffect
extends Node2D

const TEX_SPLASH := preload("res://assets/sprites/effects/splash.png")
const TEX_RIPPLE := preload("res://assets/sprites/effects/ripple.png")

var fill_amount: float = 0.0
var willpower_gain: float = 0.0
var is_crit: bool = false


func _ready() -> void:
	var scale_boost := 1.35 if is_crit else 1.0

	var ripple := Sprite2D.new()
	ripple.texture = TEX_RIPPLE
	ripple.scale = Vector2(0.32, 0.32) * scale_boost
	ripple.position = Vector2(0.0, 12.0)
	if is_crit:
		ripple.modulate = Color(1.0, 0.90, 0.55, 1.0)
	add_child(ripple)

	var splash := Sprite2D.new()
	splash.texture = TEX_SPLASH
	splash.scale = Vector2(0.42, 0.42) * scale_boost
	splash.position = Vector2(0.0, -10.0)
	if is_crit:
		splash.modulate = Color(1.0, 0.94, 0.72, 1.0)
	add_child(splash)

	var label := Label.new()
	var prefix := "暴击! " if is_crit else ""
	label.text = "%s+%s 填海  +%s 愿力" % [
		prefix,
		NumberFormatter.format_number(fill_amount),
		NumberFormatter.format_number(willpower_gain),
	]
	label.position = Vector2(-120.0, -52.0)
	label.size = Vector2(240.0, 32.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 23 if is_crit else 18)
	label.add_theme_color_override("font_color", Color(1.0, 0.46, 0.28, 1.0) if is_crit else Color(1.0, 0.95, 0.68, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0.18, 0.12, 0.08, 0.95))
	label.add_theme_constant_override("outline_size", 5 if is_crit else 4)
	add_child(label)

	var tween := create_tween().set_parallel(true)
	tween.tween_property(ripple, "scale", Vector2(1.22, 1.1) * scale_boost, 0.58).set_ease(Tween.EASE_OUT)
	tween.tween_property(ripple, "modulate:a", 0.0, 0.58)
	tween.tween_property(splash, "scale", Vector2(0.95, 0.95) * scale_boost, 0.24).set_ease(Tween.EASE_OUT)
	tween.tween_property(splash, "position:y", -42.0, 0.42).set_ease(Tween.EASE_OUT)
	tween.tween_property(splash, "modulate:a", 0.0, 0.48)
	tween.tween_property(label, "position:y", -118.0 if is_crit else -102.0, 0.92).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.92).set_delay(0.18)
	tween.chain().tween_callback(queue_free)
