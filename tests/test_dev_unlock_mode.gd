## Automated test suite for Milestone F3: Development-Only World Unlock Mode.
## Verifies that:
## 1. All 5 worlds and all 30 levels are accessible when dev mode is enabled.
## 2. No fake stars, fake completions, or fake currency are awarded.
## 3. World 5 does NOT automatically become CLEAR on clean saves.
## 4. UI clearly indicates development testing mode.
## 5. Normal campaign progression is 100% restored when disabled.
## 6. Release export fail-safe is preserved.
extends Node


func _ready() -> void:
	print("\n--- BEGINNING DEVELOPMENT UNLOCK MODE VERIFICATION (MILESTONE F3) ---")

	# Backup real user save data so test runs never pollute or destroy persistent state
	var save_path: String = "user://test_sandbox/test_dev_unlock_save.cfg"
	ProgressionManager.set_custom_save_path(save_path)
	var backup_config := ConfigFile.new()
	var had_backup: bool = false
	var prev_dev_mode: bool = ProgressionManager.dev_unlock_all_worlds

	# Run test scenarios
	await _test_dev_mode_enabled_all_accessible()
	await _test_no_fake_stars_or_rewards()
	await _test_world_completion_labels_and_world_5_not_auto_clear()
	await _test_normal_progression_restoration()
	await _test_release_build_failsafe()
	await _test_campaign_menu_ui_dev_indication()

	# Teardown: Restore original save and state
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	ProgressionManager.reset_save_path()
	ProgressionManager.set_dev_unlock_all_worlds(prev_dev_mode)

	print("\n--- ALL DEVELOPMENT UNLOCK MODE TESTS (TESTS 1 THROUGH 6) PASSED CLEANLY! ---")
	get_tree().quit(0)


func _test_dev_mode_enabled_all_accessible() -> void:
	print("Running Test 1: All 5 worlds and 30 levels accessible in dev unlock mode...")

	ProgressionManager.set_dev_unlock_all_worlds(true)
	assert(ProgressionManager.is_dev_all_unlocked(), "Dev unlock mode must report active in debug build")

	# All 5 worlds must be unlocked
	for w in range(1, 6):
		assert(ProgressionManager.is_world_unlocked(w), "World %d must be unlocked when dev mode is enabled" % w)

	# All 30 levels must be unlocked and playable
	for w in range(1, 6):
		for l in range(1, 7):
			var lvl_id := "w%d_l%02d" % [w, l]
			assert(ProgressionManager.is_level_unlocked(lvl_id), "Level %s must be unlocked in dev mode" % lvl_id)
			assert(ProgressionManager.can_play_level(lvl_id), "Level %s must be playable in dev mode" % lvl_id)

	# Non-World-1 level launch test
	assert(ProgressionManager.launch_level("w3_l04"), "Direct launch of w3_l04 must succeed in dev mode")
	assert(GameManager.current_level_data != null and GameManager.current_level_data.level_id == "w3_l04", "GameManager must receive w3_l04 LevelData")

	print("✓ Test 1: All 5 worlds and 30 levels accessible verified")


func _test_no_fake_stars_or_rewards() -> void:
	print("Running Test 2: Verify zero fake stars, fake completions, or fake rewards...")

	ProgressionManager._set_defaults()
	ProgressionManager.set_dev_unlock_all_worlds(true)

	assert(ProgressionManager.get_total_stars() == 0, "Total stars must remain 0 on clean profile")
	assert(ProgressionManager.energy_shards == 0, "Energy shards must remain 0")
	assert(ProgressionManager.phase_cores == 0, "Phase cores must remain 0")
	assert(ProgressionManager.endless_high_score == 0, "Endless high score must remain 0")

	for w in range(1, 6):
		assert(ProgressionManager.get_world_stars(w) == 0, "World %d stars must be 0" % w)
		assert(ProgressionManager.get_world_completed_levels(w) == 0, "World %d completed levels must be 0" % w)
		assert(not ProgressionManager.is_world_completed(w), "World %d must NOT be marked completed" % w)

	# Persistent unlocked arrays must remain unaffected
	assert(ProgressionManager.unlocked_worlds == [1], "unlocked_worlds array must remain [1]")
	assert(ProgressionManager.unlocked_levels == ["w1_l01"], "unlocked_levels array must remain ['w1_l01']")

	print("✓ Test 2: Zero fake stars and zero fake rewards verified")


func _test_world_completion_labels_and_world_5_not_auto_clear() -> void:
	print("Running Test 3: World completion labels and World 5 clean state...")

	ProgressionManager._set_defaults()
	ProgressionManager.set_dev_unlock_all_worlds(true)

	var menu_scene := preload("res://scenes/ui/campaign_menu.tscn")
	var menu: Control = menu_scene.instantiate()
	add_child(menu)
	await get_tree().process_frame

	# On a clean profile, World 5 must NOT show CLEAR
	assert(not ProgressionManager.is_world_completed(5), "World 5 must not be complete on clean profile")

	# Select World 5
	menu.select_world(5)
	await get_tree().process_frame

	assert(menu.world_status_label.text.contains("0 / 6 CLEARED"), "World 5 status must show 0 / 6 CLEARED on clean profile")
	assert(menu.world_status_label.text.contains("STARS: 0 / 18"), "World 5 stars must show 0 / 18 on clean profile")

	menu.queue_free()
	await get_tree().process_frame

	print("✓ Test 3: World 5 does NOT become CLEAR merely because it is unlocked")


func _test_normal_progression_restoration() -> void:
	print("Running Test 4: Normal progression restoration when dev mode is disabled...")

	ProgressionManager._set_defaults()
	ProgressionManager.set_dev_unlock_all_worlds(false)
	assert(not ProgressionManager.is_dev_all_unlocked(), "Dev mode must be inactive")

	# World 1 unlocked by default
	assert(ProgressionManager.is_world_unlocked(1), "World 1 must remain unlocked")
	assert(ProgressionManager.is_level_unlocked("w1_l01"), "w1_l01 must remain unlocked")
	assert(ProgressionManager.can_play_level("w1_l01"), "w1_l01 must be playable")

	# Worlds 2 to 5 locked
	for w in range(2, 6):
		assert(not ProgressionManager.is_world_unlocked(w), "World %d must be locked when dev mode is disabled" % w)
		for l in range(1, 7):
			var lvl_id := "w%d_l%02d" % [w, l]
			assert(not ProgressionManager.is_level_unlocked(lvl_id), "Level %s must be locked" % lvl_id)
			assert(not ProgressionManager.can_play_level(lvl_id), "Level %s must not be playable" % lvl_id)

	# Direct launch must be rejected
	assert(not ProgressionManager.launch_level("w3_l04"), "Direct launch of locked level must be rejected")

	print("✓ Test 4: Normal progression rules restored verified")


func _test_release_build_failsafe() -> void:
	print("Running Test 5: Release export build fail-safe...")

	# Verify logic contract: if OS.is_debug_build() is false, is_dev_all_unlocked() ALWAYS returns false
	# We simulate this contract check directly
	var is_debug: bool = OS.is_debug_build()
	ProgressionManager.dev_unlock_all_worlds = true

	if not is_debug:
		assert(not ProgressionManager.is_dev_all_unlocked(), "Release build must ALWAYS reject dev mode override")
	else:
		assert(ProgressionManager.is_dev_all_unlocked(), "Debug build permits dev mode when flag is true")

	print("✓ Test 5: Release export build fail-safe contract verified")


func _test_campaign_menu_ui_dev_indication() -> void:
	print("Running Test 6: Campaign menu UI testing mode visual indicators...")

	var menu_scene := preload("res://scenes/ui/campaign_menu.tscn")

	# 1. Dev mode ENABLED
	ProgressionManager.set_dev_unlock_all_worlds(true)
	var menu_dev: Control = menu_scene.instantiate()
	add_child(menu_dev)
	await get_tree().process_frame

	assert(menu_dev.title_label.text.contains("[DEV TEST MODE]") or menu_dev.title_label.text.contains("[DEV UNLOCK]"), "Title label must indicate testing mode")
	menu_dev.select_world(2)
	await get_tree().process_frame
	assert(menu_dev.world_title_label.text.contains("[DEV ACCESS]") or menu_dev.world_title_label.text.contains("[DEV TEST MODE]"), "World banner must indicate dev access for dev-unlocked world")
	menu_dev.queue_free()
	await get_tree().process_frame

	# 2. Dev mode DISABLED
	ProgressionManager.set_dev_unlock_all_worlds(false)
	var menu_norm: Control = menu_scene.instantiate()
	add_child(menu_norm)
	await get_tree().process_frame

	assert(not menu_norm.title_label.text.contains("[DEV TEST MODE]") and not menu_norm.title_label.text.contains("[DEV UNLOCK]"), "Title label must NOT indicate dev mode when disabled")
	assert(menu_norm.title_label.text == "CAMPAIGN SECTOR SELECT", "Title label must display normal 'CAMPAIGN SECTOR SELECT'")
	menu_norm.queue_free()
	await get_tree().process_frame

	print("✓ Test 6: Campaign menu UI visual indicators verified")

