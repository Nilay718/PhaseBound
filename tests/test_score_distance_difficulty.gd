extends Node

const ISOLATED_SAVE: String = "user://test_score_dist_isolated.cfg"

func _ready() -> void:
	print("\n=== BEGINNING ENDLESS SCORE, DISTANCE & DIFFICULTY VERIFICATION ===")

	# Isolate save file
	if ProgressionManager:
		ProgressionManager.set_custom_save_path(ISOLATED_SAVE)

	_test_difficulty_scaling_isolation()
	_test_hud_metric_separation_endless()
	_test_hud_metric_separation_campaign()
	_test_multiplier_visual_feedback_and_reset()
	_test_pause_and_game_over_labels()

	# Clean up and restore player save
	if ProgressionManager:
		ProgressionManager.reset_save_path()
		ProgressionManager.load_data()
	var da := DirAccess.open("user://")
	if da and da.file_exists(ISOLATED_SAVE):
		da.remove(ISOLATED_SAVE)

	print("\n=== ALL SCORE, DISTANCE & DIFFICULTY TESTS PASSED SUCCESSFULLY! ===")
	get_tree().quit(0)


func _test_difficulty_scaling_isolation() -> void:
	print("Running Test 1: Difficulty scaling is strictly tied to physical distance and immune to 2X Multiplier...")

	# Scenario A: Baseline run without multiplier
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()
	PowerUpManager.reset()

	assert(GameManager.distance_travelled == 0.0, "Initial distance must be 0")
	assert(GameManager.score == 0, "Initial score must be 0")
	assert(GameManager.un_slowed_speed == 340.0, "Initial speed must be base_speed (340.0)")

	# Advance 10.0 seconds without multiplier
	for i in range(10):
		GameManager._process(1.0)

	var normal_dist: float = GameManager.distance_travelled
	var normal_score: int = GameManager.score
	var normal_speed: float = GameManager.un_slowed_speed

	# Scenario B: Run with 2X Multiplier active throughout
	GameManager.start_game()
	PowerUpManager.reset()
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 999.0)

	for i in range(10):
		GameManager._process(1.0)

	var mult_dist: float = GameManager.distance_travelled
	var mult_score: int = GameManager.score
	var mult_speed: float = GameManager.un_slowed_speed

	# Physical distance and un_slowed_speed MUST be identical!
	assert(abs(mult_dist - normal_dist) < 0.01, "Distance travelled must be identical regardless of multiplier (normal: %f, mult: %f)" % [normal_dist, mult_dist])
	assert(abs(mult_speed - normal_speed) < 0.01, "Un-slowed speed (difficulty) must be identical regardless of multiplier (normal: %f, mult: %f)" % [normal_speed, mult_speed])

	# Score must be doubled!
	assert(mult_score >= normal_score * 2 - 1 and mult_score <= normal_score * 2 + 1, "Multiplied score must be double normal score (normal: %d, mult: %d)" % [normal_score, mult_score])

	print("✓ Test 1: Verified un_slowed_speed is identical (%f px/s) at distance %f m, despite score (%d vs %d)" % [mult_speed, mult_dist, mult_score, normal_score])


func _test_hud_metric_separation_endless() -> void:
	print("Running Test 2: Endless Mode HUD metric separation (Score, Dist, Best)...")

	var hud_scene := preload("res://scenes/ui/hud.tscn")
	var hud: CanvasLayer = hud_scene.instantiate()
	add_child(hud)

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.high_score = 5120
	GameManager.distance_travelled = 1420.0
	GameManager.score = 2840
	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()

	hud._configure_mode_ui()
	hud._update_best_display()
	hud._process(0.016)

	assert(hud.distance_label.visible == true, "DistanceLabel must be visible in Endless Mode")
	assert(hud.best_label.visible == true, "BestLabel must be visible in Endless Mode")
	assert(hud.score_label.visible == true, "ScoreLabel must be visible in Endless Mode")

	assert(hud.score_label.text == "SCORE: 2,840", "ScoreLabel text must be 'SCORE: 2,840' (got: '%s')" % hud.score_label.text)
	assert(hud.distance_label.text == "DIST: 1,420 M", "DistanceLabel text must be 'DIST: 1,420 M' (got: '%s')" % hud.distance_label.text)
	assert(hud.best_label.text == "BEST: 5,120 PTS", "BestLabel text must be 'BEST: 5,120 PTS' (got: '%s')" % hud.best_label.text)

	hud.queue_free()
	print("✓ Test 2: Endless Mode HUD correctly displays SCORE: 2,840, DIST: 1,420 M, BEST: 5,120 PTS")


func _test_hud_metric_separation_campaign() -> void:
	print("Running Test 3: Campaign Mode HUD preserves target distance semantics...")

	var hud_scene := preload("res://scenes/ui/hud.tscn")
	var hud: CanvasLayer = hud_scene.instantiate()
	add_child(hud)

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	var level_data := LevelData.new()
	level_data.target_distance = 600.0
	GameManager.current_level_data = level_data
	GameManager.score = 250
	GameManager.current_state = GameManager.State.PLAYING

	hud._configure_mode_ui()
	hud._process(0.016)

	assert(hud.distance_label.visible == false, "DistanceLabel must be hidden in Campaign Mode")
	assert(hud.best_label.visible == false, "BestLabel must be hidden in Campaign Mode")
	assert(hud.progress_container.visible == true, "LevelProgress container must be visible in Campaign Mode")
	assert(hud.score_label.text == "250 / 600 M", "Campaign score_label must show '250 / 600 M' (got: '%s')" % hud.score_label.text)

	hud.queue_free()
	print("✓ Test 3: Campaign Mode HUD preserves '250 / 600 M' and hides redundant distance/best labels")


func _test_multiplier_visual_feedback_and_reset() -> void:
	print("Running Test 4: 2X Multiplier visual feedback (gold accent, (x2) tag, clean reversion)...")

	var hud_scene := preload("res://scenes/ui/hud.tscn")
	var hud: CanvasLayer = hud_scene.instantiate()
	add_child(hud)

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.distance_travelled = 500.0
	GameManager.score = 1000
	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()

	hud._configure_mode_ui()
	hud._process(0.016)

	# Initial 1X state
	assert(hud.score_label.text == "SCORE: 1,000", "Initial 1x score text must be 'SCORE: 1,000'")
	var initial_color: Color = hud.score_label.get_theme_color("font_color")
	assert(abs(initial_color.r - 0.92) < 0.05 and abs(initial_color.b - 1.0) < 0.05, "Default color must be white/cyan")

	# Activate 2X Multiplier
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	hud._process(0.016)

	assert(hud.score_label.text == "SCORE: 1,000 (x2)", "Active 2x score text must have '(x2)' suffix (got: '%s')" % hud.score_label.text)
	var active_color: Color = hud.score_label.get_theme_color("font_color")
	assert(abs(active_color.r - 1.0) < 0.01 and abs(active_color.g - 0.85) < 0.01, "Active color must be golden accent (got: %s)" % active_color)

	# Expire Multiplier
	PowerUpManager.reset()
	hud._on_power_ups_cleared()
	hud._process(0.016)

	assert(hud.score_label.text == "SCORE: 1,000", "Expired score text must remove '(x2)' suffix (got: '%s')" % hud.score_label.text)
	var reverted_color: Color = hud.score_label.get_theme_color("font_color")
	assert(abs(reverted_color.r - 0.92) < 0.05 and abs(reverted_color.b - 1.0) < 0.05, "Reverted color must return to default (got: %s)" % reverted_color)

	hud.queue_free()
	print("✓ Test 4: Golden accent and '(x2)' tag activate and revert cleanly")


func _test_pause_and_game_over_labels() -> void:
	print("Running Test 5: Pause and Game Over screens display separated Score and Distance metrics...")

	var hud_scene := preload("res://scenes/ui/hud.tscn")
	var hud: CanvasLayer = hud_scene.instantiate()
	add_child(hud)

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.distance_travelled = 1420.0
	GameManager.score = 2840
	GameManager.high_score = 5000

	# Pause screen
	hud._on_game_paused()
	assert(hud.pause_distance_label.text == "DISTANCE: 1,420 M  |  SCORE: 2,840 PTS", "Pause distance label mismatch: '%s'" % hud.pause_distance_label.text)

	# Game Over screen
	hud._on_game_over()
	assert(hud.final_score_label.text == "FINAL SCORE: 2,840 PTS  (DIST: 1,420 M)", "Game Over final score mismatch: '%s'" % hud.final_score_label.text)
	assert(hud.record_score_label.text == "BEST SCORE: 5,000 PTS", "Game Over best record mismatch: '%s'" % hud.record_score_label.text)

	hud.queue_free()
	print("✓ Test 5: Pause and Game Over screens cleanly display both metrics")
