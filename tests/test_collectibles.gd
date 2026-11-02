## Comprehensive automated test suite for Milestone 4.1: Collectible Foundation & Shard System.
## Validates phase attunement, ghost crystals, atomic single-collection,
## Phase Core dual-polarity, persistent totals, restart reset, and HUD updates.
extends Node

var shard_scene: PackedScene = preload("res://scenes/collectibles/energy_shard.tscn")
var core_scene: PackedScene = preload("res://scenes/collectibles/phase_core.tscn")
var hud_scene: PackedScene = preload("res://scenes/ui/hud.tscn")


func _ready() -> void:
	print("\n--- BEGINNING MILESTONE 4.1 COLLECTIBLES VERIFICATION ---")
	await get_tree().process_frame

	_test_phase_attunement_and_ghost_visibility()
	_test_single_collection_invariant()
	_test_ghost_intangibility()
	_test_phase_core_dual_polarity_and_persistence()
	_test_banking_and_restart_behavior()
	_test_hud_counters_and_pausable()
	_test_catalog_collectibles_integrity()

	print("--- ALL MILESTONE 4.1 COLLECTIBLES TESTS PASSED SUCCESSFULLY! ---")
	get_tree().quit(0)


func _create_mock_player() -> CharacterBody2D:
	var player := CharacterBody2D.new()
	player.add_to_group("player")
	return player


## Test 1: Blue vs Magenta phase matching and ghost crystal transparency.
func _test_phase_attunement_and_ghost_visibility() -> void:
	print("Running Test 1: Phase attunement & ghost transparency...")

	var blue_shard: EnergyShard = shard_scene.instantiate()
	var magenta_shard: EnergyShard = shard_scene.instantiate()
	add_child(blue_shard)
	add_child(magenta_shard)

	blue_shard.setup(PhaseManager.Phase.BLUE)
	magenta_shard.setup(PhaseManager.Phase.MAGENTA)

	# In BLUE phase:
	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	blue_shard._apply_phase_visuals(false)
	magenta_shard._apply_phase_visuals(false)

	assert(blue_shard.is_collectible == true, "Blue shard should be collectible in BLUE phase")
	assert(blue_shard.modulate.a == 1.0, "Blue shard should have full opacity in BLUE phase")

	assert(magenta_shard.is_collectible == false, "Magenta shard should NOT be collectible in BLUE phase")
	assert(abs(magenta_shard.modulate.a - 0.25) < 0.01, "Magenta shard should have 0.25 ghost alpha in BLUE phase")

	# In MAGENTA phase:
	PhaseManager.current_phase = PhaseManager.Phase.MAGENTA
	blue_shard._apply_phase_visuals(false)
	magenta_shard._apply_phase_visuals(false)

	assert(blue_shard.is_collectible == false, "Blue shard should NOT be collectible in MAGENTA phase")
	assert(abs(blue_shard.modulate.a - 0.25) < 0.01, "Blue shard should have 0.25 ghost alpha in MAGENTA phase")

	assert(magenta_shard.is_collectible == true, "Magenta shard should be collectible in MAGENTA phase")
	assert(magenta_shard.modulate.a == 1.0, "Magenta shard should have full opacity in MAGENTA phase")

	blue_shard.queue_free()
	magenta_shard.queue_free()
	print("✓ Test 1: Phase attunement and ghost visibility verified")


## Test 2: Atomic single collection on rapid multi-contact and non-player filtering.
func _test_single_collection_invariant() -> void:
	print("Running Test 2: Atomic single-collection invariant...")

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.run_shards = 0

	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	var shard: EnergyShard = shard_scene.instantiate()
	add_child(shard)
	shard.setup(PhaseManager.Phase.BLUE, 1)

	var non_player := Node2D.new()
	add_child(non_player)

	# 1. Non-player contact should NOT collect
	shard._on_body_entered(non_player)
	assert(GameManager.run_shards == 0, "Non-player contact must not collect shard")
	assert(shard._is_collected == false, "Shard must remain uncollected")

	# 2. Player contact should collect once
	var player := _create_mock_player()
	add_child(player)

	shard._on_body_entered(player)
	assert(GameManager.run_shards == 1, "Player contact must collect shard (+1)")
	assert(shard._is_collected == true, "Shard must be marked as collected")

	# 3. Subsequent collision signals must NOT double-collect
	shard._on_body_entered(player)
	shard._on_body_entered(player)
	assert(GameManager.run_shards == 1, "Multiple contacts must not award duplicate shards")

	non_player.queue_free()
	player.queue_free()
	shard.queue_free()
	print("✓ Test 2: Atomic single-collection invariant verified")


## Test 3: Player passing through opposite-phase ghost crystal cannot collect it.
func _test_ghost_intangibility() -> void:
	print("Running Test 3: Ghost crystal intangibility...")

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.run_shards = 0

	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	var magenta_shard: EnergyShard = shard_scene.instantiate()
	add_child(magenta_shard)
	magenta_shard.setup(PhaseManager.Phase.MAGENTA, 1)

	var player := _create_mock_player()
	add_child(player)

	# Player touches ghost crystal in opposite phase
	magenta_shard._on_body_entered(player)
	assert(GameManager.run_shards == 0, "Touching opposite-phase ghost crystal must not collect it")
	assert(magenta_shard._is_collected == false, "Ghost crystal must remain intact in world")

	player.queue_free()
	magenta_shard.queue_free()
	print("✓ Test 3: Ghost crystal intangibility verified")


## Test 4: Phase Core dual-polarity pickup, unique ID, and single collection.
func _test_phase_core_dual_polarity_and_persistence() -> void:
	print("Running Test 4: Phase Core dual polarity & acquisition...")

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.run_phase_cores.clear()

	var player := _create_mock_player()
	add_child(player)

	# Core 1 collected in BLUE phase
	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	var core_blue: PhaseCore = core_scene.instantiate()
	add_child(core_blue)
	core_blue.setup("test_core_blue_phase")
	core_blue._on_body_entered(player)

	assert(GameManager.run_phase_cores.has("test_core_blue_phase"), "Phase Core must be collectible in BLUE phase")

	# Core 2 collected in MAGENTA phase
	PhaseManager.current_phase = PhaseManager.Phase.MAGENTA
	var core_magenta: PhaseCore = core_scene.instantiate()
	add_child(core_magenta)
	core_magenta.setup("test_core_magenta_phase")
	core_magenta._on_body_entered(player)

	assert(GameManager.run_phase_cores.has("test_core_magenta_phase"), "Phase Core must be collectible in MAGENTA phase")

	# Duplicate contact check on core
	core_magenta._on_body_entered(player)
	assert(GameManager.run_phase_cores.size() == 2, "Duplicate contact must not add duplicate core IDs")

	player.queue_free()
	core_blue.queue_free()
	core_magenta.queue_free()
	print("✓ Test 4: Phase Core dual polarity verified")


## Test 5: Clean banking on victory, monotonic persistence, and reset on restart.
func _test_banking_and_restart_behavior() -> void:
	print("Running Test 5: Banking, monotonic persistence, & restart clean reset...")

	var initial_persistent_shards: int = ProgressionManager.get_campaign_shards()
	var initial_persistent_cores: int = ProgressionManager.get_phase_cores()

	# Scenario A: Run aborted/restarted -> must NOT bank shards or cores
	GameManager.start_game()
	GameManager.collect_shard(7)
	GameManager.collect_phase_core("core_temp_test")
	assert(GameManager.run_shards == 7, "Run shards should equal 7")
	assert(GameManager.run_phase_cores.size() == 1, "Run phase cores should have 1")

	# Reset via start_game / restart
	GameManager.start_game()
	assert(GameManager.run_shards == 0, "Restart must reset run_shards to 0")
	assert(GameManager.run_phase_cores.is_empty(), "Restart must clear run_phase_cores")
	assert(ProgressionManager.get_campaign_shards() == initial_persistent_shards, "Aborted run must not bank shards into persistent save")

	# Scenario B: Level victory -> correctly banks shards and core
	var unique_test_core_id: String = "core_test_" + str(Time.get_ticks_usec())
	GameManager.start_game()
	GameManager.collect_shard(15)
	GameManager.collect_phase_core(unique_test_core_id)

	# Create fake level data for victory
	var test_level := LevelData.new()
	test_level.level_id = "test_bank_level"
	GameManager.current_level_data = test_level

	GameManager.trigger_level_victory({ "stars": 3, "time": 25.0, "completed_objectives": ["reach_gate"] })

	assert(ProgressionManager.get_campaign_shards() == initial_persistent_shards + 15, "Victory must bank collected shards")
	assert(ProgressionManager.is_phase_core_collected(unique_test_core_id) == true, "Victory must bank phase core")
	assert(ProgressionManager.get_phase_cores() == initial_persistent_cores + 1, "Persistent cores count must increment by 1")

	# Scenario C: Replaying level and collecting same core again -> monotonic preservation (no double count)
	GameManager.start_game()
	GameManager.collect_phase_core(unique_test_core_id)
	GameManager.trigger_level_victory({ "stars": 3, "time": 25.0, "completed_objectives": ["reach_gate"] })

	assert(ProgressionManager.get_phase_cores() == initial_persistent_cores + 1, "Replaying same core must NOT double-count persistent phase cores")


	print("✓ Test 5: Banking, monotonic persistence, and restart clean reset verified")


## Test 6: HUD counter reactivity and pausable freeze behavior.
func _test_hud_counters_and_pausable() -> void:
	print("Running Test 6: HUD counters and pausable behavior...")

	var hud: CanvasLayer = hud_scene.instantiate()
	add_child(hud)

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.start_game()

	var shard_lbl: Label = hud.get_node("MarginContainer/TopBar/ShardBadge/HBox/ShardCount")
	var core_lbl: Label = hud.get_node("MarginContainer/TopBar/CoreBadge/HBox/CoreCount")

	assert(shard_lbl != null, "Shard counter label must exist in HUD TopBar")
	assert(core_lbl != null, "Phase core counter label must exist in HUD TopBar")
	assert(shard_lbl.text == "0", "Initial shard counter should display 0")

	GameManager.collect_shard(4)
	assert(shard_lbl.text == "4", "Shard counter must update to '4'")

	GameManager.collect_phase_core("core_hud_test")
	assert(core_lbl.text == "1 / 1", "Core counter must update to '1 / 1' in Campaign mode")

	# Pausable freeze test
	var shard_inst: EnergyShard = shard_scene.instantiate()
	var core_inst: PhaseCore = core_scene.instantiate()
	assert(shard_inst.process_mode == Node.PROCESS_MODE_PAUSABLE, "EnergyShard must have PROCESS_MODE_PAUSABLE")
	assert(core_inst.process_mode == Node.PROCESS_MODE_PAUSABLE, "PhaseCore must have PROCESS_MODE_PAUSABLE")

	shard_inst.queue_free()
	core_inst.queue_free()
	hud.queue_free()
	print("✓ Test 6: HUD counters and pausable process mode verified")


## Test 7: Integrity of all 6 campaign LevelData collectibles timelines.
func _test_catalog_collectibles_integrity() -> void:
	print("Running Test 7: Six-level curated collectibles timeline verification...")

	var catalog_ids: Array[String] = ["w1_l01", "w1_l02", "w1_l03", "w1_l04", "w1_l05", "w1_l06"]

	for i in range(catalog_ids.size()):
		var level_id: String = catalog_ids[i]
		var level_data: LevelData = ProgressionManager.get_level_data(level_id)
		assert(level_data != null, "LevelData for '%s' must load successfully" % level_id)
		assert(not level_data.collectibles_timeline.is_empty(), "LevelData '%s' must have non-empty collectibles_timeline" % level_id)

		var core_count: int = 0
		var shard_count: int = 0

		for item in level_data.collectibles_timeline:
			var item_type: String = item.get("type", "shard")
			assert(item.has("m"), "Collectible item in '%s' must have 'm' coordinate" % level_id)
			assert(item.has("y"), "Collectible item in '%s' must have 'y' coordinate" % level_id)

			if item_type == "core":
				core_count += 1
				assert(item.has("id"), "Phase Core in '%s' must have 'id'" % level_id)
				assert(item["id"] == "core_" + level_id, "Core ID must follow convention core_%s, got %s" % [level_id, item["id"]])
			elif item_type == "shard":
				shard_count += 1
				assert(item.has("phase"), "Shard in '%s' must define 'phase'" % level_id)
			elif item_type == "shield":
				assert(item.has("duration"), "Shield pickup in '%s' must define duration" % level_id)


		assert(core_count == 1, "Level '%s' must have exactly 1 optional Phase Core (found %d)" % [level_id, core_count])
		assert(shard_count >= 5, "Level '%s' must have at least 5 curated shards (found %d)" % [level_id, shard_count])
		print("  - Level %d (%s): 1 Phase Core (%s) and %d Shards verified" % [i + 1, level_data.title, "core_" + level_id, shard_count])

	print("✓ Test 7: All 6 campaign levels have verified collectibles timelines")
