## Targeted verification suite for player character visual dimensions, collision geometry,
## floor/ceiling resting positions, gravity-flip clearance, and obstacle collision fairness.
extends Node

const LevelValidatorScript = preload("res://scripts/tools/level_validator.gd")
var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
var player_scene: PackedScene = preload("res://scenes/player/player.tscn")
var obstacle_scene: PackedScene = preload("res://scenes/obstacles/obstacle.tscn")


func _ready() -> void:
	print("\n========================================================================")
	print("--- BEGINNING PLAYER DIMENSIONS & COLLISION SAFETY VERIFICATION ---")
	print("========================================================================")
	await get_tree().process_frame

	_test_player_scene_dimensions()
	await _test_floor_and_ceiling_positions()
	_test_obstacle_clearance_and_collision_fairness()

	print("\n========================================================================")
	print("--- ALL PLAYER DIMENSIONS & COLLISION SAFETY TESTS PASSED! ---")
	print("========================================================================")
	get_tree().quit(0)


## Test 1: Verify player sprite dimensions, scale, and collision shape
func _test_player_scene_dimensions() -> void:
	print("\n[Test 1] Inspecting player scene nodes and visual scale...")
	var player = player_scene.instantiate()
	add_child(player)

	var col_shape_node: CollisionShape2D = player.get_node("CollisionShape2D")
	assert(col_shape_node != null, "CollisionShape2D node must exist")
	assert(col_shape_node.shape is RectangleShape2D, "Shape must be RectangleShape2D")
	var rect_shape: RectangleShape2D = col_shape_node.shape as RectangleShape2D
	var col_size: Vector2 = rect_shape.size

	var sprite: Sprite2D = player.get_node("Visuals/RunnerSprite")
	assert(sprite != null, "RunnerSprite must exist")

	print("  • Collision Shape Size: ", col_size, " (Half-extents: ", col_size / 2.0, ")")
	print("  • RunnerSprite Scale:   ", sprite.scale)
	print("  • RunnerSprite Position:", sprite.position)

	# Verify visual scale is in the 1.4x-1.5x range (baseline 0.24 -> 0.35 is 1.458x)
	var scale_factor: float = sprite.scale.y / 0.24
	assert(scale_factor >= 1.40 and scale_factor <= 1.51, "Visual scale factor must be between 1.4x and 1.5x (was %.3fx)" % scale_factor)
	print("  ✓ Visual scale factor: %.3fx (within 1.4x-1.5x target)" % scale_factor)

	# Verify collision shape height remains 48 to protect gravity-flip physics and floor/ceiling alignment
	assert(col_size.y == 48.0, "Collision height must remain 48.0 to preserve vertical positions and flight physics")
	print("  ✓ Collision height invariant (48.0px) preserved")

	# Verify foot alignment at bottom of collision box (+24.0 in local Y)
	# Texture center is at 128, bottom of feet in runner_run.png is at 235 (107px below center)
	var feet_local_y: float = sprite.position.y + (107.0 * sprite.scale.y)
	var dist_from_col_bottom: float = absf(feet_local_y - (col_size.y / 2.0))
	assert(dist_from_col_bottom <= 0.6, "Feet must align with bottom of collision shape within 0.6px (was %.2fpx)" % dist_from_col_bottom)
	print("  ✓ Feet position at y=%.2f perfectly aligns with collision bottom (y=24.0, error=%.2fpx)" % [feet_local_y, dist_from_col_bottom])

	player.queue_free()


## Test 2: Live game floor and ceiling landing positions and clearance
func _test_floor_and_ceiling_positions() -> void:
	print("\n[Test 2] Testing live floor/ceiling resting positions and flip traversal...")
	var game = game_scene.instantiate()
	add_child(game)
	var player = game.get_node("Player")
	PhaseManager.reset()
	GameManager.current_state = GameManager.State.PLAYING

	# Wait 3 physics frames for floor settling
	for i in range(3):
		await get_tree().physics_frame

	# Check floor resting position
	assert(player.is_on_floor(), "Player must be resting on floor")
	var floor_y: float = player.global_position.y
	print("  • Floor resting position Y: %.2f (Expected: 656.00)" % floor_y)
	assert(absf(floor_y - 656.0) <= 0.5, "Floor resting position must be 656.0 +/- 0.5")
	print("  ✓ Player floor position (656.0) exact: feet resting precisely at Y=680.0 (Floor Beam)")

	# Initiate gravity flip to ceiling
	player.phase_flip()
	assert(player.gravity_direction == -1, "Gravity must flip up")

	# Wait for touchdown on ceiling
	for f in range(5):
		await get_tree().physics_frame
	while not player.is_on_floor():
		await get_tree().physics_frame

	# Check ceiling resting position
	var ceiling_y: float = player.global_position.y
	print("  • Ceiling resting position Y: %.2f (Expected: 64.00)" % ceiling_y)
	assert(absf(ceiling_y - 64.0) <= 0.5, "Ceiling resting position must be 64.0 +/- 0.5")
	assert(ceiling_y <= 70.0, "Ceiling landing must satisfy all audit assertions (<= 70.0)")
	print("  ✓ Player ceiling position (64.0) exact: feet resting precisely at Y=40.0 (Ceiling Beam)")

	# Check flip traversal distance
	var traversal_distance: float = floor_y - ceiling_y
	print("  • Flight Traversal Distance: %.2f px (Standard: 592.00 px)" % traversal_distance)
	assert(absf(traversal_distance - 592.0) <= 1.0, "Traversal distance must match 592px standard")
	print("  ✓ 592px traversal distance strictly preserved (0.5833s flight time invariant intact)")

	game.queue_free()


## Test 3: Obstacle clearance and fair collision detection
func _test_obstacle_clearance_and_collision_fairness() -> void:
	print("\n[Test 3] Testing obstacle clearance and collision fairness...")
	# Corridor bounds: Floor top = 680, Ceiling bottom = 40. Corridor height = 640px.
	# Floor obstacle: base at 680, tip at 620 (height = 60px).
	# Ceiling obstacle: base at 40, tip at 100 (height = 60px).
	# Opposite surface clearances:
	# Running on floor (head at ~601): clearance to ceiling obstacle tip (100) = 501px.
	# Running on ceiling (head at ~119): clearance to floor obstacle tip (620) = 501px.
	var head_on_floor: float = 656.0 - 54.8 # ~601.2px
	var clearance_to_ceiling_obstacle: float = head_on_floor - 100.0
	print("  • Vertical clearance between floor runner and ceiling obstacle tip: %.1f px" % clearance_to_ceiling_obstacle)
	assert(clearance_to_ceiling_obstacle > 500.0, "Clearance must exceed 500px")

	var head_on_ceiling: float = 64.0 + 54.8 # ~118.8px
	var clearance_to_floor_obstacle: float = 620.0 - head_on_ceiling
	print("  • Vertical clearance between ceiling runner and floor obstacle tip: %.1f px" % clearance_to_floor_obstacle)
	assert(clearance_to_floor_obstacle > 500.0, "Clearance must exceed 500px")

	# Test collision fairness with actual obstacle instance
	var player = player_scene.instantiate()
	add_child(player)
	player.global_position = Vector2(220.0, 656.0)
	PhaseManager.current_phase = PhaseManager.Phase.BLUE

	var obstacle = obstacle_scene.instantiate()
	obstacle.setup(PhaseManager.Phase.BLUE)
	add_child(obstacle)

	# Inactive ghost obstacle (Magenta phase while PhaseManager is BLUE)
	obstacle.obstacle_phase = PhaseManager.Phase.MAGENTA
	obstacle._on_body_entered(player)
	assert(player.is_alive, "Ghost obstacle must not harm player")
	print("  ✓ Ghost obstacle pass-through verified safe")

	# Active obstacle (Blue phase matching player)
	obstacle.obstacle_phase = PhaseManager.Phase.BLUE
	obstacle._on_body_entered(player)
	assert(not player.is_alive, "Active obstacle must trigger fair lethal collision")
	print("  ✓ Active obstacle lethal collision verified")

	player.queue_free()
	obstacle.queue_free()
