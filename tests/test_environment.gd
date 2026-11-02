## Comprehensive automated test suite for Sub-Milestone 5.1:
## Modular Environment Architecture & World 1 (Neon City) Visual Overhaul.
## Tests:
## 1. EnvironmentManager autoload singleton existence and API
## 2. WorldThemeData resource schema and Neon City configuration
## 3. Dynamic world theme registration and fallback handling
## 4. Campaign level world_id synchronization on run start
## 5. ParallaxSkyline modular theme loading and layer instantiation
## 6. Far & Mid skyline parallax scroll calculation and chunk wrap-around
## 7. Near transit drones pooling, movement, and wrap-around
## 8. Non-colliding decorative invariant (zero collision shapes in environment)
## 9. Player physics invariants preserved (gravity 1800, impulse 600)
## 10. Pause freeze behavior on parallax and transit layers
extends Node

var skyline_scene: PackedScene = preload("res://scenes/environment/parallax_skyline.tscn")
var player_scene: PackedScene = preload("res://scenes/player/player.tscn")


func _ready() -> void:
	print("\n=== BEGINNING SUB-MILESTONE 5.1 ENVIRONMENT VERIFICATION ===")
	await get_tree().process_frame

	_test_environment_manager_singleton()
	_test_world_theme_data_neon_city()
	_test_theme_registration_and_fallback()
	_test_campaign_level_world_sync()
	_test_parallax_skyline_instantiation()
	_test_parallax_scrolling_and_wrap()
	_test_transit_drones_movement_and_wrap()
	_test_environment_non_colliding_invariant()
	_test_player_physics_invariants()
	_test_pause_freeze_behavior()

	print("\n=== ALL SUB-MILESTONE 5.1 ENVIRONMENT TESTS PASSED! ===")
	get_tree().quit(0)


## Test 1: EnvironmentManager autoload singleton registration and interface.
func _test_environment_manager_singleton() -> void:
	print("Running Test 1: EnvironmentManager singleton & API...")

	assert(EnvironmentManager != null, "EnvironmentManager autoload singleton must exist")
	assert(EnvironmentManager.current_world_id == 1, "Default world ID must be 1 (Neon City)")
	assert(EnvironmentManager.current_theme != null, "Default world theme must not be null")
	assert(EnvironmentManager.current_theme.world_id == 1, "Current theme world_id must be 1")

	print("✓ Test 1: EnvironmentManager singleton & API verified")


## Test 2: WorldThemeData resource schema and Neon City parameters.
func _test_world_theme_data_neon_city() -> void:
	print("Running Test 2: WorldThemeData schema & Neon City configuration...")

	var theme: WorldThemeData = EnvironmentManager.get_theme(1)
	assert(theme != null, "World 1 theme must exist")
	assert(theme.world_id == 1, "Theme world_id must be 1")
	assert(theme.world_name == "NEON CITY", "Theme world_name must be 'NEON CITY'")
	assert(theme.far_parallax_speed > 0.0 and theme.far_parallax_speed < theme.mid_parallax_speed, "Far speed must be less than mid speed")
	assert(theme.has_holographic_billboards == true, "Neon City must have holographic billboards")
	assert(theme.has_transit_drones == true, "Neon City must have flying transit drones")
	assert(theme.billboard_texts.has("PHASE FORWARD"), "Billboards must include 'PHASE FORWARD'")
	assert(theme.billboard_texts.has("TWO REALITIES ONE YOU"), "Billboards must include 'TWO REALITIES ONE YOU'")

	print("✓ Test 2: WorldThemeData schema & Neon City configuration verified")


## Test 3: World theme registration and missing theme fallback.
func _test_theme_registration_and_fallback() -> void:
	print("Running Test 3: Theme registration & fallback handling...")

	var custom_theme := WorldThemeData.new()
	custom_theme.world_id = 99
	custom_theme.world_name = "TEST ZONE"
	EnvironmentManager.register_theme(custom_theme)

	var retrieved: WorldThemeData = EnvironmentManager.get_theme(99)
	assert(retrieved.world_id == 99, "Retrieved theme must match registered world_id 99")

	# Unknown world ID must fall back safely to World 1
	var fallback: WorldThemeData = EnvironmentManager.get_theme(999)
	assert(fallback != null and fallback.world_id == 1, "Unknown world_id must fall back to World 1")

	# Reset back to World 1
	EnvironmentManager.set_world(1)
	assert(EnvironmentManager.current_world_id == 1, "Reset to world 1 must restore current_world_id to 1")

	print("✓ Test 3: Theme registration & fallback handling verified")


## Test 4: Campaign level world_id synchronization on run start.
func _test_campaign_level_world_sync() -> void:
	print("Running Test 4: Campaign level world_id sync...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	var test_level := LevelData.new()
	test_level.world_id = 1
	test_level.target_distance = 600.0
	GameManager.current_level_data = test_level

	# Trigger run start hook
	EnvironmentManager._on_game_started()
	assert(EnvironmentManager.current_world_id == 1, "EnvironmentManager must synchronize to level world_id (1)")

	print("✓ Test 4: Campaign level world_id sync verified")


## Test 5: ParallaxSkyline modular theme loading and layer instantiation.
func _test_parallax_skyline_instantiation() -> void:
	print("Running Test 5: ParallaxSkyline scene hierarchy & layers...")

	var skyline: Node2D = skyline_scene.instantiate()
	add_child(skyline)

	assert(skyline.far_chunk_a != null and skyline.far_chunk_b != null, "Far skyline chunks A and B must exist")
	assert(skyline.mid_chunk_a != null and skyline.mid_chunk_b != null, "Mid skyline chunks A and B must exist")
	assert(skyline.near_transit_layer != null, "Near transit layer must exist")
	assert(skyline.ambient_particles != null, "Ambient particles must exist")

	# Verify chunks contain instantiated building polygons
	assert(skyline.far_chunk_a.get_child_count() > 0, "Far chunk A must have building children")
	assert(skyline.mid_chunk_a.get_child_count() > 0, "Mid chunk A must have building children")

	skyline.queue_free()
	print("✓ Test 5: ParallaxSkyline scene hierarchy & layers verified")


## Test 6: Parallax scrolling and chunk wrap-around.
func _test_parallax_scrolling_and_wrap() -> void:
	print("Running Test 6: Parallax scrolling & wrap-around math...")

	var skyline: Node2D = skyline_scene.instantiate()
	add_child(skyline)

	var initial_far_a: float = skyline.far_chunk_a.position.x
	var initial_mid_a: float = skyline.mid_chunk_a.position.x

	# Scroll 1 second at speed 400.0 px/s
	skyline.scroll(400.0, 1.0)

	var expected_far_move: float = 400.0 * skyline.current_theme.far_parallax_speed # 32.0
	var expected_mid_move: float = 400.0 * skyline.current_theme.mid_parallax_speed # 88.0

	assert(abs(skyline.far_chunk_a.position.x - (initial_far_a - expected_far_move)) < 0.01, "Far chunk A must scroll at far_parallax_speed")
	assert(abs(skyline.mid_chunk_a.position.x - (initial_mid_a - expected_mid_move)) < 0.01, "Mid chunk A must scroll at mid_parallax_speed")

	# Test wrap-around: force position beyond -CHUNK_WIDTH (-1920.0)
	skyline.far_chunk_a.position.x = -1930.0
	skyline.far_chunk_b.position.x = 0.0
	skyline.scroll(100.0, 0.1) # Triggers wrap check

	assert(skyline.far_chunk_a.position.x >= 0.0, "Far chunk A must wrap around behind Chunk B when reaching -CHUNK_WIDTH")

	skyline.queue_free()
	print("✓ Test 6: Parallax scrolling & wrap-around math verified")


## Test 7: Near transit drones movement and wrap-around.
func _test_transit_drones_movement_and_wrap() -> void:
	print("Running Test 7: Transit drones movement & wrap...")

	var skyline: Node2D = skyline_scene.instantiate()
	add_child(skyline)

	assert(skyline._transit_drones.size() >= 3, "Neon City must spawn at least 3 flying transit drones")

	var drone_0: Dictionary = skyline._transit_drones[0]
	var drone_node: Node2D = drone_0["node"]
	var initial_x: float = drone_node.position.x

	# Scroll 0.5s
	skyline.scroll(340.0, 0.5)
	assert(drone_node.position.x < initial_x, "Transit drone must move leftward across the sky")

	# Force wrap off-screen
	drone_node.position.x = -120.0
	skyline.scroll(100.0, 0.1)
	assert(drone_node.position.x > 1000.0, "Transit drone must wrap back to the right when off-screen left")

	skyline.queue_free()
	print("✓ Test 7: Transit drones movement & wrap verified")


## Test 8: Non-colliding decorative invariant.
func _test_environment_non_colliding_invariant() -> void:
	print("Running Test 8: Non-colliding decorative invariant...")

	var skyline: Node2D = skyline_scene.instantiate()
	add_child(skyline)

	# Traverse all nodes to ensure no CollisionShape2D, Area2D, or StaticBody2D exists inside skyline
	var nodes_to_check: Array[Node] = [skyline]
	while not nodes_to_check.is_empty():
		var node: Node = nodes_to_check.pop_back()
		assert(not (node is CollisionShape2D), "Environment asset must never contain a CollisionShape2D")
		assert(not (node is Area2D), "Environment asset must never contain an Area2D")
		assert(not (node is StaticBody2D), "Environment asset must never contain a StaticBody2D")
		for child in node.get_children():
			nodes_to_check.append(child)

	skyline.queue_free()
	print("✓ Test 8: Non-colliding decorative invariant verified")


## Test 9: Player physics constants strictly preserved.
func _test_player_physics_invariants() -> void:
	print("Running Test 9: Player physics invariants...")

	var player: CharacterBody2D = player_scene.instantiate()
	add_child(player)

	assert(player.GRAVITY == 1800.0, "Player GRAVITY must remain 1800.0 px/s^2")
	assert(player.FLIP_IMPULSE == 600.0, "Player FLIP_IMPULSE must remain 600.0 px/s")
	assert(player.MAX_VELOCITY == 1200.0, "Player MAX_VELOCITY must remain 1200.0 px/s")

	player.queue_free()
	print("✓ Test 9: Player physics invariants verified")


## Test 10: Pause freeze behavior on parallax and transit layers.
func _test_pause_freeze_behavior() -> void:
	print("Running Test 10: Pause freeze behavior...")

	var skyline: Node2D = skyline_scene.instantiate()
	add_child(skyline)

	assert(skyline.process_mode == Node.PROCESS_MODE_PAUSABLE, "ParallaxSkyline must be PROCESS_MODE_PAUSABLE")

	var initial_x: float = skyline.far_chunk_a.position.x
	GameManager.current_state = GameManager.State.PAUSED
	skyline._process(1.0)
	assert(skyline.far_chunk_a.position.x == initial_x, "Paused game must freeze parallax skyline position")

	GameManager.current_state = GameManager.State.PLAYING
	skyline.queue_free()
	print("✓ Test 10: Pause freeze behavior verified")
