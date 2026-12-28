class_name UpgradeData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon_texture: Texture2D
@export var target_stat: GameEnums.StatType = GameEnums.StatType.CLICK_FILL
@export var value_per_level: float = 1.0
@export var is_multiplicative: bool = false
@export var base_cost: float = 10.0
@export var cost_growth_rate: float = 1.5
@export var max_level: int = 10
@export var sort_order: int = 0
