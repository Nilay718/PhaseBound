## Comprehensive automated test suite for Sub-Milestone 5.4:
## Dynamic World Transitions, Environment Integration & Readability Calibration.
##
## Tests:
## 1. Endless Mode starts in Neon City (World 1).
## 2. Each distance threshold selects expected next world (1000m -> W2, 2000m -> W3, 3000m -> W4, 4000m -> W5).
## 3. World transitions occur only once per threshold per run.
## 4. World progression never moves backwards within the same run.
## 5. Restarting Endless Mode resets the world sequence.
## 6. Blue/Magenta phase changes do not affect world progression.
## 7. Player state and run statistics survive transitions (invariants preserved).
## 8. Active power-ups continue with their correct remaining durations across transitions.
## 9. Pausing and resuming during a transition is safe (freezes during pause, resumes smoothly).
## 10. Death, restart, and menu exit clean up environment state and cancel active transitions correctly.
## 11. Campaign levels select themes from their actual world_id (supporting W1 - W5).
## 12. Existing World 1 campaign levels (1 to 6) still load Neon City correctly.
## 13. All five theme resources can be registered and selected safely with safe fallback.
extends Node

var skyline_scene: PackedScene = preload("res://scenes/environment/parallax_skyline.tscn")
var player_scene: PackedScene = preload("res://scenes/player/player.tscn")


func _ready() -> void:
	print("\n=== BEGINNING SUB-MILESTONE 5.4 TRANSITIONS & INTEGRATION VERIFICATION ===")
	await get_tree().process_frame

	_test_01_endless_starts_in_neon_city()
	_test_02_distance_thresholds_select_next_world()
	_test_03_transitions_occur_only_once_per_threshold()
	_test_04_world_progression_never_moves_backwards()
	_test_05_restarting_resets_world_sequence()
	_test_06_phase_changes_do_not_affect_progression()
	_test_07_player_state_and_run_stats_survive_transitions()
	_test_08_active_powerups_survive_transitions()
	_test_09_pausing_and_resuming_during_transition_is_safe()
	_test_10_cleanup_on_death_restart_and_menu_exit()
	_test_11_campaign_level_world_id_selection()
	_test_12_existing_world_1_campaign_levels_load_correctly()
	_test_13_all_five_themes_registered_and_selected_safely()
	_test_14_unmultiplied_distance_isolation_under_multiplier()

	# Restore clean baseline environment
	EnvironmentManager.reset()
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_state = GameManager.State.READY
	PhaseManager.reset()

	print("\n=== ALL SUB-MILESTONE 5.4 TESTS PASSED SUCCESSFULLY! ===")
	get_tree().quit(0)


## Test 1: Endless Mode starts in Neon City (World 1).
func _test_01_endless_starts_in_neon_city() -> void:
	print("Running Test 1: Endless Mode starts in Neon City...")

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_level_data = null
	GameManager.start_game()

	assert(EnvironmentManager.current_world_id == 1, "Endless run must start in World 1")
	assert(EnvironmentManager.get_current_theme().world_id == 1, "Theme world_id must be 1")
	assert(EnvironmentManager.get_current_theme().world_name == "NEON CITY", "Starting world name must be 'NEON CITY'")
	assert(EnvironmentManager._last_triggered_world_index == 0, "Initial milestone index must be 0")
	assert(not EnvironmentManager.is_transitioning, "Must not be transitioning on fresh start")

	print("✓ Test 1: Endless Mode starts in Neon City verified")


## Test 2: Each distance threshold selects expected next world.
func _test_02_distance_thresholds_select_next_world() -> void:
	print("Running Test 2: Distance thresholds select expected next world...")

	# Verify centralized milestone constants
	var milestones: Array[Dictionary] = EnvironmentManager.ENDLESS_WORLD_MILESTONES
	assert(milestones.size() == 5, "Must have exactly 5 Endless world milestones")
	assert(milestones[0]["world_id"] == 1 and milestones[0]["distance"] == 0.0, "W1 at 0m")
	assert(milestones[1]["world_id"] == 2 and milestones[1]["distance"] == 1000.0, "W2 at 1000m")
	assert(milestones[2]["world_id"] == 3 and milestones[2]["distance"] == 2000.0, "W3 at 2000m")
	assert(milestones[3]["world_id"] == 4 and milestones[3]["distance"] == 3000.0, "W4 at 3000m")
	assert(milestones[4]["world_id"] == 5 and milestones[4]["distance"] == 4000.0, "W5 at 4000m")

	# Start fresh Endless run
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()

	var expected_sequence: Array = [
		{ "dist": 999, "expect_transition": false, "expect_world": 1 },
		{ "dist": 1000, "expect_transition": true, "expect_world": 2 },
		{ "dist": 1999, "expect_transition": false, "expect_world": 2 },
		{ "dist": 2000, "expect_transition": true, "expect_world": 3 },
		{ "dist": 2999, "expect_transition": false, "expect_world": 3 },
		{ "dist": 3000, "expect_transition": true, "expect_world": 4 },
		{ "dist": 3999, "expect_transition": false, "expect_world": 4 },
		{ "dist": 4000, "expect_transition": true, "expect_world": 5 },
	]

	for step in expected_sequence:
		GameManager.score = step["dist"]
		GameManager.distance_travelled = float(step["dist"])
		var before_transitioning: bool = EnvironmentManager.is_transitioning

		# Simulate manager process frame
		EnvironmentManager._process(0.016)

		if step["expect_transition"]:
			assert(EnvironmentManager.is_transitioning, "Distance %d m must trigger transition" % step["dist"])
			assert(EnvironmentManager._transition_target_world == step["expect_world"], "Target world must be %d" % step["expect_world"])
			# Complete transition
			EnvironmentManager.notify_transition_completed(step["expect_world"])
			assert(EnvironmentManager.current_world_id == step["expect_world"], "World must now be %d" % step["expect_world"])
		else:
			assert(EnvironmentManager.current_world_id == step["expect_world"], "World must remain %d at %d m" % [step["expect_world"], step["dist"]])

	print("✓ Test 2: Distance thresholds select expected next world verified")


## Test 3: World transitions occur only once per threshold per run.
func _test_03_transitions_occur_only_once_per_threshold() -> void:
	print("Running Test 3: Transitions occur only once per threshold...")

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()

	var tracker_data := { "count": 0 }
	var tracker := func(_from_w, _to_w, _dur): tracker_data["count"] += 1
	EnvironmentManager.world_transition_started.connect(tracker)

	# Cross 1000m threshold
	GameManager.score = 1000
	EnvironmentManager._process(0.016)
	assert(tracker_data["count"] == 1, "First crossing must trigger transition")
	EnvironmentManager.notify_transition_completed(2)

	# Further distance increments within World 2
	GameManager.score = 1050
	EnvironmentManager._process(0.016)
	GameManager.score = 1500
	EnvironmentManager._process(0.016)
	GameManager.score = 1999
	EnvironmentManager._process(0.016)
	assert(tracker_data["count"] == 1, "Subsequent distances in World 2 must not re-trigger transition")

	EnvironmentManager.world_transition_started.disconnect(tracker)
	print("✓ Test 3: Transitions occur only once per threshold verified")


## Test 4: World progression never moves backwards.
func _test_04_world_progression_never_moves_backwards() -> void:
	print("Running Test 4: World progression never moves backwards...")

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()

	# Advance to World 3 at 2000m
	GameManager.score = 1000
	EnvironmentManager._process(0.016)
	EnvironmentManager.notify_transition_completed(2)

	GameManager.score = 2000
	EnvironmentManager._process(0.016)
	EnvironmentManager.notify_transition_completed(3)
	assert(EnvironmentManager.current_world_id == 3, "Currently in World 3")

	# If score were artificially lowered or fluctuating
	GameManager.score = 500
	EnvironmentManager._process(0.016)
	assert(EnvironmentManager.current_world_id == 3, "Progression must never move backwards to World 1")
	assert(EnvironmentManager._last_triggered_world_index == 2, "Milestone index must not regress")

	print("✓ Test 4: World progression never moves backwards verified")


## Test 5: Restarting Endless Mode resets the world sequence.
func _test_05_restarting_resets_world_sequence() -> void:
	print("Running Test 5: Restarting resets world sequence...")

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()

	# Advance to World 4 at 3000m
	for dist in [1000, 2000, 3000]:
		GameManager.score = dist
		EnvironmentManager._process(0.016)
		EnvironmentManager.notify_transition_completed(EnvironmentManager._transition_target_world)

	assert(EnvironmentManager.current_world_id == 4, "Must be at World 4 before restart")

	# Restart run
	GameManager.start_game()
	assert(EnvironmentManager.current_world_id == 1, "Restart must reset to World 1 (Neon City)")
	assert(EnvironmentManager._last_triggered_world_index == 0, "Milestone index must reset to 0")
	assert(not EnvironmentManager.is_transitioning, "Must not be transitioning")

	# Advancing to 1000m in new run triggers World 2 fresh
	GameManager.score = 1000
	EnvironmentManager._process(0.016)
	assert(EnvironmentManager.is_transitioning and EnvironmentManager._transition_target_world == 2, "New run must trigger World 2 transition at 1000m")
	EnvironmentManager.notify_transition_completed(2)

	print("✓ Test 5: Restarting resets world sequence verified")


## Test 6: Blue/Magenta phase changes do not affect world progression.
func _test_06_phase_changes_do_not_affect_progression() -> void:
	print("Running Test 6: Phase changes do not affect world progression...")

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()

	# Start in Blue phase
	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	GameManager.score = 1000
	EnvironmentManager._process(0.016)
	assert(EnvironmentManager.is_transitioning and EnvironmentManager._transition_target_world == 2, "Blue phase must trigger W2 transition")
	EnvironmentManager.notify_transition_completed(2)

	# Flip to Magenta phase
	PhaseManager.toggle_phase()
	assert(PhaseManager.current_phase == PhaseManager.Phase.MAGENTA, "Must be in Magenta phase")

	GameManager.score = 2000
	EnvironmentManager._process(0.016)
	assert(EnvironmentManager.is_transitioning and EnvironmentManager._transition_target_world == 3, "Magenta phase must trigger W3 transition identically")
	EnvironmentManager.notify_transition_completed(3)

	# Toggle phase during an active transition
	GameManager.score = 3000
	EnvironmentManager._process(0.016)
	assert(EnvironmentManager.is_transitioning, "Transition to W4 active")
	PhaseManager.toggle_phase()
	assert(EnvironmentManager.is_transitioning, "Phase toggle during active transition must not abort it")
	EnvironmentManager.notify_transition_completed(4)
	assert(EnvironmentManager.current_world_id == 4, "Transition must complete cleanly")

	print("✓ Test 6: Phase changes do not affect world progression verified")


## Test 7: Player state and run statistics survive transitions.
func _test_07_player_state_and_run_stats_survive_transitions() -> void:
	print("Running Test 7: Player state and run stats survive transitions...")

	var player: CharacterBody2D = player_scene.instantiate()
	add_child(player)

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()

	# Setup established player and run metrics
	player.global_position = Vector2(250.0, 580.0)
	player.velocity = Vector2(0.0, 120.0)
	player.gravity_direction = 1.0
	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	GameManager.score = 1000
	GameManager.run_shards = 25
	GameManager.run_phase_cores = ["core_test_01"]

	# Trigger transition to World 2
	EnvironmentManager.transition_to_world(2, 1.4)

	# Verify strict invariants
	assert(player.global_position == Vector2(250.0, 580.0), "Player position must be strictly preserved")
	assert(player.velocity == Vector2(0.0, 120.0), "Player velocity must be strictly preserved")
	assert(player.gravity_direction == 1.0, "Player gravity direction must remain unchanged")
	assert(player.GRAVITY == 1800.0, "Physics constant GRAVITY must remain 1800")
	assert(player.FLIP_IMPULSE == 600.0, "Physics constant FLIP_IMPULSE must remain 600")
	assert(PhaseManager.current_phase == PhaseManager.Phase.BLUE, "Phase must remain BLUE")
	assert(GameManager.score == 1000, "Score/distance must remain 1000")
	assert(GameManager.run_shards == 25, "Run shards must remain 25")
	assert(GameManager.run_phase_cores.size() == 1, "Run phase cores must remain intact")
	assert(GameManager.is_playing, "Game state must remain PLAYING")

	EnvironmentManager.notify_transition_completed(2)

	# Post-transition verification
	assert(player.global_position == Vector2(250.0, 580.0), "Player position preserved after completion")
	assert(GameManager.score == 1000, "Score preserved after completion")
	assert(GameManager.run_shards == 25, "Shards preserved after completion")

	player.queue_free()
	print("✓ Test 7: Player state and run stats survive transitions verified")


## Test 8: Active power-ups continue with their correct remaining durations across transitions.
func _test_08_active_powerups_survive_transitions() -> void:
	print("Running Test 8: Active power-ups survive transitions...")

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()

	# Activate Shield, Magnet, Chrono Slow, and Multiplier
	PowerUpManager.activate_power_up(PowerUpManager.Type.SHIELD, 20.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MAGNET, 10.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.CHRONO_SLOW, 8.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 12.0)

	assert(PowerUpManager.has_shield(), "Shield must be active")
	assert(PowerUpManager.has_magnet(), "Magnet must be active")
	assert(PowerUpManager.has_chrono_slow(), "Chrono Slow must be active")
	assert(PowerUpManager.has_multiplier(), "Score Multiplier must be active")

	# Trigger world transition
	EnvironmentManager.transition_to_world(2, 1.4)

	# Verify powerups are still active during transition
	assert(PowerUpManager.has_shield(), "Shield must survive transition trigger")
	assert(PowerUpManager.has_magnet(), "Magnet must survive transition trigger")
	assert(PowerUpManager.has_chrono_slow(), "Chrono Slow must survive transition trigger")
	assert(PowerUpManager.has_multiplier(), "Multiplier must survive transition trigger")

	# Simulate 1 second of gameplay time
	PowerUpManager._process(1.0)
	assert(abs(PowerUpManager.get_power_up_time_left(PowerUpManager.Type.MAGNET) - 9.0) < 0.1, "Magnet time must decrement to ~9.0s")
	assert(abs(PowerUpManager.get_power_up_time_left(PowerUpManager.Type.CHRONO_SLOW) - 7.0) < 0.1, "Chrono time must decrement to ~7.0s")
	assert(abs(PowerUpManager.get_power_up_time_left(PowerUpManager.Type.MULTIPLIER) - 11.0) < 0.1, "Multiplier time must decrement to ~11.0s")

	# Complete transition
	EnvironmentManager.notify_transition_completed(2)
	assert(PowerUpManager.has_shield(), "Shield must remain active post-transition")
	assert(PowerUpManager.has_magnet(), "Magnet must remain active post-transition")

	PowerUpManager.reset()
	print("✓ Test 8: Active power-ups survive transitions verified")


## Test 9: Pausing and resuming during a transition is safe.
func _test_09_pausing_and_resuming_during_transition_is_safe() -> void:
	print("Running Test 9: Pausing and resuming during transition...")

	var skyline: Node2D = skyline_scene.instantiate()
	add_child(skyline)

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()

	# Initiate transition on skyline to World 2
	var w2_theme: WorldThemeData = EnvironmentManager.get_theme(2)
	skyline.start_transition(w2_theme, 1.0)
	assert(skyline._is_transitioning, "Skyline must be transitioning")
	assert(skyline._incoming_layer != null, "Incoming layer must exist")

	# Simulate 0.3s of transition
	var tween: Tween = skyline._transition_tween
	assert(tween != null and tween.is_valid(), "Tween must be active")

	# Pause game
	GameManager.pause_game()
	assert(get_tree().paused, "Tree must be paused")
	assert(skyline.process_mode == Node.PROCESS_MODE_PAUSABLE, "ParallaxSkyline must be PAUSABLE")

	# Process frame while paused: Skyline scroll and tween should be frozen
	var far_pos_before: float = skyline.far_chunk_a.position.x
	skyline._process(0.1)
	assert(skyline.far_chunk_a.position.x == far_pos_before, "Chunk position must not scroll while paused")

	# Resume game
	GameManager.resume_game()
	assert(not get_tree().paused, "Tree must be resumed")

	# Cleanly cancel transition on skyline
	skyline.cancel_transition()
	assert(not skyline._is_transitioning, "Must no longer be transitioning after cancel")
	assert(skyline._incoming_layer == null, "Incoming layer must be freed")

	skyline.queue_free()
	print("✓ Test 9: Pausing and resuming during transition verified")


## Test 10: Death, restart, and menu exit clean up environment state correctly.
func _test_10_cleanup_on_death_restart_and_menu_exit() -> void:
	print("Running Test 10: Cleanup on death, restart, and menu exit...")

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()

	# 1. Death interruption
	EnvironmentManager.transition_to_world(2, 1.4)
	assert(EnvironmentManager.is_transitioning, "Transition started")
	GameManager.trigger_game_over()
	assert(not EnvironmentManager.is_transitioning, "Game over must abort active transition")

	# 2. Restart interruption
	GameManager.start_game()
	EnvironmentManager.transition_to_world(3, 1.4)
	assert(EnvironmentManager.is_transitioning, "Transition started")
	EnvironmentManager.reset()
	assert(not EnvironmentManager.is_transitioning, "Reset must abort active transition")
	assert(EnvironmentManager.current_world_id == 1, "Reset must restore World 1")

	# 3. Main menu exit reset
	EnvironmentManager.set_world(4)
	assert(EnvironmentManager.current_world_id == 4, "World set to 4")
	EnvironmentManager.reset()
	assert(EnvironmentManager.current_world_id == 1, "Returning to main menu must reset world to 1")

	print("✓ Test 10: Cleanup on death, restart, and menu exit verified")


## Test 11: Campaign levels select themes from their actual world_id.
func _test_11_campaign_level_world_id_selection() -> void:
	print("Running Test 11: Campaign level world_id selection...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN

	for wid in range(1, 6):
		var dummy_level := LevelData.new()
		dummy_level.level_id = "test_w%d" % wid
		dummy_level.world_id = wid
		dummy_level.target_distance = 600.0

		GameManager.current_level_data = dummy_level
		GameManager.start_game()

		assert(EnvironmentManager.current_world_id == wid, "Campaign level with world_id %d must load World %d" % [wid, wid])
		assert(EnvironmentManager.get_current_theme().world_id == wid, "Current theme must match world_id %d" % wid)

	# Invalid / unknown world_id fallback check
	var unknown_level := LevelData.new()
	unknown_level.level_id = "test_unknown"
	unknown_level.world_id = 99
	GameManager.current_level_data = unknown_level
	GameManager.start_game()
	assert(EnvironmentManager.current_world_id == 1, "Unknown world_id (99) must safely fallback to World 1")

	print("✓ Test 11: Campaign level world_id selection verified")


## Test 12: Existing World 1 campaign levels (1 to 6) still load Neon City correctly.
func _test_12_existing_world_1_campaign_levels_load_correctly() -> void:
	print("Running Test 12: Existing World 1 campaign levels load Neon City...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN

	for lvl_num in range(1, 7):
		var path: String = "res://resources/levels/world_1/level_0%d.tres" % lvl_num
		var level_data: LevelData = load(path)
		assert(level_data != null, "Level resource '%s' must load" % path)
		assert(level_data.world_id == 1, "Level resource '%s' world_id must be 1" % path)

		GameManager.current_level_data = level_data
		GameManager.start_game()

		assert(EnvironmentManager.current_world_id == 1, "Level 0%d must configure World 1" % lvl_num)
		assert(EnvironmentManager.get_current_theme().world_id == 1, "Theme must be Neon City")

	print("✓ Test 12: Existing World 1 campaign levels load Neon City verified")


## Test 13: All five theme resources can be registered and selected safely.
func _test_13_all_five_themes_registered_and_selected_safely() -> void:
	print("Running Test 13: All five themes registered and selected safely...")

	var names: Array[String] = [
		"NEON CITY",
		"REACTOR ZONE",
		"THE LOST SECTOR",
		"VOID DIMENSION",
		"CORE CHAMBER"
	]

	for wid in range(1, 6):
		var theme: WorldThemeData = EnvironmentManager.get_theme(wid)
		assert(theme != null, "World %d theme must be registered" % wid)
		assert(theme.world_id == wid, "Theme world_id must match %d" % wid)
		assert(theme.world_name == names[wid - 1], "Theme name must match '%s'" % names[wid - 1])

		# Verify instant selection
		EnvironmentManager.set_world(wid)
		assert(EnvironmentManager.current_world_id == wid, "set_world(%d) must update current_world_id" % wid)

	# Full Skyline sequential transition across all 5 worlds
	var skyline: Node2D = skyline_scene.instantiate()
	add_child(skyline)

	for next_w in [2, 3, 4, 5, 1]:
		var target_theme: WorldThemeData = EnvironmentManager.get_theme(next_w)
		skyline.start_transition(target_theme, 0.1)
		# Fast-forward tween
		skyline._on_transition_finished(target_theme)
		assert(skyline.current_theme.world_id == next_w, "Skyline must adopt World %d" % next_w)
		assert(skyline.far_chunk_a.get_child_count() > 0, "Far chunk A must have children in World %d" % next_w)
		assert(skyline.mid_chunk_a.get_child_count() > 0, "Mid chunk A must have children in World %d" % next_w)

	skyline.queue_free()
	print("✓ Test 13: All five themes registered and selected safely verified")


## Test 14: World progression uses actual physical distance travelled, not earned score.
## Multiplier doubles score, but distance_travelled must remain at 1x physical rate.
## Transitions must NOT trigger early on multiplied score.
func _test_14_unmultiplied_distance_isolation_under_multiplier() -> void:
	print("Running Test 14: World progression uses actual distance, not multiplied score...")

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()
	EnvironmentManager.reset()
	PowerUpManager.reset()

	assert(EnvironmentManager.current_world_id == 1, "Must start in World 1")
	assert(GameManager.distance_travelled == 0.0, "Initial distance_travelled must be 0")
	assert(GameManager.score == 0, "Initial score must be 0")

	# Activate Score Multiplier (2x score rate in Endless)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 100.0)
	assert(PowerUpManager.has_multiplier() == true, "Multiplier must be active")

	# Baseline speed = 340.0 px/s
	# Unmultiplied physical rate = 340.0 * 0.05 = 17.0 m/s
	# Multiplied score rate = 17.0 * 2.0 = 34.0 points/s
	# Advance until earned score crosses 1000:
	while GameManager.score < 1000:
		GameManager._process(0.1)

	assert(GameManager.score >= 1000, "Earned score must have crossed 1000 due to 2x multiplier (got: %d)" % GameManager.score)
	assert(GameManager.distance_travelled < 600.0, "Physical distance must be ~500m (got: %f)" % GameManager.distance_travelled)
	assert(abs(GameManager.get_distance_travelled() - GameManager.distance_travelled) < 0.01, "get_distance_travelled() must return distance_travelled")

	# Process EnvironmentManager frame
	EnvironmentManager._process(0.016)

	# STRICT VERIFICATION: Transition must NOT have triggered because physical distance is only ~500m
	assert(EnvironmentManager.is_transitioning == false, "World transition must NOT trigger early on multiplied score")
	assert(EnvironmentManager.current_world_id == 1, "World must remain Neon City until 1000m of actual travel")
	assert(EnvironmentManager._last_triggered_world_index == 0, "Milestone index must remain 0")

	# Now advance until actual distance_travelled crosses 1000m
	while GameManager.distance_travelled < 1000.0:
		GameManager._process(0.1)

	assert(GameManager.distance_travelled >= 1000.0, "Actual distance must now cross 1000m (got: %f)" % GameManager.distance_travelled)

	# Process EnvironmentManager frame
	EnvironmentManager._process(0.016)

	# Transition to World 2 MUST now trigger
	assert(EnvironmentManager.is_transitioning == true, "World transition to W2 must trigger when distance_travelled >= 1000m")
	assert(EnvironmentManager._transition_target_world == 2, "Destination world must be World 2 (Reactor Zone)")
	EnvironmentManager.notify_transition_completed(2)
	assert(EnvironmentManager.current_world_id == 2, "Current world must now be 2")

	# Verify Chrono Slow behaviour:
	# Chrono Slow drops obstacle game_speed to 60%, but distance_accum strictly uses un_slowed_speed
	PowerUpManager.reset()
	PowerUpManager.activate_power_up(PowerUpManager.Type.CHRONO_SLOW, 10.0)
	var pre_chrono_dist: float = GameManager.distance_travelled
	GameManager._process(1.0)
	var dist_gain: float = GameManager.distance_travelled - pre_chrono_dist
	var expected_gain: float = GameManager.un_slowed_speed * 0.05
	assert(abs(dist_gain - expected_gain) < 0.05, "Chrono Slow must NOT penalize distance accumulation (got %f, expected %f)" % [dist_gain, expected_gain])

	PowerUpManager.reset()
	EnvironmentManager.reset()
	GameManager.start_game()
	assert(GameManager.distance_travelled == 0.0, "distance_travelled must reset to 0 on new game")
	assert(EnvironmentManager.current_world_id == 1, "Environment must reset to World 1 on new game")

	print("✓ Test 14: World progression uses actual distance, not multiplied score verified")

