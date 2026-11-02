## Automated verification suite for the Mission Objective HUD.
## Tests:
## 1. Hierarchy, style, and component instantiation.
## 2. Setup across distinct campaign levels (W2-L02, W1-L01, W4-L01).
## 3. Real-time counter updates (Flips, Shards, Damage, Time, Gate).
## 4. Phase Core isolation (cores do NOT increment shard objective).
## 5. Completion (✓) and Failure (✗) visual state transitions.
## 6. Mode visibility (Campaign visible, Endless hidden, overlays hidden).
## 7. Input pass-through safety (mouse_filter == MOUSE_FILTER_IGNORE).
extends Node

var hud_scene: PackedScene = preload("res://scenes/ui/hud.tscn")
var mission_hud_scene: PackedScene = preload("res://scenes/ui/mission_objective_hud.tscn")
const MissionHUD = preload("res://scripts/ui/mission_objective_hud.gd")


func _ready() -> void:
	print("\n=================================================================")
	print("--- BEGINNING MISSION OBJECTIVE HUD VERIFICATION (GODOT 4.7) ---")
	print("=================================================================")
	await get_tree().process_frame

	_test_input_safety_and_theme()
	_test_level_setup_distinct_types()
	_test_realtime_flips_and_boundaries()
	_test_realtime_shards_and_core_isolation()
	_test_no_damage_tracking()
	_test_time_limit_tracking()
	_test_mode_visibility_and_overlays()

	print("\n=================================================================")
	print("--- ALL MISSION OBJECTIVE HUD TESTS PASSED CLEANLY! ---")
	print("=================================================================")
	get_tree().quit(0)


## Test 1: Verify all nodes have mouse_filter == MOUSE_FILTER_IGNORE and valid stylebox
func _test_input_safety_and_theme() -> void:
	print("\n[Test 1] Verifying input pass-through safety & styling...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	var panel = mission_hud_scene.instantiate()
	add_child(panel)

	# Verify root panel
	assert(panel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Root panel must ignore mouse/touch input")
	var style = panel.get_theme_stylebox("panel")
	assert(style != null, "MissionObjectiveHUD must have a panel stylebox")
	assert(style is StyleBoxFlat, "Panel stylebox must be StyleBoxFlat")

	# Populate with W2-L02 level data
	var lvl: LevelData = load("res://resources/levels/world_2/level_02.tres")
	panel.setup_level(lvl)

	# Recursively check that ALL children strictly ignore mouse/touch input
	var unchecked_nodes: Array[Node] = [panel]
	while not unchecked_nodes.is_empty():
		var node = unchecked_nodes.pop_back()
		if node is Control:
			assert((node as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE, 
				"Node %s must have mouse_filter == MOUSE_FILTER_IGNORE to prevent gameplay interception" % node.name)
		for child in node.get_children():
			unchecked_nodes.append(child)

	panel.queue_free()
	print("  ✓ 100% of HUD controls strictly ignore mouse/touch input (zero gameplay obstruction)")


## Test 2: Verify setup across distinct campaign levels and objective configurations
func _test_level_setup_distinct_types() -> void:
	print("\n[Test 2] Verifying setup across distinct levels (W2-L02, W1-L01, W4-L01)...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_state = GameManager.State.PLAYING
	var panel = mission_hud_scene.instantiate()
	add_child(panel)

	# Level A: W2-L02 (Reach Gate, Flips <= 9, Shards >= 6)
	var w2_l02: LevelData = load("res://resources/levels/world_2/level_02.tres")
	panel.setup_level(w2_l02)
	assert(panel._tracked_rows.size() == 3, "W2-L02 must generate exactly 3 rows")
	assert(panel._tracked_rows[0].objective.type == LevelObjective.ObjectiveType.REACH_GATE, "Row 0 must be REACH_GATE")
	assert(panel._tracked_rows[1].objective.type == LevelObjective.ObjectiveType.MAX_FLIPS, "Row 1 must be MAX_FLIPS")
	assert(panel._tracked_rows[1].value_label.text == "0 / 9", "W2-L02 initial flips must be '0 / 9'")
	assert(panel._tracked_rows[1].status_label.text == MissionHUD.STATUS_PENDING, "W2-L02 initial flips status must be ○ (pending)")
	assert(panel._tracked_rows[2].objective.type == LevelObjective.ObjectiveType.COLLECT_SHARDS, "Row 2 must be COLLECT_SHARDS")
	assert(panel._tracked_rows[2].value_label.text == "0 / 6", "W2-L02 initial shards must be '0 / 6'")

	# Level B: W1-L01 (Reach Gate, Flips <= 6, Shards >= 5)
	var w1_l01: LevelData = load("res://resources/levels/world_1/level_01.tres")
	panel.setup_level(w1_l01)
	assert(panel._tracked_rows.size() == 3, "W1-L01 must generate exactly 3 rows")
	assert(panel._tracked_rows[0].objective.type == LevelObjective.ObjectiveType.REACH_GATE, "Row 0 must be REACH_GATE")
	assert(panel._tracked_rows[1].objective.type == LevelObjective.ObjectiveType.MAX_FLIPS, "Row 1 must be MAX_FLIPS")
	assert(panel._tracked_rows[1].value_label.text == "0 / 6", "W1-L01 initial flips must be '0 / 6'")
	assert(panel._tracked_rows[1].status_label.text == MissionHUD.STATUS_PENDING, "W1-L01 initial flips status must be ○ (pending)")
	assert(panel._tracked_rows[2].objective.type == LevelObjective.ObjectiveType.COLLECT_SHARDS, "Row 2 must be COLLECT_SHARDS")
	assert(panel._tracked_rows[2].value_label.text == "0 / 5", "W1-L01 initial shards must be '0 / 5'")

	# Level C: W5-L01 (Reach Gate, Flips <= 8, Shards >= 5)
	var w5_l01: LevelData = load("res://resources/levels/world_5/level_01.tres")
	panel.setup_level(w5_l01)
	assert(panel._tracked_rows[1].value_label.text == "0 / 8", "W5-L01 initial flips must be '0 / 8'")
	assert(panel._tracked_rows[1].status_label.text == MissionHUD.STATUS_PENDING, "W5-L01 initial flips status must be ○ (pending)")
	assert(panel._tracked_rows[2].objective.type == LevelObjective.ObjectiveType.COLLECT_SHARDS, "Row 2 must be COLLECT_SHARDS")
	assert(panel._tracked_rows[2].value_label.text == "0 / 5", "W5-L01 initial shards must be '0 / 5'")

	# Level D: Test TIME_LIMIT dynamic row formatting using fixture LevelData
	var time_level := LevelData.new()
	var t_gate := LevelObjective.new()
	t_gate.type = LevelObjective.ObjectiveType.REACH_GATE
	var t_flips := LevelObjective.new()
	t_flips.type = LevelObjective.ObjectiveType.MAX_FLIPS
	t_flips.target_value = 8.0
	var t_time := LevelObjective.new()
	t_time.type = LevelObjective.ObjectiveType.TIME_LIMIT
	t_time.target_value = 56.0
	time_level.objectives = [t_gate, t_flips, t_time]
	panel.setup_level(time_level)
	assert(panel._tracked_rows[2].objective.type == LevelObjective.ObjectiveType.TIME_LIMIT, "Row 2 must be TIME_LIMIT")
	assert(panel._tracked_rows[2].value_label.text == "0.0s / 56.0s", "TIME_LIMIT initial time must be '0.0s / 56.0s'")

	panel.queue_free()
	print("  ✓ Dynamic objective rows, icons, and level thresholds configured accurately")


## Test 3: Verify real-time flip tracking and boundary failure transitions
func _test_realtime_flips_and_boundaries() -> void:
	print("\n[Test 3] Verifying real-time flip counting & failure transition...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_state = GameManager.State.PLAYING
	var panel = mission_hud_scene.instantiate()
	add_child(panel)

	var w2_l02: LevelData = load("res://resources/levels/world_2/level_02.tres") # limit = 9
	panel.setup_level(w2_l02)
	var flip_row = panel._tracked_rows[1]

	# At 0 flips: must be pending (○), NOT checkmark
	assert(flip_row.value_label.text == "0 / 9", "Initial flip label must be '0 / 9'")
	assert(flip_row.status_label.text == MissionHUD.STATUS_PENDING, "At 0/9 flips, status must be ○ (pending)")
	assert(not flip_row.is_failed, "Must not be failed at 0 flips")
	assert(not flip_row.is_completed, "Must not be completed at 0 flips")

	# Advance 9 flips -> must REMAIN PENDING (○) during active run
	for f in range(1, 10):
		PhaseManager.toggle_phase()
		assert(flip_row.value_label.text == "%d / 9" % f, "Flip label must read '%d / 9', got '%s'" % [f, flip_row.value_label.text])
		assert(flip_row.status_label.text == MissionHUD.STATUS_PENDING, "At %d/9 flips, status must remain ○ (pending)" % f)
		assert(not flip_row.is_failed, "Must not be failed at <= 9 flips")
		assert(not flip_row.is_completed, "Must not be marked completed while run is active")

	# Flip 10 -> EXCEEDS LIMIT -> MUST transition to FAILED (✗)
	PhaseManager.toggle_phase()
	assert(flip_row.value_label.text == "10 / 9", "Flip label must read '10 / 9'")
	assert(flip_row.status_label.text == MissionHUD.STATUS_CROSS, "At 10/9 flips, status must be ✗ (failed)")
	assert(flip_row.is_failed, "Row must record failure state")
	assert(not flip_row.is_completed, "Failed row must not be completed")

	panel.queue_free()

	# Verify successful completion upon victory within limit
	var panel_vic = mission_hud_scene.instantiate()
	add_child(panel_vic)
	panel_vic.setup_level(w2_l02)
	var vic_flip_row = panel_vic._tracked_rows[1]
	panel_vic._fallback_flips = 5
	panel_vic._update_max_flips_row(vic_flip_row, false)
	assert(vic_flip_row.status_label.text == MissionHUD.STATUS_PENDING, "Before victory, flips at 5/9 must be ○")
	panel_vic._on_level_victory({"completed_objectives": ["reach_gate", "max_flips"]})
	assert(vic_flip_row.status_label.text == MissionHUD.STATUS_CHECK, "Upon level victory within limit, status must be ✓")
	assert(vic_flip_row.is_completed, "Row must be completed upon victory")
	assert(not vic_flip_row.is_failed, "Row must not be failed upon victory within limit")
	panel_vic.queue_free()

	print("  ✓ Real-time flips and failure transition (0-9 pending, 10 fail, victory check) verified")


## Test 4: Verify real-time shard tracking and Phase Core isolation
func _test_realtime_shards_and_core_isolation() -> void:
	print("\n[Test 4] Verifying Energy Shard progress and Phase Core isolation...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_state = GameManager.State.PLAYING
	GameManager.run_shards = 0
	GameManager.run_phase_cores.clear()

	var panel = mission_hud_scene.instantiate()
	add_child(panel)

	var w2_l02: LevelData = load("res://resources/levels/world_2/level_02.tres") # target = 6 shards
	panel.setup_level(w2_l02)
	var shard_row = panel._tracked_rows[2]

	# Shard progress: 1 to 5 shards -> pending status
	for s in range(1, 6):
		GameManager.collect_shard(1)
		assert(shard_row.value_label.text == "%d / 6" % s, "Shard label must read '%d / 6', got '%s'" % [s, shard_row.value_label.text])
		assert(shard_row.status_label.text == MissionHUD.STATUS_PENDING, "Under target, status must be pending")
		assert(not shard_row.is_completed, "Must not be marked completed under target")

	# Collect a Phase Core -> MUST NOT affect Energy Shards!
	GameManager.collect_phase_core("core_w2_l02")
	assert(GameManager.run_shards == 5, "Phase Core must NOT increment run_shards")
	assert(shard_row.value_label.text == "5 / 6", "Shard progress must remain '5 / 6' after collecting Phase Core")
	assert(not shard_row.is_completed, "Phase Core must NOT complete shard objective")

	# Collect 6th shard -> REACHES TARGET -> MUST transition to COMPLETED (✓)
	GameManager.collect_shard(1)
	assert(shard_row.value_label.text == "6 / 6", "Shard label must read '6 / 6'")
	assert(shard_row.status_label.text == MissionHUD.STATUS_CHECK, "At 6/6 shards, status must be ✓")
	assert(shard_row.is_completed, "Must be marked completed once target reached")

	# Extra shards beyond target (e.g. 7th shard) -> remains completed
	GameManager.collect_shard(1)
	assert(shard_row.value_label.text == "7 / 6", "Shard label must read '7 / 6'")
	assert(shard_row.status_label.text == MissionHUD.STATUS_CHECK, "At 7/6 shards, status remains ✓")

	panel.queue_free()
	print("  ✓ Energy Shard progress and strict Phase Core isolation verified")


## Test 5: Verify NO_DAMAGE objective tracking and failure transition
func _test_no_damage_tracking() -> void:
	print("\n[Test 5] Verifying NO_DAMAGE objective tracking...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_state = GameManager.State.PLAYING
	var panel = mission_hud_scene.instantiate()
	add_child(panel)

	# Create a mock level data with NO_DAMAGE objective
	var mock_lvl := LevelData.new()
	var obj_dmg := LevelObjective.new()
	obj_dmg.id = "no_damage"
	obj_dmg.type = LevelObjective.ObjectiveType.NO_DAMAGE
	obj_dmg.star_index = 2
	obj_dmg.description = "Complete without taking damage"
	mock_lvl.objectives = [obj_dmg]

	panel.setup_level(mock_lvl)
	var dmg_row = panel._tracked_rows[0]

	# Initially undamaged -> INTACT (✓)
	assert(dmg_row.value_label.text == "INTACT", "Initial damage state must be INTACT")
	assert(dmg_row.status_label.text == MissionHUD.STATUS_CHECK, "Initial status must be ✓")
	assert(not dmg_row.is_failed, "Must not be failed initially")

	# Take damage -> MUST transition to FAILED (✗)
	GameManager.player_damaged.emit()
	assert(dmg_row.value_label.text == "FAILED", "Damage taken must transition value to FAILED")
	assert(dmg_row.status_label.text == MissionHUD.STATUS_CROSS, "Damage taken must show ✗")
	assert(dmg_row.is_failed, "Must be recorded as failed")

	panel.queue_free()
	print("  ✓ NO_DAMAGE real-time tracking verified")


## Test 6: Verify TIME_LIMIT objective tracking
func _test_time_limit_tracking() -> void:
	print("\n[Test 6] Verifying TIME_LIMIT objective tracking...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_state = GameManager.State.PLAYING
	var panel = mission_hud_scene.instantiate()
	add_child(panel)

	# Construct a test level with TIME_LIMIT objective to preserve HUD time limit coverage
	var time_level := LevelData.new()
	var t_gate := LevelObjective.new()
	t_gate.type = LevelObjective.ObjectiveType.REACH_GATE
	var t_flips := LevelObjective.new()
	t_flips.type = LevelObjective.ObjectiveType.MAX_FLIPS
	t_flips.target_value = 8.0
	var t_time := LevelObjective.new()
	t_time.type = LevelObjective.ObjectiveType.TIME_LIMIT
	t_time.target_value = 56.0
	time_level.objectives = [t_gate, t_flips, t_time]

	panel.setup_level(time_level)
	var time_row = panel._tracked_rows[2]

	panel._fallback_time = 30.0
	panel._update_time_limit_row(time_row)

	assert(time_row.value_label.text == "30.0s / 56.0s", "Must display current time vs limit")
	assert(time_row.status_label.text == MissionHUD.STATUS_CHECK, "While under limit, status is ✓")

	# Exceed limit
	panel._fallback_time = 57.5
	panel._update_time_limit_row(time_row)
	assert(time_row.value_label.text == "57.5s / 56.0s", "Must display exceeded time")
	assert(time_row.status_label.text == MissionHUD.STATUS_CROSS, "Exceeding limit must show ✗")

	panel.queue_free()
	print("  ✓ TIME_LIMIT tracking verified")


## Test 7: Verify HUD mode visibility and overlay coordination
func _test_mode_visibility_and_overlays() -> void:
	print("\n[Test 7] Verifying mode visibility (Campaign vs Endless) & overlay coordination...")

	var hud = hud_scene.instantiate()
	add_child(hud)

	var mission_hud = hud.get_node_or_null("MissionObjectiveHUD")
	assert(mission_hud != null, "MissionObjectiveHUD must exist as a child of HUD")

	# Case A: Campaign Mode -> Mission HUD must be visible and populated
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	var w2_l02: LevelData = load("res://resources/levels/world_2/level_02.tres")
	GameManager.current_level_data = w2_l02
	hud._configure_mode_ui()
	assert(mission_hud.visible == true, "Mission HUD must be visible in Campaign Mode")
	assert(mission_hud._tracked_rows.size() == 3, "Mission HUD must have 3 rows in W2-L02")

	# Case B: Endless Mode -> Mission HUD must be hidden
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_level_data = null
	hud._configure_mode_ui()
	assert(mission_hud.visible == false, "Mission HUD must be hidden in Endless Mode")

	# Case C: Level Victory -> Mission HUD must hide so it does not collide with VictoryPanel
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = w2_l02
	hud._configure_mode_ui()
	assert(mission_hud.visible == true, "Re-enabled for victory test")
	hud._on_level_victory({"stars": 3, "time": 40.0, "flips": 6, "objective_statuses": []})
	assert(mission_hud.visible == false, "Mission HUD must hide during Victory overlay")

	# Case D: Game Over -> Mission HUD must hide
	hud._configure_mode_ui()
	hud._on_game_over()
	assert(mission_hud.visible == false, "Mission HUD must hide during Game Over overlay")

	hud.queue_free()
	print("  ✓ Mode switching (Campaign/Endless) and overlay coordination verified")
