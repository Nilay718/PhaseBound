## Comprehensive Verification Suite for Campaign Progression Unlocks & Dev Gate Rules.
## Runs headlessly in test sandbox (user://test_sandbox/).
extends Node

const SANDBOX_SAVE: String = "user://test_sandbox/test_unlock_rules_save.cfg"
const LIVE_SAVE_PATH: String = "user://phasebound_save.cfg"
var live_save_initial_hash: String = ""


func _ready() -> void:
	print("\n========================================================")
	print("--- BEGINNING CAMPAIGN UNLOCK RULES VERIFICATION ---")
	print("========================================================")

	_verify_live_save_unmodified("Startup")

	# Isolate to sandbox
	ProgressionManager.set_custom_save_path(SANDBOX_SAVE)

	await _test_default_clean_unlock_state()
	await _test_locked_level_launch_rejection()
	await _test_sequential_level_progression()
	await _test_world_completion_unlocks_next_world()
	await _test_dev_mode_activation_and_deactivation()
	await _test_campaign_menu_ui_normal_vs_dev()
	await _test_reset_all_progress_reverts_to_locked()

	# Cleanup
	if FileAccess.file_exists(SANDBOX_SAVE):
		DirAccess.remove_absolute(SANDBOX_SAVE)
	ProgressionManager.reset_save_path()

	_verify_live_save_unmodified("Teardown")

	print("\n========================================================")
	print("--- ALL CAMPAIGN UNLOCK RULES TESTS PASSED CLEANLY! ---")
	print("========================================================")
	get_tree().quit(0)


func _verify_live_save_unmodified(phase: String) -> void:
	var abs_live_path: String = ProjectSettings.globalize_path(LIVE_SAVE_PATH)
	if not FileAccess.file_exists(abs_live_path):
		return
	var fa := FileAccess.open(abs_live_path, FileAccess.READ)
	assert(fa != null, "Must be able to read live save file")
	var content := fa.get_buffer(fa.get_length())
	fa.close()
	var current_hash := content.hex_encode() # Use raw buffer hex as deterministic check
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(content)
	var sha := ctx.finish().hex_encode()

	if live_save_initial_hash.is_empty():
		live_save_initial_hash = sha
		print("[LiveSaveGuard] %s baseline SHA-256: %s" % [phase, sha])
	else:
		assert(sha == live_save_initial_hash, "[LiveSaveGuard] FATAL: Live save was modified! Baseline: %s, Current: %s" % [live_save_initial_hash, sha])
		print("[LiveSaveGuard] %s check: Live save 100%% untouched (SHA-256 matches baseline)" % phase)


func _test_default_clean_unlock_state() -> void:
	print("Test 1: Verifying default clean progression unlock state...")
	ProgressionManager._set_defaults()

	assert(!ProgressionManager.is_dev_all_unlocked(), "Dev unlock bypass must be false by default")
	assert(ProgressionManager.is_world_unlocked(1), "World 1 must be unlocked by default")

	for w in range(2, 6):
		assert(!ProgressionManager.is_world_unlocked(w), "World %d must be locked by default" % w)

	assert(ProgressionManager.is_level_unlocked("w1_l01"), "w1_l01 must be unlocked by default")
	assert(ProgressionManager.can_play_level("w1_l01"), "w1_l01 must be playable by default")

	for l in range(2, 7):
		var lvl_id := "w1_l%02d" % l
		assert(!ProgressionManager.is_level_unlocked(lvl_id), "%s must be locked by default" % lvl_id)
		assert(!ProgressionManager.can_play_level(lvl_id), "%s must not be playable by default" % lvl_id)

	for w in range(2, 6):
		for l in range(1, 7):
			var lvl_id := "w%d_l%02d" % [w, l]
			assert(!ProgressionManager.is_level_unlocked(lvl_id), "%s in locked world must be locked" % lvl_id)
			assert(!ProgressionManager.can_play_level(lvl_id), "%s in locked world must not be playable" % lvl_id)

	print("  ✓ Test 1 passed: Only W1L01 is unlocked in clean state.")


func _test_locked_level_launch_rejection() -> void:
	print("Test 2: Verifying rejection of launching locked levels...")
	ProgressionManager._set_defaults()

	assert(!ProgressionManager.launch_level("w1_l02"), "Launching locked w1_l02 must be rejected")
	assert(!ProgressionManager.launch_level("w2_l01"), "Launching locked w2_l01 must be rejected")
	assert(!ProgressionManager.launch_level("w5_l06"), "Launching locked w5_l06 must be rejected")

	# Launching unlocked W1L01 must succeed
	assert(ProgressionManager.launch_level("w1_l01"), "Launching unlocked w1_l01 must succeed")
	assert(GameManager.current_mode == GameManager.GameMode.CAMPAIGN, "GameManager mode must be CAMPAIGN")
	assert(GameManager.current_level_data != null and GameManager.current_level_data.level_id == "w1_l01", "LevelData must be w1_l01")

	print("  ✓ Test 2 passed: Locked levels cannot be launched; unlocked level launches properly.")


func _test_sequential_level_progression() -> void:
	print("Test 3: Verifying completing level unlocks next level in sequence...")
	ProgressionManager._set_defaults()

	# Complete W1L01
	ProgressionManager.record_level_completion("w1_l01", 3, 42.0, ["obj_clear", "obj_shards", "obj_par"])
	assert(ProgressionManager.is_level_unlocked("w1_l02"), "Completing w1_l01 must unlock w1_l02")
	assert(ProgressionManager.can_play_level("w1_l02"), "w1_l02 must now be playable")
	assert(!ProgressionManager.is_level_unlocked("w1_l03"), "w1_l03 must still be locked")

	# Complete W1L02
	ProgressionManager.record_level_completion("w1_l02", 2, 50.0, ["obj_clear"])
	assert(ProgressionManager.is_level_unlocked("w1_l03"), "Completing w1_l02 must unlock w1_l03")
	assert(!ProgressionManager.is_level_unlocked("w1_l04"), "w1_l04 must still be locked")

	print("  ✓ Test 3 passed: Sequential progression unlocks one level at a time.")


func _test_world_completion_unlocks_next_world() -> void:
	print("Test 4: Verifying completing World 1 Level 6 unlocks World 2 and W2L01...")
	ProgressionManager._set_defaults()

	for l in range(1, 7):
		var lvl_id := "w1_l%02d" % l
		ProgressionManager.record_level_completion(lvl_id, 3, 40.0, ["obj_clear"])

	assert(ProgressionManager.is_world_completed(1), "World 1 must be completed")
	assert(ProgressionManager.is_world_unlocked(2), "World 2 must now be unlocked")
	assert(ProgressionManager.is_level_unlocked("w2_l01"), "w2_l01 must now be unlocked")
	assert(!ProgressionManager.is_level_unlocked("w2_l02"), "w2_l02 must still be locked")
	assert(!ProgressionManager.is_world_unlocked(3), "World 3 must still be locked")

	print("  ✓ Test 4 passed: World completion properly unlocks next world and its first level.")


func _test_dev_mode_activation_and_deactivation() -> void:
	print("Test 5: Verifying dev unlock mode explicit activation and deactivation...")
	ProgressionManager._set_defaults()

	# Dev mode enabled
	ProgressionManager.set_dev_unlock_all_worlds(true)
	assert(ProgressionManager.is_dev_all_unlocked(), "Dev mode must be active")
	for w in range(1, 6):
		assert(ProgressionManager.is_world_unlocked(w), "World %d must be unlocked in dev mode" % w)
		for l in range(1, 7):
			var lvl_id := "w%d_l%02d" % [w, l]
			assert(ProgressionManager.is_level_unlocked(lvl_id), "%s must be unlocked in dev mode" % lvl_id)

	# Dev mode disabled
	ProgressionManager.set_dev_unlock_all_worlds(false)
	assert(!ProgressionManager.is_dev_all_unlocked(), "Dev mode must be inactive")
	assert(ProgressionManager.is_world_unlocked(1), "World 1 remains unlocked")
	for w in range(2, 6):
		assert(!ProgressionManager.is_world_unlocked(w), "World %d must revert to locked" % w)
	assert(ProgressionManager.is_level_unlocked("w1_l01"), "w1_l01 remains unlocked")
	for l in range(2, 7):
		var lvl_id := "w1_l%02d" % l
		assert(!ProgressionManager.is_level_unlocked(lvl_id), "%s must revert to locked" % lvl_id)

	print("  ✓ Test 5 passed: Dev mode can be explicitly toggled and cleanly reverts.")


func _test_campaign_menu_ui_normal_vs_dev() -> void:
	print("Test 6: Verifying Campaign Menu UI display under normal vs dev unlock states...")
	ProgressionManager._set_defaults()

	var camp_scene := preload("res://scenes/ui/campaign_menu.tscn")

	# 1. Normal state UI
	ProgressionManager.set_dev_unlock_all_worlds(false)
	var menu_normal: Control = camp_scene.instantiate()
	add_child(menu_normal)
	await get_tree().process_frame

	assert(menu_normal.title_label.text == "CAMPAIGN SECTOR SELECT", "Normal title must not have [DEV UNLOCK]")
	assert(!menu_normal.world_title_label.text.contains("[DEV ACCESS]"), "World 1 banner must not have [DEV ACCESS]")

	# World 1 cards: card 1 active, cards 2-6 locked
	var grid: GridContainer = menu_normal.level_grid
	var btn1: Button = _find_button(grid.get_child(0))
	assert(btn1 != null and !btn1.disabled, "Level 1 card button must be enabled")

	for i in range(1, 6):
		var btn_locked: Button = _find_button(grid.get_child(i))
		assert(btn_locked != null and btn_locked.disabled, "Card %d must be disabled" % (i + 1))

	# World 2 select
	menu_normal.select_world(2)
	await get_tree().process_frame
	assert(menu_normal.world_title_label.text.contains("[🔒 RESTRICTED]"), "Locked World 2 must show [🔒 RESTRICTED]")
	assert(menu_normal.world_status_label.text == "COMPLETE PREVIOUS SECTOR TO DECRYPT", "Locked World 2 status text mismatch")

	menu_normal.queue_free()
	await get_tree().process_frame

	# 2. Dev mode UI
	ProgressionManager.set_dev_unlock_all_worlds(true)
	var menu_dev: Control = camp_scene.instantiate()
	add_child(menu_dev)
	await get_tree().process_frame

	assert(menu_dev.title_label.text.contains("[DEV TEST MODE]") or menu_dev.title_label.text.contains("[DEV UNLOCK]"), "Dev mode title must show testing mode indicator")
	menu_dev.select_world(2)
	await get_tree().process_frame
	assert(menu_dev.world_title_label.text.contains("[DEV ACCESS]") or menu_dev.world_title_label.text.contains("[DEV TEST MODE]"), "Dev mode World 2 banner must show dev access")

	menu_dev.queue_free()
	await get_tree().process_frame
	ProgressionManager.set_dev_unlock_all_worlds(false)

	print("  ✓ Test 6 passed: Campaign menu UI correctly renders normal locked vs dev unlock modes.")


func _test_reset_all_progress_reverts_to_locked() -> void:
	print("Test 7: Verifying reset_all_progress() cleanly resets dev unlock and locks worlds 2-5...")
	# Simulate prior dev mode or completed levels
	ProgressionManager.set_dev_unlock_all_worlds(true)
	ProgressionManager.unlocked_worlds = [1, 2, 3]
	ProgressionManager.unlocked_levels = ["w1_l01", "w1_l02", "w2_l01"]

	# Call reset_all_progress()
	var err := ProgressionManager.reset_all_progress()
	assert(err == OK, "reset_all_progress() must return OK")

	assert(!ProgressionManager.is_dev_all_unlocked(), "Dev bypass must be reset to false")
	assert(ProgressionManager.is_world_unlocked(1), "World 1 must be unlocked")
	for w in range(2, 6):
		assert(!ProgressionManager.is_world_unlocked(w), "World %d must be locked after reset_all_progress()" % w)
	assert(ProgressionManager.is_level_unlocked("w1_l01"), "w1_l01 must be unlocked after reset_all_progress()")
	assert(!ProgressionManager.is_level_unlocked("w1_l02"), "w1_l02 must be locked after reset_all_progress()")

	print("  ✓ Test 7 passed: reset_all_progress() cleanly restores strict lock rules.")


func _find_button(node: Node) -> Button:
	for child in node.get_children():
		if child is Button:
			return child
	return null

