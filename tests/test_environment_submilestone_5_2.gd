## Comprehensive automated test suite for Sub-Milestone 5.2:
## World 2: Reactor Zone + World 3: The Lost Sector Environment Themes.
## Tests:
## 1. EnvironmentManager theme registry for World 2 & World 3
## 2. World 2 (Reactor Zone) WorldThemeData parameters, colors, and particle physics
## 3. World 3 (The Lost Sector) WorldThemeData parameters, colors, and particle physics
## 4. Dynamic real-time theme switching on ParallaxSkyline (W1 -> W2 -> W3 -> W1)
## 5. Reactor Zone procedural chunk generation (cooling towers, reactor core, conduits, gantries)
## 6. The Lost Sector procedural chunk generation (broken portal ring, floating fragments, fractures)
## 7. Non-colliding decorative invariant across all worlds (zero collision shapes)
## 8. Pause freeze behavior across World 2 and World 3
## 9. Parallax scrolling and chunk wrap math for World 2 and World 3
## 10. Phase reactivity (Blue / Magenta alpha modulation) across World 2 and World 3
## 11. Strict gameplay invariants preserved (gravity 1800, impulse 600, cap 1200)
extends Node

var skyline_scene: PackedScene = preload("res://scenes/environment/parallax_skyline.tscn")
var player_scene: PackedScene = preload("res://scenes/player/player.tscn")


func _ready() -> void:
	print("\n=== BEGINNING SUB-MILESTONE 5.2 ENVIRONMENT VERIFICATION ===")
	await get_tree().process_frame

	_test_theme_registry_worlds_2_and_3()
	_test_reactor_zone_theme_data()
	_test_lost_sector_theme_data()
	_test_dynamic_theme_switching()
	_test_reactor_zone_chunk_elements()
	_test_lost_sector_chunk_elements()
	_test_non_colliding_invariant_worlds_2_3()
	_test_pause_freeze_behavior_worlds_2_3()
	_test_parallax_scrolling_and_wrap_worlds_2_3()
	_test_phase_shift_responsiveness()
	_test_player_physics_invariants()

	# Restore EnvironmentManager to World 1 for subsequent systems
	EnvironmentManager.set_world(1)

	print("\n=== ALL SUB-MILESTONE 5.2 ENVIRONMENT TESTS PASSED! ===")
	get_tree().quit(0)


## Test 1: Registry of Worlds 1, 2, and 3 in EnvironmentManager.
func _test_theme_registry_worlds_2_and_3() -> void:
	print("Running Test 1: EnvironmentManager theme registry (W1, W2, W3)...")

	var theme_w1: WorldThemeData = EnvironmentManager.get_theme(1)
	var theme_w2: WorldThemeData = EnvironmentManager.get_theme(2)
	var theme_w3: WorldThemeData = EnvironmentManager.get_theme(3)

	assert(theme_w1 != null and theme_w1.world_id == 1, "World 1 must be registered")
	assert(theme_w2 != null and theme_w2.world_id == 2, "World 2 must be registered")
	assert(theme_w3 != null and theme_w3.world_id == 3, "World 3 must be registered")

	assert(theme_w2.world_name == "REACTOR ZONE", "World 2 name must be 'REACTOR ZONE'")
	assert(theme_w3.world_name == "THE LOST SECTOR", "World 3 name must be 'THE LOST SECTOR'")

	print("✓ Test 1: EnvironmentManager theme registry verified")


## Test 2: World 2 (Reactor Zone) theme data parameters.
func _test_reactor_zone_theme_data() -> void:
	print("Running Test 2: Reactor Zone WorldThemeData properties...")

	var theme: WorldThemeData = EnvironmentManager.get_theme(2)
	assert(theme.has_reactor_columns == true, "Reactor Zone must have reactor columns")
	assert(theme.has_conduit_pipes == true, "Reactor Zone must have conduit pipes")
	assert(theme.has_steam_vents == true, "Reactor Zone must have steam vents")
	assert(theme.has_electrical_arcs == true, "Reactor Zone must have electrical arcs")
	assert(theme.has_moon == false, "Reactor Zone must have moon disabled (heavy industrial haze)")
	assert(theme.accent_plasma_color.r > 0.8 and theme.accent_plasma_color.g > 0.3, "Reactor Zone accent plasma must be molten orange")
	assert(theme.particle_gravity.y < 0.0, "Reactor Zone steam particles must have upward gravity")

	print("✓ Test 2: Reactor Zone WorldThemeData properties verified")


## Test 3: World 3 (The Lost Sector) theme data parameters.
func _test_lost_sector_theme_data() -> void:
	print("Running Test 3: The Lost Sector WorldThemeData properties...")

	var theme: WorldThemeData = EnvironmentManager.get_theme(3)
	assert(theme.has_broken_portal_ring == true, "The Lost Sector must have broken portal ring")
	assert(theme.has_ruined_arches == true, "The Lost Sector must have ruined arches")
	assert(theme.has_phase_fractures == true, "The Lost Sector must have phase fractures")
	assert(theme.has_electrical_arcs == true, "The Lost Sector must have electrical arcs")
	assert(theme.has_moon == true, "The Lost Sector must have celestial moon")
	assert(theme.moon_color.r > 0.5 and theme.moon_color.b > 0.8, "The Lost Sector moon must be violet tinted")

	print("✓ Test 3: The Lost Sector WorldThemeData properties verified")


## Test 4: Dynamic theme switching on ParallaxSkyline.
func _test_dynamic_theme_switching() -> void:
	print("Running Test 4: Dynamic theme switching on ParallaxSkyline...")

	var skyline: Node2D = skyline_scene.instantiate()
	add_child(skyline)

	# Switch to World 2
	EnvironmentManager.set_world(2)
	assert(skyline.current_theme.world_id == 2, "Skyline must switch to World 2 theme")
	assert(skyline.cyber_moon.visible == false, "CyberMoon must hide in World 2")

	# Switch to World 3
	EnvironmentManager.set_world(3)
	assert(skyline.current_theme.world_id == 3, "Skyline must switch to World 3 theme")
	assert(skyline.cyber_moon.visible == true, "CyberMoon must be visible in World 3")

	# Switch back to World 1
	EnvironmentManager.set_world(1)
	assert(skyline.current_theme.world_id == 1, "Skyline must return cleanly to World 1")

	skyline.queue_free()
	print("✓ Test 4: Dynamic theme switching verified")


## Test 5: Reactor Zone procedural chunk generation.
func _test_reactor_zone_chunk_elements() -> void:
	print("Running Test 5: Reactor Zone chunk procedural generation...")

	EnvironmentManager.set_world(2)
	var skyline: Node2D = skyline_scene.instantiate()
	add_child(skyline)

	# Verify Far Chunk children (cooling towers, stacks, pylons)
	assert(skyline.far_chunk_a.get_child_count() >= 9, "Far chunk A must have at least 9 industrial structures")

	# Verify Mid Chunk children (central reactor column, thermal chamber, conduits, gantries)
	assert(skyline.mid_chunk_a.get_child_count() >= 12, "Mid chunk A must have reactor column, conduits, and catwalks")

	# Verify phase reactive items populated
	assert(skyline._phase_neon_items_blue.size() > 0, "Blue coolant channels must be registered")
	assert(skyline._phase_neon_items_magenta.size() > 0, "Magenta/Molten plasma channels must be registered")

	# Verify near layer service drones
	assert(skyline._transit_drones.size() >= 3, "Reactor Zone must spawn industrial service drones")

	skyline.queue_free()
	print("✓ Test 5: Reactor Zone chunk procedural generation verified")


## Test 6: The Lost Sector procedural chunk generation.
func _test_lost_sector_chunk_elements() -> void:
	print("Running Test 6: The Lost Sector chunk procedural generation...")

	EnvironmentManager.set_world(3)
	var skyline: Node2D = skyline_scene.instantiate()
	add_child(skyline)

	# Verify Far Chunk children (broken needles, hollow skeletons, gothic ruins)
	assert(skyline.far_chunk_a.get_child_count() >= 10, "Far chunk A must have at least 10 ruined structures")

	# Verify Mid Chunk children (broken portal ring, floating fragments, phase fissures)
	assert(skyline.mid_chunk_a.get_child_count() >= 15, "Mid chunk A must have portal ring, floating fragments, and fissures")

	# Verify phase reactive items populated
	assert(skyline._phase_neon_items_blue.size() > 0, "Surviving cyan tech/runes must be registered")
	assert(skyline._phase_neon_items_magenta.size() > 0, "Magenta phase fractures must be registered")

	# Verify near layer floating debris shards
	assert(skyline._transit_drones.size() >= 3, "The Lost Sector must spawn floating debris shards")

	skyline.queue_free()
	print("✓ Test 6: The Lost Sector chunk procedural generation verified")


## Test 7: Non-colliding decorative invariant across Worlds 2 and 3.
func _test_non_colliding_invariant_worlds_2_3() -> void:
	print("Running Test 7: Non-colliding decorative invariant (W2 & W3)...")

	for wid in [2, 3]:
		EnvironmentManager.set_world(wid)
		var skyline: Node2D = skyline_scene.instantiate()
		add_child(skyline)

		var stack: Array[Node] = [skyline]
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			assert(not (node is CollisionShape2D), "Environment asset in World %d must never contain CollisionShape2D" % wid)
			assert(not (node is Area2D), "Environment asset in World %d must never contain Area2D" % wid)
			assert(not (node is StaticBody2D), "Environment asset in World %d must never contain StaticBody2D" % wid)
			for child in node.get_children():
				stack.append(child)

		skyline.queue_free()

	print("✓ Test 7: Non-colliding decorative invariant verified")


## Test 8: Pause freeze behavior across World 2 and World 3.
func _test_pause_freeze_behavior_worlds_2_3() -> void:
	print("Running Test 8: Pause freeze behavior (W2 & W3)...")

	for wid in [2, 3]:
		EnvironmentManager.set_world(wid)
		var skyline: Node2D = skyline_scene.instantiate()
		add_child(skyline)

		var initial_far_x: float = skyline.far_chunk_a.position.x
		GameManager.current_state = GameManager.State.PAUSED
		skyline._process(1.0)
		assert(skyline.far_chunk_a.position.x == initial_far_x, "World %d paused game must freeze parallax skyline" % wid)

		GameManager.current_state = GameManager.State.PLAYING
		skyline.queue_free()

	print("✓ Test 8: Pause freeze behavior verified")


## Test 9: Parallax scrolling and chunk wrap math for World 2 and World 3.
func _test_parallax_scrolling_and_wrap_worlds_2_3() -> void:
	print("Running Test 9: Parallax scrolling and wrap (W2 & W3)...")

	for wid in [2, 3]:
		EnvironmentManager.set_world(wid)
		var skyline: Node2D = skyline_scene.instantiate()
		add_child(skyline)

		var init_far_x: float = skyline.far_chunk_a.position.x
		skyline.scroll(400.0, 1.0)
		var expected_move: float = 400.0 * skyline.current_theme.far_parallax_speed
		assert(abs(skyline.far_chunk_a.position.x - (init_far_x - expected_move)) < 0.01, "World %d far chunk must scroll at theme speed" % wid)

		# Wrap check
		skyline.far_chunk_a.position.x = -1930.0
		skyline.far_chunk_b.position.x = 0.0
		skyline.scroll(100.0, 0.1)
		assert(skyline.far_chunk_a.position.x >= 0.0, "World %d far chunk must wrap around" % wid)

		skyline.queue_free()

	print("✓ Test 9: Parallax scrolling and wrap verified")


## Test 10: Phase reactivity across World 2 and World 3.
func _test_phase_shift_responsiveness() -> void:
	print("Running Test 10: Phase shift responsiveness (W2 & W3)...")

	for wid in [2, 3]:
		EnvironmentManager.set_world(wid)
		var skyline: Node2D = skyline_scene.instantiate()
		add_child(skyline)

		# Test Blue Phase
		skyline._update_ambient_phase(PhaseManager.Phase.BLUE, false)
		assert(skyline.floor_ambient.color.a > 0.05, "Floor ambient must be active in Blue phase")
		if not skyline._phase_neon_items_blue.is_empty():
			assert(skyline._phase_neon_items_blue[0].modulate.a == 1.0, "Blue neon items must be at 1.0 alpha in Blue phase")

		# Test Magenta Phase
		skyline._update_ambient_phase(PhaseManager.Phase.MAGENTA, false)
		assert(skyline.ceiling_ambient.color.a > 0.05, "Ceiling ambient must be active in Magenta phase")
		if not skyline._phase_neon_items_magenta.is_empty():
			assert(skyline._phase_neon_items_magenta[0].modulate.a == 1.0, "Magenta items must be at 1.0 alpha in Magenta phase")

		skyline.queue_free()

	print("✓ Test 10: Phase shift responsiveness verified")


## Test 11: Player physics invariants strictly preserved.
func _test_player_physics_invariants() -> void:
	print("Running Test 11: Player physics invariants...")

	var player: CharacterBody2D = player_scene.instantiate()
	add_child(player)

	assert(player.GRAVITY == 1800.0, "Player GRAVITY must remain 1800.0 px/s^2")
	assert(player.FLIP_IMPULSE == 600.0, "Player FLIP_IMPULSE must remain 600.0 px/s")
	assert(player.MAX_VELOCITY == 1200.0, "Player MAX_VELOCITY must remain 1200.0 px/s")

	player.queue_free()
	print("✓ Test 11: Player physics invariants verified")
