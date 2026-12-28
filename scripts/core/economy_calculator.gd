class_name EconomyCalculator
extends RefCounted

const CRIT_MULTIPLIER := 2.5
const FRENZY_YIELD_MULT := 2.0


static func calc_cost(base_cost: float, growth_rate: float, current_level: int) -> float:
	if base_cost <= 0.0:
		return 0.0
	return floorf(base_cost * pow(growth_rate, float(current_level)))


static func calc_segment_max_fill(stage: SeaStageData, segment_index: int) -> float:
	if stage == null:
		return 25.0
	return roundf(stage.base_segment_fill * pow(stage.segment_fill_growth, float(segment_index)))


static func calc_segment_phase(current_fill: float, max_fill: float) -> GameEnums.SegmentPhase:
	if max_fill <= 0.0:
		return GameEnums.SegmentPhase.OASIS
	var ratio: float = current_fill / max_fill
	if ratio >= 1.0:
		return GameEnums.SegmentPhase.OASIS
	if ratio >= 0.66:
		return GameEnums.SegmentPhase.REEF
	if ratio >= 0.33:
		return GameEnums.SegmentPhase.SHOAL
	return GameEnums.SegmentPhase.DEEP_SEA


static func get_additive_bonus(stat_type: GameEnums.StatType, upgrade_levels: Dictionary, upgrades: Array[UpgradeData]) -> float:
	var total: float = 0.0
	for u: UpgradeData in upgrades:
		if u.target_stat == stat_type and not u.is_multiplicative:
			var lvl: int = int(upgrade_levels.get(u.id, 0))
			total += u.value_per_level * float(lvl)
	return total


static func get_multiplicative_bonus(stat_type: GameEnums.StatType, upgrade_levels: Dictionary, upgrades: Array[UpgradeData]) -> float:
	var mult: float = 1.0
	for u: UpgradeData in upgrades:
		if u.target_stat == stat_type and u.is_multiplicative:
			var lvl: int = int(upgrade_levels.get(u.id, 0))
			mult += u.value_per_level * float(lvl)
	return mult


static func get_building_bonus(
	effect_type: GameEnums.BuildingEffectType,
	building_counts: Dictionary,
	buildings: Array[BuildingData]
) -> float:
	var total: float = 0.0
	for b: BuildingData in buildings:
		if b.effect_type == effect_type:
			total += b.effect_value * float(int(building_counts.get(b.id, 0)))
	return total


static func calc_crit_chance(
	upgrade_levels: Dictionary,
	upgrades: Array[UpgradeData],
	building_counts: Dictionary,
	buildings: Array[BuildingData]
) -> float:
	var from_upg := get_additive_bonus(GameEnums.StatType.CRIT_CHANCE, upgrade_levels, upgrades)
	var from_bld := get_building_bonus(GameEnums.BuildingEffectType.CRIT_CHANCE, building_counts, buildings)
	return clampf(from_upg + from_bld, 0.0, 0.85)


static func calc_click_drop(
	material: MaterialData,
	stage: SeaStageData,
	upgrade_levels: Dictionary,
	upgrades: Array[UpgradeData],
	is_frenzy: bool = false
) -> Dictionary:
	var mat_fill: float = material.base_fill_amount if material else 1.0
	var mat_wp: float = material.willpower_per_fill if material else 1.0
	var stage_wp: float = stage.willpower_stage_mult if stage else 1.0

	var click_bonus: float = get_additive_bonus(GameEnums.StatType.CLICK_FILL, upgrade_levels, upgrades)
	var wp_mult: float = get_multiplicative_bonus(GameEnums.StatType.WILLPOWER_MULT, upgrade_levels, upgrades)
	var frenzy_mult: float = FRENZY_YIELD_MULT if is_frenzy else 1.0

	var fill_amount: float = (mat_fill * 0.5 + click_bonus) * frenzy_mult
	var willpower_gain: float = fill_amount * mat_wp * stage_wp * wp_mult
	return {
		"fill_amount": fill_amount,
		"willpower_gain": willpower_gain,
	}


static func calc_bird_drop(
	bird: BirdData,
	material: MaterialData,
	stage: SeaStageData,
	upgrade_levels: Dictionary,
	upgrades: Array[UpgradeData],
	is_frenzy: bool = false
) -> Dictionary:
	var mat_fill: float = material.base_fill_amount if material else 1.0
	var mat_wp: float = material.willpower_per_fill if material else 1.0
	var stage_wp: float = stage.willpower_stage_mult if stage else 1.0
	var carry: float = float(bird.carry_count) if bird else 1.0

	var fill_mult: float = get_multiplicative_bonus(GameEnums.StatType.BIRD_FILL_MULT, upgrade_levels, upgrades)
	var wp_mult: float = get_multiplicative_bonus(GameEnums.StatType.WILLPOWER_MULT, upgrade_levels, upgrades)
	var frenzy_mult: float = FRENZY_YIELD_MULT if is_frenzy else 1.0

	var fill_amount: float = mat_fill * carry * fill_mult * frenzy_mult
	var willpower_gain: float = fill_amount * mat_wp * stage_wp * wp_mult
	return {
		"fill_amount": fill_amount,
		"willpower_gain": willpower_gain,
	}
