extends Node

const BIRDS_DIR := "res://data/birds"
const MATERIALS_DIR := "res://data/materials"
const UPGRADES_DIR := "res://data/upgrades"
const STAGES_DIR := "res://data/stages"
const BUILDINGS_DIR := "res://data/buildings"
const TECH_DIR := "res://data/tech"
const RELICS_DIR := "res://data/relics"

var _birds_by_id: Dictionary = {}
var _birds_list: Array[BirdData] = []

var _materials_by_id: Dictionary = {}
var _materials_list: Array[MaterialData] = []

var _upgrades_by_id: Dictionary = {}
var _upgrades_list: Array[UpgradeData] = []

var _stages_by_id: Dictionary = {}
var _stages_list: Array[SeaStageData] = []

var _buildings_by_id: Dictionary = {}
var _buildings_list: Array[BuildingData] = []

var _tech_by_id: Dictionary = {}
var _tech_list: Array[TechNodeData] = []

var _relics_by_id: Dictionary = {}
var _relics_list: Array[RelicData] = []


func _ready() -> void:
	reload_all()


func reload_all() -> void:
	_birds_by_id.clear()
	_birds_list.clear()
	for res in _load_resources_in_dir(BIRDS_DIR):
		if res is BirdData and res.id != &"":
			_birds_by_id[res.id] = res
			_birds_list.append(res)
	_birds_list.sort_custom(func(a: BirdData, b: BirdData) -> bool: return a.sort_order < b.sort_order)

	_materials_by_id.clear()
	_materials_list.clear()
	for res in _load_resources_in_dir(MATERIALS_DIR):
		if res is MaterialData and res.id != &"":
			_materials_by_id[res.id] = res
			_materials_list.append(res)
	_materials_list.sort_custom(func(a: MaterialData, b: MaterialData) -> bool: return a.sort_order < b.sort_order)

	_upgrades_by_id.clear()
	_upgrades_list.clear()
	for res in _load_resources_in_dir(UPGRADES_DIR):
		if res is UpgradeData and res.id != &"":
			_upgrades_by_id[res.id] = res
			_upgrades_list.append(res)
	_upgrades_list.sort_custom(func(a: UpgradeData, b: UpgradeData) -> bool: return a.sort_order < b.sort_order)

	_stages_by_id.clear()
	_stages_list.clear()
	for res in _load_resources_in_dir(STAGES_DIR):
		if res is SeaStageData and res.id != &"":
			_stages_by_id[res.id] = res
			_stages_list.append(res)
	_stages_list.sort_custom(func(a: SeaStageData, b: SeaStageData) -> bool: return a.sort_order < b.sort_order)

	_buildings_by_id.clear()
	_buildings_list.clear()
	for res in _load_resources_in_dir(BUILDINGS_DIR):
		if res is BuildingData and res.id != &"":
			_buildings_by_id[res.id] = res
			_buildings_list.append(res)
	_buildings_list.sort_custom(func(a: BuildingData, b: BuildingData) -> bool: return a.sort_order < b.sort_order)

	_tech_by_id.clear()
	_tech_list.clear()
	for res in _load_resources_in_dir(TECH_DIR):
		if res is TechNodeData and res.id != &"":
			_tech_by_id[res.id] = res
			_tech_list.append(res)
	_tech_list.sort_custom(func(a: TechNodeData, b: TechNodeData) -> bool: return a.sort_order < b.sort_order)

	_relics_by_id.clear()
	_relics_list.clear()
	for res in _load_resources_in_dir(RELICS_DIR):
		if res is RelicData and res.id != &"":
			_relics_by_id[res.id] = res
			_relics_list.append(res)
	_relics_list.sort_custom(func(a: RelicData, b: RelicData) -> bool: return a.sort_order < b.sort_order)


func _load_resources_in_dir(dir_path: String) -> Array[Resource]:
	var results: Array[Resource] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_warning("ContentRegistry: cannot open directory %s" % dir_path)
		return results

	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			var clean_name := file_name.trim_suffix(".remap")
			if clean_name.ends_with(".tres") or clean_name.ends_with(".res"):
				var full_path := dir_path.path_join(clean_name)
				var loaded := ResourceLoader.load(full_path)
				if loaded != null:
					results.append(loaded)
		file_name = dir.get_next()
	dir.list_dir_end()
	return results


func get_bird(id: StringName) -> BirdData:
	return _birds_by_id.get(id, null)


func get_all_birds() -> Array[BirdData]:
	return _birds_list


func get_material(id: StringName) -> MaterialData:
	return _materials_by_id.get(id, null)


func get_all_materials() -> Array[MaterialData]:
	return _materials_list


func get_upgrade(id: StringName) -> UpgradeData:
	return _upgrades_by_id.get(id, null)


func get_all_upgrades() -> Array[UpgradeData]:
	return _upgrades_list


func get_stage(id: StringName) -> SeaStageData:
	return _stages_by_id.get(id, null)


func get_all_stages() -> Array[SeaStageData]:
	return _stages_list


func get_building(id: StringName) -> BuildingData:
	return _buildings_by_id.get(id, null)


func get_all_buildings() -> Array[BuildingData]:
	return _buildings_list


func get_tech(id: StringName) -> TechNodeData:
	return _tech_by_id.get(id, null)


func get_all_techs() -> Array[TechNodeData]:
	return _tech_list


func get_relic(id: StringName) -> RelicData:
	return _relics_by_id.get(id, null)


func get_all_relics() -> Array[RelicData]:
	return _relics_list


func get_next_stage(current_id: StringName) -> SeaStageData:
	for i in range(_stages_list.size()):
		if _stages_list[i].id == current_id:
			if i + 1 < _stages_list.size():
				return _stages_list[i + 1]
			return _stages_list[0]
	return _stages_list[0] if not _stages_list.is_empty() else null
