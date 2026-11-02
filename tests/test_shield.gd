## Comprehensive automated test suite for Milestone 4.2: Core Power-Up Framework & Shield System.
## Validates modular power-up lifecycle, Shield pickup, one-hit absorption,
## 0.8s post-hit invulnerability (anti-exploit), no-shield fatal collisions,
## pause freezing, death/restart cleanup, and HUD indicator.
extends Node

var shield_pickup_scene: PackedScene = preload("res://scenes/collectibles/shield_pickup.tscn")
var player_scene: PackedScene = preload("res://scenes/player/player.tscn")
var hud_scene: PackedScene = preload("res://scenes/ui/hud.tscn")


func _ready() -> void:
	print("\n--- BEGINNING MILESTONE 4.2 POWER-UP & SHIELD VERIFICATION ---")
	await get_tree().process_frame

	_test_power_up_framework_modular_types()
	_test_shield_pickup_and_activation()
	_test_one_hit_absorption_and_consumption()
	_test_invulnerability_timing_and_anti_exploit()
	_test_no_shield_collision_behavior()
	_test_pause_freeze_behavior()
	_test_death_and_restart_cleanup()
	_test_hud_shield_indicator()
	_test_shield_damage_tracking_and_no_damage_objective()

	print("--- ALL MILESTONE 4.2 SHIELD TESTS PASSED SUCCESSFULLY! ---")
	get_tree().quit(0)


## Test 1: Modular framework enum, configuration, and signals.
func _test_power_up_framework_modular_types() -> void:
	print("Running Test 1: Power-up framework modular types and signals...")

	assert(PowerUpManager != null, "PowerUpManager autoload singleton must exist")
	assert(PowerUpManager.Type.has("SHIELD"), "PowerUpManager must support SHIELD type")
	assert(PowerUpManager.Type.has("MAGNET"), "PowerUpManager must support MAGNET type")
	assert(PowerUpManager.Type.has("CHRONO_SLOW"), "PowerUpManager must support CHRONO_SLOW type")
	assert(PowerUpManager.Type.has("MULTIPLIER"), "PowerUpManager must support MULTIPLIER type")

	PowerUpManager.reset()
	assert(PowerUpManager.is_power_up_active(PowerUpManager.Type.SHIELD) == false, "Initial shield must be inactive")
	assert(PowerUpManager.has_shield() == false, "has_shield() must return false initially")

	print("✓ Test 1: Power-up framework modular types verified")


## Test 2: Shield pickup collection and duplicate-prevention invariant.
func _test_shield_pickup_and_activation() -> void:
	print("Running Test 2: Shield pickup collection & single-pickup invariant...")

	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()

	var pickup: ShieldPickup = shield_pickup_scene.instantiate()
	add_child(pickup)
	pickup.setup(18.0)

	var mock_player := CharacterBody2D.new()
	mock_player.add_to_group("player")
	add_child(mock_player)

	assert(PowerUpManager.has_shield() == false, "Shield must not be active before pickup")

	# 1. Player contact collects pickup
	pickup._on_body_entered(mock_player)
	assert(PowerUpManager.has_shield() == true, "Shield must be active after pickup")
	assert(abs(PowerUpManager.get_power_up_time_left(PowerUpManager.Type.SHIELD) - 18.0) < 0.1, "Shield time left must match configured 18.0s")
	assert(pickup._is_collected == true, "Pickup must be marked collected")

	# 2. Duplicate collision signals must not re-trigger pickup
	pickup._on_body_entered(mock_player)
	pickup._on_body_entered(mock_player)
	assert(PowerUpManager.has_shield() == true, "Shield remains active")

	mock_player.queue_free()
	pickup.queue_free()
	PowerUpManager.reset()
	print("✓ Test 2: Shield pickup collection verified")


## Test 3: One-hit absorption, shield consumption, and 0.8s invulnerability trigger.
func _test_one_hit_absorption_and_consumption() -> void:
	print("Running Test 3: One-hit absorption & shield consumption...")

	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()

	var player: CharacterBody2D = player_scene.instantiate()
	add_child(player)

	# Activate Shield
	PowerUpManager.activate_power_up(PowerUpManager.Type.SHIELD, 20.0)
	assert(player.is_alive == true, "Player must be alive")
	assert(PowerUpManager.has_shield() == true, "Shield must be active")
	assert(player.is_invulnerable == false, "Player must not be invulnerable before hit")

	# Simulate otherwise-lethal obstacle collision
	player.die()

	# Assertions for absorption
	assert(player.is_alive == true, "Player MUST survive lethal hit when shielded")
	assert(GameManager.current_state == GameManager.State.PLAYING, "Game state must remain PLAYING")
	assert(PowerUpManager.has_shield() == false, "Shield MUST be consumed after absorbing hit")
	assert(player.is_invulnerable == true, "Player MUST enter post-hit invulnerability window")
	assert(abs(player._invulnerability_timer - 0.8) < 0.05, "Invulnerability duration must be approx 0.8s, got %f" % player._invulnerability_timer)

	player.queue_free()
	PowerUpManager.reset()
	print("✓ Test 3: One-hit absorption & consumption verified")


## Test 4: Invulnerability window timing and anti-exploit verification.
func _test_invulnerability_timing_and_anti_exploit() -> void:
	print("Running Test 4: Post-hit invulnerability timing & anti-exploit...")

	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()

	var player: CharacterBody2D = player_scene.instantiate()
	add_child(player)

	# Set up active invulnerability (as if just hit)
	player.is_invulnerable = true
	player._invulnerability_timer = 0.5
	var initial_timer: float = player._invulnerability_timer

	# Attempt to exploit by calling die() multiple times during invulnerability
	player.die()
	player.die()
	assert(player.is_alive == true, "Player remains alive during invulnerability window")
	assert(player._invulnerability_timer == initial_timer, "Invulnerability timer must NOT be reset or extended by collisions")

	# Advance physics processing past 0.5s to expire invulnerability
	player._physics_process(0.55)
	assert(player.is_invulnerable == false, "Invulnerability must expire after timer ends")
	assert(player._invulnerability_timer == 0.0, "Timer must be zeroed")
	assert(player.visuals.modulate.a == 1.0, "Visual alpha must restore to 1.0 after invulnerability ends")

	# Second lethal hit after invulnerability expires with no shield must be fatal
	player.die()
	assert(player.is_alive == false, "Subsequent hit after invulnerability ends must be fatal")

	player.queue_free()
	PowerUpManager.reset()
	print("✓ Test 4: Invulnerability timing & anti-exploit verified")


## Test 5: Unshielded lethal collisions behave identically to existing rules.
func _test_no_shield_collision_behavior() -> void:
	print("Running Test 5: Fatal collision behavior without Shield...")

	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()

	var player: CharacterBody2D = player_scene.instantiate()
	add_child(player)

	assert(PowerUpManager.has_shield() == false, "No shield active")
	assert(player.is_invulnerable == false, "Not invulnerable")

	# Unshielded collision
	player.die()

	assert(player.is_alive == false, "Player must die on unshielded collision")
	assert(GameManager.current_state == GameManager.State.GAME_OVER, "GameManager must transition to GAME_OVER")

	player.queue_free()
	PowerUpManager.reset()
	print("✓ Test 5: Standard lethal collision verified")


## Test 6: Pause and resume freezing behavior.
func _test_pause_freeze_behavior() -> void:
	print("Running Test 6: Pause and resume freezing behavior...")

	PowerUpManager.reset()
	PowerUpManager.activate_power_up(PowerUpManager.Type.SHIELD, 14.0)

	assert(PowerUpManager.process_mode == Node.PROCESS_MODE_PAUSABLE, "PowerUpManager must have PROCESS_MODE_PAUSABLE")
	assert(PowerUpManager.has_shield() == true, "Shield active")

	GameManager.current_state = GameManager.State.PLAYING
	GameManager.pause_game()
	assert(get_tree().paused == true, "Tree must be paused")

	GameManager.resume_game()
	assert(get_tree().paused == false, "Tree must be resumed")
	assert(PowerUpManager.has_shield() == true, "Shield remains intact through pause/resume")

	PowerUpManager.reset()
	print("✓ Test 6: Pause and resume freeze behavior verified")


## Test 7: Death and restart clean up temporary shield state.
func _test_death_and_restart_cleanup() -> void:
	print("Running Test 7: Death & restart state cleanup...")

	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.activate_power_up(PowerUpManager.Type.SHIELD, 20.0)
	assert(PowerUpManager.has_shield() == true, "Shield active before death")

	# Trigger death / game over
	GameManager.trigger_game_over()
	assert(PowerUpManager.has_shield() == false, "PowerUpManager must be reset on game over")

	# Test manager reset across runs
	PowerUpManager.activate_power_up(PowerUpManager.Type.SHIELD, 20.0)
	assert(PowerUpManager.has_shield() == true, "Shield active again")
	PowerUpManager.reset()
	assert(PowerUpManager.has_shield() == false, "PowerUpManager must be reset on restart/menu cleanup")

	# Fresh player should have clean state
	var fresh_player: CharacterBody2D = player_scene.instantiate()
	add_child(fresh_player)
	assert(fresh_player.is_invulnerable == false, "Fresh player must not be invulnerable")
	assert(fresh_player._invulnerability_timer == 0.0, "Fresh player timer must be 0")

	fresh_player.queue_free()
	print("✓ Test 7: Death and restart cleanup verified")


## Test 8: HUD Shield indicator reactivity.
func _test_hud_shield_indicator() -> void:
	print("Running Test 8: HUD shield indicator reactivity...")

	PowerUpManager.reset()
	var hud: CanvasLayer = hud_scene.instantiate()
	add_child(hud)

	var shield_badge: PanelContainer = hud.get_node("MarginContainer/TopBar/ShieldBadge")
	var shield_label: Label = hud.get_node("MarginContainer/TopBar/ShieldBadge/HBox/ShieldTime")

	assert(shield_badge != null, "ShieldBadge must exist in HUD TopBar")
	assert(shield_badge.visible == false, "ShieldBadge must be hidden when inactive")

	# Activate Shield
	PowerUpManager.activate_power_up(PowerUpManager.Type.SHIELD, 20.0)
	assert(shield_badge.visible == true, "ShieldBadge must be visible when shield is active")
	assert(shield_label.text == "20s", "Shield label must display '20s'")

	# Update Shield time
	PowerUpManager.power_up_updated.emit(PowerUpManager.Type.SHIELD, 14.2, 20.0)
	assert(shield_label.text == "15s", "Shield label must update to '15s'")

	# Consume Shield
	PowerUpManager.consume_shield()
	assert(shield_badge.visible == false, "ShieldBadge must hide when shield is consumed")

	hud.queue_free()
	PowerUpManager.reset()
	print("✓ Test 8: HUD shield indicator verified")


## Test 9: Collision without Shield, Shield absorption, second hit fatality, and NO_DAMAGE objective evaluation.
func _test_shield_damage_tracking_and_no_damage_objective() -> void:
	print("Running Test 9: Shield absorption damage tracking & NO_DAMAGE objective evaluation...")

	# Build test level with REACH_GATE and NO_DAMAGE objectives
	var test_level := LevelData.new()
	test_level.level_id = "test_shield_obj_level"

	var obj_gate := LevelObjective.new()
	obj_gate.id = "reach_gate"
	obj_gate.description = "Reach Extraction Gate"
	obj_gate.star_index = 1
	obj_gate.type = LevelObjective.ObjectiveType.REACH_GATE

	var obj_nodmg := LevelObjective.new()
	obj_nodmg.id = "no_damage"
	obj_nodmg.description = "Complete without taking damage"
	obj_nodmg.star_index = 2
	obj_nodmg.type = LevelObjective.ObjectiveType.NO_DAMAGE

	test_level.objectives = [obj_gate, obj_nodmg]

	# --- Scenario A: Flawless Run (Zero hits) ---
	var tracker := ObjectiveTracker.new()
	add_child(tracker)
	GameManager.current_state = GameManager.State.PLAYING
	PowerUpManager.reset()

	assert(tracker.damage_taken == 0, "Initial tracker damage_taken must be 0")
	var flawless_results: Dictionary = tracker.evaluate_objectives(test_level, true)
	assert(flawless_results["damage"] == 0, "Flawless run must report 0 damage")
	assert(flawless_results["stars"] == 2, "Flawless run must award both stars (2)")
	assert(flawless_results["completed_objectives"].has("no_damage"), "Flawless run must include 'no_damage'")
	assert(flawless_results["completed_objectives"].has("reach_gate"), "Flawless run must include 'reach_gate'")

	# --- Scenario B: Shield-Absorbed Hit ---
	# Reset state and activate Shield
	tracker.damage_taken = 0
	var player: CharacterBody2D = player_scene.instantiate()
	add_child(player)
	PowerUpManager.activate_power_up(PowerUpManager.Type.SHIELD, 20.0)

	# Collide with obstacle while shielded
	player.die()
	assert(player.is_alive == true, "Player survives hazard hit via Shield")
	assert(PowerUpManager.has_shield() == false, "Shield was consumed by hit")
	assert(tracker.damage_taken == 1, "Shield-absorbed collision MUST increment ObjectiveTracker.damage_taken to 1")

	# Evaluate objectives with reached_gate == true
	var shield_hit_results: Dictionary = tracker.evaluate_objectives(test_level, true)
	assert(shield_hit_results["damage"] == 1, "Results must record 1 damage taken")
	assert(shield_hit_results["stars"] == 1, "Hit run must ONLY earn reach_gate star (1 star, not 2)")
	assert(not shield_hit_results["completed_objectives"].has("no_damage"), "Shield-absorbed hit run must NOT complete 'no_damage'")
	assert(shield_hit_results["completed_objectives"].has("reach_gate"), "Reaching gate is still achieved")

	# Check objective statuses UI dict
	var nodmg_status: Dictionary = {}
	for s in shield_hit_results["objective_statuses"]:
		if s["id"] == "no_damage":
			nodmg_status = s
			break
	assert(not nodmg_status.is_empty(), "Status for 'no_damage' must be present in results")
	assert(nodmg_status["achieved"] == false, "no_damage achieved status must be FALSE after shield-absorbed hit")

	# --- Scenario C: Second Collision after Shield Consumed ---
	# Expire post-hit invulnerability
	player.is_invulnerable = false
	player._invulnerability_timer = 0.0

	# Collide again without shield -> must be fatal and increment damage again
	player.die()
	assert(player.is_alive == false, "Second collision after shield consumption must be fatal")
	assert(tracker.damage_taken == 2, "Second collision increments damage_taken to 2")
	assert(GameManager.current_state == GameManager.State.GAME_OVER, "Fatal collision must trigger GAME_OVER")

	# --- Scenario D: Unshielded Collision from Fresh Start ---
	tracker.damage_taken = 0
	PowerUpManager.reset()
	GameManager.current_state = GameManager.State.PLAYING
	var fresh_player: CharacterBody2D = player_scene.instantiate()
	add_child(fresh_player)

	fresh_player.die()
	assert(fresh_player.is_alive == false, "Unshielded collision must be fatal")
	assert(tracker.damage_taken == 1, "Unshielded collision increments damage_taken to 1")
	assert(GameManager.current_state == GameManager.State.GAME_OVER, "Unshielded fatal hit transitions to GAME_OVER")

	# Cleanup
	player.queue_free()
	fresh_player.queue_free()
	tracker.queue_free()
	PowerUpManager.reset()
	print("✓ Test 9: Shield absorption damage tracking & NO_DAMAGE objective evaluation verified")

