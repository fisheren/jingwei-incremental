class_name BirdData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var sprite_texture: Texture2D
@export var anim_sheet: Texture2D
@export var anim_hframes: int = 1
@export var anim_fps: float = 8.0
@export var beak_offset: Vector2 = Vector2(42.0, -4.0)
@export var base_speed_px_per_sec: float = 240.0
@export var carry_count: int = 1
@export var base_cost: float = 15.0
@export var cost_growth_rate: float = 1.35
@export var max_count: int = 20
@export var is_starter_bird: bool = false
@export var sort_order: int = 0
