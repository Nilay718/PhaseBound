extends Node

const ARTIFACT_DIR: String = "user://captures"


func _ready() -> void:
	if not DirAccess.dir_exists_absolute(ARTIFACT_DIR):
		DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	print("--- CAPTURING W3-L06 LEVEL START HUD SCREENSHOT ---")

	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	var w3_l06_data: LevelData = load("res://resources/levels/world_3/level_06.tres")
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = w3_l06_data
	EnvironmentManager.set_world(3)

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.game_speed = 400.0
	GameManager.un_slowed_speed = 400.0
	GameManager.is_playing = true
	GameManager.score = 0
	GameManager.run_shards = 0
	GameManager.physical_shards = 0
	PhaseManager.current_phase = PhaseManager.Phase.BLUE

	var hud = game.get_node_or_null("HUD")
	if hud:
		var mission_hud = hud.get_node_or_null("MissionObjectiveHUD")
		if mission_hud:
			mission_hud.setup_level(w3_l06_data)

	# Stabilize rendering frames
	for i in range(30):
		await get_tree().process_frame

	var img: Image = get_viewport().get_texture().get_image()
	if img:
		img.save_png(ARTIFACT_DIR + "/qa_w3_l06_hud_pending_level_start.png")
		print("✓ Captured: qa_w3_l06_hud_pending_level_start.png")

	print("--- W3-L06 CAPTURE COMPLETED SUCCESSFULLY ---")
	get_tree().quit(0)

