class_name TechNodeData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon_texture: Texture2D
@export var effect_type: GameEnums.TechEffectType = GameEnums.TechEffectType.GLOBAL_FILL_MULT
@export var value_per_level: float = 0.5
@export var base_essence_cost: int = 2
@export var cost_growth_rate: float = 1.8
@export var max_level: int = 5
@export var requires_id: StringName = &""
@export var sort_order: int = 0
