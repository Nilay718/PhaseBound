## Comprehensive automated test suite for LevelValidator.
## Validates resource integrity, chronological ordering detection,
## gravity-flip safety physics, collectible bounds, objective feasibility,
## and complete validation of existing World 1 catalog resources.
extends Node

const LevelValidatorScript = preload("res://scripts/tools/level_validator.gd")


func _ready() -> void:
	print("\n--- BEGINNING LEVEL VALIDATOR VERIFICATION ---")
	await get_tree().process_frame

	_test_world_1_catalog_validation()
	_test_world_2_catalog_validation()
	_test_world_3_catalog_validation()
	_test_world_4_catalog_validation()
	_test_world_5_catalog_validation()
	_test_missing_file_handling()
	_test_chronological_ordering_detection()
	_test_gravity_flip_safety_checks()
	_test_impassable_wall_detection()
	_test_collectible_bounds_and_core_rules()
	_test_par_time_feasibility_check()

	print("--- ALL LEVEL VALIDATOR TESTS PASSED SUCCESSFULLY! ---")
	get_tree().quit(0)


func _create_base_valid_level() -> LevelData:
	var level := LevelData.new()
	level.level_id = "w1_l01"
	level.world_id = 1
	level.level_number = 1
	level.title = "TEST LEVEL"
	level.subtitle = "Validation Test"
	level.target_distance = 800.0
	level.base_speed = 340.0
	level.max_speed = 420.0
	level.par_time = 50.0

	var obj_gate := LevelObjective.new()
	obj_gate.id = "reach_gate"
	obj_gate.description = "Reach Extraction Gate"
	obj_gate.star_index = 1
	obj_gate.type = LevelObjective.ObjectiveType.REACH_GATE

	var obj_time := LevelObjective.new()
	obj_time.id = "time_limit"
	obj_time.description = "Finish in time"
	obj_time.star_index = 2
	obj_time.type = LevelObjective.ObjectiveType.TIME_LIMIT
	obj_time.target_value = 50.0

	var obj_flips := LevelObjective.new()
	obj_flips.id = "max_flips"
	obj_flips.description = "Flips limit"
	obj_flips.star_index = 3
	obj_flips.type = LevelObjective.ObjectiveType.MAX_FLIPS
	obj_flips.target_value = 10.0

	level.objectives = [obj_gate, obj_time, obj_flips]

	level.curated_timeline = [
		{ "m": 100.0, "surface": "floor", "phase": 0 },
		{ "m": 250.0, "surface": "ceiling", "phase": 1 },
		{ "m": 400.0, "surface": "floor", "phase": 0 }
	]

	level.collectibles_timeline = [
		{ "m": 60.0, "y": 610.0, "type": "shard", "phase": 0 },
		{ "m": 150.0, "y": 110.0, "type": "shard", "phase": 1 },
		{ "m": 300.0, "y": 610.0, "type": "shard", "phase": 0 },
		{ "m": 450.0, "y": 360.0, "type": "core", "id": "core_w1_l01" },
		{ "m": 550.0, "y": 610.0, "type": "shard", "phase": 0 },
		{ "m": 650.0, "y": 110.0, "type": "shard", "phase": 1 }
	]

	return level


## Test 1: Validate all 6 authored World 1 levels from disk.
func _test_world_1_catalog_validation() -> void:
	print("Running Test 1: Validating World 1 catalog levels...")

	var w1_levels: Array[String] = ["w1_l01", "w1_l02", "w1_l03", "w1_l04", "w1_l05", "w1_l06"]
	for lid in w1_levels:
		var path: String = ProgressionManager.LEVEL_CATALOG[lid]
		var report = LevelValidatorScript.validate_level_file(path)
		assert(report.is_valid == true, "World 1 level '%s' must pass validation with 0 errors. Report:\n%s" % [lid, report.format_report()])
		assert(report.error_count == 0, "Level '%s' must have 0 errors" % lid)
		print("  ✓ %s (%s) passed with 0 errors" % [lid, path])

	print("✓ Test 1: All 6 World 1 levels validated cleanly")


## Test 1B: Validate all 6 authored World 2 levels from disk.
func _test_world_2_catalog_validation() -> void:
	print("Running Test 1B: Validating World 2 catalog levels...")

	var w2_levels: Array[String] = ["w2_l01", "w2_l02", "w2_l03", "w2_l04", "w2_l05", "w2_l06"]
	for lid in w2_levels:
		var path: String = ProgressionManager.LEVEL_CATALOG[lid]
		var report = LevelValidatorScript.validate_level_file(path)
		assert(report.is_valid == true, "World 2 level '%s' must pass validation with 0 errors. Report:\n%s" % [lid, report.format_report()])
		assert(report.error_count == 0, "Level '%s' must have 0 errors" % lid)
		print("  ✓ %s (%s) passed with 0 errors" % [lid, path])

	print("✓ Test 1B: All 6 World 2 levels validated cleanly")


## Test 1C: Validate all 6 authored World 3 levels from disk.
func _test_world_3_catalog_validation() -> void:
	print("Running Test 1C: Validating World 3 catalog levels...")

	var w3_levels: Array[String] = ["w3_l01", "w3_l02", "w3_l03", "w3_l04", "w3_l05", "w3_l06"]
	for lid in w3_levels:
		var path: String = ProgressionManager.LEVEL_CATALOG[lid]
		var report = LevelValidatorScript.validate_level_file(path)
		assert(report.is_valid == true, "World 3 level '%s' must pass validation with 0 errors. Report:\n%s" % [lid, report.format_report()])
		assert(report.error_count == 0, "Level '%s' must have 0 errors" % lid)
		print("  ✓ %s (%s) passed with 0 errors" % [lid, path])

	print("✓ Test 1C: All 6 World 3 levels validated cleanly")


## Test 1D: Validate all 6 authored World 4 levels from disk.
func _test_world_4_catalog_validation() -> void:
	print("Running Test 1D: Validating World 4 catalog levels...")

	var w4_levels: Array[String] = ["w4_l01", "w4_l02", "w4_l03", "w4_l04", "w4_l05", "w4_l06"]
	for lid in w4_levels:
		var path: String = ProgressionManager.LEVEL_CATALOG[lid]
		var report = LevelValidatorScript.validate_level_file(path)
		assert(report.is_valid == true, "World 4 level '%s' must pass validation with 0 errors. Report:\n%s" % [lid, report.format_report()])
		assert(report.error_count == 0, "Level '%s' must have 0 errors" % lid)
		print("  ✓ %s (%s) passed with 0 errors" % [lid, path])

	print("✓ Test 1D: All 6 World 4 levels validated cleanly")


## Test 1E: Validate all 6 authored World 5 levels from disk.
func _test_world_5_catalog_validation() -> void:
	print("Running Test 1E: Validating World 5 catalog levels...")

	var w5_levels: Array[String] = ["w5_l01", "w5_l02", "w5_l03", "w5_l04", "w5_l05", "w5_l06"]
	for lid in w5_levels:
		var path: String = ProgressionManager.LEVEL_CATALOG[lid]
		var report = LevelValidatorScript.validate_level_file(path)
		assert(report.is_valid == true, "World 5 level '%s' must pass validation with 0 errors. Report:\n%s" % [lid, report.format_report()])
		assert(report.error_count == 0, "Level '%s' must have 0 errors" % lid)
		print("  ✓ %s (%s) passed with 0 errors" % [lid, path])

	print("✓ Test 1E: All 6 World 5 levels validated cleanly")


## Test 2: Missing file handling.
func _test_missing_file_handling() -> void:
	print("Running Test 2: Missing file handling...")

	var report = LevelValidatorScript.validate_level_file("res://resources/levels/nonexistent_level.tres")
	assert(report.is_valid == false, "Missing file must fail validation")
	assert(report.error_count == 1, "Must report 1 error for missing file")
	assert(report.findings[0].code == "ERR_FILE_NOT_FOUND", "Error code must be ERR_FILE_NOT_FOUND")

	print("✓ Test 2: Missing file handling verified")


## Test 3: Chronological ordering detection.
func _test_chronological_ordering_detection() -> void:
	print("Running Test 3: Chronological ordering detection...")

	var level := _create_base_valid_level()
	# Inject out-of-order hazard: 300.0 placed before 200.0
	level.curated_timeline = [
		{ "m": 100.0, "surface": "floor", "phase": 0 },
		{ "m": 300.0, "surface": "ceiling", "phase": 1 },
		{ "m": 200.0, "surface": "floor", "phase": 0 }
	]

	var report = LevelValidatorScript.validate_level_data(level)
	assert(report.is_valid == false, "Out-of-order timeline must fail validation")
	var found_order_err := false
	for f in report.findings:
		if f.code == "ERR_HAZARD_OUT_OF_ORDER":
			found_order_err = true
			assert(f.position == 200.0, "Error position must be 200.0m")
			break
	assert(found_order_err == true, "Must flag ERR_HAZARD_OUT_OF_ORDER")

	# Test collectible out-of-order
	var col_level := _create_base_valid_level()
	col_level.collectibles_timeline = [
		{ "m": 100.0, "y": 610.0, "type": "shard", "phase": 0 },
		{ "m": 50.0, "y": 110.0, "type": "shard", "phase": 1 },
		{ "m": 300.0, "y": 360.0, "type": "core", "id": "core_w1_l01" },
		{ "m": 400.0, "y": 610.0, "type": "shard", "phase": 0 },
		{ "m": 500.0, "y": 610.0, "type": "shard", "phase": 0 }
	]
	var col_report = LevelValidatorScript.validate_level_data(col_level)
	assert(col_report.is_valid == false, "Out-of-order collectibles must fail validation")
	var found_col_order := false
	for f in col_report.findings:
		if f.code == "ERR_COL_OUT_OF_ORDER":
			found_col_order = true
			break
	assert(found_col_order == true, "Must flag ERR_COL_OUT_OF_ORDER")

	print("✓ Test 3: Chronological ordering detection verified")


## Test 4: Gravity-flip safety checks (0.58s physical min, 0.70s reaction safe).
func _test_gravity_flip_safety_checks() -> void:
	print("Running Test 4: Gravity-flip safety calculations...")

	var level := _create_base_valid_level()
	level.base_speed = 340.0 # 340 * 0.05 = 17.0 m/s. Min flight dist = 17 * 0.5833 = 9.91m
	level.max_speed = 420.0

	# Unsafe gap: floor at 100m, ceiling at 104m (delta = 4m < 9.91m flight minimum)
	level.curated_timeline = [
		{ "m": 100.0, "surface": "floor", "phase": 0 },
		{ "m": 104.0, "surface": "ceiling", "phase": 1 }
	]

	var report = LevelValidatorScript.validate_level_data(level)
	assert(report.is_valid == false, "Physically impossible flip gap must fail validation")
	var found_flip_err := false
	for f in report.findings:
		if f.code == "ERR_UNSAFE_FLIP_IMPOSSIBLE":
			found_flip_err = true
			break
	assert(found_flip_err == true, "Must report ERR_UNSAFE_FLIP_IMPOSSIBLE")

	# Safe gap: floor at 100m, ceiling at 130m (delta = 30m > 14.7m safe flip)
	level.curated_timeline = [
		{ "m": 100.0, "surface": "floor", "phase": 0 },
		{ "m": 130.0, "surface": "ceiling", "phase": 1 }
	]
	var safe_report = LevelValidatorScript.validate_level_data(level)
	for f in safe_report.findings:
		assert(f.code != "ERR_UNSAFE_FLIP_IMPOSSIBLE", "Safe gap must not report flip error")

	print("✓ Test 4: Gravity-flip safety calculations verified")


## Test 5: Duplicate hazard detection and Phase Filter classification.
func _test_impassable_wall_detection() -> void:
	print("Running Test 5: Duplicate hazard and Phase Filter detection...")

	var level := _create_base_valid_level()
	# Duplicate identical hazard: floor, phase 0, twice at m=200.0
	level.curated_timeline = [
		{ "m": 100.0, "surface": "floor", "phase": 0 },
		{ "m": 200.0, "surface": "floor", "phase": 0 },
		{ "m": 200.0, "surface": "floor", "phase": 0 }
	]

	var report = LevelValidatorScript.validate_level_data(level)
	assert(report.is_valid == false, "Duplicate identical hazard must fail validation")
	var found_dup_err := false
	for f in report.findings:
		if f.code == "ERR_HAZARD_DUPLICATE":
			found_dup_err = true
			break
	assert(found_dup_err == true, "Must report ERR_HAZARD_DUPLICATE")

	# Phase Filter: floor and ceiling at m=200.0 in phase 0 (valid phase gate, reported as INFO)
	var filter_level := _create_base_valid_level()
	filter_level.curated_timeline = [
		{ "m": 100.0, "surface": "floor", "phase": 0 },
		{ "m": 200.0, "surface": "floor", "phase": 0 },
		{ "m": 200.0, "surface": "ceiling", "phase": 0 },
		{ "m": 350.0, "surface": "floor", "phase": 1 }
	]
	var filter_report = LevelValidatorScript.validate_level_data(filter_level)
	assert(filter_report.is_valid == true, "Phase filter is traversable in opposite phase and must be valid")
	var found_filter_info := false
	for f in filter_report.findings:
		if f.code == "INFO_PHASE_FILTER":
			found_filter_info = true
			break
	assert(found_filter_info == true, "Must report INFO_PHASE_FILTER")

	print("✓ Test 5: Duplicate hazard and Phase Filter detection verified")


## Test 6: Collectible bounds and core rules.
func _test_collectible_bounds_and_core_rules() -> void:
	print("Running Test 6: Collectible bounds & Phase Core rules...")

	# Out of bounds Y
	var level := _create_base_valid_level()
	level.collectibles_timeline = [
		{ "m": 100.0, "y": 750.0, "type": "shard", "phase": 0 }, # y > 680
		{ "m": 200.0, "y": 360.0, "type": "core", "id": "core_w1_l01" },
		{ "m": 300.0, "y": 610.0, "type": "shard", "phase": 0 },
		{ "m": 400.0, "y": 610.0, "type": "shard", "phase": 0 },
		{ "m": 500.0, "y": 610.0, "type": "shard", "phase": 0 }
	]

	var report = LevelValidatorScript.validate_level_data(level)
	assert(report.is_valid == false, "Out of bounds collectible must fail")
	var found_bound_err := false
	for f in report.findings:
		if f.code == "ERR_COL_OUT_OF_BOUNDS_Y":
			found_bound_err = true
			break
	assert(found_bound_err == true, "Must report ERR_COL_OUT_OF_BOUNDS_Y")

	# Missing Phase Core
	var no_core_level := _create_base_valid_level()
	no_core_level.collectibles_timeline = [
		{ "m": 100.0, "y": 610.0, "type": "shard", "phase": 0 },
		{ "m": 200.0, "y": 610.0, "type": "shard", "phase": 0 },
		{ "m": 300.0, "y": 610.0, "type": "shard", "phase": 0 },
		{ "m": 400.0, "y": 610.0, "type": "shard", "phase": 0 },
		{ "m": 500.0, "y": 610.0, "type": "shard", "phase": 0 }
	]
	var no_core_report = LevelValidatorScript.validate_level_data(no_core_level)
	assert(no_core_report.is_valid == false, "Zero phase cores must fail")
	var found_core_err := false
	for f in no_core_report.findings:
		if f.code == "ERR_CORE_COUNT":
			found_core_err = true
			break
	assert(found_core_err == true, "Must report ERR_CORE_COUNT")

	print("✓ Test 6: Collectible bounds and Phase Core rules verified")


## Test 7: Par time feasibility check.
func _test_par_time_feasibility_check() -> void:
	print("Running Test 7: Par time physical feasibility...")

	var level := _create_base_valid_level()
	level.target_distance = 1000.0
	level.max_speed = 400.0 # 400 * 0.05 = 20 m/s. Min time = 1000 / 20 = 50.0s
	level.par_time = 35.0 # Impossible: faster than speed of light in level!

	var report = LevelValidatorScript.validate_level_data(level)
	assert(report.is_valid == false, "Impossible par time must fail validation")
	var found_time_err := false
	for f in report.findings:
		if f.code == "ERR_IMPOSSIBLE_PAR_TIME":
			found_time_err = true
			break
	assert(found_time_err == true, "Must report ERR_IMPOSSIBLE_PAR_TIME")

	print("✓ Test 7: Par time physical feasibility verified")
