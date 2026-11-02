## Comprehensive Verification Suite for Player-Facing Reset All Progress Action & Modal UI.
## Runs headlessly in test sandbox (user://test_sandbox/).
extends Node

const SANDBOX_DIR: String = "user://test_sandbox/"
const SANDBOX_SAVE: String = "user://test_sandbox/test_reset_ui_save.cfg"
const LIVE_SAVE_PATH: String = "user://phasebound_save.cfg"
var live_save_initial_hash: String = ""


func _ready() -> void:
	print("\n========================================================")
	print("--- BEGINNING RESET ALL PROGRESS UI IN-DEPTH SUITE ---")
	print("========================================================")

	# Safety check
	_verify_live_save_unmodified("Startup")

	# Isolate to sandbox
	ProgressionManager.set_custom_save_path(SANDBOX_SAVE)

	# Set up test state
	ProgressionManager.endless_high_score = 12345
	ProgressionManager.endless_energy_shards = 777
	ProgressionManager.unlocked_skins = ["default", "reactor"]
	ProgressionManager.equipped_skin = "reactor"
	AudioManager.set_bgm_volume(0.45)
	AudioManager.set_sfx_volume(0.75)
	ProgressionManager.save_data()

	await get_tree().process_frame

	var menu_scene := preload("res://scenes/ui/main_menu.tscn")
	var menu := menu_scene.instantiate()
	add_child(menu)
	await get_tree().process_frame

	# Phase 1: Structural Hierarchy & Node Inspection
	print("Test 1: Inspecting ResetConfirmPanel node hierarchy & layout...")
	assert(menu.reset_confirm_panel != null, "ResetConfirmPanel must be instantiated")
	assert(menu.reset_confirm_panel.get_parent() == menu, "ResetConfirmPanel must be a direct child of MainMenu")
	assert(menu.reset_confirm_panel.z_index == 100, "ResetConfirmPanel must have z_index 100 for modal layering")
	assert(!menu.reset_confirm_panel.visible, "ResetConfirmPanel must initially be hidden")

	var overlay: ColorRect = menu.reset_confirm_panel.get_node_or_null("ResetOverlay")
	assert(overlay != null, "ResetOverlay ColorRect must exist")
	assert(overlay.mouse_filter == Control.MOUSE_FILTER_STOP, "ResetOverlay must stop mouse events")

	var window: PanelContainer = menu.reset_confirm_panel.get_node_or_null("ResetWindow")
	assert(window != null, "ResetWindow PanelContainer MUST exist as child of ResetConfirmPanel")
	assert(window.is_inside_tree(), "ResetWindow MUST be attached inside the active scene tree")
	assert(window.mouse_filter == Control.MOUSE_FILTER_STOP, "ResetWindow must stop mouse events")

	assert(menu.reset_cancel_btn != null, "ResetCancelButton must exist")
	assert(menu.reset_cancel_btn.is_inside_tree(), "ResetCancelButton must be inside active scene tree")
	assert(menu.reset_cancel_btn.focus_mode == Control.FOCUS_ALL, "ResetCancelButton must support FOCUS_ALL for keyboard/controller input")

	assert(menu.reset_confirm_btn != null, "ResetConfirmButton must exist")
	assert(menu.reset_confirm_btn.is_inside_tree(), "ResetConfirmButton must be inside active scene tree")
	assert(menu.reset_confirm_btn.focus_mode == Control.FOCUS_ALL, "ResetConfirmButton must support FOCUS_ALL for keyboard/controller input")
	print("  ✓ Test 1 passed: Node hierarchy, tree attachment, and focus modes verified.")

	# Phase 2: Open Settings & Trigger Reset Modal
	print("Test 2: Opening Settings modal and triggering Reset Confirmation...")
	assert(menu.settings_button != null, "SettingsButton must exist")
	menu.settings_button.emit_signal("pressed")
	await get_tree().process_frame
	assert(menu.settings_panel.visible, "SettingsPanel must become visible")

	assert(menu.reset_progress_button != null, "ResetProgressButton must exist in SettingsPanel")
	menu.reset_progress_button.emit_signal("pressed")
	await get_tree().process_frame
	assert(menu.reset_confirm_panel.visible, "ResetConfirmPanel must become visible")
	assert(menu.reset_cancel_btn.has_focus(), "ResetCancelButton must automatically receive focus on open")
	print("  ✓ Test 2 passed: Modal opens and cancel button receives focus.")

	# Phase 3: Cancel Action restores focus and preserves state
	print("Test 3: Cancel action closes modal and preserves progression...")
	menu.reset_cancel_btn.emit_signal("pressed")
	await get_tree().process_frame
	assert(!menu.reset_confirm_panel.visible, "ResetConfirmPanel must close on Cancel")
	assert(menu.settings_panel.visible, "SettingsPanel must remain open on Cancel")
	assert(ProgressionManager.endless_high_score == 12345, "Progression must be 100% unaltered on Cancel")
	print("  ✓ Test 3 passed: Cancel safely closes modal without side effects.")

	# Phase 4: Back / Esc Navigation handling
	print("Test 4: Simulating Escape / Back button navigation on modal...")
	menu.reset_progress_button.emit_signal("pressed")
	await get_tree().process_frame
	assert(menu.reset_confirm_panel.visible, "Modal re-opened")

	menu._handle_back_navigation()
	await get_tree().process_frame
	assert(!menu.reset_confirm_panel.visible, "Modal must close on Back/Escape navigation")
	assert(ProgressionManager.endless_high_score == 12345, "Progression must remain unaltered after Back navigation")
	print("  ✓ Test 4 passed: Back/Escape navigation handled safely.")

	# Phase 5: Persistence Failure handling
	print("Test 5: Testing persistence failure handling and user-facing error message...")
	menu.reset_progress_button.emit_signal("pressed")
	await get_tree().process_frame

	# Simulate blocked write (future version)
	ProgressionManager.is_future_version_blocked = true
	menu.reset_confirm_btn.emit_signal("pressed")
	await get_tree().process_frame

	assert(menu.reset_confirm_panel.visible, "Modal must remain open if persistence fails")
	assert(menu.reset_msg_label.text.contains("ERROR"), "Error message must be presented to user on failure")
	ProgressionManager.is_future_version_blocked = false
	menu.reset_cancel_btn.emit_signal("pressed")
	await get_tree().process_frame
	print("  ✓ Test 5 passed: Persistence failure cleanly handled and reported.")

	# Phase 6: Confirm Reset flow
	print("Test 6: Executing Confirm Reset and verifying complete UI refresh...")
	menu.reset_progress_button.emit_signal("pressed")
	await get_tree().process_frame
	assert(menu.reset_msg_label.text.contains("permanently erase"), "Normal description restored on re-open")

	menu.reset_confirm_btn.emit_signal("pressed")
	await get_tree().process_frame

	assert(!menu.reset_confirm_panel.visible, "ResetConfirmPanel must close after confirm")
	assert(!menu.settings_panel.visible, "SettingsPanel must close after confirm")
	assert(ProgressionManager.endless_high_score == 0, "High score must reset to 0")
	assert(ProgressionManager.endless_energy_shards == 0, "Endless shards must reset to 0")
	assert(ProgressionManager.unlocked_skins == ["default"], "Unlocked skins must reset to ['default']")
	assert(ProgressionManager.equipped_skin == "default", "Equipped skin must reset to 'default'")
	assert(menu.best_label.text.contains("0 PTS"), "Best distance/score label must refresh to 0 PTS immediately")

	# Verify audio volumes preserved
	assert(abs(AudioManager.bgm_volume - 0.45) < 0.02, "BGM volume must be preserved (~0.45)")
	assert(abs(AudioManager.sfx_volume - 0.75) < 0.02, "SFX volume must be preserved (~0.75)")
	print("  ✓ Test 6 passed: Progression reset to defaults, audio preserved, and UI updated.")

	# Phase 7: Campaign Unlock Enforcement After Reset
	print("Test 7: Verifying genuine campaign unlock rules after reset (only W1L01 unlocked)...")
	assert(!ProgressionManager.is_dev_all_unlocked(), "Dev unlock bypass must be disabled")
	assert(ProgressionManager.is_world_unlocked(1), "World 1 must be unlocked")
	for w in range(2, 6):
		assert(!ProgressionManager.is_world_unlocked(w), "World %d must be locked after reset" % w)
	assert(ProgressionManager.is_level_unlocked("w1_l01"), "w1_l01 must be unlocked")
	for l in range(2, 7):
		var lvl_id := "w1_l%02d" % l
		assert(!ProgressionManager.is_level_unlocked(lvl_id), "%s must be locked after reset" % lvl_id)
		assert(!ProgressionManager.can_play_level(lvl_id), "%s must not be playable" % lvl_id)
		assert(!ProgressionManager.launch_level(lvl_id), "launch_level('%s') must fail" % lvl_id)
	
	# Check Campaign Menu UI in this reset state
	var camp_scene := preload("res://scenes/ui/campaign_menu.tscn")
	var camp_menu: Control = camp_scene.instantiate()
	add_child(camp_menu)
	await get_tree().process_frame
	
	assert(camp_menu.title_label.text == "CAMPAIGN SECTOR SELECT", "Title must not contain [DEV UNLOCK]")
	assert(!camp_menu.world_title_label.text.contains("[DEV ACCESS]"), "World 1 banner must not contain [DEV ACCESS]")
	
	var grid: GridContainer = camp_menu.level_grid
	assert(grid.get_child_count() == 6, "Must have 6 cards")
	# Level 1 card button enabled
	var card0: PanelContainer = grid.get_child(0)
	var btn0: Button = null
	for child in card0.get_children():
		if child is Button: btn0 = child
	assert(btn0 != null and !btn0.disabled, "Level 1 button must be enabled")
	
	# Levels 2-6 card buttons disabled
	for i in range(1, 6):
		var cardi: PanelContainer = grid.get_child(i)
		var btni: Button = null
		for child in cardi.get_children():
			if child is Button: btni = child
		assert(btni != null and btni.disabled, "Level %d button must be disabled" % (i + 1))
	
	# Select World 2 in UI
	camp_menu.select_world(2)
	await get_tree().process_frame
	assert(camp_menu.world_title_label.text.contains("[🔒 RESTRICTED]"), "World 2 must show [🔒 RESTRICTED]")
	assert(camp_menu.world_status_label.text == "COMPLETE PREVIOUS SECTOR TO DECRYPT", "World 2 status must show encrypted")
	
	camp_menu.queue_free()
	await get_tree().process_frame
	print("  ✓ Test 7 passed: Only World 1 Level 1 unlocked, Worlds 2-5 locked, UI reflects normal progression.")

	# Phase 8: Live save isolation verification
	print("Test 8: Verifying live developer save was 100% isolated...")
	_verify_live_save_unmodified("Teardown")
	print("  ✓ Test 7 passed: Live save was never touched.")

	# Teardown
	menu.queue_free()
	if FileAccess.file_exists(SANDBOX_SAVE):
		DirAccess.remove_absolute(SANDBOX_SAVE)
	ProgressionManager.reset_save_path()

	print("\n========================================================")
	print("✓ ALL RESET ALL PROGRESS UI TESTS PASSED SUCCESSFULLY!")
	print("========================================================\n")
	get_tree().quit(0)


func _verify_live_save_unmodified(stage: String) -> void:
	if not FileAccess.file_exists(LIVE_SAVE_PATH):
		return
	var fa := FileAccess.open(LIVE_SAVE_PATH, FileAccess.READ)
	assert(fa != null, "Live save must be readable")
	var buffer := fa.get_buffer(fa.get_length())
	fa.close()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(buffer)
	var current_hash := ctx.finish().hex_encode()
	if live_save_initial_hash.is_empty():
		live_save_initial_hash = current_hash
	else:
		assert(current_hash == live_save_initial_hash, "CRITICAL: Live save was modified at stage: %s! Hash mismatch." % stage)
