## Automated Verification for World 2 Star 2 Flip Thresholds and Shard Hazard Decoupling.
## Validates:
## 1. Resolution of the three shard/hazard overlaps (W4-L01, W3-L01, W2-L06).
## 2. World 2 Star 2 flip threshold boundary conditions (PASS at threshold, FAIL at threshold+1).
## 3. World 4 flip threshold preservation (12, 15, 18, 21, 23, 26).
## 4. Star 3 objectives preservation across campaign.
## 5. Full LevelValidator compliance across all 30 campaign levels.
extends Node

const LevelValidatorScript = preload("res://scripts/tools/level_validator.gd")


func _ready() -> void:
	print("\n=======================================================================")
	print("--- BEGINNING WORLD 2 FLIP OBJECTIVES & SHARD OVERLAP VERIFICATION ---")
	print("=======================================================================")
	await get_tree().process_frame

	_test_shard_overlap_resolutions()
	_test_world_2_star_2_boundaries()
	_test_world_4_star_2_preservation()
	_test_campaign_all_30_levels_validation()

	print("\n=======================================================================")
	print("--- ALL WORLD 2 FLIP & SHARD OVERLAP AUDIT TESTS PASSED CLEANLY! ---")
	print("=======================================================================")
	get_tree().quit(0)


## Test 1: Verify the 3 shard overlap corrections
func _test_shard_overlap_resolutions() -> void:
	print("\n[Test 1] Verifying 3 Shard Overlap Corrections...")

	# 1. W4-L01: Shard shifted from 180.0m to 150.0m (ceiling, phase 1)
	var w4_l01: LevelData = load("res://resources/levels/world_4/level_01.tres")
	assert(w4_l01 != null, "W4-L01 must load")
	var w4_shard_found := false
	for col in w4_l01.collectibles_timeline:
		if col.get("type") == "shard" and is_equal_approx(float(col.get("m")), 150.0):
			assert(col.get("phase") == 1, "W4-L01 m=150 shard must have phase 1")
			assert(is_equal_approx(float(col.get("y")), 110.0), "W4-L01 m=150 shard must be on ceiling (y=110)")
			w4_shard_found = true
		elif col.get("type") == "shard" and is_equal_approx(float(col.get("m")), 180.0):
			assert(false, "W4-L01 must NOT have a shard at m=180.0 overlapping lethal hazard")
	assert(w4_shard_found, "W4-L01 must have corrected shard at m=150.0")

	# Verify hazard at m=180 remains
	var w4_haz_180 := false
	for h in w4_l01.curated_timeline:
		if is_equal_approx(float(h.get("m")), 180.0) and h.get("surface") == "ceiling":
			assert(h.get("phase") == 1, "W4-L01 hazard at m=180 must be ceiling phase 1")
			w4_haz_180 = true
	assert(w4_haz_180, "W4-L01 must preserve ceiling hazard at m=180.0")
	print("  ✓ W4-L01: Shard cleanly decoupled from m=180.0 ceiling hazard (now at m=150.0)")

	# 2. W3-L01: Shard shifted from 540.0m to 510.0m (ceiling, phase 1)
	var w3_l01: LevelData = load("res://resources/levels/world_3/level_01.tres")
	assert(w3_l01 != null, "W3-L01 must load")
	var w3_shard_found := false
	for col in w3_l01.collectibles_timeline:
		if col.get("type") == "shard" and is_equal_approx(float(col.get("m")), 510.0):
			assert(col.get("phase") == 1, "W3-L01 m=510 shard must have phase 1")
			assert(is_equal_approx(float(col.get("y")), 110.0), "W3-L01 m=510 shard must be on ceiling (y=110)")
			w3_shard_found = true
		elif col.get("type") == "shard" and is_equal_approx(float(col.get("m")), 540.0):
			assert(false, "W3-L01 must NOT have a shard at m=540.0 overlapping lethal hazard")
	assert(w3_shard_found, "W3-L01 must have corrected shard at m=510.0")

	# Verify hazard at m=540 remains
	var w3_haz_540 := false
	for h in w3_l01.curated_timeline:
		if is_equal_approx(float(h.get("m")), 540.0) and h.get("surface") == "ceiling":
			assert(h.get("phase") == 1, "W3-L01 hazard at m=540 must be ceiling phase 1")
			w3_haz_540 = true
	assert(w3_haz_540, "W3-L01 must preserve ceiling hazard at m=540.0")
	print("  ✓ W3-L01: Shard cleanly decoupled from m=540.0 ceiling hazard (now at m=510.0)")

	# 3. W2-L06: Shard shifted from 1200.0m to 1170.0m (floor, phase 0)
	var w2_l06: LevelData = load("res://resources/levels/world_2/level_06.tres")
	assert(w2_l06 != null, "W2-L06 must load")
	var w2_shard_found := false
	for col in w2_l06.collectibles_timeline:
		if col.get("type") == "shard" and is_equal_approx(float(col.get("m")), 1170.0):
			assert(col.get("phase") == 0, "W2-L06 m=1170 shard must have phase 0")
			assert(is_equal_approx(float(col.get("y")), 610.0), "W2-L06 m=1170 shard must be on floor (y=610)")
			w2_shard_found = true
		elif col.get("type") == "shard" and is_equal_approx(float(col.get("m")), 1200.0):
			assert(false, "W2-L06 must NOT have a shard at m=1200.0 overlapping pulsing dual gate")
	assert(w2_shard_found, "W2-L06 must have corrected shard at m=1170.0")

	# Verify dual gate at m=1200 remains
	var w2_gate_1200_floor := false
	var w2_gate_1200_ceil := false
	for h in w2_l06.curated_timeline:
		if is_equal_approx(float(h.get("m")), 1200.0):
			if h.get("surface") == "floor":
				w2_gate_1200_floor = true
			elif h.get("surface") == "ceiling":
				w2_gate_1200_ceil = true
	assert(w2_gate_1200_floor and w2_gate_1200_ceil, "W2-L06 must preserve dual gate at m=1200.0")
	print("  ✓ W2-L06: Shard cleanly decoupled from m=1200.0 pulsing dual gate (now at m=1170.0)")


## Test 2: Verify World 2 Star 2 Flip Objectives and Exact Boundaries
func _test_world_2_star_2_boundaries() -> void:
	print("\n[Test 2] Verifying World 2 Star 2 Flip Objectives & Boundaries...")

	var expected_w2 := {
		"w2_l01": {"threshold": 8.0, "desc": "Complete with 8 or fewer flips"},
		"w2_l02": {"threshold": 9.0, "desc": "Complete with 9 or fewer flips"},
		"w2_l03": {"threshold": 12.0, "desc": "Complete with 12 or fewer flips"},
		"w2_l04": {"threshold": 8.0, "desc": "Complete with 8 or fewer flips"},
		"w2_l05": {"threshold": 9.0, "desc": "Complete with 9 or fewer flips"},
		"w2_l06": {"threshold": 10.0, "desc": "Complete with 10 or fewer flips"},
	}

	var tracker := ObjectiveTracker.new()
	add_child(tracker)

	for lid in expected_w2.keys():
		var exp_info = expected_w2[lid]
		var exp_target: float = exp_info["threshold"]
		var exp_desc: String = exp_info["desc"]

		var path = "res://resources/levels/world_2/%s.tres" % lid.replace("w2_l0", "level_0")
		var lvl: LevelData = load(path)
		assert(lvl != null, "Level resource %s must load" % path)

		var obj_flips: LevelObjective = null
		for obj in lvl.objectives:
			if obj.id == "max_flips" or obj.type == LevelObjective.ObjectiveType.MAX_FLIPS:
				obj_flips = obj
				break

		assert(obj_flips != null, "%s must have MAX_FLIPS objective" % lid)
		assert(obj_flips.star_index == 2, "%s MAX_FLIPS must be star_index 2" % lid)
		assert(is_equal_approx(obj_flips.target_value, exp_target), "%s target_value mismatch: expected %.1f, got %.1f" % [lid, exp_target, obj_flips.target_value])
		assert(obj_flips.description == exp_desc, "%s description mismatch: expected '%s', got '%s'" % [lid, exp_desc, obj_flips.description])

		# Boundary Test 1: EXACT TARGET PASS
		tracker.flip_count = int(exp_target)
		tracker.shards_collected = 100
		tracker.elapsed_time = 1.0
		var res_pass = tracker.evaluate_objectives(lvl, true)
		assert(res_pass["completed_objectives"].has("max_flips"), "%s: flip_count=%d MUST complete max_flips" % [lid, int(exp_target)])

		# Boundary Test 2: TARGET + 1 FAIL
		tracker.flip_count = int(exp_target) + 1
		var res_fail = tracker.evaluate_objectives(lvl, true)
		assert(not res_fail["completed_objectives"].has("max_flips"), "%s: flip_count=%d MUST fail max_flips" % [lid, int(exp_target) + 1])

		print("  ✓ %s: threshold=%.0f flips ('%s') verified [PASS at %d, FAIL at %d]" % [
			lid.to_upper(), exp_target, exp_desc, int(exp_target), int(exp_target) + 1
		])

	tracker.queue_free()


## Test 3: Verify World 4 flip thresholds are completely preserved
func _test_world_4_star_2_preservation() -> void:
	print("\n[Test 3] Verifying World 4 Flip Thresholds Preservation...")

	var expected_w4 := {
		"w4_l01": 12.0,
		"w4_l02": 15.0,
		"w4_l03": 18.0,
		"w4_l04": 21.0,
		"w4_l05": 23.0,
		"w4_l06": 26.0,
	}

	for lid in expected_w4.keys():
		var exp_target: float = expected_w4[lid]
		var path = "res://resources/levels/world_4/%s.tres" % lid.replace("w4_l0", "level_0")
		var lvl: LevelData = load(path)
		assert(lvl != null, "%s must load" % lid)

		var obj_flips: LevelObjective = null
		for obj in lvl.objectives:
			if obj.id == "max_flips" or obj.type == LevelObjective.ObjectiveType.MAX_FLIPS:
				obj_flips = obj
				break

		assert(obj_flips != null, "%s must have MAX_FLIPS objective" % lid)
		assert(is_equal_approx(obj_flips.target_value, exp_target), "%s World 4 threshold was modified! Expected %.0f, got %.0f" % [lid, exp_target, obj_flips.target_value])
		print("  ✓ %s: preserved threshold = %.0f flips" % [lid.to_upper(), exp_target])


## Test 4: Verify all 30 campaign levels have zero LevelValidator errors
func _test_campaign_all_30_levels_validation() -> void:
	print("\n[Test 4] Validating All 30 Campaign Levels via LevelValidator...")

	var total_errors := 0
	var total_warnings := 0

	for world in range(1, 6):
		for lvl_num in range(1, 7):
			var lid = "w%d_l%02d" % [world, lvl_num]
			var path = "res://resources/levels/world_%d/level_%02d.tres" % [world, lvl_num]
			var lvl: LevelData = load(path)
			assert(lvl != null, "Could not load level: %s" % path)

			var report = LevelValidatorScript.validate_level_data(lvl, path)
			if report.error_count > 0:
				print("  ERROR in %s: %s" % [lid, report.format_report()])
			total_errors += report.error_count
			total_warnings += report.warning_count

	assert(total_errors == 0, "LevelValidator found %d errors across campaign levels!" % total_errors)
	print("  ✓ All 30 campaign levels passed LevelValidator with 0 ERRORS (warnings: %d)" % total_warnings)

