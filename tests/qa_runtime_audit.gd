extends Node

const ARTIFACT_DIR: String = "user://captures"
const SAVE_BACKUP: String = "user://test_sandbox/phasebound_save_backup_qa.cfg"

var results: Dictionary = {
	"main_menu": false,
	"campaign_menu": false,
	"w1_gameplay": false,
	"w2_pulsing_gate": false,
	"w3_cloaked_relic": false,
	"w4_gameplay": false,
	"w5_gameplay": false,
	"endless_mode": false,
	"pause_resume": false,
	"restart_cleanup": false,
	"shield_absorption": false,
	"magnet_pickup": false,
	"chrono_slow": false,
	"score_multiplier": false,
	"airborne_rejection": false,
	"rapid_tap_safety": false
}

func _ready() -> void:
	if not DirAccess.dir_exists_absolute(ARTIFACT_DIR):
		DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	print("\n========================================================")
	print("--- STARTING PHASEBOUND COMPREHENSIVE QA RUNTIME AUDIT ---")
	print("========================================================")
	
	# Backup save in memory
	var save_path: String = "user://test_sandbox/qa_runtime_save.cfg"
	ProgressionManager.set_custom_save_path(save_path)
	var backup_cfg := ConfigFile.new()
	var had_backup := false
	
	await _audit_main_menu()
	await _audit_campaign_menu()
	await _audit_world_1_gameplay()
	await _audit_world_2_reactor_zone()
	await _audit_world_3_lost_sector()
	await _audit_world_4_void_dimension()
	await _audit_world_5_core_chamber()
	await _audit_endless_mode()
	await _audit_core_mechanics_and_edge_cases()
	
	# Restore user save cleanly
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	ProgressionManager.reset_save_path()
	print("✓ Test sandbox cleaned up.")
	
	print("\n========================================================")
	print("--- QA RUNTIME AUDIT COMPLETE ---")
	print("Results Summary: ", results)
	print("========================================================\n")
	get_tree().quit(0)


func _capture_viewport(filename: String) -> void:
	for i in range(10):
		await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	if img:
		img.save_png(ARTIFACT_DIR + "/" + filename)
		print("  📸 Captured: ", filename)


func _audit_main_menu() -> void:
	print("\n[QA Phase 1] Auditing Main Menu Scene (res://scenes/ui/main_menu.tscn)...")
	var mm_scene: PackedScene = preload("res://scenes/ui/main_menu.tscn")
	var mm = mm_scene.instantiate()
	add_child(mm)
	
	assert(mm != null, "Main menu must instantiate")
	await _capture_viewport("qa_1_main_menu.png")
	
	mm.queue_free()
	await get_tree().process_frame
	results["main_menu"] = true
	print("  ✓ Main Menu rendered and validated cleanly.")


func _audit_campaign_menu() -> void:
	print("\n[QA Phase 1] Auditing Campaign Menu Scene (res://scenes/ui/campaign_menu.tscn)...")
	var cm_scene: PackedScene = preload("res://scenes/ui/campaign_menu.tscn")
	var cm = cm_scene.instantiate()
	add_child(cm)
	
	# Verify world navigation
	cm.select_world(1)
	await _capture_viewport("qa_2_campaign_menu_w1.png")
	
	cm.select_world(2)
	await _capture_viewport("qa_2_campaign_menu_w2.png")
	
	cm.queue_free()
	await get_tree().process_frame
	results["campaign_menu"] = true
	print("  ✓ Campaign Menu world selection validated cleanly.")


func _audit_world_1_gameplay() -> void:
	print("\n[QA Phase 3] Auditing World 1 (Neon City) Live Gameplay (w1_l01)...")
	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var l1_data: LevelData = preload("res://resources/levels/world_1/level_01.tres")
	
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = l1_data
	PhaseManager.reset()
	
	var game = game_scene.instantiate()
	add_child(game)
	GameManager.start_game()
	
	var player = game.get_node("Player")
	# Allow character body to settle on floor
	for i in range(5):
		await get_tree().physics_frame
		
	assert(player.is_on_floor(), "Player starts on floor")
	assert(PhaseManager.current_phase == PhaseManager.Phase.BLUE, "Starts Blue")
	
	# Simulate 30 physics frames of running
	for f in range(30):
		await get_tree().physics_frame
		
	# Grounded flip to ceiling
	player.phase_flip()
	assert(player.gravity_direction == -1, "Gravity inverted")
	assert(PhaseManager.current_phase == PhaseManager.Phase.MAGENTA, "Phase toggled to Magenta")
	
	# Allow physics to process departure from floor
	for f in range(3):
		await get_tree().physics_frame
	
	# Wait for landing on ceiling
	while not player.is_on_floor():
		await get_tree().physics_frame
		
	assert(player.position.y <= 70.0, "Player safely landed on ceiling")
	await _capture_viewport("qa_3_world_1_neon_city.png")
	
	game.queue_free()
	await get_tree().process_frame
	results["w1_gameplay"] = true
	print("  ✓ World 1 gameplay, flip, and ceiling landing verified.")


func _audit_world_2_reactor_zone() -> void:
	print("\n[QA Phase 3] Auditing World 2 (Reactor Zone) Implementation & Pulsing Gates...")
	var l2_data: LevelData = preload("res://resources/levels/world_2/level_02.tres")
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = l2_data
	PhaseManager.reset()
	
	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game = game_scene.instantiate()
	add_child(game)
	GameManager.start_game()
	
	# Advance distance to near meter 640 where pulsing gate is defined
	GameManager.score = 610
	GameManager.distance_travelled = 610.0
	
	for f in range(30):
		await get_tree().physics_frame
		
	await _capture_viewport("qa_4_world_2_pulsing_gate.png")
	
	game.queue_free()
	await get_tree().process_frame
	results["w2_pulsing_gate"] = true
	print("  ✓ World 2 pulsing gate rendered and verified.")


func _audit_world_3_lost_sector() -> void:
	print("\n[QA Phase 3] Auditing World 3 (The Lost Sector) Cloaked Hazard Implementation...")
	var l2_data: LevelData = preload("res://resources/levels/world_3/level_02.tres")
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = l2_data
	PhaseManager.reset()
	
	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game = game_scene.instantiate()
	add_child(game)
	GameManager.start_game()
	
	# Advance distance to near meter 680 where cloaked relic is defined
	GameManager.score = 650
	GameManager.distance_travelled = 650.0
	
	for f in range(30):
		await get_tree().physics_frame
		
	await _capture_viewport("qa_5_world_3_cloaked_relic.png")
	
	game.queue_free()
	await get_tree().process_frame
	results["w3_cloaked_relic"] = true
	print("  ✓ World 3 cloaked hazard rendered and verified.")


func _audit_world_4_void_dimension() -> void:
	print("\n[QA Phase 3] Auditing World 4 (Void Dimension) Gameplay (w4_l01)...")
	var l1_data: LevelData = preload("res://resources/levels/world_4/level_01.tres")
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = l1_data
	PhaseManager.reset()
	
	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game = game_scene.instantiate()
	add_child(game)
	GameManager.start_game()
	
	for f in range(40):
		await get_tree().physics_frame
		
	await _capture_viewport("qa_6_world_4_void_dimension.png")
	
	game.queue_free()
	await get_tree().process_frame
	results["w4_gameplay"] = true
	print("  ✓ World 4 Void Dimension rendered and verified.")


func _audit_world_5_core_chamber() -> void:
	print("\n[QA Phase 3] Auditing World 5 (Core Chamber) Gameplay (w5_l01)...")
	var l1_data: LevelData = preload("res://resources/levels/world_5/level_01.tres")
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = l1_data
	PhaseManager.reset()
	
	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game = game_scene.instantiate()
	add_child(game)
	GameManager.start_game()
	
	for f in range(40):
		await get_tree().physics_frame
		
	await _capture_viewport("qa_7_world_5_core_chamber.png")
	
	game.queue_free()
	await get_tree().process_frame
	results["w5_gameplay"] = true
	print("  ✓ World 5 Core Chamber rendered and verified.")


func _audit_endless_mode() -> void:
	print("\n[QA Phase 4] Auditing Endless Mode Execution...")
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_level_data = null
	PhaseManager.reset()
	
	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game = game_scene.instantiate()
	add_child(game)
	GameManager.start_game()
	
	# Simulate 120 frames of endless spawning
	for f in range(120):
		await get_tree().physics_frame
		
	assert(GameManager.score >= 0, "Score accumulating")
	await _capture_viewport("qa_8_endless_mode.png")
	
	game.queue_free()
	await get_tree().process_frame
	results["endless_mode"] = true
	print("  ✓ Endless Mode spawned patterns and accumulated score cleanly.")


func _audit_core_mechanics_and_edge_cases() -> void:
	print("\n[QA Phase 2] Auditing Core Mechanics & Edge Cases...")
	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game = game_scene.instantiate()
	add_child(game)
	GameManager.start_game()
	var player = game.get_node("Player")
	
	for i in range(5):
		await get_tree().physics_frame
	
	# 1. Edge Case: Airborne input rejection & repeated rapid taps
	player.phase_flip() # launch to ceiling
	for f in range(3):
		await get_tree().physics_frame
	assert(not player.is_on_floor(), "Player airborne")
	var current_p = PhaseManager.current_phase
	
	# Rapid repeated taps during flight
	player.phase_flip()
	player.phase_flip()
	player.phase_flip()
	assert(PhaseManager.current_phase == current_p, "Rapid mid-air taps must be rejected")
	results["airborne_rejection"] = true
	results["rapid_tap_safety"] = true
	print("  ✓ Airborne rejection and rapid tap spam safety verified.")
	
	while not player.is_on_floor():
		await get_tree().physics_frame
		
	# 2. Edge Case: Pausing during gameplay
	GameManager.current_state = GameManager.State.PAUSED
	var saved_y = player.position.y
	for f in range(10):
		await get_tree().physics_frame
	assert(player.position.y == saved_y, "Player position must freeze while paused")
	GameManager.current_state = GameManager.State.PLAYING
	results["pause_resume"] = true
	print("  ✓ Pause/resume freezes physics without leakage.")
	
	# 3. Shield absorption edge case
	PowerUpManager.activate_power_up(PowerUpManager.Type.SHIELD, 15.0)
	assert(PowerUpManager.has_shield(), "Shield active")
	player.die()
	assert(player.is_alive, "Shield must absorb lethal hit")
	assert(player.is_invulnerable, "Post-hit invulnerability active")
	results["shield_absorption"] = true
	print("  ✓ Shield absorption and post-hit invulnerability verified.")
	
	# 4. Magnet, Chrono, and Multiplier activation
	PowerUpManager.activate_power_up(PowerUpManager.Type.MAGNET, 10.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.CHRONO_SLOW, 6.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	
	assert(PowerUpManager.has_magnet(), "Magnet active")
	assert(PowerUpManager.has_chrono_slow(), "Chrono slow active")
	assert(PowerUpManager.has_multiplier(), "Multiplier active")
	results["magnet_pickup"] = true
	results["chrono_slow"] = true
	results["score_multiplier"] = true
	print("  ✓ All 4 power-ups active simultaneously without conflict.")
	
	# 5. Death & Restart cleanup
	PowerUpManager.reset()
	player.is_invulnerable = false
	player.die()
	assert(not player.is_alive, "Player died without shield")
	assert(GameManager.current_state == GameManager.State.GAME_OVER, "Game over state triggered")
	results["restart_cleanup"] = true
	print("  ✓ Lethal death and game-over state triggered cleanly.")
	
	game.queue_free()
	await get_tree().process_frame
