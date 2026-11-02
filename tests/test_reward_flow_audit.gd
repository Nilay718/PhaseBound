extends Node

## Comprehensive automated test and audit suite for the PhaseBound 2x Reward / Multiplier system.
## Evaluates:
## 1. Campaign Mode normal rewards vs 2x Multiplier rewards
## 2. Campaign Mode failure/game-over reward isolation
## 3. Endless Mode normal score & shards vs 2x Multiplier score accumulation
## 4. Endless Mode balance isolation (cannot credit Campaign balance)
## 5. Phase Core unmultiplied invariant (cores never 2x)
## 6. Multiplier non-stacking (repeated pickup refreshes duration, never multiplies beyond 2x)
## 7. Multiplier expiration (immediate restoration to 1x)
## 8. Absence of post-run 2x ad buttons or unbanked reward doubling UI


func _ready() -> void:
	print("\n=== BEGINNING 2X REWARD & REWARD FLOW AUDIT VERIFICATION ===")

	# Isolate test save state
	if ProgressionManager:
		ProgressionManager.set_custom_save_path("user://test_reward_flow_isolated.cfg")
	var initial_camp_shards: int = ProgressionManager.get_campaign_shards()
	var initial_endl_shards: int = ProgressionManager.get_endless_shards()
	var initial_lifetime: int = ProgressionManager.get_lifetime_shards()

	await _test_ui_and_ad_system_audit()
	await _test_campaign_normal_reward()
	await _test_campaign_2x_reward()
	await _test_campaign_failure_reward_isolation()
	await _test_endless_normal_reward()
	await _test_endless_2x_multiplier()
	await _test_balance_cross_contamination_guard()
	await _test_multiplier_edge_cases()

	# Restore isolated test state
	if ProgressionManager:
		ProgressionManager.reset_save_path()
		ProgressionManager.load_data()
	var da := DirAccess.open("user://")
	if da and da.file_exists("user://test_reward_flow_isolated.cfg"):
		da.remove("user://test_reward_flow_isolated.cfg")

	print("\n=== ALL REWARD FLOW AUDIT TESTS PASSED SUCCESSFULLY! ===\n")
	get_tree().quit(0)


## Test 1: Verify presence/absence of post-run 2x ad buttons and rewarded ad SDKs.
func _test_ui_and_ad_system_audit() -> void:
	print("Running Test 1: UI & Ad System Audit...")

	var hud_scene: PackedScene = preload("res://scenes/ui/hud.tscn")
	var hud: CanvasLayer = hud_scene.instantiate()
	add_child(hud)

	var victory_panel: Control = hud.get_node("VictoryPanel")
	var game_over_panel: Control = hud.get_node("GameOverPanel")

	# Check VictoryPanel buttons
	var victory_buttons: Array[String] = []
	for node in victory_panel.find_children("*", "Button", true, false):
		victory_buttons.append((node as Button).name)

	print("  VictoryPanel buttons present: %s" % str(victory_buttons))
	assert(not victory_buttons.has("DoubleRewardButton"), "No post-run DoubleRewardButton in VictoryPanel")
	assert(not victory_buttons.has("AdButton"), "No AdButton in VictoryPanel")
	assert(not victory_buttons.has("WatchAdButton"), "No WatchAdButton in VictoryPanel")

	# Check GameOverPanel buttons
	var game_over_buttons: Array[String] = []
	for node in game_over_panel.find_children("*", "Button", true, false):
		game_over_buttons.append((node as Button).name)

	print("  GameOverPanel buttons present: %s" % str(game_over_buttons))
	assert(not game_over_buttons.has("DoubleRewardButton"), "No post-run DoubleRewardButton in GameOverPanel")
	assert(not game_over_buttons.has("AdButton"), "No AdButton in GameOverPanel")
	assert(not game_over_buttons.has("WatchAdButton"), "No WatchAdButton in GameOverPanel")

	# Check TopBar MultiplierBadge
	var mult_badge: PanelContainer = hud.get_node("MarginContainer/TopBar/MultiplierBadge")
	assert(mult_badge != null, "TopBar MultiplierBadge must exist")
	var mult_icon: Label = mult_badge.get_node("HBox/MultiplierIcon")
	assert(mult_icon.text == "⚡2X", "MultiplierIcon text must be '⚡2X'")

	hud.queue_free()
	await get_tree().process_frame
	print("✓ Test 1: UI audit confirmed: '2X' refers strictly to the in-run Multiplier power-up; no post-run ad buttons exist")


## Test 2: Campaign Mode normal reward (1x).
func _test_campaign_normal_reward() -> void:
	print("Running Test 2: Campaign Mode Normal Reward (1x)...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.start_game()
	PowerUpManager.reset()

	var camp_before: int = ProgressionManager.get_campaign_shards()
	var life_before: int = ProgressionManager.get_lifetime_shards()

	# Collect 5 shards at 1x
	for i in range(5):
		GameManager.collect_shard(1)

	assert(GameManager.run_shards == 5, "Normal run_shards must be 5")
	assert(GameManager.physical_shards == 5, "Normal physical_shards must be 5")

	# Trigger Level Victory
	var results := { "stars": 3, "time": 25.0, "completed_objectives": ["reach_gate"] }
	GameManager.trigger_level_victory(results)

	var camp_after: int = ProgressionManager.get_campaign_shards()
	var life_after: int = ProgressionManager.get_lifetime_shards()

	assert(camp_after == camp_before + 5, "Campaign balance must increase by exactly 5 (base reward)")
	assert(life_after == life_before + 5, "Lifetime shards must increase by exactly 5")

	print("✓ Test 2: Campaign Mode normal 1x reward verified (+5 shards banked)")


## Test 3: Campaign Mode 2x Multiplier reward.
func _test_campaign_2x_reward() -> void:
	print("Running Test 3: Campaign Mode 2x Multiplier Reward...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.start_game()
	PowerUpManager.reset()

	var camp_before: int = ProgressionManager.get_campaign_shards()
	var life_before: int = ProgressionManager.get_lifetime_shards()

	# Activate 2X Multiplier
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	assert(PowerUpManager.has_multiplier() == true, "Multiplier must be active")

	# Collect 5 shards while 2X Multiplier active
	for i in range(5):
		GameManager.collect_shard(1)

	# Each physical shard yields 2 run_shards in Campaign Mode
	assert(GameManager.physical_shards == 5, "physical_shards must remain 5 (exact item count)")
	assert(GameManager.run_shards == 10, "run_shards must be exactly 10 (5 x 2)")

	# Collect a Phase Core during 2X: must NOT be doubled
	var test_core_id := "test_audit_core_" + str(Time.get_ticks_usec())
	GameManager.collect_phase_core(test_core_id)
	assert(GameManager.run_phase_cores.size() == 1, "Phase Core must be recorded exactly once")

	# Trigger Level Victory
	var results := { "stars": 3, "time": 28.0, "completed_objectives": ["reach_gate"] }
	GameManager.trigger_level_victory(results)

	var camp_after: int = ProgressionManager.get_campaign_shards()
	var life_after: int = ProgressionManager.get_lifetime_shards()

	assert(camp_after == camp_before + 10, "Campaign balance must increase by exactly 10 (2x base reward)")
	assert(life_after == life_before + 10, "Lifetime shards must increase by exactly 10")

	PowerUpManager.reset()
	print("✓ Test 3: Campaign Mode 2x reward verified: exactly twice base (10 shards banked), core unmultiplied")


## Test 4: Campaign Mode failure flow (Game Over) awards 0 shards.
func _test_campaign_failure_reward_isolation() -> void:
	print("Running Test 4: Campaign Mode failure flow...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.start_game()
	PowerUpManager.reset()

	var camp_before: int = ProgressionManager.get_campaign_shards()

	# Activate 2x and collect shards
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	for i in range(5):
		GameManager.collect_shard(1)
	assert(GameManager.run_shards == 10, "run_shards is 10")

	# Player dies (Game Over) in Campaign Mode
	GameManager.trigger_game_over()

	var camp_after: int = ProgressionManager.get_campaign_shards()
	assert(camp_after == camp_before, "Campaign failure must NOT bank shards (remains %d)" % camp_before)

	PowerUpManager.reset()
	print("✓ Test 4: Campaign failure correctly discards unbanked shards (0 credited)")


## Test 5: Endless Mode normal reward flow.
func _test_endless_normal_reward() -> void:
	print("Running Test 5: Endless Mode normal reward flow...")

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()
	PowerUpManager.reset()

	var endl_before: int = ProgressionManager.get_endless_shards()
	var camp_before: int = ProgressionManager.get_campaign_shards()

	# Normal score accumulation: 1s at base speed 340
	GameManager._process(1.0)
	var expected_normal_score: int = int(340.0 * 0.05 * 1.0) # = 17
	assert(GameManager.score == expected_normal_score, "Endless normal 1s score must be 17 (got %d)" % GameManager.score)

	# Collect 4 shards
	for i in range(4):
		GameManager.collect_shard(1)
	assert(GameManager.run_shards == 4, "Endless normal shards must be 4")

	# Game Over banks shards into Endless balance
	GameManager.trigger_game_over()

	var endl_after: int = ProgressionManager.get_endless_shards()
	var camp_after: int = ProgressionManager.get_campaign_shards()

	assert(endl_after == endl_before + 4, "Endless balance must increase by 4")
	assert(camp_after == camp_before, "Campaign balance must NOT change on Endless game over")

	print("✓ Test 5: Endless Mode normal flow verified (17 score/s, +4 endless shards banked)")


## Test 6: Endless Mode 2x Multiplier.
func _test_endless_2x_multiplier() -> void:
	print("Running Test 6: Endless Mode 2x Multiplier...")

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.start_game()
	PowerUpManager.reset()

	# Activate 2X Multiplier
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	assert(PowerUpManager.has_multiplier() == true, "Multiplier must be active")

	# 1s of multiplied Endless play
	GameManager._process(1.0)
	var expected_multiplied_score: int = int(340.0 * 0.05 * 2.0) # = 34
	assert(GameManager.score == expected_multiplied_score, "Endless 2x score must be exactly 34 (got %d)" % GameManager.score)

	# In Endless Mode, shard collection is NOT doubled by Multiplier (shards remain 1x)
	for i in range(4):
		GameManager.collect_shard(1)
	assert(GameManager.run_shards == 4, "In Endless Mode, shards are not doubled by Multiplier (got %d)" % GameManager.run_shards)

	# Physical distance must NOT be doubled
	var distance: float = GameManager.get_distance_travelled()
	var expected_distance: float = 340.0 * 0.05 * 1.0 # = 17.0
	assert(abs(distance - expected_distance) < 0.1, "Physical distance must be 17.0m, not doubled (got %f)" % distance)

	PowerUpManager.reset()
	print("✓ Test 6: Endless 2x Multiplier verified: score accumulation exactly 2x (34), distance & shards preserved")


## Test 7: Balance cross-contamination guard.
func _test_balance_cross_contamination_guard() -> void:
	print("Running Test 7: Balance cross-contamination guard...")

	var camp_initial: int = ProgressionManager.get_campaign_shards()
	var endl_initial: int = ProgressionManager.get_endless_shards()

	# Add 100 to Endless
	ProgressionManager.add_endless_shards(100)
	assert(ProgressionManager.get_endless_shards() == endl_initial + 100, "Endless balance must increase by 100")
	assert(ProgressionManager.get_campaign_shards() == camp_initial, "Campaign balance must remain strictly unchanged")

	# Add 50 to Campaign
	ProgressionManager.add_campaign_shards(50)
	assert(ProgressionManager.get_campaign_shards() == camp_initial + 50, "Campaign balance must increase by 50")
	assert(ProgressionManager.get_endless_shards() == endl_initial + 100, "Endless balance must remain strictly unchanged")

	# Rollback
	ProgressionManager.campaign_energy_shards = camp_initial
	ProgressionManager.endless_energy_shards = endl_initial
	print("✓ Test 7: Balance cross-contamination guard verified: separate balances strictly maintained")


## Test 8: Multiplier edge cases (stacking, expiration, zero reward).
func _test_multiplier_edge_cases() -> void:
	print("Running Test 8: Multiplier edge cases...")

	PowerUpManager.reset()
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.start_game()

	# 8A: Stacking guard - picking up multiple 2X multipliers refreshes duration, never exceeds 2x
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0) # Duplicate pickup
	assert(PowerUpManager.has_multiplier() == true, "Multiplier must be active")

	GameManager.collect_shard(1)
	assert(GameManager.run_shards == 2, "Duplicate pickup must NOT scale to 4x (got %d)" % GameManager.run_shards)

	# 8B: Expiration - reverts immediately to 1x
	PowerUpManager._process(8.1)
	assert(PowerUpManager.has_multiplier() == false, "Multiplier must expire")

	GameManager.collect_shard(1)
	assert(GameManager.run_shards == 3, "Immediately after expiration, shard must yield 1 (total 3, got %d)" % GameManager.run_shards)

	# 8C: Zero reward banking
	var camp_before: int = ProgressionManager.get_campaign_shards()
	GameManager.run_shards = 0
	GameManager.trigger_level_victory({ "stars": 1, "time": 30.0, "completed_objectives": [] })
	var camp_after: int = ProgressionManager.get_campaign_shards()
	assert(camp_after == camp_before, "Zero shards must add 0 to campaign balance")

	PowerUpManager.reset()
	print("✓ Test 8: Multiplier edge cases verified: no stacking, clean expiry, zero-reward safety")

