## Automated verification suite specifically testing MAX_FLIPS objective state transitions,
## pending status during active play, completion ONLY upon gate breakthrough within limit,
## failure upon exceeding limit, restart resets, and tracker synchronization across Worlds 1-5.
extends Node

const MissionHUD = preload("res://scripts/ui/mission_objective_hud.gd")
var mission_hud_scene: PackedScene = preload("res://scenes/ui/mission_objective_hud.tscn")


func _ready() -> void:
	print("\n=================================================================")
	print("--- BEGINNING MAX_FLIPS OBJECTIVE STATE VERIFICATION ---")
	print("=================================================================")
	await get_tree().process_frame

	_test_case_1_to_4_flip_states_w3_l06()
	_test_case_5_and_6_completion_and_failure_on_gate()
	_test_case_7_restart_reset()
	_test_case_8_hud_tracker_sync()
	_test_case_9_cross_world_coverage()
	_test_case_10_other_objectives_unaffected()

	print("\n=================================================================")
	print("--- ALL MAX_FLIPS OBJECTIVE STATE TESTS PASSED CLEANLY! ---")
	print("=================================================================")
	get_tree().quit(0)


## Test Cases 1-4: Lifecycle on W3-L06 (limit 14)
## 1. 0 flips -> Pending (○)
## 2. 1 flip -> Pending (○)
## 3. 14 flips (exact limit) -> Pending (○)
## 4. 15 flips (exceeded limit) -> Failed (✗)
func _test_case_1_to_4_flip_states_w3_l06() -> void:
	print("\n[Cases 1-4] Verifying W3-L06 (limit 14) flip state transitions...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_state = GameManager.State.PLAYING
	var panel = mission_hud_scene.instantiate()
	add_child(panel)

	var w3_l06: LevelData = load("res://resources/levels/world_3/level_06.tres")
	panel.setup_level(w3_l06)
	var flip_row: MissionHUD.ObjectiveRow = panel._tracked_rows[1]

	# Case 1: Level start, 0 flips
	assert(flip_row.value_label.text == "0 / 14", "Initial flips must be '0 / 14', got '%s'" % flip_row.value_label.text)
	assert(flip_row.status_label.text == MissionHUD.STATUS_PENDING, "At 0 flips, status MUST be ○ (pending), not ✓")
	assert(not flip_row.is_completed, "At 0 flips, is_completed must be false")
	assert(not flip_row.is_failed, "At 0 flips, is_failed must be false")
	print("  ✓ Case 1: Initial state at 0 flips is correctly pending (0 / 14 ○)")

	# Case 2: 1 flip while active
	PhaseManager.toggle_phase()
	assert(flip_row.value_label.text == "1 / 14", "At 1 flip, label must be '1 / 14'")
	assert(flip_row.status_label.text == MissionHUD.STATUS_PENDING, "At 1 flip, status MUST remain ○ (pending)")
	assert(not flip_row.is_completed, "At 1 flip, is_completed must be false")
	assert(not flip_row.is_failed, "At 1 flip, is_failed must be false")
	print("  ✓ Case 2: Active play at 1 flip remains pending (1 / 14 ○)")

	# Case 3: Flips 2 through 14 (exact limit)
	for f in range(2, 15):
		PhaseManager.toggle_phase()
		assert(flip_row.value_label.text == "%d / 14" % f, "At %d flips, label must match" % f)
		assert(flip_row.status_label.text == MissionHUD.STATUS_PENDING, "At %d flips, status MUST remain ○ (pending)" % f)
		assert(not flip_row.is_completed, "At %d flips, is_completed must be false" % f)
		assert(not flip_row.is_failed, "At %d flips, is_failed must be false" % f)
	print("  ✓ Case 3: Exact limit (14 / 14) remains pending (14 / 14 ○)")

	# Case 4: Flip 15 (exceeds limit)
	PhaseManager.toggle_phase()
	assert(flip_row.value_label.text == "15 / 14", "At 15 flips, label must be '15 / 14'")
	assert(flip_row.status_label.text == MissionHUD.STATUS_CROSS, "At 15 flips, status MUST transition to ✗ (failed)")
	assert(flip_row.is_failed, "At 15 flips, is_failed must be true")
	assert(not flip_row.is_completed, "At 15 flips, is_completed must be false")
	print("  ✓ Case 4: Exceeding limit (15 / 14) immediately transitions to failed (15 / 14 ✗)")

	panel.queue_free()


## Test Cases 5 & 6: Level victory evaluation
## 5. Completed within limit -> Completes (✓)
## 6. Completed above limit -> Fails (✗) and star is withheld
func _test_case_5_and_6_completion_and_failure_on_gate() -> void:
	print("\n[Cases 5-6] Verifying gate victory evaluation...")

	var w3_l06: LevelData = load("res://resources/levels/world_3/level_06.tres") # limit 14

	# Setup tracker and HUD for within-limit run (10 flips)
	var tracker := ObjectiveTracker.new()
	add_child(tracker)
	tracker.flip_count = 10
	tracker.shards_collected = 12

	# Evaluate objectives through authoritative ObjectiveTracker
	var results_pass = tracker.evaluate_objectives(w3_l06, true)
	assert("max_flips" in results_pass["completed_objectives"], "Tracker must award max_flips when flips (10) <= limit (14)")
	assert(results_pass["stars"] >= 2, "Stars must include max_flips star")

	# HUD victory handling
	var panel_pass = mission_hud_scene.instantiate()
	add_child(panel_pass)
	panel_pass.setup_level(w3_l06)
	panel_pass._fallback_flips = 10
	var pass_row = panel_pass._tracked_rows[1]
	panel_pass._update_max_flips_row(pass_row, false)
	assert(pass_row.status_label.text == MissionHUD.STATUS_PENDING, "Before victory event, flips at 10/14 must be pending")
	panel_pass._on_level_victory(results_pass)
	assert(pass_row.status_label.text == MissionHUD.STATUS_CHECK, "Upon victory within limit, status MUST be ✓")
	assert(pass_row.is_completed, "is_completed must be true upon victory within limit")
	assert(not pass_row.is_failed, "is_failed must be false")
	panel_pass.queue_free()
	print("  ✓ Case 5: Victory within limit successfully completes MAX_FLIPS (✓)")

	# Case 6: Above-limit run (16 flips)
	tracker.flip_count = 16
	var results_fail = tracker.evaluate_objectives(w3_l06, true)
	assert(not ("max_flips" in results_fail["completed_objectives"]), "Tracker must NOT award max_flips when flips (16) > limit (14)")

	var panel_fail = mission_hud_scene.instantiate()
	add_child(panel_fail)
	panel_fail.setup_level(w3_l06)
	panel_fail._fallback_flips = 16
	var fail_row = panel_fail._tracked_rows[1]
	panel_fail._update_max_flips_row(fail_row, false)
	assert(fail_row.status_label.text == MissionHUD.STATUS_CROSS, "Exceeded flips must be ✗")
	panel_fail._on_level_victory(results_fail)
	assert(fail_row.status_label.text == MissionHUD.STATUS_CROSS, "Upon victory above limit, status MUST remain ✗")
	assert(not fail_row.is_completed, "is_completed must remain false upon victory above limit")
	assert(fail_row.is_failed, "is_failed must be true")
	panel_fail.queue_free()
	tracker.queue_free()
	print("  ✓ Case 6: Victory above limit withholds MAX_FLIPS star and marks failed (✗)")


## Test Case 7: Restart resets objective state and flip count
func _test_case_7_restart_reset() -> void:
	print("\n[Case 7] Verifying restart / new game reset...")

	var panel = mission_hud_scene.instantiate()
	add_child(panel)

	var w3_l06: LevelData = load("res://resources/levels/world_3/level_06.tres")
	panel.setup_level(w3_l06)
	var flip_row = panel._tracked_rows[1]

	# Advance until failed
	panel._fallback_flips = 20
	panel._update_max_flips_row(flip_row, false)
	assert(flip_row.is_failed, "Must be failed after 20 flips")
	assert(flip_row.status_label.text == MissionHUD.STATUS_CROSS, "Status must be ✗")

	# Trigger restart signal
	GameManager.game_started.emit()
	assert(flip_row.value_label.text == "0 / 14", "Restart must reset value label to '0 / 14'")
	assert(flip_row.status_label.text == MissionHUD.STATUS_PENDING, "Restart must reset status to ○ (pending)")
	assert(not flip_row.is_failed, "Restart must reset is_failed to false")
	assert(not flip_row.is_completed, "Restart must reset is_completed to false")

	panel.queue_free()
	print("  ✓ Case 7: Restart cleanly resets flip count and returns objective to pending")


## Test Case 8: HUD displayed status matches objective tracker status
func _test_case_8_hud_tracker_sync() -> void:
	print("\n[Case 8] Verifying HUD and ObjectiveTracker authoritative synchronization...")

	var lvl: LevelData = load("res://resources/levels/world_2/level_02.tres") # limit 9
	var tracker := ObjectiveTracker.new()
	add_child(tracker)

	var panel = mission_hud_scene.instantiate()
	add_child(panel)
	panel.setup_level(lvl)
	var flip_row = panel._tracked_rows[1]

	# Point A: Run in progress, 4 flips
	tracker.flip_count = 4
	panel._fallback_flips = 4
	panel._update_max_flips_row(flip_row, false)
	var eval_in_progress = tracker.evaluate_objectives(lvl, false)
	# In tracker: reached_gate is false, so achieved is false (not yet complete)
	assert(not ("max_flips" in eval_in_progress["completed_objectives"]), "Tracker: run in progress cannot be completed")
	# In HUD: pending (○), not completed
	assert(flip_row.status_label.text == MissionHUD.STATUS_PENDING, "HUD: run in progress must be pending (○)")
	assert(not flip_row.is_completed, "HUD: is_completed must be false")

	# Point B: Run ended with victory, 8 flips <= 9
	tracker.flip_count = 8
	panel._fallback_flips = 8
	var eval_victory = tracker.evaluate_objectives(lvl, true)
	assert("max_flips" in eval_victory["completed_objectives"], "Tracker: achieved on victory")
	panel._on_level_victory(eval_victory)
	assert(flip_row.status_label.text == MissionHUD.STATUS_CHECK, "HUD: checkmark (✓) on victory")
	assert(flip_row.is_completed, "HUD: is_completed true on victory")

	panel.queue_free()
	tracker.queue_free()
	print("  ✓ Case 8: HUD and ObjectiveTracker remain in strict agreement across states")


## Test Case 9: Cross-world coverage (Worlds 1-5)
func _test_case_9_cross_world_coverage() -> void:
	print("\n[Case 9] Verifying MAX_FLIPS initial pending state across all 5 worlds...")

	var test_levels: Array[Dictionary] = [
		{"world": 1, "path": "res://resources/levels/world_1/level_01.tres", "limit": 6},
		{"world": 2, "path": "res://resources/levels/world_2/level_02.tres", "limit": 9},
		{"world": 3, "path": "res://resources/levels/world_3/level_06.tres", "limit": 14},
		{"world": 4, "path": "res://resources/levels/world_4/level_01.tres", "limit": 12},
		{"world": 5, "path": "res://resources/levels/world_5/level_01.tres", "limit": 8},
	]

	for entry in test_levels:
		var lvl: LevelData = load(entry["path"])
		var panel = mission_hud_scene.instantiate()
		add_child(panel)
		panel.setup_level(lvl)

		var flip_row: MissionHUD.ObjectiveRow = null
		for row in panel._tracked_rows:
			if row.objective.type == LevelObjective.ObjectiveType.MAX_FLIPS:
				flip_row = row
				break

		assert(flip_row != null, "World %d (%s) must contain MAX_FLIPS objective" % [entry["world"], entry["path"]])
		assert(flip_row.value_label.text == "0 / %d" % entry["limit"], "World %d initial text mismatch" % entry["world"])
		assert(flip_row.status_label.text == MissionHUD.STATUS_PENDING, 
			"World %d initial status MUST be ○ (pending), found '%s'" % [entry["world"], flip_row.status_label.text])
		assert(not flip_row.is_completed, "World %d must not start completed" % entry["world"])
		assert(not flip_row.is_failed, "World %d must not start failed" % entry["world"])

		panel.queue_free()
		print("  ✓ World %d (%s, limit %d): starts pending (0 / %d ○)" % [entry["world"], entry["path"].get_file(), entry["limit"], entry["limit"]])


## Test Case 10: COLLECT_SHARDS and REACH_GATE remain unaffected
func _test_case_10_other_objectives_unaffected() -> void:
	print("\n[Case 10] Verifying COLLECT_SHARDS and REACH_GATE continue operating as designed...")

	var w4_l01: LevelData = load("res://resources/levels/world_4/level_01.tres") # Reach Gate, Flips <= 7, Shards >= 5
	var panel = mission_hud_scene.instantiate()
	add_child(panel)
	panel.setup_level(w4_l01)

	var gate_row = panel._tracked_rows[0]
	var flip_row = panel._tracked_rows[1]
	var shard_row = panel._tracked_rows[2]

	# Initially: gate pending, flips pending, shards pending
	assert(gate_row.status_label.text == MissionHUD.STATUS_PENDING, "Gate row initially pending")
	assert(flip_row.status_label.text == MissionHUD.STATUS_PENDING, "Flip row initially pending")
	assert(shard_row.status_label.text == MissionHUD.STATUS_PENDING, "Shard row initially pending")

	# Collecting shards progresses shards independently
	GameManager.run_shards = 0
	GameManager.collect_shard(5)
	assert(shard_row.value_label.text == "5 / 5", "Shard quota reached")
	assert(shard_row.status_label.text == MissionHUD.STATUS_CHECK, "Shard row transitions to ✓ when quota met")
	assert(shard_row.is_completed, "Shard row is_completed true")

	# Flips row remains pending despite shards being complete
	assert(flip_row.status_label.text == MissionHUD.STATUS_PENDING, "Flip row must remain pending when shards complete")

	panel.queue_free()
	print("  ✓ Case 10: COLLECT_SHARDS and REACH_GATE operate independently and accurately")
