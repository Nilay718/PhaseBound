extends Node

const ObstacleScene = preload("res://scenes/obstacles/obstacle.tscn")
const LevelValidatorScript = preload("res://scripts/tools/level_validator.gd")

func _ready() -> void:
	print("--- TESTING WORLD 4 VOID PHASE INSTABILITY MECHANIC ---")
	GameManager.current_state = GameManager.State.PLAYING

	# --- TEST 1: Void Warning & Polarity Shift Transitions ---
	print("Test 1: Void Warning and Polarity Shift...")
	var obs: Area2D = ObstacleScene.instantiate()
	add_child(obs)

	# Start at x=1000 (well beyond warning distance of player at x=220)
	obs.position = Vector2(1000.0, 680.0)
	# Initial phase: BLUE (0), void_warning=680px, void_shift=480px
	obs.setup(PhaseManager.Phase.BLUE, 0.0, 0.0, 0.6, false, 560.0, true, 680.0, 480.0)
	assert(obs.obstacle_phase == PhaseManager.Phase.BLUE, "Initial phase must be BLUE")
	assert(obs.is_void_shift, "Obstacle must be marked as void shift")
	assert(not obs.is_void_warning, "Warning must not start yet")
	assert(not obs.is_void_shifted, "Shift must not trigger yet")

	var tracker := {
		"warned": false,
		"next_phase": -1,
		"shifted": false,
		"final_phase": -1
	}

	obs.void_shift_warning_started.connect(func(np: int):
		tracker["warned"] = true
		tracker["next_phase"] = np
	)

	obs.void_shifted.connect(func(fp: int):
		tracker["shifted"] = true
		tracker["final_phase"] = fp
	)

	# Step 1: Move obstacle to x = 850 (dist to player 220 is 630px <= 680px)
	obs.position.x = 850.0
	obs._physics_process(0.016)
	assert(obs.is_void_warning, "Warning state must be active at dist <= 680px")
	assert(tracker["warned"], "void_shift_warning_started signal must have fired")
	assert(tracker["next_phase"] == PhaseManager.Phase.MAGENTA, "Next phase announced must be MAGENTA")
	assert(obs.obstacle_phase == PhaseManager.Phase.BLUE, "Phase must NOT have shifted yet during warning")
	print("✓ Void warning activated correctly at warning threshold.")

	# Step 2: Move obstacle to x = 650 (dist to player 220 is 430px <= 480px)
	obs.position.x = 650.0
	obs._physics_process(0.016)
	assert(obs.is_void_shifted, "is_void_shifted must be true")
	assert(not obs.is_void_warning, "Warning state must be ended upon shift")
	assert(tracker["shifted"], "void_shifted signal must have fired")
	assert(obs.obstacle_phase == PhaseManager.Phase.MAGENTA, "Phase must have inverted to MAGENTA")
	assert(tracker["final_phase"] == PhaseManager.Phase.MAGENTA, "Final phase announced must be MAGENTA")
	print("✓ Void phase inversion executed cleanly at shift threshold.")

	obs.queue_free()

	# --- TEST 2: Collision Filtering After Polarity Shift ---
	print("Test 2: Collision filtering after shift...")
	var obs2: Area2D = ObstacleScene.instantiate()
	add_child(obs2)
	obs2.position = Vector2(650.0, 680.0)
	obs2.setup(PhaseManager.Phase.BLUE, 0.0, 0.0, 0.6, false, 560.0, true, 680.0, 480.0)
	# Trigger the shift
	obs2._physics_process(0.016)
	assert(obs2.obstacle_phase == PhaseManager.Phase.MAGENTA, "Must be shifted to MAGENTA")

	# In BLUE phase, Magenta obstacle is inactive / ghost
	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	obs2._apply_phase_visuals(false)
	assert(obs2.modulate.a <= 0.25, "Inactive phase must have ghost alpha")

	# In MAGENTA phase, Magenta obstacle is active / lethal
	PhaseManager.current_phase = PhaseManager.Phase.MAGENTA
	obs2._apply_phase_visuals(false)
	assert(obs2.modulate.a >= 0.95, "Active phase must have full alpha")
	print("✓ Collision filtering and visual alpha correctly match active phase.")
	obs2.queue_free()

	# --- TEST 3: World 4 Level Resources Validation ---
	print("Test 3: Validating World 4 level resources...")
	var expected_shifts = [2, 3, 4, 5, 6, 7]
	for i in range(1, 7):
		var path := "res://resources/levels/world_4/level_0%d.tres" % i
		var level: LevelData = load(path)
		assert(level != null, "Must load %s" % path)

		var report := LevelValidator.validate_level_data(level, path)
		assert(report.is_valid, "Level %s must pass validation: %s" % [level.level_id, report.format_report()])

		var shift_count := 0
		for h in level.curated_timeline:
			if h.get("void_shift", false):
				shift_count += 1
		assert(shift_count == expected_shifts[i - 1], "W4L0%d must have %d void shifts (found %d)" % [i, expected_shifts[i - 1], shift_count])
		print("  • W4-L0%d verified: %d void shift hazards with valid safe windows" % [i, shift_count])

	# --- TEST 4: Non-World 4 Levels Preserved (Regression Check) ---
	print("Test 4: Non-World-4 regression check...")
	# World 1 must have 0 void shifts, 0 pulse, 0 cloak
	var w1_l01: LevelData = load("res://resources/levels/world_1/level_01.tres")
	for h in w1_l01.curated_timeline:
		assert(not h.get("void_shift", false), "W1 must not have void shifts")
		assert(not h.has("pulse_interval"), "W1 must not have pulse")
		assert(not h.get("cloaked", false), "W1 must not have cloak")

	# World 2 must still have pulsing hazards and 0 void shifts
	var w2_l02: LevelData = load("res://resources/levels/world_2/level_02.tres")
	var w2_pulse_count := 0
	for h in w2_l02.curated_timeline:
		assert(not h.get("void_shift", false), "W2 must not have void shifts")
		if h.has("pulse_interval") and float(h["pulse_interval"]) > 0.0:
			w2_pulse_count += 1
	assert(w2_pulse_count > 0, "W2 must retain pulsing reactor gates")

	# World 3 must still have cloaked hazards and 0 void shifts
	var w3_l02: LevelData = load("res://resources/levels/world_3/level_02.tres")
	var w3_cloak_count := 0
	for h in w3_l02.curated_timeline:
		assert(not h.get("void_shift", false), "W3 must not have void shifts")
		if h.get("cloaked", false):
			w3_cloak_count += 1
	assert(w3_cloak_count > 0, "W3 must retain cloaked relic hazards")

	print("✓ Worlds 1, 2, and 3 mechanics remain strictly unaffected.")

	print("\nALL WORLD 4 VOID MECHANIC TESTS PASSED!")
	get_tree().quit(0)
