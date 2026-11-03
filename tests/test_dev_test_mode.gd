## Dedicated Test Suite for Developer Level Testing Mode.
## Verifies direct selection of all 30 campaign levels, UI indicators, and zero live save modification.
extends Node

const LIVE_SAVE_PATH: String = "user://phasebound_save.cfg"
const SANDBOX_SAVE: String = "user://test_sandbox/test_dev_mode_save.cfg"
var live_save_baseline_hash: String = ""


func _ready() -> void:
	print("\n========================================================")
	print("--- BEGINNING DEVELOPER LEVEL TESTING MODE TESTS ---")
	print("========================================================")

	_verify_live_save("Startup")

	# Isolate any file operations to sandbox
	ProgressionManager.set_custom_save_path(SANDBOX_SAVE)

	await _test_default_state()
	await _test_enable_dev_test_mode_all_30_levels()
	await _test_direct_level_launch_worlds_4_and_5()
	await _test_campaign_menu_ui_indicators_and_toggle()
	await _test_level_completion_zero_save_pollution()
	await _test_disable_dev_test_mode_restores_strict_locks()

	# Cleanup sandbox
	if FileAccess.file_exists(SANDBOX_SAVE):
		DirAccess.remove_absolute(SANDBOX_SAVE)
	ProgressionManager.reset_save_path()

	_verify_live_save("Teardown")

	print("\n========================================================")
	print("--- ALL DEVELOPER LEVEL TESTING MODE TESTS PASSED! ---")
	print("========================================================")
	get_tree().quit(0)


func _verify_live_save(phase: String) -> void:
	var abs_live_path: String = ProjectSettings.globalize_path(LIVE_SAVE_PATH)
	if not FileAccess.file_exists(abs_live_path):
		return
	var fa := FileAccess.open(abs_live_path, FileAccess.READ)
	assert(fa != null, "Must be able to read live save file")
	var content := fa.get_buffer(fa.get_length())
	fa.close()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(content)
	var sha := ctx.finish().hex_encode()

	if live_save_baseline_hash.is_empty():
		live_save_baseline_hash = sha
		print("[LiveSaveGuard] %s baseline SHA-256: %s" % [phase, sha])
	else:
		assert(sha == live_save_baseline_hash, "[LiveSaveGuard] FATAL: Live save modified! Baseline: %s, Current: %s" % [live_save_baseline_hash, sha])
		print("[LiveSaveGuard] %s check: Live save 100%% untouched (SHA-256 matches baseline)" % phase)


func _test_default_state() -> void:
	print("Test 1: Verifying default testing mode state...")
	ProgressionManager._set_defaults()
	assert(not ProgressionManager.is_dev_test_mode(), "Dev test mode must be false by default")
	assert(ProgressionManager.is_world_unlocked(1), "World 1 unlocked by default")
	for w in range(2, 6):
		assert(not ProgressionManager.is_world_unlocked(w), "World %d must be locked by default" % w)
	print("  ✓ Test 1 passed: Dev test mode is inactive by default.")


func _test_enable_dev_test_mode_all_30_levels() -> void:
	print("Test 2: Verifying all 5 worlds and all 30 levels accessible in dev test mode...")
	ProgressionManager.enable_dev_test_mode()
	assert(ProgressionManager.is_dev_test_mode(), "Dev test mode must report true")

	# Check all 5 worlds
	for w in range(1, 6):
		assert(ProgressionManager.is_world_unlocked(w), "World %d must report unlocked in dev test mode" % w)

	# Check all 30 levels
	var total_levels_verified: int = 0
	for w in range(1, 6):
		for l in range(1, 7):
			var lvl_id := "w%d_l%02d" % [w, l]
			assert(ProgressionManager.is_level_unlocked(lvl_id), "%s must report unlocked in dev test mode" % lvl_id)
			assert(ProgressionManager.can_play_level(lvl_id), "%s must be playable in dev test mode" % lvl_id)
			total_levels_verified += 1

	assert(total_levels_verified == 30, "Exactly 30 levels must be verified across 5 worlds")
	print("  ✓ Test 2 passed: All 30 levels across Worlds 1-5 report unlocked and playable.")


func _test_direct_level_launch_worlds_4_and_5() -> void:
	print("Test 3: Verifying direct launch into World 4 and World 5 levels...")
	ProgressionManager.enable_dev_test_mode()

	# Launch World 4 Level 1
	assert(ProgressionManager.launch_level("w4_l01"), "Direct launch of w4_l01 must succeed")
	assert(GameManager.current_level_data != null and GameManager.current_level_data.level_id == "w4_l01", "GameManager must hold w4_l01 data")

	# Launch World 4 Level 6 (Boss / Apex)
	assert(ProgressionManager.launch_level("w4_l06"), "Direct launch of w4_l06 must succeed")
	assert(GameManager.current_level_data != null and GameManager.current_level_data.level_id == "w4_l06", "GameManager must hold w4_l06 data")

	# Launch World 5 Level 1
	assert(ProgressionManager.launch_level("w5_l01"), "Direct launch of w5_l01 must succeed")
	assert(GameManager.current_level_data != null and GameManager.current_level_data.level_id == "w5_l01", "GameManager must hold w5_l01 data")

	# Launch World 5 Level 6 (Grand Finale)
	assert(ProgressionManager.launch_level("w5_l06"), "Direct launch of w5_l06 must succeed")
	assert(GameManager.current_level_data != null and GameManager.current_level_data.level_id == "w5_l06", "GameManager must hold w5_l06 data")

	print("  ✓ Test 3 passed: World 4 and World 5 levels launch directly into GameManager.")


func _test_campaign_menu_ui_indicators_and_toggle() -> void:
	print("Test 4: Verifying Campaign Menu UI toggle button and visual indicators...")
	ProgressionManager.enable_dev_test_mode()

	var camp_scene := preload("res://scenes/ui/campaign_menu.tscn")
	var menu: Control = camp_scene.instantiate()
	add_child(menu)
	await get_tree().process_frame

	# Header title must show [DEV TEST MODE]
	assert(menu.title_label.text.contains("[DEV TEST MODE]"), "Title label must contain [DEV TEST MODE]")

	# Dev test toggle button must exist and show ON
	assert(menu.dev_test_toggle_button != null, "DevTestToggleButton must exist in debug build")
	assert(menu.dev_test_toggle_button.text.contains("DEV TEST: ON"), "Toggle button must read ON")

	# World 4 tab select
	menu.select_world(4)
	await get_tree().process_frame
	assert(menu.world_title_label.text.contains("WORLD 4"), "World banner must display WORLD 4")
	assert(menu.world_title_label.text.contains("[DEV ACCESS]"), "World 4 banner must indicate [DEV ACCESS]")

	# World 4 Level 1 card button must be clickable
	var card_0: Node = menu.level_grid.get_child(0)
	var card_btn: Button = null
	for child in card_0.get_children():
		if child is Button:
			card_btn = child
			break
	assert(card_btn != null and not card_btn.disabled, "World 4 Level 1 card button must be enabled")

	# Toggle OFF via UI button
	menu.dev_test_toggle_button.pressed.emit()
	await get_tree().process_frame

	assert(not ProgressionManager.is_dev_test_mode(), "Dev test mode must be false after toggle")
	assert(menu.dev_test_toggle_button.text.contains("DEV TEST: OFF"), "Toggle button must read OFF")
	assert(menu.title_label.text == "CAMPAIGN SECTOR SELECT", "Title must return to normal CAMPAIGN SECTOR SELECT")

	menu.queue_free()
	await get_tree().process_frame
	print("  ✓ Test 4 passed: Campaign Menu UI toggle button and indicators function correctly.")


func _test_level_completion_zero_save_pollution() -> void:
	print("Test 5: Verifying level completion in test mode does NOT pollute save data...")
	ProgressionManager._set_defaults()
	ProgressionManager.enable_dev_test_mode()

	var initial_unlocked_worlds: Array = ProgressionManager.unlocked_worlds.duplicate()
	var initial_unlocked_levels: Array = ProgressionManager.unlocked_levels.duplicate()

	# Simulate completing World 4 Level 1 in dev test mode
	ProgressionManager.record_level_completion("w4_l01", 3, 35.5, ["obj_1", "obj_2"])

	# Verification: persistent unlocked arrays MUST NOT have changed
	assert(ProgressionManager.unlocked_worlds == initial_unlocked_worlds, "unlocked_worlds must remain [1]")
	assert(ProgressionManager.unlocked_levels == initial_unlocked_levels, "unlocked_levels must remain ['w1_l01']")

	print("  ✓ Test 5 passed: Level completion in dev test mode produces zero save pollution.")


func _test_disable_dev_test_mode_restores_strict_locks() -> void:
	print("Test 6: Verifying disabling test mode immediately restores original progression lock rules...")
	ProgressionManager._set_defaults()
	ProgressionManager.disable_dev_test_mode()
	assert(not ProgressionManager.is_dev_test_mode(), "Dev test mode must be false")

	# World 1 Level 1 is unlocked
	assert(ProgressionManager.is_world_unlocked(1), "World 1 remains unlocked")
	assert(ProgressionManager.is_level_unlocked("w1_l01"), "w1_l01 remains unlocked")

	# Worlds 2 to 5 are strictly locked
	for w in range(2, 6):
		assert(not ProgressionManager.is_world_unlocked(w), "World %d must be locked" % w)
		for l in range(1, 7):
			var lvl_id := "w%d_l%02d" % [w, l]
			assert(not ProgressionManager.is_level_unlocked(lvl_id), "%s must be locked" % lvl_id)
			assert(not ProgressionManager.can_play_level(lvl_id), "%s must not be playable" % lvl_id)

	# Direct launch must be rejected
	assert(not ProgressionManager.launch_level("w4_l01"), "Direct launch of locked level must be rejected")
	assert(not ProgressionManager.launch_level("w5_l06"), "Direct launch of locked level must be rejected")

	print("  ✓ Test 6 passed: Strict locks immediately enforced upon disabling test mode.")
