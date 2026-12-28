class_name BuildingData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var sprite_texture: Texture2D
@export var anim_sheet: Texture2D
@export var anim_hframes: int = 1
@export var effect_type: GameEnums.BuildingEffectType = GameEnums.BuildingEffectType.FORWARD_POST
@export var effect_value: float = 1.0
@export var base_cost: float = 60.0
@export var cost_growth_rate: float = 1.65
@export var max_count: int = 8
@export var sort_order: int = 0
