class_name SeabedTreasureView
extends Node2D

const TEX_CHEST := preload("res://assets/sprites/events/treasure_chest.png")
const TEX_STELE := preload("res://assets/sprites/events/ancient_stele.png")
const TEX_VORTEX := preload("res://assets/sprites/events/sea_vortex.png")

var segment_index: int = 0
var kind: String = "chest"
var display_name: String = ""

var _sprite: Sprite2D
var _label: Label
var _age: float = 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	match kind:
		"chest":
			_sprite.texture = TEX_CHEST
		"stele":
			_sprite.texture = TEX_STELE
		"vortex":
			_sprite.texture = TEX_VORTEX
	add_child(_sprite)

	_label = Label.new()
	_label.position = Vector2(-70.0, -64.0)
	_label.size = Vector2(140.0, 22.0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.64, 0.92))
	_label.add_theme_color_override("font_outline_color", Color(0.10, 0.16, 0.20, 0.90))
	_label.add_theme_constant_override("outline_size", 3)
	_label.text = display_name
	add_child(_label)


func _process(delta: float) -> void:
	_age += delta
	if kind == "vortex":
		_sprite.scale = Vector2(1.0 + sin(_age * 3.5) * 0.08, 1.0 + cos(_age * 3.5) * 0.06)
	else:
		_sprite.position.y = sin(_age * 2.2) * 4.0
		_sprite.modulate = Color(1.0, 1.0, 1.0, 0.85 + sin(_age * 3.0) * 0.15)


func play_claim_and_free() -> void:
	set_process(false)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position:y", position.y - 80.0, 0.55).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2(1.4, 1.4), 0.55)
	tw.tween_property(self, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(queue_free)
