extends Node

func _ready() -> void:
	print("--- TESTING GRAVITY-FLIP INPUT BUFFERING ---")
	# Force isolated save sandbox so live development save is 100% untouched
	const SANDBOX_DIR: String = "user://test_sandbox/"
	const SANDBOX_SAVE: String = "user://test_sandbox/input_buffer_test.cfg"
	if not DirAccess.dir_exists_absolute(SANDBOX_DIR):
		DirAccess.make_dir_recursive_absolute(SANDBOX_DIR)
	ProgressionManager.set_custom_save_path(SANDBOX_SAVE)

	var game_scene = preload("res://scenes/game/game.tscn")
	var game = game_scene.instantiate()
	add_child(game)

	# Let game settle onto the floor
	for i in range(15):
		await get_tree().physics_frame

	var player = game.get_node("Player")
	assert(player != null, "Player node must exist")
	assert(player.is_on_floor(), "Player must start on the floor")
	print("Initial state: gravity=", player.gravity_direction, ", y=", player.position.y)

	var flip_event = InputEventAction.new()
	flip_event.action = "phase_flip"
	flip_event.pressed = true

	# --- TEST 1: Immediate Ground-based Flip ---
	print("Test 1: Immediate grounded flip...")
	player._unhandled_input(flip_event)
	assert(player.gravity_direction == -1, "Player must immediately flip to ceiling (-1)")
	assert(player._flip_buffer_timer == 0.0, "Buffer timer must be 0 after immediate grounded flip")
	print("✓ Immediate grounded flip succeeded. Phase toggled to: ", PhaseManager.current_phase)

	# --- TEST 2: Buffer Flip Shortly Before Landing ---
	print("Test 2: Input buffering shortly before landing...")
	# Let player take off from floor
	for f in range(5):
		await get_tree().physics_frame

	# Player is moving upward toward ceiling. Wait until player is close to ceiling (y < 160)
	while player.position.y > 160.0:
		await get_tree().physics_frame
		assert(not player.is_on_floor(), "Player should be airborne")

	# Press flip while still airborne, within buffer window of ceiling
	player._unhandled_input(flip_event)
	assert(player._flip_buffer_timer > 0.0, "Buffer timer must be set (>0) when flip requested airborne")
	assert(player.gravity_direction == -1, "Gravity must NOT change prematurely mid-air")

	# Wait for touchdown on ceiling
	while not player.is_on_floor():
		await get_tree().physics_frame

	# Give 1 physics frame for buffered execution on touchdown
	await get_tree().physics_frame

	# The buffered flip should have fired on landing, reversing gravity back to floor (1)
	assert(player.gravity_direction == 1, "Buffered flip must execute on landing, reversing gravity to 1")
	assert(player._flip_buffer_timer == 0.0, "Buffer timer must be consumed (0.0)")
	print("✓ Input buffer successfully executed on ceiling landing. Gravity reversed to: ", player.gravity_direction)

	# --- TEST 3: Buffer Consumed Only Once ---
	print("Test 3: Consumed only once...")
	# Player is now moving toward floor. Let player take off and land back on floor without any additional inputs
	for f in range(5):
		await get_tree().physics_frame
	while not player.is_on_floor():
		await get_tree().physics_frame
	for f in range(10):
		await get_tree().physics_frame
	assert(player.gravity_direction == 1, "Gravity must stay at 1 (not continuously flip)")
	assert(player._flip_buffer_timer == 0.0, "Buffer must remain 0")
	print("✓ Buffered input was consumed strictly once.")

	# --- TEST 4: Expired Buffer Does Not Flip ---
	print("Test 4: Expired buffer does not execute...")
	# Flip upward
	player._unhandled_input(flip_event)
	assert(player.gravity_direction == -1, "Player flipped upward")
	for f in range(3):
		await get_tree().physics_frame

	# Early mid-air tap right at start of flight (y around 550)
	player._unhandled_input(flip_event)
	assert(player._flip_buffer_timer > 0.0, "Buffer timer set")

	# Wait for buffer to expire (0.10s is 6 frames at 60Hz, wait 12 frames) while still airborne
	for f in range(12):
		await get_tree().physics_frame
	assert(player._flip_buffer_timer == 0.0, "Buffer timer must have expired to 0.0 before landing")

	# Wait until player reaches ceiling
	while not player.is_on_floor():
		await get_tree().physics_frame
	await get_tree().physics_frame

	# Because buffer expired, player should remain safely on ceiling (-1) without flipping back down
	assert(player.gravity_direction == -1, "Expired buffer must NOT flip player on landing")
	print("✓ Expired buffer did not trigger a flip.")

	# --- TEST 5: Death Clears Pending Buffer ---
	print("Test 5: Death clears pending buffer...")
	player._flip_buffer_timer = 0.08
	player.die()
	assert(player._flip_buffer_timer == 0.0, "Death must clear pending buffer timer")
	print("✓ Death successfully cleared input buffer.")

	# --- TEST 6: Pause Clears Pending Buffer ---
	print("Test 6: Pause clears pending buffer...")
	player.is_alive = true
	player._flip_buffer_timer = 0.08
	player.clear_input_buffer()
	assert(player._flip_buffer_timer == 0.0, "clear_input_buffer must clear pending buffer")
	print("✓ Pause / state reset successfully cleared input buffer.")

	print("\nALL GRAVITY-FLIP INPUT BUFFER TESTS PASSED!")
	game.queue_free()
	ProgressionManager.reset_save_path()
	get_tree().quit(0)
