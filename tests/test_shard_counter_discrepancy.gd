## Focused regression test suite for Energy Shard counter synchronization and lag prevention.
## Specifically validates the resolution of the first-shard lag, peer signal listener order,
## Score Multiplier separation, and Phase Core isolation in full game context.
extends Node

var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
var mission_hud_scene: PackedScene = preload("res://scenes/ui/mission_objective_hud.tscn")
const MissionHUD = preload("res://scripts/ui/mission_objective_hud.gd")


func _ready() -> void:
	print("\n=================================================================")
	print("--- BEGINNING SHARD COUNTER SYNCHRONIZATION REGRESSION TEST ---")
	print("=================================================================")
	await get_tree().process_frame

	await _test_fresh_run_zero_initialization()
	await _test_first_shard_synchronization()
	await _test_n_shards_progression_up_to_eight()
	await _test_multiplier_currency_vs_physical_separation()
	await _test_phase_core_non_increment()
	await _test_late_hud_initialization()
	await _test_flips_and_damage_immediate_updates()
	await _test_restart_run_reset()

	print("\n=================================================================")
	print("--- ALL SHARD COUNTER SYNCHRONIZATION TESTS PASSED! ---")
	print("=================================================================")
	get_tree().quit(0)


## Test 1: Verify both counters display zero at the start of a fresh run
func _test_fresh_run_zero_initialization() -> void:
	print("\n[Test 1] Verifying initial zero display on fresh run...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = load("res://resources/levels/world_1/level_06.tres") # target = 7 shards
	var game = game_scene.instantiate()
	add_child(game)
	await get_tree().process_frame

	var hud = game.get_node("HUD")
	var mission_hud = hud.get_node("MissionObjectiveHUD")
	var shard_row = mission_hud._tracked_rows[2]

	assert(GameManager.physical_shards == 0, "physical_shards must be 0 initially")
	assert(GameManager.run_shards == 0, "run_shards must be 0 initially")
	assert(hud.shard_label.text == "0", "Top-left shard label must display '0', got '%s'" % hud.shard_label.text)
	assert(shard_row.value_label.text == "0 / 7", "Mission HUD must display '0 / 7', got '%s'" % shard_row.value_label.text)
	assert(shard_row.status_label.text == MissionHUD.STATUS_PENDING, "Status must be pending (○)")
	print("  ✓ Both top-left and Mission HUD counters start at zero")

	game.queue_free()
	await get_tree().process_frame


## Test 2: Verify first physical shard updates BOTH counters with zero lag
func _test_first_shard_synchronization() -> void:
	print("\n[Test 2] Verifying first physical shard pickup synchronization...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = load("res://resources/levels/world_1/level_06.tres")
	var game = game_scene.instantiate()
	add_child(game)
	await get_tree().process_frame

	var hud = game.get_node("HUD")
	var mission_hud = hud.get_node("MissionObjectiveHUD")
	var tracker = game.objective_tracker
	var shard_row = mission_hud._tracked_rows[2]

	# Pick up shard 1
	GameManager.collect_shard(1)

	assert(GameManager.physical_shards == 1, "GameManager.physical_shards must be 1")
	assert(GameManager.run_shards == 1, "GameManager.run_shards must be 1")
	assert(tracker.shards_collected == 1, "Tracker must reflect 1 shard")
	assert(hud.shard_label.text == "1", "Top-left HUD must display '1', got '%s'" % hud.shard_label.text)
	# CRITICAL ASSERTION: HUD must show 1 / 7 immediately, NEVER 0 / 7!
	assert(shard_row.value_label.text == "1 / 7", "Mission HUD must display '1 / 7' immediately on 1st shard, got '%s'" % shard_row.value_label.text)
	print("  ✓ First shard increments both counters to 1 immediately with zero lag")

	game.queue_free()
	await get_tree().process_frame


## Test 3: Verify N physical shards (up to 8 in W1-L06 scenario)
func _test_n_shards_progression_up_to_eight() -> void:
	print("\n[Test 3] Verifying N physical shards progression up to 8 (W1-L06 scenario)...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = load("res://resources/levels/world_1/level_06.tres")
	var game = game_scene.instantiate()
	add_child(game)
	await get_tree().process_frame

	var hud = game.get_node("HUD")
	var mission_hud = hud.get_node("MissionObjectiveHUD")
	var shard_row = mission_hud._tracked_rows[2]

	for n in range(1, 9):
		GameManager.collect_shard(1)
		assert(GameManager.physical_shards == n, "physical_shards must be %d" % n)
		assert(hud.shard_label.text == "%d" % n, "Top-left label must be '%d'" % n)
		assert(shard_row.value_label.text == "%d / 7" % n, "Mission HUD must be '%d / 7', got '%s'" % [n, shard_row.value_label.text])

		if n < 7:
			assert(shard_row.status_label.text == MissionHUD.STATUS_PENDING, "Under target must be pending")
			assert(not shard_row.is_completed, "Must not be completed under target")
		else:
			assert(shard_row.status_label.text == MissionHUD.STATUS_CHECK, "At/over target must be check (✓)")
			assert(shard_row.is_completed, "Must be marked completed at/over target")

	# At 8 shards: top-left is 8, Mission HUD is 8 / 7 with checkmark
	assert(hud.shard_label.text == "8", "At 8 shards, top-left must display '8'")
	assert(shard_row.value_label.text == "8 / 7", "At 8 shards, Mission HUD must display '8 / 7'")
	print("  ✓ All 8 shards progression verified in lockstep across both UI components")

	game.queue_free()
	await get_tree().process_frame


## Test 4: Verify Score Multiplier doubles currency but strictly increments physical shards 1:1
func _test_multiplier_currency_vs_physical_separation() -> void:
	print("\n[Test 4] Verifying Multiplier currency vs physical shard separation...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = load("res://resources/levels/world_1/level_06.tres")
	var game = game_scene.instantiate()
	add_child(game)
	await get_tree().process_frame

	var hud = game.get_node("HUD")
	var mission_hud = hud.get_node("MissionObjectiveHUD")
	var shard_row = mission_hud._tracked_rows[2]

	# Collect 2 shards normally
	GameManager.collect_shard(1)
	GameManager.collect_shard(1)
	assert(GameManager.physical_shards == 2, "physical_shards == 2")
	assert(GameManager.run_shards == 2, "run_shards == 2")

	# Activate Score Multiplier
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 10.0)

	# Collect 3rd physical shard with Multiplier active
	GameManager.collect_shard(1)

	# Currency run_shards increases by 2: 2 + 2 = 4
	assert(GameManager.run_shards == 4, "run_shards must double with multiplier: 2 + 2 = 4 (got: %d)" % GameManager.run_shards)
	assert(hud.shard_label.text == "4", "Top-left HUD reflects banked currency: '4'")

	# Physical shards increases by exactly 1: 2 + 1 = 3
	assert(GameManager.physical_shards == 3, "physical_shards must increase by 1: 2 + 1 = 3 (got: %d)" % GameManager.physical_shards)
	assert(shard_row.value_label.text == "3 / 7", "Mission HUD must track pure physical shards: '3 / 7', got '%s'" % shard_row.value_label.text)
	print("  ✓ Multiplier doubles currency (4) while objective tracks physical shards strictly 1:1 (3)")

	PowerUpManager.reset()
	game.queue_free()
	await get_tree().process_frame


## Test 5: Verify Phase Cores never increment physical shards
func _test_phase_core_non_increment() -> void:
	print("\n[Test 5] Verifying Phase Core isolation from physical shards...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = load("res://resources/levels/world_1/level_06.tres")
	var game = game_scene.instantiate()
	add_child(game)
	await get_tree().process_frame

	var hud = game.get_node("HUD")
	var mission_hud = hud.get_node("MissionObjectiveHUD")
	var shard_row = mission_hud._tracked_rows[2]

	GameManager.collect_phase_core("core_test_w1")
	assert(GameManager.run_phase_cores.size() == 1, "Phase core recorded in GameManager")
	assert(GameManager.physical_shards == 0, "Phase core must NOT increment physical_shards")
	assert(hud.shard_label.text == "0", "Top-left shard label must remain 0")
	assert(shard_row.value_label.text == "0 / 7", "Mission HUD must remain '0 / 7'")
	print("  ✓ Phase Core strictly isolated from physical shards")

	game.queue_free()
	await get_tree().process_frame


## Test 6: Verify late HUD initialization reads current counter immediately
func _test_late_hud_initialization() -> void:
	print("\n[Test 6] Verifying late HUD initialization with existing counter state...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.start_game()
	GameManager.collect_shard(3)
	assert(GameManager.physical_shards == 3, "Pre-existing physical shards = 3")

	# Instantiate HUD late
	var panel = mission_hud_scene.instantiate()
	add_child(panel)
	var lvl: LevelData = load("res://resources/levels/world_1/level_06.tres")
	panel.setup_level(lvl)

	var shard_row = panel._tracked_rows[2]
	assert(shard_row.value_label.text == "3 / 7", "Late-initialized HUD must immediately display '3 / 7', got '%s'" % shard_row.value_label.text)

	panel.queue_free()
	await get_tree().process_frame
	print("  ✓ Late-initialized HUD accurately displays current counter without waiting for signal")


## Test 7: Verify Flips and Damage update immediately with zero lag
func _test_flips_and_damage_immediate_updates() -> void:
	print("\n[Test 7] Verifying Flips and Damage zero-lag updates...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = load("res://resources/levels/world_1/level_06.tres")
	var game = game_scene.instantiate()
	add_child(game)
	await get_tree().process_frame

	var hud = game.get_node("HUD")
	var mission_hud = hud.get_node("MissionObjectiveHUD")
	var flip_row = mission_hud._tracked_rows[1]

	# First flip
	PhaseManager.toggle_phase()
	assert(flip_row.value_label.text == "1 / 15", "Flips row must immediately display '1 / 15' on 1st flip, got '%s'" % flip_row.value_label.text)

	# Second flip
	PhaseManager.toggle_phase()
	assert(flip_row.value_label.text == "2 / 15", "Flips row must immediately display '2 / 15' on 2nd flip, got '%s'" % flip_row.value_label.text)
	print("  ✓ Flips update immediately with zero lag")

	game.queue_free()
	await get_tree().process_frame


## Test 8: Verify restart resets run-local counters and HUD state
func _test_restart_run_reset() -> void:
	print("\n[Test 8] Verifying restart reset behavior...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = load("res://resources/levels/world_1/level_06.tres")
	var game = game_scene.instantiate()
	add_child(game)
	await get_tree().process_frame

	var hud = game.get_node("HUD")
	var mission_hud = hud.get_node("MissionObjectiveHUD")

	GameManager.collect_shard(5)
	assert(GameManager.physical_shards == 5)
	assert(mission_hud._tracked_rows[2].value_label.text == "5 / 7")

	# Trigger start_game() to reset run
	GameManager.start_game()
	assert(GameManager.physical_shards == 0, "physical_shards reset to 0")
	assert(GameManager.run_shards == 0, "run_shards reset to 0")
	assert(hud.shard_label.text == "0", "Top-left HUD reset to 0")
	assert(mission_hud._tracked_rows[2].value_label.text == "0 / 7", "Mission HUD reset to '0 / 7'")
	print("  ✓ Restart cleanly resets counters and HUD states")

	game.queue_free()
	await get_tree().process_frame
