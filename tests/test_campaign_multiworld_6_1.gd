## Automated test suite for Milestone 6.1: Multi-World Campaign Architecture & World Select UI.
## Validates 5-world catalog, unlock sequencing, save compatibility, safe catalog resolution,
## World Select UI states, Next Mission routing, and World 1 Neon City titles.
extends Node


func _ready() -> void:
	print("\n--- BEGINNING MILESTONE 6.1 MULTI-WORLD CAMPAIGN VERIFICATION ---")
	await get_tree().process_frame

	var isolated_path: String = "user://test_multiworld_isolated.cfg"
	ProgressionManager.set_custom_save_path(isolated_path)
	ProgressionManager._set_defaults()
	var prev_dev_mode: bool = ProgressionManager.dev_unlock_all_worlds
	ProgressionManager.set_dev_unlock_all_worlds(false)

	_test_five_world_catalog_and_stable_ids()
	_test_default_unlock_state()
	_test_sequential_level_unlocking_within_world()
	_test_world_unlock_after_sixth_level()
	_test_monotonic_replay_preservation()
	_test_rejection_of_locked_or_missing_levels()
	_test_save_migration_preservation()
	_test_corrupted_save_recovery()
	await _test_world_select_ui_states()
	await _test_next_mission_navigation_and_final_level()
	_test_world_1_title_cleanup_and_physics_invariants()

	var da := DirAccess.open("user://")
	if da and da.file_exists("test_multiworld_isolated.cfg"):
		da.remove("test_multiworld_isolated.cfg")
	ProgressionManager.reset_save_path()
	ProgressionManager.load_data()
	ProgressionManager.set_dev_unlock_all_worlds(prev_dev_mode)
	print("--- ALL MILESTONE 6.1 MULTI-WORLD TESTS PASSED SUCCESSFULLY! ---")
	get_tree().quit(0)


## Test 1: Five-world catalog structure and stable IDs (w1_l01..w5_l06).
func _test_five_world_catalog_and_stable_ids() -> void:
	print("Running Test 1: Five-world catalog structure and stable IDs...")

	assert(ProgressionManager.get_world_count() == 5, "Campaign must have exactly 5 canonical worlds")
	assert(ProgressionManager.get_total_campaign_slots() == 30, "Total campaign level slots must be 30")

	var world_names: Array[String] = [
		"Neon City",
		"Reactor Zone",
		"The Lost Sector",
		"Void Dimension",
		"Core Chamber"
	]

	for w in range(1, 6):
		var meta: Dictionary = ProgressionManager.get_world_metadata(w)
		assert(!meta.is_empty(), "World %d metadata must exist" % w)
		assert(meta.get("id", 0) == w, "World %d ID mismatch" % w)
		assert(meta.get("name", "") == world_names[w - 1], "World %d name mismatch" % w)
		assert(meta.has("subtitle") and not str(meta["subtitle"]).is_empty(), "World %d must have subtitle" % w)
		assert(meta.has("description") and not str(meta["description"]).is_empty(), "World %d must have description" % w)
		assert(meta.has("theme_path") and not str(meta["theme_path"]).is_empty(), "World %d must have theme_path" % w)
		assert(meta.has("accent_color"), "World %d must define accent_color" % w)

		var levels: Array[String] = ProgressionManager.get_levels_for_world(w)
		assert(levels.size() == 6, "World %d must have exactly 6 level slots" % w)

		for l in range(1, 7):
			var expected_id := "w%d_l%02d" % [w, l]
			assert(levels[l - 1] == expected_id, "Slot %d in World %d must be %s" % [l, w, expected_id])
			assert(ProgressionManager.LEVEL_CATALOG.has(expected_id), "Catalog must register %s" % expected_id)

			# Verify all 5 worlds (all 30 levels) exist on disk
			assert(ProgressionManager.has_level_resource(expected_id), "World %d level %s must exist on disk" % [w, expected_id])

	print("✓ Test 1: Five-world catalog structure, stable IDs, and full 30-level campaign resources verified")


## Test 2: Default unlock state.
func _test_default_unlock_state() -> void:
	print("Running Test 2: Default unlock state...")

	ProgressionManager._set_defaults()

	assert(ProgressionManager.is_world_unlocked(1), "World 1 must be unlocked by default")
	assert(ProgressionManager.is_level_unlocked("w1_l01"), "w1_l01 must be unlocked by default")
	assert(ProgressionManager.can_play_level("w1_l01"), "w1_l01 must be playable by default")

	# World 1 Levels 2-6 must be locked initially
	for l in range(2, 7):
		var id := "w1_l%02d" % l
		assert(not ProgressionManager.is_level_unlocked(id), "Level %s must be locked initially" % id)
		assert(not ProgressionManager.can_play_level(id), "Level %s must not be playable initially" % id)

	# Worlds 2-5 and all their levels must be locked initially
	for w in range(2, 6):
		assert(not ProgressionManager.is_world_unlocked(w), "World %d must be locked initially" % w)
		for l in range(1, 7):
			var id := "w%d_l%02d" % [w, l]
			assert(not ProgressionManager.is_level_unlocked(id), "Level %s must be locked initially" % id)
			assert(not ProgressionManager.can_play_level(id), "Level %s must not be playable initially" % id)

	print("✓ Test 2: Default unlock state verified (World 1 & Level 1 unlocked, all others locked)")


## Test 3: Sequential level unlocking within a world.
func _test_sequential_level_unlocking_within_world() -> void:
	print("Running Test 3: Sequential level unlocking within a world...")

	ProgressionManager._set_defaults()

	# Complete Level 1
	ProgressionManager.record_level_completion("w1_l01", 3, 42.0, ["reach_gate", "max_flips", "time_limit"])
	assert(ProgressionManager.is_level_unlocked("w1_l02"), "w1_l02 must unlock after completing w1_l01")
	assert(ProgressionManager.can_play_level("w1_l02"), "w1_l02 must be playable once unlocked")
	assert(not ProgressionManager.is_level_unlocked("w1_l03"), "w1_l03 must remain locked")

	# Complete Level 2
	ProgressionManager.record_level_completion("w1_l02", 2, 50.0, ["reach_gate"])
	assert(ProgressionManager.is_level_unlocked("w1_l03"), "w1_l03 must unlock after completing w1_l02")
	assert(ProgressionManager.can_play_level("w1_l03"), "w1_l03 must be playable once unlocked")
	assert(not ProgressionManager.is_level_unlocked("w1_l04"), "w1_l04 must remain locked")

	# Complete Levels 3, 4, 5 sequentially
	ProgressionManager.record_level_completion("w1_l03", 3, 52.0, ["reach_gate", "max_flips"])
	ProgressionManager.record_level_completion("w1_l04", 3, 58.0, ["reach_gate", "max_flips"])
	ProgressionManager.record_level_completion("w1_l05", 3, 62.0, ["reach_gate", "max_flips"])

	assert(ProgressionManager.is_level_unlocked("w1_l06"), "w1_l06 must unlock after completing w1_l05")
	assert(ProgressionManager.can_play_level("w1_l06"), "w1_l06 must be playable once unlocked")

	print("✓ Test 3: Sequential unlocking within World 1 verified")


## Test 4: World unlock after completing previous world's sixth level.
func _test_world_unlock_after_sixth_level() -> void:
	print("Running Test 4: World unlock after completing World N Level 6...")

	ProgressionManager._set_defaults()
	assert(not ProgressionManager.is_world_unlocked(2), "World 2 must be locked before completing World 1 Level 6")

	# Complete World 1 Levels 1-5
	for i in range(1, 6):
		ProgressionManager.record_level_completion("w1_l%02d" % i, 3, 40.0, ["reach_gate", "max_flips"])

	# Complete World 1 Level 6
	ProgressionManager.record_level_completion("w1_l06", 3, 69.5, ["reach_gate", "max_flips", "time_limit"])

	assert(ProgressionManager.is_world_unlocked(2), "Completing w1_l06 must unlock World 2")
	assert(ProgressionManager.is_level_unlocked("w2_l01"), "Completing w1_l06 must unlock w2_l01 in progression")

	# World 2 Level 1 is authored and playable
	assert(ProgressionManager.has_level_resource("w2_l01"), "w2_l01 must have .tres resource on disk")
	assert(ProgressionManager.can_play_level("w2_l01"), "can_play_level must accept authored and unlocked w2_l01")

	# Complete World 2 levels sequentially up to w2_l06
	ProgressionManager.record_level_completion("w2_l01", 3, 45.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w2_l02", 3, 50.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w2_l03", 3, 54.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w2_l04", 3, 58.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w2_l05", 3, 62.0, ["reach_gate", "max_flips", "time_limit"])
	assert(not ProgressionManager.is_world_unlocked(3), "World 3 must be locked before completing w2_l06")

	# Complete World 2 Level 6 -> unlocks World 3 and w3_l01
	ProgressionManager.record_level_completion("w2_l06", 3, 68.0, ["reach_gate", "max_flips", "time_limit"])
	assert(ProgressionManager.is_world_unlocked(3), "Completing w2_l06 must unlock World 3")
	assert(ProgressionManager.is_level_unlocked("w3_l01"), "Completing w2_l06 must unlock w3_l01 in progression")

	# World 3 Level 1 is authored and playable
	assert(ProgressionManager.has_level_resource("w3_l01"), "w3_l01 must have .tres resource on disk")
	assert(ProgressionManager.can_play_level("w3_l01"), "can_play_level must accept authored and unlocked w3_l01")

	# Complete World 3 levels sequentially up to w3_l06
	ProgressionManager.record_level_completion("w3_l01", 3, 45.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w3_l02", 3, 50.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w3_l03", 3, 54.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w3_l04", 3, 58.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w3_l05", 3, 62.0, ["reach_gate", "max_flips", "time_limit"])
	assert(not ProgressionManager.is_world_unlocked(4), "World 4 must be locked before completing w3_l06")

	# Complete World 3 Level 6 -> unlocks World 4 and w4_l01
	ProgressionManager.record_level_completion("w3_l06", 3, 68.0, ["reach_gate", "max_flips", "time_limit"])
	assert(ProgressionManager.is_world_unlocked(4), "Completing w3_l06 must unlock World 4")
	assert(ProgressionManager.is_level_unlocked("w4_l01"), "Completing w3_l06 must unlock w4_l01 in progression")

	# World 5 must still be locked
	assert(not ProgressionManager.is_world_unlocked(5), "World 5 must remain locked")

	# World 4 Level 1 is authored and playable
	assert(ProgressionManager.has_level_resource("w4_l01"), "w4_l01 must have .tres resource on disk")
	assert(ProgressionManager.can_play_level("w4_l01"), "can_play_level must accept authored and unlocked w4_l01")

	# Complete World 4 levels sequentially up to w4_l06
	ProgressionManager.record_level_completion("w4_l01", 3, 45.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w4_l02", 3, 50.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w4_l03", 3, 54.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w4_l04", 3, 58.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w4_l05", 3, 62.0, ["reach_gate", "max_flips", "time_limit"])
	assert(not ProgressionManager.is_world_unlocked(5), "World 5 must be locked before completing w4_l06")

	# Complete World 4 Level 6 -> unlocks World 5 and w5_l01
	ProgressionManager.record_level_completion("w4_l06", 3, 68.0, ["reach_gate", "max_flips", "time_limit"])
	assert(ProgressionManager.is_world_unlocked(5), "Completing w4_l06 must unlock World 5")
	assert(ProgressionManager.is_level_unlocked("w5_l01"), "Completing w4_l06 must unlock w5_l01 in progression")

	# World 5 Level 1 is authored and playable
	assert(ProgressionManager.has_level_resource("w5_l01"), "w5_l01 must have .tres resource on disk")
	assert(ProgressionManager.can_play_level("w5_l01"), "can_play_level must accept authored and unlocked w5_l01")

	# Complete World 5 levels sequentially up to w5_l05
	ProgressionManager.record_level_completion("w5_l01", 3, 46.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w5_l02", 3, 51.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w5_l03", 3, 55.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w5_l04", 3, 60.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w5_l05", 3, 64.0, ["reach_gate", "max_flips", "time_limit"])
	assert(not ProgressionManager.is_campaign_completed(), "Campaign must not be marked complete before w5_l06")

	# Complete Capstone w5_l06 -> Completes the entire Campaign!
	ProgressionManager.record_level_completion("w5_l06", 3, 72.0, ["reach_gate", "max_flips", "time_limit"])
	assert(ProgressionManager.is_campaign_completed(), "Completing w5_l06 must mark campaign as completed")
	assert(ProgressionManager.is_world_completed(5), "World 5 must be completed")
	assert(ProgressionManager.is_final_campaign_level("w5_l06"), "w5_l06 must be recognized as final level")
	assert(ProgressionManager.get_next_level_id("w5_l06") == "", "Next level after w5_l06 must be empty")

	print("✓ Test 4: World 5 playability, sequential unlocking, and campaign completion verified")


## Test 5: Replayability of previously unlocked levels with monotonic preservation.
func _test_monotonic_replay_preservation() -> void:
	print("Running Test 5: Replayability and monotonic preservation...")

	ProgressionManager._set_defaults()
	ProgressionManager.record_level_completion("w1_l01", 3, 41.5, ["reach_gate", "max_flips", "time_limit"])

	# Replay with worse performance (1 star, 59.0s time, fewer objectives)
	ProgressionManager.record_level_completion("w1_l01", 1, 59.0, ["reach_gate"])

	var rec: Dictionary = ProgressionManager.get_level_record("w1_l01")
	assert(rec.get("completed", false) == true, "Level must remain completed")
	assert(rec.get("stars", 0) == 3, "Stars must remain at best (3), got %d" % rec.get("stars", 0))
	assert(abs(float(rec.get("best_time", 0.0)) - 41.5) < 0.01, "Best time must remain fastest (41.5s), got %f" % rec.get("best_time", 0.0))
	assert(rec.get("objectives", []).size() == 3, "All 3 objectives must remain preserved")

	# Level 1 remains unlocked and playable
	assert(ProgressionManager.is_level_unlocked("w1_l01"), "Level 1 must remain unlocked on replay")
	assert(ProgressionManager.can_play_level("w1_l01"), "Level 1 must remain playable on replay")

	print("✓ Test 5: Replayability and monotonic record preservation verified")


## Test 6: Rejection of locked or missing levels.
func _test_rejection_of_locked_or_missing_levels() -> void:
	print("Running Test 6: Rejection of locked or missing levels...")

	ProgressionManager._set_defaults()

	# Locked level rejection
	assert(not ProgressionManager.can_play_level("w1_l04"), "Locked level w1_l04 must return can_play_level = false")
	assert(not ProgressionManager.launch_level("w1_l04"), "Locked level w1_l04 must return launch_level = false")

	# Unauthored future world level rejection
	assert(not ProgressionManager.can_play_level("w3_l01"), "Unauthored level w3_l01 must return can_play_level = false")
	assert(not ProgressionManager.launch_level("w3_l01"), "Unauthored level w3_l01 must return launch_level = false")

	# Completely invalid/nonexistent ID
	assert(not ProgressionManager.can_play_level("invalid_level_99"), "Invalid level must return can_play_level = false")
	assert(not ProgressionManager.launch_level("invalid_level_99"), "Invalid level must return launch_level = false")
	assert(ProgressionManager.get_level_data("invalid_level_99") == null, "get_level_data for invalid level must return null")

	print("✓ Test 6: Defensive rejection of locked, missing, and invalid levels verified")


## Test 7: Preservation of World 1 progress across save migration.
func _test_save_migration_preservation() -> void:
	print("Running Test 7: Save migration and progress preservation...")

	var save_path: String = ProgressionManager.current_save_path
	var backup := ConfigFile.new()
	var had_backup: bool = (backup.load(save_path) == OK)

	# Write simulated pre-existing save with World 1 progress
	var test_config := ConfigFile.new()
	test_config.set_value("meta", "save_version", 2)
	test_config.set_value("records", "endless_high_score", 12500)
	test_config.set_value("progression", "unlocked_worlds", [1])
	test_config.set_value("progression", "unlocked_levels", ["w1_l01", "w1_l02", "w1_l03"])
	test_config.set_value("progression", "energy_shards", 350)
	test_config.set_value("progression", "phase_cores", 2)
	test_config.set_value("progression", "collected_phase_cores", ["core_01", "core_02"])
	test_config.set_value("levels", "records", {
		"w1_l01": { "completed": true, "stars": 3, "best_time": 39.8, "objectives": ["reach_gate", "max_flips", "time_limit"] },
		"w1_l02": { "completed": true, "stars": 2, "best_time": 48.2, "objectives": ["reach_gate", "max_flips"] }
	})
	test_config.set_value("audio", "bgm_volume", 0.55)
	test_config.set_value("audio", "sfx_volume", 0.75)
	test_config.save(save_path)

	# Load data via ProgressionManager
	ProgressionManager.load_data()

	assert(ProgressionManager.endless_high_score == 12500, "High score must be preserved")
	assert(ProgressionManager.energy_shards == 350, "Energy shards must be preserved")
	assert(ProgressionManager.phase_cores == 2, "Phase cores must be preserved")
	assert(ProgressionManager.is_level_unlocked("w1_l03"), "w1_l03 must remain unlocked")
	assert(ProgressionManager.get_level_stars("w1_l01") == 3, "w1_l01 stars must remain 3")
	assert(ProgressionManager.get_level_stars("w1_l02") == 2, "w1_l02 stars must remain 2")

	# Restore original backup if existed
	if had_backup:
		backup.save(save_path)
		ProgressionManager.load_data()
	else:
		DirAccess.remove_absolute(save_path)

	print("✓ Test 7: Save migration and data integrity preservation verified")


## Test 8: Corrupted or partially missing save fields.
func _test_corrupted_save_recovery() -> void:
	print("Running Test 8: Corrupted or partially missing save fields...")

	var save_path: String = ProgressionManager.current_save_path
	var backup := ConfigFile.new()
	var had_backup: bool = (backup.load(save_path) == OK)

	# Write corrupted save file with malformed types
	var corrupt_config := ConfigFile.new()
	corrupt_config.set_value("meta", "save_version", 2)
	corrupt_config.set_value("progression", "unlocked_worlds", "NOT_AN_ARRAY")
	corrupt_config.set_value("progression", "unlocked_levels", [])
	corrupt_config.set_value("levels", "records", 12345) # Not a dictionary
	corrupt_config.save(save_path)

	# Load corrupted data
	ProgressionManager.load_data()

	# Verify defensive repair
	assert(ProgressionManager.is_world_unlocked(1), "Defensive repair must ensure World 1 is unlocked")
	assert(ProgressionManager.is_level_unlocked("w1_l01"), "Defensive repair must ensure w1_l01 is unlocked")
	assert(ProgressionManager.can_play_level("w1_l01"), "w1_l01 must be playable after corrupt recovery")
	assert(ProgressionManager.level_records is Dictionary, "level_records must be repaired to a Dictionary")

	# Restore backup
	if had_backup:
		backup.save(save_path)
		ProgressionManager.load_data()
	else:
		DirAccess.remove_absolute(save_path)

	print("✓ Test 8: Defensive recovery from malformed/corrupted save fields verified")


## Test 9: World Select UI states for locked, unlocked, and completed worlds.
func _test_world_select_ui_states() -> void:
	print("Running Test 9: World Select UI states...")

	var save_path: String = ProgressionManager.current_save_path
	var backup := ConfigFile.new()
	var had_backup: bool = (backup.load(save_path) == OK)

	ProgressionManager._set_defaults()

	var menu_scene := preload("res://scenes/ui/campaign_menu.tscn")
	var menu: Control = menu_scene.instantiate()
	add_child(menu)
	await get_tree().process_frame

	# Check WorldBar has 5 tabs
	assert(menu.world_bar != null, "WorldBar must exist in CampaignMenu")
	assert(menu.world_bar.get_child_count() == 5, "WorldBar must contain 5 world tabs, got %d" % menu.world_bar.get_child_count())

	# Initial state: World 1 selected, LevelGrid has 6 cards
	assert(menu.selected_world_id == 1, "Initial selected world must be 1")
	assert(menu.level_grid.get_child_count() == 6, "LevelGrid must contain 6 cards for World 1")

	# World 1 Level 1 card is enabled, cards 2-6 disabled
	var card_1: PanelContainer = menu.level_grid.get_child(0)
	var btn_1: Button = _find_first_button(card_1)
	assert(btn_1 != null and not btn_1.disabled, "Level 1 button must be enabled")

	for i in range(1, 6):
		var card: PanelContainer = menu.level_grid.get_child(i)
		var btn: Button = _find_first_button(card)
		assert(btn != null and btn.disabled, "Level %d button must be disabled initially" % (i + 1))

	# Unlock World 2 and select it
	ProgressionManager.unlock_world(2)
	menu.select_world(2)
	await get_tree().process_frame

	assert(menu.selected_world_id == 2, "Selected world must be 2")
	assert(menu.level_grid.get_child_count() == 6, "LevelGrid must contain 6 cards for World 2")

	# World 2 Level 1 is authored and unlocked, must be enabled
	var w2_card_1: PanelContainer = menu.level_grid.get_child(0)
	var w2_btn_1: Button = _find_first_button(w2_card_1)
	assert(w2_btn_1 != null and not w2_btn_1.disabled, "Authored and unlocked w2_l01 button must be enabled")

	# Unlock World 3: authored and unlocked on disk, so button must be enabled
	ProgressionManager.unlock_world(3)
	menu.select_world(3)
	await get_tree().process_frame
	assert(menu.selected_world_id == 3, "Selected world must be 3")
	var w3_card_1: PanelContainer = menu.level_grid.get_child(0)
	var w3_btn_1: Button = _find_first_button(w3_card_1)
	assert(w3_btn_1 != null and not w3_btn_1.disabled, "Authored and unlocked w3_l01 button must be enabled")

	# Unlock World 4: authored and unlocked on disk, so button must be enabled
	ProgressionManager.unlock_world(4)
	menu.select_world(4)
	await get_tree().process_frame
	assert(menu.selected_world_id == 4, "Selected world must be 4")
	var w4_card_1: PanelContainer = menu.level_grid.get_child(0)
	var w4_btn_1: Button = _find_first_button(w4_card_1)
	assert(w4_btn_1 != null and not w4_btn_1.disabled, "Authored and unlocked w4_l01 button must be enabled")

	# Unlock World 5: authored and unlocked on disk, so button must be enabled
	ProgressionManager.unlock_world(5)
	menu.select_world(5)
	await get_tree().process_frame
	assert(menu.selected_world_id == 5, "Selected world must be 5")
	var w5_card_1: PanelContainer = menu.level_grid.get_child(0)
	var w5_btn_1: Button = _find_first_button(w5_card_1)
	assert(w5_btn_1 != null and not w5_btn_1.disabled, "Authored and unlocked w5_l01 button must be enabled")

	menu.queue_free()
	await get_tree().process_frame

	if had_backup:
		backup.save(save_path)
		ProgressionManager.load_data()
	else:
		DirAccess.remove_absolute(save_path)

	print("✓ Test 9: World Select UI tabs, 6-card grid, and unauthored button safety verified")


## Test 10: Next Mission navigation, including final campaign level.
func _test_next_mission_navigation_and_final_level() -> void:
	print("Running Test 10: Next Mission navigation and final campaign level...")

	# Sequencing tests
	assert(ProgressionManager.get_next_level_id("w1_l01") == "w1_l02", "Next after w1_l01 must be w1_l02")
	assert(ProgressionManager.get_next_level_id("w1_l05") == "w1_l06", "Next after w1_l05 must be w1_l06")
	assert(ProgressionManager.get_next_level_id("w1_l06") == "w2_l01", "Next after w1_l06 must cross into w2_l01")
	assert(ProgressionManager.get_next_level_id("w4_l06") == "w5_l01", "Next after w4_l06 must cross into w5_l01")
	assert(ProgressionManager.get_next_level_id("w5_l05") == "w5_l06", "Next after w5_l05 must be w5_l06")
	assert(ProgressionManager.get_next_level_id("w5_l06") == "", "Next after final level w5_l06 must be empty string")
	assert(ProgressionManager.is_final_campaign_level("w5_l06"), "w5_l06 must be recognized as final campaign level")

	# Victory Panel UI tests
	var hud_scene := preload("res://scenes/ui/hud.tscn")
	var hud: CanvasLayer = hud_scene.instantiate()
	add_child(hud)
	await get_tree().process_frame

	# Simulate victory on Level 1
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = ProgressionManager.get_level_data("w1_l01")
	GameManager.current_state = GameManager.State.PLAYING

	GameManager.trigger_level_victory({
		"stars": 3,
		"time": 40.0,
		"completed_objectives": ["reach_gate", "max_flips", "time_limit"],
		"objective_statuses": []
	})

	assert(hud.victory_panel.visible, "Victory panel must be visible")
	assert(hud.victory_continue_button.text == "NEXT MISSION", "Continue button must display 'NEXT MISSION' on level 1 victory, got: %s" % hud.victory_continue_button.text)

	# Simulate victory on Level 6 (Sector Clear)
	GameManager.current_level_data = ProgressionManager.get_level_data("w1_l06")
	GameManager.current_state = GameManager.State.PLAYING

	GameManager.trigger_level_victory({
		"stars": 3,
		"time": 68.0,
		"completed_objectives": ["reach_gate", "max_flips", "time_limit"],
		"objective_statuses": []
	})

	assert(hud.victory_continue_button.text == "NEXT WORLD", "Continue button must display 'NEXT WORLD' on level 6 victory, got: %s" % hud.victory_continue_button.text)

	get_tree().paused = false
	GameManager.current_state = GameManager.State.READY
	hud.queue_free()
	await get_tree().process_frame

	print("✓ Test 10: Next Mission routing, cross-world transition, and final level termination verified")


## Test 11: World 1 title cleanup without gameplay data changes.
func _test_world_1_title_cleanup_and_physics_invariants() -> void:
	print("Running Test 11: World 1 title cleanup and physics invariants...")

	var l3: LevelData = ProgressionManager.get_level_data("w1_l03")
	assert(l3 != null, "w1_l03 must load")
	assert(l3.title == "CIRCUIT BREACH", "Level 3 title must be CIRCUIT BREACH, got: %s" % l3.title)
	assert(l3.target_distance == 1250.0, "Level 3 distance must remain 1250m")
	assert(l3.par_time == 58.0, "Level 3 par time must remain 58s")
	assert(l3.curated_timeline.size() == 10, "Level 3 must retain all 10 curated hazards")

	var l4: LevelData = ProgressionManager.get_level_data("w1_l04")
	assert(l4 != null, "w1_l04 must load")
	assert(l4.title == "DISTRICT RUNNER", "Level 4 title must be DISTRICT RUNNER, got: %s" % l4.title)
	assert(l4.target_distance == 1450.0, "Level 4 distance must remain 1450m")
	assert(l4.par_time == 64.0, "Level 4 par time must remain 64s")
	assert(l4.curated_timeline.size() == 11, "Level 4 must retain all 11 curated hazards (Milestone B removed 2 premature dual-gates)")

	var l5: LevelData = ProgressionManager.get_level_data("w1_l05")
	assert(l5 != null, "w1_l05 must load")
	assert(l5.title == "SKYLINE OVERDRIVE", "Level 5 title must be SKYLINE OVERDRIVE, got: %s" % l5.title)
	assert(l5.target_distance == 1650.0, "Level 5 distance must remain 1650m")
	assert(l5.par_time == 68.0, "Level 5 par time must remain 68s")
	assert(l5.curated_timeline.size() == 12, "Level 5 must retain all 12 curated hazards")

	var l6: LevelData = ProgressionManager.get_level_data("w1_l06")
	assert(l6 != null, "w1_l06 must load")
	assert(l6.title == "METROPOLIS APEX", "Level 6 title must be METROPOLIS APEX, got: %s" % l6.title)
	assert(l6.target_distance == 1900.0, "Level 6 distance must remain 1900m")
	assert(l6.par_time == 76.0, "Level 6 par time must remain 76s")
	assert(l6.curated_timeline.size() == 15, "Level 6 must retain all 15 curated hazards")

	print("✓ Test 11: World 1 title cleanup verified with 100% preservation of gameplay and obstacle timelines")


func _find_first_button(node: Node) -> Button:
	for child in node.get_children():
		if child is Button:
			return child
		var sub := _find_first_button(child)
		if sub:
			return sub
	return null
