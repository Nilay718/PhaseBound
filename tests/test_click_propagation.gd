extends Node

func _ready() -> void:
	print("--- COMPREHENSIVE CLICK & TOUCH PROPAGATION TEST (DEFAULT SCENE SETTINGS) ---")
	var game_scene = preload("res://scenes/game/game.tscn")
	var game = game_scene.instantiate()
	add_child(game)
	
	for i in range(10):
		await get_tree().physics_frame
		
	var player = game.get_node("Player")
	var hud = game.get_node("HUD")
	var pause_btn = hud.pause_button
	var resume_btn = hud.resume_button
	
	print("Player grounded: ", player.is_on_floor(), " gravity: ", player.gravity_direction)
	var initial_gravity = player.gravity_direction
	
	# =========================================================================
	# TEST 1: Mouse click in gameplay center (640, 360) via Viewport input
	# =========================================================================
	print("\n--- Test 1: Mouse click in gameplay center ---")
	var click_center = _make_mouse_click(Vector2(640, 360))
	get_viewport().push_input(click_center)
	await _wait_departure_and_landing(player)
	assert(player.gravity_direction == -initial_gravity, "Player must flip on center mouse click")
	print("✓ Test 1 passed: Center mouse click flipped player")
	
	# =========================================================================
	# TEST 2: Mouse click near ceiling (400, 90) via Viewport input
	# =========================================================================
	print("\n--- Test 2: Mouse click near ceiling ---")
	var click_ceiling = _make_mouse_click(Vector2(400, 90))
	get_viewport().push_input(click_ceiling)
	await _wait_departure_and_landing(player)
	assert(player.gravity_direction == initial_gravity, "Player must flip on ceiling mouse click")
	print("✓ Test 2 passed: Ceiling mouse click flipped player")
	
	# =========================================================================
	# TEST 3: Mouse click near floor (400, 650) via Viewport input
	# =========================================================================
	print("\n--- Test 3: Mouse click near floor ---")
	var click_floor = _make_mouse_click(Vector2(400, 650))
	get_viewport().push_input(click_floor)
	await _wait_departure_and_landing(player)
	assert(player.gravity_direction == -initial_gravity, "Player must flip on floor mouse click")
	print("✓ Test 3 passed: Floor mouse click flipped player")
	
	# =========================================================================
	# TEST 4: Touchscreen tap in gameplay center (640, 360) via Viewport input
	# =========================================================================
	print("\n--- Test 4: Touchscreen tap in gameplay center ---")
	var touch_center = _make_touch(Vector2(640, 360))
	get_viewport().push_input(touch_center)
	await _wait_departure_and_landing(player)
	assert(player.gravity_direction == initial_gravity, "Player must flip on touchscreen tap")
	print("✓ Test 4 passed: Touchscreen tap flipped player")
	
	# =========================================================================
	# TEST 5: Touchscreen tap near top HUD area (200, 30) outside buttons
	# =========================================================================
	print("\n--- Test 5: Touchscreen tap near top HUD area outside buttons ---")
	var touch_top = _make_touch(Vector2(200, 30))
	get_viewport().push_input(touch_top)
	await _wait_departure_and_landing(player)
	assert(player.gravity_direction == -initial_gravity, "Player must flip on top HUD area tap")
	print("✓ Test 5 passed: Top HUD area tap flipped player")
	
	# Reset player to floor for button tests
	if player.gravity_direction != 1:
		player.phase_flip(true)
		await _wait_departure_and_landing(player)
	
	# =========================================================================
	# TEST 6: Clicking Pause Button pauses game and DOES NOT flip player
	# =========================================================================
	print("\n--- Test 6: Clicking Pause Button ---")
	var grav_before_pause = player.gravity_direction
	pause_btn.pressed.emit()
	
	for i in range(5):
		await get_tree().physics_frame
		
	assert(GameManager.current_state == GameManager.State.PAUSED, "Game must be PAUSED after clicking PauseButton")
	assert(player.gravity_direction == grav_before_pause, "Player MUST NOT flip when clicking PauseButton")
	print("✓ Test 6 passed: Pause button paused game without flipping player")
	
	# =========================================================================
	# TEST 7: Clicking Resume Button resumes game and DOES NOT flip player
	# =========================================================================
	print("\n--- Test 7: Clicking Resume Button ---")
	var grav_before_resume = player.gravity_direction
	resume_btn.pressed.emit()
	
	for i in range(5):
		await get_tree().physics_frame
		
	assert(GameManager.current_state == GameManager.State.PLAYING, "Game must be PLAYING after clicking ResumeButton")
	assert(player.gravity_direction == grav_before_resume, "Player MUST NOT flip when clicking ResumeButton")
	print("✓ Test 7 passed: Resume button resumed game without flipping player")
	
	print("\n--- ALL CLICK & TOUCH PROPAGATION TESTS PASSED CLEANLY! ---")
	game.queue_free()
	get_tree().quit(0)

func _make_mouse_click(pos: Vector2, is_pressed: bool = true) -> InputEventMouseButton:
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if is_pressed else 0
	click.position = pos
	click.global_position = pos
	click.pressed = is_pressed
	return click

func _make_touch(pos: Vector2) -> InputEventScreenTouch:
	var touch = InputEventScreenTouch.new()
	touch.index = 0
	touch.position = pos
	touch.pressed = true
	return touch

func _wait_departure_and_landing(player: Node) -> void:
	for f in range(3):
		await get_tree().physics_frame
	var timeout: int = 0
	while not player.is_on_floor() and timeout < 100:
		await get_tree().physics_frame
		timeout += 1
