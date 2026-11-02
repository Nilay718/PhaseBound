## Automated verification test for PhaseBound core mechanics.
extends Node


func _ready() -> void:
	print("--- BEGINNING PHASEBOUND AUTOMATED VERIFICATION ---")

	# Test 1: Autoloads and initial state
	assert(PhaseManager.current_phase == PhaseManager.Phase.BLUE, "Initial phase must be BLUE")
	print("✓ Test 1: Initial phase is BLUE")

	# Test 2: PhaseManager toggling
	PhaseManager.toggle_phase()
	assert(PhaseManager.current_phase == PhaseManager.Phase.MAGENTA, "Toggled phase must be MAGENTA")
	PhaseManager.toggle_phase()
	assert(PhaseManager.current_phase == PhaseManager.Phase.BLUE, "Toggled back must be BLUE")
	print("✓ Test 2: PhaseManager toggling works both ways")

	# Test 3: Load Player Scene and verify Phase Flip
	var player_scene: PackedScene = load("res://scenes/player/player.tscn")
	var player = player_scene.instantiate()
	add_child(player)
	GameManager.start_game()

	assert(player.gravity_direction == 1, "Initial gravity direction must be 1 (down)")
	assert(player.is_alive, "Player must start alive")

	# Test 3a: Grounded check verification - ungrounded flip is rejected
	assert(!player.is_on_floor(), "Player in empty test node is not grounded")
	player.phase_flip(false)
	assert(player.gravity_direction == 1, "Mid-air ungrounded flip must be rejected")
	assert(PhaseManager.current_phase == PhaseManager.Phase.BLUE, "Phase must remain BLUE when ungrounded flip is rejected")
	print("✓ Test 3a: Mid-air flip prevention verified")

	# Test 3b: Authorized flip reverses gravity and toggles phase
	player.phase_flip(true)
	assert(player.gravity_direction == -1, "After flip, gravity must be -1 (up)")
	assert(PhaseManager.current_phase == PhaseManager.Phase.MAGENTA, "After flip, phase must be MAGENTA")
	print("✓ Test 3b: Player Phase Flip correctly reverses gravity and flips dimension")

	# Test 4: Obstacle Phase Awareness
	var obstacle_scene: PackedScene = load("res://scenes/obstacles/obstacle.tscn")
	var blue_obstacle = obstacle_scene.instantiate()
	blue_obstacle.setup(PhaseManager.Phase.BLUE)
	add_child(blue_obstacle)

	# Active phase is currently MAGENTA, so blue obstacle should be inactive (ghost)
	assert(blue_obstacle.obstacle_phase == PhaseManager.Phase.BLUE, "Obstacle phase must be BLUE")
	# Simulate collision with inactive obstacle
	blue_obstacle._on_body_entered(player)
	assert(player.is_alive, "Player must NOT die from inactive ghost obstacle!")
	print("✓ Test 4: Inactive ghost obstacle does NOT kill player")

	# Test 5: Active Obstacle Lethality
	var magenta_obstacle = obstacle_scene.instantiate()
	magenta_obstacle.setup(PhaseManager.Phase.MAGENTA)
	add_child(magenta_obstacle)

	# Active phase is MAGENTA, so magenta obstacle is solid and lethal
	magenta_obstacle._on_body_entered(player)
	assert(!player.is_alive, "Player MUST die from active obstacle!")
	assert(GameManager.current_state == GameManager.State.GAME_OVER, "GameManager must be in GAME_OVER state")
	print("✓ Test 5: Active obstacle successfully triggers player death and Game Over")

	print("--- ALL CORE MECHANICS TESTS PASSED SUCCESSFULLY! ---")
	get_tree().quit(0)
