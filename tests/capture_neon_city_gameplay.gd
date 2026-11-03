extends Node

const ARTIFACT_DIR: String = "user://captures"

func _ready() -> void:
	if not DirAccess.dir_exists_absolute(ARTIFACT_DIR):
		DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	print("Starting Neon City high-resolution gameplay capture...")

	# Ensure EnvironmentManager is on World 1 (Neon City)
	EnvironmentManager.set_world(1)

	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	# 1. Capture Blue Phase Gameplay
	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.game_speed = 340.0

	# Spawn Blue Shards & Blue Hazard in foreground
	var shard_scene: PackedScene = preload("res://scenes/collectibles/energy_shard.tscn")
	var shard1: EnergyShard = shard_scene.instantiate()
	shard1.position = Vector2(480.0, 610.0)
	shard1.setup(PhaseManager.Phase.BLUE, 1)
	game.add_child(shard1)

	var shard2: EnergyShard = shard_scene.instantiate()
	shard2.position = Vector2(580.0, 610.0)
	shard2.setup(PhaseManager.Phase.BLUE, 1)
	game.add_child(shard2)

	var obstacle_scene: PackedScene = preload("res://scenes/obstacles/obstacle.tscn")
	var obs_blue: Area2D = obstacle_scene.instantiate()
	obs_blue.position = Vector2(740.0, 650.0)
	obs_blue.setup(PhaseManager.Phase.BLUE)
	game.add_child(obs_blue)

	var obs_ghost_mag: Area2D = obstacle_scene.instantiate()
	obs_ghost_mag.position = Vector2(960.0, 70.0)
	obs_ghost_mag.scale.y = -1.0
	obs_ghost_mag.setup(PhaseManager.Phase.MAGENTA)
	game.add_child(obs_ghost_mag)

	# Run simulation frames to let particles, parallax, and drones settle
	for i in range(45):
		await get_tree().process_frame

	var img_blue: Image = get_viewport().get_texture().get_image()
	if img_blue:
		img_blue.save_png("res://neon_city_blue_gameplay.png")
		img_blue.save_png(ARTIFACT_DIR + "/neon_city_blue_gameplay.png")
		print("✓ Captured: neon_city_blue_gameplay.png (1280x720)")

	# 2. Transition to Magenta Phase Gameplay
	var player = game.get_node_or_null("Player")
	if player:
		# Flip to ceiling
		player.gravity_direction = -1
		player.position.y = 80.0
		player.velocity.y = 0.0

	# Properly trigger phase toggle so HUD and managers update
	if PhaseManager.current_phase == PhaseManager.Phase.BLUE:
		PhaseManager.toggle_phase()

	# Reposition elements for Magenta phase composition
	shard1.position = Vector2(520.0, 110.0)
	shard1.setup(PhaseManager.Phase.MAGENTA, 1)

	shard2.position = Vector2(620.0, 110.0)
	shard2.setup(PhaseManager.Phase.MAGENTA, 1)

	obs_blue.position = Vector2(920.0, 650.0)
	obs_blue.setup(PhaseManager.Phase.BLUE) # now ghost on floor

	obs_ghost_mag.position = Vector2(760.0, 70.0)
	obs_ghost_mag.setup(PhaseManager.Phase.MAGENTA) # now solid on ceiling

	# Scroll background a bit to show the "TWO REALITIES ONE YOU" billboard
	var skyline = game.get_node_or_null("Background/ParallaxSkyline")
	if skyline:
		skyline.scroll(1200.0, 1.0)

	for i in range(45):
		await get_tree().process_frame

	var img_magenta: Image = get_viewport().get_texture().get_image()
	if img_magenta:
		img_magenta.save_png("res://neon_city_magenta_gameplay.png")
		img_magenta.save_png(ARTIFACT_DIR + "/neon_city_magenta_gameplay.png")
		print("✓ Captured: neon_city_magenta_gameplay.png (1280x720)")

	print("Gameplay capture complete!")
	get_tree().quit(0)
