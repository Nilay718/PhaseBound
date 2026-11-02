## Automated verification suite for World 5 Star 3 COLLECT_SHARDS objectives.
## Tests:
## 1. Static validation of all 6 World 5 level resources.
## 2. Objective boundary evaluation (target passes, target - 1 fails, survival required).
## 3. Phase Core isolation (cores never increment shard objective counter).
## 4. Multiplier verification (Score Multiplier interaction with shard counter).
## 5. Mission Objective HUD display and live progress integration across World 5.
## 6. Reset behavior on level restart.
## 7. Star 1 & Star 2 non-regression and flip-limit compatibility.
extends Node

const LevelValidatorScript = preload("res://scripts/tools/level_validator.gd")
const MissionHUD = preload("res://scripts/ui/mission_objective_hud.gd")
var mission_hud_scene: PackedScene = preload("res://scenes/ui/mission_objective_hud.tscn")


func _ready() -> void:
	print("\n=================================================================")
	print("--- BEGINNING WORLD 5 STAR 3 (COLLECT_SHARDS) VERIFICATION ---")
	print("=================================================================")
	await get_tree().process_frame

	_test_world_5_static_resources()
	_test_objective_boundaries()
	_test_phase_core_isolation()
	_test_multiplier_behavior()
	_test_mission_hud_integration()
	_test_reset_behavior()
	_test_star1_star2_preservation()

	print("\n=================================================================")
	print("--- ALL WORLD 5 STAR 3 TESTS COMPLETED SUCCESSFULLY ---")
	print("=================================================================")
	get_tree().quit(0)


## Test 1: Verify all 6 World 5 level resources have exact approved configuration
func _test_world_5_static_resources() -> void:
	print("\n[Test 1] Verifying static World 5 level resources...")
	var expected_targets := {
		1: 5.0,
		2: 6.0,
		3: 7.0,
		4: 9.0,
		5: 11.0,
		6: 12.0
	}
	var expected_flips := {
		1: 8.0,
		2: 10.0,
		3: 12.0,
		4: 14.0,
		5: 16.0,
		6: 18.0
	}

	for lvl_num in range(1, 7):
		var path = "res://resources/levels/world_5/level_%02d.tres" % lvl_num
		var lvl: LevelData = load(path)
		assert(lvl != null, "Level resource %s must exist and load" % path)
		assert(lvl.objectives.size() == 3, "Level %s must have exactly 3 objectives" % path)

		# Star 1: reach_gate
		var s1: LevelObjective = lvl.objectives[0]
		assert(s1.type == LevelObjective.ObjectiveType.REACH_GATE, "Star 1 must be REACH_GATE")
		assert(s1.star_index == 1, "Star 1 star_index must be 1")

		# Star 2: max_flips
		var s2: LevelObjective = lvl.objectives[1]
		assert(s2.type == LevelObjective.ObjectiveType.MAX_FLIPS, "Star 2 must be MAX_FLIPS")
		assert(s2.star_index == 2, "Star 2 star_index must be 2")
		assert(s2.target_value == expected_flips[lvl_num], "Star 2 target must be %s (got %s)" % [expected_flips[lvl_num], s2.target_value])

		# Star 3: collect_shards
		var s3: LevelObjective = lvl.objectives[2]
		assert(s3.id == "collect_shards", "Star 3 id must be 'collect_shards'")
		assert(s3.type == LevelObjective.ObjectiveType.COLLECT_SHARDS, "Star 3 type must be COLLECT_SHARDS (4)")
		assert(s3.star_index == 3, "Star 3 star_index must be 3")
		assert(s3.target_value == expected_targets[lvl_num], "Star 3 target must be %s (got %s)" % [expected_targets[lvl_num], s3.target_value])
		assert(s3.description == "Collect at least %d Energy Shards" % int(expected_targets[lvl_num]), "Description mismatch: %s" % s3.description)

		print("  ✓ W5-L%02d: Star 1 (gate), Star 2 (flips <= %d), Star 3 (shards >= %d) verified" % [lvl_num, int(s2.target_value), int(s3.target_value)])


## Test 2: Verify boundary evaluations (target passes, target - 1 fails, survival required)
func _test_objective_boundaries() -> void:
	print("\n[Test 2] Verifying objective boundary evaluations...")

	for lvl_num in range(1, 7):
		var path = "res://resources/levels/world_5/level_%02d.tres" % lvl_num
		var lvl: LevelData = load(path)
		var target: int = int(lvl.objectives[2].target_value)

		var tracker := ObjectiveTracker.new()

		# Case A: Below target (target - 1) -> must FAIL Star 3
		tracker.shards_collected = target - 1
		tracker.flip_count = 0
		var res_fail = tracker.evaluate_objectives(lvl, true)
		assert(not res_fail["completed_objectives"].has("collect_shards"), "W5-L%02d: %d shards must fail Star 3" % [lvl_num, target - 1])
		assert(res_fail["stars"] == 2, "W5-L%02d: Star 1 and 2 pass, Star 3 fails -> 2 stars" % lvl_num)

		# Case B: Exactly target -> must PASS Star 3
		tracker.shards_collected = target
		var res_pass = tracker.evaluate_objectives(lvl, true)
		assert(res_pass["completed_objectives"].has("collect_shards"), "W5-L%02d: %d shards must pass Star 3" % [lvl_num, target])
		assert(res_pass["stars"] == 3, "W5-L%02d: All 3 pass -> 3 stars" % lvl_num)

		# Case C: Above target -> must PASS Star 3
		tracker.shards_collected = target + 2
		var res_above = tracker.evaluate_objectives(lvl, true)
		assert(res_above["completed_objectives"].has("collect_shards"), "W5-L%02d: %d shards must pass Star 3" % [lvl_num, target + 2])

		# Case D: Did NOT reach gate -> all objectives fail
		tracker.shards_collected = target
		var res_nogate = tracker.evaluate_objectives(lvl, false)
		assert(not res_nogate["completed_objectives"].has("collect_shards"), "W5-L%02d: Without reaching gate, Star 3 must not be awarded" % lvl_num)
		assert(res_nogate["stars"] == 0, "W5-L%02d: Failed run must receive 0 stars" % lvl_num)

		tracker.queue_free()
		print("  ✓ W5-L%02d: Boundary verified (fail at %d, pass at %d, survive required)" % [lvl_num, target - 1, target])


## Test 3: Phase Core collection must NOT increment shard objective counter
func _test_phase_core_isolation() -> void:
	print("\n[Test 3] Verifying Phase Core isolation from shard objective counter...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.run_shards = 0
	GameManager.physical_shards = 0
	GameManager.run_phase_cores.clear()

	var tracker := ObjectiveTracker.new()
	add_child(tracker)

	# Initial state: 0 shards
	assert(tracker.shards_collected == 0, "Tracker must start with 0 shards")

	# Collect Phase Core
	GameManager.collect_phase_core("core_w5_l01")
	assert(GameManager.run_phase_cores.size() == 1, "Phase core must be recorded in GameManager")
	assert(GameManager.run_shards == 0, "Phase core must NOT increment run_shards")
	assert(tracker.shards_collected == 0, "Phase core must NOT increment tracker shards_collected")

	# Collect actual Energy Shard
	GameManager.collect_shard(1)
	assert(tracker.shards_collected == 1, "Energy Shard must increment tracker shards_collected")

	tracker.queue_free()
	print("  ✓ Phase Cores are strictly isolated from Energy Shard counter")


## Test 4: Inspect Multiplier interaction with shard counter
func _test_multiplier_behavior() -> void:
	print("\n[Test 4] Inspecting Score Multiplier interaction with shard counter...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.run_shards = 0
	GameManager.physical_shards = 0
	PowerUpManager.reset()

	var tracker := ObjectiveTracker.new()
	add_child(tracker)

	# Collect 1 shard without multiplier
	GameManager.collect_shard(1)
	assert(GameManager.run_shards == 1, "Without multiplier: run_shards must be 1")
	assert(GameManager.physical_shards == 1, "Without multiplier: physical_shards must be 1")
	assert(tracker.shards_collected == 1, "Without multiplier: tracker shards_collected must be 1")

	# Activate Score Multiplier
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	assert(PowerUpManager.has_multiplier() == true, "Multiplier must be active")

	# Collect 1 shard WITH multiplier
	GameManager.collect_shard(1)
	# Multiplier DOES double banked currency: 1 + 2 = 3
	assert(GameManager.run_shards == 3, "Multiplier doubles currency run_shards to 3 (got: %d)" % GameManager.run_shards)
	# Multiplier does NOT double physical shard count: 1 + 1 = 2
	assert(GameManager.physical_shards == 2, "Multiplier must NOT double physical_shards (must be 2, got: %d)" % GameManager.physical_shards)
	# Multiplier does NOT double objective tracker: 1 + 1 = 2
	assert(tracker.shards_collected == 2, "Multiplier must NOT double objective tracker shards_collected (must be 2, got: %d)" % tracker.shards_collected)

	PowerUpManager.reset()
	tracker.queue_free()
	print("  ✓ Score Multiplier strictly doubles currency while objective counter tracks actual physical shards")


## Test 5: Verify Mission Objective HUD displays correct targets and live updates
func _test_mission_hud_integration() -> void:
	print("\n[Test 5] Verifying Mission Objective HUD integration across World 5...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_state = GameManager.State.PLAYING

	var panel = mission_hud_scene.instantiate()
	add_child(panel)

	var targets := {
		1: 5,
		2: 6,
		3: 7,
		4: 9,
		5: 11,
		6: 12
	}

	for lvl_num in range(1, 7):
		GameManager.run_shards = 0
		GameManager.physical_shards = 0

		var path = "res://resources/levels/world_5/level_%02d.tres" % lvl_num
		var lvl: LevelData = load(path)
		panel.setup_level(lvl)

		var expected_t = targets[lvl_num]
		var shard_row = panel._tracked_rows[2]
		assert(shard_row.objective.type == LevelObjective.ObjectiveType.COLLECT_SHARDS, "W5-L%02d Row 2 must be COLLECT_SHARDS" % lvl_num)
		assert(shard_row.value_label.text == "0 / %d" % expected_t, "W5-L%02d Initial display must be '0 / %d'" % [lvl_num, expected_t])
		assert(shard_row.status_label.text == MissionHUD.STATUS_PENDING, "W5-L%02d Initial status must be ○" % lvl_num)

		# Collect up to target - 1
		for i in range(expected_t - 1):
			GameManager.collect_shard(1)
		assert(shard_row.value_label.text == "%d / %d" % [expected_t - 1, expected_t], "Must show '%d / %d'" % [expected_t - 1, expected_t])
		assert(shard_row.status_label.text == MissionHUD.STATUS_PENDING, "Under target status must remain ○")

		# Collect target-th shard
		GameManager.collect_shard(1)
		assert(shard_row.value_label.text == "%d / %d" % [expected_t, expected_t], "Must show '%d / %d'" % [expected_t, expected_t])
		assert(shard_row.status_label.text == MissionHUD.STATUS_CHECK, "At target status must transition to ✓")

	panel.queue_free()
	print("  ✓ Mission Objective HUD displays correct targets and live transitions across all 6 World 5 levels")


## Test 6: Verify reset behavior on level restart
func _test_reset_behavior() -> void:
	print("\n[Test 6] Verifying reset behavior on level restart...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.run_shards = 0
	GameManager.physical_shards = 0
	GameManager.collect_shard(5)
	assert(GameManager.run_shards == 5, "Shards collected must be 5")
	assert(GameManager.physical_shards == 5, "Physical shards must be 5")

	# Test start_game() reset
	GameManager.start_game()
	assert(GameManager.run_shards == 0, "start_game() must reset run_shards to 0")
	assert(GameManager.physical_shards == 0, "start_game() must reset physical_shards to 0")

	# Test new tracker clean slate
	var tracker := ObjectiveTracker.new()
	assert(tracker.shards_collected == 0, "New tracker must have 0 shards")
	tracker.queue_free()

	print("  ✓ Shard progress resets cleanly on level restart")


## Test 7: Verify Star 1 and Star 2 preserved and compatible with Star 3
func _test_star1_star2_preservation() -> void:
	print("\n[Test 7] Verifying Star 1 and Star 2 preservation & flip compatibility...")

	var expected_flips := {1: 8, 2: 10, 3: 12, 4: 14, 5: 16, 6: 18}

	for lvl_num in range(1, 7):
		var path = "res://resources/levels/world_5/level_%02d.tres" % lvl_num
		var lvl: LevelData = load(path)

		var flips_target = int(lvl.objectives[1].target_value)
		assert(flips_target == expected_flips[lvl_num], "W5-L%02d: Star 2 target must be %d (got %d)" % [lvl_num, expected_flips[lvl_num], flips_target])

		# Verify simultaneous 3-star feasibility
		var tracker := ObjectiveTracker.new()
		tracker.flip_count = flips_target # at flip budget
		tracker.shards_collected = int(lvl.objectives[2].target_value) # at shard budget
		var res = tracker.evaluate_objectives(lvl, true)
		assert(res["stars"] == 3, "W5-L%02d: Must earn 3 stars when meeting both flip and shard budgets" % lvl_num)
		tracker.queue_free()

		print("  ✓ W5-L%02d: Star 1 (gate), Star 2 (flips <= %d), Star 3 (shards >= %d) compatible" % [lvl_num, flips_target, int(lvl.objectives[2].target_value)])

