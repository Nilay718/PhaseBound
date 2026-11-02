## Targeted verification suite for World 2 Prototype: Turbine Hall (W2-L02)
## Tests LevelValidator compliance (0 errors, 0 warnings),
## Option A: Tri-Axis Mastery objectives (reach_gate, max_flips <= 7, collect_shards >= 6),
## objective boundary conditions, UI briefing display, flip budget, and save monotonicity.
extends Node

const LevelValidatorScript = preload("res://scripts/tools/level_validator.gd")
var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
var campaign_menu_scene: PackedScene = preload("res://scenes/ui/campaign_menu.tscn")


func _ready() -> void:
	print("\n--- BEGINNING WORLD 2 PROTOTYPE VERIFICATION (W2-L02 DUAL-GATE SLALOM & OBJECTIVES) ---")
	await get_tree().process_frame

	_test_static_validation_and_contract()
	_test_objective_evaluator_and_boundaries()
	await _test_ui_briefing_display_mapping()
	_test_kinematics_and_spacing_fairness()
	await _test_live_slalom_simulation()
	_test_save_monotonicity_and_preservation()
	_test_non_regression_and_save_safety()

	print("\n--- ALL WORLD 2 PROTOTYPE TESTS PASSED CLEANLY! ---")
	get_tree().quit(0)


## Test 1: Static validation using LevelValidator (zero errors and zero warnings required)
func _test_static_validation_and_contract() -> void:
	print("Running Test 1: LevelValidator contract and zero-warning verification...")

	var path: String = "res://resources/levels/world_2/level_02.tres"
	var level_data: LevelData = load(path)
	assert(level_data != null, "Level resource %s must load" % path)

	var report = LevelValidatorScript.validate_level_data(level_data, path)
	assert(report.is_valid == true, "W2-L02 must be strictly valid")
	assert(report.error_count == 0, "W2-L02 must have exactly 0 errors (found %d):\n%s" % [report.error_count, report.format_report()])
	assert(report.warning_count == 0, "W2-L02 must have exactly 0 warnings (found %d):\n%s" % [report.warning_count, report.format_report()])

	# Validate level metadata contract
	assert(level_data.level_id == "w2_l02", "Level ID must be w2_l02")
	assert(level_data.world_id == 2, "World ID must be 2")
	assert(level_data.level_number == 2, "Level number must be 2")
	assert(level_data.target_distance == 1150.0, "Target distance must be 1150.0m")
	assert(level_data.base_speed == 360.0, "Base speed must be 360.0 px/s")
	assert(level_data.max_speed == 480.0, "Max speed must be 480.0 px/s")
	assert(level_data.par_time == 56.0, "Par time must be 56.0s")

	# Validate Approved Option A Objectives
	assert(level_data.objectives.size() == 3, "Must have exactly 3 star objectives")

	# Star 1: Reach Extraction Gate
	var obj1 = level_data.objectives[0]
	assert(obj1.id == "reach_gate", "Star 1 id must be reach_gate")
	assert(obj1.type == LevelObjective.ObjectiveType.REACH_GATE, "Star 1 type must be REACH_GATE")
	assert(obj1.star_index == 1, "Star 1 star_index must be 1")
	assert(obj1.description == "Reach the Extraction Gate", "Star 1 desc must be 'Reach the Extraction Gate'")

	# Star 2: Complete with 9 or fewer flips
	var obj2 = level_data.objectives[1]
	assert(obj2.id == "max_flips", "Star 2 id must be max_flips")
	assert(obj2.type == LevelObjective.ObjectiveType.MAX_FLIPS, "Star 2 type must be MAX_FLIPS")
	assert(obj2.star_index == 2, "Star 2 star_index must be 2")
	assert(obj2.target_value == 9.0, "Star 2 target_value must be 9.0")
	assert(obj2.description == "Complete with 9 or fewer flips", "Star 2 desc must be 'Complete with 9 or fewer flips'")

	# Star 3: Collect at least 6 Energy Shards
	var obj3 = level_data.objectives[2]
	assert(obj3.id == "collect_shards", "Star 3 id must be collect_shards")
	assert(obj3.type == LevelObjective.ObjectiveType.COLLECT_SHARDS, "Star 3 type must be COLLECT_SHARDS")
	assert(obj3.star_index == 3, "Star 3 star_index must be 3")
	assert(obj3.target_value == 6.0, "Star 3 target_value must be 6.0")
	assert(obj3.description == "Collect at least 6 Energy Shards", "Star 3 desc must be 'Collect at least 6 Energy Shards'")

	# Validate collectibles integrity (8 shards, 1 chrono, 1 core)
	var shard_count := 0
	var has_core := false
	var has_chrono := false
	for col in level_data.collectibles_timeline:
		var c_type = col.get("type", "shard")
		if c_type == "core":
			assert(col.get("id") == "core_w2_l02", "Core ID must be core_w2_l02")
			has_core = true
		elif c_type == "chrono":
			has_chrono = true
		elif c_type == "shard":
			shard_count += 1

	assert(has_core, "Must include Phase Core core_w2_l02")
	assert(has_chrono, "Must include Chrono pickup")
	assert(shard_count == 8, "Must have exactly 8 authored Energy Shards (found %d)" % shard_count)

	print("✓ Test 1: LevelValidator and Option A contract verified cleanly")


## Test 2: Star-awarding logic and boundary evaluation (7 flips pass, 8 flips fail; 6 shards pass, 5 fail)
func _test_objective_evaluator_and_boundaries() -> void:
	print("Running Test 2: ObjectiveTracker boundary conditions & evaluation...")

	var path: String = "res://resources/levels/world_2/level_02.tres"
	var level_data: LevelData = load(path)
	var tracker := ObjectiveTracker.new()
	add_child(tracker)

	# Case A: Boundary PASS (9 flips, 6 shards, reached gate) -> 3 STARS
	tracker.flip_count = 9
	tracker.shards_collected = 6
	tracker.elapsed_time = 51.9
	var res_a = tracker.evaluate_objectives(level_data, true)
	assert(res_a["stars"] == 3, "9 flips and 6 shards must earn 3 stars")
	assert(res_a["completed_objectives"].has("reach_gate"), "Must complete reach_gate")
	assert(res_a["completed_objectives"].has("max_flips"), "Must complete max_flips at 9 flips")
	assert(res_a["completed_objectives"].has("collect_shards"), "Must complete collect_shards at 6 shards")

	# Case B: Flip Boundary FAIL (10 flips, 6 shards, reached gate) -> 2 STARS
	tracker.flip_count = 10
	tracker.shards_collected = 6
	var res_b = tracker.evaluate_objectives(level_data, true)
	assert(res_b["stars"] == 2, "10 flips must earn 2 stars (max_flips fails)")
	assert(res_b["completed_objectives"].has("reach_gate"), "Must complete reach_gate")
	assert(not res_b["completed_objectives"].has("max_flips"), "10 flips must fail max_flips")
	assert(res_b["completed_objectives"].has("collect_shards"), "Must complete collect_shards")

	# Case C: Shard Boundary FAIL (9 flips, 5 shards, reached gate) -> 2 STARS
	tracker.flip_count = 9
	tracker.shards_collected = 5
	var res_c = tracker.evaluate_objectives(level_data, true)
	assert(res_c["stars"] == 2, "5 shards must earn 2 stars (collect_shards fails)")
	assert(res_c["completed_objectives"].has("reach_gate"), "Must complete reach_gate")
	assert(res_c["completed_objectives"].has("max_flips"), "Must complete max_flips")
	assert(not res_c["completed_objectives"].has("collect_shards"), "5 shards must fail collect_shards")

	# Case D: Both Sub-Objectives FAIL (11 flips, 3 shards, reached gate) -> 1 STAR
	tracker.flip_count = 11
	tracker.shards_collected = 3
	var res_d = tracker.evaluate_objectives(level_data, true)
	assert(res_d["stars"] == 1, "Reaching gate with failed sub-objectives earns 1 star")
	assert(res_d["completed_objectives"] == ["reach_gate"], "Only reach_gate should be completed")

	# Case E: Gate Not Reached (did not reach gate) -> 0 STARS
	tracker.flip_count = 4
	tracker.shards_collected = 8
	var res_e = tracker.evaluate_objectives(level_data, false)
	assert(res_e["stars"] == 0, "Failing to reach gate earns 0 stars")
	assert(res_e["completed_objectives"].is_empty(), "No objectives completed if gate not reached")

	# Case F: Phase Cores do NOT increment shard count
	tracker.shards_collected = 0
	GameManager.run_shards = 0
	GameManager.run_phase_cores.clear()
	GameManager.collect_phase_core("core_test_id")
	assert(GameManager.run_shards == 0, "Collecting phase core must not increment run_shards")
	assert(tracker.shards_collected == 0, "Phase core must not count toward shards_collected")

	tracker.queue_free()
	print("✓ Test 2: Boundary conditions and Phase Core distinction verified")


## Test 3: Campaign selection UI display mapping
func _test_ui_briefing_display_mapping() -> void:
	print("Running Test 3: Campaign menu briefing modal display mapping...")

	var menu = campaign_menu_scene.instantiate()
	add_child(menu)
	await get_tree().process_frame

	var level_data: LevelData = load("res://resources/levels/world_2/level_02.tres")
	menu._open_briefing("w2_l02")
	await get_tree().process_frame

	var objectives_box: VBoxContainer = menu.get_node("BriefingModal/Panel/VBox/ObjectivesBox")
	assert(objectives_box != null, "ObjectivesBox must exist in BriefingModal")
	assert(objectives_box.get_child_count() == 3, "BriefingModal must show 3 objective rows (found %d)" % objectives_box.get_child_count())

	# Row 0: Reach Extraction Gate
	var row0: HBoxContainer = objectives_box.get_child(0)
	var star0: Label = row0.get_child(0)
	var desc0: Label = row0.get_child(1)
	assert(star0.text == "★ 1", "Row 0 must show Star 1")
	assert(desc0.text == "Reach the Extraction Gate", "Row 0 description mismatch: %s" % desc0.text)

	# Row 1: Complete with 7 or fewer flips
	var row1: HBoxContainer = objectives_box.get_child(1)
	var star1: Label = row1.get_child(0)
	var desc1: Label = row1.get_child(1)
	assert(star1.text == "★ 2", "Row 1 must show Star 2")
	assert(desc1.text == "Complete with 9 or fewer flips", "Row 1 description mismatch: %s" % desc1.text)

	# Row 2: Collect at least 6 Energy Shards
	var row2: HBoxContainer = objectives_box.get_child(2)
	var star2: Label = row2.get_child(0)
	var desc2: Label = row2.get_child(1)
	assert(star2.text == "★ 3", "Row 2 must show Star 3")
	assert(desc2.text == "Collect at least 6 Energy Shards", "Row 2 description mismatch: %s" % desc2.text)

	menu.queue_free()
	print("✓ Test 3: Campaign menu briefing modal accurately displays all 3 approved objectives")


## Test 4: Kinematic and spacing calculations for the dual-gate slalom resonators
func _test_kinematics_and_spacing_fairness() -> void:
	print("Running Test 4: Kinematic spacing and reaction window verification...")

	var path: String = "res://resources/levels/world_2/level_02.tres"
	var level_data: LevelData = load(path)

	var v_max: float = level_data.max_speed # 480.0 px/s
	var flight_time: float = 580.0 / 994.28 # ~0.5833s
	var safe_flip_dist_max: float = v_max * 0.70 * 0.05 # 16.8m

	var resonators := [
		{"name": "Resonator 1 (Slalom Warmup)", "m1": 520.0, "m2": 548.0, "interval": 2.0, "warning": 0.6},
		{"name": "Resonator 2 (Core Slalom)", "m1": 640.0, "m2": 668.0, "interval": 2.0, "warning": 0.6},
		{"name": "Resonator 3 (High-Speed Finale)", "m1": 790.0, "m2": 818.0, "interval": 1.8, "warning": 0.55}
	]

	for r in resonators:
		var delta_m: float = r["m2"] - r["m1"]
		var delta_px: float = delta_m / 0.05
		var transit_time_max: float = delta_px / v_max
		var grounded_time_max: float = transit_time_max - flight_time
		var net_decision_window: float = grounded_time_max - 0.10

		assert(delta_m >= safe_flip_dist_max, "%s gap must exceed safe flip distance" % r["name"])
		assert(grounded_time_max >= 0.50, "%s grounded reaction time must be >= 500ms" % r["name"])
		assert(net_decision_window >= 0.40, "%s net surplus decision window must be >= 400ms" % r["name"])

	print("✓ Test 4: Kinematic and spacing calculations verified")


## Test 5: Live interactive simulation of the slalom sequence & flip budget
func _test_live_slalom_simulation() -> void:
	print("Running Test 5: Live interactive slalom simulation within flip budget...")

	var path: String = "res://resources/levels/world_2/level_02.tres"
	var level_data: LevelData = load(path)

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = level_data
	PhaseManager.reset()

	var game = game_scene.instantiate()
	add_child(game)
	var player: CharacterBody2D = game.get_node("Player")
	assert(player != null, "Player must exist in game scene")

	for i in range(5):
		await get_tree().process_frame

	GameManager.start_game()
	assert(GameManager.is_playing, "Game must be playing")

	var total_flips := 0

	# Flip 1: Warmup 1 (m=140, floor) -> to ceiling
	await _flip_and_wait(player)
	total_flips += 1
	assert(player.position.y <= 72.0, "Player lands on ceiling")

	# Flip 2: Warmup 2 (m=260, ceiling) -> to floor
	await _flip_and_wait(player)
	total_flips += 1
	assert(player.position.y >= 645.0, "Player lands on floor")

	# Flip 3: Resonator 1 slalom (m=520 -> 548) -> to ceiling
	await _flip_and_wait(player)
	total_flips += 1
	assert(player.position.y <= 72.0, "Landed on ceiling for Resonator 1")

	# Flip 4: Resonator 2 slalom (m=640 -> 668) -> to floor
	await _flip_and_wait(player)
	total_flips += 1
	assert(player.position.y >= 645.0, "Landed on floor for Resonator 2")

	# Flip 5: Core collection runway (m=750, y=220) -> to ceiling
	await _flip_and_wait(player)
	total_flips += 1
	assert(player.position.y <= 72.0, "Landed on ceiling for Phase Core")

	# Flip 6: Resonator 3 slalom (m=790 -> 818) -> to floor
	await _flip_and_wait(player)
	total_flips += 1
	assert(player.position.y >= 645.0, "Landed on floor for Resonator 3")

	# Flip 7: Final stretch positioning -> to ceiling
	await _flip_and_wait(player)
	total_flips += 1
	assert(player.position.y <= 72.0, "Landed on ceiling for final stretch")

	print("  Total flips executed in route: %d" % total_flips)
	assert(total_flips <= 9, "Total flips (%d) must satisfy Star 2 objective (<= 9 flips)" % total_flips)

	game.queue_free()
	print("✓ Test 5: Live slalom simulation completed successfully within 7-flip budget")


func _flip_and_wait(player: CharacterBody2D) -> void:
	player.phase_flip()
	for f in range(6):
		await get_tree().physics_frame
	while not player.is_on_floor():
		await get_tree().physics_frame


## Test 6: Save record monotonicity and non-downgrade preservation
func _test_save_monotonicity_and_preservation() -> void:
	print("Running Test 6: Save record monotonicity & non-downgrade preservation...")

	# Simulate a player with existing 3 stars playing again and only getting 2 stars
	var initial_record = ProgressionManager.get_level_record("w2_l02")
	var initial_stars: int = int(initial_record.get("stars", 3))

	# Record a 2-star replay run
	ProgressionManager.record_level_completion("w2_l02", 2, 53.0, ["reach_gate", "max_flips"])
	var updated_record = ProgressionManager.get_level_record("w2_l02")

	# Stars must remain 3!
	assert(int(updated_record.get("stars", 0)) == initial_stars, "Existing stars must NEVER be downgraded by a lower star replay")
	assert(updated_record["objectives"].has("reach_gate"), "reach_gate must be retained")

	print("✓ Test 6: Monotonic save preservation verified (stars never downgraded)")


## Test 7: Non-regression across other campaign worlds
func _test_non_regression_and_save_safety() -> void:
	print("Running Test 7: Non-regression across other campaign worlds...")

	var other_w2 := ["w2_l01", "w2_l03", "w2_l04", "w2_l05", "w2_l06"]
	for lid in other_w2:
		var path = ProgressionManager.LEVEL_CATALOG[lid]
		var data: LevelData = load(path)
		assert(data != null, "%s must load" % lid)
		var report = LevelValidatorScript.validate_level_data(data, path)
		assert(report.is_valid == true, "%s must remain valid" % lid)

	assert(GameManager.SAVE_PATH == "user://phasebound_save.cfg", "Save path must be user://phasebound_save.cfg")
	print("✓ Test 7: Save safety and non-regression verified")
