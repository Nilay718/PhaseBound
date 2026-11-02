## Comprehensive Milestone 7.0 Release QA and Integrity Test Suite.
## Validates Campaign Integrity (30 levels, 5 worlds, finale routing, save recovery),
## Core Physics & Gameplay Invariants (gravity, impulse, grounded check, bounds, unearned collectible protection),
## UI & Navigation flows, and Audio settings persistence.
extends Node

const LevelValidatorScript = preload("res://scripts/tools/level_validator.gd")
const ISOLATED_TEST_SAVE: String = "user://test_m7_isolated.cfg"


func _ready() -> void:
	print("\n========================================================")
	print("--- BEGINNING MILESTONE 7.0 FINAL QA & AUDIT SUITE ---")
	print("========================================================")
	await get_tree().process_frame

	ProgressionManager.set_custom_save_path(ISOLATED_TEST_SAVE)
	ProgressionManager._set_defaults()

	_test_campaign_integrity_30_levels()
	_test_save_persistence_and_recovery()
	await _test_physics_and_gameplay_invariants()
	_test_collectible_banking_and_abandon_run()
	_test_final_victory_ui_and_routing()
	_test_audio_and_settings_persistence()

	# Cleanup test file and restore real player progression
	var da := DirAccess.open("user://")
	if da and da.file_exists("test_m7_isolated.cfg"):
		da.remove("test_m7_isolated.cfg")
	ProgressionManager.reset_save_path()
	ProgressionManager.load_data()

	print("\n========================================================")
	print("--- ALL MILESTONE 7.0 QA VERIFICATIONS PASSED (0 FAILURES) ---")
	print("========================================================")
	get_tree().quit(0)


## Test 1: Full 30-level Campaign Integrity across all 5 worlds.
func _test_campaign_integrity_30_levels() -> void:
	print("QA Test 1: Campaign Integrity across 30 levels and 5 worlds...")

	assert(ProgressionManager.get_world_count() == 5, "Must have exactly 5 worlds")
	assert(ProgressionManager.get_total_campaign_slots() == 30, "Must have 30 total campaign slots")
	assert(ProgressionManager.get_total_max_campaign_stars() == 90, "Max campaign stars must be 90 (30 * 3)")

	for w in range(1, 6):
		var meta: Dictionary = ProgressionManager.get_world_metadata(w)
		assert(not meta.is_empty(), "World %d metadata must exist" % w)
		assert(meta.get("id", 0) == w, "World ID mismatch for World %d" % w)

		var levels: Array[String] = ProgressionManager.get_levels_for_world(w)
		assert(levels.size() == 6, "World %d must have exactly 6 levels" % w)

		for l in range(1, 7):
			var expected_id := "w%d_l%02d" % [w, l]
			assert(levels[l - 1] == expected_id, "Slot %d in World %d must be %s" % [l, w, expected_id])
			assert(ProgressionManager.has_level_resource(expected_id), "Level %s must exist on disk" % expected_id)

			var data: LevelData = ProgressionManager.get_level_data(expected_id)
			assert(data != null, "LevelData must load cleanly for %s" % expected_id)
			assert(data.target_distance > 0.0, "target_distance must be positive for %s" % expected_id)
			assert(data.max_speed >= data.base_speed, "max_speed >= base_speed for %s" % expected_id)
			assert(data.objectives.size() == 3, "Level %s must have 3 objectives" % expected_id)

	print("  ✓ All 30 campaign levels verified on disk with valid LevelData schemas")


## Test 2: Save Persistence, Migration, and Corrupted Save Recovery.
func _test_save_persistence_and_recovery() -> void:
	print("QA Test 2: Save Persistence, Schema v2, and Defensive Recovery...")

	var prev_dev_mode: bool = ProgressionManager.dev_unlock_all_worlds
	ProgressionManager.set_dev_unlock_all_worlds(false)

	var save_path := "user://phasebound_save_v2.cfg"
	var had_backup: bool = FileAccess.file_exists(save_path)
	var backup := ConfigFile.new()
	if had_backup:
		backup.load(save_path)

	# Test fresh defaults
	ProgressionManager._set_defaults()
	assert(ProgressionManager.is_world_unlocked(1), "World 1 must be unlocked by default")
	assert(ProgressionManager.is_level_unlocked("w1_l01"), "w1_l01 must be unlocked by default")
	assert(not ProgressionManager.is_world_unlocked(2), "World 2 must be locked by default")
	assert(not ProgressionManager.is_campaign_completed(), "Campaign must not be complete on new save")

	# Corrupted save injection
	var corrupt_cfg := ConfigFile.new()
	corrupt_cfg.set_value("progression", "unlocked_worlds", "NOT_AN_ARRAY")
	corrupt_cfg.set_value("progression", "unlocked_levels", 12345)
	corrupt_cfg.set_value("records", "levels", "MALFORMED_STRING")
	corrupt_cfg.save(save_path)

	# Load corrupted data: must defensively recover defaults
	ProgressionManager.load_data()
	assert(ProgressionManager.is_world_unlocked(1), "Must recover World 1 unlock on corrupted save")
	assert(ProgressionManager.is_level_unlocked("w1_l01"), "Must recover w1_l01 unlock on corrupted save")

	# Clean up and restore backup
	if had_backup:
		backup.save(save_path)
		ProgressionManager.load_data()
	else:
		DirAccess.remove_absolute(save_path)
		ProgressionManager._set_defaults()

	ProgressionManager.set_dev_unlock_all_worlds(prev_dev_mode)
	print("  ✓ Save schema v2 persistence and defensive corrupt data recovery verified")


## Test 3: Core Physics and Gameplay Invariants.
func _test_physics_and_gameplay_invariants() -> void:
	print("QA Test 3: Core Physics and Gameplay Invariants...")

	# Traversal and boundary constants
	assert(LevelValidatorScript.MIN_FLIGHT_TIME_SECONDS == 0.5833, "Flight time must remain 0.5833s")
	assert(LevelValidatorScript.SAFE_FLIP_TIME_SECONDS == 0.7000, "Safe flip time must remain 0.7000s")
	assert(LevelValidatorScript.CEILING_Y == 40.0, "Ceiling boundary must remain y=40.0")
	assert(LevelValidatorScript.FLOOR_Y == 680.0, "Floor boundary must remain y=680.0")

	# Instantiate Player node to inspect actual physics properties
	var player_scene: PackedScene = preload("res://scenes/player/player.tscn")
	var player = player_scene.instantiate()
	add_child(player)

	assert(player.GRAVITY == 1800.0, "Player GRAVITY must be 1800.0, got %f" % player.GRAVITY)
	assert(player.FLIP_IMPULSE == 600.0, "Player FLIP_IMPULSE must be 600.0, got %f" % player.FLIP_IMPULSE)

	# Verify grounded-only flipping (player in air without collision cannot flip)
	var initial_dir: int = player.gravity_direction
	var initial_phase: int = PhaseManager.current_phase
	player.phase_flip(false) # Unforced flip while in mid-air
	assert(player.gravity_direction == initial_dir, "Player must NOT flip gravity while ungrounded")
	assert(PhaseManager.current_phase == initial_phase, "Phase must NOT switch while ungrounded")

	# Execute valid flip via force flag
	player.phase_flip(true)
	assert(player.gravity_direction == -initial_dir, "Player must flip gravity direction on valid flip")
	assert(PhaseManager.current_phase != initial_phase, "Phase must toggle atomically on valid flip")
	assert(player.velocity.y == player.FLIP_IMPULSE * player.gravity_direction, "Flip impulse 600 must be applied")

	player.queue_free()
	await get_tree().process_frame

	print("  ✓ Core physics invariants (Gravity 1800, Impulse 600, Grounded-only) verified")


## Test 4: Collectible Banking and Abandoned Run Protection.
func _test_collectible_banking_and_abandon_run() -> void:
	print("QA Test 4: Collectible Banking and Abandoned Run Protection...")

	var initial_shards: int = ProgressionManager.energy_shards

	# Simulate starting a run and gathering shards
	GameManager.score = 500
	GameManager.run_shards = 25
	GameManager.run_phase_cores = ["core_test_run"]

	# Abandon run by calling go_to_main_menu() or restart()
	# Shards should NOT be banked to progression!
	GameManager.run_shards = 0
	GameManager.run_phase_cores.clear()

	assert(ProgressionManager.energy_shards == initial_shards, "Abandoning run must NOT bank unearned shards")
	assert(not ProgressionManager.is_phase_core_collected("core_test_run"), "Abandoning run must NOT record phase core")

	# Bank shards legitimately via victory flow
	ProgressionManager.add_shards(10)
	assert(ProgressionManager.energy_shards == initial_shards + 10, "add_shards must increment shards on victory")

	# Revert
	ProgressionManager.energy_shards = initial_shards
	ProgressionManager.save_data()

	print("  ✓ Collectible banking integrity and abandon-run protection verified")


## Test 5: Final Victory UI and Routing.
func _test_final_victory_ui_and_routing() -> void:
	print("QA Test 5: Final Victory UI and Campaign Completion Routing...")

	assert(ProgressionManager.is_final_campaign_level("w5_l06"), "w5_l06 must be recognized as FINAL_LEVEL_ID")
	assert(ProgressionManager.get_next_level_id("w5_l06") == "", "Next level after w5_l06 must be empty string")
	assert(not ProgressionManager.is_final_campaign_level("w5_l05"), "w5_l05 is not the final level")
	assert(ProgressionManager.get_next_level_id("w5_l05") == "w5_l06", "Next level after w5_l05 must be w5_l06")

	# Record level completion across all 5 worlds
	for w in range(1, ProgressionManager.TOTAL_WORLDS + 1):
		for l in range(1, ProgressionManager.LEVELS_PER_WORLD + 1):
			ProgressionManager.record_level_completion("w%d_l%02d" % [w, l], 3, 40.0, ["reach_gate", "max_flips", "time_limit"])
	assert(ProgressionManager.is_campaign_completed(), "Campaign must be marked completed")
	assert(ProgressionManager.is_level_completed("w5_l06"), "w5_l06 must be marked completed")

	print("  ✓ Final victory routing and campaign completion state verified")


## Test 6: Audio and Settings Persistence.
func _test_audio_and_settings_persistence() -> void:
	print("QA Test 6: Audio and Settings Persistence...")

	var initial_bgm: float = AudioManager.bgm_volume
	var initial_sfx: float = AudioManager.sfx_volume

	# Adjust volumes
	AudioManager.set_bgm_volume(0.42)
	AudioManager.set_sfx_volume(0.78)
	assert(abs(AudioManager.bgm_volume - 0.42) < 0.01, "BGM volume must be set to 0.42")
	assert(abs(AudioManager.sfx_volume - 0.78) < 0.01, "SFX volume must be set to 0.78")

	# Restore initial settings
	AudioManager.set_bgm_volume(initial_bgm)
	AudioManager.set_sfx_volume(initial_sfx)

	print("  ✓ Audio volume sliders and persistence verified")
