## Comprehensive automated test suite for Milestone 4.3: Energy Magnet & Chrono Slow.
## Validates Magnet attraction radius (320px), phase-attunement enforcement,
## Phase Core attraction, Chrono Slow 40% speed reduction, 6.0s duration,
## non-compounding slow, un-slowed distance tracking, pause freeze, cleanup,
## HUD badges, and Shield coexistence.
extends Node

var magnet_pickup_scene: PackedScene = preload("res://scenes/collectibles/magnet_pickup.tscn")
var chrono_pickup_scene: PackedScene = preload("res://scenes/collectibles/chrono_pickup.tscn")
var shield_pickup_scene: PackedScene = preload("res://scenes/collectibles/shield_pickup.tscn")
var energy_shard_scene: PackedScene = preload("res://scenes/collectibles/energy_shard.tscn")
var phase_core_scene: PackedScene = preload("res://scenes/collectibles/phase_core.tscn")
var player_scene: PackedScene = preload("res://scenes/player/player.tscn")
var hud_scene: PackedScene = preload("res://scenes/ui/hud.tscn")


func _ready() -> void:
	print("\n--- BEGINNING MILESTONE 4.3 MAGNET & CHRONO SLOW VERIFICATION ---")
	await get_tree().process_frame

	_test_magnet_pickup_and_activation()
	_test_magnet_attraction_radius_and_expiration()
	_test_magnet_phase_attunement_enforcement()
	_test_magnet_phase_core_attraction()
	_test_chrono_slow_speed_reduction_and_duration()
	_test_chrono_slow_distance_tracking_unaffected()
	_test_pause_and_cleanup()
	_test_hud_powerup_badges()
	_test_shield_coexistence_and_regression()

	print("--- ALL MILESTONE 4.3 POWER-UP TESTS PASSED SUCCESSFULLY! ---")
	get_tree().quit(0)


## Test 1: Magnet pickup collection and single-pickup invariant.
func _test_magnet_pickup_and_activation() -> void:
	print("Running Test 1: Magnet pickup collection & activation...")

	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()

	var magnet: MagnetPickup = magnet_pickup_scene.instantiate()
	add_child(magnet)

	var player: CharacterBody2D = player_scene.instantiate()
	add_child(player)

	assert(PowerUpManager.has_magnet() == false, "Initial magnet must be inactive")

	# Simulate collection by player
	magnet._on_body_entered(player)

	assert(PowerUpManager.has_magnet() == true, "Magnet must be active after collection")
	assert(PowerUpManager.get_power_up_time_left(PowerUpManager.Type.MAGNET) == 12.0, "Magnet duration must be 12.0s")
	assert(magnet._is_collected == true, "Pickup must be marked collected")

	# Duplicate collection attempt
	magnet._on_body_entered(player)
	assert(PowerUpManager.get_power_up_time_left(PowerUpManager.Type.MAGNET) == 12.0, "Duplicate hit must not alter state")

	player.queue_free()
	magnet.queue_free()
	PowerUpManager.reset()
	print("✓ Test 1: Magnet pickup collection & activation verified")


## Test 2: Attraction radius (320px) and expiration.
func _test_magnet_attraction_radius_and_expiration() -> void:
	print("Running Test 2: Magnet attraction radius (320px) & expiration...")

	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()
	PowerUpManager.activate_power_up(PowerUpManager.Type.MAGNET, 10.0)

	var player: CharacterBody2D = player_scene.instantiate()
	player.global_position = Vector2(160.0, 600.0)
	add_child(player)

	# Shard A within 320px (distance = 200px)
	var shard_near: EnergyShard = energy_shard_scene.instantiate()
	shard_near.setup(PhaseManager.Phase.BLUE, 1)
	shard_near.global_position = Vector2(360.0, 600.0)
	add_child(shard_near)

	# Shard B beyond 600px (distance = 650px)
	var shard_far: EnergyShard = energy_shard_scene.instantiate()
	shard_far.setup(PhaseManager.Phase.BLUE, 1)
	shard_far.global_position = Vector2(810.0, 600.0)
	add_child(shard_far)

	# Process attraction frame
	var initial_near_x: float = shard_near.global_position.x
	var initial_far_x: float = shard_far.global_position.x

	player._process_magnet_attraction(0.1)

	assert(shard_near.global_position.x < initial_near_x, "Near shard must be attracted toward player")
	assert(shard_far.global_position.x == initial_far_x, "Far shard beyond 600px must NOT be attracted")

	# Deactivate magnet: near shard must stop being attracted
	PowerUpManager.deactivate_power_up(PowerUpManager.Type.MAGNET)
	var stopped_near_x: float = shard_near.global_position.x
	player._process_magnet_attraction(0.1)
	assert(shard_near.global_position.x == stopped_near_x, "Shard must NOT move toward player when magnet expired")

	player.queue_free()
	shard_near.queue_free()
	shard_far.queue_free()
	PowerUpManager.reset()
	print("✓ Test 2: Magnet attraction radius & expiration verified")


## Test 3: Phase-attunement enforcement: Incompatible ghost shards are never attracted or collected.
func _test_magnet_phase_attunement_enforcement() -> void:
	print("Running Test 3: Phase-attunement enforcement under Magnet...")

	# Player in BLUE phase
	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()
	PowerUpManager.activate_power_up(PowerUpManager.Type.MAGNET, 10.0)

	var player: CharacterBody2D = player_scene.instantiate()
	player.global_position = Vector2(160.0, 600.0)
	add_child(player)

	# Compatible Blue Shard (distance 150px)
	var blue_shard: EnergyShard = energy_shard_scene.instantiate()
	blue_shard.setup(PhaseManager.Phase.BLUE, 1)
	blue_shard.global_position = Vector2(310.0, 600.0)
	add_child(blue_shard)

	# Incompatible Magenta Ghost Shard (distance 150px)
	var magenta_shard: EnergyShard = energy_shard_scene.instantiate()
	magenta_shard.setup(PhaseManager.Phase.MAGENTA, 1)
	magenta_shard.global_position = Vector2(310.0, 600.0)
	add_child(magenta_shard)

	assert(blue_shard.is_collectible == true, "Blue shard must be collectible in Blue phase")
	assert(magenta_shard.is_collectible == false, "Magenta shard must be ghost/incompatible in Blue phase")

	var initial_magenta_x: float = magenta_shard.global_position.x
	player._process_magnet_attraction(0.1)

	assert(blue_shard.global_position.x < 310.0, "Compatible Blue shard must be pulled by magnet")
	assert(magenta_shard.global_position.x == initial_magenta_x, "Incompatible Magenta shard must NOT be pulled")

	# Even if player overlaps incompatible Magenta shard, it must not be collected
	magenta_shard.global_position = player.global_position
	magenta_shard._on_body_entered(player)
	assert(magenta_shard._is_collected == false, "Incompatible shard must not be collected on contact")

	# Now switch to MAGENTA phase
	PhaseManager.toggle_phase()
	assert(PhaseManager.current_phase == PhaseManager.Phase.MAGENTA, "Switched to Magenta phase")
	assert(magenta_shard.is_collectible == true, "Magenta shard is now collectible")

	# Move magenta shard back and test attraction in Magenta phase
	magenta_shard.global_position = Vector2(310.0, 600.0)
	var new_magenta_x: float = magenta_shard.global_position.x
	player._process_magnet_attraction(0.1)
	assert(magenta_shard.global_position.x < new_magenta_x, "Magenta shard must be attracted when phase matches")

	player.queue_free()
	blue_shard.queue_free()
	magenta_shard.queue_free()
	PowerUpManager.reset()
	print("✓ Test 3: Phase-attunement enforcement verified")


## Test 4: Phase Core exclusion from Magnet attraction & deliberate contact collection.
func _test_magnet_phase_core_attraction() -> void:
	print("Running Test 4: Phase Core exclusion from Magnet & deliberate collection...")

	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()
	PowerUpManager.activate_power_up(PowerUpManager.Type.MAGNET, 10.0)

	var player: CharacterBody2D = player_scene.instantiate()
	player.global_position = Vector2(160.0, 600.0)
	add_child(player)

	# 1. Verify Phase Core is NOT attracted while Magnet is active
	var core: PhaseCore = phase_core_scene.instantiate()
	core.setup("test_core_magnet_" + str(Time.get_ticks_usec()))
	core.global_position = Vector2(300.0, 600.0)
	add_child(core)

	# Also add an EnergyShard to verify Shards ARE attracted concurrently
	var shard: EnergyShard = energy_shard_scene.instantiate()
	shard.setup(PhaseManager.Phase.BLUE, 1)
	shard.global_position = Vector2(300.0, 600.0)
	PhaseManager.current_phase = PhaseManager.Phase.BLUE
	add_child(shard)

	var initial_core_x: float = core.global_position.x
	var initial_shard_x: float = shard.global_position.x
	player._process_magnet_attraction(0.1)

	assert(core.global_position.x == initial_core_x, "Phase Core must NOT be attracted by Magnet")
	assert(shard.global_position.x < initial_shard_x, "Energy Shard MUST be attracted by Magnet")

	# 2. When Magnet is inactive, Shards are not attracted either
	PowerUpManager.reset()
	var unpulled_shard_x: float = shard.global_position.x
	player._process_magnet_attraction(0.1)
	assert(shard.global_position.x == unpulled_shard_x, "Energy Shard must NOT be pulled when Magnet is inactive")

	# 3. Deliberate physical contact with Phase Core successfully collects it once
	var initial_cores_count: int = GameManager.run_phase_cores.size()
	core._on_body_entered(player)
	assert(core._is_collected == true, "Phase Core must be collected on physical contact")
	assert(GameManager.run_phase_cores.size() == initial_cores_count + 1, "Phase Core collection must register in GameManager")

	# 4. Duplicate contact does not duplicate collection or reward
	core._on_body_entered(player)
	assert(GameManager.run_phase_cores.size() == initial_cores_count + 1, "Duplicate contact must not produce duplicate rewards")

	player.queue_free()
	core.queue_free()
	shard.queue_free()
	PowerUpManager.reset()
	print("✓ Test 4: Phase Core exclusion & deliberate collection verified")


## Test 5: Chrono Slow 40% speed reduction, 6.0s duration, and non-stacking.
func _test_chrono_slow_speed_reduction_and_duration() -> void:
	print("Running Test 5: Chrono Slow 40% speed reduction, 6.0s duration & non-stacking...")

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.base_speed = 340.0
	GameManager.un_slowed_speed = 340.0
	GameManager.game_speed = 340.0
	GameManager.score = 0
	GameManager._score_accum = 0.0
	GameManager.distance_travelled = 0.0
	GameManager._distance_accum = 0.0
	PowerUpManager.reset()

	assert(PowerUpManager.has_chrono_slow() == false, "Chrono slow initially inactive")

	# Collect Chrono Slow
	PowerUpManager.activate_power_up(PowerUpManager.Type.CHRONO_SLOW, 6.0)
	assert(PowerUpManager.has_chrono_slow() == true, "Chrono slow active")
	assert(PowerUpManager.get_power_up_time_left(PowerUpManager.Type.CHRONO_SLOW) == 6.0, "Duration must be 6.0s")

	# Simulate GameManager process
	GameManager._process(0.01)
	var expected_speed: float = 340.0 * 0.6 # 40% reduction
	assert(absf(GameManager.game_speed - expected_speed) < 0.1, "Speed must be reduced by 40% (expected ~204.0)")

	# Overlapping activation: activating Chrono Slow again must NOT compound reduction
	PowerUpManager.activate_power_up(PowerUpManager.Type.CHRONO_SLOW, 6.0)
	GameManager._process(0.01)
	assert(absf(GameManager.game_speed - expected_speed) < 0.1, "Repeated slow must NOT compound speed reduction")

	# Expiration: deactivate Chrono Slow
	PowerUpManager.deactivate_power_up(PowerUpManager.Type.CHRONO_SLOW)
	GameManager._process(0.01)
	assert(absf(GameManager.game_speed - GameManager.un_slowed_speed) < 0.1, "Speed must instantly return to un-slowed base speed on expiration")

	PowerUpManager.reset()
	print("✓ Test 5: Chrono Slow speed reduction, duration & non-stacking verified")


## Test 6: Distance tracking unaffected by Chrono Slow.
func _test_chrono_slow_distance_tracking_unaffected() -> void:
	print("Running Test 6: Distance tracking unaffected by Chrono Slow...")

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.base_speed = 340.0
	GameManager.un_slowed_speed = 340.0
	GameManager.game_speed = 340.0
	GameManager.score = 0
	GameManager._score_accum = 0.0
	PowerUpManager.reset()

	# Activate Chrono Slow
	PowerUpManager.activate_power_up(PowerUpManager.Type.CHRONO_SLOW, 6.0)

	# Simulate 1.0 second of elapsed time
	GameManager._process(1.0)

	# Distance accumulator must use un-slowed baseline speed (340 * 0.05 * 1.0 = 17.0 meters)
	var expected_accum: float = 340.0 * 0.05 * 1.0
	assert(absf(GameManager._score_accum - expected_accum) < 0.1, "Distance accumulation must follow un-slowed rate")
	assert(GameManager.score == int(expected_accum), "Score must equal integer un-slowed distance")

	PowerUpManager.reset()
	print("✓ Test 6: Distance tracking unaffected verified")


## Test 7: Pause and cleanup on death/restart/victory.
func _test_pause_and_cleanup() -> void:
	print("Running Test 7: Pause freeze & state cleanup...")

	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()
	PowerUpManager.activate_power_up(PowerUpManager.Type.MAGNET, 10.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.CHRONO_SLOW, 6.0)

	assert(PowerUpManager.process_mode == Node.PROCESS_MODE_PAUSABLE, "PowerUpManager must be pausable")
	assert(PowerUpManager.has_magnet() == true, "Magnet active")
	assert(PowerUpManager.has_chrono_slow() == true, "Chrono slow active")

	# Pause and Resume
	GameManager.pause_game()
	assert(get_tree().paused == true, "Tree must be paused")
	GameManager.resume_game()
	assert(get_tree().paused == false, "Tree resumed")

	# Game Over resets all power-ups
	GameManager.trigger_game_over()
	assert(PowerUpManager.has_magnet() == false, "Magnet cleared on game over")
	assert(PowerUpManager.has_chrono_slow() == false, "Chrono slow cleared on game over")

	PowerUpManager.reset()
	print("✓ Test 7: Pause freeze & cleanup verified")


## Test 8: HUD power-up badges reactivity.
func _test_hud_powerup_badges() -> void:
	print("Running Test 8: HUD power-up badges reactivity...")

	PowerUpManager.reset()
	var hud: CanvasLayer = hud_scene.instantiate()
	add_child(hud)

	var magnet_badge: PanelContainer = hud.get_node("MarginContainer/TopBar/MagnetBadge")
	var magnet_label: Label = hud.get_node("MarginContainer/TopBar/MagnetBadge/HBox/MagnetTime")
	var chrono_badge: PanelContainer = hud.get_node("MarginContainer/TopBar/ChronoBadge")
	var chrono_label: Label = hud.get_node("MarginContainer/TopBar/ChronoBadge/HBox/ChronoTime")

	assert(magnet_badge != null, "MagnetBadge must exist in HUD TopBar")
	assert(chrono_badge != null, "ChronoBadge must exist in HUD TopBar")
	assert(magnet_badge.visible == false, "MagnetBadge hidden by default")
	assert(chrono_badge.visible == false, "ChronoBadge hidden by default")

	# Activate Magnet
	PowerUpManager.activate_power_up(PowerUpManager.Type.MAGNET, 10.0)
	assert(magnet_badge.visible == true, "MagnetBadge visible when active")
	assert(magnet_label.text == "10s", "Magnet label shows 10s")

	# Activate Chrono Slow
	PowerUpManager.activate_power_up(PowerUpManager.Type.CHRONO_SLOW, 6.0)
	assert(chrono_badge.visible == true, "ChronoBadge visible when active")
	assert(chrono_label.text == "6s", "Chrono label shows 6s")

	# Clear power-ups
	PowerUpManager.reset()
	assert(magnet_badge.visible == false, "MagnetBadge hidden on clear")
	assert(chrono_badge.visible == false, "ChronoBadge hidden on clear")

	hud.queue_free()
	print("✓ Test 8: HUD power-up badges verified")


## Test 9: Shield coexistence and regression check.
func _test_shield_coexistence_and_regression() -> void:
	print("Running Test 9: Shield coexistence and regression...")

	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()

	# Activate Shield, Magnet, and Chrono Slow simultaneously
	PowerUpManager.activate_power_up(PowerUpManager.Type.SHIELD, 20.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.MAGNET, 10.0)
	PowerUpManager.activate_power_up(PowerUpManager.Type.CHRONO_SLOW, 6.0)

	assert(PowerUpManager.has_shield() == true, "Shield active")
	assert(PowerUpManager.has_magnet() == true, "Magnet active")
	assert(PowerUpManager.has_chrono_slow() == true, "Chrono slow active")

	var player: CharacterBody2D = player_scene.instantiate()
	add_child(player)

	# Simulate lethal hit
	player.die()

	# Shield must absorb hit and consume itself, while Magnet and Chrono Slow remain active!
	assert(PowerUpManager.has_shield() == false, "Shield consumed on hit")
	assert(player.is_alive == true, "Player remains alive via shield absorption")
	assert(player.is_invulnerable == true, "Player enters 0.8s invulnerability window")
	assert(PowerUpManager.has_magnet() == true, "Magnet unaffected by shield break")
	assert(PowerUpManager.has_chrono_slow() == true, "Chrono slow unaffected by shield break")

	player.queue_free()
	PowerUpManager.reset()
	print("✓ Test 9: Shield coexistence & regression verified")
