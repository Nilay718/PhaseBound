extends Node


func _ready() -> void:
	print("--- BEGINNING CLOAKED RELIC HAZARD AUTOMATED VERIFICATION (MILESTONE F2) ---")

	var obstacle_scene: PackedScene = load("res://scenes/obstacles/obstacle.tscn")
	assert(obstacle_scene != null, "Obstacle scene must exist")

	# =========================================================================
	# TEST 1: Static Obstacle Invariant (Backward Compatibility)
	# =========================================================================
	print("Running Test 1: Static obstacle invariant...")
	var static_obs: Area2D = obstacle_scene.instantiate()
	static_obs.position = Vector2(1000.0, 650.0)
	add_child(static_obs)
	static_obs.setup(PhaseManager.Phase.BLUE)

	assert(not static_obs.is_cloaked, "Static obstacle must have is_cloaked == false")
	assert(static_obs.is_revealed, "Static obstacle must have is_revealed == true")
	assert(static_obs.obstacle_phase == PhaseManager.Phase.BLUE, "Phase must be Blue")
	assert(static_obs.visual.color == PhaseManager.phase_colors[PhaseManager.Phase.BLUE], "Visual must match Blue phase")

	var revealed_signal_fired := [false]
	static_obs.relic_revealed.connect(func(_p): revealed_signal_fired[0] = true)

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.game_speed = 360.0
	for i in range(60):
		static_obs._physics_process(1.0 / 60.0)

	assert(not revealed_signal_fired[0], "Static obstacle must NEVER emit relic_revealed")
	assert(static_obs.obstacle_phase == PhaseManager.Phase.BLUE, "Static obstacle phase must remain invariant")
	static_obs.queue_free()
	print("✓ Test 1: Static obstacle invariant verified")

	# =========================================================================
	# TEST 2: Deterministic Actual Phase Preservation
	# =========================================================================
	print("Running Test 2: Deterministic actual phase preservation...")
	var cloaked_obs: Area2D = obstacle_scene.instantiate()
	cloaked_obs.position = Vector2(1000.0, 650.0)
	add_child(cloaked_obs)
	cloaked_obs.setup(PhaseManager.Phase.MAGENTA, 0.0, 0.0, 0.6, true, 560.0)

	assert(cloaked_obs.is_cloaked, "is_cloaked must be true")
	assert(not cloaked_obs.is_revealed, "is_revealed must initially be false")
	assert(cloaked_obs.obstacle_phase == PhaseManager.Phase.MAGENTA, "Actual phase must be strictly Magenta")

	# Advance physics while distant
	for i in range(30):
		cloaked_obs._physics_process(1.0 / 60.0)

	assert(cloaked_obs.obstacle_phase == PhaseManager.Phase.MAGENTA, "Phase must NEVER change while cloaked")
	cloaked_obs.queue_free()
	print("✓ Test 2: Deterministic actual phase preservation verified")

	# =========================================================================
	# TEST 3: Distant Visual Presentation Conceals Phase
	# =========================================================================
	print("Running Test 3: Distant visual presentation conceals true phase...")
	var blue_relic: Area2D = obstacle_scene.instantiate()
	var mag_relic: Area2D = obstacle_scene.instantiate()
	blue_relic.position = Vector2(1000.0, 650.0)
	mag_relic.position = Vector2(1000.0, 650.0)
	add_child(blue_relic)
	add_child(mag_relic)

	blue_relic.setup(PhaseManager.Phase.BLUE, 0.0, 0.0, 0.6, true, 560.0)
	mag_relic.setup(PhaseManager.Phase.MAGENTA, 0.0, 0.0, 0.6, true, 560.0)

	# In State A (Distant Cloak), visuals must be identical holographic tone
	assert(blue_relic.visual.color == mag_relic.visual.color, "Both Blue and Magenta relics must have identical holographic color in State A")
	assert(blue_relic.visual.color != PhaseManager.phase_colors[PhaseManager.Phase.BLUE], "Distant color must NOT match Blue phase")
	assert(blue_relic.visual.color != PhaseManager.phase_colors[PhaseManager.Phase.MAGENTA], "Distant color must NOT match Magenta phase")

	# Player flips phase: distant relics must not leak or change
	PhaseManager.reset() # BLUE
	PhaseManager.toggle_phase() # MAGENTA
	assert(blue_relic.visual.color == mag_relic.visual.color, "Player dimension change must NOT alter distant holographic colors")
	assert(not blue_relic.is_revealed and not mag_relic.is_revealed, "Distant relics must not reveal on player phase change")

	blue_relic.queue_free()
	mag_relic.queue_free()
	print("✓ Test 3: Distant visual concealment verified")

	# =========================================================================
	# TEST 4: Revealed Visuals Strictly Match True Phase
	# =========================================================================
	print("Running Test 4: Revealed visuals match true phase...")
	var rev_blue: Area2D = obstacle_scene.instantiate()
	var rev_mag: Area2D = obstacle_scene.instantiate()
	rev_blue.position = Vector2(800.0, 650.0)
	rev_mag.position = Vector2(800.0, 650.0)
	add_child(rev_blue)
	add_child(rev_mag)

	rev_blue.setup(PhaseManager.Phase.BLUE, 0.0, 0.0, 0.6, true, 560.0)
	rev_mag.setup(PhaseManager.Phase.MAGENTA, 0.0, 0.0, 0.6, true, 560.0)

	var blue_rev_payload := [-1]
	var mag_rev_payload := [-1]
	rev_blue.relic_revealed.connect(func(p): blue_rev_payload[0] = p)
	rev_mag.relic_revealed.connect(func(p): mag_rev_payload[0] = p)

	# Cross reveal threshold: player is at X=220, so reveal threshold is X <= 780.0
	rev_blue.position.x = 770.0
	rev_mag.position.x = 770.0
	rev_blue._physics_process(1.0 / 60.0)
	rev_mag._physics_process(1.0 / 60.0)

	assert(rev_blue.is_revealed and rev_mag.is_revealed, "Both relics must be revealed")
	assert(blue_rev_payload[0] == PhaseManager.Phase.BLUE, "Blue relic must announce Blue phase payload")
	assert(mag_rev_payload[0] == PhaseManager.Phase.MAGENTA, "Magenta relic must announce Magenta phase payload")

	# Let reveal transition complete (0.2s)
	for i in range(15):
		rev_blue._physics_process(1.0 / 60.0)
		rev_mag._physics_process(1.0 / 60.0)

	assert(rev_blue.visual.color == PhaseManager.phase_colors[PhaseManager.Phase.BLUE], "Revealed Blue relic visual must match Blue phase")
	assert(rev_mag.visual.color == PhaseManager.phase_colors[PhaseManager.Phase.MAGENTA], "Revealed Magenta relic visual must match Magenta phase")

	rev_blue.queue_free()
	rev_mag.queue_free()
	print("✓ Test 4: Revealed visuals match true phase verified")

	# =========================================================================
	# TEST 5: Anti-Flicker & Monotonic Reveal State
	# =========================================================================
	print("Running Test 5: Anti-flicker & monotonic reveal state...")
	var flick_obs: Area2D = obstacle_scene.instantiate()
	flick_obs.position = Vector2(770.0, 650.0) # Within reveal distance (770 - 220 = 550 <= 560)
	add_child(flick_obs)
	flick_obs.setup(PhaseManager.Phase.BLUE, 0.0, 0.0, 0.6, true, 560.0)

	flick_obs._physics_process(1.0 / 60.0)
	assert(flick_obs.is_revealed, "Must be revealed at 550px")

	# Simulate position moving back beyond threshold (e.g. 800px)
	flick_obs.position.x = 800.0
	flick_obs._physics_process(1.0 / 60.0)
	assert(flick_obs.is_revealed, "Must REMAIN revealed even if position shifts back (anti-flicker guarantee)")

	flick_obs.queue_free()
	print("✓ Test 5: Anti-flicker verified")

	# =========================================================================
	# TEST 6: Collision Lethality Unchanged by Cloaking
	# =========================================================================
	print("Running Test 6: Collision lethality unchanged by cloaking...")
	var lethal_obs: Area2D = obstacle_scene.instantiate()
	lethal_obs.position = Vector2(500.0, 500.0)
	add_child(lethal_obs)
	lethal_obs.setup(PhaseManager.Phase.BLUE, 0.0, 0.0, 0.6, true, 560.0) # Cloaked Blue

	PhaseManager.reset() # Player is in BLUE phase

	# Create dummy player positioned at real player coordinates (220, 656)
	var dummy_player := CharacterBody2D.new()
	dummy_player.position = Vector2(220.0, 656.0)
	dummy_player.add_to_group("player")
	var dummy_script := GDScript.new()
	dummy_script.source_code = "extends CharacterBody2D\nvar is_dead := false\nfunc die() -> void:\n\tis_dead = true\n"
	dummy_script.reload()
	dummy_player.set_script(dummy_script)
	add_child(dummy_player)

	# Player enters while cloaked and matching: MUST BE LETHAL
	lethal_obs._on_body_entered(dummy_player)
	assert(dummy_player.is_dead, "Player entering cloaked obstacle matching active phase must die (collision unchanged)")

	# Player in non-matching phase (MAGENTA)
	dummy_player.is_dead = false
	PhaseManager.toggle_phase() # now MAGENTA
	lethal_obs._on_body_entered(dummy_player)
	assert(not dummy_player.is_dead, "Player entering cloaked obstacle in non-matching phase must safely pass through as ghost")

	dummy_player.remove_from_group("player")
	remove_child(dummy_player)
	dummy_player.free()
	lethal_obs.queue_free()
	PhaseManager.reset()
	print("✓ Test 6: Collision lethality verified")

	# =========================================================================
	# TEST 7: Reveal Distance & Reaction Window at Maximum Campaign Speed
	# =========================================================================
	print("Running Test 7: Reveal distance & reaction window at max speed...")
	var speed_obs: Area2D = obstacle_scene.instantiate()
	speed_obs.position = Vector2(1350.0, 650.0)
	add_child(speed_obs)
	speed_obs.setup(PhaseManager.Phase.BLUE, 0.0, 0.0, 0.6, true, 560.0)

	var max_v: float = 660.0 # World 3 max speed
	GameManager.game_speed = max_v
	GameManager.un_slowed_speed = max_v

	var reveal_x := -1.0
	while speed_obs.position.x > 220.0:
		speed_obs._physics_process(1.0 / 60.0)
		if speed_obs.is_revealed and reveal_x < 0.0:
			reveal_x = speed_obs.position.x

	assert(reveal_x > 0.0, "Obstacle must reveal before reaching player")
	var reveal_dist_px = reveal_x - 220.0
	assert(reveal_dist_px <= 560.0 and reveal_dist_px >= 540.0, "Reveal must occur at ~560px (got %.1fpx)" % reveal_dist_px)

	# Available reaction time from reveal to contact (contact at 248px)
	var contact_dist_px = reveal_x - 248.0
	var reaction_time_s = contact_dist_px / max_v
	assert(reaction_time_s >= 0.70, "Reaction time at 660 px/s must be >= 0.70s (got %.3fs)" % reaction_time_s)

	speed_obs.queue_free()
	print("✓ Test 7: Reaction window at max speed verified (%.3fs available, >2.8x choice reaction time)" % reaction_time_s)

	# =========================================================================
	# TEST 8: Endless Mode Spawner Isolation
	# =========================================================================
	print("Running Test 8: Endless Mode isolation...")
	var spawner_script = load("res://scripts/obstacles/obstacle_spawner.gd")
	assert(spawner_script != null, "ObstacleSpawner script must exist")
	var spawner = Node2D.new()
	spawner.set_script(spawner_script)
	add_child(spawner)

	# Check patterns in pattern library
	for pattern in spawner.patterns:
		for obs_def in pattern.get("obstacles", []):
			assert(not obs_def.has("cloaked") or not obs_def["cloaked"], "Endless Mode pattern must NOT specify cloaked hazards")

	spawner.queue_free()
	print("✓ Test 8: Endless Mode isolation verified")

	# =========================================================================
	# TEST 9: World 3 Catalog Level Validation & Progression
	# =========================================================================
	print("Running Test 9: World 3 catalog level validation & progression...")
	var validator = load("res://scripts/tools/level_validator.gd")
	assert(validator != null, "LevelValidator must load")

	var expected_cloaked := {
		"w3_l01": 0,
		"w3_l02": 1,
		"w3_l03": 2,
		"w3_l04": 3,
		"w3_l05": 4,
		"w3_l06": 5
	}

	for lvl_id in expected_cloaked.keys():
		var path = "res://resources/levels/world_3/level_0%s.tres" % lvl_id[-1]
		var res: LevelData = load(path)
		assert(res != null, "Level resource %s must load" % path)

		var cloaked_count: int = 0
		for h in res.curated_timeline:
			if bool(h.get("cloaked", false)):
				cloaked_count += 1

		var expected = expected_cloaked[lvl_id]
		assert(cloaked_count == expected, "%s must have exactly %d cloaked hazards (found %d)" % [lvl_id, expected, cloaked_count])

		# Run full validator
		var report = validator.validate_level_data(res, path)
		assert(report.error_count == 0, "%s failed LevelValidator with %d errors:\n%s" % [lvl_id, report.error_count, report.format_report()])
		print("  ✓ %s has %d cloaked hazards and passed LevelValidator with 0 errors" % [lvl_id, cloaked_count])

	print("✓ Test 9: World 3 progression counts and validator verified")

	# =========================================================================
	# TEST 10: Pause / Resume Stability Across Reveal Threshold
	# =========================================================================
	print("Running Test 10: Pause / resume stability across reveal threshold...")
	var pause_relic: Area2D = obstacle_scene.instantiate()
	pause_relic.position = Vector2(800.0, 650.0) # 800 - 220 = 580px > 560px (unrevealed)
	add_child(pause_relic)
	pause_relic.setup(PhaseManager.Phase.BLUE, 0.0, 0.0, 0.6, true, 560.0)

	assert(not pause_relic.is_revealed, "Must be unrevealed at 580px")

	# Pause game
	GameManager.current_state = GameManager.State.PAUSED
	for i in range(60): # 1.0s of physics ticks while paused
		pause_relic._physics_process(1.0 / 60.0)

	assert(pause_relic.position.x == 800.0, "Position must NOT change while paused")
	assert(not pause_relic.is_revealed, "Obstacle must NOT reveal while paused")

	# Resume game
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.game_speed = 360.0
	# 6 ticks = 36px movement => position.x becomes 764px (dist to 220 = 544px <= 560px)
	for i in range(6):
		pause_relic._physics_process(1.0 / 60.0)

	assert(pause_relic.is_revealed, "Obstacle must reveal at exact scheduled threshold after unpausing")
	pause_relic.queue_free()
	print("✓ Test 10: Pause / resume stability across reveal threshold verified")

	print("\n--- ALL CLOAKED RELIC HAZARD TESTS (TESTS 1 THROUGH 10) PASSED CLEANLY! ---")
	get_tree().quit(0)
