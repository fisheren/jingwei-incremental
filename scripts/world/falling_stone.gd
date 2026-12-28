class_name FallingStone
extends Node2D

var start_pos: Vector2
var target_pos: Vector2
var duration_sec: float = 0.42
var arc_height: float = 65.0
var fill_amount: float = 1.0
var willpower_gain: float = 1.0
var material_texture: Texture2D

var _elapsed: float = 0.0
var _sprite: Sprite2D


func _ready() -> void:
	global_position = start_pos
	_sprite = Sprite2D.new()
	_sprite.texture = material_texture
	_sprite.scale = Vector2(0.75, 0.75)
	add_child(_sprite)


func _process(delta: float) -> void:
	_elapsed += delta
	var t: float = clampf(_elapsed / maxf(0.05, duration_sec), 0.0, 1.0)
	var linear_pos := start_pos.lerp(target_pos, t)
	var arc_offset := -4.0 * arc_height * t * (1.0 - t)
	global_position = Vector2(linear_pos.x, linear_pos.y + arc_offset)
	_sprite.rotation += delta * 6.5

	if t >= 1.0:
		GameState.apply_drop(fill_amount, willpower_gain, target_pos)
		queue_free()
