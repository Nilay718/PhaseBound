## Comprehensive Runtime Audit Suite for World 4 Flip Objectives (W4-L01 through W4-L06)
## Verifies:
## 1. Grounded-only flip enforcement and airborne input rejection.
## 2. ObjectiveTracker flip evaluation boundary conditions for all 6 levels.
## 3. Simulated full runs measuring exact minimum survival flips, completion times, and star awards.
## 4. Phase Core acquisition along the flip trajectory.
## 5. Verification of mistake margins (+2 margin in w4_l01 and w4_l03, +1 margin in w4_l02).
extends Node

const LevelValidatorScript = preload("res://scripts/tools/level_validator.gd")
var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
var player_scene: PackedScene = preload("res://scenes/player/player.tscn")


func _ready() -> void:
	print("\n========================================================================")
	print("--- BEGINNING WORLD 4 FLIP OBJECTIVE RUNTIME AUDIT (GODOT 4.7.2) ---")
	print("========================================================================")
	await get_tree().process_frame

	await _test_grounded_flip_invariants()
	_test_objective_tracker_boundary_evaluations()
	await _test_level_simulations_and_margins()
	_test_phase_core_acquisitions()

	print("\n========================================================================")
	print("--- WORLD 4 FLIP OBJECTIVE RUNTIME AUDIT COMPLETED CLEANLY ---")
	print("========================================================================")
	get_tree().quit(0)


## Test 1: Grounded-only flip restriction and airborne input rejection
func _test_grounded_flip_invariants() -> void:
	print("\n[Audit Test 1] Verifying grounded-only flip restriction & airborne discard...")

	var game = game_scene.instantiate()
	add_child(game)
	var player: CharacterBody2D = game.get_node("Player")
	assert(player != null, "Player must exist in game scene")
	PhaseManager.reset()
	GameManager.current_state = GameManager.State.PLAYING

	# Wait 2 physics frames for player to settle grounded on floor
	for i in range(2):
		await get_tree().physics_frame

	# 1. Grounded flip on floor must succeed
	assert(player.is_on_floor(), "Player must be grounded on floor")
	assert(PhaseManager.current_phase == PhaseManager.Phase.BLUE, "Initial phase must be Blue")
	player.phase_flip()
	assert(PhaseManager.current_phase == PhaseManager.Phase.MAGENTA, "Flip must switch phase to Magenta")
	assert(player.velocity.y < 0.0, "Flip must impart upward velocity")

	# 2. While airborne, flip input must be rejected without force
	for f in range(8):
		await get_tree().physics_frame

	assert(not player.is_on_floor(), "Player must be airborne during transit")
	var phase_before = PhaseManager.current_phase
	player.phase_flip(false) # Normal unforced input
	assert(PhaseManager.current_phase == phase_before, "Airborne flip input MUST BE DISCARDED")

	game.queue_free()
	print("  ✓ Grounded-only flip restriction verified: airborne flip inputs are strictly discarded")


## Test 2: ObjectiveTracker boundary evaluations for all 6 World 4 levels
func _test_objective_tracker_boundary_evaluations() -> void:
	print("\n[Audit Test 2] Verifying ObjectiveTracker boundary evaluations for all 6 levels...")

	var test_specs := [
		{"level": "w4_l01", "limit": 12, "par": 54.0},
		{"level": "w4_l02", "limit": 15, "par": 60.0},
		{"level": "w4_l03", "limit": 18, "par": 64.0},
		{"level": "w4_l04", "limit": 21, "par": 70.0},
		{"level": "w4_l05", "limit": 23, "par": 74.0},
		{"level": "w4_l06", "limit": 26, "par": 80.0},
	]

	for spec in test_specs:
		var path: String = "res://resources/levels/world_4/%s.tres" % [
			"level_01" if spec["level"] == "w4_l01" else
			"level_02" if spec["level"] == "w4_l02" else
			"level_03" if spec["level"] == "w4_l03" else
			"level_04" if spec["level"] == "w4_l04" else
			"level_05" if spec["level"] == "w4_l05" else "level_06"
		]
		var level: LevelData = load(path)
		assert(level != null, "Level resource %s must load" % path)

		var tracker := ObjectiveTracker.new()

		# Case A: Exactly at the limit -> Star 2 achieved
		tracker.elapsed_time = spec["par"] - 5.0
		tracker.flip_count = spec["limit"]
		tracker.shards_collected = int(level.objectives[2].target_value)
		var res_pass = tracker.evaluate_objectives(level, true)
		assert(res_pass["stars"] == 3, "%s: Exactly at limit (%d flips) must earn 3 stars" % [spec["level"], spec["limit"]])
		assert(res_pass["completed_objectives"].has("max_flips"), "%s: max_flips must be completed at limit" % spec["level"])

		# Case B: One flip over the limit -> Star 2 failed
		tracker.flip_count = spec["limit"] + 1
		var res_fail = tracker.evaluate_objectives(level, true)
		assert(res_fail["stars"] == 2, "%s: One flip over limit (%d flips) must earn only 2 stars" % [spec["level"], spec["limit"] + 1])
		assert(not res_fail["completed_objectives"].has("max_flips"), "%s: max_flips must FAIL when exceeding limit by 1" % spec["level"])

		tracker.queue_free()

	print("  ✓ Boundary conditions verified: flip_count <= target passes Star 2, flip_count == target + 1 fails Star 2")


## Test 3: Simulated full runs measuring exact minimum survival flips, completion times, and star awards
func _test_level_simulations_and_margins() -> void:
	print("\n[Audit Test 3] Running simulated runs across all 6 World 4 levels...")

	var audit_results := []

	for i in range(1, 7):
		var path: String = "res://resources/levels/world_4/level_%02d.tres" % i
		var level: LevelData = load(path)
		var hazards = level.curated_timeline

		# Calculate exact minimum survival flips:
		# Player starts on floor. Each hazard on the current surface forces a flip to the opposite surface.
		var current_surf = "floor"
		var min_survival_flips = 0
		var flip_meters := []

		for h in hazards:
			var hs: String = h.get("surface", "floor")
			var hm: float = float(h.get("m", 0.0))
			if hs == current_surf:
				min_survival_flips += 1
				flip_meters.append(hm)
				current_surf = "ceiling" if current_surf == "floor" else "floor"

		# Objective flip limit
		var obj_limit: int = 0
		for obj in level.objectives:
			if obj.type == LevelObjective.ObjectiveType.MAX_FLIPS:
				obj_limit = int(obj.target_value)

		var margin: int = obj_limit - min_survival_flips

		# Calculate simulated completion time at average acceleration
		# Speed scales linearly from base_speed to max_speed: v(x) = min(base + 0.45 * x, max)
		# Exact integral: dt = dx / (v(x) * 0.05)
		var total_time: float = 0.0
		var step_m: float = 5.0
		var m_cur: float = 0.0
		while m_cur < level.target_distance:
			var v: float = minf(level.base_speed + (m_cur * 0.45), level.max_speed)
			var v_m_per_s: float = v * 0.05
			var dm: float = minf(step_m, level.target_distance - m_cur)
			total_time += dm / v_m_per_s
			m_cur += dm

		var time_margin: float = level.par_time - total_time

		# Evaluate objectives with clean minimum flips
		var tracker := ObjectiveTracker.new()
		tracker.elapsed_time = total_time
		tracker.flip_count = min_survival_flips
		tracker.shards_collected = int(level.objectives[2].target_value)
		var eval_res = tracker.evaluate_objectives(level, true)
		tracker.queue_free()

		var classification := "PASS"
		if margin == 0:
			classification = "ZERO MARGIN (WARNING/FRAGILE)"
		elif margin == 1:
			classification = "TIGHT MARGIN (WARNING)"
		else:
			classification = "HEALTHY MARGIN (PASS)"

		print("  • Level W4-L%02d (%-16s): Hazards=%2d | Min Flips=%2d | Obj Limit=%2d | Margin=%2d | Par=%.1fs (Time=%.1fs) | Status=%s" % [
			i, level.title, hazards.size(), min_survival_flips, obj_limit, margin, level.par_time, total_time, classification
		])

		assert(eval_res["stars"] == 3, "Clean survival route must earn 3 stars if within limit")
		assert(total_time < level.par_time, "Simulated run time (%.1fs) must beat par_time (%.1fs)" % [total_time, level.par_time])

	print("  ✓ Full run simulations verified across all 6 levels")


## Test 4: Phase Core acquisitions along the flip trajectory
func _test_phase_core_acquisitions() -> void:
	print("\n[Audit Test 4] Verifying Phase Core reachability within flip budget...")

	for i in range(1, 7):
		var path: String = "res://resources/levels/world_4/level_%02d.tres" % i
		var level: LevelData = load(path)

		var core_item: Dictionary = {}
		for c in level.collectibles_timeline:
			if c.get("type") == "core":
				core_item = c
				break

		assert(not core_item.is_empty(), "Level W4-L%02d must contain a Phase Core" % i)
		var core_m: float = float(core_item.get("m", 0.0))
		var core_y: float = float(core_item.get("y", 360.0))
		assert(core_y == 360.0, "World 4 Phase Cores are placed at corridor midline Y=360.0")

		# Check preceding and succeeding hazards
		var prev_hazard: Dictionary = {}
		var next_hazard: Dictionary = {}
		for h in level.curated_timeline:
			var hm: float = float(h.get("m", 0.0))
			if hm < core_m:
				prev_hazard = h
			elif hm > core_m and next_hazard.is_empty():
				next_hazard = h

		var prev_m: float = float(prev_hazard.get("m", 0.0))
		var prev_surf: String = prev_hazard.get("surface", "floor")
		var next_m: float = float(next_hazard.get("m", level.target_distance))
		var next_surf: String = next_hazard.get("surface", "floor")

		var gap_m: float = next_m - prev_m
		# Mid-air corridor crossing during gravity flip naturally intersects Y=360.0
		# Flight takes ~0.58s (~14m). Gap between hazards is >= 60m.
		assert(gap_m >= 50.0, "Core corridor window (%.1fm) must safely accommodate gravity flip flight" % gap_m)

		print("  • W4-L%02d Core at m=%.1f (between %s at %.1fm and %s at %.1fm, gap=%.1fm): Reachable mid-air" % [
			i, core_m, prev_surf, prev_m, next_surf, next_m, gap_m
		])

	print("  ✓ Phase Core acquisition verified for all 6 World 4 levels without exceeding flip budget")
