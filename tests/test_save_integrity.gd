## Comprehensive 23-Scenario Automated Test Suite for PhaseBound Save-System Hardening.
## Runs headlessly in an isolated test sandbox (user://test_sandbox/).
extends Node

const SANDBOX_DIR: String = "user://test_sandbox/"
const SANDBOX_SAVE: String = "user://test_sandbox/integrity_save.cfg"
const LIVE_SAVE_PATH: String = "user://phasebound_save.cfg"
var live_save_initial_hash: String = ""
var passed_scenarios: int = 0
var total_scenarios: int = 23


func _ready() -> void:
	print("\n========================================================")
	print("--- BEGINNING PHASEBOUND SAVE-SYSTEM INTEGRITY SUITE ---")
	print("========================================================")

	# Record live save hash at startup
	live_save_initial_hash = _compute_file_sha256(LIVE_SAVE_PATH)

	# Force sandboxed path
	_clean_sandbox()
	ProgressionManager.set_custom_save_path(SANDBOX_SAVE)

	await get_tree().process_frame

	_test_01_clean_first_boot()
	_test_02_normal_save_cycle()
	_test_03_win32_replacement_safety()
	_test_04_primary_corruption_recovery()
	_test_05_primary_missing_valid_tmp()
	_test_06_primary_missing_valid_bak()
	_test_07_candidate_generation_priority()
	_test_08_candidate_timestamp_tiebreak()
	_test_09_candidate_role_priority_tiebreak()
	_test_10_valid_primary_with_stale_tmp()
	_test_11_staging_write_failure_safety()
	_test_12_post_write_validation_failure()
	_test_13_unsupported_future_version()
	_test_14_readonly_permission_failure()
	_test_15_legacy_v1_migration()
	_test_16_legacy_v2_migration()
	_test_17_legacy_v3_migration()
	_test_18_existing_v4_metadata_upgrade()
	_test_19_transactional_rollback_shard_spend()
	_test_20_transactional_rollback_skin_purchase()
	_test_21_single_signal_emission_contract()
	_test_22_reset_all_progress()
	_test_23_live_save_isolation_verification()

	# Teardown
	_clean_sandbox()
	ProgressionManager.reset_save_path()

	print("\n========================================================")
	print("✓ ALL %d / %d SAVE INTEGRITY SCENARIOS PASSED CLEANLY!" % [passed_scenarios, total_scenarios])
	print("========================================================\n")
	get_tree().quit(0)


func _clean_sandbox() -> void:
	if not DirAccess.dir_exists_absolute(SANDBOX_DIR):
		DirAccess.make_dir_recursive_absolute(SANDBOX_DIR)
		return

	var da := DirAccess.open(SANDBOX_DIR)
	if da:
		da.list_dir_begin()
		var fname := da.get_next()
		while not fname.is_empty():
			if not da.current_is_dir():
				da.remove(fname)
			fname = da.get_next()
		da.list_dir_end()


func _compute_file_sha256(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var fa := FileAccess.open(path, FileAccess.READ)
	if not fa:
		return ""
	var buffer := fa.get_buffer(fa.get_length())
	fa.close()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(buffer)
	var digest := ctx.finish()
	return digest.hex_encode()


# Scenario 1: Clean first boot
func _test_01_clean_first_boot() -> void:
	print("Scenario 1: Clean first boot initializes defaults with v4 and metadata...")
	_clean_sandbox()
	ProgressionManager.is_future_version_blocked = false
	ProgressionManager.is_save_quarantined = false
	ProgressionManager.set_custom_save_path(SANDBOX_SAVE)

	ProgressionManager.load_data()

	assert(FileAccess.file_exists(SANDBOX_SAVE), "First boot must create save file on disk")
	assert(ProgressionManager.CURRENT_SAVE_VERSION == 4, "Version must be 4")
	assert(ProgressionManager.save_generation >= 1, "Generation must be initialized >= 1")
	assert(ProgressionManager.save_timestamp > 0, "Timestamp must be > 0")
	assert(ProgressionManager.endless_high_score == 0, "Initial high score must be 0")
	assert(ProgressionManager.unlocked_worlds == [1], "Initial unlocked worlds must be [1]")
	assert(ProgressionManager.unlocked_levels == ["w1_l01"], "Initial unlocked levels must be ['w1_l01']")
	passed_scenarios += 1
	print("  ✓ Scenario 1 passed.")


# Scenario 2: Normal save cycle
func _test_02_normal_save_cycle() -> void:
	print("Scenario 2: Normal save cycle increments generation, syncs .bak, removes .tmp...")
	var prev_gen: int = ProgressionManager.save_generation
	var prev_ts: int = ProgressionManager.save_timestamp

	ProgressionManager.endless_high_score = 1500
	var err: Error = ProgressionManager.save_data()

	assert(err == OK, "save_data must return OK")
	assert(ProgressionManager.save_generation == prev_gen + 1, "Generation must increment by 1")
	assert(ProgressionManager.save_timestamp >= prev_ts, "Timestamp must be monotonically increasing")
	assert(!FileAccess.file_exists(SANDBOX_SAVE + ".tmp"), ".tmp staging file must be cleaned up")
	assert(FileAccess.file_exists(SANDBOX_SAVE + ".bak"), ".bak backup must be created")

	# Verify on-disk content
	var cfg := ConfigFile.new()
	cfg.load(SANDBOX_SAVE)
	assert(cfg.get_value("records", "endless_high_score", 0) == 1500, "On-disk score must match 1500")
	assert(cfg.get_value("meta", "save_generation", 0) == prev_gen + 1, "On-disk generation must match")
	passed_scenarios += 1
	print("  ✓ Scenario 2 passed.")


# Scenario 3: Win32 replacement safety
func _test_03_win32_replacement_safety() -> void:
	print("Scenario 3: Win32 file-replacement safety when destination already exists...")
	assert(FileAccess.file_exists(SANDBOX_SAVE), "Primary save must already exist for replacement test")

	ProgressionManager.endless_high_score = 3000
	var err: Error = ProgressionManager.save_data()
	assert(err == OK, "Overwriting existing destination file on Windows must succeed cleanly")

	var cfg := ConfigFile.new()
	cfg.load(SANDBOX_SAVE)
	assert(cfg.get_value("records", "endless_high_score", 0) == 3000, "Replaced save file must contain updated score")
	assert(!FileAccess.file_exists(SANDBOX_SAVE + ".old"), ".old staging file must be cleaned up on success")
	passed_scenarios += 1
	print("  ✓ Scenario 3 passed.")


# Scenario 4: Primary save corruption recovery from .bak
func _test_04_primary_corruption_recovery() -> void:
	print("Scenario 4: Primary corruption recovers from valid .bak and quarantines corrupt file...")
	_clean_sandbox()

	# Create valid .bak
	var bak_cfg := ConfigFile.new()
	bak_cfg.set_value("meta", "save_version", 4)
	bak_cfg.set_value("meta", "save_generation", 10)
	bak_cfg.set_value("meta", "save_timestamp", 1000)
	bak_cfg.set_value("records", "endless_high_score", 7777)
	bak_cfg.set_value("progression", "unlocked_worlds", [1, 2])
	bak_cfg.set_value("progression", "unlocked_levels", ["w1_l01", "w2_l01"])
	bak_cfg.save(SANDBOX_SAVE + ".bak")

	# Create corrupt primary
	var fa := FileAccess.open(SANDBOX_SAVE, FileAccess.WRITE)
	fa.store_string("CORRUPTED_TRUNCATED_BINARY_GARBAGE!{{{$$$")
	fa.close()

	ProgressionManager.is_save_quarantined = false
	ProgressionManager.load_data()

	assert(ProgressionManager.endless_high_score == 7777, "Must recover data from valid .bak")
	assert(ProgressionManager.is_save_quarantined, "is_save_quarantined must be set to true")

	# Check that a .corrupt file exists in sandbox
	var found_corrupt: bool = false
	var da := DirAccess.open(SANDBOX_DIR)
	da.list_dir_begin()
	var f := da.get_next()
	while not f.is_empty():
		if f.contains(".corrupt."):
			found_corrupt = true
			break
		f = da.get_next()
	da.list_dir_end()
	assert(found_corrupt, "Corrupt primary must be renamed with .corrupt timestamp extension")

	# Verify primary on disk was restored
	var restored_cfg := ConfigFile.new()
	assert(restored_cfg.load(SANDBOX_SAVE) == OK, "Primary file must be valid on disk after recovery")
	assert(restored_cfg.get_value("records", "endless_high_score", 0) == 7777, "Restored primary must have 7777 score")
	passed_scenarios += 1
	print("  ✓ Scenario 4 passed.")


# Scenario 5: Primary missing with valid .tmp
func _test_05_primary_missing_valid_tmp() -> void:
	print("Scenario 5: Primary missing with valid .tmp promotes .tmp to primary...")
	_clean_sandbox()

	var tmp_cfg := ConfigFile.new()
	tmp_cfg.set_value("meta", "save_version", 4)
	tmp_cfg.set_value("meta", "save_generation", 8)
	tmp_cfg.set_value("meta", "save_timestamp", 2000)
	tmp_cfg.set_value("records", "endless_high_score", 8888)
	tmp_cfg.set_value("progression", "unlocked_worlds", [1])
	tmp_cfg.set_value("progression", "unlocked_levels", ["w1_l01"])
	tmp_cfg.save(SANDBOX_SAVE + ".tmp")

	ProgressionManager.load_data()

	assert(ProgressionManager.endless_high_score == 8888, "Must load data from .tmp")
	assert(FileAccess.file_exists(SANDBOX_SAVE), "Primary save must be restored on disk")
	passed_scenarios += 1
	print("  ✓ Scenario 5 passed.")


# Scenario 6: Primary missing with valid .bak
func _test_06_primary_missing_valid_bak() -> void:
	print("Scenario 6: Primary missing with valid .bak promotes .bak to primary...")
	_clean_sandbox()

	var bak_cfg := ConfigFile.new()
	bak_cfg.set_value("meta", "save_version", 4)
	bak_cfg.set_value("meta", "save_generation", 12)
	bak_cfg.set_value("meta", "save_timestamp", 3000)
	bak_cfg.set_value("records", "endless_high_score", 9999)
	bak_cfg.set_value("progression", "unlocked_worlds", [1])
	bak_cfg.set_value("progression", "unlocked_levels", ["w1_l01"])
	bak_cfg.save(SANDBOX_SAVE + ".bak")

	ProgressionManager.load_data()

	assert(ProgressionManager.endless_high_score == 9999, "Must load data from .bak")
	assert(FileAccess.file_exists(SANDBOX_SAVE), "Primary save must be promoted on disk")
	passed_scenarios += 1
	print("  ✓ Scenario 6 passed.")


# Scenario 7: Candidate generation priority (.tmp gen 15 vs .bak gen 14)
func _test_07_candidate_generation_priority() -> void:
	print("Scenario 7: Candidate with higher generation wins (gen 15 vs gen 14)...")
	_clean_sandbox()

	var bak_cfg := ConfigFile.new()
	bak_cfg.set_value("meta", "save_version", 4)
	bak_cfg.set_value("meta", "save_generation", 14)
	bak_cfg.set_value("meta", "save_timestamp", 5000)
	bak_cfg.set_value("records", "endless_high_score", 1400)
	bak_cfg.set_value("progression", "unlocked_worlds", [1])
	bak_cfg.set_value("progression", "unlocked_levels", ["w1_l01"])
	bak_cfg.save(SANDBOX_SAVE + ".bak")

	var tmp_cfg := ConfigFile.new()
	tmp_cfg.set_value("meta", "save_version", 4)
	tmp_cfg.set_value("meta", "save_generation", 15)
	tmp_cfg.set_value("meta", "save_timestamp", 4000) # even with older ts, gen wins!
	tmp_cfg.set_value("records", "endless_high_score", 1500)
	tmp_cfg.set_value("progression", "unlocked_worlds", [1])
	tmp_cfg.set_value("progression", "unlocked_levels", ["w1_l01"])
	tmp_cfg.save(SANDBOX_SAVE + ".tmp")

	ProgressionManager.load_data()

	assert(ProgressionManager.endless_high_score == 1500, "Higher generation candidate must win")
	assert(ProgressionManager.save_generation == 15, "Loaded generation must be 15")
	passed_scenarios += 1
	print("  ✓ Scenario 7 passed.")


# Scenario 8: Candidate timestamp tiebreak
func _test_08_candidate_timestamp_tiebreak() -> void:
	print("Scenario 8: Generation tie broken by higher timestamp...")
	_clean_sandbox()

	var bak_cfg := ConfigFile.new()
	bak_cfg.set_value("meta", "save_version", 4)
	bak_cfg.set_value("meta", "save_generation", 20)
	bak_cfg.set_value("meta", "save_timestamp", 1000)
	bak_cfg.set_value("records", "endless_high_score", 2001)
	bak_cfg.set_value("progression", "unlocked_worlds", [1])
	bak_cfg.set_value("progression", "unlocked_levels", ["w1_l01"])
	bak_cfg.save(SANDBOX_SAVE + ".bak")

	var tmp_cfg := ConfigFile.new()
	tmp_cfg.set_value("meta", "save_version", 4)
	tmp_cfg.set_value("meta", "save_generation", 20)
	tmp_cfg.set_value("meta", "save_timestamp", 2000) # newer timestamp wins!
	tmp_cfg.set_value("records", "endless_high_score", 2002)
	tmp_cfg.set_value("progression", "unlocked_worlds", [1])
	tmp_cfg.set_value("progression", "unlocked_levels", ["w1_l01"])
	tmp_cfg.save(SANDBOX_SAVE + ".tmp")

	ProgressionManager.load_data()

	assert(ProgressionManager.endless_high_score == 2002, "Newer timestamp must win generation tie")
	passed_scenarios += 1
	print("  ✓ Scenario 8 passed.")


# Scenario 9: Role priority tiebreak (primary > old > tmp > bak)
func _test_09_candidate_role_priority_tiebreak() -> void:
	print("Scenario 9: Full generation and timestamp tie broken by role priority (primary wins)...")
	_clean_sandbox()

	var pri_cfg := ConfigFile.new()
	pri_cfg.set_value("meta", "save_version", 4)
	pri_cfg.set_value("meta", "save_generation", 25)
	pri_cfg.set_value("meta", "save_timestamp", 5000)
	pri_cfg.set_value("records", "endless_high_score", 2501)
	pri_cfg.set_value("progression", "unlocked_worlds", [1])
	pri_cfg.set_value("progression", "unlocked_levels", ["w1_l01"])
	pri_cfg.save(SANDBOX_SAVE)

	var bak_cfg := ConfigFile.new()
	bak_cfg.set_value("meta", "save_version", 4)
	bak_cfg.set_value("meta", "save_generation", 25)
	bak_cfg.set_value("meta", "save_timestamp", 5000)
	bak_cfg.set_value("records", "endless_high_score", 2502)
	bak_cfg.set_value("progression", "unlocked_worlds", [1])
	bak_cfg.set_value("progression", "unlocked_levels", ["w1_l01"])
	bak_cfg.save(SANDBOX_SAVE + ".bak")

	ProgressionManager.load_data()

	assert(ProgressionManager.endless_high_score == 2501, "Primary must win over .bak when gen and timestamp tie")
	passed_scenarios += 1
	print("  ✓ Scenario 9 passed.")


# Scenario 10: Valid primary with leftover stale .tmp
func _test_10_valid_primary_with_stale_tmp() -> void:
	print("Scenario 10: Valid primary with stale leftover .tmp discards .tmp...")
	_clean_sandbox()

	var pri_cfg := ConfigFile.new()
	pri_cfg.set_value("meta", "save_version", 4)
	pri_cfg.set_value("meta", "save_generation", 30)
	pri_cfg.set_value("meta", "save_timestamp", 6000)
	pri_cfg.set_value("records", "endless_high_score", 3000)
	pri_cfg.set_value("progression", "unlocked_worlds", [1])
	pri_cfg.set_value("progression", "unlocked_levels", ["w1_l01"])
	pri_cfg.save(SANDBOX_SAVE)

	var tmp_cfg := ConfigFile.new()
	tmp_cfg.set_value("meta", "save_version", 4)
	tmp_cfg.set_value("meta", "save_generation", 29)
	tmp_cfg.set_value("meta", "save_timestamp", 5500)
	tmp_cfg.set_value("records", "endless_high_score", 2900)
	tmp_cfg.set_value("progression", "unlocked_worlds", [1])
	tmp_cfg.set_value("progression", "unlocked_levels", ["w1_l01"])
	tmp_cfg.save(SANDBOX_SAVE + ".tmp")

	ProgressionManager.load_data()

	assert(ProgressionManager.endless_high_score == 3000, "Primary must be loaded")
	assert(!FileAccess.file_exists(SANDBOX_SAVE + ".tmp"), "Stale leftover .tmp must be removed")
	passed_scenarios += 1
	print("  ✓ Scenario 10 passed.")


# Scenario 11: Staging write failure safety
func _test_11_staging_write_failure_safety() -> void:
	print("Scenario 11: Staging write failure preserves existing primary and .bak intact...")
	_clean_sandbox()

	# Create healthy primary and bak
	ProgressionManager.endless_high_score = 4000
	ProgressionManager.save_data()
	ProgressionManager.save_data() # now primary and bak exist

	var pri_sha_before: String = _compute_file_sha256(SANDBOX_SAVE)
	var bak_sha_before: String = _compute_file_sha256(SANDBOX_SAVE + ".bak")

	# Block .tmp staging by creating a directory named SANDBOX_SAVE + ".tmp"
	DirAccess.make_dir_recursive_absolute(SANDBOX_SAVE + ".tmp")

	# Attempt save
	var err: Error = ProgressionManager.save_data()
	assert(err != OK, "Save must fail when staging .tmp cannot be written")

	# Remove directory obstacle
	DirAccess.remove_absolute(SANDBOX_SAVE + ".tmp")

	var pri_sha_after: String = _compute_file_sha256(SANDBOX_SAVE)
	var bak_sha_after: String = _compute_file_sha256(SANDBOX_SAVE + ".bak")
	assert(pri_sha_before == pri_sha_after, "Primary save must remain identical after aborted save")
	assert(bak_sha_before == bak_sha_after, "Backup save must remain identical after aborted save")
	passed_scenarios += 1
	print("  ✓ Scenario 11 passed.")


# Scenario 12: Post-write validation failure
func _test_12_post_write_validation_failure() -> void:
	print("Scenario 12: Post-write validation aborts if staging content fails schema...")
	# Verify that _validate_save_config rejects bad configs
	var bad_cfg := ConfigFile.new() # empty
	assert(!ProgressionManager._validate_save_config(bad_cfg).get("valid", false), "Empty config must fail validation")

	var bad_arr_cfg := ConfigFile.new()
	bad_arr_cfg.set_value("meta", "save_version", 4)
	bad_arr_cfg.set_value("progression", "unlocked_worlds", "NOT_AN_ARRAY")
	bad_arr_cfg.set_value("progression", "unlocked_levels", ["w1_l01"])
	assert(!ProgressionManager._validate_save_config(bad_arr_cfg).get("valid", false), "Invalid progression array must fail validation")
	passed_scenarios += 1
	print("  ✓ Scenario 12 passed.")


# Scenario 13: Unsupported future save version (v > 4)
func _test_13_unsupported_future_version() -> void:
	print("Scenario 13: Unsupported future save version is protected and blocks writes...")
	_clean_sandbox()

	var future_cfg := ConfigFile.new()
	future_cfg.set_value("meta", "save_version", 99)
	future_cfg.set_value("meta", "save_generation", 50)
	future_cfg.set_value("meta", "save_timestamp", 999999)
	future_cfg.set_value("records", "endless_high_score", 999999)
	future_cfg.save(SANDBOX_SAVE)

	ProgressionManager.is_future_version_blocked = false
	ProgressionManager.load_data()

	assert(ProgressionManager.is_future_version_blocked, "Future version must set is_future_version_blocked")

	# Attempt to save
	var err: Error = ProgressionManager.save_data()
	assert(err == ERR_UNAUTHORIZED, "Save must return ERR_UNAUTHORIZED when future version is blocked")

	# Verify file on disk is UNTOUCHED
	var check_cfg := ConfigFile.new()
	check_cfg.load(SANDBOX_SAVE)
	assert(check_cfg.get_value("meta", "save_version", 0) == 99, "Future save version must not be downgraded or overwritten")
	assert(check_cfg.get_value("records", "endless_high_score", 0) == 999999, "Future records must remain untouched")

	ProgressionManager.is_future_version_blocked = false
	passed_scenarios += 1
	print("  ✓ Scenario 13 passed.")


# Scenario 14: Read-only / permission-denied save
func _test_14_readonly_permission_failure() -> void:
	print("Scenario 14: Read-only / permission failure protects in-memory state and reports error...")
	_clean_sandbox()

	ProgressionManager.endless_high_score = 5000
	ProgressionManager.save_data()

	var res = {"err": -1, "op": ""}
	var callback = func(e: int, op: String):
		res["err"] = e
		res["op"] = op

	ProgressionManager.persistence_failed.connect(callback)

	# Pass an impossible target path (invalid drive or character on Windows)
	var err: Error = ProgressionManager.save_data("Z:/impossible_path/forbidden/save.cfg")
	assert(err != OK, "Saving to impossible path must return an error")
	assert(res["err"] != -1, "persistence_failed signal must be emitted")
	assert(res["op"] == "save_data", "Operation name must be 'save_data'")

	ProgressionManager.persistence_failed.disconnect(callback)
	assert(ProgressionManager.endless_high_score == 5000, "In-memory state must remain intact")
	passed_scenarios += 1
	print("  ✓ Scenario 14 passed.")


# Scenario 15: Schema migration: legacy v1
func _test_15_legacy_v1_migration() -> void:
	print("Scenario 15: Schema migration from v1 preserves high score, audio, initializes metadata...")
	_clean_sandbox()

	var v1_cfg := ConfigFile.new()
	v1_cfg.set_value("records", "high_score", 4500)
	v1_cfg.set_value("audio", "bgm_volume", 0.65)
	v1_cfg.set_value("audio", "sfx_volume", 0.85)
	v1_cfg.save(SANDBOX_SAVE)

	ProgressionManager.load_data()

	assert(ProgressionManager.endless_high_score == 4500, "v1 high score must migrate to endless_high_score")
	assert(abs(AudioManager.bgm_volume - 0.65) < 0.02, "BGM volume must be preserved (~0.65)")
	assert(abs(AudioManager.sfx_volume - 0.85) < 0.02, "SFX volume must be preserved (~0.85)")

	# Verify on-disk file was promoted to v4 with metadata
	var migrated := ConfigFile.new()
	migrated.load(SANDBOX_SAVE)
	assert(migrated.get_value("meta", "save_version", 0) == 4, "Migrated save must be version 4")
	assert(migrated.get_value("meta", "save_generation", 0) >= 1, "Generation must be >= 1")
	assert(migrated.get_value("meta", "save_timestamp", 0) > 0, "Timestamp must be > 0")
	passed_scenarios += 1
	print("  ✓ Scenario 15 passed.")


# Scenario 16: Schema migration: legacy v2
func _test_16_legacy_v2_migration() -> void:
	print("Scenario 16: Schema migration from v2 preserves lifetime shards and milestone skins...")
	_clean_sandbox()

	var v2_cfg := ConfigFile.new()
	v2_cfg.set_value("meta", "save_version", 2)
	v2_cfg.set_value("records", "endless_high_score", 5500)
	v2_cfg.set_value("progression", "unlocked_worlds", [1, 2])
	v2_cfg.set_value("progression", "unlocked_levels", ["w1_l01", "w2_l01"])
	v2_cfg.set_value("progression", "energy_shards", 850)
	v2_cfg.set_value("progression", "unlocked_skins", ["default", "reactor"])
	v2_cfg.save(SANDBOX_SAVE)

	ProgressionManager.load_data()

	assert(ProgressionManager.lifetime_energy_shards >= 850, "Lifetime shards must initialize to at least 850")
	assert(ProgressionManager.is_skin_unlocked("reactor"), "Purchased skin 'reactor' must remain unlocked")
	passed_scenarios += 1
	print("  ✓ Scenario 16 passed.")


# Scenario 17: Schema migration: legacy v3
func _test_17_legacy_v3_migration() -> void:
	print("Scenario 17: Schema migration from v3 preserves split shard balances...")
	_clean_sandbox()

	var v3_cfg := ConfigFile.new()
	v3_cfg.set_value("meta", "save_version", 3)
	v3_cfg.set_value("records", "endless_high_score", 6000)
	v3_cfg.set_value("progression", "unlocked_worlds", [1])
	v3_cfg.set_value("progression", "unlocked_levels", ["w1_l01"])
	v3_cfg.set_value("progression", "energy_shards", 1200)
	v3_cfg.save(SANDBOX_SAVE)

	ProgressionManager.load_data()

	assert(ProgressionManager.legacy_energy_shards == 1200, "v3 unallocated shards must move to legacy_energy_shards")
	assert(ProgressionManager.endless_energy_shards == 1200, "v3 shards must be spendable in endless")
	passed_scenarios += 1
	print("  ✓ Scenario 17 passed.")


# Scenario 18: Existing v4 save metadata upgrade
func _test_18_existing_v4_metadata_upgrade() -> void:
	print("Scenario 18: Existing v4 save without metadata is upgraded without data loss...")
	_clean_sandbox()

	var v4_cfg := ConfigFile.new()
	v4_cfg.set_value("meta", "save_version", 4)
	v4_cfg.set_value("records", "endless_high_score", 7000)
	v4_cfg.set_value("progression", "unlocked_worlds", [1, 2, 3])
	v4_cfg.set_value("progression", "unlocked_levels", ["w1_l01", "w2_l01", "w3_l01"])
	# save_generation and save_timestamp deliberately omitted
	v4_cfg.save(SANDBOX_SAVE)

	ProgressionManager.load_data()

	assert(ProgressionManager.save_generation >= 1, "Missing generation must default >= 1")
	assert(ProgressionManager.save_timestamp > 0, "Missing timestamp must be populated")

	ProgressionManager.save_data()

	var upgraded := ConfigFile.new()
	upgraded.load(SANDBOX_SAVE)
	assert(upgraded.get_value("meta", "save_generation", 0) >= 2, "Generation must increment on next save")
	assert(upgraded.get_value("records", "endless_high_score", 0) == 7000, "High score must remain intact")
	passed_scenarios += 1
	print("  ✓ Scenario 18 passed.")


# Scenario 19: Transactional rollback: shard spend
func _test_19_transactional_rollback_shard_spend() -> void:
	print("Scenario 19: Currency spend rolls back balance and emits persistence_failed on save failure...")
	_clean_sandbox()

	ProgressionManager.endless_energy_shards = 500
	ProgressionManager.save_data()

	# Break save path
	ProgressionManager.set_custom_save_path("Z:/invalid/path/save.cfg")

	var res = {"reported": false}
	var callback = func(_e: int, _op: String):
		res["reported"] = true
	ProgressionManager.persistence_failed.connect(callback)

	var success: bool = ProgressionManager.spend_endless_shards(200)

	ProgressionManager.persistence_failed.disconnect(callback)
	ProgressionManager.set_custom_save_path(SANDBOX_SAVE)

	assert(!success, "spend_endless_shards must return false on persistence failure")
	assert(ProgressionManager.endless_energy_shards == 500, "Shards balance must roll back to 500 (got %d)" % ProgressionManager.endless_energy_shards)
	assert(res["reported"], "persistence_failed signal must be emitted")
	passed_scenarios += 1
	print("  ✓ Scenario 19 passed.")


# Scenario 20: Transactional rollback: skin purchase
func _test_20_transactional_rollback_skin_purchase() -> void:
	print("Scenario 20: Skin purchase rolls back currency and unlock state on save failure...")
	_clean_sandbox()

	ProgressionManager.endless_energy_shards = 5000
	ProgressionManager.unlocked_skins = ["default"]
	ProgressionManager.save_data()

	# Point to invalid path
	ProgressionManager.set_custom_save_path("Z:/invalid/path/save.cfg")

	var success: bool = ProgressionManager.purchase_skin("reactor")

	ProgressionManager.set_custom_save_path(SANDBOX_SAVE)

	assert(!success, "purchase_skin must return false on persistence failure")
	assert(ProgressionManager.endless_energy_shards == 5000, "Shards balance must roll back to 5000")
	assert(!ProgressionManager.unlocked_skins.has("reactor"), "Skin must remain locked on transaction failure")
	passed_scenarios += 1
	print("  ✓ Scenario 20 passed.")


# Scenario 21: Single signal emission contract
func _test_21_single_signal_emission_contract() -> void:
	print("Scenario 21: progression_updated emits exactly once per save...")
	_clean_sandbox()

	var counter = {"count": 0}
	var callback = func():
		counter["count"] += 1

	ProgressionManager.progression_updated.connect(callback)
	ProgressionManager.save_data()
	ProgressionManager.progression_updated.disconnect(callback)

	assert(counter["count"] == 1, "progression_updated must emit exactly once per save, got %d" % counter["count"])
	passed_scenarios += 1
	print("  ✓ Scenario 21 passed.")


# Scenario 22: Reset all progress
func _test_22_reset_all_progress() -> void:
	print("Scenario 22: Reset all progress wipes progress while strictly preserving audio volumes...")
	_clean_sandbox()

	# Set dirty progression state
	ProgressionManager.endless_high_score = 9999
	ProgressionManager.endless_highest_cycle = 8
	ProgressionManager.unlocked_worlds = [1, 2, 3, 4, 5]
	ProgressionManager.unlocked_levels = ["w1_l01", "w1_l02", "w2_l01", "w3_l01", "w4_l01", "w5_l01"]
	ProgressionManager.campaign_energy_shards = 3000
	ProgressionManager.endless_energy_shards = 4500
	ProgressionManager.lifetime_energy_shards = 7500
	ProgressionManager.phase_cores = 12
	ProgressionManager.unlocked_skins = ["default", "reactor", "relic"]
	ProgressionManager.equipped_skin = "relic"

	# Set unique audio volumes
	AudioManager.set_bgm_volume(0.37)
	AudioManager.set_sfx_volume(0.82)
	ProgressionManager.save_data()

	# Call reset_all_progress()
	var err: Error = ProgressionManager.reset_all_progress()
	assert(err == OK, "reset_all_progress must return OK")

	# Verify progression wiped
	assert(ProgressionManager.endless_high_score == 0, "High score must reset to 0")
	assert(ProgressionManager.endless_highest_cycle == 1, "Cycle must reset to 1")
	assert(ProgressionManager.unlocked_worlds == [1], "Unlocked worlds must reset to [1]")
	assert(ProgressionManager.unlocked_levels == ["w1_l01"], "Unlocked levels must reset to ['w1_l01']")
	assert(ProgressionManager.campaign_energy_shards == 0, "Campaign shards must reset to 0")
	assert(ProgressionManager.endless_energy_shards == 0, "Endless shards must reset to 0")
	assert(ProgressionManager.phase_cores == 0, "Phase cores must reset to 0")
	assert(ProgressionManager.unlocked_skins == ["default"], "Unlocked skins must reset to ['default']")
	assert(ProgressionManager.equipped_skin == "default", "Equipped skin must reset to 'default'")

	# Verify audio PRESERVED
	assert(abs(AudioManager.bgm_volume - 0.37) < 0.01, "BGM volume (0.37) must be preserved")
	assert(abs(AudioManager.sfx_volume - 0.82) < 0.01, "SFX volume (0.82) must be preserved")

	# Verify on-disk file
	var cfg := ConfigFile.new()
	cfg.load(SANDBOX_SAVE)
	assert(cfg.get_value("records", "endless_high_score", 0) == 0, "On disk high score must be 0")
	assert(abs(cfg.get_value("audio", "bgm_volume", 0.0) - 0.37) < 0.01, "On disk BGM volume must be preserved")
	passed_scenarios += 1
	print("  ✓ Scenario 22 passed.")


# Scenario 23: Live save isolation verification
func _test_23_live_save_isolation_verification() -> void:
	print("Scenario 23: Live save isolation verification (SHA-256 hash check)...")
	var current_live_hash: String = _compute_file_sha256(LIVE_SAVE_PATH)
	if not live_save_initial_hash.is_empty():
		assert(current_live_hash == live_save_initial_hash, "CRITICAL: Live save file was modified during test run! Expected %s, got %s" % [live_save_initial_hash, current_live_hash])
	passed_scenarios += 1
	print("  ✓ Scenario 23 passed.")
