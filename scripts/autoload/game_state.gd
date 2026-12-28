extends Node

const RATE_WINDOW_SEC := 5.0
const FRENZY_SPEED_MULT := 1.65
const MAX_EQUIPPED_RELICS := 3

const BOSS_ROSTER: Array[Dictionary] = [
	{
		"milestone": 7, "id": "yacha", "name": "巡海夜叉",
		"sprite": "res://assets/sprites/bosses/boss_yacha.png",
		"sheet": "res://assets/sprites/bosses/boss_yacha_sheet.png",
		"hframes": 4, "fps": 4.5,
		"hp_mult": 2.6, "essence": 3,
		"skill_name": "掀浪冲堤", "skill_cd": 8.0, "pushback_ratio": 0.22, "heal_ratio": 0.0, "shield_sec": 0.0,
	},
	{
		"milestone": 15, "id": "crab", "name": "蟹将统领",
		"sprite": "res://assets/sprites/bosses/boss_crab_general.png",
		"sheet": "res://assets/sprites/bosses/boss_crab_general_sheet.png",
		"hframes": 4, "fps": 4.2,
		"hp_mult": 3.2, "essence": 6,
		"skill_name": "巨螯铁甲", "skill_cd": 8.5, "pushback_ratio": 0.18, "heal_ratio": 0.0, "shield_sec": 4.5,
	},
	{
		"milestone": 23, "id": "turtle", "name": "龟丞相",
		"sprite": "res://assets/sprites/bosses/boss_turtle_minister.png",
		"sheet": "res://assets/sprites/bosses/boss_turtle_minister_sheet.png",
		"hframes": 4, "fps": 3.8,
		"hp_mult": 3.8, "essence": 12,
		"skill_name": "沧海回流", "skill_cd": 9.0, "pushback_ratio": 0.25, "heal_ratio": 0.06, "shield_sec": 0.0,
	},
	{
		"milestone": 31, "id": "crab_elite", "name": "镇海龙将",
		"sprite": "res://assets/sprites/bosses/boss_crab_general.png",
		"sheet": "res://assets/sprites/bosses/boss_crab_general_sheet.png",
		"hframes": 4, "fps": 4.6,
		"hp_mult": 4.4, "essence": 18,
		"skill_name": "裂海崩堤", "skill_cd": 8.0, "pushback_ratio": 0.28, "heal_ratio": 0.04, "shield_sec": 4.0,
	},
	{
		"milestone": 39, "id": "dragon_king", "name": "东海龙王 · 敖广",
		"sprite": "res://assets/sprites/bosses/boss_dragon_king.png",
		"sheet": "res://assets/sprites/bosses/boss_dragon_king_sheet.png",
		"hframes": 4, "fps": 4.5,
		"hp_mult": 5.5, "essence": 35,
		"skill_name": "怒海倒灌", "skill_cd": 7.5, "pushback_ratio": 0.35, "heal_ratio": 0.05, "shield_sec": 3.5,
	},
]

const SKILL_SPECS: Dictionary = {
	&"barrage": {"name": "万石齐发", "hotkey": "1", "cd": 25.0, "duration": 6.0, "icon": "res://assets/sprites/skills/skill_barrage.png", "desc": "6 秒内西山连续狂射石雨轰击前沿"},
	&"mountain": {"name": "移山填海", "hotkey": "2", "cd": 38.0, "duration": 0.0, "icon": "res://assets/sprites/skills/skill_mountain.png", "desc": "召唤太行巨峰从天坠落，造成巨额填海/Boss 伤害"},
	&"wind": {"name": "借东风", "hotkey": "3", "cd": 32.0, "duration": 8.0, "icon": "res://assets/sprites/skills/skill_wind.png", "desc": "8 秒内全体神鸟极速狂飙 ×2.5 且产出翻倍"},
}

# Seabed treasures & vortices placed along the 40-segment East Sea
const SEABED_NODES: Array[Dictionary] = [
	{"segment": 3, "kind": "chest", "name": "龙宫沉箱"},
	{"segment": 6, "kind": "stele", "name": "上古残碑"},
	{"segment": 10, "kind": "vortex", "name": "海眼漩涡"},
	{"segment": 13, "kind": "chest", "name": "龙宫沉箱"},
	{"segment": 18, "kind": "stele", "name": "上古残碑"},
	{"segment": 21, "kind": "chest", "name": "龙宫沉箱"},
	{"segment": 26, "kind": "vortex", "name": "海眼漩涡"},
	{"segment": 29, "kind": "chest", "name": "龙宫沉箱"},
	{"segment": 34, "kind": "stele", "name": "上古残碑"},
	{"segment": 37, "kind": "chest", "name": "归墟秘匣"},
]

var willpower: float = 0.0
var sea_essence: int = 0
var reincarnation_count: int = 0
var total_stones_dropped: int = 0
var manual_click_combo: int = 0

var current_stage_id: StringName = &""
var segment_fills: Array[float] = []
var active_segment_index: int = 0
var is_stage_completed: bool = false

var bird_counts: Dictionary = {} # StringName -> int
var upgrade_levels: Dictionary = {} # StringName -> int
var building_counts: Dictionary = {} # StringName -> int
var placed_buildings: Array[Dictionary] = [] # [{"segment": int, "building_id": StringName}]
var tech_levels: Dictionary = {} # StringName -> int (persists across Prestige!)
var unlocked_relics: Dictionary = {} # StringName -> bool (persists across Prestige!)
var equipped_relics: Array[StringName] = [] # up to 3 active relics!
var claimed_treasures: Dictionary = {} # int segment -> bool
var stele_fill_bonus: float = 0.0
var unlocked_materials: Dictionary = {} # StringName -> bool
var equipped_material_id: StringName = &""

var active_boss: Dictionary = {}
var defeated_boss_milestones: Dictionary = {}

var frenzy_time_left: float = 0.0
var east_wind_time_left: float = 0.0
var barrage_time_left: float = 0.0
var skill_cooldowns: Dictionary = {&"barrage": 0.0, &"mountain": 0.0, &"wind": 0.0}

var _passive_accum: float = 0.0
var _recent_drops: Array[Dictionary] = []
var _elapsed_time: float = 0.0
var _cd_broadcast_timer: float = 0.0


func _ready() -> void:
	reset_to_new_game(false)


func _process(delta: float) -> void:
	_elapsed_time += delta

	if frenzy_time_left > 0.0:
		frenzy_time_left = maxf(0.0, frenzy_time_left - delta)
		EventBus.frenzy_changed.emit(frenzy_time_left)

	if east_wind_time_left > 0.0:
		east_wind_time_left = maxf(0.0, east_wind_time_left - delta)
	if barrage_time_left > 0.0:
		barrage_time_left = maxf(0.0, barrage_time_left - delta)

	var any_cd := false
	for sid in skill_cooldowns.keys():
		if float(skill_cooldowns[sid]) > 0.0:
			skill_cooldowns[sid] = maxf(0.0, float(skill_cooldowns[sid]) - delta)
			any_cd = true
	_cd_broadcast_timer += delta
	if any_cd and _cd_broadcast_timer >= 0.12:
		_cd_broadcast_timer = 0.0
		EventBus.skill_cooldowns_updated.emit()

	# Boss periodic skill cast & shield timer
	if has_active_boss():
		var sh := float(active_boss.get("shield_left", 0.0))
		if sh > 0.0:
			active_boss["shield_left"] = maxf(0.0, sh - delta)
		var cd := maxf(2.0, float(active_boss.get("skill_cd", 8.0)))
		var slow_mult := 0.60 if is_relic_equipped(&"dinghai_needle") else 1.0
		var charge := float(active_boss.get("skill_charge", 0.0)) + delta * slow_mult
		if charge >= cd:
			active_boss["skill_charge"] = 0.0
			execute_active_boss_skill()
		else:
			active_boss["skill_charge"] = charge

	var passive_wp_per_sec := get_passive_willpower_per_sec()
	if passive_wp_per_sec > 0.0:
		_passive_accum += passive_wp_per_sec * delta
		if _passive_accum >= 1.0:
			var grant := floorf(_passive_accum)
			_passive_accum -= grant
			willpower += grant
			_record_rate(0.0, grant)
			EventBus.willpower_changed.emit(willpower)

	while not _recent_drops.is_empty() and (_elapsed_time - float(_recent_drops[0]["time"])) > RATE_WINDOW_SEC:
		_recent_drops.pop_front()


func reset_to_new_game(emit_signals: bool = true, keep_meta: bool = false) -> void:
	willpower = 0.0
	manual_click_combo = 0
	if not keep_meta:
		sea_essence = 0
		reincarnation_count = 0
		tech_levels.clear()
		unlocked_relics.clear()
		equipped_relics.clear()
		total_stones_dropped = 0
		# Starter relic unlocked so players can immediately explore the Relic Deck!
		if ContentRegistry.get_relic(&"pangu_axe") != null:
			unlocked_relics[&"pangu_axe"] = true
			equipped_relics.append(&"pangu_axe")

	frenzy_time_left = 0.0
	east_wind_time_left = 0.0
	barrage_time_left = 0.0
	for sid in skill_cooldowns.keys():
		skill_cooldowns[sid] = 0.0
	_recent_drops.clear()
	bird_counts.clear()
	upgrade_levels.clear()
	building_counts.clear()
	placed_buildings.clear()
	claimed_treasures.clear()
	stele_fill_bonus = 0.0
	unlocked_materials.clear()
	active_boss.clear()
	defeated_boss_milestones.clear()

	for b: BirdData in ContentRegistry.get_all_birds():
		bird_counts[b.id] = 1 if b.is_starter_bird else 0

	var materials := ContentRegistry.get_all_materials()
	if not materials.is_empty():
		equipped_material_id = materials[0].id
		unlocked_materials[equipped_material_id] = true

	var stages := ContentRegistry.get_all_stages()
	if not stages.is_empty():
		_init_stage(stages[0])

	if emit_signals:
		EventBus.state_loaded.emit()
		EventBus.willpower_changed.emit(willpower)
		EventBus.sea_essence_changed.emit(sea_essence)
		EventBus.relics_changed.emit()
		EventBus.skill_cooldowns_updated.emit()
		EventBus.frenzy_changed.emit(0.0)


func _init_stage(stage: SeaStageData) -> void:
	current_stage_id = stage.id
	segment_fills.clear()
	for _i in range(stage.segment_count):
		segment_fills.append(0.0)
	active_segment_index = 0
	is_stage_completed = false
	building_counts.clear()
	placed_buildings.clear()
	claimed_treasures.clear()
	stele_fill_bonus = 0.0
	active_boss.clear()
	defeated_boss_milestones.clear()


func get_current_stage() -> SeaStageData:
	var stage := ContentRegistry.get_stage(current_stage_id)
	if stage == null and not ContentRegistry.get_all_stages().is_empty():
		stage = ContentRegistry.get_all_stages()[0]
	return stage


func get_equipped_material() -> MaterialData:
	var mat := ContentRegistry.get_material(equipped_material_id)
	if mat == null and not ContentRegistry.get_all_materials().is_empty():
		mat = ContentRegistry.get_all_materials()[0]
	return mat


func get_segment_max_fill(index: int) -> float:
	return EconomyCalculator.calc_segment_max_fill(get_current_stage(), index)


func get_segment_phase(index: int) -> GameEnums.SegmentPhase:
	if index < 0 or index >= segment_fills.size():
		return GameEnums.SegmentPhase.DEEP_SEA
	return EconomyCalculator.calc_segment_phase(segment_fills[index], get_segment_max_fill(index))


func get_total_progress_ratio() -> float:
	var stage := get_current_stage()
	if stage == null or segment_fills.is_empty():
		return 0.0
	var current_sum: float = 0.0
	var max_sum: float = 0.0
	for i in range(segment_fills.size()):
		var max_val := get_segment_max_fill(i)
		current_sum += minf(segment_fills[i], max_val)
		max_sum += max_val
	return clampf(current_sum / max_sum, 0.0, 1.0) if max_sum > 0.0 else 0.0


func has_active_boss() -> bool:
	return not active_boss.is_empty()


func is_frenzy_active() -> bool:
	return frenzy_time_left > 0.0 or east_wind_time_left > 0.0


func trigger_frenzy(duration_sec: float) -> void:
	frenzy_time_left = maxf(frenzy_time_left, duration_sec)
	EventBus.frenzy_changed.emit(frenzy_time_left)
	EventBus.banner_announced.emit("顺风狂热开启！", "全体神鸟疾行加速且填海愿力翻倍（%d 秒）" % int(roundf(frenzy_time_left)))


func grant_bonus_willpower(amount: float, banner_title: String = "", banner_sub: String = "") -> void:
	willpower += amount
	_record_rate(0.0, amount)
	EventBus.willpower_changed.emit(willpower)
	if banner_title != "":
		EventBus.banner_announced.emit(banner_title, banner_sub)


# --- Relics (3 active slots) ---
func is_relic_unlocked(relic_id: StringName) -> bool:
	return bool(unlocked_relics.get(relic_id, false))


func is_relic_equipped(relic_id: StringName) -> bool:
	return equipped_relics.has(relic_id)


func toggle_equip_relic(relic_id: StringName) -> bool:
	if not is_relic_unlocked(relic_id):
		return false
	if equipped_relics.has(relic_id):
		equipped_relics.erase(relic_id)
		EventBus.relics_changed.emit()
		return true
	if equipped_relics.size() >= MAX_EQUIPPED_RELICS:
		return false
	equipped_relics.append(relic_id)
	EventBus.relics_changed.emit()
	return true


func unlock_next_random_relic() -> RelicData:
	for r: RelicData in ContentRegistry.get_all_relics():
		if not is_relic_unlocked(r.id):
			unlocked_relics[r.id] = true
			if equipped_relics.size() < MAX_EQUIPPED_RELICS:
				equipped_relics.append(r.id)
			EventBus.relics_changed.emit()
			return r
	return null


func get_bird_diversity_mult() -> float:
	if not is_relic_equipped(&"hundred_birds"):
		return 1.0
	var distinct := 0
	for k in bird_counts.keys():
		if int(bird_counts[k]) > 0:
			distinct += 1
	return 1.0 + float(distinct) * 0.25


# --- Active Divine Skills (1: 万石齐发, 2: 移山填海, 3: 借东风) ---
func can_cast_skill(skill_id: StringName) -> bool:
	return SKILL_SPECS.has(skill_id) and float(skill_cooldowns.get(skill_id, 0.0)) <= 0.05


func try_cast_skill(skill_id: StringName) -> bool:
	if not can_cast_skill(skill_id):
		return false
	var spec: Dictionary = SKILL_SPECS[skill_id]
	skill_cooldowns[skill_id] = float(spec["cd"])
	if skill_id == &"barrage":
		barrage_time_left = float(spec["duration"])
		EventBus.banner_announced.emit("神通 · 万石齐发！", "西山巨石如雨倾泻东海（6 秒）")
	elif skill_id == &"mountain":
		EventBus.banner_announced.emit("神通 · 移山填海！", "太行巨峰从天而降，撼动东海！")
	elif skill_id == &"wind":
		east_wind_time_left = float(spec["duration"])
		EventBus.banner_announced.emit("神通 · 借东风！", "全体神鸟顺风狂飙 ×2.5 且填海翻倍（8 秒）")
	EventBus.skill_activated.emit(skill_id)
	EventBus.skill_cooldowns_updated.emit()
	return true


func reduce_all_skill_cooldowns(sec: float) -> void:
	for sid in skill_cooldowns.keys():
		if float(skill_cooldowns[sid]) > 0.0:
			skill_cooldowns[sid] = maxf(0.0, float(skill_cooldowns[sid]) - sec)
	EventBus.skill_cooldowns_updated.emit()


func register_manual_click(world_pos: Vector2) -> void:
	if not is_relic_equipped(&"pangu_axe"):
		return
	manual_click_combo += 1
	if manual_click_combo >= 10:
		manual_click_combo = 0
		EventBus.pangu_combo_triggered.emit(world_pos)


# --- Adjacency Synergy for Oasis Facilities ---
func get_building_at_segment(seg_idx: int) -> BuildingData:
	for p in placed_buildings:
		if int(p["segment"]) == seg_idx:
			return ContentRegistry.get_building(StringName(p["building_id"]))
	return null


func has_adjacent_building_type(seg_idx: int, target_type: GameEnums.BuildingEffectType) -> bool:
	for offset in [-1, 1]:
		var neighbor := get_building_at_segment(seg_idx + offset)
		if neighbor != null and neighbor.effect_type == target_type:
			return true
	return false


func get_facility_synergy_mult(seg_idx: int, bld: BuildingData) -> float:
	if bld == null:
		return 1.0
	var mult := 1.0
	if is_relic_equipped(&"xirang_box"):
		mult *= 2.0
	var has_syn := false
	if bld.effect_type == GameEnums.BuildingEffectType.CATAPULT and has_adjacent_building_type(seg_idx, GameEnums.BuildingEffectType.FORWARD_POST):
		has_syn = true
	elif (bld.effect_type == GameEnums.BuildingEffectType.ORCHARD or bld.effect_type == GameEnums.BuildingEffectType.PASSIVE_WILLPOWER) and has_adjacent_building_type(seg_idx, GameEnums.BuildingEffectType.CRIT_CHANCE):
		has_syn = true
	if has_syn:
		mult *= (2.5 if is_relic_equipped(&"xirang_box") else 2.0)
	return mult


# --- Tech Tree & Stat Helpers ---
func get_tech_level(tech_id: StringName) -> int:
	return int(tech_levels.get(tech_id, 0))


func get_tech_bonus(effect_type: GameEnums.TechEffectType) -> float:
	var total := 0.0
	for t: TechNodeData in ContentRegistry.get_all_techs():
		if t.effect_type == effect_type:
			total += t.value_per_level * float(get_tech_level(t.id))
	return total


func get_global_fill_mult() -> float:
	return (1.0 + get_tech_bonus(GameEnums.TechEffectType.GLOBAL_FILL_MULT) + stele_fill_bonus) * (1.0 + float(reincarnation_count) * 0.35) * get_bird_diversity_mult()


func get_bird_carry_tech_mult() -> float:
	return 1.0 + get_tech_bonus(GameEnums.TechEffectType.BIRD_CARRY_MULT)


func get_crit_damage_mult() -> float:
	return EconomyCalculator.CRIT_MULTIPLIER + get_tech_bonus(GameEnums.TechEffectType.CRIT_DAMAGE_BONUS)


func get_essence_mult() -> float:
	return 1.0 + get_tech_bonus(GameEnums.TechEffectType.BOSS_ESSENCE_MULT)


func get_building_power_mult() -> float:
	var base := 1.0 + get_tech_bonus(GameEnums.TechEffectType.BUILDING_POWER_MULT)
	return base * (2.0 if is_relic_equipped(&"xirang_box") else 1.0)


func get_bird_speed_mult() -> float:
	var base := EconomyCalculator.get_multiplicative_bonus(
		GameEnums.StatType.BIRD_SPEED_MULT,
		upgrade_levels,
		ContentRegistry.get_all_upgrades()
	)
	var wind_m := 2.5 if east_wind_time_left > 0.0 else (FRENZY_SPEED_MULT if frenzy_time_left > 0.0 else 1.0)
	return base * wind_m


func get_crit_chance() -> float:
	var from_upg := EconomyCalculator.get_additive_bonus(
		GameEnums.StatType.CRIT_CHANCE,
		upgrade_levels,
		ContentRegistry.get_all_upgrades()
	)
	var from_bld := EconomyCalculator.get_building_bonus(
		GameEnums.BuildingEffectType.CRIT_CHANCE,
		building_counts,
		ContentRegistry.get_all_buildings()
	) * get_building_power_mult()
	var from_relic := 0.18 if is_relic_equipped(&"spirit_jade") else 0.0
	return clampf(from_upg + from_bld + from_relic, 0.0, 0.92)


func get_passive_willpower_per_sec() -> float:
	var total := 0.0
	for p in placed_buildings:
		var seg := int(p["segment"])
		var b := ContentRegistry.get_building(StringName(p["building_id"]))
		if b != null and b.effect_type == GameEnums.BuildingEffectType.PASSIVE_WILLPOWER:
			total += b.effect_value * get_facility_synergy_mult(seg, b)
	var wp_mult := EconomyCalculator.get_multiplicative_bonus(
		GameEnums.StatType.WILLPOWER_MULT,
		upgrade_levels,
		ContentRegistry.get_all_upgrades()
	)
	var stage := get_current_stage()
	var stage_mult := stage.willpower_stage_mult if stage != null else 1.0
	return total * (1.0 + get_tech_bonus(GameEnums.TechEffectType.BUILDING_POWER_MULT)) * wp_mult * stage_mult


func get_reclaimed_oasis_count() -> int:
	var count := 0
	for i in range(segment_fills.size()):
		if get_segment_phase(i) == GameEnums.SegmentPhase.OASIS:
			count += 1
	return count


func get_free_oasis_segment() -> int:
	var occupied := {}
	for entry in placed_buildings:
		occupied[int(entry["segment"])] = true
	for i in range(segment_fills.size()):
		if get_segment_phase(i) == GameEnums.SegmentPhase.OASIS and not occupied.has(i):
			return i
	return -1


func get_furthest_post_segment() -> int:
	var furthest := -1
	for entry in placed_buildings:
		var b := ContentRegistry.get_building(StringName(entry["building_id"]))
		if b != null and b.effect_type == GameEnums.BuildingEffectType.FORWARD_POST:
			furthest = maxi(furthest, int(entry["segment"]))
	return furthest


func get_bird_count(bird_id: StringName) -> int:
	return int(bird_counts.get(bird_id, 0))


func get_upgrade_level(upgrade_id: StringName) -> int:
	return int(upgrade_levels.get(upgrade_id, 0))


func get_building_count(building_id: StringName) -> int:
	return int(building_counts.get(building_id, 0))


func is_material_unlocked(material_id: StringName) -> bool:
	return bool(unlocked_materials.get(material_id, false))


func get_recent_fill_per_sec() -> float:
	var total := 0.0
	for d in _recent_drops:
		total += float(d["fill"])
	return total / RATE_WINDOW_SEC


func get_recent_willpower_per_sec() -> float:
	var total := 0.0
	for d in _recent_drops:
		total += float(d["wp"])
	return total / RATE_WINDOW_SEC


func _record_rate(fill_val: float, wp_val: float) -> void:
	_recent_drops.append({"time": _elapsed_time, "fill": fill_val, "wp": wp_val})


func apply_drop(fill_amount: float, willpower_gain: float, world_pos: Vector2, allow_crit: bool = true) -> void:
	var is_crit := false
	var meta_mult := get_global_fill_mult()
	var final_fill := fill_amount * meta_mult
	var final_wp := willpower_gain * meta_mult

	if allow_crit and randf() < get_crit_chance():
		is_crit = true
		var crit_m := get_crit_damage_mult()
		final_fill *= crit_m
		final_wp *= crit_m
		if is_relic_equipped(&"spirit_jade"):
			reduce_all_skill_cooldowns(1.0)

	# Thunder Chisel Relic: 25% chance to call down sky lightning for +3x bonus!
	if allow_crit and is_relic_equipped(&"thunder_chisel") and randf() < 0.25:
		var bonus_f := final_fill * 2.0
		var bonus_w := final_wp * 2.0
		final_fill += bonus_f
		final_wp += bonus_w
		EventBus.thunder_struck.emit(world_pos, bonus_f)

	total_stones_dropped += 1
	willpower += final_wp
	_record_rate(final_fill, final_wp)
	EventBus.willpower_changed.emit(willpower)

	var target_index := clampi(active_segment_index, 0, maxi(0, segment_fills.size() - 1))
	EventBus.stone_dropped.emit(target_index, final_fill, final_wp, world_pos, is_crit)

	if has_active_boss():
		_damage_active_boss(final_fill)
		return

	if is_stage_completed or segment_fills.is_empty():
		return

	var remaining: float = final_fill
	while remaining > 0.0 and active_segment_index < segment_fills.size():
		var idx := active_segment_index
		var prev_phase := get_segment_phase(idx)
		var max_val := get_segment_max_fill(idx)
		var space := maxf(0.0, max_val - segment_fills[idx])
		if remaining >= space:
			segment_fills[idx] = max_val
			remaining -= space
			var new_phase := get_segment_phase(idx)
			EventBus.segment_updated.emit(idx, segment_fills[idx], max_val, new_phase)
			if prev_phase != GameEnums.SegmentPhase.OASIS and new_phase == GameEnums.SegmentPhase.OASIS and idx == 0:
				EventBus.banner_announced.emit("初成绿洲！", "已解锁「绿洲建设」，可在新陆地上修建驿站、投石车与果园")
			_try_claim_seabed_treasure(idx)
			if _try_spawn_boss_for_milestone(idx):
				return
			active_segment_index += 1
		else:
			segment_fills[idx] += remaining
			remaining = 0.0
			EventBus.segment_updated.emit(idx, segment_fills[idx], max_val, get_segment_phase(idx))

	if active_segment_index >= segment_fills.size():
		active_segment_index = segment_fills.size() - 1
		is_stage_completed = true
		EventBus.stage_completed.emit(current_stage_id)


func _try_claim_seabed_treasure(seg_idx: int) -> void:
	if bool(claimed_treasures.get(seg_idx, false)):
		return
	for node in SEABED_NODES:
		if int(node["segment"]) == seg_idx:
			claimed_treasures[seg_idx] = true
			var kind := str(node["kind"])
			var seg_max := get_segment_max_fill(seg_idx)
			if kind == "chest":
				var new_relic := unlock_next_random_relic()
				var wp_bonus := maxf(80.0, seg_max * 0.8)
				willpower += wp_bonus
				EventBus.willpower_changed.emit(willpower)
				if new_relic != null:
					EventBus.banner_announced.emit("掘出龙宫沉箱！", "获得上古法宝「%s（%s）」与 +%s 愿力！" % [new_relic.display_name, new_relic.archetype_tag, NumberFormatter.format_number(wp_bonus)])
				else:
					var ess := maxi(2, int(roundf(3.0 * get_essence_mult())))
					sea_essence += ess
					EventBus.sea_essence_changed.emit(sea_essence)
					EventBus.banner_announced.emit("掘出龙宫沉箱！", "获得 +%d 海魂晶与 +%s 愿力！" % [ess, NumberFormatter.format_number(wp_bonus)])
			elif kind == "stele":
				stele_fill_bonus += 0.20
				var ess := maxi(1, int(roundf(2.0 * get_essence_mult())))
				sea_essence += ess
				EventBus.sea_essence_changed.emit(sea_essence)
				EventBus.banner_announced.emit("参悟上古残碑！", "本轮全局填海效率 +20%% 并获 +%d 海魂晶！" % ess)
			elif kind == "vortex":
				var ess := maxi(3, int(roundf(4.0 * get_essence_mult())))
				sea_essence += ess
				EventBus.sea_essence_changed.emit(sea_essence)
				trigger_frenzy(14.0)
				EventBus.banner_announced.emit("填平海眼漩涡！", "获得 +%d 海魂晶并触发 14 秒顺风狂热！" % ess)
			EventBus.treasure_claimed.emit(seg_idx, kind)
			return


func _try_spawn_boss_for_milestone(completed_segment_idx: int) -> bool:
	if bool(defeated_boss_milestones.get(completed_segment_idx, false)):
		return false
	for spec in BOSS_ROSTER:
		if int(spec["milestone"]) == completed_segment_idx:
			var seg_max := get_segment_max_fill(completed_segment_idx)
			var boss_hp := roundf(seg_max * float(spec["hp_mult"]))
			var essence_reward := maxi(1, int(roundf(float(spec["essence"]) * get_essence_mult())))
			active_boss = {
				"milestone": completed_segment_idx,
				"id": spec["id"],
				"name": spec["name"],
				"sprite": spec["sprite"],
				"sheet": spec["sheet"],
				"hframes": spec["hframes"],
				"fps": spec["fps"],
				"hp": boss_hp,
				"max_hp": boss_hp,
				"essence": essence_reward,
				"skill_name": spec["skill_name"],
				"skill_cd": spec["skill_cd"],
				"skill_charge": 0.0,
				"pushback_ratio": spec["pushback_ratio"],
				"heal_ratio": spec["heal_ratio"],
				"shield_sec": spec["shield_sec"],
				"shield_left": 0.0,
			}
			EventBus.boss_spawned.emit(active_boss)
			EventBus.banner_announced.emit("东海震怒 · %s 现身！" % spec["name"], "投石击退守关海妖，赢取 +%d 海魂晶！" % essence_reward)
			return true
	return false


func execute_active_boss_skill() -> void:
	if active_boss.is_empty():
		return
	var b_name := str(active_boss.get("name", "海妖"))
	var s_name := str(active_boss.get("skill_name", "巨浪冲刷"))
	var push_ratio := float(active_boss.get("pushback_ratio", 0.2))
	var heal_ratio := float(active_boss.get("heal_ratio", 0.0))
	var shield_sec := float(active_boss.get("shield_sec", 0.0))

	var target_idx := clampi(int(active_boss.get("milestone", active_segment_index)), 0, maxi(0, segment_fills.size() - 1))
	var max_val := get_segment_max_fill(target_idx)
	var pushback_amount := roundf(max_val * push_ratio)
	var min_floor := max_val * 0.25
	if segment_fills[target_idx] > min_floor:
		var actual_loss := minf(pushback_amount, segment_fills[target_idx] - min_floor)
		segment_fills[target_idx] -= actual_loss
		EventBus.segment_updated.emit(target_idx, segment_fills[target_idx], max_val, get_segment_phase(target_idx))
		pushback_amount = actual_loss
	else:
		pushback_amount = 0.0

	if heal_ratio > 0.0:
		var max_hp := float(active_boss["max_hp"])
		active_boss["hp"] = minf(max_hp, float(active_boss["hp"]) + max_hp * heal_ratio)
		EventBus.boss_damaged.emit(float(active_boss["hp"]), max_hp)

	if shield_sec > 0.0:
		active_boss["shield_left"] = shield_sec

	EventBus.boss_skill_cast.emit(b_name, s_name, pushback_amount)
	EventBus.banner_announced.emit("%s 施展「%s」！" % [b_name, s_name], "巨浪冲刷回退了前沿填海进度，快集火击退！")


func _damage_active_boss(dmg: float) -> void:
	if active_boss.is_empty():
		return
	var slayer_mult := 2.5 if is_relic_equipped(&"dinghai_needle") else 1.0
	var shield_mult := 0.6 if float(active_boss.get("shield_left", 0.0)) > 0.0 else 1.0
	var effective_dmg := dmg * slayer_mult * shield_mult
	active_boss["hp"] = maxf(0.0, float(active_boss["hp"]) - effective_dmg)
	EventBus.boss_damaged.emit(float(active_boss["hp"]), float(active_boss["max_hp"]))
	if float(active_boss["hp"]) <= 0.0:
		var b_name := str(active_boss["name"])
		var reward := int(active_boss["essence"])
		var milestone := int(active_boss["milestone"])
		defeated_boss_milestones[milestone] = true
		active_boss.clear()
		sea_essence += reward
		EventBus.sea_essence_changed.emit(sea_essence)
		EventBus.boss_defeated.emit(b_name, reward)
		EventBus.banner_announced.emit("击退 %s！" % b_name, "获得 +%d 海魂晶，可在「山海神通」中永久强化！" % reward)
		if active_segment_index + 1 < segment_fills.size():
			active_segment_index += 1
		else:
			is_stage_completed = true
			EventBus.stage_completed.emit(current_stage_id)


func try_buy_bird(bird_id: StringName) -> bool:
	var bird := ContentRegistry.get_bird(bird_id)
	if bird == null or bird.is_starter_bird:
		return false
	var count := get_bird_count(bird_id)
	if bird.max_count > 0 and count >= bird.max_count:
		return false
	var cost := EconomyCalculator.calc_cost(bird.base_cost, bird.cost_growth_rate, count)
	if willpower < cost:
		return false

	willpower -= cost
	bird_counts[bird_id] = count + 1
	EventBus.willpower_changed.emit(willpower)
	EventBus.bird_purchased.emit(bird_id, count + 1)
	return true


func try_buy_upgrade(upgrade_id: StringName) -> bool:
	var upgrade := ContentRegistry.get_upgrade(upgrade_id)
	if upgrade == null:
		return false
	var lvl := get_upgrade_level(upgrade_id)
	if lvl >= upgrade.max_level:
		return false
	var cost := EconomyCalculator.calc_cost(upgrade.base_cost, upgrade.cost_growth_rate, lvl)
	if willpower < cost:
		return false

	willpower -= cost
	upgrade_levels[upgrade_id] = lvl + 1
	EventBus.willpower_changed.emit(willpower)
	EventBus.upgrade_purchased.emit(upgrade_id, lvl + 1)
	return true


func try_buy_building(building_id: StringName) -> bool:
	var b := ContentRegistry.get_building(building_id)
	if b == null:
		return false
	var count := get_building_count(building_id)
	if b.max_count > 0 and count >= b.max_count:
		return false
	var free_seg := get_free_oasis_segment()
	if free_seg < 0:
		return false
	var cost := EconomyCalculator.calc_cost(b.base_cost, b.cost_growth_rate, count)
	if willpower < cost:
		return false

	willpower -= cost
	building_counts[building_id] = count + 1
	placed_buildings.append({"segment": free_seg, "building_id": building_id})
	EventBus.willpower_changed.emit(willpower)
	EventBus.building_purchased.emit(building_id, count + 1, free_seg)
	return true


func try_unlock_and_equip_material(material_id: StringName) -> bool:
	var mat := ContentRegistry.get_material(material_id)
	if mat == null:
		return false
	if not is_material_unlocked(material_id):
		if willpower < mat.unlock_cost:
			return false
		willpower -= mat.unlock_cost
		unlocked_materials[material_id] = true
		EventBus.willpower_changed.emit(willpower)
	equipped_material_id = material_id
	EventBus.material_equipped.emit(material_id)
	return true


func is_tech_unlocked(tech: TechNodeData) -> bool:
	if tech == null:
		return false
	if tech.requires_id == &"":
		return true
	return get_tech_level(tech.requires_id) > 0


func calc_tech_cost(tech: TechNodeData) -> int:
	var lvl := get_tech_level(tech.id)
	return maxi(1, int(floorf(float(tech.base_essence_cost) * pow(tech.cost_growth_rate, float(lvl)))))


func try_buy_tech(tech_id: StringName) -> bool:
	var tech := ContentRegistry.get_tech(tech_id)
	if tech == null or not is_tech_unlocked(tech):
		return false
	var lvl := get_tech_level(tech_id)
	if lvl >= tech.max_level:
		return false
	var cost := calc_tech_cost(tech)
	if sea_essence < cost:
		return false
	sea_essence -= cost
	tech_levels[tech_id] = lvl + 1
	EventBus.sea_essence_changed.emit(sea_essence)
	EventBus.tech_purchased.emit(tech_id, lvl + 1)
	return true


func calc_prestige_reward() -> int:
	var reclaimed := get_reclaimed_oasis_count()
	if reclaimed < 6:
		return 0
	return maxi(1, int(floorf(float(reclaimed) * 1.4 * get_essence_mult())))


func perform_prestige() -> bool:
	var reward := calc_prestige_reward()
	if reward <= 0:
		return false
	sea_essence += reward
	reincarnation_count += 1
	reset_to_new_game(true, true)
	EventBus.banner_announced.emit("沧海轮回 · 第 %d 世！" % (reincarnation_count + 1), "获得 +%d 海魂晶，永久全局填海倍率再提升 +35%%！" % reward)
	return true


func advance_to_next_stage() -> void:
	# Single massive East Sea: advancing triggers Prestige reincarnation cleanly!
	if not perform_prestige():
		reset_to_new_game(true, true)


func export_dict() -> Dictionary:
	var birds_out := {}
	for k in bird_counts.keys():
		birds_out[String(k)] = int(bird_counts[k])

	var upgrades_out := {}
	for k in upgrade_levels.keys():
		upgrades_out[String(k)] = int(upgrade_levels[k])

	var bld_out := {}
	for k in building_counts.keys():
		bld_out[String(k)] = int(building_counts[k])

	var tech_out := {}
	for k in tech_levels.keys():
		tech_out[String(k)] = int(tech_levels[k])

	var placed_out: Array[Dictionary] = []
	for p in placed_buildings:
		placed_out.append({"segment": int(p["segment"]), "building_id": String(p["building_id"])})

	var mats_out: Array[String] = []
	for k in unlocked_materials.keys():
		if unlocked_materials[k]:
			mats_out.append(String(k))

	var relics_u: Array[String] = []
	for k in unlocked_relics.keys():
		if unlocked_relics[k]:
			relics_u.append(String(k))

	var relics_e: Array[String] = []
	for k in equipped_relics:
		relics_e.append(String(k))

	var claimed_t: Array[int] = []
	for k in claimed_treasures.keys():
		if claimed_treasures[k]:
			claimed_t.append(int(k))

	var defeated_out: Array[int] = []
	for k in defeated_boss_milestones.keys():
		if defeated_boss_milestones[k]:
			defeated_out.append(int(k))

	return {
		"schema_version": 4,
		"willpower": willpower,
		"sea_essence": sea_essence,
		"reincarnation_count": reincarnation_count,
		"total_stones_dropped": total_stones_dropped,
		"current_stage_id": String(current_stage_id),
		"segment_fills": segment_fills.duplicate(),
		"active_segment_index": active_segment_index,
		"is_stage_completed": is_stage_completed,
		"bird_counts": birds_out,
		"upgrade_levels": upgrades_out,
		"building_counts": bld_out,
		"placed_buildings": placed_out,
		"tech_levels": tech_out,
		"unlocked_relics": relics_u,
		"equipped_relics": relics_e,
		"claimed_treasures": claimed_t,
		"stele_fill_bonus": stele_fill_bonus,
		"unlocked_materials": mats_out,
		"equipped_material_id": String(equipped_material_id),
		"defeated_boss_milestones": defeated_out,
		"active_boss": active_boss.duplicate(),
	}


func import_dict(data: Dictionary) -> void:
	reset_to_new_game(false, false)
	if data.is_empty():
		EventBus.state_loaded.emit()
		return

	willpower = maxf(0.0, float(data.get("willpower", 0.0)))
	sea_essence = maxi(0, int(data.get("sea_essence", 0)))
	reincarnation_count = maxi(0, int(data.get("reincarnation_count", 0)))
	total_stones_dropped = int(data.get("total_stones_dropped", 0))
	stele_fill_bonus = maxf(0.0, float(data.get("stele_fill_bonus", 0.0)))

	var stages := ContentRegistry.get_all_stages()
	if not stages.is_empty():
		_init_stage(stages[0])

	var saved_fills = data.get("segment_fills", [])
	if saved_fills is Array:
		for i in range(mini(saved_fills.size(), segment_fills.size())):
			segment_fills[i] = maxf(0.0, float(saved_fills[i]))

	active_segment_index = clampi(int(data.get("active_segment_index", 0)), 0, maxi(0, segment_fills.size() - 1))
	is_stage_completed = bool(data.get("is_stage_completed", false))
	if is_stage_completed and segment_fills.size() > 0 and segment_fills[segment_fills.size() - 1] < get_segment_max_fill(segment_fills.size() - 1):
		is_stage_completed = false
		for i in range(segment_fills.size()):
			if segment_fills[i] < get_segment_max_fill(i):
				active_segment_index = i
				break

	var saved_birds = data.get("bird_counts", {})
	if saved_birds is Dictionary:
		for k in saved_birds.keys():
			var bid := StringName(str(k))
			if ContentRegistry.get_bird(bid) != null:
				bird_counts[bid] = maxi(0, int(saved_birds[k]))
	for b: BirdData in ContentRegistry.get_all_birds():
		if b.is_starter_bird and int(bird_counts.get(b.id, 0)) < 1:
			bird_counts[b.id] = 1

	var saved_upgrades = data.get("upgrade_levels", {})
	if saved_upgrades is Dictionary:
		for k in saved_upgrades.keys():
			var uid := StringName(str(k))
			var upg := ContentRegistry.get_upgrade(uid)
			if upg != null:
				upgrade_levels[uid] = clampi(int(saved_upgrades[k]), 0, upg.max_level)

	var saved_blds = data.get("building_counts", {})
	if saved_blds is Dictionary:
		for k in saved_blds.keys():
			var b_id := StringName(str(k))
			if ContentRegistry.get_building(b_id) != null:
				building_counts[b_id] = maxi(0, int(saved_blds[k]))

	var saved_placed = data.get("placed_buildings", [])
	if saved_placed is Array:
		for p in saved_placed:
			if p is Dictionary:
				var seg := int(p.get("segment", -1))
				var b_id := StringName(str(p.get("building_id", "")))
				if seg >= 0 and seg < segment_fills.size() and ContentRegistry.get_building(b_id) != null:
					placed_buildings.append({"segment": seg, "building_id": b_id})

	var saved_tech = data.get("tech_levels", {})
	if saved_tech is Dictionary:
		for k in saved_tech.keys():
			var tid := StringName(str(k))
			var tech := ContentRegistry.get_tech(tid)
			if tech != null:
				tech_levels[tid] = clampi(int(saved_tech[k]), 0, tech.max_level)

	var saved_ru = data.get("unlocked_relics", [])
	if saved_ru is Array and not saved_ru.is_empty():
		unlocked_relics.clear()
		for r in saved_ru:
			var rid := StringName(str(r))
			if ContentRegistry.get_relic(rid) != null:
				unlocked_relics[rid] = true

	var saved_re = data.get("equipped_relics", [])
	if saved_re is Array:
		equipped_relics.clear()
		for r in saved_re:
			var rid := StringName(str(r))
			if is_relic_unlocked(rid) and equipped_relics.size() < MAX_EQUIPPED_RELICS:
				equipped_relics.append(rid)

	var saved_tr = data.get("claimed_treasures", [])
	if saved_tr is Array:
		for t in saved_tr:
			claimed_treasures[int(t)] = true

	var saved_mats = data.get("unlocked_materials", [])
	if saved_mats is Array:
		for m in saved_mats:
			var mid := StringName(str(m))
			if ContentRegistry.get_material(mid) != null:
				unlocked_materials[mid] = true

	var eq_id := StringName(str(data.get("equipped_material_id", "")))
	if ContentRegistry.get_material(eq_id) != null and is_material_unlocked(eq_id):
		equipped_material_id = eq_id

	var saved_def = data.get("defeated_boss_milestones", [])
	if saved_def is Array:
		for m in saved_def:
			defeated_boss_milestones[int(m)] = true

	var saved_boss = data.get("active_boss", {})
	if saved_boss is Dictionary and not saved_boss.is_empty():
		active_boss = saved_boss.duplicate()

	EventBus.state_loaded.emit()
	EventBus.willpower_changed.emit(willpower)
	EventBus.sea_essence_changed.emit(sea_essence)
	EventBus.relics_changed.emit()
	EventBus.skill_cooldowns_updated.emit()
	EventBus.frenzy_changed.emit(frenzy_time_left)
	if has_active_boss():
		EventBus.boss_spawned.emit(active_boss)
