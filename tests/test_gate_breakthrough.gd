## Automated test suite for Milestone E: Cinematic Gate Breakthrough Animation.
## Validates the 5-phase visual sequence, procedural fracture cracks, faceted crystalline shards,
## player invulnerability, movement control, single-trigger invariant, and victory flow handoff.
extends Node


func _ready() -> void:
	print("\n--- BEGINNING MILESTONE E: GATE BREAKTHROUGH CINEMATIC VERIFICATION ---")

	await _test_breakthrough_components_and_hierarchy()
	await _test_full_cinematic_timeline_and_victory_handoff()
	await _test_ceiling_breakthrough_inversion()
	await _test_invulnerability_and_input_lock()
	await _test_single_trigger_and_duplicate_prevention()
	await _test_equipped_skin_preservation_during_breakthrough()

	print("--- ALL GATE BREAKTHROUGH TESTS PASSED SUCCESSFULLY! ---")
	get_tree().quit(0)


## Test 1: Node hierarchy, procedural generation, and visual components.
func _test_breakthrough_components_and_hierarchy() -> void:
	print("Running Test 1: Breakthrough effect component hierarchy...")

	var breakthrough_scene := preload("res://scenes/environment/gate_breakthrough.tscn")
	var effect: Node2D = breakthrough_scene.instantiate()
	add_child(effect)

	assert(effect._glass_barrier != null, "GlassBarrier must be present")
	assert(effect._fracture_container != null, "FractureContainer must be present")
	assert(effect._shockwave_ring != null, "ShockwaveRing must be present")
	assert(effect._impact_node != null, "ImpactNode must be present")
	assert(effect._shards_container != null, "ShardsContainer must be present")
	assert(effect._afterimages_container != null, "AfterimagesContainer must be present")
	assert(effect._sparks_particles != null, "SparkParticles must be present")
	assert(effect._player_trail_burst != null, "PlayerTrailBurst must be present")

	# Verify procedural spiderweb cracks generation
	effect._generate_spiderweb_fracture(Vector2(640, 360))
	var crack_count: int = effect._fracture_container.get_child_count()
	assert(crack_count >= 12, "Must generate at least 12 fracture crack branches, got %d" % crack_count)

	# Verify procedural crystal shards generation
	effect._spawn_crystal_shards(Vector2(640, 360))
	assert(effect._active_shards.size() == 32, "Must spawn exactly 32 faceted crystal shards")
	for s in effect._active_shards:
		var poly: Polygon2D = s["node"]
		assert(poly.polygon.size() >= 3, "Shard must have at least 3 vertices (faceted crystal)")
		assert(s["vel"].x > 0.0, "Shard velocity must be directed forward (+X)")

	effect.queue_free()
	await get_tree().process_frame
	print("✓ Test 1: Breakthrough effect component hierarchy and procedural generators verified")


## Test 2: Full 5-phase timeline execution and victory handoff.
func _test_full_cinematic_timeline_and_victory_handoff() -> void:
	print("Running Test 2: Full 5-phase timeline execution and victory handoff...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = preload("res://resources/levels/world_1/level_01.tres")

	var game_scene := preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	game.cinematic_duration_multiplier = 0.05 # Accelerated for test speed

	# Spawn gate
	GameManager.score = 800
	game._process(0.016)
	assert(game._gate_spawned, "Extraction gate must spawn")

	var gate: ExtractionGate = game._spawned_gate
	assert(gate != null, "Spawned gate must be referenced")

	# Connect victory listener
	var victory_received: Dictionary = {"fired": false, "stars": 0}
	GameManager.level_victory_triggered.connect(func(res):
		victory_received["fired"] = true
		victory_received["stars"] = res.get("stars", 0)
	)

	# Trigger gate entry
	gate.gate_entered.emit()

	assert(game._is_cinematic_playing, "Cinematic must be active immediately after gate entry")
	assert(GameManager.current_state == GameManager.State.PLAYING, "Game state must remain PLAYING during cinematic")
	assert(game.player.is_in_cinematic, "Player must enter cinematic mode")
	assert(game.player.is_invulnerable, "Player must be invulnerable during cinematic")

	# Await cinematic completion
	await game.breakthrough_completed

	assert(not game._is_cinematic_playing, "Cinematic flag must be cleared upon completion")
	assert(GameManager.current_state == GameManager.State.VICTORY, "State must transition to VICTORY after cinematic")
	assert(victory_received["fired"], "Victory signal must be emitted after cinematic")
	assert(victory_received["stars"] >= 1, "Must award at least 1 star for reaching gate")

	# Clean up
	get_tree().paused = false
	GameManager.current_state = GameManager.State.READY
	game.queue_free()
	await get_tree().process_frame
	print("✓ Test 2: Full 5-phase timeline execution and victory handoff verified")


## Test 3: Ceiling extraction (gravity inverted).
func _test_ceiling_breakthrough_inversion() -> void:
	print("Running Test 3: Ceiling extraction with inverted gravity...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = preload("res://resources/levels/world_1/level_01.tres")

	var game_scene := preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	game.cinematic_duration_multiplier = 0.05

	# Invert player to ceiling
	game.player.gravity_direction = -1
	game.player.up_direction = Vector2.DOWN
	game.player.global_position = Vector2(220, 64)

	GameManager.score = 800
	game._process(0.016)

	var gate: ExtractionGate = game._spawned_gate
	gate.gate_entered.emit()

	assert(game._is_cinematic_playing, "Cinematic must activate on ceiling extraction")
	await game.breakthrough_completed

	assert(GameManager.current_state == GameManager.State.VICTORY, "Ceiling extraction must achieve VICTORY")

	get_tree().paused = false
	GameManager.current_state = GameManager.State.READY
	game.queue_free()
	await get_tree().process_frame
	print("✓ Test 3: Ceiling extraction with inverted gravity verified cleanly")


## Test 4: Invulnerability and input lock during breakthrough.
func _test_invulnerability_and_input_lock() -> void:
	print("Running Test 4: Invulnerability and input lock during breakthrough...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = preload("res://resources/levels/world_1/level_01.tres")

	var game_scene := preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	game.cinematic_duration_multiplier = 0.05
	GameManager.score = 800
	game._process(0.016)

	var gate: ExtractionGate = game._spawned_gate
	gate.gate_entered.emit()

	# Attempt to kill player during cinematic
	game.player.die()
	assert(game.player.is_alive, "Player must NOT die during cinematic breakthrough")
	assert(GameManager.current_state != GameManager.State.GAME_OVER, "Game over must NOT trigger during breakthrough")

	# Attempt to phase flip during cinematic
	var orig_phase: int = PhaseManager.current_phase
	var fake_event := InputEventAction.new()
	fake_event.action = "phase_flip"
	fake_event.pressed = true
	game.player._input(fake_event)
	assert(PhaseManager.current_phase == orig_phase, "Phase must NOT flip during cinematic")

	await game.breakthrough_completed

	get_tree().paused = false
	GameManager.current_state = GameManager.State.READY
	game.queue_free()
	await get_tree().process_frame
	print("✓ Test 4: Invulnerability and input lock verified")


## Test 5: Single-trigger invariant and duplicate prevention.
func _test_single_trigger_and_duplicate_prevention() -> void:
	print("Running Test 5: Single-trigger invariant and duplicate prevention...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = preload("res://resources/levels/world_1/level_01.tres")

	var game_scene := preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	game.cinematic_duration_multiplier = 0.05
	GameManager.score = 800
	game._process(0.016)

	var gate: ExtractionGate = game._spawned_gate

	var tracker := {"count": 0}
	var victory_cb := func(_res): tracker["count"] += 1
	GameManager.level_victory_triggered.connect(victory_cb)

	# Rapid duplicate entries
	gate.gate_entered.emit()
	gate.gate_entered.emit()
	gate.gate_entered.emit()

	await game.breakthrough_completed

	# Attempt another entry post-completion
	gate.gate_entered.emit()

	assert(tracker["count"] == 1, "Level victory must trigger exactly ONCE, got %d" % tracker["count"])
	GameManager.level_victory_triggered.disconnect(victory_cb)

	get_tree().paused = false
	GameManager.current_state = GameManager.State.READY
	game.queue_free()
	await get_tree().process_frame
	print("✓ Test 5: Single-trigger invariant verified")


## Test 6: Equipped skin preservation during breakthrough.
func _test_equipped_skin_preservation_during_breakthrough() -> void:
	print("Running Test 6: Equipped skin preservation during breakthrough...")

	# Equip a distinct unlocked skin (e.g. 'default' or 'reactor' if unlocked)
	ProgressionManager.equip_skin("default")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = preload("res://resources/levels/world_1/level_01.tres")

	var game_scene := preload("res://scenes/game/game.tscn")
	var game: Node2D = game_scene.instantiate()
	add_child(game)

	game.cinematic_duration_multiplier = 0.05
	GameManager.score = 800
	game._process(0.016)

	var gate: ExtractionGate = game._spawned_gate
	gate.gate_entered.emit()

	assert(game.player.current_skin_id == "default", "Player skin must remain equipped during breakthrough")
	var col_shape: CollisionShape2D = game.player.get_node("CollisionShape2D")
	assert(col_shape.shape.size == Vector2(24, 48), "Collision dimensions invariant (24x48)")

	await game.breakthrough_completed

	assert(game.player.current_skin_id == "default", "Player skin must remain equipped after breakthrough")

	get_tree().paused = false
	GameManager.current_state = GameManager.State.READY
	game.queue_free()
	await get_tree().process_frame
	print("✓ Test 6: Equipped skin preservation and physics invariant verified")
