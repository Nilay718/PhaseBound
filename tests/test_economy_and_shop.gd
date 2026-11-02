extends Node

## Comprehensive test suite for PHASEBOUND Endless Mode Shard Economy,
## Save Schema v3 Migration, Lifetime Tracking, and Cosmetic Shop.
## Uses isolated temporary save files to NEVER overwrite the player's real save file.

const TEST_SAVE_PATH: String = "user://test_economy_isolated.cfg"
const FIXTURE_V2_PATH: String = "user://test_v2_fixture.cfg"

var player_scene: PackedScene = preload("res://scenes/player/player.tscn")
var energy_shard_scene: PackedScene = preload("res://scenes/collectibles/energy_shard.tscn")
var phase_core_scene: PackedScene = preload("res://scenes/collectibles/phase_core.tscn")

var original_save_path: String = ""
var tests_passed: int = 0
var tests_failed: int = 0


func _ready() -> void:
	print("\n========================================================")
	print("STARTING ECONOMY, SAVE MIGRATION & SHOP TESTS")
	print("========================================================\n")

	original_save_path = ProgressionManager.current_save_path
	_clean_temp_files()

	_run_test_1_and_2_v2_to_v3_migration_and_lifetime()
	_run_test_3_milestone_preservation()
	_run_test_4_successful_spending()
	_run_test_5_insufficient_funds()
	_run_test_6_negative_and_zero_spending()
	_run_test_7_invalid_skin_ids()
	_run_test_8_duplicate_purchase_prevention()
	_run_test_9_and_10_purchased_and_equipped_persistence()
	_run_test_11_lifetime_shards_monotonic_counting()
	_run_test_12_banking_lifecycle_endless_and_campaign()
	_run_test_13_magnet_phase_attunement_and_core_exclusion()
	_run_test_14_individual_world_milestones()
	_run_test_15_phase_pilot_and_cores_requirements()
	_run_test_16_migration_does_not_accidentally_unlock_every_skin()
	_run_test_17_wardrobe_ui_labels_and_authoritative_state()
	_run_test_18_currency_separation_and_wardrobe_independence()
	_run_test_19_magnet_opposite_surface_and_gravity_flips()

	_cleanup_and_restore()

	print("\n========================================================")
	print("ECONOMY TEST RESULTS: %d PASSED, %d FAILED" % [tests_passed, tests_failed])
	print("========================================================\n")

	if tests_failed == 0:
		print("ALL ECONOMY & SHOP TESTS COMPLETED SUCCESSFULLY!")
	else:
		push_error("SOME TESTS FAILED! Check log output.")

	get_tree().quit(0 if tests_failed == 0 else 1)


func _clean_temp_files() -> void:
	var da := DirAccess.open("user://")
	if da:
		if da.file_exists(TEST_SAVE_PATH):
			da.remove(TEST_SAVE_PATH)
		if da.file_exists(FIXTURE_V2_PATH):
			da.remove(FIXTURE_V2_PATH)


func _cleanup_and_restore() -> void:
	_clean_temp_files()
	ProgressionManager.reset_save_path()
	ProgressionManager.load_data()
	print("✓ Isolated test files deleted and real player progression restored.")


func _assert(condition: bool, test_name: String) -> void:
	if condition:
		tests_passed += 1
		print("  ✓ PASS: %s" % test_name)
	else:
		tests_failed += 1
		push_error("  ✗ FAIL: %s" % test_name)


## Test 1 & 2: v2 to v3 schema migration, preserving 479 spendable shards and initializing lifetime shards.
func _run_test_1_and_2_v2_to_v3_migration_and_lifetime() -> void:
	print("--- Running Test 1 & 2: Schema v2 to v3 Migration & Lifetime Init ---")

	# 1. Create a mock schema v2 save file simulating the exact player save
	var v2_config := ConfigFile.new()
	v2_config.set_value("meta", "save_version", 2)
	v2_config.set_value("records", "endless_high_score", 4936)
	v2_config.set_value("records", "high_score", 4936)
	v2_config.set_value("progression", "unlocked_worlds", [1, 5, 2])
	v2_config.set_value("progression", "unlocked_levels", ["w1_l01", "w1_l02", "w2_l01", "w2_l02", "w5_l06"])
	v2_config.set_value("progression", "energy_shards", 479)
	v2_config.set_value("progression", "phase_cores", 9)
	v2_config.set_value("progression", "collected_phase_cores", ["core_w1_l01", "core_w1_l06", "endless_core_1"])
	v2_config.set_value("progression", "equipped_skin", "default")
	v2_config.set_value("progression", "equipped_trail", "default")
	v2_config.set_value("progression", "cinematic_viewed", false)
	v2_config.set_value("levels", "records", {
		"w1_l01": { "completed": true, "stars": 3, "best_time": 41.5, "objectives": ["reach_gate"] },
		"w5_l06": { "completed": true, "stars": 3, "best_time": 72.0, "objectives": ["reach_gate"] }
	})
	v2_config.set_value("audio", "bgm_volume", 0.55)
	v2_config.set_value("audio", "sfx_volume", 0.9)
	var err := v2_config.save(FIXTURE_V2_PATH)
	assert(err == OK, "Failed to create fixture v2 save file")

	# 2. Tell ProgressionManager to load the v2 fixture file
	ProgressionManager.set_custom_save_path(FIXTURE_V2_PATH)
	ProgressionManager.load_data()

	# 3. Verify migration to v3
	_assert(ProgressionManager.get_shards() == 479, "Spendable shards preserved at 479 after migration")
	_assert(ProgressionManager.get_lifetime_shards() >= 479, "Lifetime shards initialized to at least 479")
	_assert(ProgressionManager.endless_high_score == 4936, "Endless high score 4936 preserved")
	_assert(ProgressionManager.get_phase_cores() == 9, "Phase cores count 9 preserved")
	_assert(ProgressionManager.is_level_completed("w1_l01") == true, "Level w1_l01 completion preserved")
	_assert(ProgressionManager.is_level_completed("w5_l06") == true, "Level w5_l06 completion preserved")

	# 4. Read back the file from disk to ensure save_version is 3 or 4
	var migrated_check := ConfigFile.new()
	migrated_check.load(FIXTURE_V2_PATH)
	_assert(migrated_check.get_value("meta", "save_version", 0) >= 3, "Disk save version bumped to 3 or higher")
	_assert(migrated_check.get_value("progression", "lifetime_energy_shards", 0) >= 479, "Disk contains lifetime_energy_shards")


## Test 3: Free milestone unlocks preserved and distinct from purchases.
func _run_test_3_milestone_preservation() -> void:
	print("--- Running Test 3: Milestone Unlock Preservation ---")
	# In our fixture, only w1_l01 and w5_l06 are completed (incomplete campaign)
	_assert(ProgressionManager.is_campaign_completed() == false, "Campaign completed status is false when earlier worlds are incomplete")
	_assert(ProgressionManager.is_skin_unlocked("core_master") == false, "Phase Pilot (core_master) remains locked when campaign is incomplete")
	_assert(ProgressionManager.is_skin_unlocked("default") == true, "Neon Runner (default) unlocked by default")

	# Verify rebalanced prices in catalog
	_assert(ProgressionManager.get_skin_price("default") == 0, "Neon Runner is free (0 shards)")
	_assert(ProgressionManager.get_skin_price("reactor") == 1000, "Reactor Hazard price is 1,000 shards")
	_assert(ProgressionManager.get_skin_price("relic") == 2000, "Ancient Drifter price is 2,000 shards")
	_assert(ProgressionManager.get_skin_price("void") == 3500, "Void Walker price is 3,500 shards")
	_assert(ProgressionManager.get_skin_price("collector") == 5000, "Prism Operator price is 5,000 shards")
	_assert(ProgressionManager.get_skin_price("core_master") == 8000, "Phase Pilot price is 8,000 shards")

	# Now simulate genuine campaign completion by completing all 30 levels across all 5 worlds
	for w in range(1, ProgressionManager.TOTAL_WORLDS + 1):
		for l in range(1, ProgressionManager.LEVELS_PER_WORLD + 1):
			ProgressionManager.level_records["w%d_l%02d" % [w, l]] = {"completed": true, "stars": 3}
	_assert(ProgressionManager.is_campaign_completed() == true, "Campaign completed status is true after all 30 levels completed")
	_assert(ProgressionManager.is_skin_unlocked("core_master") == true, "Phase Pilot unlocks free upon genuine full campaign completion")


## Test 4: Successful shard spending.
func _run_test_4_successful_spending() -> void:
	print("--- Running Test 4: Successful Shard Spending ---")
	ProgressionManager.set_custom_save_path(TEST_SAVE_PATH)
	ProgressionManager._set_defaults()
	ProgressionManager.energy_shards = 500
	ProgressionManager.lifetime_energy_shards = 500
	ProgressionManager.save_data()

	var spent: bool = ProgressionManager.spend_shards(200)
	_assert(spent == true, "spend_shards(200) succeeded")
	_assert(ProgressionManager.get_shards() == 300, "Spendable balance reduced to 300")
	_assert(ProgressionManager.get_lifetime_shards() == 500, "Lifetime shards remained unchanged at 500 after spending")


## Test 5: Insufficient funds rejection.
func _run_test_5_insufficient_funds() -> void:
	print("--- Running Test 5: Insufficient Funds Rejection ---")
	# Current balance is 300
	_assert(ProgressionManager.can_afford(400) == false, "can_afford(400) returns false when balance is 300")
	var spent: bool = ProgressionManager.spend_shards(400)
	_assert(spent == false, "spend_shards(400) rejected when balance is 300")
	_assert(ProgressionManager.get_shards() == 300, "Balance untouched after failed spend")


## Test 6: Negative and zero spending amounts rejected.
func _run_test_6_negative_and_zero_spending() -> void:
	print("--- Running Test 6: Negative / Zero Spending Rejection ---")
	_assert(ProgressionManager.can_afford(-50) == false, "can_afford(-50) rejected")
	_assert(ProgressionManager.can_afford(0) == false, "can_afford(0) rejected")
	_assert(ProgressionManager.spend_shards(-100) == false, "spend_shards(-100) rejected")
	_assert(ProgressionManager.spend_shards(0) == false, "spend_shards(0) rejected")
	_assert(ProgressionManager.get_shards() == 300, "Balance remains 300 after invalid spend attempts")


## Test 7: Invalid skin IDs rejected.
func _run_test_7_invalid_skin_ids() -> void:
	print("--- Running Test 7: Invalid Skin IDs ---")
	_assert(ProgressionManager.unlock_skin("non_existent_skin") == false, "unlock_skin rejects invalid ID")
	_assert(ProgressionManager.purchase_skin("fake_skin_cyber") == false, "purchase_skin rejects invalid ID")
	_assert(ProgressionManager.get_shards() == 300, "Balance untouched after invalid skin attempts")


## Test 8: Duplicate purchase prevention.
func _run_test_8_duplicate_purchase_prevention() -> void:
	print("--- Running Test 8: Duplicate Purchase Prevention ---")
	# 'default' is already unlocked
	_assert(ProgressionManager.is_skin_unlocked("default") == true, "Default skin is unlocked")
	_assert(ProgressionManager.purchase_skin("default") == false, "purchase_skin rejects already-unlocked default skin")
	_assert(ProgressionManager.unlock_skin("default") == false, "unlock_skin rejects already-unlocked default skin")
	_assert(ProgressionManager.get_shards() == 300, "Balance untouched after duplicate attempt")


## Test 9 & 10: Purchased skin persistence and equipped skin persistence across reload.
func _run_test_9_and_10_purchased_and_equipped_persistence() -> void:
	print("--- Running Test 9 & 10: Purchase & Equip Persistence Across Reload ---")
	# Price of 'reactor' is 1,000 shards
	_assert(ProgressionManager.get_skin_price("reactor") == 1000, "Reactor price is 1000 shards")
	ProgressionManager.energy_shards = 1050
	ProgressionManager.lifetime_energy_shards = 1050
	ProgressionManager.save_data()

	var initial_shards: int = ProgressionManager.get_shards() # 1050
	var purchased: bool = ProgressionManager.purchase_skin("reactor")
	_assert(purchased == true, "purchase_skin('reactor') succeeded")
	_assert(ProgressionManager.get_shards() == initial_shards - 1000, "Balance deducted 1000 shards to 50")
	_assert(ProgressionManager.is_skin_unlocked("reactor") == true, "Reactor is now unlocked")

	# Equip reactor
	var equipped: bool = ProgressionManager.equip_skin("reactor")
	_assert(equipped == true, "equip_skin('reactor') succeeded")
	_assert(ProgressionManager.get_equipped_skin() == "reactor", "Current equipped skin is reactor")

	# Duplicate purchase attempt must now fail
	var duplicate: bool = ProgressionManager.purchase_skin("reactor")
	_assert(duplicate == false, "Duplicate purchase of reactor rejected")
	_assert(ProgressionManager.get_shards() == 50, "Balance untouched on duplicate purchase")

	# Reload data from disk into a fresh state to test persistence
	ProgressionManager.load_data()
	_assert(ProgressionManager.get_shards() == 50, "Persistent spendable shards loaded correctly as 50")
	_assert(ProgressionManager.is_skin_unlocked("reactor") == true, "Purchased reactor remains unlocked after reload")
	_assert(ProgressionManager.get_equipped_skin() == "reactor", "Equipped skin remains reactor after reload")


## Test 11: Lifetime shard counting without double counting.
func _run_test_11_lifetime_shards_monotonic_counting() -> void:
	print("--- Running Test 11: Lifetime Shards Monotonic Counting ---")
	var start_spendable: int = ProgressionManager.get_shards() # 50
	var start_lifetime: int = ProgressionManager.get_lifetime_shards() # 500

	# Bank 100 new shards
	ProgressionManager.add_shards(100)
	_assert(ProgressionManager.get_shards() == start_spendable + 100, "Spendable shards incremented by 100")
	_assert(ProgressionManager.get_lifetime_shards() == start_lifetime + 100, "Lifetime shards incremented by 100")

	# Spend 50 shards
	ProgressionManager.spend_shards(50)
	_assert(ProgressionManager.get_shards() == start_spendable + 50, "Spendable shards decremented by 50")
	_assert(ProgressionManager.get_lifetime_shards() == start_lifetime + 100, "Lifetime shards NOT decremented by spending")

	# Reload from disk: ensure no double counting or drift
	ProgressionManager.load_data()
	_assert(ProgressionManager.get_shards() == start_spendable + 50, "Spendable shards preserved across reload")
	_assert(ProgressionManager.get_lifetime_shards() == start_lifetime + 100, "Lifetime shards preserved across reload")


## Test 12: Existing banking behaviour on Endless Game Over and Campaign Victory/Failure.
func _run_test_12_banking_lifecycle_endless_and_campaign() -> void:
	print("--- Running Test 12: Banking Lifecycle in Endless and Campaign ---")

	# 1. Endless Mode Death banks shards into Endless balance only
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.run_shards = 75
	var before_endless: int = ProgressionManager.get_endless_shards()
	var before_campaign_during_endless: int = ProgressionManager.get_campaign_shards()
	var before_lifetime: int = ProgressionManager.get_lifetime_shards()

	GameManager.trigger_game_over()
	_assert(ProgressionManager.get_endless_shards() == before_endless + 75, "Endless Game Over banks run_shards into Endless balance")
	_assert(ProgressionManager.get_campaign_shards() == before_campaign_during_endless, "Endless Game Over does NOT alter Campaign balance")
	_assert(ProgressionManager.get_lifetime_shards() == before_lifetime + 75, "Endless Game Over updates lifetime_energy_shards")

	# 2. Campaign Mode Failure discards shards from both balances
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.run_shards = 50
	var before_fail_campaign: int = ProgressionManager.get_campaign_shards()
	var before_fail_endless: int = ProgressionManager.get_endless_shards()

	GameManager.trigger_game_over()
	_assert(ProgressionManager.get_campaign_shards() == before_fail_campaign, "Campaign Failure does NOT bank shards into Campaign balance")
	_assert(ProgressionManager.get_endless_shards() == before_fail_endless, "Campaign Failure does NOT bank shards into Endless balance")

	# 3. Campaign Mode Victory banks shards into Campaign balance only
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.run_shards = 60
	var before_win_campaign: int = ProgressionManager.get_campaign_shards()
	var before_win_endless: int = ProgressionManager.get_endless_shards()
	var before_win_lifetime: int = ProgressionManager.get_lifetime_shards()

	GameManager.trigger_level_victory({ "stars": 3, "time": 35.0, "completed_objectives": [] })
	_assert(ProgressionManager.get_campaign_shards() == before_win_campaign + 60, "Campaign Victory banks run_shards into Campaign balance")
	_assert(ProgressionManager.get_endless_shards() == before_win_endless, "Campaign Victory does NOT alter Endless balance")
	_assert(ProgressionManager.get_lifetime_shards() == before_win_lifetime + 60, "Campaign Victory updates lifetime_energy_shards")

	# Clean up GameManager state
	GameManager.current_state = GameManager.State.READY
	GameManager.run_shards = 0


## Test 13: Magnet behavior, 600px radius, 1200px/s speed, floor/ceiling attraction, flips, and immunity.
func _run_test_13_magnet_phase_attunement_and_core_exclusion() -> void:
	print("--- Running Test 13: Magnet Phase Attunement & Core Exclusion ---")
	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()
	PowerUpManager.activate_power_up(PowerUpManager.Type.MAGNET, 12.0)

	_assert(PowerUpManager.magnet_duration == 12.0, "Magnet baseline duration is 12.0s")

	var player: CharacterBody2D = player_scene.instantiate()
	player.global_position = Vector2(160.0, 600.0) # Player on floor
	add_child(player)

	# 1. Shard at 500px horizontal distance (within 600px radius)
	var blue_shard_500: EnergyShard = energy_shard_scene.instantiate()
	blue_shard_500.setup(PhaseManager.Phase.BLUE, 1)
	blue_shard_500.global_position = Vector2(660.0, 600.0) # dist = 500.0
	add_child(blue_shard_500)

	# 2. Shard at 650px horizontal distance (outside 600px radius)
	var blue_shard_650: EnergyShard = energy_shard_scene.instantiate()
	blue_shard_650.setup(PhaseManager.Phase.BLUE, 1)
	blue_shard_650.global_position = Vector2(810.0, 600.0) # dist = 650.0
	add_child(blue_shard_650)

	# 3. Shard on Ceiling (vertical distance 500px, x aligned)
	var ceiling_shard: EnergyShard = energy_shard_scene.instantiate()
	ceiling_shard.setup(PhaseManager.Phase.BLUE, 1)
	ceiling_shard.global_position = Vector2(160.0, 100.0) # dy = 500.0 <= 600.0
	add_child(ceiling_shard)

	# 4. Incompatible Magenta shard (ghost phase, distance 150px)
	var magenta_shard: EnergyShard = energy_shard_scene.instantiate()
	magenta_shard.setup(PhaseManager.Phase.MAGENTA, 1)
	magenta_shard.global_position = Vector2(310.0, 600.0)
	add_child(magenta_shard)

	# 5. Phase Core (distance 150px)
	var core: PhaseCore = phase_core_scene.instantiate()
	core.setup("test_core_iso_" + str(Time.get_ticks_usec()))
	core.global_position = Vector2(310.0, 600.0)
	add_child(core)

	var initial_650_x: float = blue_shard_650.global_position.x
	var initial_ceiling_y: float = ceiling_shard.global_position.y
	var initial_magenta_x: float = magenta_shard.global_position.x
	var initial_core_x: float = core.global_position.x

	# Execute 1 physics attraction step of delta = 0.05s
	# Expected speed = 1200.0 px/s, movement = 1200.0 * 0.05 = 60.0 px
	player._process_magnet_attraction(0.05)

	_assert(is_equal_approx(blue_shard_500.global_position.x, 600.0), "Attraction speed moves shard exactly 60px (1200px/s * 0.05s)")
	_assert(blue_shard_650.global_position.x == initial_650_x, "Shard beyond 600px radius (650px) is NOT attracted")
	_assert(ceiling_shard.global_position.y > initial_ceiling_y, "Ceiling shard is pulled down toward floor player (500px <= 600px)")
	_assert(magenta_shard.global_position.x == initial_magenta_x, "Incompatible Magenta Shard is NOT pulled")
	_assert(core.global_position.x == initial_core_x, "Phase Core is immune and NOT pulled by Magnet")

	# Test gravity flip: invert player gravity orientation, attraction pulls floor shard up toward ceiling
	player.global_position = Vector2(160.0, 100.0) # Player on ceiling
	var floor_shard: EnergyShard = energy_shard_scene.instantiate()
	floor_shard.setup(PhaseManager.Phase.BLUE, 1)
	floor_shard.global_position = Vector2(160.0, 600.0) # dy = 500.0
	add_child(floor_shard)
	var initial_floor_y: float = floor_shard.global_position.y

	player._process_magnet_attraction(0.05)
	_assert(floor_shard.global_position.y < initial_floor_y, "Floor shard is pulled up toward ceiling player (500px <= 600px)")

	# Test repeated activation visual safety
	player._activate_magnet_visual()
	player._activate_magnet_visual() # Rapid repeat
	_assert(player._magnet_tween != null and player._magnet_tween.is_valid(), "Repeated magnet activation safely refreshes single tween")

	player.queue_free()
	blue_shard_500.queue_free()
	blue_shard_650.queue_free()
	ceiling_shard.queue_free()
	floor_shard.queue_free()
	magenta_shard.queue_free()
	core.queue_free()
	PowerUpManager.reset()
	GameManager.current_state = GameManager.State.READY


## Test 14: Each individual world milestone unlocks ONLY its corresponding skin.
func _run_test_14_individual_world_milestones() -> void:
	print("--- Running Test 14: Individual World Milestone Isolation ---")
	ProgressionManager.set_custom_save_path(TEST_SAVE_PATH)
	ProgressionManager._set_defaults()

	# Base: only default skin unlocked
	_assert(ProgressionManager.is_skin_unlocked("default") == true, "Default is unlocked on clean state")
	_assert(ProgressionManager.is_skin_unlocked("reactor") == false, "Reactor locked on clean state")
	_assert(ProgressionManager.is_skin_unlocked("relic") == false, "Relic locked on clean state")
	_assert(ProgressionManager.is_skin_unlocked("void") == false, "Void locked on clean state")
	_assert(ProgressionManager.is_skin_unlocked("core_master") == false, "Phase Pilot locked on clean state")
	_assert(ProgressionManager.is_skin_unlocked("collector") == false, "Collector locked on clean state")

	# Complete all 6 levels of World 2 only
	for l in range(1, 7):
		ProgressionManager.level_records["w2_l%02d" % l] = {"completed": true, "stars": 3}
	_assert(ProgressionManager.is_world_completed(2) == true, "World 2 completed")
	_assert(ProgressionManager.is_skin_unlocked("reactor") == true, "Reactor unlocked via World 2 milestone")
	_assert(ProgressionManager.is_skin_unlocked("relic") == false, "Relic remains locked after World 2")
	_assert(ProgressionManager.is_skin_unlocked("void") == false, "Void remains locked after World 2")
	_assert(ProgressionManager.is_skin_unlocked("core_master") == false, "Phase Pilot remains locked after World 2")

	# Complete all 6 levels of World 3
	for l in range(1, 7):
		ProgressionManager.level_records["w3_l%02d" % l] = {"completed": true, "stars": 3}
	_assert(ProgressionManager.is_world_completed(3) == true, "World 3 completed")
	_assert(ProgressionManager.is_skin_unlocked("relic") == true, "Relic unlocked via World 3 milestone")
	_assert(ProgressionManager.is_skin_unlocked("void") == false, "Void remains locked after World 3")
	_assert(ProgressionManager.is_skin_unlocked("core_master") == false, "Phase Pilot remains locked after World 3")

	# Complete all 6 levels of World 4
	for l in range(1, 7):
		ProgressionManager.level_records["w4_l%02d" % l] = {"completed": true, "stars": 3}
	_assert(ProgressionManager.is_world_completed(4) == true, "World 4 completed")
	_assert(ProgressionManager.is_skin_unlocked("void") == true, "Void unlocked via World 4 milestone")
	_assert(ProgressionManager.is_skin_unlocked("core_master") == false, "Phase Pilot remains locked when World 1 and 5 are not complete")


## Test 15: Phase Pilot requires all 30 campaign levels; Prism Operator requires 15 Phase Cores.
func _run_test_15_phase_pilot_and_cores_requirements() -> void:
	print("--- Running Test 15: Phase Pilot (30 levels) & Prism Operator (15 cores) ---")
	ProgressionManager.set_custom_save_path(TEST_SAVE_PATH)
	ProgressionManager._set_defaults()

	# Complete 29 of 30 levels (leave w1_l06 uncompleted)
	for w in range(1, 6):
		for l in range(1, 7):
			if w == 1 and l == 6:
				continue
			ProgressionManager.level_records["w%d_l%02d" % [w, l]] = {"completed": true, "stars": 3}

	_assert(ProgressionManager.is_campaign_completed() == false, "Campaign NOT complete with 29/30 levels")
	_assert(ProgressionManager.is_skin_unlocked("core_master") == false, "Phase Pilot strictly locked with 29/30 levels")

	# Complete the 30th level
	ProgressionManager.level_records["w1_l06"] = {"completed": true, "stars": 3}
	_assert(ProgressionManager.is_campaign_completed() == true, "Campaign complete with all 30 levels")
	_assert(ProgressionManager.is_skin_unlocked("core_master") == true, "Phase Pilot unlocked with all 30 levels")

	# Test Phase Cores milestone
	ProgressionManager._set_defaults()
	ProgressionManager.phase_cores = 14
	_assert(ProgressionManager.is_skin_unlocked("collector") == false, "Prism Operator locked at 14 Phase Cores")
	ProgressionManager.phase_cores = 15
	_assert(ProgressionManager.is_skin_unlocked("collector") == true, "Prism Operator unlocked at 15 Phase Cores")


## Test 16: Save migration cannot accidentally unlock every skin.
func _run_test_16_migration_does_not_accidentally_unlock_every_skin() -> void:
	print("--- Running Test 16: Save Migration Safety Against Mass Unlocks ---")
	var temp_v2_path := "user://test_v2_partial.cfg"
	var v2_cfg := ConfigFile.new()
	v2_cfg.set_value("meta", "save_version", 2)
	v2_cfg.set_value("records", "high_score", 1200)
	v2_cfg.set_value("progression", "unlocked_worlds", [1, 2])
	v2_cfg.set_value("progression", "unlocked_levels", ["w1_l01", "w1_l02", "w2_l01"])
	v2_cfg.set_value("progression", "energy_shards", 150)
	v2_cfg.set_value("progression", "phase_cores", 5)
	v2_cfg.set_value("levels", "records", {
		"w1_l01": {"completed": true, "stars": 2},
		"w2_l01": {"completed": true, "stars": 1},
		"w5_l06": {"completed": true, "stars": 3} # capstone completed in debug, earlier worlds incomplete!
	})
	v2_cfg.save(temp_v2_path)

	# Migrate to v3
	ProgressionManager.set_custom_save_path(temp_v2_path)
	ProgressionManager.load_data()

	# Verify NO skins were accidentally added to unlocked_skins
	var unlocked_list: Array = ProgressionManager.get_unlocked_skins()
	_assert(unlocked_list == ["default"], "Migration only populates ['default'] in unlocked_skins")
	_assert(ProgressionManager.is_skin_unlocked("default") == true, "Neon Runner is unlocked")
	_assert(ProgressionManager.is_skin_unlocked("reactor") == false, "Reactor Hazard remains locked after migration (only 1 level done in W2)")
	_assert(ProgressionManager.is_skin_unlocked("relic") == false, "Ancient Drifter remains locked after migration")
	_assert(ProgressionManager.is_skin_unlocked("void") == false, "Void Walker remains locked after migration")
	_assert(ProgressionManager.is_skin_unlocked("core_master") == false, "Phase Pilot remains locked despite w5_l06 record")
	_assert(ProgressionManager.is_skin_unlocked("collector") == false, "Prism Operator remains locked (only 5 cores)")

	var da := DirAccess.open("user://")
	if da and da.file_exists("test_v2_partial.cfg"):
		da.remove("test_v2_partial.cfg")


## Test 17: Wardrobe labels match authoritative ownership state.
func _run_test_17_wardrobe_ui_labels_and_authoritative_state() -> void:
	print("--- Running Test 17: Wardrobe UI Labels & Authoritative State Reflection ---")
	ProgressionManager.set_custom_save_path(TEST_SAVE_PATH)
	ProgressionManager._set_defaults()
	ProgressionManager.equip_skin("default")

	var menu_scene := load("res://scenes/ui/main_menu.tscn")
	var menu = menu_scene.instantiate()
	add_child(menu)
	menu._on_wardrobe_pressed()

	# 1. Equipped default skin
	menu._select_wardrobe_skin("default")
	_assert(menu.skin_btn_default.text.contains("[EQUIPPED]"), "Default button displays [EQUIPPED]")
	_assert(menu.wardrobe_equip_button.text == "EQUIPPED", "Equip button reads EQUIPPED")
	_assert(menu.wardrobe_equip_button.disabled == true, "Equip button disabled for equipped skin")

	# 2. Locked skin with purchase option (Void Walker: 3,500 shards)
	menu._select_wardrobe_skin("void")
	_assert(menu.skin_btn_void.text.contains("[3,500 ◆]"), "Void Walker button displays [3,500 ◆]")
	_assert(menu.wardrobe_purchase_button.visible == true, "Purchase button visible for unowned purchasable skin")
	_assert(menu.wardrobe_purchase_button.text.contains("3,500"), "Purchase button mentions 3,500 cost")
	_assert(menu.wardrobe_unlock_req.text.contains("World 4"), "Unlock requirement text mentions World 4")

	# 3. Locked Phase Pilot (8,000 shards)
	menu._select_wardrobe_skin("core_master")
	_assert(menu.skin_btn_core_master.text.contains("[8,000 ◆]"), "Phase Pilot button displays [8,000 ◆]")
	_assert(menu.wardrobe_purchase_button.visible == true, "Purchase button visible for locked Phase Pilot")
	_assert(menu.wardrobe_purchase_button.text.contains("8,000"), "Purchase button mentions 8,000 cost")

	# 4. Legitimate milestone unlock (complete World 2)
	for l in range(1, 7):
		ProgressionManager.level_records["w2_l%02d" % l] = {"completed": true, "stars": 3}
	menu._refresh_wardrobe_ui()
	menu._select_wardrobe_skin("reactor")
	_assert(menu.skin_btn_reactor.text.contains("[UNLOCKED]"), "Reactor Hazard button displays [UNLOCKED]")
	_assert(menu.wardrobe_equip_button.visible == true, "Equip button visible for milestone unlocked skin")
	_assert(menu.wardrobe_equip_button.text == "EQUIP CHASSIS", "Equip button reads EQUIP CHASSIS")
	_assert(menu.wardrobe_equip_button.disabled == false, "Equip button enabled for unequipped unlocked skin")

	menu._on_wardrobe_close_pressed()
	menu.queue_free()


## Test 18: Currency separation between Campaign and Endless, and wardrobe independence.
func _run_test_18_currency_separation_and_wardrobe_independence() -> void:
	print("--- Running Test 18: Currency Separation & Wardrobe Independence ---")
	ProgressionManager.set_custom_save_path(TEST_SAVE_PATH)
	ProgressionManager._set_defaults()

	# 1. Campaign victory increases Campaign balance only
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.run_shards = 120
	GameManager.trigger_level_victory({ "stars": 3, "time": 30.0, "completed_objectives": [] })

	_assert(ProgressionManager.get_campaign_shards() == 120, "Campaign victory awards 120 shards to Campaign balance")
	_assert(ProgressionManager.get_endless_shards() == 0, "Campaign victory leaves Endless balance at 0")
	_assert(ProgressionManager.get_lifetime_shards() == 120, "Lifetime shards incremented to 120")

	# 2. Campaign death does NOT bank shards
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.run_shards = 80
	GameManager.trigger_game_over()

	_assert(ProgressionManager.get_campaign_shards() == 120, "Campaign death discards unbanked run shards")
	_assert(ProgressionManager.get_endless_shards() == 0, "Campaign death leaves Endless balance at 0")

	# 3. Endless Game Over increases Endless balance only
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.run_shards = 200
	GameManager.trigger_game_over()

	_assert(ProgressionManager.get_endless_shards() == 200, "Endless Game Over awards 200 shards to Endless balance")
	_assert(ProgressionManager.get_campaign_shards() == 120, "Endless Game Over leaves Campaign balance at 120")
	_assert(ProgressionManager.get_lifetime_shards() == 320, "Lifetime shards incremented to 320")

	# 4. Campaign shards cannot fund wardrobe purchases
	# Player has 120 Campaign shards and 200 Endless shards. Reactor Hazard costs 1,000 Endless shards.
	ProgressionManager.campaign_energy_shards = 5000 # Give player plenty of Campaign shards
	_assert(ProgressionManager.can_afford(1000) == false, "can_afford(1000) returns false despite 5,000 Campaign shards")
	var failed_purchase: bool = ProgressionManager.purchase_skin("reactor")
	_assert(failed_purchase == false, "Wardrobe purchase rejected when Endless balance is insufficient")
	_assert(ProgressionManager.get_campaign_shards() == 5000, "Campaign balance untouched after failed purchase")
	_assert(ProgressionManager.get_endless_shards() == 200, "Endless balance untouched after failed purchase")

	# 5. Endless shards fund purchases with single deduction
	ProgressionManager.endless_energy_shards = 1200 # Now player has enough Endless shards
	var successful_purchase: bool = ProgressionManager.purchase_skin("reactor")
	_assert(successful_purchase == true, "Wardrobe purchase succeeds with sufficient Endless shards")
	_assert(ProgressionManager.get_endless_shards() == 200, "Endless balance deducted from 1,200 to 200 (1,000 price)")
	_assert(ProgressionManager.get_campaign_shards() == 5000, "Campaign balance strictly untouched at 5,000 after purchase")
	_assert(ProgressionManager.is_skin_unlocked("reactor") == true, "Reactor Hazard permanently unlocked")

	# 6. Currency balances persist independently across reload
	ProgressionManager.equip_skin("reactor")
	ProgressionManager.save_data(TEST_SAVE_PATH)

	# Wipe runtime memory and reload from disk
	ProgressionManager._set_defaults()
	ProgressionManager.load_data(TEST_SAVE_PATH)

	_assert(ProgressionManager.get_campaign_shards() == 5000, "Campaign shards (5000) persist independently after reload")
	_assert(ProgressionManager.get_endless_shards() == 200, "Endless shards (200) persist independently after reload")
	_assert(ProgressionManager.is_skin_unlocked("reactor") == true, "Purchased skin persists unlocked after reload")
	_assert(ProgressionManager.get_equipped_skin() == "reactor", "Equipped skin persists as reactor after reload")

	# Clean up GameManager state
	GameManager.current_state = GameManager.State.READY
	GameManager.run_shards = 0


## Test 19: Magnet attraction across surfaces (floor, ceiling, mid-air), gravity flips, and Phase Core immunity.
func _run_test_19_magnet_opposite_surface_and_gravity_flips() -> void:
	print("--- Running Test 19: Magnet Opposite Surface & Gravity Flips ---")
	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()
	PowerUpManager.activate_power_up(PowerUpManager.Type.MAGNET, 12.0)

	# --- Case A: Player on Floor (y = 650.0) ---
	var player: CharacterBody2D = player_scene.instantiate()
	player.global_position = Vector2(160.0, 650.0)
	player.gravity_direction = 1
	add_child(player)

	# 1. Eligible shard on opposite surface (ceiling: y = 110.0, dx = 350.0)
	var ceiling_shard_a: EnergyShard = energy_shard_scene.instantiate()
	ceiling_shard_a.setup(PhaseManager.Phase.BLUE, 1)
	ceiling_shard_a.global_position = Vector2(510.0, 110.0)
	add_child(ceiling_shard_a)

	# 2. Eligible shard in mid-air (y = 360.0, dx = 350.0)
	var midair_shard_a: EnergyShard = energy_shard_scene.instantiate()
	midair_shard_a.setup(PhaseManager.Phase.BLUE, 1)
	midair_shard_a.global_position = Vector2(510.0, 360.0)
	add_child(midair_shard_a)

	# 3. Eligible shard on same surface (floor: y = 610.0, dx = 350.0)
	var floor_shard_a: EnergyShard = energy_shard_scene.instantiate()
	floor_shard_a.setup(PhaseManager.Phase.BLUE, 1)
	floor_shard_a.global_position = Vector2(510.0, 610.0)
	add_child(floor_shard_a)

	# 4. Ineligible Phase Core on ceiling (y = 110.0, dx = 250.0)
	var ceiling_core_a: PhaseCore = phase_core_scene.instantiate()
	ceiling_core_a.setup("test_core_ceil_a")
	ceiling_core_a.global_position = Vector2(410.0, 110.0)
	add_child(ceiling_core_a)

	# 5. Out-of-range shard beyond 600px radius (ceiling: y = 110.0, dx = 650.0)
	var far_shard_a: EnergyShard = energy_shard_scene.instantiate()
	far_shard_a.setup(PhaseManager.Phase.BLUE, 1)
	far_shard_a.global_position = Vector2(810.0, 110.0)
	add_child(far_shard_a)

	var init_ceil_a_x: float = ceiling_shard_a.global_position.x
	var init_ceil_a_y: float = ceiling_shard_a.global_position.y
	var init_mid_a_x: float = midair_shard_a.global_position.x
	var init_mid_a_y: float = midair_shard_a.global_position.y
	var init_flr_a_x: float = floor_shard_a.global_position.x
	var init_flr_a_y: float = floor_shard_a.global_position.y
	var init_core_a_x: float = ceiling_core_a.global_position.x
	var init_core_a_y: float = ceiling_core_a.global_position.y
	var init_far_a_x: float = far_shard_a.global_position.x

	# Execute 1 physics attraction step
	player._process_magnet_attraction(0.05)

	# Floor player attracts opposite ceiling shard both downward (+y) and leftward (-x)
	_assert(ceiling_shard_a.global_position.x < init_ceil_a_x, "Floor player attracts opposite ceiling shard horizontally")
	_assert(ceiling_shard_a.global_position.y > init_ceil_a_y, "Floor player attracts opposite ceiling shard downward toward floor")

	# Floor player attracts mid-air shard
	_assert(midair_shard_a.global_position.x < init_mid_a_x, "Floor player attracts mid-air shard horizontally")
	_assert(midair_shard_a.global_position.y > init_mid_a_y, "Floor player attracts mid-air shard downward toward floor")

	# Floor player attracts same surface shard
	_assert(floor_shard_a.global_position.x < init_flr_a_x, "Floor player attracts floor shard horizontally")

	# Phase Core on ceiling remains completely stationary
	_assert(ceiling_core_a.global_position.x == init_core_a_x and ceiling_core_a.global_position.y == init_core_a_y, "Phase Core on ceiling is immune and NOT attracted")

	# Out-of-range shard beyond 600px is not attracted
	_assert(far_shard_a.global_position.x == init_far_a_x, "Shard beyond 600px on ceiling is NOT attracted")

	# Clean up Case A nodes
	ceiling_shard_a.queue_free()
	midair_shard_a.queue_free()
	floor_shard_a.queue_free()
	ceiling_core_a.queue_free()
	far_shard_a.queue_free()

	# --- Case B: Player on Ceiling (y = 70.0, gravity flipped) ---
	player.global_position = Vector2(160.0, 70.0)
	player.gravity_direction = -1

	# 1. Eligible shard on opposite surface (floor: y = 610.0, dx = 350.0)
	var floor_shard_b: EnergyShard = energy_shard_scene.instantiate()
	floor_shard_b.setup(PhaseManager.Phase.BLUE, 1)
	floor_shard_b.global_position = Vector2(510.0, 610.0)
	add_child(floor_shard_b)

	# 2. Eligible shard in mid-air (y = 360.0, dx = 350.0)
	var midair_shard_b: EnergyShard = energy_shard_scene.instantiate()
	midair_shard_b.setup(PhaseManager.Phase.BLUE, 1)
	midair_shard_b.global_position = Vector2(510.0, 360.0)
	add_child(midair_shard_b)

	# 3. Eligible shard on same surface (ceiling: y = 110.0, dx = 350.0)
	var ceiling_shard_b: EnergyShard = energy_shard_scene.instantiate()
	ceiling_shard_b.setup(PhaseManager.Phase.BLUE, 1)
	ceiling_shard_b.global_position = Vector2(510.0, 110.0)
	add_child(ceiling_shard_b)

	# 4. Ineligible Phase Core on floor (y = 610.0, dx = 250.0)
	var floor_core_b: PhaseCore = phase_core_scene.instantiate()
	floor_core_b.setup("test_core_flr_b")
	floor_core_b.global_position = Vector2(410.0, 610.0)
	add_child(floor_core_b)

	var init_flr_b_x: float = floor_shard_b.global_position.x
	var init_flr_b_y: float = floor_shard_b.global_position.y
	var init_mid_b_x: float = midair_shard_b.global_position.x
	var init_mid_b_y: float = midair_shard_b.global_position.y
	var init_ceil_b_x: float = ceiling_shard_b.global_position.x
	var init_core_b_x: float = floor_core_b.global_position.x
	var init_core_b_y: float = floor_core_b.global_position.y

	# Execute 1 physics attraction step
	player._process_magnet_attraction(0.05)

	# Ceiling player attracts opposite floor shard both upward (-y) and leftward (-x)
	_assert(floor_shard_b.global_position.x < init_flr_b_x, "Ceiling player attracts opposite floor shard horizontally")
	_assert(floor_shard_b.global_position.y < init_flr_b_y, "Ceiling player attracts opposite floor shard upward toward ceiling")

	# Ceiling player attracts mid-air shard upward
	_assert(midair_shard_b.global_position.x < init_mid_b_x, "Ceiling player attracts mid-air shard horizontally")
	_assert(midair_shard_b.global_position.y < init_mid_b_y, "Ceiling player attracts mid-air shard upward toward ceiling")

	# Ceiling player attracts same surface shard
	_assert(ceiling_shard_b.global_position.x < init_ceil_b_x, "Ceiling player attracts ceiling shard horizontally")

	# Phase Core on floor remains completely stationary
	_assert(floor_core_b.global_position.x == init_core_b_x and floor_core_b.global_position.y == init_core_b_y, "Phase Core on floor is immune and NOT attracted")

	# Clean up Case B nodes
	floor_shard_b.queue_free()
	midair_shard_b.queue_free()
	ceiling_shard_b.queue_free()
	floor_core_b.queue_free()

	# --- Case C: Gravity Flip Dynamic Continuation ---
	# Shard placed at mid-air (y = 360.0, dx = 200.0)
	var dynamic_shard: EnergyShard = energy_shard_scene.instantiate()
	dynamic_shard.setup(PhaseManager.Phase.BLUE, 1)
	dynamic_shard.global_position = Vector2(360.0, 360.0)
	add_child(dynamic_shard)

	# Frame 1: player on floor, pulls shard down
	player.global_position = Vector2(160.0, 650.0)
	player.gravity_direction = 1
	var pre_flip_y: float = dynamic_shard.global_position.y
	player._process_magnet_attraction(0.05)
	_assert(dynamic_shard.global_position.y > pre_flip_y, "Pre-flip: shard is pulled downward toward floor player")

	# Flip: player moves to ceiling, pulls shard up
	player.global_position = Vector2(160.0, 70.0)
	player.gravity_direction = -1
	var post_flip_y: float = dynamic_shard.global_position.y
	player._process_magnet_attraction(0.05)
	_assert(dynamic_shard.global_position.y < post_flip_y, "Post-flip: shard seamlessly reverses vertical pull and is attracted upward toward ceiling player")

	dynamic_shard.queue_free()
	player.queue_free()
	PowerUpManager.reset()
	GameManager.current_state = GameManager.State.READY
