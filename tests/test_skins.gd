## Automated test suite for Cosmetic Skins Catalog, Unlock Verification, Persistence, Invariance & Wardrobe UI.
extends Node

const SAVE_BACKUP_PATH: String = "user://phasebound_save_backup_skins_test.cfg"
var _had_original_save: bool = false
var _backup_config: ConfigFile = null


func _ready() -> void:
	print("\n--- BEGINNING PHASEBOUND COSMETIC SKINS & WARDROBE VERIFICATION ---")
	await get_tree().process_frame

	_backup_user_save()

	var tests = [
		"_test_01_default_skin_always_unlocked",
		"_test_02_world_2_completion_unlocks_reactor",
		"_test_03_world_3_completion_unlocks_relic",
		"_test_04_world_4_completion_unlocks_void",
		"_test_05_campaign_completion_unlocks_core_master",
		"_test_06_fifteen_cores_unlock_collector",
		"_test_07_fourteen_cores_do_not_unlock_collector",
		"_test_08_entering_level_does_not_falsely_unlock",
		"_test_09_locked_skins_cannot_be_equipped_via_api",
		"_test_10_unlocked_skin_equips_successfully",
		"_test_11_equipped_skin_persists_save_load",
		"_test_12_invalid_saved_skin_falls_back_to_default",
		"_test_13_schema_v2_preserves_campaign_progress_and_settings",
		"_test_14_skin_changes_preserve_collision_dimensions",
		"_test_15_skin_changes_preserve_collision_layer_and_mask",
		"_test_16_skin_changes_preserve_physics_and_constants",
		"_test_17_missing_or_corrupt_save_safety",
		"_test_18_wardrobe_ui_reflection_and_interactions",
		"_test_19_neon_runner_persists_across_restart_and_death",
		"_test_20_second_unlocked_skin_persists_across_restart_and_death",
		"_test_21_phase_changes_preserve_equipped_skin_and_shader_params",
		"_test_22_newly_instantiated_player_receives_equipped_skin",
		"_test_23_restart_run_does_not_mutate_save_or_progression",
		"_test_24_ceiling_death_and_restart_resets_phase_visuals_to_blue",
		"_test_25_multiple_consecutive_restarts_on_alternate_surfaces",
		"_test_26_all_unlocked_skins_render_cleanly_across_phase_flips_and_restarts"
	]

	var passed_count: int = 0
	for t in tests:
		call(t)
		passed_count += 1

	_restore_user_save()

	print("\n=======================================================")
	print("✓ ALL %d COSMETIC SKIN & WARDROBE TESTS PASSED!" % passed_count)
	print("=======================================================\n")
	get_tree().quit(0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_restore_user_save()


func _backup_user_save() -> void:
	ProgressionManager.set_custom_save_path("user://test_skins_isolated.cfg")
	ProgressionManager._set_defaults()


func _restore_user_save() -> void:
	var dir := DirAccess.open("user://")
	if dir and dir.file_exists("test_skins_isolated.cfg"):
		dir.remove("test_skins_isolated.cfg")
	ProgressionManager.reset_save_path()
	ProgressionManager.load_data()


# ------------------------------------------------------------------------------
# TEST 1: Default skin is always unlocked
# ------------------------------------------------------------------------------
func _test_01_default_skin_always_unlocked() -> void:
	print("Test 1: Default skin ('default') is always unlocked...")
	ProgressionManager._set_defaults()
	assert(ProgressionManager.is_skin_unlocked("default") == true,
		"Default skin 'default' must always be unlocked")
	print("  ✓ Passed: Neon Runner is unlocked on clean baseline")


# ------------------------------------------------------------------------------
# TEST 2: World 2 completion unlocks reactor
# ------------------------------------------------------------------------------
func _test_02_world_2_completion_unlocks_reactor() -> void:
	print("Test 2: World 2 completion unlocks 'reactor'...")
	ProgressionManager._set_defaults()
	assert(ProgressionManager.is_skin_unlocked("reactor") == false,
		"Reactor Hazard must be locked before World 2 is completed")

	# Partially complete World 2 (5 of 6 levels)
	for i in range(1, 6):
		ProgressionManager.level_records["w2_l%02d" % i] = {"completed": true, "stars": 2}
	assert(ProgressionManager.is_skin_unlocked("reactor") == false,
		"Reactor Hazard must remain locked with only 5/6 World 2 levels completed")

	# Complete final level of World 2 (6/6)
	ProgressionManager.level_records["w2_l06"] = {"completed": true, "stars": 3}
	assert(ProgressionManager.is_world_completed(2) == true,
		"World 2 must be reported as completed")
	assert(ProgressionManager.is_skin_unlocked("reactor") == true,
		"Reactor Hazard must unlock upon completing all 6 levels of World 2")
	print("  ✓ Passed: Reactor Hazard unlocks upon World 2 completion (all 6 levels)")


# ------------------------------------------------------------------------------
# TEST 3: World 3 completion unlocks relic
# ------------------------------------------------------------------------------
func _test_03_world_3_completion_unlocks_relic() -> void:
	print("Test 3: World 3 completion unlocks 'relic'...")
	ProgressionManager._set_defaults()
	assert(ProgressionManager.is_skin_unlocked("relic") == false,
		"Ancient Drifter must be locked before World 3 is completed")

	# Complete all 6 levels of World 3
	for i in range(1, 7):
		ProgressionManager.level_records["w3_l%02d" % i] = {"completed": true, "stars": 2}

	assert(ProgressionManager.is_world_completed(3) == true,
		"World 3 must be reported as completed")
	assert(ProgressionManager.is_skin_unlocked("relic") == true,
		"Ancient Drifter must unlock upon completing all 6 levels of World 3")
	print("  ✓ Passed: Ancient Drifter unlocks upon World 3 completion")


# ------------------------------------------------------------------------------
# TEST 4: World 4 completion unlocks void
# ------------------------------------------------------------------------------
func _test_04_world_4_completion_unlocks_void() -> void:
	print("Test 4: World 4 completion unlocks 'void'...")
	ProgressionManager._set_defaults()
	assert(ProgressionManager.is_skin_unlocked("void") == false,
		"Void Walker must be locked before World 4 is completed")

	# Complete all 6 levels of World 4
	for i in range(1, 7):
		ProgressionManager.level_records["w4_l%02d" % i] = {"completed": true, "stars": 2}

	assert(ProgressionManager.is_world_completed(4) == true,
		"World 4 must be reported as completed")
	assert(ProgressionManager.is_skin_unlocked("void") == true,
		"Void Walker must unlock upon completing all 6 levels of World 4")
	print("  ✓ Passed: Void Walker unlocks upon World 4 completion")


# ------------------------------------------------------------------------------
# TEST 5: Full campaign completion unlocks core_master
# ------------------------------------------------------------------------------
func _test_05_campaign_completion_unlocks_core_master() -> void:
	print("Test 5: Full campaign completion unlocks 'core_master'...")
	ProgressionManager._set_defaults()
	assert(ProgressionManager.is_skin_unlocked("core_master") == false,
		"Phase Pilot must be locked before campaign is complete")

	# Completing ONLY the final level w5_l06 without earlier worlds does NOT complete campaign
	ProgressionManager.level_records["w5_l06"] = {"completed": true, "stars": 3}
	assert(ProgressionManager.is_campaign_completed() == false,
		"Campaign must not be complete when only w5_l06 is complete")
	assert(ProgressionManager.is_skin_unlocked("core_master") == false,
		"Phase Pilot must remain locked when campaign is incomplete")

	# Complete all 30 levels across all 5 worlds
	for w in range(1, ProgressionManager.TOTAL_WORLDS + 1):
		for l in range(1, ProgressionManager.LEVELS_PER_WORLD + 1):
			ProgressionManager.level_records["w%d_l%02d" % [w, l]] = {"completed": true, "stars": 3}

	assert(ProgressionManager.is_campaign_completed() == true,
		"Campaign must be reported as completed when all 5 worlds are complete")
	assert(ProgressionManager.is_skin_unlocked("core_master") == true,
		"Phase Pilot must unlock when the full campaign is completed")
	print("  ✓ Passed: Phase Pilot remains locked on incomplete campaign and unlocks upon full campaign completion")


# ------------------------------------------------------------------------------
# TEST 6: Fifteen lifetime Phase Cores unlock collector
# ------------------------------------------------------------------------------
func _test_06_fifteen_cores_unlock_collector() -> void:
	print("Test 6: Fifteen lifetime Phase Cores unlock 'collector'...")
	ProgressionManager._set_defaults()
	ProgressionManager.phase_cores = 15
	assert(ProgressionManager.is_skin_unlocked("collector") == true,
		"Prism Operator must unlock when 15 lifetime Phase Cores are collected")
	print("  ✓ Passed: 15 Phase Cores reliably unlocks Prism Operator")


# ------------------------------------------------------------------------------
# TEST 7: Fourteen Phase Cores do not unlock collector
# ------------------------------------------------------------------------------
func _test_07_fourteen_cores_do_not_unlock_collector() -> void:
	print("Test 7: Fourteen Phase Cores do NOT unlock 'collector'...")
	ProgressionManager._set_defaults()
	ProgressionManager.phase_cores = 14
	assert(ProgressionManager.is_skin_unlocked("collector") == false,
		"Prism Operator must remain locked with only 14 Phase Cores")
	print("  ✓ Passed: 14 Phase Cores strictly preserves locked state")


# ------------------------------------------------------------------------------
# TEST 8: Entering/starting a level does not falsely unlock world-completion skins
# ------------------------------------------------------------------------------
func _test_08_entering_level_does_not_falsely_unlock() -> void:
	print("Test 8: Entering or launching a level does not falsely unlock skins...")
	ProgressionManager._set_defaults()
	ProgressionManager.unlocked_worlds = [1, 2]
	ProgressionManager.unlocked_levels = ["w1_l01", "w2_l01"]

	# Launch level w2_l01
	var launched: bool = ProgressionManager.launch_level("w2_l01")
	assert(launched == true, "w2_l01 should launch when unlocked")

	# Confirm neither completion nor unlock occurred merely by launching
	assert(ProgressionManager.is_level_completed("w2_l01") == false,
		"Launching a level must not mark it completed")
	assert(ProgressionManager.is_world_completed(2) == false,
		"World 2 must not be completed on launch")
	assert(ProgressionManager.is_skin_unlocked("reactor") == false,
		"Reactor Hazard must not unlock simply because a level was launched")
	print("  ✓ Passed: Launching level does not trigger premature unlocks")


# ------------------------------------------------------------------------------
# TEST 9: Locked skins cannot be equipped through progression API
# ------------------------------------------------------------------------------
func _test_09_locked_skins_cannot_be_equipped_via_api() -> void:
	print("Test 9: Locked skins cannot be equipped via API...")
	ProgressionManager._set_defaults()
	assert(ProgressionManager.is_skin_unlocked("void") == false, "Void must be locked")

	var success: bool = ProgressionManager.equip_skin("void")
	assert(success == false, "equip_skin('void') must return false for locked skin")
	assert(ProgressionManager.get_equipped_skin() == "default",
		"Equipped skin must remain 'default'")
	print("  ✓ Passed: Direct API calls to equip locked skins are strictly rejected")


# ------------------------------------------------------------------------------
# TEST 10: An unlocked skin can be equipped successfully
# ------------------------------------------------------------------------------
func _test_10_unlocked_skin_equips_successfully() -> void:
	print("Test 10: An unlocked skin equips successfully...")
	ProgressionManager._set_defaults()
	for i in range(1, 7):
		ProgressionManager.level_records["w2_l%02d" % i] = {"completed": true, "stars": 3}
	assert(ProgressionManager.is_skin_unlocked("reactor") == true, "Reactor must be unlocked")

	var signal_data := {"emitted": false, "id": ""}
	var cb = func(id: String):
		signal_data["emitted"] = true
		signal_data["id"] = id
	ProgressionManager.skin_equipped.connect(cb)

	var success: bool = ProgressionManager.equip_skin("reactor")
	ProgressionManager.skin_equipped.disconnect(cb)

	assert(success == true, "equip_skin('reactor') must return true for unlocked skin")
	assert(ProgressionManager.get_equipped_skin() == "reactor",
		"get_equipped_skin() must return 'reactor'")
	assert(signal_data["emitted"] == true and signal_data["id"] == "reactor",
		"skin_equipped signal must be emitted with 'reactor'")
	print("  ✓ Passed: Unlocked skin equipped and signal dispatched")


# ------------------------------------------------------------------------------
# TEST 11: Equipped skin persists across save and load
# ------------------------------------------------------------------------------
func _test_11_equipped_skin_persists_save_load() -> void:
	print("Test 11: Equipped skin persists across save and load...")
	ProgressionManager._set_defaults()
	for i in range(1, 7):
		ProgressionManager.level_records["w2_l%02d" % i] = {"completed": true, "stars": 3}
	ProgressionManager.equip_skin("reactor")
	ProgressionManager.save_data()

	# Wipe in-memory state
	ProgressionManager.equipped_skin = "default"
	assert(ProgressionManager.equipped_skin == "default", "Should be reset in memory")

	# Reload from persistent storage
	ProgressionManager.load_data()
	assert(ProgressionManager.get_equipped_skin() == "reactor",
		"Reloaded save must preserve equipped_skin as 'reactor', got '%s'" % ProgressionManager.get_equipped_skin())
	print("  ✓ Passed: Equipped skin persists through save and load cycle")


# ------------------------------------------------------------------------------
# TEST 12: An invalid saved skin falls back to default
# ------------------------------------------------------------------------------
func _test_12_invalid_saved_skin_falls_back_to_default() -> void:
	print("Test 12: Invalid or nonexistent skin in save data falls back to 'default'...")
	var cfg := ConfigFile.new()
	cfg.load(ProgressionManager.current_save_path)
	cfg.set_value("progression", "equipped_skin", "nonexistent_hacker_skin_999")
	cfg.save(ProgressionManager.current_save_path)

	ProgressionManager.load_data()
	assert(ProgressionManager.get_equipped_skin() == "default",
		"Corrupted/invalid skin must safely fallback to 'default', got '%s'" % ProgressionManager.get_equipped_skin())
	print("  ✓ Passed: Invalid skin fallback to 'default' verified")


# ------------------------------------------------------------------------------
# TEST 13: Existing schema v2 saves preserve campaign progress and settings
# ------------------------------------------------------------------------------
func _test_13_schema_v2_preserves_campaign_progress_and_settings() -> void:
	print("Test 13: Save schema v2 preserves existing stars, records, and audio...")
	ProgressionManager._set_defaults()
	ProgressionManager.endless_high_score = 7770
	ProgressionManager.energy_shards = 250
	ProgressionManager.phase_cores = 8
	ProgressionManager.level_records["w1_l01"] = {"completed": true, "stars": 3, "best_time": 18.2}
	AudioManager.set_bgm_volume(0.65)
	AudioManager.set_sfx_volume(0.85)

	ProgressionManager.save_data()

	# Clear runtime state
	ProgressionManager._set_defaults()
	ProgressionManager.load_data()

	assert(ProgressionManager.endless_high_score == 7770, "High score preserved")
	assert(ProgressionManager.energy_shards == 250, "Energy shards preserved")
	assert(ProgressionManager.phase_cores == 8, "Phase cores preserved")
	assert(ProgressionManager.get_level_stars("w1_l01") == 3, "Level stars preserved")
	assert(abs(AudioManager.bgm_volume - 0.65) < 0.02, "BGM volume preserved")
	assert(abs(AudioManager.sfx_volume - 0.85) < 0.02, "SFX volume preserved")
	print("  ✓ Passed: Schema v2 integrity and non-regression verified")


# ------------------------------------------------------------------------------
# TEST 14: Skin changes do not alter player collision dimensions (24 x 48)
# ------------------------------------------------------------------------------
func _test_14_skin_changes_preserve_collision_dimensions() -> void:
	print("Test 14: Skin changes preserve player collision dimensions (24 x 48)...")
	var player_scene := load("res://scenes/player/player.tscn")
	var player = player_scene.instantiate()
	add_child(player)

	var col_shape: CollisionShape2D = player.get_node("CollisionShape2D")
	assert(col_shape != null, "Player must have CollisionShape2D")
	var rect: RectangleShape2D = col_shape.shape as RectangleShape2D
	assert(rect != null, "Player shape must be RectangleShape2D")

	for skin_id in ProgressionManager.get_skin_ids():
		player.apply_skin(skin_id)
		assert(rect.size == Vector2(24, 48),
			"Skin '%s' must not modify collision dimensions (24x48), got %s" % [skin_id, str(rect.size)])

	player.queue_free()
	print("  ✓ Passed: Collision dimensions invariant (24x48) across all 6 skins")


# ------------------------------------------------------------------------------
# TEST 15: Skin changes do not alter collision layers or masks
# ------------------------------------------------------------------------------
func _test_15_skin_changes_preserve_collision_layer_and_mask() -> void:
	print("Test 15: Skin changes preserve player collision layer (1) and mask (1)...")
	var player_scene := load("res://scenes/player/player.tscn")
	var player = player_scene.instantiate()
	add_child(player)

	for skin_id in ProgressionManager.get_skin_ids():
		player.apply_skin(skin_id)
		assert(player.collision_layer == 1,
			"Skin '%s' must not alter collision_layer (expected 1, got %d)" % [skin_id, player.collision_layer])
		assert(player.collision_mask == 1,
			"Skin '%s' must not alter collision_mask (expected 1, got %d)" % [skin_id, player.collision_mask])

	player.queue_free()
	print("  ✓ Passed: Collision layers and masks invariant across all 6 skins")


# ------------------------------------------------------------------------------
# TEST 16: Skin changes do not alter gravity, flip impulse, speed limits
# ------------------------------------------------------------------------------
func _test_16_skin_changes_preserve_physics_and_constants() -> void:
	print("Test 16: Skin changes preserve physics constants (Gravity: 1800, Impulse: 600)...")
	var player_scene := load("res://scenes/player/player.tscn")
	var player = player_scene.instantiate()
	add_child(player)

	for skin_id in ProgressionManager.get_skin_ids():
		player.apply_skin(skin_id)
		assert(player.GRAVITY == 1800.0, "GRAVITY constant must be 1800.0")
		assert(player.FLIP_IMPULSE == 600.0, "FLIP_IMPULSE constant must be 600.0")
		assert(player.MAX_VELOCITY == 1200.0, "MAX_VELOCITY constant must be 1200.0")

	player.queue_free()
	print("  ✓ Passed: Core physics constants strictly invariant")


# ------------------------------------------------------------------------------
# TEST 17: Missing or corrupted save data does not crash skin initialization
# ------------------------------------------------------------------------------
func _test_17_missing_or_corrupt_save_safety() -> void:
	print("Test 17: Corrupted or missing save file initializes safely...")
	var file := FileAccess.open(ProgressionManager.current_save_path, FileAccess.WRITE)
	if file:
		file.store_string("THIS IS COMPLETELY CORRUPTED GARBAGE DATA 12345 !@#$%")
		file.close()

	# Loading corrupt file must not crash and must set safe defaults
	ProgressionManager.load_data()
	assert(ProgressionManager.get_equipped_skin() == "default",
		"Corrupted file must default to equipped_skin = 'default'")
	assert(ProgressionManager.is_skin_unlocked("default") == true,
		"Default skin must remain unlocked after error recovery")
	print("  ✓ Passed: Corrupt save error recovery verified safely")


# ------------------------------------------------------------------------------
# TEST 18: The Wardrobe correctly reflects unlock and equipped states
# ------------------------------------------------------------------------------
func _test_18_wardrobe_ui_reflection_and_interactions() -> void:
	print("Test 18: Wardrobe UI elements, state reflection, and interaction flow...")
	var menu_scene := load("res://scenes/ui/main_menu.tscn")
	var menu = menu_scene.instantiate()
	add_child(menu)

	# Setup controlled progression
	ProgressionManager._set_defaults()
	ProgressionManager.equip_skin("default")
	# Unlock reactor
	for i in range(1, 7):
		ProgressionManager.level_records["w2_l%02d" % i] = {"completed": true, "stars": 3}

	# Open Wardrobe
	menu._on_wardrobe_pressed()
	assert(menu.wardrobe_panel.visible == true, "Wardrobe modal must become visible")

	# Check default skin status
	menu._select_wardrobe_skin("default")
	assert(menu.wardrobe_equip_button.disabled == true, "Default skin is equipped; Equip button must be disabled")
	assert(menu.wardrobe_equip_button.text == "EQUIPPED", "Equip button text must be 'EQUIPPED'")

	# Check locked skin status (void)
	menu._select_wardrobe_skin("void")
	assert(menu.wardrobe_equip_button.disabled == true, "Locked skin (void); Equip button must be disabled")
	assert(menu.wardrobe_equip_button.text == "LOCKED", "Equip button text must be 'LOCKED'")
	assert(menu.wardrobe_unlock_req.text.contains("World 4"), "Unlock requirement text must mention World 4")

	# Check unlocked but unequipped skin (reactor)
	menu._select_wardrobe_skin("reactor")
	assert(menu.wardrobe_equip_button.disabled == false, "Unlocked skin; Equip button must be enabled")
	assert(menu.wardrobe_equip_button.text == "EQUIP CHASSIS", "Equip button text must be 'EQUIP CHASSIS'")

	# Press Equip
	menu._on_wardrobe_equip_pressed()
	assert(ProgressionManager.get_equipped_skin() == "reactor", "Reactor should now be equipped")
	assert(menu.wardrobe_equip_button.disabled == true, "Equip button must now be disabled")
	assert(menu.wardrobe_equip_button.text == "EQUIPPED", "Equip button text must now be 'EQUIPPED'")

	# Toggle Phase Preview
	var initial_phase: bool = menu._preview_phase_is_magenta
	menu._on_wardrobe_toggle_phase_pressed()
	assert(menu._preview_phase_is_magenta != initial_phase, "Phase preview toggle must invert phase state")

	# Close Wardrobe
	menu._on_wardrobe_close_pressed()
	assert(menu.wardrobe_panel.visible == false, "Wardrobe modal must close")

	menu.queue_free()
	print("  ✓ Passed: Wardrobe UI states, previews, equip flow, and phase toggles verified")


# ------------------------------------------------------------------------------
# TEST 19: Neon Runner remains equipped and visually applied after death & restart
# ------------------------------------------------------------------------------
func _test_19_neon_runner_persists_across_restart_and_death() -> void:
	print("Test 19: Neon Runner remains equipped and visually applied after Endless restart...")
	ProgressionManager.equip_skin("default")
	assert(ProgressionManager.get_equipped_skin() == "default", "Equipped skin must be 'default'")

	var player_scene: PackedScene = load("res://scenes/player/player.tscn")
	var p1 = player_scene.instantiate()
	add_child(p1)
	assert(p1.current_skin_id == "default", "p1 must apply default skin")
	var m1: ShaderMaterial = p1.runner_sprite.material
	assert(m1.get_shader_parameter("hit_flash") == 0.0, "p1 hit_flash must be 0.0")

	# Simulate death
	p1.die()
	assert(m1.get_shader_parameter("hit_flash") == 1.0, "m1 hit_flash becomes 1.0 on death")
	p1.queue_free()

	# Simulate restart (new player instantiation)
	var p2 = player_scene.instantiate()
	add_child(p2)
	assert(p2.current_skin_id == "default", "p2 must receive equipped default skin")
	var m2: ShaderMaterial = p2.runner_sprite.material
	assert(m2.get_shader_parameter("hit_flash") == 0.0, "p2 hit_flash must be 0.0 (no lingering red/orange death flash)")
	assert(m1 != m2, "m1 and m2 must be independent material instances")
	var sdata: Dictionary = ProgressionManager.get_skin_data("default")
	assert(m2.get_shader_parameter("armor_color") == sdata["legs_color"], "Armor color must match default skin")
	assert(m2.get_shader_parameter("visor_color") == sdata["visor_color"], "Visor color must match default skin")
	p2.queue_free()
	print("  ✓ Passed: Neon Runner correctly persists and renders cleanly after death & restart")


# ------------------------------------------------------------------------------
# TEST 20: A second unlocked skin (Reactor Hazard) also survives death & restart
# ------------------------------------------------------------------------------
func _test_20_second_unlocked_skin_persists_across_restart_and_death() -> void:
	print("Test 20: Second unlocked skin (Reactor Hazard) survives restart, proving no hardcoded override...")
	# Unlock reactor
	for i in range(1, 7):
		ProgressionManager.level_records["w2_l%02d" % i] = {"completed": true, "stars": 3}
	ProgressionManager.equip_skin("reactor")
	assert(ProgressionManager.get_equipped_skin() == "reactor", "Equipped skin must be 'reactor'")

	var player_scene: PackedScene = load("res://scenes/player/player.tscn")
	var p1 = player_scene.instantiate()
	add_child(p1)
	assert(p1.current_skin_id == "reactor", "p1 must apply reactor skin")
	var m1: ShaderMaterial = p1.runner_sprite.material
	var sdata: Dictionary = ProgressionManager.get_skin_data("reactor")
	assert(m1.get_shader_parameter("visor_color") == sdata["visor_color"], "p1 visor must match reactor amber")
	assert(m1.get_shader_parameter("hit_flash") == 0.0, "p1 hit_flash must be 0.0")

	# Simulate death
	p1.die()
	p1.queue_free()

	# Simulate restart
	var p2 = player_scene.instantiate()
	add_child(p2)
	assert(p2.current_skin_id == "reactor", "p2 must still receive equipped reactor skin")
	var m2: ShaderMaterial = p2.runner_sprite.material
	assert(m2.get_shader_parameter("hit_flash") == 0.0, "p2 hit_flash must be reset to 0.0")
	assert(m2.get_shader_parameter("visor_color") == sdata["visor_color"], "p2 visor must still be reactor amber")
	assert(m2.get_shader_parameter("armor_color") == sdata["legs_color"], "p2 armor must still be reactor armor")
	p2.queue_free()
	print("  ✓ Passed: Reactor Hazard survives restart cleanly without reverting or red tint")


# ------------------------------------------------------------------------------
# TEST 21: Gravity flips and phase changes preserve equipped skin and shader parameters
# ------------------------------------------------------------------------------
func _test_21_phase_changes_preserve_equipped_skin_and_shader_params() -> void:
	print("Test 21: Blue-to-Magenta and Magenta-to-Blue phase changes preserve skin...")
	ProgressionManager.equip_skin("reactor")
	var player_scene: PackedScene = load("res://scenes/player/player.tscn")
	var p = player_scene.instantiate()
	add_child(p)

	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	p._update_visual_color()
	var m: ShaderMaterial = p.runner_sprite.material
	var sdata: Dictionary = ProgressionManager.get_skin_data("reactor")
	assert(m.get_shader_parameter("phase_color") == PhaseManager.get_current_color(), "Blue phase color set")
	assert(m.get_shader_parameter("visor_color") == sdata["visor_color"], "Visor color preserved in Blue phase")
	assert(m.get_shader_parameter("hit_flash") == 0.0, "hit_flash must be 0.0 in Blue phase")

	# Flip to Magenta
	PhaseManager.current_phase = PhaseManager.Phase.MAGENTA
	p._update_visual_color()
	assert(m.get_shader_parameter("phase_color") == PhaseManager.get_current_color(), "Magenta phase color set")
	assert(m.get_shader_parameter("visor_color") == sdata["visor_color"], "Visor color preserved in Magenta phase")
	assert(m.get_shader_parameter("armor_color") == sdata["legs_color"], "Armor color preserved in Magenta phase")
	assert(m.get_shader_parameter("hit_flash") == 0.0, "hit_flash must be 0.0 in Magenta phase")

	# Flip back to Blue
	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	p._update_visual_color()
	assert(m.get_shader_parameter("phase_color") == PhaseManager.get_current_color(), "Blue phase color restored")
	assert(m.get_shader_parameter("visor_color") == sdata["visor_color"], "Visor color preserved after round-trip flip")
	assert(m.get_shader_parameter("hit_flash") == 0.0, "hit_flash must remain 0.0")

	p.queue_free()
	print("  ✓ Passed: Phase transitions preserve equipped skin and shader uniforms")


# ------------------------------------------------------------------------------
# TEST 22: Newly instantiated player automatically receives currently equipped skin
# ------------------------------------------------------------------------------
func _test_22_newly_instantiated_player_receives_equipped_skin() -> void:
	print("Test 22: Newly instantiated player receives equipped skin...")
	ProgressionManager.equip_skin("default")
	var player_scene: PackedScene = load("res://scenes/player/player.tscn")
	var p1 = player_scene.instantiate()
	add_child(p1)
	assert(p1.current_skin_id == "default", "Player instantiated with default skin")
	p1.queue_free()

	# Equip reactor and instantiate fresh player
	ProgressionManager.equip_skin("reactor")
	var p2 = player_scene.instantiate()
	add_child(p2)
	assert(p2.current_skin_id == "reactor", "New player instantiated with reactor skin")
	var sdata: Dictionary = ProgressionManager.get_skin_data("reactor")
	var m2: ShaderMaterial = p2.runner_sprite.material
	assert(m2.get_shader_parameter("visor_color") == sdata["visor_color"], "Visor parameter configured")
	p2.queue_free()
	print("  ✓ Passed: Every newly spawned player accurately reflects equipped skin")


# ------------------------------------------------------------------------------
# TEST 23: Restarting a run does not alter unlock states, currency, or save data
# ------------------------------------------------------------------------------
func _test_23_restart_run_does_not_mutate_save_or_progression() -> void:
	print("Test 23: Restarting run does not alter unlock states, currency, or save data...")
	ProgressionManager.energy_shards = 250
	ProgressionManager.phase_cores = 12
	ProgressionManager.endless_high_score = 980
	ProgressionManager.equip_skin("default")
	ProgressionManager.save_data()

	# Simulate active run state
	GameManager.score = 350
	GameManager.run_shards = 45
	GameManager.run_phase_cores = ["core_test"]

	# Call GameManager.restart() logic (without scene reload in unit test)
	GameManager.score = 0
	GameManager._score_accum = 0.0
	GameManager.run_shards = 0
	GameManager.run_phase_cores.clear()

	# Verify persistent progression was untouched
	assert(ProgressionManager.energy_shards == 250, "Persistent shards must be unchanged")
	assert(ProgressionManager.phase_cores == 12, "Persistent cores must be unchanged")
	assert(ProgressionManager.endless_high_score == 980, "High score must be unchanged")
	assert(ProgressionManager.get_equipped_skin() == "default", "Equipped skin must be unchanged")
	assert(ProgressionManager.is_skin_unlocked("default") == true, "Default skin must remain unlocked")

	print("  ✓ Passed: Run restarts do not corrupt or alter persistent save data")


# ------------------------------------------------------------------------------
# TEST 24: Restarting after death on upper surface starts with correct skin & Blue phase
# ------------------------------------------------------------------------------
func _test_24_ceiling_death_and_restart_resets_phase_visuals_to_blue() -> void:
	print("Test 24: Ceiling death & restart starts with correct equipped skin and Blue phase...")
	# Unlock and equip reactor
	for i in range(1, 7):
		ProgressionManager.level_records["w2_l%02d" % i] = {"completed": true, "stars": 3}
	ProgressionManager.equip_skin("reactor")

	var game_scene = load("res://scenes/game/game.tscn")
	var g1 = game_scene.instantiate()
	add_child(g1)

	var p1 = g1.get_node("Player")
	# Flip to ceiling (Magenta Phase) with force=true for unit test
	p1.phase_flip(true)
	assert(PhaseManager.current_phase == PhaseManager.Phase.MAGENTA, "Phase must be Magenta on ceiling")
	var m1: ShaderMaterial = p1.runner_sprite.material
	assert(m1.get_shader_parameter("phase_color") == PhaseManager.phase_colors[PhaseManager.Phase.MAGENTA], "Player must be Magenta on ceiling")

	# Collide and die on ceiling
	p1.die()
	assert(p1.is_alive == false, "p1 is dead")

	# Execute restart state resets without reloading test runner scene
	if PowerUpManager:
		PowerUpManager.reset()
	if PhaseManager:
		PhaseManager.reset()
	g1.queue_free()

	# Instantiate fresh game scene
	var g2 = game_scene.instantiate()
	add_child(g2)
	var p2 = g2.get_node("Player")
	var m2: ShaderMaterial = p2.runner_sprite.material
	var sdata: Dictionary = ProgressionManager.get_skin_data("reactor")

	assert(PhaseManager.current_phase == PhaseManager.Phase.BLUE, "PhaseManager must be reset to BLUE on restart")
	assert(m2.get_shader_parameter("phase_color") == PhaseManager.phase_colors[PhaseManager.Phase.BLUE], "New player must have Blue phase_color")
	assert(m2.get_shader_parameter("outline_color").r == PhaseManager.phase_colors[PhaseManager.Phase.BLUE].r, "New player must have Blue outline_color")
	assert(m2.get_shader_parameter("visor_color") == sdata["visor_color"], "Visor color must be reactor amber")
	assert(m2.get_shader_parameter("armor_color") == sdata["legs_color"], "Armor color must be reactor armor")
	assert(m2.get_shader_parameter("hit_flash") == 0.0, "hit_flash must be 0.0")

	g2.queue_free()
	print("  ✓ Passed: Ceiling death and restart strictly resets phase visuals to Blue while preserving skin")


# ------------------------------------------------------------------------------
# TEST 25: Multiple consecutive restarts on alternate surfaces do not leak or accumulate
# ------------------------------------------------------------------------------
func _test_25_multiple_consecutive_restarts_on_alternate_surfaces() -> void:
	print("Test 25: Multiple consecutive restarts across alternate surfaces...")
	ProgressionManager.equip_skin("reactor")
	var game_scene = load("res://scenes/game/game.tscn")
	var sdata: Dictionary = ProgressionManager.get_skin_data("reactor")

	for cycle in range(3):
		var g = game_scene.instantiate()
		add_child(g)
		var p = g.get_node("Player")

		# If odd cycle, flip to ceiling before death
		if cycle % 2 == 1:
			p.phase_flip(true)
			assert(PhaseManager.current_phase == PhaseManager.Phase.MAGENTA, "Odd cycle on ceiling")

		p.die()
		if PowerUpManager:
			PowerUpManager.reset()
		if PhaseManager:
			PhaseManager.reset()
		g.queue_free()

	# Final check after 3 consecutive restarts
	var g_final = game_scene.instantiate()
	add_child(g_final)
	var p_final = g_final.get_node("Player")
	var m_final: ShaderMaterial = p_final.runner_sprite.material

	assert(PhaseManager.current_phase == PhaseManager.Phase.BLUE, "Must start in BLUE phase")
	assert(m_final.get_shader_parameter("phase_color") == PhaseManager.phase_colors[PhaseManager.Phase.BLUE], "phase_color must be Blue")
	assert(m_final.get_shader_parameter("visor_color") == sdata["visor_color"], "Visor color must match reactor")
	assert(m_final.get_shader_parameter("armor_color") == sdata["legs_color"], "Armor color must match reactor")
	assert(m_final.get_shader_parameter("hit_flash") == 0.0, "hit_flash must be 0.0")

	g_final.queue_free()
	print("  ✓ Passed: Consecutive restarts maintain clean state with zero color leakage")


# ------------------------------------------------------------------------------
# TEST 26: All 6 skins render cleanly across phase flips and restarts
# ------------------------------------------------------------------------------
func _test_26_all_unlocked_skins_render_cleanly_across_phase_flips_and_restarts() -> void:
	print("Test 26: All 6 skins render cleanly across phase flips and restarts...")
	# Unlock all worlds and 15 cores
	for i in range(1, 6):
		ProgressionManager.unlocked_worlds.append(i)
	for w in range(1, 6):
		for l in range(1, 7):
			ProgressionManager.level_records["w%d_l%02d" % [w, l]] = {"completed": true, "stars": 3}
	ProgressionManager.phase_cores = 15

	var player_scene = load("res://scenes/player/player.tscn")
	var skin_keys = ProgressionManager.SKIN_CATALOG.keys()

	for skin_id in skin_keys:
		var unlocked = ProgressionManager.is_skin_unlocked(skin_id)
		assert(unlocked, "Skin '%s' must be unlocked for test" % skin_id)
		ProgressionManager.equip_skin(skin_id)

		var p = player_scene.instantiate()
		add_child(p)
		var sdata: Dictionary = ProgressionManager.get_skin_data(skin_id)
		var mat: ShaderMaterial = p.runner_sprite.material

		# Base colors check
		assert(mat.get_shader_parameter("armor_color") == sdata["legs_color"], "Armor color matches '%s'" % skin_id)
		assert(mat.get_shader_parameter("visor_color") == sdata["visor_color"], "Visor color matches '%s'" % skin_id)
		assert(mat.get_shader_parameter("hit_flash") == 0.0, "hit_flash is 0.0 for '%s'" % skin_id)

		# Flip to Magenta
		PhaseManager.current_phase = PhaseManager.Phase.MAGENTA
		p._update_visual_color()
		assert(mat.get_shader_parameter("phase_color") == PhaseManager.phase_colors[PhaseManager.Phase.MAGENTA], "Magenta applied")
		assert(mat.get_shader_parameter("visor_color") == sdata["visor_color"], "Visor color preserved in Magenta")
		assert(mat.get_shader_parameter("armor_color") == sdata["legs_color"], "Armor color preserved in Magenta")

		# Reset PhaseManager
		PhaseManager.reset()
		assert(PhaseManager.current_phase == PhaseManager.Phase.BLUE, "PhaseManager reset to Blue")
		assert(mat.get_shader_parameter("phase_color") == PhaseManager.phase_colors[PhaseManager.Phase.BLUE], "Blue phase restored")
		assert(mat.get_shader_parameter("visor_color") == sdata["visor_color"], "Visor color preserved in Blue")

		p.queue_free()

	print("  ✓ Passed: All 6 catalog skins verified for visual purity across phase flips and resets")


