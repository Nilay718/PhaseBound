extends Node


func _ready() -> void:
	print("--- BEGINNING REACTOR GATE AUTOMATED VERIFICATION (MILESTONE F1) ---")

	var obstacle_scene: PackedScene = load("res://scenes/obstacles/obstacle.tscn")
	assert(obstacle_scene != null, "Obstacle scene must exist")

	# =========================================================================
	# TEST 1: Static Obstacle Invariant (pulse_interval = 0.0)
	# =========================================================================
	print("Running Test 1: Static obstacle invariant...")
	var static_obs: Area2D = obstacle_scene.instantiate()
	static_obs.position = Vector2(1000.0, 650.0)
	add_child(static_obs)
	static_obs.setup(PhaseManager.Phase.BLUE)
	assert(not static_obs.is_pulsing, "Static obstacle must have is_pulsing == false")
	assert(static_obs.pulse_interval == 0.0, "Static obstacle pulse_interval must be 0.0")
	assert(static_obs.obstacle_phase == PhaseManager.Phase.BLUE, "Initial phase must be Blue")

	# Simulate 3.0 seconds of physics
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.game_speed = 100.0
	GameManager.un_slowed_speed = 100.0
	for i in range(180): # 180 ticks @ 60Hz = 3.0s
		static_obs._physics_process(1.0 / 60.0)

	assert(static_obs.obstacle_phase == PhaseManager.Phase.BLUE, "Static obstacle must NEVER change phase autonomously")
	assert(not static_obs.is_warning, "Static obstacle must never enter warning state")
	static_obs.queue_free()
	print("✓ Test 1: Static obstacle invariant verified")

	# =========================================================================
	# TEST 2 & 3: Deterministic Pulsing & Visual-Collision Synchronization
	# =========================================================================
	print("Running Test 2 & 3: Deterministic pulsing & synchronization...")
	var pulsing_obs: Area2D = obstacle_scene.instantiate()
	pulsing_obs.position = Vector2(1000.0, 650.0)
	add_child(pulsing_obs)
	# 1.0s interval, warning 0.4s
	pulsing_obs.setup(PhaseManager.Phase.BLUE, 1.0, 0.0, 0.4)
	assert(pulsing_obs.is_pulsing, "Pulsing obstacle must have is_pulsing == true")
	assert(pulsing_obs.pulse_interval == 1.0, "pulse_interval must be 1.0s")
	assert(pulsing_obs.obstacle_phase == PhaseManager.Phase.BLUE, "Initial phase must be Blue")

	var flip_record = [false]
	pulsing_obs.phase_pulsed.connect(func(_new_p): flip_record[0] = true)

	# Advance 0.5s -> should still be Blue, not warning yet (warning at t >= 0.6s)
	for i in range(30):
		pulsing_obs._physics_process(1.0 / 60.0)
	assert(pulsing_obs.obstacle_phase == PhaseManager.Phase.BLUE, "At 0.5s, phase must still be Blue")
	assert(not pulsing_obs.is_warning, "At 0.5s, warning must not have started")

	# Advance 0.2s (t = 0.7s) -> warning should be active!
	for i in range(12):
		pulsing_obs._physics_process(1.0 / 60.0)
	assert(pulsing_obs.obstacle_phase == PhaseManager.Phase.BLUE, "During warning, phase remains Blue")
	assert(pulsing_obs.is_warning, "At 0.7s, warning must be active (time_until_switch = 0.3s <= 0.4s)")

	# Advance across the 1.0s boundary (20 ticks = 0.333s, total t = 1.033s)
	for i in range(20):
		pulsing_obs._physics_process(1.0 / 60.0)
	assert(flip_record[0], "phase_pulsed signal must emit upon timer completion")
	assert(pulsing_obs.obstacle_phase == PhaseManager.Phase.MAGENTA, "At 1.0s, phase must flip to Magenta")
	assert(not pulsing_obs.is_warning, "Warning must clear after phase flip")

	# Visual synchronization: visual polygon color must strictly match Magenta phase color
	var magenta_color = PhaseManager.phase_colors[PhaseManager.Phase.MAGENTA]
	assert(pulsing_obs.visual.color == magenta_color, "Visual color must strictly synchronize with Magenta collision phase")

	pulsing_obs.queue_free()
	print("✓ Test 2 & 3: Deterministic pulsing and visual synchronization verified")

	# =========================================================================
	# TEST 4: Warning Predicts the Correct Next Phase
	# =========================================================================
	print("Running Test 4: Warning indicator prediction...")
	var warn_obs: Area2D = obstacle_scene.instantiate()
	warn_obs.position = Vector2(1000.0, 650.0)
	add_child(warn_obs)
	warn_obs.setup(PhaseManager.Phase.BLUE, 1.2, 0.0, 0.5)

	var predicted_next_phase = [-1]
	warn_obs.pulse_warning_started.connect(func(next_p): predicted_next_phase[0] = next_p)

	# Advance to warning threshold (t = 0.75s, remaining = 0.45s <= 0.5s)
	for i in range(45):
		warn_obs._physics_process(1.0 / 60.0)

	assert(warn_obs.is_warning, "Warning must be active")
	assert(predicted_next_phase[0] == PhaseManager.Phase.MAGENTA, "Warning must explicitly announce Magenta as the next phase")

	warn_obs.queue_free()
	print("✓ Test 4: Warning prediction verified")

	# =========================================================================
	# TEST 5: Pausing Freezes Pulse Timer (No Phase Jumps)
	# =========================================================================
	print("Running Test 5: Pausing stability...")
	var pause_obs: Area2D = obstacle_scene.instantiate()
	pause_obs.position = Vector2(1000.0, 650.0)
	add_child(pause_obs)
	pause_obs.setup(PhaseManager.Phase.BLUE, 1.0, 0.0, 0.4)

	# Advance to 0.4s
	for i in range(24):
		pause_obs._physics_process(1.0 / 60.0)
	var timer_before = pause_obs.pulse_timer
	assert(is_equal_approx(timer_before, 0.4), "Pulse timer at 0.4s")

	# Simulate Game Pause (GameManager.current_state = PAUSED)
	GameManager.current_state = GameManager.State.PAUSED
	for i in range(60): # 1.0s elapsed while paused
		pause_obs._physics_process(1.0 / 60.0)

	assert(pause_obs.pulse_timer == timer_before, "Pulse timer must NOT advance while game is paused")
	assert(pause_obs.obstacle_phase == PhaseManager.Phase.BLUE, "Phase must NOT change while paused")

	# Resume game
	GameManager.current_state = GameManager.State.PLAYING
	for i in range(38): # reaches 1.0s boundary
		pause_obs._physics_process(1.0 / 60.0)

	assert(pause_obs.obstacle_phase == PhaseManager.Phase.MAGENTA, "Resumed obstacle flips at exact scheduled time")
	pause_obs.queue_free()
	print("✓ Test 5: Pausing stability verified")

	# =========================================================================
	# TEST 6: Chrono Slow Scaling Consistency
	# =========================================================================
	print("Running Test 6: Chrono Slow scaling...")
	var chrono_obs: Area2D = obstacle_scene.instantiate()
	chrono_obs.position = Vector2(1000.0, 650.0)
	add_child(chrono_obs)
	chrono_obs.setup(PhaseManager.Phase.BLUE, 1.0, 0.0, 0.4)

	# Simulate active Chrono Slow: game_speed is 60% of un_slowed_speed
	GameManager.un_slowed_speed = 400.0
	GameManager.game_speed = 240.0 # 0.6 slow factor

	# In 1.0s of wall-clock time, timer should advance by only 0.6s
	for i in range(60):
		chrono_obs._physics_process(1.0 / 60.0)

	assert(is_equal_approx(chrono_obs.pulse_timer, 0.6), "Pulse timer under Chrono Slow advances at 60%% rate (got %.3f)" % chrono_obs.pulse_timer)
	assert(chrono_obs.obstacle_phase == PhaseManager.Phase.BLUE, "Obstacle has not flipped yet due to slow-motion expansion")

	# Advance remaining 40 frames @ 60% speed -> 0.4s progress -> total 1.0s reached
	for i in range(42):
		chrono_obs._physics_process(1.0 / 60.0)

	assert(chrono_obs.obstacle_phase == PhaseManager.Phase.MAGENTA, "Obstacle flips once 1.0s of game time is reached")
	chrono_obs.queue_free()
	GameManager.game_speed = 360.0
	GameManager.un_slowed_speed = 360.0
	print("✓ Test 6: Chrono Slow scaling consistency verified")

	# =========================================================================
	# TEST 7: Overlap Protection (No Unfair Pulse Telefragging)
	# =========================================================================
	print("Running Test 7: Overlap protection...")
	var overlap_obs: Area2D = obstacle_scene.instantiate()
	overlap_obs.position = Vector2(500.0, 500.0)
	add_child(overlap_obs)
	overlap_obs.setup(PhaseManager.Phase.MAGENTA, 1.0, 0.0, 0.4) # Starts Magenta (Ghost for Blue player)
	PhaseManager.reset() # Player is in BLUE phase

	# Create a dummy player body
	var dummy_player := CharacterBody2D.new()
	dummy_player.add_to_group("player")
	var dummy_script := GDScript.new()
	dummy_script.source_code = "extends CharacterBody2D\nvar is_dead := false\nfunc die() -> void:\n\tis_dead = true\n"
	dummy_script.reload()
	dummy_player.set_script(dummy_script)
	add_child(dummy_player)

	# Simulate player overlapping during pulse
	overlap_obs._safe_overlapping_bodies.append(dummy_player)
	overlap_obs.obstacle_phase = PhaseManager.Phase.BLUE # Now matching player phase!

	# Check collision with overlap protection active
	overlap_obs._on_body_entered(dummy_player)
	assert(not dummy_player.is_dead, "Player inside during pulse MUST NOT be killed (overlap protection)")

	# Player exits obstacle
	overlap_obs._on_body_exited(dummy_player)
	assert(not overlap_obs._safe_overlapping_bodies.has(dummy_player), "Safe list cleared on exit")

	# Player entering AFTER pulse while phases match MUST die
	overlap_obs._on_body_entered(dummy_player)
	assert(dummy_player.is_dead, "Player entering after pulse is lethal if phases match")

	dummy_player.queue_free()
	overlap_obs.queue_free()
	print("✓ Test 7: Overlap protection and post-pulse lethality verified")

	# =========================================================================
	# TEST 8: Dual-Gate Floor & Ceiling Synchronization
	# =========================================================================
	print("Running Test 8: Dual-gate synchronization...")
	var floor_obs: Area2D = obstacle_scene.instantiate()
	var ceil_obs: Area2D = obstacle_scene.instantiate()
	floor_obs.position = Vector2(1000.0, 650.0)
	ceil_obs.position = Vector2(1000.0, 70.0)
	add_child(floor_obs)
	add_child(ceil_obs)

	floor_obs.setup(PhaseManager.Phase.BLUE, 1.5, 0.0, 0.5)
	ceil_obs.setup(PhaseManager.Phase.BLUE, 1.5, 0.0, 0.5)

	for i in range(120): # 2.0s
		floor_obs._physics_process(1.0 / 60.0)
		ceil_obs._physics_process(1.0 / 60.0)

	assert(floor_obs.obstacle_phase == ceil_obs.obstacle_phase, "Both gates must stay in 100% lockstep phase")
	assert(floor_obs.is_warning == ceil_obs.is_warning, "Both gates must enter and exit warning together")

	floor_obs.queue_free()
	ceil_obs.queue_free()
	print("✓ Test 8: Dual-gate synchronization verified")

	# =========================================================================
	# TEST 9: World 2 Level Resources Catalog Verification
	# =========================================================================
	print("Running Test 9: World 2 level resources verification...")
	var expected_pulsing := {
		"w2_l01": 0,
		"w2_l02": 8, # Prototype: Warmup pulsing gate, 3 dual-gate slalom resonators (6 gates), and final gate
		"w2_l03": 2,
		"w2_l04": 3,
		"w2_l05": 4,
		"w2_l06": 5
	}

	for lvl_id in expected_pulsing.keys():
		var path = "res://resources/levels/world_2/level_0%s.tres" % lvl_id[-1]
		var res: LevelData = load(path)
		assert(res != null, "Level resource %s must load" % path)

		# Count unique meters with pulse_interval
		var pulse_meters := {}
		for h in res.curated_timeline:
			if h.has("pulse_interval"):
				pulse_meters[h.get("m")] = h.get("pulse_interval")

		var count = pulse_meters.size()
		var expected = expected_pulsing[lvl_id]
		assert(count == expected, "%s must have exactly %d pulsing gates (found %d)" % [lvl_id, expected, count])
		print("  ✓ %s has %d pulsing dual-gates: %s" % [lvl_id, count, str(pulse_meters)])

	print("✓ Test 9: World 2 rollout counts verified")

	# =========================================================================
	# TEST 10: Chrono Slow Spatial Invariance & Mid-Cycle Expiration
	# =========================================================================
	print("Running Test 10: Chrono Slow spatial invariance & expiration...")
	# Case A: Normal speed 400 px/s
	var obs_a: Area2D = obstacle_scene.instantiate()
	obs_a.position = Vector2(1350.0, 650.0)
	add_child(obs_a)
	obs_a.setup(PhaseManager.Phase.BLUE, 1.0, 0.0, 0.4)
	GameManager.un_slowed_speed = 400.0
	GameManager.game_speed = 400.0
	for i in range(60): # 1.0s
		obs_a._physics_process(1.0 / 60.0)
	var x_flip_normal = obs_a.position.x
	assert(obs_a.obstacle_phase == PhaseManager.Phase.MAGENTA, "Obs A must have flipped")

	# Case B: Full Chrono Slow 240 px/s (0.6x)
	var obs_b: Area2D = obstacle_scene.instantiate()
	obs_b.position = Vector2(1350.0, 650.0)
	add_child(obs_b)
	obs_b.setup(PhaseManager.Phase.BLUE, 1.0, 0.0, 0.4)
	GameManager.un_slowed_speed = 400.0
	GameManager.game_speed = 240.0
	for i in range(100): # 1.6667s
		obs_b._physics_process(1.0 / 60.0)
	var x_flip_chrono = obs_b.position.x
	assert(obs_b.obstacle_phase == PhaseManager.Phase.MAGENTA, "Obs B must have flipped")
	assert(is_equal_approx(x_flip_normal, x_flip_chrono), "Spatial flip position must be invariant between normal (%.1f) and Chrono Slow (%.1f)" % [x_flip_normal, x_flip_chrono])

	# Case C: Chrono Slow activating midway and expiring midway
	var obs_c: Area2D = obstacle_scene.instantiate()
	obs_c.position = Vector2(1350.0, 650.0)
	add_child(obs_c)
	obs_c.setup(PhaseManager.Phase.BLUE, 1.0, 0.0, 0.4)
	# First 0.3s normal
	GameManager.game_speed = 400.0
	for i in range(18):
		obs_c._physics_process(1.0 / 60.0)
	# Next 0.4s of timer (takes 0.4 / 0.6 = 0.6667s, 40 ticks) with Chrono Slow active
	GameManager.game_speed = 240.0
	for i in range(40):
		obs_c._physics_process(1.0 / 60.0)
	# Final 0.3s normal (Chrono Slow expires)
	GameManager.game_speed = 400.0
	for i in range(18):
		obs_c._physics_process(1.0 / 60.0)
	var x_flip_dynamic = obs_c.position.x
	assert(obs_c.obstacle_phase == PhaseManager.Phase.MAGENTA, "Obs C must have flipped")
	assert(is_equal_approx(x_flip_normal, x_flip_dynamic), "Spatial flip position with dynamic Chrono activation/expiration must match normal (%.1f vs %.1f)" % [x_flip_dynamic, x_flip_normal])

	obs_a.queue_free()
	obs_b.queue_free()
	obs_c.queue_free()
	GameManager.game_speed = 360.0
	GameManager.un_slowed_speed = 360.0
	print("✓ Test 10: Chrono Slow spatial invariance & expiration verified")

	# =========================================================================
	# TEST 11: Pause / Resume exactly during the Warning Window
	# =========================================================================
	print("Running Test 11: Pause / resume around warning boundary...")
	var warn_pause_obs: Area2D = obstacle_scene.instantiate()
	warn_pause_obs.position = Vector2(1000.0, 650.0)
	add_child(warn_pause_obs)
	warn_pause_obs.setup(PhaseManager.Phase.BLUE, 1.0, 0.0, 0.4) # Warning starts at t=0.6s

	# Advance to t = 0.75s (inside warning window)
	for i in range(45):
		warn_pause_obs._physics_process(1.0 / 60.0)
	assert(warn_pause_obs.is_warning, "Warning must be active at 0.75s")
	assert(warn_pause_obs.obstacle_phase == PhaseManager.Phase.BLUE, "Phase must still be Blue during warning")

	# Pause game during warning
	GameManager.current_state = GameManager.State.PAUSED
	for i in range(60): # 1.0s paused
		warn_pause_obs._physics_process(1.0 / 60.0)
	assert(warn_pause_obs.is_warning, "Warning must stay active and not skip while paused")
	assert(warn_pause_obs.obstacle_phase == PhaseManager.Phase.BLUE, "Phase must NOT flip while paused")

	# Resume game
	GameManager.current_state = GameManager.State.PLAYING
	for i in range(16): # remaining 0.25s to reach 1.0s
		warn_pause_obs._physics_process(1.0 / 60.0)
	assert(warn_pause_obs.obstacle_phase == PhaseManager.Phase.MAGENTA, "Phase must flip at exact remaining time after unpause")
	assert(not warn_pause_obs.is_warning, "Warning must clear after flip")

	warn_pause_obs.queue_free()
	print("✓ Test 11: Pause / resume around warning boundary verified")

	# =========================================================================
	# TEST 12: Player Phase Flip during Warning Window
	# =========================================================================
	print("Running Test 12: Player phase flip during warning window...")
	var player_flip_obs: Area2D = obstacle_scene.instantiate()
	player_flip_obs.position = Vector2(1000.0, 650.0)
	add_child(player_flip_obs)
	player_flip_obs.setup(PhaseManager.Phase.BLUE, 1.0, 0.0, 0.4)
	PhaseManager.reset() # BLUE

	# Advance into warning
	for i in range(45):
		player_flip_obs._physics_process(1.0 / 60.0)
	assert(player_flip_obs.is_warning, "Warning must be active")

	# Player manually toggles dimension while warning is active
	PhaseManager.toggle_phase() # now MAGENTA
	assert(PhaseManager.current_phase == PhaseManager.Phase.MAGENTA, "Player is now Magenta")
	assert(player_flip_obs.is_warning, "Obstacle warning must continue predicting upcoming Magenta phase")

	# Let obstacle complete its pulse into Magenta
	for i in range(16):
		player_flip_obs._physics_process(1.0 / 60.0)
	assert(player_flip_obs.obstacle_phase == PhaseManager.Phase.MAGENTA, "Obstacle flipped to Magenta")
	assert(player_flip_obs.obstacle_phase == PhaseManager.current_phase, "Obstacle and Player phases match")

	player_flip_obs.queue_free()
	print("✓ Test 12: Player phase flip during warning window verified")

	print("\n--- ALL REACTOR GATE TESTS (TESTS 1 THROUGH 12) PASSED CLEANLY! ---")
	get_tree().quit(0)
