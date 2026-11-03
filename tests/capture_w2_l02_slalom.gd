extends Node

const ARTIFACT_DIR: String = "user://captures"


func _ready() -> void:
	if not DirAccess.dir_exists_absolute(ARTIFACT_DIR):
		DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	print("--- BEGINNING WORLD 2 PROTOTYPE SCREENSHOT CAPTURE ---")

	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	var l2_data: LevelData = load("res://resources/levels/world_2/level_02.tres")
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = l2_data
	EnvironmentManager.set_world(2)

	# Setup World 2 Resonator 1 Encounter:
	# Gate 1 at 520m: Both Floor & Ceiling = Blue (Floor blocked, Ceiling safe for Magenta runner)
	# Gate 2 at 548m: Both Floor & Ceiling = Magenta (Floor safe for Blue runner, Ceiling blocked)
	PhaseManager.current_phase = PhaseManager.Phase.MAGENTA
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.game_speed = 480.0
	GameManager.un_slowed_speed = 480.0

	var player = game.get_node_or_null("Player")
	var spawner = game.get_node_or_null("ObstacleSpawner")
	var obstacle_scene: PackedScene = preload("res://scenes/obstacles/obstacle.tscn")

	# Position player on ceiling approaching Gate 1 in Magenta phase (safe through Blue ghost)
	if player:
		player.gravity_direction = -1
		player.position = Vector2(260.0, 72.0)
		player.velocity = Vector2.ZERO

	# Resonator 1 Gate 1: Floor Blue, Ceiling Blue (Floor lethal, Ceiling ghost for Magenta runner)
	var r1_g1_floor: Area2D = obstacle_scene.instantiate()
	r1_g1_floor.position = Vector2(560.0, spawner.FLOOR_Y)
	r1_g1_floor.setup(PhaseManager.Phase.BLUE, 2.0, 0.0, 0.6)
	game.add_child(r1_g1_floor)

	var r1_g1_ceil: Area2D = obstacle_scene.instantiate()
	r1_g1_ceil.position = Vector2(560.0, spawner.CEILING_Y)
	r1_g1_ceil.scale.y = -1.0
	r1_g1_ceil.setup(PhaseManager.Phase.BLUE, 2.0, 0.0, 0.6)
	game.add_child(r1_g1_ceil)

	# Resonator 1 Gate 2: Floor Magenta, Ceiling Magenta (Floor ghost for Blue runner, Ceiling lethal)
	var r1_g2_floor: Area2D = obstacle_scene.instantiate()
	r1_g2_floor.position = Vector2(1120.0, spawner.FLOOR_Y)
	r1_g2_floor.setup(PhaseManager.Phase.MAGENTA, 2.0, 0.0, 0.6)
	game.add_child(r1_g2_floor)

	var r1_g2_ceil: Area2D = obstacle_scene.instantiate()
	r1_g2_ceil.position = Vector2(1120.0, spawner.CEILING_Y)
	r1_g2_ceil.scale.y = -1.0
	r1_g2_ceil.setup(PhaseManager.Phase.MAGENTA, 2.0, 0.0, 0.6)
	game.add_child(r1_g2_ceil)

	# Run 25 frames to let shaders, reactor glow, and particles stabilize
	for i in range(25):
		await get_tree().process_frame

	var img_entry: Image = get_viewport().get_texture().get_image()
	if img_entry:
		img_entry.save_png(ARTIFACT_DIR + "/qa_w2_l02_resonator1_entry.png")
		print("✓ Captured: qa_w2_l02_resonator1_entry.png")

	# Now capture mid-flight slalom transition (player flipping from ceiling to floor, phase switches to Blue)
	if player:
		PhaseManager.current_phase = PhaseManager.Phase.BLUE
		player.gravity_direction = 1
		player.position = Vector2(380.0, 360.0)
		player.velocity = Vector2(0.0, 994.28)

	for i in range(15):
		await get_tree().process_frame

	var img_midair: Image = get_viewport().get_texture().get_image()
	if img_midair:
		img_midair.save_png(ARTIFACT_DIR + "/qa_w2_l02_resonator_slalom_midair.png")
		print("✓ Captured: qa_w2_l02_resonator_slalom_midair.png")

	print("--- PROTOTYPE SCREENSHOT CAPTURES COMPLETED SUCCESSFULLY ---")
	get_tree().quit(0)

