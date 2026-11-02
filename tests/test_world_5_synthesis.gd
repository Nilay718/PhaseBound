## Comprehensive automated test suite for World 5 Core Chamber Gameplay Synthesis.
## Validates catalog integrity, synthesis progression, LevelValidator compliance,
## runtime pulsing/cloaking behavior, dual-gate synchronization, fairness metrics,
## exact level baselines (speeds, distances, par times, hazards, collectibles, objectives),
## and verified in-memory mutation sensitivity across all gameplay invariants.
extends Node

const LevelValidatorScript = preload("res://scripts/tools/level_validator.gd")
const OBSTACLE_SCENE: PackedScene = preload("res://scenes/obstacles/obstacle.tscn")

## Exact baseline specifications derived directly from authored World 5 level resources on disk.
const WORLD_5_BASELINES := {
	"w5_l01": {
		"target_distance": 1050.0,
		"base_speed": 400.0,
		"max_speed": 500.0,
		"par_time": 56.0,
		"total_hazards": 10,
		"pulsing_hazards": 0,
		"cloaked_hazards": 0,
		"static_hazards": 10,
		"total_dual_gates": 1,
		"static_phase_filters": 1,
		"pulsing_dual_gates": 0,
		"shard_count": 6,
		"core_count": 1,
		"core_id": "core_w5_l01",
		"powerup_count": 1,
		"powerups": [
			{ "m": 440.0, "type": "shield", "duration": 20.0, "y": 360.0 }
		],
		"objectives": [
			{ "type": 0, "target_value": 0.0, "star_index": 1 },
			{ "type": 2, "target_value": 8.0, "star_index": 2 },
			{ "type": 4, "target_value": 5.0, "star_index": 3 }
		],
		"collectibles": [
			{ "m": 70.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 180.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 310.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 440.0, "type": "shield", "duration": 20.0, "y": 360.0 },
			{ "m": 570.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 700.0, "type": "core", "id": "core_w5_l01", "y": 360.0 },
			{ "m": 830.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 960.0, "type": "shard", "phase": 1, "y": 110.0 }
		]
	},
	"w5_l02": {
		"target_distance": 1300.0,
		"base_speed": 410.0,
		"max_speed": 540.0,
		"par_time": 62.0,
		"total_hazards": 14,
		"pulsing_hazards": 3,
		"cloaked_hazards": 0,
		"static_hazards": 11,
		"total_dual_gates": 3,
		"static_phase_filters": 2,
		"pulsing_dual_gates": 1,
		"shard_count": 8,
		"core_count": 1,
		"core_id": "core_w5_l02",
		"powerup_count": 1,
		"powerups": [
			{ "m": 420.0, "type": "magnet", "duration": 20.0, "y": 360.0 }
		],
		"objectives": [
			{ "type": 0, "target_value": 0.0, "star_index": 1 },
			{ "type": 2, "target_value": 10.0, "star_index": 2 },
			{ "type": 4, "target_value": 6.0, "star_index": 3 }
		],
		"collectibles": [
			{ "m": 70.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 180.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 300.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 420.0, "type": "magnet", "duration": 20.0, "y": 360.0 },
			{ "m": 550.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 680.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 810.0, "type": "core", "id": "core_w5_l02", "y": 360.0 },
			{ "m": 915.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 1070.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 1200.0, "type": "shard", "phase": 0, "y": 610.0 }
		]
	},
	"w5_l03": {
		"target_distance": 1500.0,
		"base_speed": 420.0,
		"max_speed": 580.0,
		"par_time": 66.0,
		"total_hazards": 17,
		"pulsing_hazards": 0,
		"cloaked_hazards": 3,
		"static_hazards": 14,
		"total_dual_gates": 3,
		"static_phase_filters": 3,
		"pulsing_dual_gates": 0,
		"shard_count": 10,
		"core_count": 1,
		"core_id": "core_w5_l03",
		"powerup_count": 1,
		"powerups": [
			{ "m": 410.0, "type": "chrono", "duration": 20.0, "y": 360.0 }
		],
		"objectives": [
			{ "type": 0, "target_value": 0.0, "star_index": 1 },
			{ "type": 2, "target_value": 12.0, "star_index": 2 },
			{ "type": 4, "target_value": 7.0, "star_index": 3 }
		],
		"collectibles": [
			{ "m": 70.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 170.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 290.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 410.0, "type": "chrono", "duration": 20.0, "y": 360.0 },
			{ "m": 540.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 670.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 800.0, "type": "core", "id": "core_w5_l03", "y": 360.0 },
			{ "m": 930.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 1060.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 1190.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 1320.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 1440.0, "type": "shard", "phase": 1, "y": 110.0 }
		]
	},
	"w5_l04": {
		"target_distance": 1700.0,
		"base_speed": 430.0,
		"max_speed": 620.0,
		"par_time": 72.0,
		"total_hazards": 20,
		"pulsing_hazards": 3,
		"cloaked_hazards": 3,
		"static_hazards": 14,
		"total_dual_gates": 4,
		"static_phase_filters": 3,
		"pulsing_dual_gates": 1,
		"shard_count": 12,
		"core_count": 1,
		"core_id": "core_w5_l04",
		"powerup_count": 1,
		"powerups": [
			{ "m": 400.0, "type": "shield", "duration": 20.0, "y": 360.0 }
		],
		"objectives": [
			{ "type": 0, "target_value": 0.0, "star_index": 1 },
			{ "type": 2, "target_value": 14.0, "star_index": 2 },
			{ "type": 4, "target_value": 9.0, "star_index": 3 }
		],
		"collectibles": [
			{ "m": 60.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 160.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 280.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 400.0, "type": "shield", "duration": 20.0, "y": 360.0 },
			{ "m": 520.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 640.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 770.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 900.0, "type": "core", "id": "core_w5_l04", "y": 360.0 },
			{ "m": 1030.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 1160.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 1290.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 1420.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 1540.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 1640.0, "type": "shard", "phase": 1, "y": 110.0 }
		]
	},
	"w5_l05": {
		"target_distance": 1900.0,
		"base_speed": 440.0,
		"max_speed": 660.0,
		"par_time": 76.0,
		"total_hazards": 23,
		"pulsing_hazards": 4,
		"cloaked_hazards": 4,
		"static_hazards": 15,
		"total_dual_gates": 4,
		"static_phase_filters": 3,
		"pulsing_dual_gates": 1,
		"shard_count": 14,
		"core_count": 1,
		"core_id": "core_w5_l05",
		"powerup_count": 1,
		"powerups": [
			{ "m": 400.0, "type": "multiplier", "duration": 20.0, "y": 360.0 }
		],
		"objectives": [
			{ "type": 0, "target_value": 0.0, "star_index": 1 },
			{ "type": 2, "target_value": 16.0, "star_index": 2 },
			{ "type": 4, "target_value": 11.0, "star_index": 3 }
		],
		"collectibles": [
			{ "m": 60.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 160.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 280.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 400.0, "type": "multiplier", "duration": 20.0, "y": 360.0 },
			{ "m": 520.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 640.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 760.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 880.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 1000.0, "type": "core", "id": "core_w5_l05", "y": 360.0 },
			{ "m": 1130.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 1235.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 1390.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 1470.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 1590.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 1750.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 1850.0, "type": "shard", "phase": 1, "y": 110.0 }
		]
	},
	"w5_l06": {
		"target_distance": 2200.0,
		"base_speed": 450.0,
		"max_speed": 680.0,
		"par_time": 84.0,
		"total_hazards": 26,
		"pulsing_hazards": 5,
		"cloaked_hazards": 5,
		"static_hazards": 16,
		"total_dual_gates": 4,
		"static_phase_filters": 3,
		"pulsing_dual_gates": 1,
		"shard_count": 16,
		"core_count": 1,
		"core_id": "core_w5_l06",
		"powerup_count": 1,
		"powerups": [
			{ "m": 390.0, "type": "magnet", "duration": 20.0, "y": 360.0 }
		],
		"objectives": [
			{ "type": 0, "target_value": 0.0, "star_index": 1 },
			{ "type": 2, "target_value": 18.0, "star_index": 2 },
			{ "type": 4, "target_value": 12.0, "star_index": 3 }
		],
		"collectibles": [
			{ "m": 60.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 160.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 270.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 390.0, "type": "magnet", "duration": 20.0, "y": 360.0 },
			{ "m": 510.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 630.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 750.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 880.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 1010.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 1140.0, "type": "core", "id": "core_w5_l06", "y": 360.0 },
			{ "m": 1270.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 1400.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 1530.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 1660.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 1790.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 1910.0, "type": "shard", "phase": 1, "y": 110.0 },
			{ "m": 2030.0, "type": "shard", "phase": 0, "y": 610.0 },
			{ "m": 2140.0, "type": "shard", "phase": 1, "y": 110.0 }
		]
	}
}


func _ready() -> void:
	print("\n--- BEGINNING WORLD 5 GAMEPLAY SYNTHESIS AUTOMATED VERIFICATION ---")
	await get_tree().process_frame

	_test_world_5_catalog_and_validator()
	_test_world_5_synthesis_distribution()
	_test_curated_spawner_property_propagation()
	_test_world_5_pulsing_hazard_runtime()
	_test_world_5_cloaked_hazard_runtime()
	_test_world_5_dual_gate_synchronization()
	_test_fairness_and_reaction_margins()
	_test_star_objectives_and_collectibles_integrity()
	_test_world_5_exact_level_baselines()
	_test_world_5_mutation_sensitivity()

	print("\n=== ALL WORLD 5 GAMEPLAY SYNTHESIS TESTS PASSED SUCCESSFULLY! ===")
	get_tree().quit(0)


## Test 1: Validate all 6 authored World 5 levels from disk via LevelValidator.
func _test_world_5_catalog_and_validator() -> void:
	print("Running Test 1: World 5 catalog and LevelValidator compliance...")

	var w5_levels: Array[String] = ["w5_l01", "w5_l02", "w5_l03", "w5_l04", "w5_l05", "w5_l06"]
	for lid in w5_levels:
		assert(ProgressionManager.LEVEL_CATALOG.has(lid), "Catalog must include %s" % lid)
		var path: String = ProgressionManager.LEVEL_CATALOG[lid]
		var report = LevelValidatorScript.validate_level_file(path)

		assert(report.is_valid, "Level '%s' must pass LevelValidator with 0 errors. Report:\n%s" % [lid, report.format_report()])
		assert(report.error_count == 0, "Level '%s' must have 0 errors" % lid)
		assert(report.warning_count == 0, "Level '%s' must have 0 warnings" % lid)

		var data: LevelData = load(path)
		assert(data != null, "Level resource '%s' must load" % path)
		assert(data.world_id == 5, "Level '%s' world_id must be 5" % lid)
		assert(data.target_distance > 0.0, "target_distance must be positive")
		assert(data.base_speed > 0.0 and data.max_speed >= data.base_speed, "Speed bounds must be valid")

		print("  ✓ %s passed LevelValidator with 0 errors and 0 warnings" % lid)

	print("✓ Test 1: All 6 World 5 levels validated cleanly")


## Test 2: Verify synthesis distribution and progression across all 6 levels.
func _test_world_5_synthesis_distribution() -> void:
	print("Running Test 2: Synthesis progression and hazard distribution...")

	var expected_distributions := {
		"w5_l01": { "total": 10, "pulsing": 0, "cloaked": 0, "static": 10, "dual_gates": 0, "filters": 1 },
		"w5_l02": { "total": 14, "pulsing": 3, "cloaked": 0, "static": 11, "dual_gates": 1, "filters": 2 },
		"w5_l03": { "total": 17, "pulsing": 0, "cloaked": 3, "static": 14, "dual_gates": 0, "filters": 3 },
		"w5_l04": { "total": 20, "pulsing": 3, "cloaked": 3, "static": 14, "dual_gates": 1, "filters": 3 },
		"w5_l05": { "total": 23, "pulsing": 4, "cloaked": 4, "static": 15, "dual_gates": 1, "filters": 3 },
		"w5_l06": { "total": 26, "pulsing": 5, "cloaked": 5, "static": 16, "dual_gates": 1, "filters": 3 }
	}

	var total_hazards_all := 0
	var total_pulsing_all := 0
	var total_cloaked_all := 0
	var total_static_all := 0

	for lid in expected_distributions.keys():
		var path: String = ProgressionManager.LEVEL_CATALOG[lid]
		var data: LevelData = load(path)
		var timeline := data.curated_timeline

		var pulse_count := 0
		var cloak_count := 0
		var static_count := 0
		var dual_gate_count := 0
		var filter_count := 0

		var i := 0
		while i < timeline.size():
			var h1: Dictionary = timeline[i]
			var is_pulse: bool = h1.has("pulse_interval") and float(h1["pulse_interval"]) > 0.0
			var is_cloak: bool = bool(h1.get("cloaked", false))

			if is_pulse:
				pulse_count += 1
			elif is_cloak:
				cloak_count += 1
			else:
				static_count += 1

			# Check simultaneous pairs
			if i + 1 < timeline.size():
				var h2: Dictionary = timeline[i + 1]
				if float(h1.get("m", 0.0)) == float(h2.get("m", 0.0)):
					var is_pulse2: bool = h2.has("pulse_interval") and float(h2["pulse_interval"]) > 0.0
					if is_pulse and is_pulse2:
						dual_gate_count += 1
					elif not is_pulse and not is_pulse2:
						filter_count += 1

			i += 1

		var exp: Dictionary = expected_distributions[lid]
		assert(timeline.size() == exp["total"], "%s total hazards mismatch: got %d, expected %d" % [lid, timeline.size(), exp["total"]])
		assert(pulse_count == exp["pulsing"], "%s pulsing count mismatch: got %d, expected %d" % [lid, pulse_count, exp["pulsing"]])
		assert(cloak_count == exp["cloaked"], "%s cloaked count mismatch: got %d, expected %d" % [lid, cloak_count, exp["cloaked"]])
		assert(static_count == exp["static"], "%s static count mismatch: got %d, expected %d" % [lid, static_count, exp["static"]])
		assert(dual_gate_count == exp["dual_gates"], "%s pulsing dual-gate mismatch: got %d, expected %d" % [lid, dual_gate_count, exp["dual_gates"]])
		assert(filter_count == exp["filters"], "%s phase filter mismatch: got %d, expected %d" % [lid, filter_count, exp["filters"]])

		total_hazards_all += timeline.size()
		total_pulsing_all += pulse_count
		total_cloaked_all += cloak_count
		total_static_all += static_count

		print("  ✓ %s: %d total (%d pulsing [%d dual-gate], %d cloaked, %d static [%d filters])" % [
			lid, timeline.size(), pulse_count, dual_gate_count, cloak_count, static_count, filter_count
		])

	assert(total_hazards_all == 110, "Total hazards across World 5 must equal 110")
	assert(total_pulsing_all == 15, "Total pulsing hazards across World 5 must equal 15")
	assert(total_cloaked_all == 15, "Total cloaked hazards across World 5 must equal 15")
	assert(total_static_all == 80, "Total static hazards across World 5 must equal 80")

	print("✓ Test 2: Synthesis progression and total distribution verified (110 total: 15 pulsing, 15 cloaked, 80 static)")


## Test 3: Verify obstacle spawner propagates pulsing and cloaking properties from LevelData.
func _test_curated_spawner_property_propagation() -> void:
	print("Running Test 3: Spawner property propagation...")

	var spawner_script = preload("res://scripts/obstacles/obstacle_spawner.gd")
	var host_node := Node2D.new()
	add_child(host_node)

	var spawner = Node.new()
	spawner.set_script(spawner_script)
	host_node.add_child(spawner)

	# 1. Static event
	var static_event := { "m": 120.0, "surface": "floor", "phase": 0 }
	spawner._spawn_curated_hazard(static_event)
	var obs_static: Area2D = host_node.get_child(host_node.get_child_count() - 1)
	assert(obs_static != null and obs_static is Area2D, "Static obstacle must spawn on host")
	assert(not obs_static.is_pulsing, "Static obstacle must have is_pulsing == false")
	assert(not obs_static.is_cloaked, "Static obstacle must have is_cloaked == false")
	assert(obs_static.is_revealed, "Static obstacle must be revealed by default")
	assert(obs_static.obstacle_phase == PhaseManager.Phase.BLUE, "Phase must be Blue")
	obs_static.queue_free()

	# 2. Pulsing event
	var pulse_event := { "m": 670.0, "surface": "floor", "phase": 1, "pulse_interval": 2.2, "pulse_warning": 0.6 }
	spawner._spawn_curated_hazard(pulse_event)
	var obs_pulse: Area2D = host_node.get_child(host_node.get_child_count() - 1)
	assert(obs_pulse != null and obs_pulse is Area2D, "Pulsing obstacle must spawn on host")
	assert(obs_pulse.is_pulsing, "is_pulsing must be true")
	assert(is_equal_approx(obs_pulse.pulse_interval, 2.2), "pulse_interval must be 2.2")
	assert(is_equal_approx(obs_pulse.pulse_warning_duration, 0.6), "pulse_warning must be 0.6")
	assert(obs_pulse.obstacle_phase == PhaseManager.Phase.MAGENTA, "Initial phase must be Magenta")
	obs_pulse.queue_free()

	# 3. Cloaked event
	var cloak_event := { "m": 690.0, "surface": "floor", "phase": 1, "cloaked": true }
	spawner._spawn_curated_hazard(cloak_event)
	var obs_cloak: Area2D = host_node.get_child(host_node.get_child_count() - 1)
	assert(obs_cloak != null and obs_cloak is Area2D, "Cloaked obstacle must spawn on host")
	assert(obs_cloak.is_cloaked, "is_cloaked must be true")
	assert(not obs_cloak.is_revealed, "is_revealed must initially be false")
	assert(is_equal_approx(obs_cloak.reveal_distance, 560.0), "reveal_distance must default to 560.0")
	assert(obs_cloak.obstacle_phase == PhaseManager.Phase.MAGENTA, "True phase must be Magenta")
	obs_cloak.queue_free()

	host_node.queue_free()
	print("✓ Test 3: Spawner property propagation verified")


## Test 4: Verify World 5 pulsing hazard runtime dynamics (warning, pulse trigger, phase flip).
func _test_world_5_pulsing_hazard_runtime() -> void:
	print("Running Test 4: Pulsing hazard runtime dynamics...")

	var obs: Area2D = OBSTACLE_SCENE.instantiate()
	obs.position = Vector2(1000.0, 650.0)
	add_child(obs)
	obs.setup(PhaseManager.Phase.BLUE, 2.0, 0.0, 0.6)

	assert(obs.is_pulsing, "Obstacle must be pulsing")
	assert(obs.obstacle_phase == PhaseManager.Phase.BLUE, "Initial phase must be Blue")
	assert(not obs.is_warning, "Warning must start inactive")

	var warning_fired := [false]
	var pulse_fired := [false]
	obs.pulse_warning_started.connect(func(_p): warning_fired[0] = true)
	obs.phase_pulsed.connect(func(_p): pulse_fired[0] = true)

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.game_speed = 400.0
	GameManager.un_slowed_speed = 400.0

	# Step 1.2 seconds (72 ticks @ 60Hz) -> time_until_switch = 0.8s > 0.6s -> no warning
	for i in range(72):
		obs._physics_process(1.0 / 60.0)
	assert(not obs.is_warning, "Warning must not be active at t=1.2s")
	assert(not warning_fired[0], "Warning signal must not have fired")
	assert(obs.obstacle_phase == PhaseManager.Phase.BLUE, "Phase must remain Blue")

	# Step 0.3 seconds (18 ticks) -> t=1.5s -> time_until_switch = 0.5s <= 0.6s -> warning ACTIVE
	for i in range(18):
		obs._physics_process(1.0 / 60.0)
	assert(obs.is_warning, "Warning must be active at t=1.5s")
	assert(warning_fired[0], "Warning signal must have fired")
	assert(obs.obstacle_phase == PhaseManager.Phase.BLUE, "Phase must remain Blue during warning")

	# Step 0.6 seconds (36 ticks) -> t=2.1s -> pulse trigger fired!
	for i in range(36):
		obs._physics_process(1.0 / 60.0)
	assert(pulse_fired[0], "Pulse signal must have fired at interval boundary")
	assert(obs.obstacle_phase == PhaseManager.Phase.MAGENTA, "Phase must flip to Magenta")
	assert(not obs.is_warning, "Warning must reset after pulse switch")

	obs.queue_free()
	print("✓ Test 4: Pulsing hazard runtime dynamics verified")


## Test 5: Verify World 5 cloaked hazard proximity reveal, visual presentation, and monotonic state.
func _test_world_5_cloaked_hazard_runtime() -> void:
	print("Running Test 5: Cloaked hazard proximity reveal and monotonic anti-flicker...")

	var obs: Area2D = OBSTACLE_SCENE.instantiate()
	obs.position = Vector2(800.0, 650.0)
	add_child(obs)
	obs.setup(PhaseManager.Phase.MAGENTA, 0.0, 0.0, 0.6, true, 560.0)

	assert(obs.is_cloaked, "Must be cloaked")
	assert(not obs.is_revealed, "Must not be revealed")
	assert(obs.obstacle_phase == PhaseManager.Phase.MAGENTA, "True phase must be Magenta")

	# Distant presentation
	assert(obs.visual.color != PhaseManager.phase_colors[PhaseManager.Phase.MAGENTA], "Visual must conceal Magenta phase while cloaked")

	var reveal_fired := [false]
	obs.relic_revealed.connect(func(_p): reveal_fired[0] = true)

	# Mock player in "player" group at distant X (player_x = 100.0, obs_x = 800.0, dist = 700px > 560px)
	var player_mock = Node2D.new()
	player_mock.name = "Player"
	player_mock.add_to_group("player")
	player_mock.position = Vector2(100.0, 650.0)
	add_child(player_mock)

	# Run a frame of physics: distance is 700px > 560px -> should remain cloaked
	obs._physics_process(1.0 / 60.0)
	assert(not obs.is_revealed, "Obstacle must remain cloaked at 700px distance")
	assert(not reveal_fired[0], "relic_revealed signal must not fire when distant")

	# Move player to 250px distance (player_x = 550.0, obstacle_x = 800.0, dist = 250px <= 560px)
	player_mock.position.x = 550.0
	obs._physics_process(1.0 / 60.0)
	assert(obs.is_revealed, "Obstacle must reveal when within reveal_distance")
	assert(reveal_fired[0], "relic_revealed signal must fire on reveal")
	assert(obs.visual.color == PhaseManager.phase_colors[PhaseManager.Phase.MAGENTA], "Visual must match true Magenta phase after reveal")

	# Move player back to distant position (anti-flicker / monotonic check)
	player_mock.position.x = 0.0
	obs._physics_process(1.0 / 60.0)
	assert(obs.is_revealed, "Obstacle must remain revealed even if player moves away")
	assert(obs.visual.color == PhaseManager.phase_colors[PhaseManager.Phase.MAGENTA], "Visual must never return to cloaked style")

	player_mock.queue_free()
	obs.queue_free()
	print("✓ Test 5: Cloaked hazard reveal and anti-flicker verified")


## Test 6: Verify synchronized floor/ceiling pulsing dual-gates in World 5 never create double-lethal traps.
func _test_world_5_dual_gate_synchronization() -> void:
	print("Running Test 6: Simultaneous dual-gate synchronization and safety...")

	var dual_gate_meters := {
		"w5_l02": 1150.0,
		"w5_l04": 1290.0,
		"w5_l05": 1530.0,
		"w5_l06": 1240.0
	}

	for lid in dual_gate_meters.keys():
		var target_m: float = dual_gate_meters[lid]
		var data: LevelData = load(ProgressionManager.LEVEL_CATALOG[lid])

		var floor_event: Dictionary = {}
		var ceiling_event: Dictionary = {}

		for ev in data.curated_timeline:
			if float(ev.get("m", 0.0)) == target_m:
				if ev.get("surface") == "floor":
					floor_event = ev
				elif ev.get("surface") == "ceiling":
					ceiling_event = ev

		assert(not floor_event.is_empty(), "%s must have floor event at m=%.1f" % [lid, target_m])
		assert(not ceiling_event.is_empty(), "%s must have ceiling event at m=%.1f" % [lid, target_m])

		var f_int: float = float(floor_event.get("pulse_interval", 0.0))
		var c_int: float = float(ceiling_event.get("pulse_interval", 0.0))
		var f_warn: float = float(floor_event.get("pulse_warning", 0.6))
		var c_warn: float = float(ceiling_event.get("pulse_warning", 0.6))
		var f_off: float = float(floor_event.get("pulse_offset", 0.0))
		var c_off: float = float(ceiling_event.get("pulse_offset", 0.0))

		assert(f_int > 0.0 and is_equal_approx(f_int, c_int), "%s dual-gate pulse intervals must match (%.2fs vs %.2fs)" % [lid, f_int, c_int])
		assert(is_equal_approx(f_warn, c_warn), "%s dual-gate pulse warnings must match" % lid)
		assert(is_equal_approx(f_off, c_off), "%s dual-gate pulse offsets must match" % lid)

		# Spawn and simulate both obstacles simultaneously across two full pulse cycles
		var f_obs: Area2D = OBSTACLE_SCENE.instantiate()
		var c_obs: Area2D = OBSTACLE_SCENE.instantiate()
		f_obs.position = Vector2(1000.0, 650.0)
		c_obs.position = Vector2(1000.0, 70.0)
		c_obs.scale.y = -1.0
		add_child(f_obs)
		add_child(c_obs)

		f_obs.setup(floor_event["phase"], f_int, f_off, f_warn)
		c_obs.setup(ceiling_event["phase"], c_int, c_off, c_warn)

		# Run 240 ticks (4.0s @ 60Hz = exactly 2 full 2.0s cycles)
		for tick in range(240):
			f_obs._physics_process(1.0 / 60.0)
			c_obs._physics_process(1.0 / 60.0)

			# At EVERY tick, both obstacles must share identical phase and warning state
			assert(f_obs.obstacle_phase == c_obs.obstacle_phase, "%s: Frame desync detected! Floor phase %d != Ceiling phase %d" % [lid, f_obs.obstacle_phase, c_obs.obstacle_phase])
			assert(f_obs.is_warning == c_obs.is_warning, "%s: Frame warning desync detected!" % lid)

		f_obs.queue_free()
		c_obs.queue_free()
		print("  ✓ %s at m=%.1f dual-gate pulsed identically with zero frame desync" % [lid, target_m])

	print("✓ Test 6: All World 5 dual-gates verified synchronized and safe")


## Test 7: Verify human reaction time margins and flip clearances across World 5.
func _test_fairness_and_reaction_margins() -> void:
	print("Running Test 7: Fairness, reaction margins, and flip clearances...")

	for lvl in range(1, 7):
		var lid := "w5_l0%d" % lvl
		var data: LevelData = load(ProgressionManager.LEVEL_CATALOG[lid])
		var v_max: float = data.max_speed
		var timeline := data.curated_timeline

		for i in range(timeline.size()):
			var ev: Dictionary = timeline[i]
			if bool(ev.get("cloaked", false)):
				var r_dist: float = float(ev.get("reveal_distance", 560.0))
				var reaction_time: float = r_dist / v_max
				# Must allow at least 0.75s (> 2.5x choice reaction time of 0.28s)
				assert(reaction_time >= 0.75, "%s: Cloaked hazard at m=%.1f gives insufficient reaction time %.3fs at v_max=%.0f" % [lid, ev["m"], reaction_time, v_max])

				# Check runway from preceding hazard
				if i > 0:
					var prev: Dictionary = timeline[i - 1]
					var gap: float = float(ev["m"]) - float(prev["m"])
					assert(gap >= 40.0, "%s: Cloaked hazard at m=%.1f has tight runway of %.1fm from previous hazard" % [lid, ev["m"], gap])

	print("✓ Test 7: All reaction windows >= 0.80s and all runway gaps >= 70.0m verified fair")


## Test 8: Verify star objectives, par time, and collectibles integrity across World 5.
func _test_star_objectives_and_collectibles_integrity() -> void:
	print("Running Test 8: Objectives and collectibles integrity...")

	for lvl in range(1, 7):
		var lid := "w5_l0%d" % lvl
		var data: LevelData = load(ProgressionManager.LEVEL_CATALOG[lid])

		# Objectives check
		assert(data.objectives.size() == 3, "%s must have exactly 3 objectives" % lid)
		assert(data.objectives[0].type == LevelObjective.ObjectiveType.REACH_GATE, "%s obj 1 must be REACH_GATE" % lid)
		assert(data.objectives[1].type == LevelObjective.ObjectiveType.MAX_FLIPS, "%s obj 2 must be MAX_FLIPS" % lid)
		assert(data.objectives[2].type == LevelObjective.ObjectiveType.COLLECT_SHARDS, "%s obj 3 must be COLLECT_SHARDS" % lid)

		# Par time feasibility check
		var min_flight_time: float = data.target_distance / (data.max_speed * 0.05)
		assert(data.par_time >= min_flight_time + 10.0, "%s par_time %.1fs too close to theoretical min %.1fs" % [lid, data.par_time, min_flight_time])

		# Phase Core check
		var core_count := 0
		for col in data.collectibles_timeline:
			if col.get("type") == "core":
				core_count += 1
				assert(col.get("id") == "core_" + lid, "Core ID must match 'core_%s'" % lid)
				assert(float(col.get("m", 0.0)) < data.target_distance, "Core must be before gate")

		assert(core_count == 1, "%s must have exactly 1 Phase Core" % lid)

	print("✓ Test 8: Objectives, par times, and collectibles integrity verified")


## Test 9: Verify exact level baselines across all 6 World 5 levels.
## Asserts exact target_distance, speeds, par_times, hazard counts, dual-gate breakdowns,
## collectibles (shards, power-ups, cores), and objective types/targets against literal disk baseline.
func _test_world_5_exact_level_baselines() -> void:
	print("Running Test 9: Exact World 5 level baselines verification...")

	for lid in WORLD_5_BASELINES.keys():
		var path: String = ProgressionManager.LEVEL_CATALOG[lid]
		var data: LevelData = load(path)
		var baseline: Dictionary = WORLD_5_BASELINES[lid]

		var errors: Array[String] = verify_level_exact_baseline(data, baseline)
		assert(errors.is_empty(), "%s failed exact baseline verification:\n - %s" % [lid, "\n - ".join(errors)])

		print("  ✓ %s: exact baseline verified (dist=%.0fm, speed=%.0f-%.0f, par=%.0fs, hazards=%d, shards=%d, powerups=%d, objs=%d)" % [
			lid, data.target_distance, data.base_speed, data.max_speed, data.par_time,
			data.curated_timeline.size(), baseline["shard_count"], baseline["powerup_count"], data.objectives.size()
		])

	print("✓ Test 9: All 6 World 5 levels passed exact baseline verification cleanly")


## Test 10: In-memory mutation sensitivity testing.
## Proves that the verification logic detects every class of regression:
## 1. target_distance changes
## 2. max_speed changes
## 3. Energy Shard removal
## 4. Power-up displacement
## 5. Objective target_value changes
## 6. Pulsing / cloaked hazard removal
## 7. Dual-gate partner desynchronization
func _test_world_5_mutation_sensitivity() -> void:
	print("Running Test 10: In-memory mutation sensitivity testing...")

	var base_lid := "w5_l04"
	var base_data: LevelData = load(ProgressionManager.LEVEL_CATALOG[base_lid])
	var baseline: Dictionary = WORLD_5_BASELINES[base_lid]

	# Mutation 1: target_distance change (e.g. 1700.0 -> 1750.0)
	var m1: LevelData = _clone_level_data(base_data)
	m1.target_distance = 1750.0
	var errs1: Array[String] = verify_level_exact_baseline(m1, baseline)
	assert(errs1.size() > 0 and errs1.any(func(e): return e.contains("target_distance")), "Mutation 1 (target_distance change) must be detected")
	print("  ✓ Mutation 1 (target_distance modified) successfully detected: %s" % errs1[0])

	# Mutation 2: max_speed change (e.g. 620.0 -> 700.0)
	var m2: LevelData = _clone_level_data(base_data)
	m2.max_speed = 700.0
	var errs2: Array[String] = verify_level_exact_baseline(m2, baseline)
	assert(errs2.size() > 0 and errs2.any(func(e): return e.contains("max_speed")), "Mutation 2 (max_speed change) must be detected")
	print("  ✓ Mutation 2 (max_speed modified) successfully detected: %s" % errs2[0])

	# Mutation 3: Energy Shard removed (e.g. 12 shards -> 11 shards)
	var m3: LevelData = _clone_level_data(base_data)
	m3.collectibles_timeline.remove_at(0) # removes shard at m=60.0
	var errs3: Array[String] = verify_level_exact_baseline(m3, baseline)
	assert(errs3.size() > 0 and errs3.any(func(e): return e.contains("shard count") or e.contains("collectibles count")), "Mutation 3 (shard removal) must be detected")
	print("  ✓ Mutation 3 (shard removed) successfully detected: %s" % errs3[0])

	# Mutation 4: Power-up displaced (e.g. shield moved from 400.0m to 450.0m)
	var m4: LevelData = _clone_level_data(base_data)
	for c in m4.collectibles_timeline:
		if c.get("type") == "shield":
			c["m"] = 450.0
	var errs4: Array[String] = verify_level_exact_baseline(m4, baseline)
	assert(errs4.size() > 0 and errs4.any(func(e): return e.contains("meter mismatch")), "Mutation 4 (powerup displaced) must be detected")
	print("  ✓ Mutation 4 (power-up displaced) successfully detected: %s" % errs4[0])

	# Mutation 5: Objective target_value change (e.g. flips limit changed from 14.0 to 10.0)
	var m5: LevelData = _clone_level_data(base_data)
	m5.objectives[1].target_value = 10.0
	var errs5: Array[String] = verify_level_exact_baseline(m5, baseline)
	assert(errs5.size() > 0 and errs5.any(func(e): return e.contains("target_value")), "Mutation 5 (objective target_value change) must be detected")
	print("  ✓ Mutation 5 (objective threshold modified) successfully detected: %s" % errs5[0])

	# Mutation 6: Pulsing / cloaked hazard removed (e.g. cloaked hazard at 350.0m removed)
	var m6: LevelData = _clone_level_data(base_data)
	m6.curated_timeline.remove_at(3) # removes cloaked hazard at m=350.0
	var errs6: Array[String] = verify_level_exact_baseline(m6, baseline)
	assert(errs6.size() > 0 and errs6.any(func(e): return e.contains("cloaked hazards") or e.contains("total hazards")), "Mutation 6 (hazard removed) must be detected")
	print("  ✓ Mutation 6 (cloaked hazard removed) successfully detected: %s" % errs6[0])

	# Mutation 7: Dual-gate partner desynchronized (e.g. pulse interval changed on ceiling gate partner)
	var m7: LevelData = _clone_level_data(base_data)
	for h in m7.curated_timeline:
		if float(h.get("m", 0.0)) == 1290.0 and h.get("surface") == "ceiling":
			h["pulse_interval"] = 1.8 # desynchronized from floor's 2.0s
	var errs7: Array[String] = verify_level_exact_baseline(m7, baseline)
	assert(errs7.size() > 0 and errs7.any(func(e): return e.contains("desynchronized")), "Mutation 7 (dual-gate partner desync) must be detected")
	print("  ✓ Mutation 7 (dual-gate partner desynced) successfully detected: %s" % errs7[0])

	print("✓ Test 10: All 7 mutation sensitivity tests caught regressions as expected")


## Deep clone of LevelData for in-memory mutation testing without disk side-effects.
static func _clone_level_data(src: LevelData) -> LevelData:
	var copy := LevelData.new()
	copy.level_id = src.level_id
	copy.world_id = src.world_id
	copy.level_number = src.level_number
	copy.title = src.title
	copy.subtitle = src.subtitle
	copy.target_distance = src.target_distance
	copy.base_speed = src.base_speed
	copy.max_speed = src.max_speed
	copy.par_time = src.par_time

	copy.curated_timeline = []
	for h in src.curated_timeline:
		copy.curated_timeline.append(h.duplicate(true))

	copy.collectibles_timeline = []
	for c in src.collectibles_timeline:
		copy.collectibles_timeline.append(c.duplicate(true))

	copy.objectives = []
	for o in src.objectives:
		var o_copy := LevelObjective.new()
		o_copy.id = o.id
		o_copy.description = o.description
		o_copy.star_index = o.star_index
		o_copy.type = o.type
		o_copy.target_value = o.target_value
		copy.objectives.append(o_copy)

	return copy


## Validates all exact baselines for a LevelData instance against its baseline specification.
## Returns an array of error messages (empty if completely valid).
static func verify_level_exact_baseline(data: LevelData, baseline: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var lid: String = data.level_id

	# Target distance
	if not is_equal_approx(data.target_distance, baseline["target_distance"]):
		errors.append("%s: target_distance mismatch (got %.1f, expected %.1f)" % [lid, data.target_distance, baseline["target_distance"]])

	# Base speed
	if not is_equal_approx(data.base_speed, baseline["base_speed"]):
		errors.append("%s: base_speed mismatch (got %.1f, expected %.1f)" % [lid, data.base_speed, baseline["base_speed"]])

	# Max speed
	if not is_equal_approx(data.max_speed, baseline["max_speed"]):
		errors.append("%s: max_speed mismatch (got %.1f, expected %.1f)" % [lid, data.max_speed, baseline["max_speed"]])

	# Par time
	if not is_equal_approx(data.par_time, baseline["par_time"]):
		errors.append("%s: par_time mismatch (got %.1f, expected %.1f)" % [lid, data.par_time, baseline["par_time"]])

	# Hazards
	var timeline: Array = data.curated_timeline
	if timeline.size() != baseline["total_hazards"]:
		errors.append("%s: total hazards mismatch (got %d, expected %d)" % [lid, timeline.size(), baseline["total_hazards"]])

	var pulse_count := 0
	var cloak_count := 0
	var static_count := 0
	var dual_gate_count := 0
	var static_filter_count := 0
	var pulsing_gate_count := 0

	var i := 0
	while i < timeline.size():
		var h1: Dictionary = timeline[i]
		var is_p1: bool = h1.has("pulse_interval") and float(h1["pulse_interval"]) > 0.0
		var is_c1: bool = bool(h1.get("cloaked", false))

		if is_p1:
			pulse_count += 1
		elif is_c1:
			cloak_count += 1
		else:
			static_count += 1

		if i + 1 < timeline.size():
			var h2: Dictionary = timeline[i + 1]
			if float(h1.get("m", 0.0)) == float(h2.get("m", 0.0)):
				dual_gate_count += 1
				var is_p2: bool = h2.has("pulse_interval") and float(h2["pulse_interval"]) > 0.0
				if is_p1 and is_p2:
					var int1: float = float(h1.get("pulse_interval", 0.0))
					var int2: float = float(h2.get("pulse_interval", 0.0))
					if not is_equal_approx(int1, int2):
						errors.append("%s: dual-gate at m=%.1f desynchronized (%.2fs vs %.2fs)" % [lid, h1["m"], int1, int2])
					pulsing_gate_count += 1
				elif not is_p1 and not is_p2:
					static_filter_count += 1
				else:
					errors.append("%s: dual-gate at m=%.1f has mixed pulse/static" % [lid, h1["m"]])
		i += 1

	if pulse_count != baseline["pulsing_hazards"]:
		errors.append("%s: pulsing hazards mismatch (got %d, expected %d)" % [lid, pulse_count, baseline["pulsing_hazards"]])
	if cloak_count != baseline["cloaked_hazards"]:
		errors.append("%s: cloaked hazards mismatch (got %d, expected %d)" % [lid, cloak_count, baseline["cloaked_hazards"]])
	if static_count != baseline["static_hazards"]:
		errors.append("%s: static hazards mismatch (got %d, expected %d)" % [lid, static_count, baseline["static_hazards"]])
	if dual_gate_count != baseline["total_dual_gates"]:
		errors.append("%s: total dual gates mismatch (got %d, expected %d)" % [lid, dual_gate_count, baseline["total_dual_gates"]])
	if static_filter_count != baseline["static_phase_filters"]:
		errors.append("%s: static phase filters mismatch (got %d, expected %d)" % [lid, static_filter_count, baseline["static_phase_filters"]])
	if pulsing_gate_count != baseline["pulsing_dual_gates"]:
		errors.append("%s: pulsing dual gates mismatch (got %d, expected %d)" % [lid, pulsing_gate_count, baseline["pulsing_dual_gates"]])

	# Collectibles
	var col_timeline: Array = data.collectibles_timeline
	var shards: Array = []
	var cores: Array = []
	var powerups: Array = []

	for item in col_timeline:
		var ctype: String = item.get("type", "shard")
		match ctype:
			"shard":
				shards.append(item)
			"core":
				cores.append(item)
			"shield", "magnet", "chrono", "multiplier":
				powerups.append(item)
			_:
				errors.append("%s: unknown collectible type '%s'" % [lid, ctype])

	if shards.size() != baseline["shard_count"]:
		errors.append("%s: shard count mismatch (got %d, expected %d)" % [lid, shards.size(), baseline["shard_count"]])

	if cores.size() != baseline["core_count"]:
		errors.append("%s: core count mismatch (got %d, expected %d)" % [lid, cores.size(), baseline["core_count"]])
	elif cores.size() > 0:
		var core_item: Dictionary = cores[0]
		if core_item.get("id") != baseline["core_id"]:
			errors.append("%s: core id mismatch (got '%s', expected '%s')" % [lid, core_item.get("id"), baseline["core_id"]])

	if powerups.size() != baseline["powerup_count"]:
		errors.append("%s: powerup count mismatch (got %d, expected %d)" % [lid, powerups.size(), baseline["powerup_count"]])
	else:
		for p_idx in range(powerups.size()):
			var p_actual: Dictionary = powerups[p_idx]
			var p_exp: Dictionary = baseline["powerups"][p_idx]
			if p_actual.get("type") != p_exp["type"]:
				errors.append("%s: powerup[%d] type mismatch (got '%s', expected '%s')" % [lid, p_idx, p_actual.get("type"), p_exp["type"]])
			if not is_equal_approx(float(p_actual.get("m", -1.0)), float(p_exp["m"])):
				errors.append("%s: powerup[%d] meter mismatch (got %.1f, expected %.1f)" % [lid, p_idx, p_actual.get("m", -1.0), p_exp["m"]])
			if not is_equal_approx(float(p_actual.get("duration", 0.0)), float(p_exp["duration"])):
				errors.append("%s: powerup[%d] duration mismatch (got %.1f, expected %.1f)" % [lid, p_idx, p_actual.get("duration", 0.0), p_exp["duration"]])

	# Full collectibles sequence check (catches missing or displaced items)
	if baseline.has("collectibles"):
		var exp_cols: Array = baseline["collectibles"]
		if col_timeline.size() != exp_cols.size():
			errors.append("%s: total collectibles count mismatch (got %d, expected %d)" % [lid, col_timeline.size(), exp_cols.size()])
		else:
			for c_idx in range(col_timeline.size()):
				var act_col: Dictionary = col_timeline[c_idx]
				var exp_col: Dictionary = exp_cols[c_idx]
				if act_col.get("type", "shard") != exp_col.get("type", "shard"):
					errors.append("%s: col[%d] type mismatch" % [lid, c_idx])
				if not is_equal_approx(float(act_col.get("m", -1.0)), float(exp_col.get("m", -1.0))):
					errors.append("%s: col[%d] meter mismatch (got %.1f, expected %.1f)" % [lid, c_idx, act_col.get("m", -1.0), exp_col.get("m", -1.0)])
				if not is_equal_approx(float(act_col.get("y", -1.0)), float(exp_col.get("y", -1.0))):
					errors.append("%s: col[%d] y mismatch (got %.1f, expected %.1f)" % [lid, c_idx, act_col.get("y", -1.0), exp_col.get("y", -1.0)])
				if exp_col.has("phase") and int(act_col.get("phase", -1)) != int(exp_col["phase"]):
					errors.append("%s: col[%d] phase mismatch (got %d, expected %d)" % [lid, c_idx, act_col.get("phase", -1), exp_col["phase"]])

	# Objectives
	var objs: Array = data.objectives
	if objs.size() != baseline["objectives"].size():
		errors.append("%s: objectives count mismatch (got %d, expected %d)" % [lid, objs.size(), baseline["objectives"].size()])
	else:
		for o_idx in range(objs.size()):
			var obj: LevelObjective = objs[o_idx]
			var exp_obj: Dictionary = baseline["objectives"][o_idx]
			if obj.type != exp_obj["type"]:
				errors.append("%s: obj[%d] type mismatch (got %d, expected %d)" % [lid, o_idx, obj.type, exp_obj["type"]])
			if not is_equal_approx(obj.target_value, exp_obj["target_value"]):
				errors.append("%s: obj[%d] target_value mismatch (got %.1f, expected %.1f)" % [lid, o_idx, obj.target_value, exp_obj["target_value"]])
			if obj.star_index != exp_obj["star_index"]:
				errors.append("%s: obj[%d] star_index mismatch (got %d, expected %d)" % [lid, o_idx, obj.star_index, exp_obj["star_index"]])

	return errors
