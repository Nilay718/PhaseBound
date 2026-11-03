extends Node

const ARTIFACT_DIR: String = "user://captures"


func _ready() -> void:
	if not DirAccess.dir_exists_absolute(ARTIFACT_DIR):
		DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	print("Starting Gate Breakthrough visual capture...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = preload("res://resources/levels/world_1/level_01.tres")

	var game_scene := preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	# Full cinematic duration
	game.cinematic_duration_multiplier = 1.0

	# Spawn gate
	GameManager.score = 800
	game._process(0.016)

	var gate: ExtractionGate = game._spawned_gate
	if not gate:
		print("ERROR: Spawned gate is null")
		get_tree().quit(1)
		return

	# Position gate just in front of player for immediate approach capture
	gate.global_position = Vector2(360.0, 360.0)

	# Wait a few frames for visual rendering
	for i in range(10):
		await get_tree().process_frame

	_capture("capture_1_gate_approaching.png")

	# Trigger gate entry
	gate.gate_entered.emit()

	# Wait for Phase 1 impact & Phase 2 fracture
	await get_tree().create_timer(0.35).timeout
	_capture("capture_2_impact_and_fracture.png")

	# Wait for Phase 3 shatter & dash
	await get_tree().create_timer(0.35).timeout
	_capture("capture_3_shatter_and_dash.png")

	# Wait for completion
	await game.breakthrough_completed
	print("✓ Gate breakthrough visual capture finished cleanly.")
	get_tree().quit(0)


func _capture(filename: String) -> void:
	var vp: Viewport = get_viewport()
	if vp:
		var img: Image = vp.get_texture().get_image()
		if img and not img.is_empty():
			var path := ARTIFACT_DIR + "/" + filename
			var err := img.save_png(path)
			if err == OK:
				print("✓ Successfully saved: %s" % filename)
			else:
				print("Failed to save: %s (err %d)" % [filename, err])
		else:
			print("Viewport image empty for: %s" % filename)

