## Automated test suite for Phase 7: Campaign Foundation, Progression, and Modular Objectives.
extends Node


func _ready() -> void:
	print("\n--- BEGINNING PHASE 7 CAMPAIGN & PROGRESSION VERIFICATION ---")
	await get_tree().process_frame

	_test_save_migration_and_resilience()
	_test_objective_evaluator()
	_test_extraction_gate_single_trigger()
	_test_campaign_vs_endless_mode_isolation()
	_test_six_level_catalog_resources()
	_test_sequential_unlocks_and_launch_guards()
	_test_monotonic_progress_preservation()
	_test_safe_resource_catalog_access_and_errors()

	print("--- ALL PHASE 7 PROGRESSION TESTS PASSED SUCCESSFULLY! ---")
	get_tree().quit(0)


func _test_save_migration_and_resilience() -> void:
	print("Running Test 1: Save migration & error recovery...")

	var save_path: String = "user://test_sandbox/test_progression_save.cfg"
	ProgressionManager.set_custom_save_path(save_path)
	var backup_config := ConfigFile.new()
	var had_backup: bool = false

	# Subtest 1A: Legacy v1 to v2 Migration
	var legacy_config := ConfigFile.new()
	legacy_config.set_value("records", "high_score", 4500)
	legacy_config.set_value("audio", "bgm_volume", 0.55)
	legacy_config.set_value("audio", "sfx_volume", 0.75)
	legacy_config.save(save_path)

	# Force ProgressionManager reload
	ProgressionManager.load_data()

	assert(ProgressionManager.endless_high_score == 4500, "Legacy high score must be preserved as endless_high_score (4500), got %d" % ProgressionManager.endless_high_score)
	assert(GameManager.high_score == 4500, "GameManager.high_score must reflect migrated endless score (4500)")
	assert(abs(AudioManager.bgm_volume - 0.55) < 0.02, "Migrated BGM volume must be preserved (~0.55)")
	assert(abs(AudioManager.sfx_volume - 0.75) < 0.02, "Migrated SFX volume must be preserved (~0.75)")
	assert(ProgressionManager.is_level_unlocked("w1_l01"), "Level w1_l01 must be unlocked by default in v2")

	# Subtest 1B: Recording level completion updates persistent progress
	ProgressionManager.record_level_completion("w1_l01", 3, 24.5, ["reach_gate", "max_flips", "time_limit"])
	assert(ProgressionManager.get_level_stars("w1_l01") == 3, "w1_l01 must record 3 stars")
	assert(ProgressionManager.is_level_unlocked("w1_l02"), "Completing w1_l01 must unlock w1_l02")

	# Subtest 1C: Corrupt file recovery
	var corrupt_file := FileAccess.open(save_path, FileAccess.WRITE)
	if corrupt_file:
		corrupt_file.store_string("THIS IS A CORRUPT FILE {{[[ !@#$%^&*")
		corrupt_file.close()

	ProgressionManager.load_data()
	assert(ProgressionManager.is_level_unlocked("w1_l01"), "Corrupt file must trigger safe defaults recovery")

	# Restore original backup if had one
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	if FileAccess.file_exists(save_path + ".bak"):
		DirAccess.remove_absolute(save_path + ".bak")
	ProgressionManager.reset_save_path()

	print("✓ Test 1: Save migration, level recording, and corrupt file recovery passed")


func _test_objective_evaluator() -> void:
	print("Running Test 2: Modular objective evaluation...")

	var tracker := ObjectiveTracker.new()
	add_child(tracker)

	var level_data := preload("res://resources/levels/world_1/level_01.tres")
	assert(level_data != null, "level_01.tres must load successfully")
	assert(level_data.objectives.size() == 3, "level_01 must define 3 objectives")

	# Scenario A: Flawless Run (32.0s, 3 flips, gate reached) -> 3 Stars
	tracker.elapsed_time = 32.0
	tracker.flip_count = 3
	var res_a: Dictionary = tracker.evaluate_objectives(level_data, true)
	assert(res_a["stars"] == 3, "Flawless run must award 3 stars, got %d" % res_a["stars"])
	assert(res_a["completed_objectives"].size() == 3, "All 3 objectives must be achieved")

	# Scenario B: Flawless gate reached but over time limit (52.0s, 3 flips) -> 2 Stars
	tracker.elapsed_time = 52.0
	tracker.flip_count = 3
	var res_b: Dictionary = tracker.evaluate_objectives(level_data, true)
	assert(res_b["stars"] == 2, "Over-time run must award 2 stars, got %d" % res_b["stars"])
	assert(res_b["completed_objectives"].has("reach_gate"), "reach_gate must pass")
	assert(res_b["completed_objectives"].has("max_flips"), "max_flips must pass")
	assert(!res_b["completed_objectives"].has("time_limit"), "time_limit must fail")

	# Scenario C: Too many flips (32.0s, 8 flips) -> 2 Stars
	tracker.elapsed_time = 32.0
	tracker.flip_count = 8
	var res_c: Dictionary = tracker.evaluate_objectives(level_data, true)
	assert(res_c["stars"] == 2, "High-flip run must award 2 stars, got %d" % res_c["stars"])
	assert(res_c["completed_objectives"].has("reach_gate"), "reach_gate must pass")
	assert(res_c["completed_objectives"].has("time_limit"), "time_limit must pass")
	assert(!res_c["completed_objectives"].has("max_flips"), "max_flips must fail")

	# Scenario D: Player dies before gate (reached_gate = false) -> 0 Stars
	var res_d: Dictionary = tracker.evaluate_objectives(level_data, false)
	assert(res_d["stars"] == 0, "Unreached gate must award 0 stars, got %d" % res_d["stars"])

	tracker.queue_free()
	print("✓ Test 2: Modular objective evaluation verified across all scenarios")


func _test_extraction_gate_single_trigger() -> void:
	print("Running Test 3: Extraction Gate single-trigger invariant...")

	var gate_scene := preload("res://scenes/environment/extraction_gate.tscn")
	var gate: ExtractionGate = gate_scene.instantiate()
	add_child(gate)

	var tracker := {"count": 0}
	gate.gate_entered.connect(func(): tracker["count"] += 1)

	var mock_player := CharacterBody2D.new()
	mock_player.add_to_group("player")
	add_child(mock_player)

	gate._on_body_entered(mock_player)
	assert(tracker["count"] == 1, "First body enter must trigger gate_entered (1), got %d" % tracker["count"])

	# Simulate subsequent multi-frame entries
	gate._on_body_entered(mock_player)
	gate._on_body_entered(mock_player)
	assert(tracker["count"] == 1, "Subsequent body entries must be blocked by atomic guard (still 1), got %d" % tracker["count"])

	mock_player.queue_free()
	gate.queue_free()
	print("✓ Test 3: Extraction Gate atomic single-trigger invariant verified")


func _test_campaign_vs_endless_mode_isolation() -> void:
	print("Running Test 4: Mode isolation (Campaign vs Endless)...")

	var level_data := preload("res://resources/levels/world_1/level_01.tres")

	# Subtest 4A: Endless Mode Configuration
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_level_data = null
	GameManager.start_game()

	assert(GameManager.base_speed == 340.0, "Endless base speed must be 340.0")
	assert(GameManager.max_speed == 720.0, "Endless max speed must ramp up to 720.0")
	assert(GameManager.current_state == GameManager.State.PLAYING, "GameManager must be in PLAYING state")

	# Subtest 4B: Campaign Mode Configuration
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = level_data
	GameManager.start_game()

	assert(GameManager.base_speed == 340.0, "Campaign base speed must be 340.0")
	assert(GameManager.max_speed == 420.0, "Campaign Level 1 max speed must be capped at 420.0, got %f" % GameManager.max_speed)
	assert(GameManager.current_state == GameManager.State.PLAYING, "GameManager must be in PLAYING state")

	# Subtest 4C: Victory State
	GameManager.trigger_level_victory({"stars": 3, "time": 24.5, "completed_objectives": ["reach_gate"]})
	assert(GameManager.current_state == GameManager.State.VICTORY, "State must transition to VICTORY")
	assert(get_tree().paused, "Victory must pause the scene tree")

	# Clean up tree pause
	get_tree().paused = false
	GameManager.current_state = GameManager.State.READY

	print("✓ Test 4: Mode isolation, speed bounds, and victory state verified")


func _test_six_level_catalog_resources() -> void:
	print("Running Test 5: Six-level resource catalog and schema validation...")

	var expected_levels: Array[Dictionary] = [
		{ "id": "w1_l01", "num": 1, "dist": 800.0, "par": 48.0, "flips": 6.0, "title": "THE FRACTURE" },
		{ "id": "w1_l02", "num": 2, "dist": 1050.0, "par": 54.0, "flips": 8.0, "title": "NEON PURSUIT" },
		{ "id": "w1_l03", "num": 3, "dist": 1250.0, "par": 58.0, "flips": 9.0, "title": "CIRCUIT BREACH" },
		{ "id": "w1_l04", "num": 4, "dist": 1450.0, "par": 64.0, "flips": 11.0, "title": "DISTRICT RUNNER" },
		{ "id": "w1_l05", "num": 5, "dist": 1650.0, "par": 68.0, "flips": 13.0, "title": "SKYLINE OVERDRIVE" },
		{ "id": "w1_l06", "num": 6, "dist": 1900.0, "par": 76.0, "flips": 15.0, "title": "METROPOLIS APEX" }
	]

	for i in range(1, 7):
		var res_path: String = "res://resources/levels/world_1/level_0%d.tres" % i
		assert(ResourceLoader.exists(res_path), "Resource must exist at %s" % res_path)

		var level_data: LevelData = load(res_path) as LevelData
		assert(level_data != null, "Resource at %s must load as a valid LevelData instance" % res_path)

		var expected: Dictionary = expected_levels[i - 1]
		assert(level_data.level_id == expected["id"], "Level %d id must be %s, got %s" % [i, expected["id"], level_data.level_id])
		assert(level_data.world_id == 1, "Level %d world_id must be 1" % i)
		assert(level_data.level_number == expected["num"], "Level %d level_number must be %d" % [i, expected["num"]])
		assert(level_data.title == expected["title"], "Level %d title mismatch" % i)
		assert(level_data.target_distance == expected["dist"], "Level %d target_distance must be %f" % [i, expected["dist"]])
		assert(level_data.par_time == expected["par"], "Level %d par_time must be %f" % [i, expected["par"]])
		assert(level_data.base_speed >= 340.0, "Level %d base_speed must be >= 340.0" % i)
		assert(level_data.max_speed >= level_data.base_speed, "Level %d max_speed must be >= base_speed" % i)

		# Validate objectives schema
		assert(level_data.objectives.size() == 3, "Level %d must have exactly 3 objectives" % i)
		var obj_gate: LevelObjective = level_data.objectives[0]
		assert(obj_gate.id == "reach_gate" and obj_gate.type == LevelObjective.ObjectiveType.REACH_GATE, "Objective 1 must be REACH_GATE")
		var obj_flips: LevelObjective = level_data.objectives[1]
		assert(obj_flips.id == "max_flips" and obj_flips.type == LevelObjective.ObjectiveType.MAX_FLIPS, "Objective 2 must be MAX_FLIPS")
		assert(obj_flips.target_value == expected["flips"], "Objective 2 target_value must match expected flips limit")
		var obj_time: LevelObjective = level_data.objectives[2]
		assert(obj_time.id == "time_limit" and obj_time.type == LevelObjective.ObjectiveType.TIME_LIMIT, "Objective 3 must be TIME_LIMIT")
		assert(obj_time.target_value == expected["par"], "Objective 3 target_value must match par_time")

		# Validate curated timeline schema & monotonicity
		assert(level_data.curated_timeline.size() > 0, "Level %d curated_timeline must not be empty" % i)
		var prev_m: float = 0.0
		for event in level_data.curated_timeline:
			assert(event.has("m") and event.has("surface") and event.has("phase"), "Event must contain m, surface, phase keys")
			var m: float = float(event["m"])
			assert(m > 0.0 and m < level_data.target_distance, "Hazard m (%f) must be > 0 and < target_distance (%f)" % [m, level_data.target_distance])
			assert(m >= prev_m, "Timeline must be sorted monotonically by distance (%f >= %f)" % [m, prev_m])
			prev_m = m

			var surface: String = str(event["surface"])
			assert(surface == "floor" or surface == "ceiling", "Surface must be 'floor' or 'ceiling', got %s" % surface)

			var phase: int = int(event["phase"])
			assert(phase == PhaseManager.Phase.BLUE or phase == PhaseManager.Phase.MAGENTA, "Phase must be BLUE (0) or MAGENTA (1), got %d" % phase)

		print("  - Level %d (%s, %.0fm): Verified schema, 3 objectives, and %d timeline hazards" % [i, level_data.title, level_data.target_distance, level_data.curated_timeline.size()])

	print("✓ Test 5: All 6 LevelData resources loaded, validated, and verified conforming to schemas")


func _test_sequential_unlocks_and_launch_guards() -> void:
	print("Running Test 6: Sequential unlocking and launch guards...")

	var save_path: String = "user://test_sandbox/test_progression_seq_save.cfg"
	ProgressionManager.set_custom_save_path(save_path)
	var backup_config := ConfigFile.new()
	var had_backup: bool = false

	# Reset state to default first-launch
	ProgressionManager._set_defaults()

	# Invariant 1: Level 1 must be unlocked by default; Levels 2-6 must be locked
	assert(ProgressionManager.is_level_unlocked("w1_l01"), "Level 1 must be unlocked by default")
	assert(ProgressionManager.can_play_level("w1_l01"), "Level 1 must be playable")
	for i in range(2, 7):
		var lid := "w1_l0%d" % i
		assert(!ProgressionManager.is_level_unlocked(lid), "Level %s must be locked initially" % lid)
		assert(!ProgressionManager.can_play_level(lid), "Level %s must not be playable initially" % lid)
		assert(!ProgressionManager.launch_level(lid), "launch_level must reject locked level %s" % lid)

	# Invariant 2: Completing Level N unlocks Level N+1 sequentially
	for i in range(1, 6):
		var current_lid := "w1_l0%d" % i
		var next_lid := "w1_l0%d" % (i + 1)

		assert(ProgressionManager.can_play_level(current_lid), "Level %s must be playable before completion" % current_lid)
		assert(!ProgressionManager.can_play_level(next_lid), "Level %s must remain locked before %s is completed" % [next_lid, current_lid])

		# Complete current level
		ProgressionManager.record_level_completion(current_lid, 2, 45.0, ["reach_gate", "time_limit"])

		# Next level is now unlocked
		assert(ProgressionManager.is_level_unlocked(next_lid), "Completing %s must unlock %s" % [current_lid, next_lid])
		assert(ProgressionManager.can_play_level(next_lid), "Level %s must now be playable" % next_lid)

		# Prior level remains unlocked and replayable
		assert(ProgressionManager.can_play_level(current_lid), "Completed level %s must remain replayable" % current_lid)
		assert(ProgressionManager.launch_level(current_lid), "launch_level must succeed for completed level %s" % current_lid)

	# Invariant 3: Completing final level (Level 6) records completion without crashing
	assert(ProgressionManager.can_play_level("w1_l06"), "Level 6 must be playable")
	ProgressionManager.record_level_completion("w1_l06", 3, 70.0, ["reach_gate", "max_flips", "time_limit"])
	assert(ProgressionManager.get_level_stars("w1_l06") == 3, "Level 6 completion must be recorded")

	# Restore backup
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	if FileAccess.file_exists(save_path + ".bak"):
		DirAccess.remove_absolute(save_path + ".bak")
	ProgressionManager.reset_save_path()

	print("✓ Test 6: First-launch defaults, sequential unlocking, and launch guards verified")


func _test_monotonic_progress_preservation() -> void:
	print("Running Test 7: Monotonic progress preservation on replay...")

	var save_path: String = "user://test_sandbox/test_progression_mono_save.cfg"
	ProgressionManager.set_custom_save_path(save_path)
	var backup_config := ConfigFile.new()
	var had_backup: bool = false

	ProgressionManager._set_defaults()

	# Run 1: High quality run on Level 1 (3 stars, 42.0s, all 3 objectives)
	ProgressionManager.record_level_completion("w1_l01", 3, 42.0, ["reach_gate", "max_flips", "time_limit"])
	var rec1: Dictionary = ProgressionManager.get_level_record("w1_l01")
	assert(rec1["stars"] == 3, "Initial stars must be 3")
	assert(is_equal_approx(rec1["best_time"], 42.0), "Initial best time must be 42.0s")
	assert(rec1["objectives"].size() == 3, "All 3 objectives recorded")

	# Run 2: Replay with worse performance (1 star, 58.0s, only reach_gate)
	# Subtest: Worse results MUST NOT overwrite historical best results!
	ProgressionManager.record_level_completion("w1_l01", 1, 58.0, ["reach_gate"])
	var rec2: Dictionary = ProgressionManager.get_level_record("w1_l01")
	assert(rec2["stars"] == 3, "Stars must remain 3 despite worse replay (got %d)" % rec2["stars"])
	assert(is_equal_approx(rec2["best_time"], 42.0), "Best time must remain 42.0s despite slower replay (got %f)" % rec2["best_time"])
	assert(rec2["objectives"].size() == 3, "Previously completed objectives must not be erased")

	# Run 3: Replay with faster time but fewer stars (2 stars, 37.5s, reach_gate + time_limit)
	# Subtest: Faster time updates best_time, but lower stars does NOT downgrade stars!
	ProgressionManager.record_level_completion("w1_l01", 2, 37.5, ["reach_gate", "time_limit"])
	var rec3: Dictionary = ProgressionManager.get_level_record("w1_l01")
	assert(rec3["stars"] == 3, "Stars must still remain 3 (never downgraded to 2)")
	assert(is_equal_approx(rec3["best_time"], 37.5), "Best time must update to faster time (37.5s), got %f" % rec3["best_time"])

	# Run 4: Cumulative total stars tally
	ProgressionManager.record_level_completion("w1_l02", 2, 50.0, ["reach_gate", "time_limit"])
	ProgressionManager.record_level_completion("w1_l03", 1, 55.0, ["reach_gate"])
	assert(ProgressionManager.get_total_stars() == 6, "Total campaign stars must equal 3+2+1=6, got %d" % ProgressionManager.get_total_stars())
	assert(ProgressionManager.get_max_campaign_stars() == 18, "Max campaign stars must equal 6 * 3 = 18")

	# Restore backup
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	if FileAccess.file_exists(save_path + ".bak"):
		DirAccess.remove_absolute(save_path + ".bak")
	ProgressionManager.reset_save_path()

	print("✓ Test 7: Monotonic star and time preservation on replay verified")


func _test_safe_resource_catalog_access_and_errors() -> void:
	print("Running Test 8: Safe resource catalog access and error handling...")

	# Valid catalog queries
	assert(ProgressionManager.get_level_count() == 6, "get_level_count must return 6")
	assert(ProgressionManager.get_level_index("w1_l01") == 0, "Level 1 index must be 0")
	assert(ProgressionManager.get_level_index("w1_l06") == 5, "Level 6 index must be 5")
	assert(ProgressionManager.get_level_index("unknown") == -1, "Unknown level index must be -1")

	# Safe index queries
	assert(ProgressionManager.get_level_id_by_index(0) == "w1_l01", "Index 0 must be w1_l01")
	assert(ProgressionManager.get_level_id_by_index(5) == "w1_l06", "Index 5 must be w1_l06")
	assert(ProgressionManager.get_level_id_by_index(-1) == "", "Index -1 must return empty string")
	assert(ProgressionManager.get_level_id_by_index(99) == "", "Index 99 must return empty string")

	# Resource retrieval by ID and index
	var d1: LevelData = ProgressionManager.get_level_data("w1_l01")
	assert(d1 != null and d1.level_id == "w1_l01", "get_level_data('w1_l01') must succeed")
	var d1_idx: LevelData = ProgressionManager.get_level_data_by_index(0)
	assert(d1_idx != null and d1_idx.level_id == "w1_l01", "get_level_data_by_index(0) must succeed")

	# Graceful error handling for missing/invalid resources
	var invalid_data: LevelData = ProgressionManager.get_level_data("w99_l99")
	assert(invalid_data == null, "Querying non-existent level ID must return null safely")

	var invalid_idx_data: LevelData = ProgressionManager.get_level_data_by_index(-5)
	assert(invalid_idx_data == null, "Negative index query must return null safely")

	var invalid_overflow_data: LevelData = ProgressionManager.get_level_data_by_index(100)
	assert(invalid_overflow_data == null, "Out-of-bounds index query must return null safely")

	# Launch guards
	assert(!ProgressionManager.launch_level("w99_l99"), "launch_level must reject non-existent level ID")
	assert(!ProgressionManager.can_play_level("w99_l99"), "can_play_level must reject non-existent level ID")

	print("✓ Test 8: Safe catalog access, error bounds, and missing resource handling verified")


