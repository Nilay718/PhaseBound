extends Node

const ARTIFACT_DIR: String = "user://captures"

func _ready() -> void:
	if not DirAccess.dir_exists_absolute(ARTIFACT_DIR):
		DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	print("================================================================================")
	print("PHASEBOUND SUB-MILESTONE 5.4: DYNAMIC TRANSITION CAPTURE & FPS BENCHMARK")
	print("================================================================================")

	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	var shard_scene: PackedScene = preload("res://scenes/collectibles/energy_shard.tscn")
	var obstacle_scene: PackedScene = preload("res://scenes/obstacles/obstacle.tscn")

	# Initial warm up: 45 frames
	for i in range(45):
		await get_tree().process_frame

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.game_speed = 340.0

	var player = game.get_node_or_null("Player")
	if player:
		player.position = Vector2(180.0, 660.0)
		player.gravity_direction = 1
		player.velocity = Vector2.ZERO
		if "is_invulnerable" in player:
			player.is_invulnerable = true
		player.collision_layer = 0
		player.collision_mask = 0

	# Setup background/foreground hazards and shards
	var shard1: EnergyShard = shard_scene.instantiate()
	shard1.position = Vector2(480.0, 610.0)
	shard1.setup(PhaseManager.Phase.BLUE, 1)
	game.add_child(shard1)

	var shard2: EnergyShard = shard_scene.instantiate()
	shard2.position = Vector2(580.0, 610.0)
	shard2.setup(PhaseManager.Phase.BLUE, 1)
	game.add_child(shard2)

	var obs_blue: Area2D = obstacle_scene.instantiate()
	obs_blue.position = Vector2(740.0, 650.0)
	obs_blue.setup(PhaseManager.Phase.BLUE)
	game.add_child(obs_blue)

	var obs_ghost: Area2D = obstacle_scene.instantiate()
	obs_ghost.position = Vector2(960.0, 70.0)
	obs_ghost.scale.y = -1.0
	obs_ghost.setup(PhaseManager.Phase.MAGENTA)
	game.add_child(obs_ghost)

	# ==========================================================================
	# 1. TRANSITION 1 -> 2: NEON CITY TO REACTOR ZONE
	# ==========================================================================
	print("\n--- Capturing Transition: World 1 -> World 2 ---")
	EnvironmentManager.set_world(1)
	GameManager.current_state = GameManager.State.PLAYING
	shard1.position = Vector2(480.0, 610.0)
	shard2.position = Vector2(580.0, 610.0)
	obs_blue.position = Vector2(740.0, 650.0)
	obs_ghost.position = Vector2(960.0, 70.0)
	for i in range(20):
		await get_tree().process_frame

	EnvironmentManager.transition_to_world(2, 1.4)
	# Advance ~35 frames (approx 0.6s into 1.4s transition = near midpoint)
	for i in range(35):
		await get_tree().process_frame

	var img_t12: Image = get_viewport().get_texture().get_image()
	if img_t12:
		img_t12.save_png("res://transition_w1_to_w2.png")
		img_t12.save_png(ARTIFACT_DIR + "/transition_w1_to_w2.png")
		print("✓ Captured: transition_w1_to_w2.png (1280x720)")

	# Wait for transition 1 -> 2 to complete
	while EnvironmentManager.is_transitioning:
		await get_tree().process_frame
	for i in range(15):
		await get_tree().process_frame

	# ==========================================================================
	# 2. TRANSITION 2 -> 3: REACTOR ZONE TO THE LOST SECTOR
	# ==========================================================================
	print("\n--- Capturing Transition: World 2 -> World 3 ---")
	GameManager.current_state = GameManager.State.PLAYING
	shard1.position = Vector2(480.0, 610.0)
	shard2.position = Vector2(580.0, 610.0)
	obs_blue.position = Vector2(740.0, 650.0)
	obs_ghost.position = Vector2(960.0, 70.0)
	EnvironmentManager.transition_to_world(3, 1.4)
	# Advance ~35 frames
	for i in range(35):
		await get_tree().process_frame

	var img_t23: Image = get_viewport().get_texture().get_image()
	if img_t23:
		img_t23.save_png("res://transition_w2_to_w3.png")
		img_t23.save_png(ARTIFACT_DIR + "/transition_w2_to_w3.png")
		print("✓ Captured: transition_w2_to_w3.png (1280x720)")

	while EnvironmentManager.is_transitioning:
		await get_tree().process_frame
	for i in range(15):
		await get_tree().process_frame

	# ==========================================================================
	# 3. TRANSITION 3 -> 4: THE LOST SECTOR TO VOID DIMENSION
	# ==========================================================================
	print("\n--- Capturing Transition: World 3 -> World 4 ---")
	GameManager.current_state = GameManager.State.PLAYING
	shard1.position = Vector2(480.0, 610.0)
	shard2.position = Vector2(580.0, 610.0)
	obs_blue.position = Vector2(740.0, 650.0)
	obs_ghost.position = Vector2(960.0, 70.0)
	EnvironmentManager.transition_to_world(4, 1.4)
	# Advance ~35 frames
	for i in range(35):
		await get_tree().process_frame

	var img_t34: Image = get_viewport().get_texture().get_image()
	if img_t34:
		img_t34.save_png("res://transition_w3_to_w4.png")
		img_t34.save_png(ARTIFACT_DIR + "/transition_w3_to_w4.png")
		print("✓ Captured: transition_w3_to_w4.png (1280x720)")

	while EnvironmentManager.is_transitioning:
		await get_tree().process_frame
	for i in range(15):
		await get_tree().process_frame

	# ==========================================================================
	# 4. TRANSITION 4 -> 5: VOID DIMENSION TO CORE CHAMBER
	# ==========================================================================
	print("\n--- Capturing Transition: World 4 -> World 5 ---")
	GameManager.current_state = GameManager.State.PLAYING
	shard1.position = Vector2(480.0, 610.0)
	shard2.position = Vector2(580.0, 610.0)
	obs_blue.position = Vector2(740.0, 650.0)
	obs_ghost.position = Vector2(960.0, 70.0)
	EnvironmentManager.transition_to_world(5, 1.4)
	# Advance ~35 frames
	for i in range(35):
		await get_tree().process_frame

	var img_t45: Image = get_viewport().get_texture().get_image()
	if img_t45:
		img_t45.save_png("res://transition_w4_to_w5.png")
		img_t45.save_png(ARTIFACT_DIR + "/transition_w4_to_w5.png")
		print("✓ Captured: transition_w4_to_w5.png (1280x720)")

	while EnvironmentManager.is_transitioning:
		await get_tree().process_frame
	for i in range(15):
		await get_tree().process_frame

	# ==========================================================================
	# 5. BENCHMARK TRANSITION FPS UNDER HEAVY LOAD (120 frames during 2.0s transition)
	# ==========================================================================
	print("\n--- Benchmarking Transition FPS Under Active Parallax & Particle Blend ---")
	EnvironmentManager.set_world(1)
	for i in range(25):
		await get_tree().process_frame

	var transition_fps_samples: Array[float] = []
	EnvironmentManager.transition_to_world(2, 2.5)

	for i in range(120):
		await get_tree().process_frame
		transition_fps_samples.append(Engine.get_frames_per_second())

	var min_fps: float = 9999.0
	var max_fps: float = 0.0
	var sum_fps: float = 0.0
	for s in transition_fps_samples:
		sum_fps += s
		if s < min_fps:
			min_fps = s
		if s > max_fps:
			max_fps = s
	var avg_transition_fps: float = sum_fps / float(transition_fps_samples.size())

	print("Active Crossfade Transition FPS: Avg = %.1f, Min = %.1f, Max = %.1f (120 frames at 1280x720 GL Compatibility)" % [
		avg_transition_fps, min_fps, max_fps
	])

	print("\nAll transition captures and benchmark measurements completed successfully!")
	get_tree().quit(0)
