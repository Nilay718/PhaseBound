extends Node

func _ready() -> void:
	print("--- TESTING DOUBLE FLIP PREVENTION LOGIC ---")
	var game_scene = preload("res://scenes/game/game.tscn")
	var game = game_scene.instantiate()
	add_child(game)
	
	for i in range(10):
		await get_tree().physics_frame
		
	var player = game.get_node("Player")
	print("Initial gravity: ", player.gravity_direction, " phase: ", PhaseManager.current_phase)
	
	var mouse_event = InputEventMouseButton.new()
	mouse_event.button_index = MOUSE_BUTTON_LEFT
	mouse_event.pressed = true
	
	var touch_event = InputEventScreenTouch.new()
	touch_event.index = 0
	touch_event.pressed = true
	
	# Simulate Godot dispatching both mouse and emulated touch event in same frame
	player._unhandled_input(mouse_event)
	player._unhandled_input(touch_event)
	
	print("Gravity immediately after both events: ", player.gravity_direction)
	print("Phase immediately after both events: ", PhaseManager.current_phase)
	
	assert(player.gravity_direction == -1, "Player must have flipped up to ceiling (-1), NOT double-flipped!")
	assert(PhaseManager.current_phase == PhaseManager.Phase.MAGENTA, "Phase must be MAGENTA, NOT double-toggled back to Blue!")
	
	# Wait for physics to carry player to ceiling
	for f in range(3):
		await get_tree().physics_frame
	while not player.is_on_floor():
		await get_tree().physics_frame
		
	assert(player.position.y <= 120.0, "Player must be safely landed on ceiling")
	print("✓ Double-flip prevented: Player launched cleanly and landed on ceiling at y=", player.position.y)
	
	game.queue_free()
	get_tree().quit(0)
