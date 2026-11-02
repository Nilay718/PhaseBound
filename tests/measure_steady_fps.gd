extends Node

func _ready() -> void:
	print("Measuring steady-state runtime FPS across all 5 PHASEBOUND worlds...")

	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.game_speed = 340.0

	# Initial warm up: 60 frames
	for i in range(60):
		await get_tree().process_frame

	for wid in range(1, 6):
		EnvironmentManager.set_world(wid)
		var theme: WorldThemeData = EnvironmentManager.get_theme(wid)

		# Allow 25 frames for asset settling
		for i in range(25):
			await get_tree().process_frame

		var samples: Array[float] = []
		for i in range(120):
			await get_tree().process_frame
			samples.append(Engine.get_frames_per_second())

		var min_fps: float = 9999.0
		var max_fps: float = 0.0
		var sum_fps: float = 0.0
		for s in samples:
			sum_fps += s
			if s < min_fps:
				min_fps = s
			if s > max_fps:
				max_fps = s
		var avg_fps: float = sum_fps / float(samples.size())

		print("World %d (%s): Avg FPS = %.1f, Min FPS = %.1f, Max FPS = %.1f (120 frames at 1280x720 GL Compatibility)" % [
			wid, theme.world_name, avg_fps, min_fps, max_fps
		])

	get_tree().quit(0)
