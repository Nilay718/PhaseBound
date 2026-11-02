## Comprehensive Verification Suite for:
## 1. Main Menu Best Distance & Separate Best Score / Distance Persistence.
## 2. Stackable 2X Score Multipliers (1X -> 2X -> 4X -> 8X -> 2X -> 1X).
## Runs headlessly in test sandbox (user://test_sandbox/).
extends Node

const SANDBOX_SAVE: String = "user://test_sandbox/test_features_save.cfg"
const LIVE_SAVE_PATH: String = "user://phasebound_save.cfg"
var live_save_initial_hash: String = ""


func _ready() -> void:
	print("\n========================================================")
	print("--- BEGINNING STACKABLE MULTIPLIERS & BEST DISTANCE SUITE ---")
	print("========================================================")

	_verify_live_save_unmodified("Startup")

	# Isolate to sandbox
	ProgressionManager.set_custom_save_path(SANDBOX_SAVE)

	# Feature 1 Tests
	await _test_best_distance_and_score_independence()
	await _test_best_distance_persistence_across_reloads()
	await _test_reset_all_progress_resets_both_records()
	await _test_main_menu_displays_both_metrics()

	# Feature 2 Tests
	await _test_multiplier_stacking_factors_powers_of_two()
	await _test_independent_timed_stacks_expiration_transitions()
	await _test_pause_preserves_multiplier_timers()
	await _test_run_end_and_restart_cleans_multiplier_stacks()
	await _test_hud_multiplier_badge_and_score_tag()
	await _test_score_accumulation_rate_with_stacked_multiplier()

	# Cleanup
	if FileAccess.file_exists(SANDBOX_SAVE):
		DirAccess.remove_absolute(SANDBOX_SAVE)
	ProgressionManager.reset_save_path()

	_verify_live_save_unmodified("Teardown")

	print("\n========================================================")
	print("--- ALL STACKABLE MULTIPLIER & BEST DISTANCE TESTS PASSED! ---")
	print("========================================================")
	get_tree().quit(0)


func _verify_live_save_unmodified(phase: String) -> void:
	var abs_live_path: String = ProjectSettings.globalize_path(LIVE_SAVE_PATH)
	if not FileAccess.file_exists(abs_live_path):
		return
	var fa := FileAccess.open(abs_live_path, FileAccess.READ)
	assert(fa != null, "Must be able to read live save file")
	var content := fa.get_buffer(fa.get_length())
	fa.close()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(content)
	var sha := ctx.finish().hex_encode()

	if live_save_initial_hash.is_empty():
		live_save_initial_hash = sha
		print("[LiveSaveGuard] %s baseline SHA-256: %s" % [phase, sha])
	else:
		assert(sha == live_save_initial_hash, "[LiveSaveGuard] FATAL: Live save modified! Baseline: %s, Current: %s" % [live_save_initial_hash, sha])
		print("[LiveSaveGuard] %s check: Live save 100%% untouched" % phase)


# ==============================================================================
# FEATURE 1: BEST DISTANCE & SCORE SEPARATION
# ==============================================================================

func _test_best_distance_and_score_independence() -> void:
	print("Test 1: Verifying independent tracking of Best Score and Best Distance...")
	ProgressionManager._set_defaults()

	assert(ProgressionManager.endless_high_score == 0, "Initial high score must be 0")
	assert(ProgressionManager.endless_best_distance == 0, "Initial best distance must be 0")
	assert(GameManager.high_score == 0, "GameManager high score must be 0")
	assert(GameManager.best_distance == 0, "GameManager best distance must be 0")

	# Run A: High multiplier run (Distance: 1,000m, Score: 4,000pts due to 4X multiplier)
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()
	GameManager.distance_travelled = 1000.0
	GameManager.score = 4000
	GameManager.trigger_game_over()

	assert(ProgressionManager.endless_high_score == 4000, "High score must update to 4000")
	assert(ProgressionManager.endless_best_distance == 1000, "Best distance must update to 1000")
	assert(GameManager.high_score == 4000, "GameManager high score must reflect 4000")
	assert(GameManager.best_distance == 1000, "GameManager best distance must reflect 1000")

	# Run B: High distance run without multiplier (Distance: 2,500m, Score: 2,500pts)
	GameManager.start_game()
	GameManager.distance_travelled = 2500.0
	GameManager.score = 2500
	GameManager.trigger_game_over()

	# Score: 2500 < 4000 -> High score must remain 4000
	# Distance: 2500 > 1000 -> Best distance must update to 2500
	assert(ProgressionManager.endless_high_score == 4000, "High score must NOT regress (remains 4000)")
	assert(ProgressionManager.endless_best_distance == 2500, "Best distance must update to 2500")
	assert(GameManager.high_score == 4000, "GameManager high score must remain 4000")
	assert(GameManager.best_distance == 2500, "GameManager best distance must update to 2500")

	print("  ✓ Test 1 passed: Best Score (4,000 PTS) and Best Distance (2,500 M) diverged and updated independently.")


func _test_best_distance_persistence_across_reloads() -> void:
	print("Test 2: Verifying persistence of both Best Score and Best Distance across save reloads...")
	ProgressionManager._set_defaults()
	ProgressionManager.record_endless_score(9876)
	ProgressionManager.record_endless_distance(5432)

	assert(ProgressionManager.endless_high_score == 9876)
	assert(ProgressionManager.endless_best_distance == 5432)

	# Verify file on disk contains both keys
	var cfg := ConfigFile.new()
	var err := cfg.load(SANDBOX_SAVE)
	assert(err == OK, "Saved config must load successfully")
	assert(cfg.get_value("records", "endless_high_score") == 9876, "File endless_high_score mismatch")
	assert(cfg.get_value("records", "endless_best_distance") == 5432, "File endless_best_distance mismatch")
	assert(cfg.get_value("records", "best_distance") == 5432, "File alias best_distance mismatch")

	# Reset in-memory cache and reload
	ProgressionManager.endless_high_score = 0
	ProgressionManager.endless_best_distance = 0
	ProgressionManager.load_data()

	assert(ProgressionManager.endless_high_score == 9876, "Reloaded high score must be 9876")
	assert(ProgressionManager.endless_best_distance == 5432, "Reloaded best distance must be 5432")
	assert(GameManager.high_score == 9876, "GameManager reloaded high score must be 9876")
	assert(GameManager.best_distance == 5432, "GameManager reloaded best distance must be 5432")

	print("  ✓ Test 2 passed: Both records preserved and recovered across disk reloads.")


func _test_reset_all_progress_resets_both_records() -> void:
	print("Test 3: Verifying Reset All Progress wipes both Best Score and Best Distance...")
	ProgressionManager.record_endless_score(15000)
	ProgressionManager.record_endless_distance(8000)
	assert(ProgressionManager.endless_high_score == 15000)
	assert(ProgressionManager.endless_best_distance == 8000)

	var err := ProgressionManager.reset_all_progress()
	assert(err == OK, "reset_all_progress() must return OK")

	assert(ProgressionManager.endless_high_score == 0, "High score must reset to 0")
	assert(ProgressionManager.endless_best_distance == 0, "Best distance must reset to 0")
	assert(GameManager.high_score == 0, "GameManager high score must reset to 0")
	assert(GameManager.best_distance == 0, "GameManager best distance must reset to 0")

	print("  ✓ Test 3 passed: Reset All Progress cleanly resets both records.")


func _test_main_menu_displays_both_metrics() -> void:
	print("Test 4: Verifying Main Menu displays both ALL-TIME BEST SCORE and BEST DISTANCE...")
	ProgressionManager._set_defaults()
	ProgressionManager.record_endless_score(6702)
	ProgressionManager.record_endless_distance(5420)

	var menu_scene := preload("res://scenes/ui/main_menu.tscn")
	var menu: Control = menu_scene.instantiate()
	add_child(menu)
	await get_tree().process_frame

	assert(menu.best_label != null, "best_label must exist on MainMenu")
	var text: String = menu.best_label.text
	print("  MainMenu best label text: \n    %s" % text.replace("\n", "\n    "))

	assert(text.contains("BEST SCORE"), "Menu must contain 'BEST SCORE'")
	assert(text.contains("6,702 PTS"), "Menu must display score '6,702 PTS'")
	assert(text.contains("BEST DISTANCE"), "Menu must contain 'BEST DISTANCE'")
	assert(text.contains("5,420 M"), "Menu must display distance '5,420 M'")

	# Test real-time update when records change
	ProgressionManager.record_endless_score(8888)
	ProgressionManager.record_endless_distance(7777)
	await get_tree().process_frame

	text = menu.best_label.text
	assert(text.contains("8,888 PTS"), "Menu must update dynamically to '8,888 PTS'")
	assert(text.contains("7,777 M"), "Menu must update dynamically to '7,777 M'")

	menu.queue_free()
	await get_tree().process_frame
	print("  ✓ Test 4 passed: Main Menu visibly renders and refreshes both records without clipping.")


# ==============================================================================
# FEATURE 2: STACKABLE 2X MULTIPLIERS (2^N)
# ==============================================================================

func _test_multiplier_stacking_factors_powers_of_two() -> void:
	print("Test 5: Verifying multiplier factors scale as 2^N (1X -> 2X -> 4X -> 8X -> 16X)...")
	PowerUpManager.reset()

	assert(PowerUpManager.get_multiplier_stack_count() == 0, "Initial stack count must be 0")
	assert(PowerUpManager.get_multiplier_factor() == 1, "Initial multiplier must be 1X")
	assert(!PowerUpManager.has_multiplier(), "has_multiplier must be false initially")

	# 1st pickup -> 2X
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 10.0)
	assert(PowerUpManager.get_multiplier_stack_count() == 1, "Stack count must be 1")
	assert(PowerUpManager.get_multiplier_factor() == 2, "1 stack must give 2X (2^1)")
	assert(PowerUpManager.has_multiplier(), "has_multiplier must be true")

	# 2nd pickup -> 4X
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 10.0)
	assert(PowerUpManager.get_multiplier_stack_count() == 2, "Stack count must be 2")
	assert(PowerUpManager.get_multiplier_factor() == 4, "2 stacks must give 4X (2^2)")

	# 3rd pickup -> 8X
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 10.0)
	assert(PowerUpManager.get_multiplier_stack_count() == 3, "Stack count must be 3")
	assert(PowerUpManager.get_multiplier_factor() == 8, "3 stacks must give 8X (2^3)")

	# 4th pickup -> 16X
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 10.0)
	assert(PowerUpManager.get_multiplier_stack_count() == 4, "Stack count must be 4")
	assert(PowerUpManager.get_multiplier_factor() == 16, "4 stacks must give 16X (2^4)")

	PowerUpManager.reset()
	assert(PowerUpManager.get_multiplier_stack_count() == 0)
	assert(PowerUpManager.get_multiplier_factor() == 1)
	print("  ✓ Test 5 passed: Multipliers scale strictly as powers of two (2^N).")


func _test_independent_timed_stacks_expiration_transitions() -> void:
	print("Test 6: Verifying independent timed stack expiration (1X -> 2X -> 4X -> 2X -> 1X)...")
	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()

	# Stack 1: Collected with 8s duration
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	assert(PowerUpManager.get_multiplier_factor() == 2)

	# 3 seconds pass: Stack 1 has 5.0s remaining
	PowerUpManager._process(3.0)
	assert(abs(PowerUpManager.get_multiplier_min_time_left() - 5.0) < 0.001)

	# Stack 2: Collected with 8s duration while Stack 1 has 5s remaining
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	assert(PowerUpManager.get_multiplier_stack_count() == 2)
	assert(PowerUpManager.get_multiplier_factor() == 4, "Multiplier must become 4X")
	assert(abs(PowerUpManager.get_multiplier_min_time_left() - 5.0) < 0.001, "Min time left must be 5.0s")
	assert(abs(PowerUpManager.get_multiplier_max_time_left() - 8.0) < 0.001, "Max time left must be 8.0s")

	# Track expiration signals
	var expired_events: Array[int] = []
	var stacks_updates: Array[Dictionary] = []
	var conn1 = PowerUpManager.power_up_expired.connect(func(t: int): expired_events.append(t))
	var conn2 = PowerUpManager.multiplier_stacks_updated.connect(func(cnt: int, fac: int): stacks_updates.append({"count": cnt, "factor": fac}))

	# 5 seconds pass: Stack 1 expires!
	PowerUpManager._process(5.0)
	assert(PowerUpManager.get_multiplier_stack_count() == 1, "Must have 1 stack remaining after stack 1 expires")
	assert(PowerUpManager.get_multiplier_factor() == 2, "Multiplier must step down to 2X")
	assert(abs(PowerUpManager.get_multiplier_min_time_left() - 3.0) < 0.001, "Stack 2 must have 3.0s remaining")
	assert(expired_events.is_empty(), "power_up_expired must NOT fire when other stacks remain active")

	# 3 seconds pass: Stack 2 expires! All stacks expired
	PowerUpManager._process(3.0)
	assert(PowerUpManager.get_multiplier_stack_count() == 0, "Must have 0 stacks remaining")
	assert(PowerUpManager.get_multiplier_factor() == 1, "Multiplier must return to 1X")
	assert(!PowerUpManager.has_multiplier(), "has_multiplier must be false")
	assert(expired_events.has(PowerUpManager.Type.MULTIPLIER), "power_up_expired MUST fire once all stacks expire")

	PowerUpManager.reset()
	print("  ✓ Test 6 passed: Transitions 1X -> 2X -> 4X -> 2X -> 1X executed with independent timers.")


func _test_pause_preserves_multiplier_timers() -> void:
	print("Test 7: Verifying pause freezes all active multiplier stack timers...")
	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()

	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	PowerUpManager._process(2.0)
	var time_before_pause: float = PowerUpManager.get_multiplier_min_time_left()
	assert(abs(time_before_pause - 6.0) < 0.001)

	# Simulate pause
	get_tree().paused = true
	GameManager.current_state = GameManager.State.PAUSED

	# Process while paused
	PowerUpManager._process(5.0)
	assert(abs(PowerUpManager.get_multiplier_min_time_left() - 6.0) < 0.001, "Timers must not tick while paused")

	# Resume
	get_tree().paused = false
	GameManager.current_state = GameManager.State.PLAYING

	PowerUpManager._process(2.0)
	assert(abs(PowerUpManager.get_multiplier_min_time_left() - 4.0) < 0.001, "Timers resume ticking after unpausing")

	PowerUpManager.reset()
	print("  ✓ Test 7 passed: Multiplier stack timers strictly freeze during pause.")


func _test_run_end_and_restart_cleans_multiplier_stacks() -> void:
	print("Test 8: Verifying run end, player death, and restart fully purge active multiplier stacks...")
	GameManager.start_game()
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 10.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 10.0)
	assert(PowerUpManager.get_multiplier_factor() == 4)

	# Trigger death / game over
	GameManager.trigger_game_over()
	assert(PowerUpManager.get_multiplier_stack_count() == 0, "Game over must clear all stacks")
	assert(PowerUpManager.get_multiplier_factor() == 1, "Multiplier must reset to 1X on game over")
	assert(!PowerUpManager.has_multiplier(), "has_multiplier must be false on game over")

	# Start new run
	GameManager.start_game()
	assert(PowerUpManager.get_multiplier_stack_count() == 0, "New run must start with 0 stacks")
	assert(PowerUpManager.get_multiplier_factor() == 1, "New run must start at 1X")

	print("  ✓ Test 8 passed: Stacks purge on run end; zero leakage into subsequent runs.")


func _test_hud_multiplier_badge_and_score_tag() -> void:
	print("Test 9: Verifying HUD visual indicators for stacked multipliers (⚡2X, ⚡4X, ⚡8X and tag)...")
	var hud_scene := preload("res://scenes/ui/hud.tscn")
	var hud: CanvasLayer = hud_scene.instantiate()
	add_child(hud)

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.score = 500
	PowerUpManager.reset()

	hud._configure_mode_ui()
	hud._process(0.016)

	# 1. Initially 1X
	assert(!hud.multiplier_badge.visible, "MultiplierBadge must be hidden at 1X")
	assert(hud.score_label.text == "SCORE: 500", "Score label must not have multiplier tag at 1X")

	# 2. 1 Stack -> 2X
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	hud._process(0.016)
	assert(hud.multiplier_badge.visible, "MultiplierBadge must be visible at 2X")
	assert(hud.multiplier_icon.text == "⚡2X", "MultiplierIcon must display '⚡2X'")
	assert(hud.multiplier_time_label.text == "8s", "MultiplierTime must show '8s'")
	assert(hud.score_label.text == "SCORE: 500 (x2)", "ScoreLabel must show '(x2)'")

	# 3. 2 Stacks -> 4X
	PowerUpManager._process(2.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	hud._process(0.016)
	assert(hud.multiplier_icon.text == "⚡4X", "MultiplierIcon must display '⚡4X'")
	assert(hud.multiplier_time_label.text.contains("6s"), "MultiplierTime must show 6s for next stack expiry")
	assert(hud.score_label.text == "SCORE: 500 (x4)", "ScoreLabel must show '(x4)'")

	# 4. 3 Stacks -> 8X
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	hud._process(0.016)
	assert(hud.multiplier_icon.text == "⚡8X", "MultiplierIcon must display '⚡8X'")
	assert(hud.score_label.text == "SCORE: 500 (x8)", "ScoreLabel must show '(x8)'")

	# 5. Clear all
	PowerUpManager.reset()
	hud._on_power_ups_cleared()
	hud._process(0.016)
	assert(!hud.multiplier_badge.visible, "MultiplierBadge must hide on clear")
	assert(hud.score_label.text == "SCORE: 500", "ScoreLabel must revert to clean score without tag")

	hud.queue_free()
	print("  ✓ Test 9 passed: HUD dynamically updates badge icon (⚡2X, ⚡4X, ⚡8X) and score tags.")


func _test_score_accumulation_rate_with_stacked_multiplier() -> void:
	print("Test 10: Verifying score accumulation rate scales strictly by current multiplier...")
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()
	PowerUpManager.reset()

	# Baseline (1X): 1.0 second at 340 px/s (0.05m/px)
	# Expected score rate: 340 * 0.05 * 1.0 = 17.0 pts/sec
	GameManager._process(1.0)
	var score_1x: float = GameManager._score_accum
	var dist_1x: float = GameManager.distance_travelled
	assert(abs(score_1x - 17.0) < 0.01, "1X score rate must be 17.0 pts/s (got: %f)" % score_1x)

	# 2X Multiplier: 1.0 second at same speed
	# Expected score rate: 340 * 0.05 * 2.0 = 34.0 pts/sec
	GameManager.start_game()
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 10.0)
	GameManager._process(1.0)
	var score_2x: float = GameManager._score_accum
	var dist_2x: float = GameManager.distance_travelled
	assert(abs(score_2x - 34.0) < 0.01, "2X score rate must be 34.0 pts/s (got: %f)" % score_2x)
	assert(abs(dist_2x - dist_1x) < 0.01, "Distance must remain identical (17m) regardless of multiplier")

	# 4X Multiplier: 1.0 second at same speed
	# Expected score rate: 340 * 0.05 * 4.0 = 68.0 pts/sec
	GameManager.start_game()
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 10.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 10.0)
	assert(PowerUpManager.get_multiplier_factor() == 4)
	GameManager._process(1.0)
	var score_4x: float = GameManager._score_accum
	var dist_4x: float = GameManager.distance_travelled
	assert(abs(score_4x - 68.0) < 0.01, "4X score rate must be 68.0 pts/s (got: %f)" % score_4x)
	assert(abs(dist_4x - dist_1x) < 0.01, "Distance must remain identical (17m)")

	# 8X Multiplier: 1.0 second at same speed
	# Expected score rate: 340 * 0.05 * 8.0 = 136.0 pts/sec
	GameManager.start_game()
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 10.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 10.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 10.0)
	assert(PowerUpManager.get_multiplier_factor() == 8)
	GameManager._process(1.0)
	var score_8x: float = GameManager._score_accum
	var dist_8x: float = GameManager.distance_travelled
	assert(abs(score_8x - 136.0) < 0.01, "8X score rate must be 136.0 pts/s (got: %f)" % score_8x)
	assert(abs(dist_8x - dist_1x) < 0.01, "Distance must remain identical (17m)")

	PowerUpManager.reset()
	print("  ✓ Test 10 passed: Score accumulation strictly scales by 1X/2X/4X/8X while physical distance is 100% invariant.")

