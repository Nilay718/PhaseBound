extends Node

const ARTIFACT_DIR: String = "user://captures"

var _fps_samples: Array[float] = []

func _ready() -> void:
	if not DirAccess.dir_exists_absolute(ARTIFACT_DIR):
		DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	print("Starting World 4 (Void Dimension) and World 5 (Core Chamber) gameplay capture & FPS measurement...")

	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	var shard_scene: PackedScene = preload("res://scenes/collectibles/energy_shard.tscn")
	var obstacle_scene: PackedScene = preload("res://scenes/obstacles/obstacle.tscn")

	# Initial warm up: 45 frames
	for i in range(45):
		await get_tree().process_frame

	# ==========================================================================
	# 1. CAPTURE WORLD 4: VOID DIMENSION
	# ==========================================================================
	print("\n--- Capturing World 4: Void Dimension ---")
	EnvironmentManager.set_world(4)

	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.game_speed = 340.0

	var player = game.get_node_or_null("Player")
	if player:
		player.position = Vector2(180.0, 660.0)
		player.gravity_direction = 1
		player.velocity = Vector2.ZERO

	# Foreground Collectibles & Hazards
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

	var obs_ghost_mag: Area2D = obstacle_scene.instantiate()
	obs_ghost_mag.position = Vector2(960.0, 70.0)
	obs_ghost_mag.scale.y = -1.0
	obs_ghost_mag.setup(PhaseManager.Phase.MAGENTA)
	game.add_child(obs_ghost_mag)

	# Frame floating islands and radiant vertical energy beam
	var skyline = game.get_node_or_null("Background/ParallaxSkyline")
	if skyline:
		skyline.scroll(600.0, 1.0)

	# Measure FPS over 60 simulation frames
	_fps_samples.clear()
	for i in range(60):
		await get_tree().process_frame
		_fps_samples.append(Engine.get_frames_per_second())

	var avg_fps_w4: float = 0.0
	for f in _fps_samples:
		avg_fps_w4 += f
	avg_fps_w4 /= float(_fps_samples.size())
	print("Measured World 4 Runtime Performance: %.1f FPS (average over 60 frames)" % avg_fps_w4)

	var img_w4_blue: Image = get_viewport().get_texture().get_image()
	if img_w4_blue:
		img_w4_blue.save_png("res://void_dimension_blue_gameplay.png")
		img_w4_blue.save_png(ARTIFACT_DIR + "/void_dimension_blue_gameplay.png")
		print("✓ Captured: void_dimension_blue_gameplay.png (1280x720)")

	# Magenta Phase Setup (Showcasing Swirling Event-Horizon Vortex)
	if player:
		player.gravity_direction = -1
		player.position = Vector2(180.0, 80.0)
		player.velocity = Vector2.ZERO

	if PhaseManager.current_phase == PhaseManager.Phase.BLUE:
		PhaseManager.toggle_phase()

	shard1.position = Vector2(520.0, 110.0)
	shard1.setup(PhaseManager.Phase.MAGENTA, 1)

	shard2.position = Vector2(620.0, 110.0)
	shard2.setup(PhaseManager.Phase.MAGENTA, 1)

	obs_blue.position = Vector2(920.0, 650.0)
	obs_blue.setup(PhaseManager.Phase.BLUE)

	obs_ghost_mag.position = Vector2(760.0, 70.0)
	obs_ghost_mag.setup(PhaseManager.Phase.MAGENTA)

	# Scroll to frame the Event-Horizon Vortex prominently
	if skyline:
		skyline.scroll(1200.0, 1.0)

	for i in range(45):
		await get_tree().process_frame

	var img_w4_mag: Image = get_viewport().get_texture().get_image()
	if img_w4_mag:
		img_w4_mag.save_png("res://void_dimension_magenta_gameplay.png")
		img_w4_mag.save_png(ARTIFACT_DIR + "/void_dimension_magenta_gameplay.png")
		print("✓ Captured: void_dimension_magenta_gameplay.png (1280x720)")

	# ==========================================================================
	# 2. CAPTURE WORLD 5: CORE CHAMBER
	# ==========================================================================
	print("\n--- Capturing World 5: Core Chamber ---")
	EnvironmentManager.set_world(5)

	# Return to Blue Phase
	if PhaseManager.current_phase == PhaseManager.Phase.MAGENTA:
		PhaseManager.toggle_phase()

	if player:
		player.gravity_direction = 1
		player.position = Vector2(180.0, 660.0)
		player.velocity = Vector2.ZERO

	shard1.position = Vector2(480.0, 610.0)
	shard1.setup(PhaseManager.Phase.BLUE, 1)

	shard2.position = Vector2(580.0, 610.0)
	shard2.setup(PhaseManager.Phase.BLUE, 1)

	obs_blue.position = Vector2(740.0, 650.0)
	obs_blue.setup(PhaseManager.Phase.BLUE)

	obs_ghost_mag.position = Vector2(960.0, 70.0)
	obs_ghost_mag.setup(PhaseManager.Phase.MAGENTA)

	# Frame the colossal Phase Engine directly in center
	if skyline:
		skyline.scroll(750.0, 1.0)

	# Measure FPS over 60 simulation frames
	_fps_samples.clear()
	for i in range(60):
		await get_tree().process_frame
		_fps_samples.append(Engine.get_frames_per_second())

	var avg_fps_w5: float = 0.0
	for f in _fps_samples:
		avg_fps_w5 += f
	avg_fps_w5 /= float(_fps_samples.size())
	print("Measured World 5 Runtime Performance: %.1f FPS (average over 60 frames)" % avg_fps_w5)

	var img_w5_blue: Image = get_viewport().get_texture().get_image()
	if img_w5_blue:
		img_w5_blue.save_png("res://core_chamber_blue_gameplay.png")
		img_w5_blue.save_png(ARTIFACT_DIR + "/core_chamber_blue_gameplay.png")
		print("✓ Captured: core_chamber_blue_gameplay.png (1280x720)")

	# Magenta Phase Setup (Showcasing Magenta Convergence & Pulsing Core)
	if player:
		player.gravity_direction = -1
		player.position = Vector2(180.0, 80.0)
		player.velocity = Vector2.ZERO

	if PhaseManager.current_phase == PhaseManager.Phase.BLUE:
		PhaseManager.toggle_phase()

	shard1.position = Vector2(520.0, 110.0)
	shard1.setup(PhaseManager.Phase.MAGENTA, 1)

	shard2.position = Vector2(620.0, 110.0)
	shard2.setup(PhaseManager.Phase.MAGENTA, 1)

	obs_blue.position = Vector2(920.0, 650.0)
	obs_blue.setup(PhaseManager.Phase.BLUE)

	obs_ghost_mag.position = Vector2(760.0, 70.0)
	obs_ghost_mag.setup(PhaseManager.Phase.MAGENTA)

	for i in range(45):
		await get_tree().process_frame

	var img_w5_mag: Image = get_viewport().get_texture().get_image()
	if img_w5_mag:
		img_w5_mag.save_png("res://core_chamber_magenta_gameplay.png")
		img_w5_mag.save_png(ARTIFACT_DIR + "/core_chamber_magenta_gameplay.png")
		print("✓ Captured: core_chamber_magenta_gameplay.png (1280x720)")

	print("\nAll World 4 and World 5 gameplay captures and measurements completed successfully!")
	get_tree().quit(0)
