extends Node

const ARTIFACT_DIR: String = "user://captures"


func _ready() -> void:
	if not DirAccess.dir_exists_absolute(ARTIFACT_DIR):
		DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	print("--- BEGINNING MISSION OBJECTIVE HUD GAMEPLAY SCREENSHOT CAPTURE ---")

	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	var l2_data: LevelData = load("res://resources/levels/world_2/level_02.tres")
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = l2_data
	EnvironmentManager.set_world(2)

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.game_speed = 480.0
	GameManager.un_slowed_speed = 480.0
	PhaseManager.current_phase = PhaseManager.Phase.BLUE

	var hud = game.get_node_or_null("HUD")
	if hud:
		var mission_hud = hud.get_node_or_null("MissionObjectiveHUD")
		if mission_hud:
			mission_hud.setup_level(l2_data)

	# Simulate a few flips and shard pickups to show live dynamic counters
	GameManager.is_playing = true
	GameManager.run_shards = 2
	GameManager.shards_collected_updated.emit(2)

	# Trigger 3 phase flips
	PhaseManager.phase_changed.emit(PhaseManager.Phase.MAGENTA)
	PhaseManager.phase_changed.emit(PhaseManager.Phase.BLUE)
	PhaseManager.phase_changed.emit(PhaseManager.Phase.MAGENTA)

	# Stabilize rendering
	for i in range(25):
		await get_tree().process_frame

	var img: Image = get_viewport().get_texture().get_image()
	if img:
		img.save_png(ARTIFACT_DIR + "/qa_mission_objective_hud.png")
		print("✓ Captured: qa_mission_objective_hud.png")

	print("--- MISSION OBJECTIVE HUD CAPTURE COMPLETED SUCCESSFULLY ---")
	get_tree().quit(0)
