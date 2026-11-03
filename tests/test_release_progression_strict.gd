extends Node

const SANDBOX_SAVE: String = "user://test_sandbox/test_release_strict_save.cfg"
const LIVE_SAVE_PATH: String = "user://phasebound_save.cfg"

func _ready() -> void:
	print("\n========================================================")
	print("--- VERIFYING STRICT CAMPAIGN PROGRESSION (NO DEV MODE) ---")
	print("========================================================")

	# 1. Live save guard
	var abs_live_path: String = ProjectSettings.globalize_path(LIVE_SAVE_PATH)
	var initial_sha := ""
	if FileAccess.file_exists(abs_live_path):
		var fa := FileAccess.open(abs_live_path, FileAccess.READ)
		var buf := fa.get_buffer(fa.get_length())
		fa.close()
		var ctx := HashingContext.new()
		ctx.start(HashingContext.HASH_SHA256)
		ctx.update(buf)
		initial_sha = ctx.finish().hex_encode()
		print("[LiveSaveGuard] Baseline SHA: %s" % initial_sha)

	# 2. Isolate to sandbox
	ProgressionManager.set_custom_save_path(SANDBOX_SAVE)
	ProgressionManager._set_defaults()

	# 3. Check clean default state
	assert(!ProgressionManager.is_dev_test_mode(), "is_dev_test_mode must be false")
	assert(!ProgressionManager.is_dev_all_unlocked(), "is_dev_all_unlocked must be false")
	assert(ProgressionManager.unlocked_worlds == [1], "unlocked_worlds must strictly be [1]")
	assert(ProgressionManager.unlocked_levels == ["w1_l01"], "unlocked_levels must strictly be ['w1_l01']")

	# Verify every other level is locked
	for w in range(1, 6):
		if w == 1:
			assert(ProgressionManager.is_world_unlocked(w), "World 1 must be unlocked")
		else:
			assert(!ProgressionManager.is_world_unlocked(w), "World %d must be locked" % w)
		for l in range(1, 7):
			var lvl := "w%d_l%02d" % [w, l]
			if w == 1 and l == 1:
				assert(ProgressionManager.is_level_unlocked(lvl), "%s must be unlocked" % lvl)
				assert(ProgressionManager.can_play_level(lvl), "%s must be playable" % lvl)
			else:
				assert(!ProgressionManager.is_level_unlocked(lvl), "%s must be locked" % lvl)
				assert(!ProgressionManager.can_play_level(lvl), "%s must not be playable" % lvl)

	print("  ✓ Step 1: Clean profile has strictly only W1L01 unlocked, remaining 29 levels locked.")

	# 4. Check sequential progression through all 5 worlds
	for w in range(1, 6):
		for l in range(1, 7):
			var cur_lvl := "w%d_l%02d" % [w, l]
			assert(ProgressionManager.is_level_unlocked(cur_lvl), "%s must be unlocked when reached" % cur_lvl)
			ProgressionManager.record_level_completion(cur_lvl, 3, 30.0, ["obj_clear"])

			if l < 6:
				var next_lvl := "w%d_l%02d" % [w, l + 1]
				assert(ProgressionManager.is_level_unlocked(next_lvl), "%s must unlock after %s" % [next_lvl, cur_lvl])
		if w < 5:
			var next_w := w + 1
			assert(ProgressionManager.is_world_unlocked(next_w), "World %d must unlock after beating World %d" % [next_w, w])
			assert(ProgressionManager.is_level_unlocked("w%d_l01" % next_w), "W%dL01 must unlock when world unlocks" % next_w)

	print("  ✓ Step 2: Natural sequential progression successfully unlocks all 5 worlds and 30 levels.")

	# 5. Reset progress back to clean state
	var reset_err := ProgressionManager.reset_all_progress()
	assert(reset_err == OK, "Reset progress must return OK")
	assert(ProgressionManager.unlocked_worlds == [1], "After reset, only World 1 unlocked")
	assert(ProgressionManager.unlocked_levels == ["w1_l01"], "After reset, only w1_l01 unlocked")

	print("  ✓ Step 3: reset_all_progress() cleanly resets back to only W1L01.")

	# 6. Verify Campaign Menu UI instantiation
	var camp_res := load("res://scenes/ui/campaign_menu.tscn")
	var camp_menu: Control = camp_res.instantiate()
	add_child(camp_menu)
	await get_tree().process_frame

	assert(camp_menu.get_node_or_null("Header/DevTestToggleButton") == null, "DevTestToggleButton node must NOT exist")
	assert(camp_menu.title_label.text == "CAMPAIGN SECTOR SELECT", "Title must be 'CAMPAIGN SECTOR SELECT'")
	assert(camp_menu.world_title_label.text.contains("WORLD 1"), "World 1 banner must be displayed")
	assert(!camp_menu.world_title_label.text.contains("[DEV"), "World 1 banner must not contain '[DEV'")

	camp_menu.select_world(2)
	await get_tree().process_frame
	assert(camp_menu.world_title_label.text.contains("[🔒 RESTRICTED]"), "World 2 must show [🔒 RESTRICTED]")
	assert(camp_menu.world_status_label.text == "COMPLETE PREVIOUS SECTOR TO DECRYPT", "World 2 must show decrypt message")

	camp_menu.queue_free()
	print("  ✓ Step 4: Campaign Menu UI verified: no dev toggle, clean titles, locked styling verified.")

	# 7. Cleanup sandbox
	if FileAccess.file_exists(SANDBOX_SAVE):
		DirAccess.remove_absolute(SANDBOX_SAVE)
	ProgressionManager.reset_save_path()

	# 8. Verify live save untouched
	if initial_sha != "":
		var fa2 := FileAccess.open(abs_live_path, FileAccess.READ)
		var buf2 := fa2.get_buffer(fa2.get_length())
		fa2.close()
		var ctx2 := HashingContext.new()
		ctx2.start(HashingContext.HASH_SHA256)
		ctx2.update(buf2)
		var post_sha := ctx2.finish().hex_encode()
		assert(post_sha == initial_sha, "Live save must match initial SHA")
		print("[LiveSaveGuard] Post-check: Live save unmodified (SHA-256 matches baseline).")

	print("\n========================================================")
	print("--- STRICT CAMPAIGN PROGRESSION VERIFICATION COMPLETE: ALL PASS ---")
	print("========================================================\n")
	get_tree().quit(0)
