extends Node

const ARTIFACT_DIR: String = "user://captures"

func _ready() -> void:
	if not DirAccess.dir_exists_absolute(ARTIFACT_DIR):
		DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	print("--- INTERACTIVE TEST & VISUAL CAPTURE: WORLD 3 CLOAKED RELICS ---")
	
	# Set level data and mode BEFORE instantiating game scene
	var l2_data: LevelData = load("res://resources/levels/world_3/level_02.tres")
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = l2_data
	PhaseManager.reset()

	# Load Game Scene
	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game = game_scene.instantiate()
	add_child(game)
	
	# =========================================================================
	# TEST 1 & CAPTURES 1-3: WORLD 3 LEVEL 2 (m = 680.0 Cloaked Hazard)
	# =========================================================================
	print("\n--- TEST 1: W3 L2 APPROACH & CAPTURES ---")
	
	# Spawn the curated cloaked hazard at m=680
	var spawner = game.get_node("ObstacleSpawner")
	var cloaked_event := {
		"cloaked": true,
		"m": 680.0,
		"phase": 1, # MAGENTA
		"surface": "floor"
	}
	spawner._spawn_curated_hazard(cloaked_event)
	
	# Run 2 frames
	for i in range(2):
		await get_tree().process_frame
		
	# Find the spawned obstacle
	var target_obs: Area2D = null
	for child in game.get_children():
		if child is Area2D and child.has_method("setup") and child.get("is_cloaked"):
			target_obs = child
			break
			
	assert(target_obs != null, "Target cloaked obstacle must be spawned")
	print("Spawned cloaked obstacle at X = ", target_obs.position.x)
	assert(target_obs.is_cloaked, "Must be cloaked")
	assert(not target_obs.is_revealed, "Must initially be unrevealed")
	
	# Step until obstacle reaches X = 950 (Distant Cloaked Relic - State A)
	while target_obs.position.x > 950.0:
		await get_tree().process_frame
		
	print("Capturing State A (Distant Cloak) at X = ", target_obs.position.x)
	var img1 = get_viewport().get_texture().get_image()
	if img1:
		img1.save_png(ARTIFACT_DIR + "/capture_1_distant_cloaked_relic.png")
		print("✓ Saved capture_1_distant_cloaked_relic.png")
		
	# Step until obstacle reaches X = 720 (Reveal Transition - State B)
	while target_obs.position.x > 720.0:
		await get_tree().process_frame
		
	print("Capturing State B (Reveal Transition) at X = ", target_obs.position.x)
	var img2 = get_viewport().get_texture().get_image()
	if img2:
		img2.save_png(ARTIFACT_DIR + "/capture_2_reveal_transition.png")
		print("✓ Saved capture_2_reveal_transition.png")
		
	# Step until obstacle reaches X = 500 (Fully Revealed - State C)
	while target_obs.position.x > 500.0:
		await get_tree().process_frame
		
	print("Capturing State C (Fully Revealed) at X = ", target_obs.position.x)
	var img3 = get_viewport().get_texture().get_image()
	if img3:
		img3.save_png(ARTIFACT_DIR + "/capture_3_fully_revealed_hazard.png")
		print("✓ Saved capture_3_fully_revealed_hazard.png")
		
	# =========================================================================
	# CAPTURE 4: WORLD 3 LEVEL 6 CONSECUTIVE HAZARD SEQUENCE
	# =========================================================================
	print("\n--- CAPTURE 4: W3 L6 CONSECUTIVE HAZARD SEQUENCE ---")
	game.queue_free()
	await get_tree().process_frame
	
	var l6_data: LevelData = load("res://resources/levels/world_3/level_06.tres")
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = l6_data
	PhaseManager.reset()
	
	game = game_scene.instantiate()
	add_child(game)
	spawner = game.get_node("ObstacleSpawner")
	
	# Preceding static hazard at m=1570 (Floor, MAGENTA)
	var h1: Area2D = spawner.obstacle_scene.instantiate()
	h1.position = Vector2(650.0, spawner.FLOOR_Y)
	h1.setup(PhaseManager.Phase.MAGENTA)
	game.add_child(h1)
	
	# Succeeding cloaked hazard at m=1650 (Floor, BLUE, cloaked)
	var h2: Area2D = spawner.obstacle_scene.instantiate()
	h2.position = Vector2(1050.0, spawner.FLOOR_Y)
	h2.setup(PhaseManager.Phase.BLUE, 0.0, 0.0, 0.6, true, 560.0)
	game.add_child(h2)
	
	for i in range(15):
		await get_tree().process_frame
		
	var img4 = get_viewport().get_texture().get_image()
	if img4:
		img4.save_png(ARTIFACT_DIR + "/capture_4_w3_l06_consecutive_sequence.png")
		print("✓ Saved capture_4_w3_l06_consecutive_sequence.png")

	print("\n--- ALL CAPTURES COMPLETE ---")
	get_tree().quit(0)
