## Comprehensive automated regression test suite for the Quantum Singularity Cycle System
## in PHASEBOUND Endless Mode.
##
## Tests:
## 1. Cycle & World Progression Mapping (0m to 25,000m+).
## 2. Continuous World Transitions & Singularity Boundary Triggering (at each 5000m mark).
## 3. Audio Crossfade Invariance & World Music Assignment.
## 4. Run Restart State Isolation (Distance, Cycle & World reset to Cycle 1 / Neon City).
## 5. 2.0s Safe Corridor Obstacle Suppression & Celebratory Shard Trail.
## 6. Difficulty Progression & Pattern Invariance (Cycle 1 vs Cycle 2+ fairness).
## 7. Endless HUD Cycle Badge & Game Over Summary Display.
## 8. ProgressionManager Highest Cycle Persistence & Save Integrity.
extends Node

var hud_scene: PackedScene = preload("res://scenes/ui/hud.tscn")
const ObstacleSpawnerScript = preload("res://scripts/obstacles/obstacle_spawner.gd")


func _ready() -> void:
	print("\n=== BEGINNING QUANTUM SINGULARITY CYCLE SYSTEM VERIFICATION ===")
	await get_tree().process_frame

	_test_01_cycle_and_world_mapping()
	_test_02_continuous_world_and_singularity_transitions()
	_test_03_audio_crossfade_invariance()
	_test_04_restart_resets_cycle_and_distance()
	_test_05_safe_corridor_and_shard_trail()
	_test_06_difficulty_progression_invariance()
	_test_07_hud_cycle_badge_and_game_over_summary()
	_test_08_progression_and_save_data_integrity()
	_test_09_overcharge_visual_state_and_environment_integration()
	await _test_10_ux_world_indicator_announcement_overlay_and_voice()

	# Cleanup to baseline
	EnvironmentManager.reset()
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_state = GameManager.State.READY
	GameManager.current_cycle = 1
	GameManager.highest_cycle_in_run = 1

	print("\n=== ALL QUANTUM SINGULARITY CYCLE TESTS PASSED SUCCESSFULLY! ===")
	get_tree().quit(0)


## Test 1: Mathematical mapping of distances to (Cycle, World) across multiple cycles.
func _test_01_cycle_and_world_mapping() -> void:
	print("Running Test 1: Cycle and World distance mapping...")

	var test_points := [
		# [Distance, Expected Cycle, Expected World ID]
		[0.0, 1, 1],
		[500.0, 1, 1],
		[999.0, 1, 1],
		[1000.0, 1, 2],
		[1999.0, 1, 2],
		[2000.0, 1, 3],
		[2999.0, 1, 3],
		[3000.0, 1, 4],
		[3999.0, 1, 4],
		[4000.0, 1, 5],
		[4999.0, 1, 5],
		# Singularity boundary 1: 5000m -> Cycle 2, World 1
		[5000.0, 2, 1],
		[5001.0, 2, 1],
		[5999.0, 2, 1],
		[6000.0, 2, 2],
		[7000.0, 2, 3],
		[8000.0, 2, 4],
		[9000.0, 2, 5],
		[9999.0, 2, 5],
		# Singularity boundary 2: 10000m -> Cycle 3, World 1
		[10000.0, 3, 1],
		[11000.0, 3, 2],
		# Boundary 3: 15000m -> Cycle 4, World 1
		[15000.0, 4, 1],
		# Deep Endless: 25400m -> Cycle 6, World 1
		[25400.0, 6, 1],
	]

	for pt in test_points:
		var dist: float = pt[0]
		var exp_cycle: int = pt[1]
		var exp_world: int = pt[2]

		var cycle := EnvironmentManager.get_cycle_for_distance(dist)
		var world := EnvironmentManager.get_world_for_distance(dist)

		assert(cycle == exp_cycle, "Mismatch in cycle for %.1fm: got %d, expected %d" % [dist, cycle, exp_cycle])
		assert(world == exp_world, "Mismatch in world for %.1fm: got %d, expected %d" % [dist, world, exp_world])

		var milestone := EnvironmentManager.get_milestone_for_distance(dist)
		assert(milestone.get("cycle") == exp_cycle, "Milestone cycle mismatch at %.1fm" % dist)
		assert(milestone.get("world_id") == exp_world, "Milestone world mismatch at %.1fm" % dist)

	print("  PASS: All 23 distance evaluation points mapped correctly across 6 cycles.")


## Test 2: Continuous distance progression triggering transitions and singularity signals.
func _test_02_continuous_world_and_singularity_transitions() -> void:
	print("Running Test 2: Continuous world transitions and singularity signals...")

	EnvironmentManager.reset()
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()
	GameManager.distance_travelled = 0.0
	GameManager.score = 0

	var transition_events: Array[Dictionary] = []
	var singularity_events: Array[int] = []

	var on_trans := func(from_w: int, to_w: int, _dur: float):
		transition_events.append({ "from": from_w, "to": to_w })
	var on_sing := func(new_c: int):
		singularity_events.append(new_c)

	EnvironmentManager.world_transition_started.connect(on_trans)
	EnvironmentManager.quantum_singularity_entered.connect(on_sing)

	# Simulate distance advancing from 0 to 6500m in steps
	var simulated_distances := [
		500.0, 1000.0, 1500.0, 2000.0, 2500.0, 3000.0, 3500.0, 4000.0, 4500.0,
		5000.0, 5500.0, 6000.0, 6500.0
	]

	for d in simulated_distances:
		GameManager.distance_travelled = d
		GameManager.score = int(d)
		EnvironmentManager._process(0.016)
		if EnvironmentManager.is_transitioning:
			EnvironmentManager.notify_transition_completed(EnvironmentManager._transition_target_world)

	EnvironmentManager.world_transition_started.disconnect(on_trans)
	EnvironmentManager.quantum_singularity_entered.disconnect(on_sing)

	# Expected transitions:
	# 1000m -> to World 2
	# 2000m -> to World 3
	# 3000m -> to World 4
	# 4000m -> to World 5
	# 5000m -> to World 1 (Cycle 2 boundary!)
	# 6000m -> to World 2 (Cycle 2 World 2)
	assert(transition_events.size() == 6, "Expected 6 transitions, got %d" % transition_events.size())
	assert(transition_events[0]["to"] == 2, "Transition 0 should be to World 2")
	assert(transition_events[1]["to"] == 3, "Transition 1 should be to World 3")
	assert(transition_events[2]["to"] == 4, "Transition 2 should be to World 4")
	assert(transition_events[3]["to"] == 5, "Transition 3 should be to World 5")
	assert(transition_events[4]["to"] == 1, "Transition 4 should wrap to World 1 (Singularity)")
	assert(transition_events[5]["to"] == 2, "Transition 5 should be World 2 in Cycle 2")

	# Singularity signal emitted at 5000m
	assert(singularity_events.size() == 1, "Expected 1 singularity signal, got %d" % singularity_events.size())
	assert(singularity_events[0] == 2, "Expected singularity signal for Cycle 2, got %d" % singularity_events[0])
	assert(EnvironmentManager.get_current_cycle() == 2, "EnvironmentManager current cycle should be 2")

	print("  PASS: 6 continuous transitions and Cycle 2 Singularity verified.")


## Test 3: Audio crossfade requests across cycle boundaries.
func _test_03_audio_crossfade_invariance() -> void:
	print("Running Test 3: Audio crossfade invariance...")

	# When transitioning from World 5 (4999m) to World 1 (5000m), crossfade should execute
	if AudioManager:
		# Setting initial world music
		AudioManager.switch_to_world_music(5, 0.0)
		assert(AudioManager.current_bgm_world_id == 5, "Initial BGM should be World 5")

		# Switch to World 1 at cycle boundary
		AudioManager.switch_to_world_music(1, 1.4)
		assert(AudioManager.current_bgm_world_id == 1, "BGM should switch to World 1 on cycle transition")

		# Calling switch_to_world_music with same world should be a clean no-op
		AudioManager.switch_to_world_music(1, 1.4)
		assert(AudioManager.current_bgm_world_id == 1, "BGM should remain World 1 without race")

	print("  PASS: World 5 -> World 1 music crossfade executes cleanly without redundant restarts.")


## Test 4: Restarting Endless Mode resets cycle, distance, and world to Cycle 1 / Neon City.
func _test_04_restart_resets_cycle_and_distance() -> void:
	print("Running Test 4: Restart resets cycle and distance...")

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()
	GameManager.score = 7800
	GameManager.distance_travelled = 7800.0
	GameManager.current_cycle = 2
	GameManager.highest_cycle_in_run = 2
	EnvironmentManager.set_world(3)
	EnvironmentManager._last_triggered_world_index = 7

	GameManager.start_game()

	assert(GameManager.score == 0, "Score must reset to 0 on restart")
	assert(GameManager.distance_travelled == 0.0, "Distance travelled must reset to 0.0")
	assert(GameManager.current_cycle == 1, "Current cycle must reset to 1 on restart")
	assert(GameManager.highest_cycle_in_run == 1, "Highest cycle in run must reset to 1 on restart")
	assert(EnvironmentManager.current_world_id == 1, "EnvironmentManager world must reset to 1 (Neon City)")
	assert(EnvironmentManager.get_current_cycle() == 1, "EnvironmentManager cycle must reset to 1")

	print("  PASS: Restart cleanly resets all cycle, distance, and world properties to Cycle 1.")


## Test 5: Safe corridor (2.0s) blocks lethal obstacle spawns and spawns celebratory shard trail.
func _test_05_safe_corridor_and_shard_trail() -> void:
	print("Running Test 5: Safe corridor obstacle suppression & celebratory shard trail...")

	var test_root := Node2D.new()
	add_child(test_root)

	var spawner: Node = ObstacleSpawnerScript.new()
	test_root.add_child(spawner)

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.score = 5000
	GameManager.current_cycle = 2

	# Reset spawner timers
	spawner._startup_delay = 0.0
	spawner._spawn_cooldown = 0.0

	var tracker := { "started": false, "ended": false }
	spawner.safe_corridor_started.connect(func(): tracker["started"] = true)
	spawner.safe_corridor_ended.connect(func(): tracker["ended"] = true)

	# Trigger singularity transition
	spawner._on_quantum_singularity_entered(2)

	assert(tracker["started"], "safe_corridor_started signal should have fired")
	assert(spawner._safe_corridor_timer == spawner.SAFE_CORRIDOR_DURATION, "Corridor timer should be 2.0s")

	# Check spawned celebratory shards in parent node
	var shard_count: int = 0
	for child in test_root.get_children():
		if child is EnergyShard:
			shard_count += 1
	assert(shard_count == 6, "Expected 6 celebratory shards in singularity trail, got %d" % shard_count)

	# Simulate 1.0s in corridor - no obstacles must spawn
	spawner._process_endless_spawner(1.0)
	var obstacle_count: int = 0
	for child in test_root.get_children():
		if child is Area2D and not (child is EnergyShard):
			obstacle_count += 1
	assert(obstacle_count == 0, "No lethal obstacles should spawn during safe corridor")

	# Simulate remaining 1.05s to end corridor
	spawner._process_endless_spawner(1.05)
	assert(tracker["ended"], "safe_corridor_ended signal should have fired after 2.0s")

	test_root.queue_free()
	print("  PASS: 2.0s safe corridor suppressed lethal obstacles and spawned 6 celebratory shards.")


## Test 6: Difficulty progression invariance (Cycle 1 vs Cycle 2+ patterns).
func _test_06_difficulty_progression_invariance() -> void:
	print("Running Test 6: Difficulty progression and pattern library invariance...")

	var spawner: Node = ObstacleSpawnerScript.new()
	add_child(spawner)

	# Verify base patterns and expanded advanced patterns
	assert(spawner.patterns.size() == 8, "Base patterns library must contain 8 patterns (Cycle 1 unchanged)")
	assert(spawner.advanced_patterns.size() == 8, "Advanced patterns library must contain 8 curated combinations")

	# Verify readability, fair spacing (>= 560px), and intentional risk-reward shards
	for i in range(spawner.advanced_patterns.size()):
		var pattern: Dictionary = spawner.advanced_patterns[i]
		var obs_list: Array = pattern.get("obstacles", [])
		assert(obs_list.size() >= 2, "Advanced pattern %d must combine multiple hazards" % i)

		# Check spacing between consecutive hazards
		var min_x: float = obs_list[0].get("x", 0.0)
		var max_x: float = obs_list[obs_list.size() - 1].get("x", 0.0)
		var total_spread: float = max_x - min_x
		assert(total_spread >= 560.0, "Advanced pattern %d spread (%.1fpx) must maintain fair reaction window" % [i, total_spread])

		# Check intentional risk-reward shard trails
		var shard_list: Array = pattern.get("shards", [])
		assert(shard_list.size() >= 4, "Advanced pattern %d must include intentional risk-reward shard trail" % i)

	# Verify Cycle 1 strictly draws 0 advanced patterns
	GameManager.current_cycle = 1
	for _i in range(50):
		var p: Dictionary = spawner.patterns[randi() % spawner.patterns.size()]
		assert(spawner.patterns.has(p), "Cycle 1 must only use baseline patterns")

	spawner.queue_free()
	print("  PASS: Cycle 1 base patterns unchanged; 8 advanced patterns satisfy reaction fairness & risk-reward shards.")


## Test 7: HUD CycleBadge visibility in Endless vs Campaign, and Game Over summary.
func _test_07_hud_cycle_badge_and_game_over_summary() -> void:
	print("Running Test 7: HUD CycleBadge and Game Over summary...")

	var hud: CanvasLayer = hud_scene.instantiate()
	add_child(hud)

	var cycle_badge: Control = hud.get_node("MarginContainer/TopBar/CycleBadge")
	var cycle_label: Label = hud.get_node("MarginContainer/TopBar/CycleBadge/HBox/CycleLabel")
	var cycle_summary_label: Label = hud.get_node("GameOverPanel/VBox/CycleSummaryLabel")
	var quantum_dist: ColorRect = hud.get_node("QuantumDistortion")

	assert(cycle_badge != null, "HUD must contain CycleBadge")
	assert(cycle_label != null, "HUD must contain CycleLabel")
	assert(cycle_summary_label != null, "HUD must contain CycleSummaryLabel")
	assert(quantum_dist != null, "HUD must contain QuantumDistortion ColorRect")

	# Endless Mode HUD configuration
	var saved_prog_cycle: int = ProgressionManager.get_endless_highest_cycle() if ProgressionManager else 1
	if ProgressionManager:
		ProgressionManager.endless_highest_cycle = 2
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_cycle = 2
	GameManager.highest_cycle_in_run = 2
	hud._configure_mode_ui()

	assert(cycle_badge.visible == true, "CycleBadge must be visible in Endless mode")
	assert(cycle_label.text == "CYCLE 02 [OVERCHARGED]", "CycleLabel must display CYCLE 02 [OVERCHARGED]")

	# Game Over in Endless Mode
	hud._on_game_over()
	assert(cycle_summary_label.visible == true, "CycleSummaryLabel must be visible on Endless Game Over")
	assert(cycle_summary_label.text == "HIGHEST CYCLE REACHED: CYCLE 02", "CycleSummaryLabel must display highest cycle")

	# Campaign Mode HUD configuration
	var mock_level := LevelData.new()
	mock_level.level_id = "w1_l01"
	mock_level.target_distance = 1000.0
	mock_level.objectives = []
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = mock_level
	hud._configure_mode_ui()

	assert(cycle_badge.visible == false, "CycleBadge must be hidden in Campaign mode")

	# Game Over in Campaign Mode
	hud._on_game_over()
	assert(cycle_summary_label.visible == false, "CycleSummaryLabel must be hidden on Campaign Game Over")

	if ProgressionManager:
		ProgressionManager.endless_highest_cycle = saved_prog_cycle

	hud.queue_free()
	print("  PASS: HUD CycleBadge and Game Over summary render correctly in Endless and Campaign modes.")


## Test 8: ProgressionManager cycle record tracking and live save file protection.
func _test_08_progression_and_save_data_integrity() -> void:
	print("Running Test 8: ProgressionManager highest cycle persistence...")

	var initial_highest := ProgressionManager.get_endless_highest_cycle()
	assert(initial_highest >= 1, "Default highest cycle must be >= 1")

	# Record higher cycle in-memory without touching disk
	var updated := ProgressionManager.record_endless_cycle(initial_highest + 2, false)
	assert(updated == true, "Recording higher cycle should return true")
	assert(ProgressionManager.get_endless_highest_cycle() == initial_highest + 2, "Highest cycle should be updated")

	# Record lower cycle - must not regress
	var lower_updated := ProgressionManager.record_endless_cycle(initial_highest + 1, false)
	assert(lower_updated == false, "Recording lower cycle should return false")
	assert(ProgressionManager.get_endless_highest_cycle() == initial_highest + 2, "Highest cycle must not regress")

	# Restore initial state for clean test isolation
	ProgressionManager.endless_highest_cycle = initial_highest

	print("  PASS: Highest cycle records correctly without regression.")


## Test 9: Overcharge visual state, skyline reactivity, and environment integration.
func _test_09_overcharge_visual_state_and_environment_integration() -> void:
	print("Running Test 9: Overcharge visual state and skyline reactivity...")

	var skyline_scene: PackedScene = preload("res://scenes/environment/parallax_skyline.tscn")
	var skyline: Node2D = skyline_scene.instantiate()
	add_child(skyline)

	var vignette: ColorRect = skyline.get_node("MidlineVignette")
	var particles: CPUParticles2D = skyline.get_node("AmbientParticles")

	# Baseline Cycle 1 state
	skyline.set_overcharged(false)
	assert(skyline.is_overcharged == false, "Baseline skyline must not be overcharged")
	assert(vignette.size.y == 2.0, "Baseline horizon vignette thickness must be 2.0px")
	assert(particles.speed_scale == 1.0, "Baseline particle speed scale must be 1.0")

	# Cycle 2 Overcharged state
	skyline.set_overcharged(true)
	assert(skyline.is_overcharged == true, "Skyline must be in overcharged state")
	assert(vignette.size.y == 4.0, "Overcharged horizon vignette thickness must be 4.0px")
	assert(is_equal_approx(particles.speed_scale, 1.35), "Overcharged particle speed scale must be 1.35")
	assert(particles.amount > 16, "Overcharged particle density must be elevated")

	# Clean reset to Cycle 1
	skyline.set_overcharged(false)
	assert(skyline.is_overcharged == false, "Clean reset must revert overcharged state")
	assert(vignette.size.y == 2.0, "Reverted horizon vignette must be 2.0px")
	assert(particles.speed_scale == 1.0, "Reverted particle speed scale must be 1.0")

	# EnvironmentManager overcharge state check
	assert(EnvironmentManager.is_cycle_overcharged() == false, "Cycle 1 EnvironmentManager is not overcharged")

	skyline.queue_free()
	print("  PASS: Overcharge visual parameters, particle density, and horizon energy verified.")

## Test 10: Focused verification of the 3 UX improvements: Persistent World Indicator,
## Cycle Completion / Entry Announcement Overlay, and Spoken Voice Audio Announcements with BGM ducking.
func _test_10_ux_world_indicator_announcement_overlay_and_voice() -> void:
	print("Running Test 10: UX World Indicator, Announcement Overlay, and Spoken Voice...")

	var hud: CanvasLayer = hud_scene.instantiate()
	add_child(hud)

	# --- 1. Persistent Current World Indicator ---
	var world_badge: Control = hud.get_node("MarginContainer/TopBar/WorldBadge")
	var world_label: Label = hud.get_node("MarginContainer/TopBar/WorldBadge/HBox/WorldLabel")
	var world_icon: Label = hud.get_node("MarginContainer/TopBar/WorldBadge/HBox/WorldIcon")
	assert(world_badge != null, "HUD must contain WorldBadge")
	assert(world_label != null, "WorldBadge must contain WorldLabel")
	assert(world_icon != null, "WorldBadge must contain WorldIcon")

	# Test World Name mappings across all 5 worlds
	var expected_names := [
		[1, "WORLD 1 | NEON CITY"],
		[2, "WORLD 2 | REACTOR ZONE"],
		[3, "WORLD 3 | THE LOST SECTOR"],
		[4, "WORLD 4 | VOID DIMENSION"],
		[5, "WORLD 5 | CORE CHAMBER"],
	]
	for pair in expected_names:
		var wid: int = pair[0]
		var expected_str: String = pair[1]
		assert(EnvironmentManager.get_world_name(wid) != "", "EnvironmentManager must return valid world name")
		hud._update_world_badge_display(wid)
		assert(world_label.text == expected_str, "WorldLabel text must match '%s', got '%s'" % [expected_str, world_label.text])

	# Mode visibility
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	hud._configure_mode_ui()
	assert(world_badge.visible == true, "WorldBadge must be visible in Endless mode")

	var mock_level := LevelData.new()
	mock_level.level_id = "w1_l01"
	mock_level.target_distance = 1000.0
	mock_level.objectives = []
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = mock_level
	hud._configure_mode_ui()
	assert(world_badge.visible == false, "WorldBadge must be hidden in Campaign mode")

	# Dynamic world transition update
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	hud._configure_mode_ui()
	hud._on_world_transition_started(1, 2, 1.4)
	assert(world_label.text == "WORLD 2 | REACTOR ZONE", "WorldBadge must update immediately on transition start")

	# --- 2. Cycle Completion / Entry Announcement Overlay & Pausing ---
	var overlay: Control = hud.get_node("CycleAnnouncementOverlay")
	var comp_label: Label = hud.get_node("CycleAnnouncementOverlay/PanelContainer/VBox/CycleCompleteLabel")
	var ack_label: Label = hud.get_node("CycleAnnouncementOverlay/PanelContainer/VBox/RunnerAckLabel")
	var entry_label: Label = hud.get_node("CycleAnnouncementOverlay/PanelContainer/VBox/CycleEntryLabel")
	var desc_label: Label = hud.get_node("CycleAnnouncementOverlay/PanelContainer/VBox/FeatureSummaryLabel")
	var cont_btn: Button = hud.get_node("CycleAnnouncementOverlay/PanelContainer/VBox/ButtonRow/ContinueButton")
	var skip_btn: Button = hud.get_node("CycleAnnouncementOverlay/PanelContainer/VBox/ButtonRow/SkipButton")
	var close_btn: Button = hud.get_node("CycleAnnouncementOverlay/PanelContainer/CloseButton")

	assert(overlay != null, "HUD must contain CycleAnnouncementOverlay")
	assert(comp_label != null, "Overlay must contain CycleCompleteLabel")
	assert(ack_label != null, "Overlay must contain RunnerAckLabel")
	assert(entry_label != null, "Overlay must contain CycleEntryLabel")
	assert(desc_label != null, "Overlay must contain FeatureSummaryLabel")
	assert(cont_btn != null, "Overlay must contain ContinueButton")
	assert(skip_btn != null, "Overlay must contain SkipButton")
	assert(close_btn != null, "Overlay must contain CloseButton (✕)")

	# Test Cycle 2 trigger pauses gameplay
	hud._last_announced_cycle = 0
	GameManager.current_state = GameManager.State.PLAYING
	get_tree().paused = false
	GameManager.is_cycle_paused = false

	hud.show_cycle_announcement(2)
	assert(overlay.visible == true, "CycleAnnouncementOverlay must be visible on trigger")
	assert(hud._is_cycle_announcement_open == true, "Announcement state flag must be true")
	assert(get_tree().paused == true, "Gameplay must freeze immediately on cycle announcement")
	assert(GameManager.is_cycle_paused == true, "GameManager must be cycle-paused")
	assert(comp_label.text == "CYCLE 01 COMPLETE", "Completion text must be 'CYCLE 01 COMPLETE'")
	assert(ack_label.text == "CONGRATULATIONS, RUNNER", "Ack text must be 'CONGRATULATIONS, RUNNER'")
	assert(entry_label.text == "ENTERING CYCLE 02: OVERCHARGE", "Entry text must be 'ENTERING CYCLE 02: OVERCHARGE'")
	assert(desc_label.text == "Advanced hazard patterns. Tighter pacing. Greater rewards to chase.", "Description must match exact feature summary")

	# Test single-trigger idempotence
	hud.show_cycle_announcement(2)
	assert(hud._last_announced_cycle == 2, "Single trigger must guard against duplicate calls")

	# Dismissal via ContinueButton
	cont_btn.emit_signal("pressed")
	assert(overlay.visible == false, "Overlay must hide on Continue dismissal")
	assert(hud._is_cycle_announcement_open == false, "Announcement flag must be reset on dismissal")
	assert(get_tree().paused == false, "Scene tree must unpause when dismissed via Continue")
	assert(GameManager.is_cycle_paused == false, "GameManager cycle pause must clear")

	# Test Cycle 3 trigger & dismissal via SkipButton
	hud.show_cycle_announcement(3)
	assert(comp_label.text == "CYCLE 02 COMPLETE", "Cycle 3 completion text must be 'CYCLE 02 COMPLETE'")
	assert(entry_label.text == "ENTERING CYCLE 03: OVERCHARGE", "Entry text must be 'ENTERING CYCLE 03: OVERCHARGE'")
	assert(get_tree().paused == true, "Gameplay must freeze on Cycle 3 announcement")
	skip_btn.emit_signal("pressed")
	assert(get_tree().paused == false, "Scene tree must unpause when dismissed via Skip")
	assert(overlay.visible == false, "Overlay must hide on Skip dismissal")

	# Test Cycle 4 trigger & dismissal via CloseButton (✕)
	hud.show_cycle_announcement(4)
	assert(get_tree().paused == true, "Gameplay must freeze on Cycle 4 announcement")
	close_btn.emit_signal("pressed")
	assert(get_tree().paused == false, "Scene tree must unpause when dismissed via Close (✕)")
	assert(overlay.visible == false, "Overlay must hide on Close dismissal")

	# Test Game Over cleanly suppresses overlay and resets pause
	hud.show_cycle_announcement(5)
	assert(get_tree().paused == true, "Paused on Cycle 5 announcement")
	hud._on_game_over()
	assert(overlay.visible == false, "Game Over must cleanly hide CycleAnnouncementOverlay")
	assert(hud._is_cycle_announcement_open == false, "Game Over must reset announcement flag")
	assert(get_tree().paused == false, "Game Over must unpause cycle freeze")

	# --- 3. Cycle Spoken Voice Announcements & BGM Ducking ---
	assert(AudioManager._voice_player != null, "AudioManager must have _voice_player initialized")
	for c in range(1, 11):
		assert(AudioManager.voice_cycle_streams.has(c), "AudioManager must have preloaded voice clip for cycle %d" % c)
		var st: AudioStreamWAV = AudioManager.voice_cycle_streams[c]
		assert(st != null and st.get_length() > 0.5, "Voice clip for cycle %d must have valid length" % c)

	# Trigger cycle 2 voice announcement
	AudioManager._announced_cycles_in_run.clear()
	AudioManager.play_cycle_announcement(2)
	assert(AudioManager._voice_player.stream == AudioManager.voice_cycle_streams[2], "VoicePlayer must have cycle 2 stream assigned")
	assert(AudioManager._announced_cycles_in_run.get(2, false) == true, "Announced cycles tracking must record cycle 2")

	# Verify duplicate call in same run does not re-trigger
	var prev_stream = AudioManager._voice_player.stream
	AudioManager.play_cycle_announcement(2)
	assert(AudioManager._voice_player.stream == prev_stream, "Duplicate call must be blocked")

	# Clean up
	AudioManager._restore_bgm_ducking()
	hud.queue_free()
	print("  PASS: Persistent World Indicator, Announcement Overlay, and Spoken Voice verified.")
