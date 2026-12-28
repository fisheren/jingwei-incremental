extends Node

var _failures: Array[String] = []


func _ready() -> void:
	SaveSystem.auto_save_enabled = false
	_run_all_tests()
	if _failures.is_empty():
		print("ALL TESTS PASSED!")
		get_tree().quit(0)
	else:
		for f in _failures:
			push_error("TEST FAILED: " + f)
		get_tree().quit(1)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		print("[FAIL] " + msg)
	else:
		print("[PASS] " + msg)


func _run_all_tests() -> void:
	# 1. ContentRegistry data-driven loading (single massive 40-seg sea + 5 buildings + 6 relics)
	_assert(ContentRegistry.get_all_birds().size() == 6, "ContentRegistry loaded 6 birds")
	_assert(ContentRegistry.get_all_materials().size() == 5, "ContentRegistry loaded 5 materials")
	_assert(ContentRegistry.get_all_upgrades().size() == 5, "ContentRegistry loaded 5 upgrades")
	_assert(ContentRegistry.get_all_stages().size() == 1, "Consolidated into 1 massive East Sea stage")
	_assert(ContentRegistry.get_all_buildings().size() == 5, "ContentRegistry loaded 5 oasis buildings")
	_assert(ContentRegistry.get_all_techs().size() == 5, "ContentRegistry loaded 5 tech nodes")
	_assert(ContentRegistry.get_all_relics().size() == 6, "ContentRegistry loaded 6 ancient relics")

	# 2. 40-segment East Sea, Seabed Treasure chest at seg 3, Boss at seg 7
	GameState.reset_to_new_game(false)
	_assert(GameState.segment_fills.size() == 40, "Massive East Sea has 40 segments")
	var seg0_max := GameState.get_segment_max_fill(0)
	GameState.apply_drop(seg0_max + 7.0, 100.0, Vector2.ZERO, false)
	_assert(GameState.get_segment_phase(0) == GameEnums.SegmentPhase.OASIS, "Segment 0 reached OASIS")
	_assert(GameState.active_segment_index == 1, "Active segment advanced to 1")

	# Advance through seg 3 (chest unlocks 2nd relic) up to seg 7 (巡海夜叉 boss)
	for _s in range(7):
		var m := GameState.get_segment_max_fill(GameState.active_segment_index)
		GameState.apply_drop(m, 10.0, Vector2.ZERO, false)
	_assert(bool(GameState.claimed_treasures.get(3, false)), "Seabed chest at segment 3 claimed")
	_assert(GameState.unlocked_relics.size() >= 2, "Chest unlocked a new Ancient Relic")
	_assert(GameState.has_active_boss(), "Boss spawned at milestone segment 7")
	GameState.apply_drop(9999999.0, 10.0, Vector2.ZERO, false)
	_assert(not GameState.has_active_boss(), "Boss defeated")
	_assert(GameState.sea_essence >= 3, "Defeating boss awarded sea_essence")

	# 3. Active Divine Skills & Cooldowns
	_assert(GameState.try_cast_skill(&"barrage"), "Cast Skill 1: 万石齐发")
	_assert(not GameState.try_cast_skill(&"barrage"), "Skill 1 on cooldown")
	_assert(GameState.try_cast_skill(&"wind") and GameState.east_wind_time_left > 0.0, "Cast Skill 3: 借东风")

	# 4. Oasis Facilities + Adjacency Synergy (Post at seg 0 + Catapult at seg 1 => synergy >= 2.0)
	GameState.willpower = 5000.0
	_assert(GameState.try_buy_building(&"fajiu_post"), "Built fajiu_post at seg 0")
	_assert(GameState.try_buy_building(&"mohist_catapult"), "Built mohist_catapult at seg 1")
	var cat_data := ContentRegistry.get_building(&"mohist_catapult")
	_assert(GameState.get_facility_synergy_mult(1, cat_data) >= 2.0, "Adjacent Post + Catapult triggers >=2x synergy")

	# 5. Tech Tree & Save round-trip
	_assert(GameState.try_buy_tech(&"primordial_will"), "Purchased root tech primordial_will")
	var test_save_path := "user://test_save_v4.json"
	_assert(SaveSystem.save_game(test_save_path), "Saved v4 game state")
	GameState.reset_to_new_game(false)
	_assert(SaveSystem.load_game(test_save_path), "Loaded v4 game state")
	_assert(GameState.get_building_count(&"mohist_catapult") == 1, "Restored mohist_catapult")
	_assert(GameState.unlocked_relics.size() >= 2, "Restored unlocked relics")
	SaveSystem.delete_save(test_save_path)

	# 6. Main scene smoke test
	var main_packed := load("res://scenes/main.tscn") as PackedScene
	_assert(main_packed != null, "Loaded main.tscn PackedScene")
	var main_inst := main_packed.instantiate()
	add_child(main_inst)
	_assert(main_inst != null, "Instantiated main.tscn with SkillBar & Relics without error")
	main_inst.queue_free()
