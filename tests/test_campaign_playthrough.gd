## End-to-end integration test verifying complete Campaign Level 1 playthrough and Endless Mode run.
extends Node


func _ready() -> void:
	print("\n--- BEGINNING LIVE CAMPAIGN & ENDLESS INTEGRATION SIMULATION ---")

	# Isolate live player save data so integration simulations never pollute persistent progress
	var isolated_path: String = "user://test_sandbox/test_playthrough_isolated.cfg"
	ProgressionManager.set_custom_save_path(isolated_path)
	ProgressionManager._set_defaults()
	var save_path: String = isolated_path
	var backup_config := ConfigFile.new()
	var had_backup: bool = false
	var prev_dev_mode: bool = ProgressionManager.dev_unlock_all_worlds
	ProgressionManager.set_dev_unlock_all_worlds(false)

	# Test 1: Full Campaign Level 1 Playthrough Simulation
	await _simulate_campaign_level_1()

	# Test 2: Endless Mode Playthrough Simulation
	await _simulate_endless_mode()

	# Test 3: World 2 Campaign Playthrough Simulation
	await _simulate_campaign_world_2()

	# Test 4: World 3 Campaign Playthrough Simulation
	await _simulate_campaign_world_3()

	# Test 5: World 4 Campaign Playthrough Simulation
	await _simulate_campaign_world_4()

	# Test 6: World 5 Finale Campaign Playthrough Simulation
	await _simulate_campaign_world_5()

	# Clean up any active audio and level references
	if AudioManager:
		AudioManager.stop_bgm()
		for child in AudioManager.get_children():
			if child is AudioStreamPlayer:
				child.stop()
	GameManager.current_level_data = null
	await get_tree().process_frame

	# Restore original user save data and dev mode state
	var da := DirAccess.open("user://")
	if da and da.file_exists("test_playthrough_isolated.cfg"):
		da.remove("test_playthrough_isolated.cfg")
	ProgressionManager.reset_save_path()

	if FileAccess.file_exists(isolated_path):
		DirAccess.remove_absolute(isolated_path)
	ProgressionManager.set_dev_unlock_all_worlds(prev_dev_mode)

	print("--- ALL INTEGRATION SIMULATIONS PASSED SUCCESSFULLY! ---")
	get_tree().quit(0)


func _simulate_campaign_level_1() -> void:
	print("Running Simulation 1: Full Campaign Level 1 victory flow...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = preload("res://resources/levels/world_1/level_01.tres")

	var game_scene := preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	# Verify initialization
	assert(GameManager.is_playing, "Game should be in PLAYING state")
	assert(GameManager.base_speed == 340.0, "Base speed should match Level 1")
	assert(GameManager.max_speed == 420.0, "Max speed should be capped at 420.0")
	assert(game.objective_tracker != null, "ObjectiveTracker must be attached in Campaign mode")

	# Fast-forward distance accumulation
	GameManager.score = int(GameManager.current_level_data.target_distance)
	game._process(0.016)

	assert(game._gate_spawned, "Extraction Gate must spawn once target distance (%.0fm) is reached" % GameManager.current_level_data.target_distance)

	# Find ExtractionGate
	var gate: ExtractionGate = null
	for child in game.get_children():
		if child is ExtractionGate:
			gate = child
			break
	assert(gate != null, "ExtractionGate instance must be found in game hierarchy")

	# Set tracker metrics for a 3-star victory (24.5s par <= 48s, 2 flips <= 6, 5 shards >= 5)
	game.objective_tracker.elapsed_time = 24.5
	game.objective_tracker.flip_count = 2
	for _i in range(5):
		GameManager.collect_shard(1)

	# Connect victory listener
	var victory_container := {"data": {}}
	GameManager.level_victory_triggered.connect(func(res: Dictionary): victory_container["data"] = res)

	# Simulate player touching gate (which triggers game._on_extraction_gate_entered via signal connection)
	gate.gate_entered.emit()
	if game._is_cinematic_playing:
		await game.breakthrough_completed

	assert(GameManager.current_state == GameManager.State.VICTORY, "State must transition to VICTORY upon gate entry")
	var res_stars: int = victory_container["data"].get("stars", 0)
	assert(res_stars == 3, "Simulated run must achieve 3 stars, got %d" % res_stars)
	assert(ProgressionManager.get_level_stars("w1_l01") == 3, "ProgressionManager must record 3 stars for w1_l01")
	assert(ProgressionManager.is_level_unlocked("w1_l02"), "Completing Level 1 must unlock Level 2")

	# Clean up game scene
	get_tree().paused = false
	GameManager.current_state = GameManager.State.READY
	game.queue_free()
	await get_tree().process_frame

	print("✓ Simulation 1: Campaign Level 1 victory, objective evaluation, and level unlock verified")


func _simulate_endless_mode() -> void:
	print("Running Simulation 2: Endless Mode run & high score...")

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_level_data = null

	var game_scene := preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	# Verify initialization
	assert(GameManager.is_playing, "Endless mode must be PLAYING")
	assert(GameManager.base_speed == 340.0, "Endless base speed must be 340.0")
	assert(GameManager.max_speed == 720.0, "Endless max speed must scale to 720.0")
	assert(game.objective_tracker == null, "ObjectiveTracker must NOT be present in Endless mode")

	# Simulate distance progression past 500m
	GameManager.score = 650
	game._process(0.016)
	assert(!game._gate_spawned, "Extraction Gate must NEVER spawn in Endless mode")

	# Trigger death/game over
	var player: CharacterBody2D = game.get_node("Player")
	player.die()

	assert(GameManager.current_state == GameManager.State.GAME_OVER, "GameManager must be in GAME_OVER state")

	# Clean up
	game.queue_free()
	GameManager.current_state = GameManager.State.READY
	await get_tree().process_frame

	print("✓ Simulation 2: Endless Mode isolation, speed scaling, and game over verified")


func _simulate_campaign_world_2() -> void:
	print("Running Simulation 3: World 2 victory flow and World 3 unlocking...")

	ProgressionManager._set_defaults()
	ProgressionManager.unlock_world(2)
	ProgressionManager.unlock_level("w2_l01")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = ProgressionManager.get_level_data("w2_l01")
	assert(GameManager.current_level_data != null, "w2_l01 LevelData must load")

	var game_scene := preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	# Verify World 2 speed boundaries
	assert(GameManager.is_playing, "Game should be in PLAYING state")
	assert(GameManager.base_speed == 350.0, "Base speed should match World 2 Level 1 (350.0)")
	assert(GameManager.max_speed == 440.0, "Max speed should match World 2 Level 1 (440.0)")

	# Fast-forward to extraction distance (900m)
	GameManager.score = int(GameManager.current_level_data.target_distance)
	game._process(0.016)
	assert(game._gate_spawned, "Extraction Gate must spawn at target_distance (900m)")

	var gate: ExtractionGate = null
	for child in game.get_children():
		if child is ExtractionGate:
			gate = child
			break
	assert(gate != null, "ExtractionGate must be found")

	# Set metrics for victory (32s, 3 flips)
	game.objective_tracker.elapsed_time = 32.0
	game.objective_tracker.flip_count = 3

	# Trigger gate entry
	gate.gate_entered.emit()
	if game._is_cinematic_playing:
		await game.breakthrough_completed
	assert(GameManager.current_state == GameManager.State.VICTORY, "Must transition to VICTORY")
	assert(ProgressionManager.is_level_unlocked("w2_l02"), "Completing w2_l01 must unlock w2_l02")

	# Clean up game scene
	get_tree().paused = false
	GameManager.current_state = GameManager.State.READY
	game.queue_free()
	await get_tree().process_frame

	# Simulate completing remaining World 2 levels up to Capstone w2_l06
	ProgressionManager.record_level_completion("w2_l02", 3, 40.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w2_l03", 3, 45.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w2_l04", 3, 50.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w2_l05", 3, 55.0, ["reach_gate", "max_flips", "time_limit"])
	assert(not ProgressionManager.is_world_unlocked(3), "World 3 must be locked before w2_l06 completion")

	# Complete Capstone w2_l06 -> unlocks World 3!
	ProgressionManager.record_level_completion("w2_l06", 3, 65.0, ["reach_gate", "max_flips", "time_limit"])
	assert(ProgressionManager.is_world_unlocked(3), "Completing w2_l06 must unlock World 3")
	assert(ProgressionManager.is_level_unlocked("w3_l01"), "Completing w2_l06 must unlock w3_l01")

	print("✓ Simulation 3: World 2 victory flow and World 3 unlocking verified")


func _simulate_campaign_world_3() -> void:
	print("Running Simulation 4: World 3 victory flow and World 4 unlocking...")

	ProgressionManager._set_defaults()
	ProgressionManager.unlock_world(3)
	ProgressionManager.unlock_level("w3_l01")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = ProgressionManager.get_level_data("w3_l01")
	assert(GameManager.current_level_data != null, "w3_l01 LevelData must load")

	var game_scene := preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	# Verify World 3 speed boundaries
	assert(GameManager.is_playing, "Game should be in PLAYING state")
	assert(GameManager.base_speed == 360.0, "Base speed should match World 3 Level 1 (360.0)")
	assert(GameManager.max_speed == 460.0, "Max speed should match World 3 Level 1 (460.0)")

	# Fast-forward to extraction distance (950m)
	GameManager.score = int(GameManager.current_level_data.target_distance)
	game._process(0.016)
	assert(game._gate_spawned, "Extraction Gate must spawn at target_distance (950m)")

	var gate: ExtractionGate = null
	for child in game.get_children():
		if child is ExtractionGate:
			gate = child
			break
	assert(gate != null, "ExtractionGate must be found")

	# Set metrics for victory (34s, 3 flips)
	game.objective_tracker.elapsed_time = 34.0
	game.objective_tracker.flip_count = 3

	# Trigger gate entry
	gate.gate_entered.emit()
	if game._is_cinematic_playing:
		await game.breakthrough_completed
	assert(GameManager.current_state == GameManager.State.VICTORY, "Must transition to VICTORY")
	assert(ProgressionManager.is_level_unlocked("w3_l02"), "Completing w3_l01 must unlock w3_l02")

	# Clean up game scene
	get_tree().paused = false
	GameManager.current_state = GameManager.State.READY
	game.queue_free()
	await get_tree().process_frame

	# Simulate completing remaining World 3 levels up to Capstone w3_l06
	ProgressionManager.record_level_completion("w3_l02", 3, 42.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w3_l03", 3, 48.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w3_l04", 3, 52.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w3_l05", 3, 58.0, ["reach_gate", "max_flips", "time_limit"])
	assert(not ProgressionManager.is_world_unlocked(4), "World 4 must be locked before w3_l06 completion")

	# Complete Capstone w3_l06 -> unlocks World 4!
	ProgressionManager.record_level_completion("w3_l06", 3, 68.0, ["reach_gate", "max_flips", "time_limit"])
	assert(ProgressionManager.is_world_unlocked(4), "Completing w3_l06 must unlock World 4")
	assert(ProgressionManager.is_level_unlocked("w4_l01"), "Completing w3_l06 must unlock w4_l01")
	assert(not ProgressionManager.is_world_unlocked(5), "World 5 must remain locked")

	print("✓ Simulation 4: World 3 victory flow and World 4 unlocking verified")


func _simulate_campaign_world_4() -> void:
	print("Running Simulation 5: Full World 4 victory flow and progression...")

	ProgressionManager._set_defaults()
	ProgressionManager.unlock_world(4)
	ProgressionManager.unlocked_levels.append("w4_l01")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = preload("res://resources/levels/world_4/level_01.tres")

	var game_scene := preload("res://scenes/game/game.tscn")
	var game = game_scene.instantiate()
	add_child(game)

	# Verify World 4 speed boundaries
	assert(GameManager.is_playing, "Game should be in PLAYING state")
	assert(GameManager.base_speed == 380.0, "Base speed should match World 4 Level 1 (380.0)")
	assert(GameManager.max_speed == 480.0, "Max speed should match World 4 Level 1 (480.0)")

	# Fast-forward to extraction distance (1000m)
	GameManager.score = int(GameManager.current_level_data.target_distance)
	game._process(0.016)
	assert(game._gate_spawned, "Extraction Gate must spawn at target_distance (1000m)")

	var gate: ExtractionGate = null
	for child in game.get_children():
		if child is ExtractionGate:
			gate = child
			break
	assert(gate != null, "ExtractionGate must be found")

	# Set metrics for victory (36s, 4 flips)
	game.objective_tracker.elapsed_time = 36.0
	game.objective_tracker.flip_count = 4

	# Trigger gate entry
	gate.gate_entered.emit()
	if game._is_cinematic_playing:
		await game.breakthrough_completed
	assert(GameManager.current_state == GameManager.State.VICTORY, "Must transition to VICTORY")
	assert(ProgressionManager.is_level_unlocked("w4_l02"), "Completing w4_l01 must unlock w4_l02")

	# Clean up game scene
	get_tree().paused = false
	GameManager.current_state = GameManager.State.READY
	game.queue_free()
	await get_tree().process_frame

	# Simulate completing remaining World 4 levels up to Capstone w4_l06
	ProgressionManager.record_level_completion("w4_l02", 3, 44.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w4_l03", 3, 49.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w4_l04", 3, 53.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w4_l05", 3, 59.0, ["reach_gate", "max_flips", "time_limit"])
	assert(not ProgressionManager.is_world_unlocked(5), "World 5 must be locked before w4_l06 completion")

	# Complete Capstone w4_l06 -> unlocks World 5!
	ProgressionManager.record_level_completion("w4_l06", 3, 70.0, ["reach_gate", "max_flips", "time_limit"])
	assert(ProgressionManager.is_world_unlocked(5), "Completing w4_l06 must unlock World 5")
	assert(ProgressionManager.is_level_unlocked("w5_l01"), "Completing w4_l06 must unlock w5_l01")
	assert(ProgressionManager.has_level_resource("w5_l01"), "World 5 level w5_l01 must exist on disk")

	print("✓ Simulation 5: World 4 victory flow and World 5 unlocking verified")


func _simulate_campaign_world_5() -> void:
	print("Running Simulation 6: Full World 5 victory flow and Campaign Finale...")

	ProgressionManager._set_defaults()

	# Establish legitimate prerequisite completions for Worlds 1 through 4
	for w in range(1, 5):
		ProgressionManager.unlock_world(w)
		for l in range(1, 7):
			var lvl_id := "w%d_l%02d" % [w, l]
			ProgressionManager.record_level_completion(lvl_id, 3, 40.0, ["reach_gate", "max_flips", "time_limit"])

	ProgressionManager.unlock_world(5)
	ProgressionManager.unlock_level("w5_l01")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = preload("res://resources/levels/world_5/level_01.tres")

	var game_scene := preload("res://scenes/game/game.tscn")
	var game = game_scene.instantiate()
	add_child(game)

	# Verify World 5 speed boundaries
	assert(GameManager.is_playing, "Game should be in PLAYING state")
	assert(GameManager.base_speed == 400.0, "Base speed should match World 5 Level 1 (400.0)")
	assert(GameManager.max_speed == 500.0, "Max speed should match World 5 Level 1 (500.0)")

	# Fast-forward to extraction distance (1050m)
	GameManager.score = int(GameManager.current_level_data.target_distance)
	game._process(0.016)
	assert(game._gate_spawned, "Extraction Gate must spawn at target_distance (1050m)")

	var gate: ExtractionGate = null
	for child in game.get_children():
		if child is ExtractionGate:
			gate = child
			break
	assert(gate != null, "ExtractionGate must be found")

	# Set metrics for victory (38s, 4 flips)
	game.objective_tracker.elapsed_time = 38.0
	game.objective_tracker.flip_count = 4

	# Trigger gate entry
	gate.gate_entered.emit()
	if game._is_cinematic_playing:
		await game.breakthrough_completed
	assert(GameManager.current_state == GameManager.State.VICTORY, "Must transition to VICTORY")
	assert(ProgressionManager.is_level_unlocked("w5_l02"), "Completing w5_l01 must unlock w5_l02")

	# Clean up game scene
	get_tree().paused = false
	GameManager.current_state = GameManager.State.READY
	game.queue_free()
	await get_tree().process_frame

	# Simulate completing World 5 levels up to penultimate level w5_l05
	ProgressionManager.record_level_completion("w5_l02", 3, 46.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w5_l03", 3, 50.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w5_l04", 3, 55.0, ["reach_gate", "max_flips", "time_limit"])
	ProgressionManager.record_level_completion("w5_l05", 3, 61.0, ["reach_gate", "max_flips", "time_limit"])
	assert(not ProgressionManager.is_campaign_completed(), "Campaign must not be complete before w5_l06")

	# Now launch and simulate the Finale: w5_l06 (THE FINAL CONVERGENCE)
	GameManager.current_level_data = preload("res://resources/levels/world_5/level_06.tres")
	game = game_scene.instantiate()
	add_child(game)

	assert(GameManager.base_speed == 450.0, "Finale base speed must be 450.0")
	assert(GameManager.max_speed == 680.0, "Finale max speed must be 680.0")

	# Fast-forward to extraction gate (2200m)
	GameManager.score = int(GameManager.current_level_data.target_distance)
	game._process(0.016)
	assert(game._gate_spawned, "Extraction Gate must spawn at 2200m")

	gate = null
	for child in game.get_children():
		if child is ExtractionGate:
			gate = child
			break
	assert(gate != null, "Finale Extraction Gate must be present")

	game.objective_tracker.elapsed_time = 72.0
	game.objective_tracker.flip_count = 12
	for _i in range(12):
		GameManager.collect_shard(1)

	# Enter gate
	gate.gate_entered.emit()
	if game._is_cinematic_playing:
		await game.breakthrough_completed
	assert(GameManager.current_state == GameManager.State.VICTORY, "Must transition to VICTORY on Finale")

	# Verify final campaign completion state in ProgressionManager
	assert(ProgressionManager.is_campaign_completed(), "Completing w5_l06 must mark campaign as completed")
	assert(ProgressionManager.is_world_completed(5), "World 5 must be marked completed")
	assert(ProgressionManager.is_final_campaign_level("w5_l06"), "w5_l06 must be recognized as final level")
	assert(ProgressionManager.get_next_level_id("w5_l06") == "", "Next level after w5_l06 must be empty")

	# Verify HUD campaign complete messaging
	var hud = game.get_node_or_null("HUD")
	if hud:
		assert(hud.victory_title.text == "CAMPAIGN COMPLETE", "Victory title must read CAMPAIGN COMPLETE")
		assert("REALITY RESTORED" in hud.victory_level_label.text, "Victory label must announce reality restored")
		assert(hud.victory_continue_button.text == "CAMPAIGN VICTORY", "Continue button must display CAMPAIGN VICTORY")

	# Clean up
	get_tree().paused = false
	GameManager.current_state = GameManager.State.READY
	game.queue_free()
	await get_tree().process_frame

	print("✓ Simulation 6: World 5 finale victory flow, HUD messaging, and campaign completion verified")



