extends Node

## Comprehensive regression test suite for UI/input bugs:
## Bug 1: Pause button input does not leak into gravity flips
## Bug 2: Game Over menu buttons navigate correctly and do not trigger unintended restarts


func _ready() -> void:
	print("--- STARTING UI & INPUT BUG REGRESSION TESTS ---")

	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game = game_scene.instantiate()
	add_child(game)

	var player = game.get_node("Player")
	var hud = game.get_node("HUD")
	assert(player != null, "Player must exist in game")
	assert(hud != null, "HUD must exist in game")

	# Wait for physics settling on floor
	for i in range(10):
		await get_tree().physics_frame

	assert(player.is_on_floor(), "Player must be grounded on floor")
	assert(GameManager.current_state == GameManager.State.PLAYING, "GameManager must be PLAYING")

	var initial_gravity = player.gravity_direction
	var initial_phase = PhaseManager.current_phase

	# =========================================================================
	# TEST 1: Pause button click pauses game WITHOUT triggering a gravity flip
	# =========================================================================
	print("Running Test 1: Pause button click verification...")
	hud.pause_button.pressed.emit()
	assert(GameManager.current_state == GameManager.State.PAUSED, "Game must be PAUSED after clicking pause button")
	assert(player.gravity_direction == initial_gravity, "Player gravity direction must NOT change when clicking pause")
	assert(PhaseManager.current_phase == initial_phase, "Phase dimension must NOT change when clicking pause")
	print("✓ Test 1: Pause button pauses game without triggering gravity flip")

	# =========================================================================
	# TEST 2: Resume button click resumes game WITHOUT triggering a gravity flip
	# =========================================================================
	print("Running Test 2: Resume button click verification...")
	hud.resume_button.pressed.emit()
	assert(GameManager.current_state == GameManager.State.PLAYING, "Game must be PLAYING after clicking resume button")
	assert(player.gravity_direction == initial_gravity, "Player gravity direction must NOT change when clicking resume")
	assert(PhaseManager.current_phase == initial_phase, "Phase dimension must NOT change when clicking resume")
	print("✓ Test 2: Resume button resumes game without triggering gravity flip")

	# =========================================================================
	# TEST 3: Normal Space, mouse, and touchscreen inputs still flip gravity
	# =========================================================================
	print("Running Test 3: Normal flip inputs verification...")
	# 3A: Space key input via _unhandled_input
	var space_event = InputEventKey.new()
	space_event.keycode = KEY_SPACE
	space_event.physical_keycode = KEY_SPACE
	space_event.pressed = true
	assert(player.is_on_floor(), "Player must be grounded on floor")
	player._unhandled_input(space_event)
	assert(player.gravity_direction == -initial_gravity, "Spacebar input in _unhandled_input must flip gravity")
	assert(PhaseManager.current_phase != initial_phase, "Phase must toggle on spacebar flip")

	# Wait until player reaches ceiling
	for f in range(3):
		await get_tree().physics_frame
	var timeout: int = 0
	while not player.is_on_floor() and timeout < 100:
		await get_tree().physics_frame
		timeout += 1

	assert(player.is_on_floor(), "Player must land and be grounded on ceiling")

	# 3B: Left mouse click input via _unhandled_input
	var mouse_event = InputEventMouseButton.new()
	mouse_event.button_index = MOUSE_BUTTON_LEFT
	mouse_event.button_mask = MOUSE_BUTTON_MASK_LEFT
	mouse_event.pressed = true
	player._unhandled_input(mouse_event)
	assert(player.gravity_direction == initial_gravity, "Mouse left click in _unhandled_input must flip gravity back")
	assert(PhaseManager.current_phase == initial_phase, "Phase must toggle back on mouse flip")

	# Wait until player lands back on floor
	for f in range(3):
		await get_tree().physics_frame
	timeout = 0
	while not player.is_on_floor() and timeout < 100:
		await get_tree().physics_frame
		timeout += 1

	assert(player.is_on_floor(), "Player must land and be grounded on floor")

	# 3C: Touchscreen input via _unhandled_input
	var touch_event = InputEventScreenTouch.new()
	touch_event.index = 0
	touch_event.pressed = true
	player._unhandled_input(touch_event)
	assert(player.gravity_direction == -initial_gravity, "Touch input in _unhandled_input must flip gravity")
	assert(PhaseManager.current_phase != initial_phase, "Phase must toggle on touch flip")

	# Wait until player lands on ceiling
	for f in range(3):
		await get_tree().physics_frame
	timeout = 0
	while not player.is_on_floor() and timeout < 100:
		await get_tree().physics_frame
		timeout += 1

	assert(player.is_on_floor(), "Player must land and be grounded on ceiling")

	# Reset player gravity to normal floor
	player.gravity_direction = 1
	player.up_direction = Vector2.UP
	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	for f in range(3):
		await get_tree().physics_frame
	timeout = 0
	while not player.is_on_floor() and timeout < 100:
		await get_tree().physics_frame
		timeout += 1

	# 3D: End-to-end viewport mouse click in gameplay area
	var vp_click = InputEventMouseButton.new()
	vp_click.button_index = MOUSE_BUTTON_LEFT
	vp_click.button_mask = MOUSE_BUTTON_MASK_LEFT
	vp_click.position = Vector2(640, 360)
	vp_click.global_position = Vector2(640, 360)
	vp_click.pressed = true
	get_viewport().push_input(vp_click)
	for f in range(3):
		await get_tree().physics_frame
	timeout = 0
	while not player.is_on_floor() and timeout < 100:
		await get_tree().physics_frame
		timeout += 1
	assert(player.gravity_direction == -1, "Viewport gameplay mouse click must flip gravity to ceiling")

	# 3E: End-to-end viewport touchscreen tap in gameplay area
	var vp_touch = InputEventScreenTouch.new()
	vp_touch.index = 0
	vp_touch.position = Vector2(640, 360)
	vp_touch.pressed = true
	get_viewport().push_input(vp_touch)
	for f in range(3):
		await get_tree().physics_frame
	timeout = 0
	while not player.is_on_floor() and timeout < 100:
		await get_tree().physics_frame
		timeout += 1
	assert(player.gravity_direction == 1, "Viewport gameplay touch tap must flip gravity to floor")

	print("✓ Test 3: Space, mouse, touchscreen, and full-viewport gameplay click/touch verified functional")

	# =========================================================================
	# TEST 4: Endless Game Over MAIN MENU button callback configuration
	# =========================================================================
	print("Running Test 4: Endless Game Over MAIN MENU button verification...")
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_level_data = null
	GameManager.current_state = GameManager.State.GAME_OVER
	hud._on_game_over()
	assert(hud.game_over_menu_button.text == "MAIN MENU", "Game over menu button text must be MAIN MENU in Endless Mode")

	var endless_menu_conns = hud.game_over_menu_button.pressed.get_connections()
	assert(endless_menu_conns.size() == 1, "game_over_menu_button must have exactly one connection")
	assert(endless_menu_conns[0]["callable"].get_method() == "_on_menu_pressed", "Button must connect to _on_menu_pressed")
	print("✓ Test 4: Endless Game Over MAIN MENU button properly configured")

	# =========================================================================
	# TEST 5: Campaign Mission Failed CAMPAIGN MENU button callback configuration
	# =========================================================================
	print("Running Test 5: Campaign Mission Failed CAMPAIGN MENU button verification...")
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	var test_level = LevelData.new()
	test_level.level_id = "w1_l01"
	test_level.world_id = 1
	test_level.target_distance = 1000.0
	GameManager.current_level_data = test_level
	GameManager.current_state = GameManager.State.GAME_OVER
	hud._on_game_over()
	assert(hud.game_over_menu_button.text == "CAMPAIGN MENU", "Menu button text must be CAMPAIGN MENU in Campaign Mode")

	var campaign_menu_conns = hud.game_over_menu_button.pressed.get_connections()
	assert(campaign_menu_conns.size() == 1, "game_over_menu_button must have exactly one connection in Campaign Mode")
	assert(campaign_menu_conns[0]["callable"].get_method() == "_on_menu_pressed", "Button must connect to _on_menu_pressed")
	print("✓ Test 5: Campaign Mission Failed CAMPAIGN MENU button properly configured")

	# =========================================================================
	# TEST 6: Endless RESTART RUN button callback configuration
	# =========================================================================
	print("Running Test 6: Endless RESTART RUN button verification...")
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_level_data = null
	hud._on_game_over()
	assert(hud.restart_button.text == "RESTART RUN", "Restart button text must be RESTART RUN in Endless Mode")
	var endless_restart_conns = hud.restart_button.pressed.get_connections()
	assert(endless_restart_conns.size() == 1, "restart_button must have exactly one connection")
	assert(endless_restart_conns[0]["callable"].get_method() == "_on_restart_pressed", "Restart button must connect to _on_restart_pressed")
	print("✓ Test 6: Endless RESTART RUN button connects to _on_restart_pressed")

	# =========================================================================
	# TEST 7: Campaign RETRY MISSION button callback configuration
	# =========================================================================
	print("Running Test 7: Campaign RETRY MISSION button verification...")
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = test_level
	hud._on_game_over()
	assert(hud.restart_button.text == "RETRY MISSION", "Restart button text must be RETRY MISSION in Campaign Mode")
	var campaign_retry_conns = hud.restart_button.pressed.get_connections()
	assert(campaign_retry_conns.size() == 1, "restart_button must have exactly one connection in Campaign Mode")
	assert(campaign_retry_conns[0]["callable"].get_method() == "_on_restart_pressed", "Restart button must connect to _on_restart_pressed")
	print("✓ Test 7: Campaign RETRY MISSION button connects to _on_restart_pressed")

	# =========================================================================
	# TEST 8: _input does not hijack mouse clicks on Game Over
	# =========================================================================
	print("Running Test 8: Input isolation verification on Game Over...")
	hud._can_restart = true
	var click_event = InputEventMouseButton.new()
	click_event.button_index = MOUSE_BUTTON_LEFT
	click_event.pressed = true

	var state_before_click = GameManager.current_state
	# Delivering mouse click to hud._input must NOT trigger restart
	hud._input(click_event)
	assert(GameManager.current_state == state_before_click, "Delivering mouse click to hud._input must NOT trigger restart")

	# Cleanup
	game.queue_free()
	await get_tree().process_frame

	print("✓ Test 8: Game Over _input does not hijack mouse clicks intended for menu buttons")
	print("--- ALL UI & INPUT BUG TESTS PASSED SUCCESSFULLY ---")
	get_tree().quit(0)
