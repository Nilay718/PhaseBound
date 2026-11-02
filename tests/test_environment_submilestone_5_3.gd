## Comprehensive automated test suite for Sub-Milestone 5.3:
## World 4: Void Dimension + World 5: Core Chamber Environment Themes.
## Tests:
## 1. EnvironmentManager full 5-world theme registry (W1 through W5)
## 2. World 4 (Void Dimension) WorldThemeData parameters, colors, and feature flags
## 3. World 5 (Core Chamber) WorldThemeData parameters, colors, and feature flags
## 4. Dynamic real-time theme switching across all five worlds (W1 -> W2 -> W3 -> W4 -> W5 -> W1)
## 5. Void Dimension procedural chunk generation (starfield, vortex, islands, energy beams)
## 6. Core Chamber procedural chunk generation (pillars, containment rings, diamond engine core)
## 7. Real-time animation rotation and pause freeze behavior (vortex, rings, engine pulse)
## 8. Non-colliding decorative invariant across all five worlds (zero collision shapes)
## 9. Phase reactivity (Blue / Magenta alpha modulation) across World 4 and World 5
## 10. Strict gameplay invariants preserved (gravity 1800, impulse 600, cap 1200)
extends Node

var skyline_scene: PackedScene = preload("res://scenes/environment/parallax_skyline.tscn")
var player_scene: PackedScene = preload("res://scenes/player/player.tscn")


func _ready() -> void:
	print("\n=== BEGINNING SUB-MILESTONE 5.3 ENVIRONMENT VERIFICATION ===")
	await get_tree().process_frame

	_test_theme_registry_all_five_worlds()
	_test_void_dimension_theme_data()
	_test_core_chamber_theme_data()
	_test_dynamic_switching_all_five_worlds()
	_test_void_dimension_chunk_elements()
	_test_core_chamber_chunk_elements()
	_test_animation_and_pause_freeze_behavior()
	_test_non_colliding_decorative_invariant_all_five_worlds()
	_test_phase_shift_responsiveness_worlds_4_and_5()
	_test_player_physics_invariants()

	# Restore EnvironmentManager to World 1 for subsequent systems
	EnvironmentManager.set_world(1)

	print("\n=== ALL SUB-MILESTONE 5.3 ENVIRONMENT TESTS PASSED! ===")
	get_tree().quit(0)


## Test 1: Registry of all 5 worlds in EnvironmentManager.
func _test_theme_registry_all_five_worlds() -> void:
	print("Running Test 1: EnvironmentManager 5-world theme registry...")

	var names: Array[String] = [
		"NEON CITY",
		"REACTOR ZONE",
		"THE LOST SECTOR",
		"VOID DIMENSION",
		"CORE CHAMBER"
	]

	for wid in range(1, 6):
		var theme: WorldThemeData = EnvironmentManager.get_theme(wid)
		assert(theme != null, "World %d theme must be registered" % wid)
		assert(theme.world_id == wid, "Theme world_id must match %d" % wid)
		assert(theme.world_name == names[wid - 1], "Theme world_name must match '%s'" % names[wid - 1])

	# Fallback check for unknown world
	var fallback: WorldThemeData = EnvironmentManager.get_theme(999)
	assert(fallback != null and fallback.world_id == 1, "Unknown world_id must fall back safely to World 1")

	print("✓ Test 1: EnvironmentManager 5-world theme registry verified")


## Test 2: World 4 (Void Dimension) theme data parameters.
func _test_void_dimension_theme_data() -> void:
	print("Running Test 2: Void Dimension WorldThemeData properties...")

	var theme: WorldThemeData = EnvironmentManager.get_theme(4)
	assert(theme.has_cosmic_vortex == true, "Void Dimension must have cosmic vortex")
	assert(theme.has_floating_islands == true, "Void Dimension must have floating islands")
	assert(theme.has_energy_beams == true, "Void Dimension must have energy beams")
	assert(theme.has_starfield == true, "Void Dimension must have starfield")
	assert(theme.has_moon == false, "Void Dimension moon must be false (vortex is primary spectacle)")
	assert(theme.far_parallax_speed < theme.mid_parallax_speed, "Parallax speeds must maintain depth ordering")
	assert(theme.particle_gravity == Vector2.ZERO, "Void Dimension particles must float in zero-g")

	print("✓ Test 2: Void Dimension WorldThemeData properties verified")


## Test 3: World 5 (Core Chamber) theme data parameters.
func _test_core_chamber_theme_data() -> void:
	print("Running Test 3: Core Chamber WorldThemeData properties...")

	var theme: WorldThemeData = EnvironmentManager.get_theme(5)
	assert(theme.has_phase_engine_core == true, "Core Chamber must have Phase Engine core")
	assert(theme.has_containment_rings == true, "Core Chamber must have containment rings")
	assert(theme.has_cathedral_pillars == true, "Core Chamber must have cathedral pillars")
	assert(theme.has_converging_conduits == true, "Core Chamber must have converging conduits")
	assert(theme.has_moon == false, "Core Chamber moon must be false (Engine is central light source)")
	assert(theme.accent_plasma_color.r > 0.8, "Core Chamber accent must be brilliant magenta")
	assert(theme.secondary_accent_color.b > 0.8, "Core Chamber secondary accent must be radiant cyan")

	print("✓ Test 3: Core Chamber WorldThemeData properties verified")


## Test 4: Dynamic theme switching across all 5 worlds.
func _test_dynamic_switching_all_five_worlds() -> void:
	print("Running Test 4: Dynamic switching across all 5 worlds...")

	var skyline: Node2D = skyline_scene.instantiate()
	add_child(skyline)

	for wid in [1, 2, 3, 4, 5, 1]:
		EnvironmentManager.set_world(wid)
		assert(skyline.current_theme.world_id == wid, "Skyline must dynamically switch to World %d" % wid)

	skyline.queue_free()
	print("✓ Test 4: Dynamic switching across all 5 worlds verified")


## Test 5: Void Dimension procedural chunk generation.
func _test_void_dimension_chunk_elements() -> void:
	print("Running Test 5: Void Dimension chunk procedural generation...")

	EnvironmentManager.set_world(4)
	var skyline: Node2D = skyline_scene.instantiate()
	add_child(skyline)

	# Verify Far Chunk children (starfield and floating monoliths)
	assert(skyline.far_chunk_a.get_child_count() >= 40, "Far chunk A must have at least 40 stars/monoliths")

	# Verify Mid Chunk children (event-horizon vortex, floating islands, beams)
	assert(skyline.mid_chunk_a.get_child_count() >= 5, "Mid chunk A must have vortex and floating islands")
	assert(skyline._animated_vortices.size() >= 2, "Both chunks A and B must register animated vortices")

	# Verify phase reactive items
	assert(skyline._phase_neon_items_blue.size() > 0, "Cyan energy beams/arms must be registered")
	assert(skyline._phase_neon_items_magenta.size() > 0, "Magenta accretion arms must be registered")

	# Verify near layer zero-g floating debris
	assert(skyline._transit_drones.size() >= 3, "Void Dimension must spawn drifting zero-g debris")

	skyline.queue_free()
	print("✓ Test 5: Void Dimension chunk procedural generation verified")


## Test 6: Core Chamber procedural chunk generation.
func _test_core_chamber_chunk_elements() -> void:
	print("Running Test 6: Core Chamber chunk procedural generation...")

	EnvironmentManager.set_world(5)
	var skyline: Node2D = skyline_scene.instantiate()
	add_child(skyline)

	# Verify Far Chunk children (containment pylons, buttresses)
	assert(skyline.far_chunk_a.get_child_count() >= 6, "Far chunk A must have pylons and cathedral buttresses")

	# Verify Mid Chunk children (pillars, converging conduits, Phase Engine, containment rings, diamond core)
	assert(skyline.mid_chunk_a.get_child_count() >= 8, "Mid chunk A must have pillars, conduits, and engine")
	assert(skyline._animated_engine_rings_cw.size() >= 4, "Clockwise containment rings must be registered")
	assert(skyline._animated_engine_rings_ccw.size() >= 2, "Counter-clockwise containment rings must be registered")
	assert(skyline._animated_engine_cores.size() >= 2, "Diamond engine cores must be registered")

	# Verify near layer photon energy pulses
	assert(skyline._transit_drones.size() >= 3, "Core Chamber must spawn photon energy stream pulses")

	skyline.queue_free()
	print("✓ Test 6: Core Chamber chunk procedural generation verified")


## Test 7: Real-time animation rotation and pause freeze behavior.
func _test_animation_and_pause_freeze_behavior() -> void:
	print("Running Test 7: Animation rotation & pause freeze behavior...")

	for wid in [4, 5]:
		EnvironmentManager.set_world(wid)
		var skyline: Node2D = skyline_scene.instantiate()
		add_child(skyline)

		GameManager.current_state = GameManager.State.PLAYING

		# Sample initial rotation/scale
		var rot_w4_init: float = 0.0
		var rot_w5_init: float = 0.0
		if wid == 4 and not skyline._animated_vortices.is_empty():
			rot_w4_init = skyline._animated_vortices[0].rotation
		elif wid == 5 and not skyline._animated_engine_rings_cw.is_empty():
			rot_w5_init = skyline._animated_engine_rings_cw[0].rotation

		# Process 1 second of playing simulation
		skyline._process(1.0)

		if wid == 4 and not skyline._animated_vortices.is_empty():
			assert(skyline._animated_vortices[0].rotation > rot_w4_init, "Vortex must rotate during playing state")
		elif wid == 5 and not skyline._animated_engine_rings_cw.is_empty():
			assert(skyline._animated_engine_rings_cw[0].rotation > rot_w5_init, "Engine containment ring must rotate during playing state")

		# Test PAUSE FREEZE
		GameManager.current_state = GameManager.State.PAUSED
		var frozen_rot: float = 0.0
		if wid == 4 and not skyline._animated_vortices.is_empty():
			frozen_rot = skyline._animated_vortices[0].rotation
		elif wid == 5 and not skyline._animated_engine_rings_cw.is_empty():
			frozen_rot = skyline._animated_engine_rings_cw[0].rotation

		skyline._process(1.0)

		if wid == 4 and not skyline._animated_vortices.is_empty():
			assert(skyline._animated_vortices[0].rotation == frozen_rot, "Vortex rotation must freeze when paused")
		elif wid == 5 and not skyline._animated_engine_rings_cw.is_empty():
			assert(skyline._animated_engine_rings_cw[0].rotation == frozen_rot, "Engine ring rotation must freeze when paused")

		GameManager.current_state = GameManager.State.PLAYING
		skyline.queue_free()

	print("✓ Test 7: Animation rotation & pause freeze behavior verified")


## Test 8: Non-colliding decorative invariant across all 5 worlds.
func _test_non_colliding_decorative_invariant_all_five_worlds() -> void:
	print("Running Test 8: Non-colliding decorative invariant (all 5 worlds)...")

	for wid in range(1, 6):
		EnvironmentManager.set_world(wid)
		var skyline: Node2D = skyline_scene.instantiate()
		add_child(skyline)

		var stack: Array[Node] = [skyline]
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			assert(not (node is CollisionShape2D), "Environment in World %d must never contain CollisionShape2D" % wid)
			assert(not (node is Area2D), "Environment in World %d must never contain Area2D" % wid)
			assert(not (node is StaticBody2D), "Environment in World %d must never contain StaticBody2D" % wid)
			for child in node.get_children():
				stack.append(child)

		skyline.queue_free()

	print("✓ Test 8: Non-colliding decorative invariant verified across all 5 worlds")


## Test 9: Phase reactivity across Worlds 4 and 5.
func _test_phase_shift_responsiveness_worlds_4_and_5() -> void:
	print("Running Test 9: Phase shift responsiveness (W4 & W5)...")

	for wid in [4, 5]:
		EnvironmentManager.set_world(wid)
		var skyline: Node2D = skyline_scene.instantiate()
		add_child(skyline)

		# Blue Phase
		skyline._update_ambient_phase(PhaseManager.Phase.BLUE, false)
		assert(skyline.floor_ambient.color.a > 0.05, "Floor ambient must be active in Blue phase")
		if not skyline._phase_neon_items_blue.is_empty():
			assert(skyline._phase_neon_items_blue[0].modulate.a == 1.0, "Blue elements must be 1.0 alpha in Blue phase")

		# Magenta Phase
		skyline._update_ambient_phase(PhaseManager.Phase.MAGENTA, false)
		assert(skyline.ceiling_ambient.color.a > 0.05, "Ceiling ambient must be active in Magenta phase")
		if not skyline._phase_neon_items_magenta.is_empty():
			assert(skyline._phase_neon_items_magenta[0].modulate.a == 1.0, "Magenta elements must be 1.0 alpha in Magenta phase")

		skyline.queue_free()

	print("✓ Test 9: Phase shift responsiveness verified")


## Test 10: Player physics invariants strictly preserved.
func _test_player_physics_invariants() -> void:
	print("Running Test 10: Player physics invariants...")

	var player: CharacterBody2D = player_scene.instantiate()
	add_child(player)

	assert(player.GRAVITY == 1800.0, "Player GRAVITY must remain 1800.0 px/s^2")
	assert(player.FLIP_IMPULSE == 600.0, "Player FLIP_IMPULSE must remain 600.0 px/s")
	assert(player.MAX_VELOCITY == 1200.0, "Player MAX_VELOCITY must remain 1200.0 px/s")

	player.queue_free()
	print("✓ Test 10: Player physics invariants verified")
