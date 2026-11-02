extends Node

var obstacle_scene: PackedScene = load("res://scenes/obstacles/obstacle.tscn")
var shard_scene: PackedScene = load("res://scenes/collectibles/energy_shard.tscn")
var core_scene: PackedScene = load("res://scenes/collectibles/phase_core.tscn")
var shield_scene: PackedScene = load("res://scenes/collectibles/shield_pickup.tscn")
var magnet_scene: PackedScene = load("res://scenes/collectibles/magnet_pickup.tscn")
var chrono_scene: PackedScene = load("res://scenes/collectibles/chrono_pickup.tscn")
var multiplier_scene: PackedScene = load("res://scenes/collectibles/multiplier_pickup.tscn")

var tests_passed: int = 0
var tests_failed: int = 0

func _ready() -> void:
	print("==================================================")
	print(" RUNNING: test_obstacle_double_lethal_guard.gd")
	print("==================================================")

	test_collectibles_do_not_crash_on_phase_toggle()
	test_all_six_collectible_types_guarded()
	test_genuine_double_lethal_gate_detected()
	test_non_lethal_opposite_hazard_not_flagged()
	test_distant_hazard_not_flagged()
	test_same_surface_hazard_not_flagged()

	print("==================================================")
	print(" RESULTS: %d Passed, %d Failed" % [tests_passed, tests_failed])
	print("==================================================")

	if tests_failed > 0:
		get_tree().quit(1)
	else:
		get_tree().quit(0)


func assert_true(condition: bool, msg: String) -> void:
	if condition:
		tests_passed += 1
		print("  [PASS] %s" % msg)
	else:
		tests_failed += 1
		printerr("  [FAIL] %s" % msg)


func test_collectibles_do_not_crash_on_phase_toggle() -> void:
	print("\n--- Test 1: Collectibles do not crash on phase toggle (Endless Pattern 5 & 6) ---")
	var parent := Node2D.new()
	add_child(parent)

	var obs_floor = obstacle_scene.instantiate()
	obs_floor.position = Vector2(500.0, 650.0)
	obs_floor.scale.y = 1.0
	parent.add_child(obs_floor)
	obs_floor.setup(PhaseManager.Phase.MAGENTA)

	var obs_ceil = obstacle_scene.instantiate()
	obs_ceil.position = Vector2(500.0, 70.0)
	obs_ceil.scale.y = -1.0
	parent.add_child(obs_ceil)
	obs_ceil.setup(PhaseManager.Phase.MAGENTA)

	var s1 = shard_scene.instantiate()
	s1.position = Vector2(460.0, 610.0)
	parent.add_child(s1)
	s1.setup(PhaseManager.Phase.BLUE)

	var s2 = shard_scene.instantiate()
	s2.position = Vector2(540.0, 610.0)
	parent.add_child(s2)
	s2.setup(PhaseManager.Phase.BLUE)

	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	PhaseManager.toggle_phase()
	assert_true(PhaseManager.current_phase == PhaseManager.Phase.MAGENTA, "Phase toggled to MAGENTA without crashing")

	PhaseManager.toggle_phase()
	assert_true(PhaseManager.current_phase == PhaseManager.Phase.BLUE, "Phase toggled back to BLUE without crashing")

	parent.queue_free()


func test_all_six_collectible_types_guarded() -> void:
	print("\n--- Test 2: Guard works for all 6 collectible types ---")
	var parent := Node2D.new()
	add_child(parent)

	var obs = obstacle_scene.instantiate()
	obs.position = Vector2(500.0, 650.0)
	obs.scale.y = 1.0
	parent.add_child(obs)
	obs.setup(PhaseManager.Phase.BLUE)
	PhaseManager.current_phase = PhaseManager.Phase.BLUE

	var shard = shard_scene.instantiate()
	shard.position = Vector2(500.0, 70.0)
	shard.scale.y = -1.0
	parent.add_child(shard)
	shard.setup(PhaseManager.Phase.BLUE)

	var core = core_scene.instantiate()
	core.position = Vector2(510.0, 70.0)
	core.scale.y = -1.0
	parent.add_child(core)
	core.setup("test_core")

	var shield = shield_scene.instantiate()
	shield.position = Vector2(490.0, 70.0)
	shield.scale.y = -1.0
	parent.add_child(shield)
	shield.setup(20.0)

	var magnet = magnet_scene.instantiate()
	magnet.position = Vector2(505.0, 70.0)
	magnet.scale.y = -1.0
	parent.add_child(magnet)
	magnet.setup(10.0)

	var chrono = chrono_scene.instantiate()
	chrono.position = Vector2(495.0, 70.0)
	chrono.scale.y = -1.0
	parent.add_child(chrono)
	chrono.setup(5.0)

	var mult = multiplier_scene.instantiate()
	mult.position = Vector2(500.0, 70.0)
	mult.scale.y = -1.0
	parent.add_child(mult)
	mult.setup(10.0)

	var is_double: bool = obs._is_crossing_double_lethal()
	assert_true(is_double == false, "Obstacle does not flag collectibles as opposite lethal hazard")

	parent.queue_free()


func test_genuine_double_lethal_gate_detected() -> void:
	print("\n--- Test 3: Genuine double-lethal hazard is still properly detected ---")
	var parent := Node2D.new()
	add_child(parent)

	var floor_obs = obstacle_scene.instantiate()
	floor_obs.position = Vector2(500.0, 650.0)
	floor_obs.scale.y = 1.0
	parent.add_child(floor_obs)
	floor_obs.setup(PhaseManager.Phase.BLUE)

	var ceil_obs = obstacle_scene.instantiate()
	ceil_obs.position = Vector2(500.0, 70.0)
	ceil_obs.scale.y = -1.0
	parent.add_child(ceil_obs)
	ceil_obs.setup(PhaseManager.Phase.MAGENTA)

	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	var floor_detected: bool = floor_obs._is_crossing_double_lethal()
	assert_true(floor_detected == true, "Floor obstacle correctly detects opposite ceiling MAGENTA hazard when current_phase is BLUE")

	PhaseManager.current_phase = PhaseManager.Phase.MAGENTA
	var ceil_detected: bool = ceil_obs._is_crossing_double_lethal()
	assert_true(ceil_detected == true, "Ceiling obstacle correctly detects opposite floor BLUE hazard when current_phase is MAGENTA")

	parent.queue_free()


func test_non_lethal_opposite_hazard_not_flagged() -> void:
	print("\n--- Test 4: Opposite hazard with non-matching phase is not flagged ---")
	var parent := Node2D.new()
	add_child(parent)

	var floor_obs = obstacle_scene.instantiate()
	floor_obs.position = Vector2(500.0, 650.0)
	floor_obs.scale.y = 1.0
	parent.add_child(floor_obs)
	floor_obs.setup(PhaseManager.Phase.BLUE)

	var ceil_obs = obstacle_scene.instantiate()
	ceil_obs.position = Vector2(500.0, 70.0)
	ceil_obs.scale.y = -1.0
	parent.add_child(ceil_obs)
	ceil_obs.setup(PhaseManager.Phase.BLUE)

	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	var floor_detected: bool = floor_obs._is_crossing_double_lethal()
	assert_true(floor_detected == false, "Ceiling BLUE hazard is not lethal on ceiling gravity flip, so double-lethal is false")

	parent.queue_free()


func test_distant_hazard_not_flagged() -> void:
	print("\n--- Test 5: Opposite hazard beyond 40px delta is not flagged ---")
	var parent := Node2D.new()
	add_child(parent)

	var floor_obs = obstacle_scene.instantiate()
	floor_obs.position = Vector2(500.0, 650.0)
	floor_obs.scale.y = 1.0
	parent.add_child(floor_obs)
	floor_obs.setup(PhaseManager.Phase.BLUE)

	var ceil_obs = obstacle_scene.instantiate()
	ceil_obs.position = Vector2(550.0, 70.0)
	ceil_obs.scale.y = -1.0
	parent.add_child(ceil_obs)
	ceil_obs.setup(PhaseManager.Phase.MAGENTA)

	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	var floor_detected: bool = floor_obs._is_crossing_double_lethal()
	assert_true(floor_detected == false, "Hazard at x=550 (>40px from x=500) is not considered an overlapping double gate")

	parent.queue_free()


func test_same_surface_hazard_not_flagged() -> void:
	print("\n--- Test 6: Same-surface hazard is not flagged as opposite lethal ---")
	var parent := Node2D.new()
	add_child(parent)

	var floor_obs1 = obstacle_scene.instantiate()
	floor_obs1.position = Vector2(500.0, 650.0)
	floor_obs1.scale.y = 1.0
	parent.add_child(floor_obs1)
	floor_obs1.setup(PhaseManager.Phase.BLUE)

	var floor_obs2 = obstacle_scene.instantiate()
	floor_obs2.position = Vector2(520.0, 650.0)
	floor_obs2.scale.y = 1.0
	parent.add_child(floor_obs2)
	floor_obs2.setup(PhaseManager.Phase.BLUE)

	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	var detected: bool = floor_obs1._is_crossing_double_lethal()
	assert_true(detected == false, "Same-surface neighbor hazard is not flagged as opposite lethal")

	parent.queue_free()
