class_name RelicData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export var archetype_tag: String = ""
@export_multiline var description: String = ""
@export var icon_texture: Texture2D
@export var effect_type: GameEnums.RelicEffectType = GameEnums.RelicEffectType.CLICK_COMBO
@export var effect_value: float = 1.0
@export var sort_order: int = 0
