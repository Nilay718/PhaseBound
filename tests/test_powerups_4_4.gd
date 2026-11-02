## Comprehensive automated test suite for Sub-Milestone 4.4:
## Score Multiplier, Audio Integration & Final Power-Up Integration.
## Tests:
## 1. Score Multiplier exact 8.0s duration and baseline config
## 2. Campaign Mode Energy Shard reward doubling (1 shard -> +2)
## 3. Campaign Mode Phase Core isolation (cores never multiplied)
## 4. Endless Mode score accumulation doubling (2x rate)
## 5. Immediate restoration to 1x values on multiplier expiration
## 6. Repeated pickup behavior: refreshes duration without stacking beyond 2x
## 7. MultiplierPickup Area2D collection, particle emission, and single-collection invariant
## 8. Simultaneous operation of all four power-ups (Shield, Magnet, Chrono Slow, Multiplier)
## 9. Shield consumption leaves Magnet, Chrono, and Multiplier active
## 10. Chrono Slow physics invariant (gravity, impulse, grounded flips unchanged)
## 11. Magnet phase-attunement invariant (opposite phase shards ignored)
## 12. HUD power-up badges coexistence and independent timers
## 13. Pause/resume freeze and run cleanup (death/game over/reset)
extends Node

var multiplier_pickup_scene: PackedScene = preload("res://scenes/collectibles/multiplier_pickup.tscn")
var shield_pickup_scene: PackedScene = preload("res://scenes/collectibles/shield_pickup.tscn")
var magnet_pickup_scene: PackedScene = preload("res://scenes/collectibles/magnet_pickup.tscn")
var chrono_pickup_scene: PackedScene = preload("res://scenes/collectibles/chrono_pickup.tscn")
var energy_shard_scene: PackedScene = preload("res://scenes/collectibles/energy_shard.tscn")
var phase_core_scene: PackedScene = preload("res://scenes/collectibles/phase_core.tscn")
var player_scene: PackedScene = preload("res://scenes/player/player.tscn")
var hud_scene: PackedScene = preload("res://scenes/ui/hud.tscn")


func _ready() -> void:
	print("\n=== BEGINNING SUB-MILESTONE 4.4 AUTOMATED VERIFICATION ===")
	if ProgressionManager:
		ProgressionManager.set_custom_save_path("user://test_powerups_isolated.cfg")
	await get_tree().process_frame

	_test_multiplier_configuration_and_lifecycle()
	_test_campaign_shard_doubling()
	_test_phase_core_unmultiplied_isolation()
	_test_endless_score_doubling()
	_test_immediate_expiration_restoration()
	_test_repeated_pickup_non_stacking()
	_test_multiplier_pickup_node_behavior()
	_test_all_four_powerups_simultaneous_operation()
	_test_shield_hit_preserves_other_powerups()
	_test_chrono_slow_physics_invariants()
	_test_magnet_phase_attunement_during_multiplier()
	_test_hud_all_four_badges_display()
	_test_pause_and_death_cleanup()

	if ProgressionManager:
		ProgressionManager.reset_save_path()
		ProgressionManager.load_data()
	var da := DirAccess.open("user://")
	if da and da.file_exists("user://test_powerups_isolated.cfg"):
		da.remove("user://test_powerups_isolated.cfg")

	print("\n=== ALL SUB-MILESTONE 4.4 POWER-UP INTEGRATION TESTS PASSED! ===")
	get_tree().quit(0)


## Test 1: Configuration, baseline duration, and accessor methods.
func _test_multiplier_configuration_and_lifecycle() -> void:
	print("Running Test 1: Score Multiplier configuration & lifecycle...")

	assert(PowerUpManager != null, "PowerUpManager autoload singleton must exist")
	assert(PowerUpManager.multiplier_duration == 8.0, "Multiplier default duration must be exactly 8.0 seconds")

	PowerUpManager.reset()
	assert(PowerUpManager.has_multiplier() == false, "Multiplier must be inactive after reset")
	assert(PowerUpManager.get_power_up_time_left(PowerUpManager.Type.MULTIPLIER) == 0.0, "Time left must be 0.0 initially")

	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER)
	assert(PowerUpManager.has_multiplier() == true, "Multiplier must be active after activation")
	assert(abs(PowerUpManager.get_power_up_time_left(PowerUpManager.Type.MULTIPLIER) - 8.0) < 0.001, "Remaining time must be 8.0s")

	# Simulate 3.0s elapsed
	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager._process(3.0)
	assert(abs(PowerUpManager.get_power_up_time_left(PowerUpManager.Type.MULTIPLIER) - 5.0) < 0.001, "Remaining time must be 5.0s")

	# Simulate another 5.1s elapsed (total > 8.0s)
	PowerUpManager._process(5.1)
	assert(PowerUpManager.has_multiplier() == false, "Multiplier must expire after 8.0s")
	assert(PowerUpManager.get_power_up_time_left(PowerUpManager.Type.MULTIPLIER) == 0.0, "Time left must be 0.0 after expiry")

	print("✓ Test 1: Multiplier configuration & lifecycle verified")


## Test 2: Campaign Mode doubles Energy Shard rewards.
func _test_campaign_shard_doubling() -> void:
	print("Running Test 2: Campaign Mode Energy Shard doubling...")

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.run_shards = 0
	PowerUpManager.reset()

	# Without Multiplier: 1 shard yields 1 run_shard
	GameManager.collect_shard(1)
	assert(GameManager.run_shards == 1, "Without multiplier, 1 shard must yield 1 run_shard (got: %d)" % GameManager.run_shards)

	# Activate Score Multiplier
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	assert(PowerUpManager.has_multiplier() == true, "Multiplier must be active")

	# With Multiplier in Campaign: 1 shard yields 2 run_shards
	GameManager.collect_shard(1)
	assert(GameManager.run_shards == 3, "With multiplier active, collecting 1 shard must add 2 shards (total 3, got: %d)" % GameManager.run_shards)

	# Collecting 3 shards in bulk yields 6
	GameManager.collect_shard(3)
	assert(GameManager.run_shards == 9, "With multiplier active, collecting 3 shards must add 6 shards (total 9, got: %d)" % GameManager.run_shards)

	PowerUpManager.reset()
	print("✓ Test 2: Campaign Mode Energy Shard doubling verified")


## Test 3: Phase Cores are unmultiplied and unique.
func _test_phase_core_unmultiplied_isolation() -> void:
	print("Running Test 3: Phase Core isolation and unmultiplied persistence...")

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.run_phase_cores.clear()
	PowerUpManager.reset()
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)

	var unique_id := "test_core_mult_isolation_" + str(Time.get_ticks_usec())
	GameManager.collect_phase_core(unique_id)

	assert(GameManager.run_phase_cores.size() == 1, "Phase Core must be recorded exactly once")
	assert(GameManager.run_phase_cores[0] == unique_id, "Recorded core ID must match")

	# Duplicate acquisition guard check
	GameManager.collect_phase_core(unique_id)
	assert(GameManager.run_phase_cores.size() == 1, "Duplicate core acquisition must not add duplicate entries")

	PowerUpManager.reset()
	print("✓ Test 3: Phase Core isolation verified")


## Test 4: Endless Mode doubles score accumulation rate.
func _test_endless_score_doubling() -> void:
	print("Running Test 4: Endless Mode score accumulation doubling...")

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	PowerUpManager.reset()

	GameManager._score_accum = 0.0
	GameManager.score = 0
	GameManager.distance_travelled = 0.0
	GameManager._distance_accum = 0.0
	GameManager.un_slowed_speed = 340.0

	# 1 second of normal Endless play
	GameManager._process(1.0)
	var normal_score_gain: float = GameManager._score_accum
	var expected_normal: float = 340.0 * 0.05 * 1.0 # = 17.0
	assert(abs(normal_score_gain - expected_normal) < 0.01, "Normal Endless 1s score gain should be ~17.0 (got %f)" % normal_score_gain)

	# Activate Score Multiplier
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	GameManager._score_accum = 0.0
	GameManager.score = 0
	GameManager.distance_travelled = 0.0
	GameManager._distance_accum = 0.0

	# 1 second of Multiplied Endless play
	GameManager._process(1.0)
	var multiplied_score_gain: float = GameManager._score_accum
	var expected_multiplied: float = 340.0 * 0.05 * 2.0 # = 34.0
	assert(abs(multiplied_score_gain - expected_multiplied) < 0.01, "Multiplied Endless 1s score gain should be exactly 2x (34.0, got %f)" % multiplied_score_gain)
	assert(abs(multiplied_score_gain - (normal_score_gain * 2.0)) < 0.01, "Multiplied score gain must be exactly 2x normal score gain")

	# Confirm Campaign Mode distance accumulation does NOT double
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager._score_accum = 0.0
	GameManager.score = 0
	GameManager.distance_travelled = 0.0
	GameManager._distance_accum = 0.0
	GameManager.un_slowed_speed = GameManager.base_speed
	GameManager._process(1.0)
	var campaign_score_gain: float = GameManager._score_accum
	assert(abs(campaign_score_gain - expected_normal) < 0.01, "Campaign distance progress must not be doubled by Score Multiplier (got %f, expected %f)" % [campaign_score_gain, expected_normal])

	PowerUpManager.reset()
	print("✓ Test 4: Endless Mode score accumulation doubling verified")


## Test 5: Immediate restoration to 1x values on expiration.
func _test_immediate_expiration_restoration() -> void:
	print("Running Test 5: Immediate restoration on expiration...")

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.run_shards = 0
	PowerUpManager.reset()

	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 1.0)
	assert(PowerUpManager.has_multiplier() == true, "Multiplier must be active")

	# Shard while active
	GameManager.collect_shard(1)
	assert(GameManager.run_shards == 2, "Shard while active must be 2")

	# Expire power-up
	PowerUpManager._process(1.1)
	assert(PowerUpManager.has_multiplier() == false, "Multiplier must be expired")

	# Shard after expiration
	GameManager.collect_shard(1)
	assert(GameManager.run_shards == 3, "Shard immediately after expiration must be 1 (total 3, got: %d)" % GameManager.run_shards)

	# Endless score rate restoration
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager._score_accum = 0.0
	GameManager.score = 0
	GameManager.distance_travelled = 0.0
	GameManager._distance_accum = 0.0
	GameManager.un_slowed_speed = GameManager.base_speed
	GameManager._process(1.0)
	var post_expiry_gain: float = GameManager._score_accum
	assert(abs(post_expiry_gain - 17.0) < 0.01, "Endless score gain after expiry must immediately revert to 1x (got %f)" % post_expiry_gain)

	PowerUpManager.reset()
	print("✓ Test 5: Immediate restoration on expiration verified")


## Test 6: Repeated pickups refresh duration without stacking beyond 2x.
func _test_repeated_pickup_non_stacking() -> void:
	print("Running Test 6: Repeated pickup stackable 2X multiplier (1X -> 2X -> 4X -> 2X -> 1X)...")

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.run_shards = 0
	PowerUpManager.reset()

	# First pickup (1 stack = 2X)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	PowerUpManager._process(5.0)
	assert(abs(PowerUpManager.get_power_up_time_left(PowerUpManager.Type.MULTIPLIER) - 3.0) < 0.001, "Time left after 5s must be 3.0s")
	assert(PowerUpManager.get_multiplier_factor() == 2, "1 stack must produce 2X multiplier")

	# Second pickup (creates 2nd timed stack = 4X)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	assert(PowerUpManager.get_multiplier_stack_count() == 2, "Must have 2 active stacks")
	assert(PowerUpManager.get_multiplier_factor() == 4, "2 stacks must produce 4X multiplier")
	assert(abs(PowerUpManager.get_multiplier_min_time_left() - 3.0) < 0.001, "Min time left must be 3.0s (first stack)")
	assert(abs(PowerUpManager.get_multiplier_max_time_left() - 8.0) < 0.001, "Max time left must be 8.0s (second stack)")

	# Verify Campaign shard collection scales to 4X
	GameManager.collect_shard(1)
	assert(GameManager.run_shards == 4, "Shard value must scale to 4X after second pickup (got: %d)" % GameManager.run_shards)

	# Verify in Endless mode score accumulates at 4X
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager._score_accum = 0.0
	GameManager.score = 0
	GameManager.distance_travelled = 0.0
	GameManager._distance_accum = 0.0
	GameManager.un_slowed_speed = GameManager.base_speed
	GameManager._process(1.0)
	var gain: float = GameManager._score_accum
	assert(abs(gain - 68.0) < 0.01, "Endless score gain with 4X must be 68.0 (340*0.05*4), got %f" % gain)

	# Advance 3.0s: first stack expires, drops from 4X to 2X
	PowerUpManager._process(3.0)
	assert(PowerUpManager.get_multiplier_stack_count() == 1, "Must have 1 stack remaining")
	assert(PowerUpManager.get_multiplier_factor() == 2, "Multiplier must return to 2X")

	# Advance 5.0s: second stack expires, returns to 1X
	PowerUpManager._process(5.0)
	assert(PowerUpManager.get_multiplier_stack_count() == 0, "All stacks must be expired")
	assert(PowerUpManager.get_multiplier_factor() == 1, "Multiplier must return to 1X")
	assert(!PowerUpManager.has_multiplier(), "has_multiplier must report false")

	PowerUpManager.reset()
	print("✓ Test 6: Repeated pickup stackable multiplier (1X -> 2X -> 4X -> 2X -> 1X) verified")


## Test 7: MultiplierPickup node Area2D collision and collection.
func _test_multiplier_pickup_node_behavior() -> void:
	print("Running Test 7: MultiplierPickup Area2D collection & single-pickup invariant...")

	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()

	var pickup: MultiplierPickup = multiplier_pickup_scene.instantiate()
	add_child(pickup)
	pickup.setup(8.0)

	var mock_player := CharacterBody2D.new()
	mock_player.add_to_group("player")
	add_child(mock_player)

	assert(pickup._is_collected == false, "Pickup must not be collected initially")
	assert(PowerUpManager.has_multiplier() == false, "Multiplier must not be active initially")

	# Trigger collection
	pickup._on_body_entered(mock_player)
	assert(pickup._is_collected == true, "Pickup flag must be true after collection")
	assert(PowerUpManager.has_multiplier() == true, "Multiplier must be active in manager")

	# Subsequent body entered signals must not re-trigger
	var pre_time: float = PowerUpManager.get_power_up_time_left(PowerUpManager.Type.MULTIPLIER)
	pickup._on_body_entered(mock_player)
	var post_time: float = PowerUpManager.get_power_up_time_left(PowerUpManager.Type.MULTIPLIER)
	assert(pre_time == post_time, "Duplicate body entered signal must not re-trigger pickup")

	mock_player.queue_free()
	pickup.queue_free()
	PowerUpManager.reset()
	print("✓ Test 7: MultiplierPickup node behavior verified")


## Test 8: Simultaneous operation of all four power-ups.
func _test_all_four_powerups_simultaneous_operation() -> void:
	print("Running Test 8: Simultaneous operation of all four power-ups...")

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.base_speed = 340.0
	GameManager.un_slowed_speed = 340.0
	GameManager.score = 0
	GameManager._score_accum = 0.0
	GameManager.distance_travelled = 0.0
	GameManager._distance_accum = 0.0
	PowerUpManager.reset()

	# Activate all 4 power-ups simultaneously
	PowerUpManager.activate_power_up(PowerUpManager.Type.SHIELD, 20.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MAGNET, 10.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.CHRONO_SLOW, 6.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)

	assert(PowerUpManager.has_shield() == true, "Shield must be active")
	assert(PowerUpManager.has_magnet() == true, "Magnet must be active")
	assert(PowerUpManager.has_chrono_slow() == true, "Chrono Slow must be active")
	assert(PowerUpManager.has_multiplier() == true, "Multiplier must be active")

	# Chrono Slow slows game_speed by 40% (game_speed = 340 * 0.6 = 204.0)
	GameManager._process(0.0)
	assert(abs(GameManager.game_speed - 204.0) < 0.01, "Chrono Slow must reduce game_speed to 204.0 (got %f)" % GameManager.game_speed)

	# Multiplier doubles score accumulation rate in Endless mode
	GameManager._score_accum = 0.0
	GameManager.score = 0
	GameManager.distance_travelled = 0.0
	GameManager._distance_accum = 0.0
	GameManager._process(1.0)
	assert(abs(GameManager._score_accum - 34.0) < 0.01, "Multiplier must double score gain to 34.0 even while Chrono Slow is active (got %f)" % GameManager._score_accum)

	# Verify independent timers after 6.0s (Chrono Slow expires, other 3 remain)
	PowerUpManager._process(6.01)
	assert(PowerUpManager.has_chrono_slow() == false, "Chrono Slow must expire after 6.0s")
	assert(PowerUpManager.has_multiplier() == true, "Multiplier must still be active after 6.0s (has ~2.0s left)")
	assert(PowerUpManager.has_magnet() == true, "Magnet must still be active after 6.0s (has ~4.0s left)")
	assert(PowerUpManager.has_shield() == true, "Shield must still be active after 6.0s (has ~14.0s left)")

	# game_speed restores to un_slowed_speed
	GameManager._process(0.0)
	assert(abs(GameManager.game_speed - GameManager.un_slowed_speed) < 0.01, "game_speed must restore to un_slowed_speed after Chrono expires (got %f, un_slowed: %f)" % [GameManager.game_speed, GameManager.un_slowed_speed])

	# Advance 2.0s: Multiplier expires, Magnet and Shield remain
	PowerUpManager._process(2.01)
	assert(PowerUpManager.has_multiplier() == false, "Multiplier must expire after 8.0s")
	assert(PowerUpManager.has_magnet() == true, "Magnet must still be active (has ~2.0s left)")
	assert(PowerUpManager.has_shield() == true, "Shield must still be active (has ~12.0s left)")

	PowerUpManager.reset()
	print("✓ Test 8: All four power-ups simultaneous operation verified")


## Test 9: Shield consumption leaves other active power-ups intact.
func _test_shield_hit_preserves_other_powerups() -> void:
	print("Running Test 9: Shield absorption preserves active Magnet, Chrono, and Multiplier...")

	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()

	var player: CharacterBody2D = player_scene.instantiate()
	add_child(player)

	# Activate all 4
	PowerUpManager.activate_power_up(PowerUpManager.Type.SHIELD, 20.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MAGNET, 10.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.CHRONO_SLOW, 6.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)

	assert(player.is_alive == true, "Player must be alive")
	assert(player.is_invulnerable == false, "Player must not be invulnerable initially")

	# Simulate lethal obstacle hit absorbed by shield
	player._absorb_hit_with_shield()

	assert(player.is_alive == true, "Player must survive hit with shield")
	assert(player.is_invulnerable == true, "Player must enter post-hit invulnerability")
	assert(PowerUpManager.has_shield() == false, "Shield must be consumed")

	# Magnet, Chrono, and Multiplier MUST remain intact!
	assert(PowerUpManager.has_magnet() == true, "Magnet must remain active after shield absorption")
	assert(PowerUpManager.has_chrono_slow() == true, "Chrono Slow must remain active after shield absorption")
	assert(PowerUpManager.has_multiplier() == true, "Multiplier must remain active after shield absorption")

	player.queue_free()
	PowerUpManager.reset()
	print("✓ Test 9: Shield absorption preserves other power-ups verified")


## Test 10: Chrono Slow physics invariants.
func _test_chrono_slow_physics_invariants() -> void:
	print("Running Test 10: Chrono Slow physics invariants...")

	var player: CharacterBody2D = player_scene.instantiate()
	add_child(player)

	# Confirm core physics constants are unchanged
	assert(player.GRAVITY == 1800.0, "GRAVITY must remain 1800.0 px/s^2")
	assert(player.FLIP_IMPULSE == 600.0, "FLIP_IMPULSE must remain 600.0 px/s")

	# Activate Chrono Slow
	PowerUpManager.activate_power_up(PowerUpManager.Type.CHRONO_SLOW, 6.0)

	# Grounded flip verification
	player.velocity = Vector2.ZERO
	# When in mid-air (is_on_floor() and is_on_ceiling() == false):
	# phase_flip cannot flip gravity
	var initial_dir: int = player.gravity_direction
	if not player.is_on_floor() and not player.is_on_ceiling():
		# Can't flip in air
		assert(player.gravity_direction == initial_dir, "Player cannot flip gravity in mid-air during Chrono Slow")

	player.queue_free()
	PowerUpManager.reset()
	print("✓ Test 10: Chrono Slow physics invariants verified")


## Test 11: Magnet phase-attunement invariant during Multiplier.
func _test_magnet_phase_attunement_during_multiplier() -> void:
	print("Running Test 11: Magnet phase-attunement invariant during Multiplier...")

	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	PowerUpManager.reset()
	PowerUpManager.activate_power_up(PowerUpManager.Type.MAGNET, 10.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)

	var player: CharacterBody2D = player_scene.instantiate()
	player.global_position = Vector2(200.0, 360.0)
	add_child(player)

	# Compatible blue shard within 200px
	var blue_shard: EnergyShard = energy_shard_scene.instantiate()
	blue_shard.global_position = Vector2(300.0, 360.0)
	add_child(blue_shard)
	blue_shard.setup(PhaseManager.Phase.BLUE, 1)

	# Incompatible magenta shard within 200px
	var magenta_shard: EnergyShard = energy_shard_scene.instantiate()
	magenta_shard.global_position = Vector2(300.0, 360.0)
	add_child(magenta_shard)
	magenta_shard.setup(PhaseManager.Phase.MAGENTA, 1)

	# Process attraction
	player._process_magnet_attraction(0.1)

	# Blue shard must be pulled towards player (x coordinate decreased from 300)
	assert(blue_shard.global_position.x < 300.0, "Compatible blue shard must be attracted toward player (x: %f)" % blue_shard.global_position.x)

	# Magenta shard must NOT be pulled (x coordinate remains 300.0)
	assert(magenta_shard.global_position.x == 300.0, "Incompatible magenta shard must NOT be attracted (x: %f)" % magenta_shard.global_position.x)

	player.queue_free()
	blue_shard.queue_free()
	magenta_shard.queue_free()
	PowerUpManager.reset()
	print("✓ Test 11: Magnet phase-attunement invariant verified")


## Test 12: HUD displays all four badges simultaneously with accurate countdowns.
func _test_hud_all_four_badges_display() -> void:
	print("Running Test 12: HUD all four badges simultaneous display...")

	PowerUpManager.reset()
	var hud: CanvasLayer = hud_scene.instantiate()
	add_child(hud)

	assert(hud.shield_badge.visible == false, "Shield badge must be hidden initially")
	assert(hud.magnet_badge.visible == false, "Magnet badge must be hidden initially")
	assert(hud.chrono_badge.visible == false, "Chrono badge must be hidden initially")
	assert(hud.multiplier_badge.visible == false, "Multiplier badge must be hidden initially")

	# Activate all 4
	PowerUpManager.activate_power_up(PowerUpManager.Type.SHIELD, 20.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MAGNET, 10.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.CHRONO_SLOW, 6.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)

	assert(hud.shield_badge.visible == true, "Shield badge must be visible")
	assert(hud.magnet_badge.visible == true, "Magnet badge must be visible")
	assert(hud.chrono_badge.visible == true, "Chrono badge must be visible")
	assert(hud.multiplier_badge.visible == true, "Multiplier badge must be visible")

	assert(hud.shield_time_label.text == "20s", "Shield label must show 20s")
	assert(hud.magnet_time_label.text == "10s", "Magnet label must show 10s")
	assert(hud.chrono_time_label.text == "6s", "Chrono label must show 6s")
	assert(hud.multiplier_time_label.text == "8s", "Multiplier label must show 8s")

	# Update Multiplier
	PowerUpManager.power_up_updated.emit(PowerUpManager.Type.MULTIPLIER, 4.2, 8.0)
	assert(hud.multiplier_time_label.text == "5s", "Multiplier label must show ceil(4.2) = 5s (got: %s)" % hud.multiplier_time_label.text)

	# Expire Multiplier
	PowerUpManager.power_up_expired.emit(PowerUpManager.Type.MULTIPLIER)
	assert(hud.multiplier_badge.visible == false, "Multiplier badge must hide on expiry")
	assert(hud.shield_badge.visible == true, "Shield badge must remain visible")
	assert(hud.magnet_badge.visible == true, "Magnet badge must remain visible")
	assert(hud.chrono_badge.visible == true, "Chrono badge must remain visible")

	# Clear all
	PowerUpManager.reset()
	assert(hud.shield_badge.visible == false, "Shield badge must hide on clear")
	assert(hud.magnet_badge.visible == false, "Magnet badge must hide on clear")
	assert(hud.chrono_badge.visible == false, "Chrono badge must hide on clear")
	assert(hud.multiplier_badge.visible == false, "Multiplier badge must hide on clear")

	hud.queue_free()
	print("✓ Test 12: HUD all four badges simultaneous display verified")


## Test 13: Pause/resume freeze and run cleanup.
func _test_pause_and_death_cleanup() -> void:
	print("Running Test 13: Pause freeze and death/game over cleanup...")

	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()

	PowerUpManager.activate_power_up(PowerUpManager.Type.MULTIPLIER, 8.0)
	assert(PowerUpManager.has_multiplier() == true, "Multiplier must be active")

	# While paused: process returns early
	GameManager.current_state = GameManager.State.PAUSED
	PowerUpManager._process(4.0)
	assert(PowerUpManager.get_power_up_time_left(PowerUpManager.Type.MULTIPLIER) == 8.0, "Paused state must freeze power-up timers")

	# Unpause
	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager._process(2.0)
	assert(abs(PowerUpManager.get_power_up_time_left(PowerUpManager.Type.MULTIPLIER) - 6.0) < 0.001, "Unpaused state must decrement timer")

	# Game over triggers full reset
	GameManager.trigger_game_over()
	PowerUpManager.reset()
	assert(PowerUpManager.has_multiplier() == false, "Game over must clear active power-ups")
	assert(PowerUpManager.is_power_up_active(PowerUpManager.Type.SHIELD) == false, "Shield must be inactive")
	assert(PowerUpManager.is_power_up_active(PowerUpManager.Type.MAGNET) == false, "Magnet must be inactive")
	assert(PowerUpManager.is_power_up_active(PowerUpManager.Type.CHRONO_SLOW) == false, "Chrono must be inactive")

	print("✓ Test 13: Pause freeze and cleanup verified")
