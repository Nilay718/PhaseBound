extends Node

func _ready() -> void:
	print("\n--- RUNNING INTERACTIVE GAMEPLAY VERIFICATION (F2.2 TESTS 4 & 5) ---")
	
	# Load Game Scene
	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var l4_data: LevelData = load("res://resources/levels/world_3/level_04.tres")
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = l4_data
	PhaseManager.reset() # BLUE
	
	var game = game_scene.instantiate()
	add_child(game)
	var player: CharacterBody2D = game.get_node("Player")
	assert(player != null, "Player must exist in game scene")
	
	for i in range(5):
		await get_tree().process_frame
		
	# =========================================================================
	# TEST 4A: Grounded Input flips phase and launches gravity flip
	# =========================================================================
	print("Running Test 4A: Grounded phase-flip execution...")
	assert(player.is_on_floor(), "Player must initially be grounded on floor")
	assert(PhaseManager.current_phase == PhaseManager.Phase.BLUE, "Initial phase must be Blue")
	
	# Execute grounded phase flip
	player.phase_flip()
	assert(PhaseManager.current_phase == PhaseManager.Phase.MAGENTA, "Phase must flip immediately to Magenta on grounded input")
	assert(player.gravity_direction == -1, "Gravity direction must invert to ceiling (-1)")
	assert(player.velocity.y < 0, "Velocity must be directed upward toward ceiling")
	
	for f in range(5):
		await get_tree().physics_frame
		print("Frame ", f, " Y=", player.position.y, " vy=", player.velocity.y, " on_floor=", player.is_on_floor(), " on_ceiling=", player.is_on_ceiling())
	
	assert(not player.is_on_floor(), "Player must now be airborne in flight")
	print("✓ Test 4A: Grounded phase flip verified")
	
	# =========================================================================
	# TEST 4B: Airborne Input is discarded and not buffered
	# =========================================================================
	print("Running Test 4B: Airborne input discarded...")
	# While airborne: attempt another phase flip input
	player.phase_flip() # force=false
	assert(PhaseManager.current_phase == PhaseManager.Phase.MAGENTA, "Airborne input must be discarded; phase remains Magenta")
	assert(player.gravity_direction == -1, "Gravity direction remains -1")
	
	# Wait until player lands on ceiling (~35 frames at 60Hz)
	while not player.is_on_floor():
		await get_tree().process_frame
		
	assert(player.position.y <= 70.0, "Player must land on ceiling")
	assert(PhaseManager.current_phase == PhaseManager.Phase.MAGENTA, "Upon landing, discarded airborne input must NOT trigger a buffered flip")
	print("✓ Test 4B: Airborne input discard & zero buffering verified")
	
	# =========================================================================
	# TEST 4C: Cloaked Hazard does not alter collision geometry or lethality
	# =========================================================================
	print("Running Test 4C: Cloaked hazard collision invariants...")
	var spawner = game.get_node("ObstacleSpawner")
	var cloaked_obs: Area2D = spawner.obstacle_scene.instantiate()
	cloaked_obs.position = Vector2(800.0, spawner.FLOOR_Y)
	cloaked_obs.setup(PhaseManager.Phase.BLUE, 0.0, 0.0, 0.6, true, 560.0)
	game.add_child(cloaked_obs)
	
	# Check collision polygon shape
	var col_poly: CollisionPolygon2D = cloaked_obs.get_node("CollisionPolygon2D")
	assert(col_poly != null, "CollisionPolygon2D must exist")
	var expected_poly := [Vector2(0, -30), Vector2(16, 30), Vector2(-16, 30)]
	for p_idx in range(3):
		assert(col_poly.polygon[p_idx] == expected_poly[p_idx], "Collision polygon points must be strictly preserved")
		
	# Reveal obstacle and verify collision polygon remains strictly preserved
	cloaked_obs.reveal()
	for p_idx in range(3):
		assert(col_poly.polygon[p_idx] == expected_poly[p_idx], "Post-reveal collision polygon must remain strictly preserved")
	cloaked_obs.queue_free()
	print("✓ Test 4C: Collision geometry invariance verified")
	
	# =========================================================================
	# TEST 5: Pause and Resume during Reveal Transition
	# =========================================================================
	print("Running Test 5: Pause / resume during reveal transition...")
	var pause_obs: Area2D = spawner.obstacle_scene.instantiate()
	pause_obs.position = Vector2(750.0, spawner.FLOOR_Y) # Triggered reveal (dist = 530 <= 560)
	pause_obs.setup(PhaseManager.Phase.MAGENTA, 0.0, 0.0, 0.6, true, 560.0)
	game.add_child(pause_obs)
	
	# Step 2 physics frames to trigger reveal and start transition
	for i in range(5):
		await get_tree().physics_frame
		print("Frame ", i, " is_revealed=", pause_obs.is_revealed, " pos.x=", pause_obs.position.x, " is_playing=", GameManager.is_playing, " cur_state=", GameManager.current_state)
		
	assert(pause_obs.is_revealed, "Obstacle must be revealed")
	var x_at_pause = pause_obs.position.x
	var color_at_pause = pause_obs.visual.color
	
	# PAUSE
	GameManager.current_state = GameManager.State.PAUSED
	for i in range(30): # 0.5s elapsed wall time
		await get_tree().physics_frame
		
	assert(pause_obs.position.x == x_at_pause, "Obstacle X position must freeze while paused")
	assert(pause_obs.visual.color == color_at_pause, "Visual color must not jump while paused")
	assert(pause_obs.is_revealed, "Reveal state must remain locked while paused")
	
	# RESUME
	GameManager.current_state = GameManager.State.PLAYING
	for i in range(15):
		await get_tree().physics_frame
		
	assert(pause_obs.position.x < x_at_pause, "Obstacle must resume smooth leftward translation after unpause")
	assert(pause_obs.visual.color == PhaseManager.phase_colors[PhaseManager.Phase.MAGENTA], "Phase color must settle at Magenta")
	pause_obs.queue_free()
	print("✓ Test 5: Pause / resume during transition verified")

	print("\n--- ALL INTERACTIVE GAMEPLAY TESTS (TESTS 4 & 5) PASSED CLEANLY! ---")
	get_tree().quit(0)
