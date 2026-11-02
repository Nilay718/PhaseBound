extends Node


func _ready() -> void:
	print("--- VERIFYING OBSTACLE VISUAL POLISH STEP 3 ---")

	var obstacle_scene: PackedScene = load("res://scenes/obstacles/obstacle.tscn")
	assert(obstacle_scene != null, "Obstacle scene must exist")

	var obs: Area2D = obstacle_scene.instantiate()
	add_child(obs)

	# Test 1: Node Hierarchy
	assert(obs.visual != null, "Visual node must exist")
	assert(obs.inner_glow != null, "InnerGlow node must exist")
	assert(obs.outer_aura != null, "OuterAura node must exist")
	assert(obs.core_spine != null, "CoreSpine node must exist")
	assert(obs.base_glow != null, "BaseGlow node must exist")
	assert(obs.get_node("CollisionPolygon2D") != null, "CollisionPolygon2D must exist")
	print("✓ Test 1: Complete visual node hierarchy verified")

	# Test 2: Collision Geometry Preservation
	var col_poly: CollisionPolygon2D = obs.get_node("CollisionPolygon2D")
	var expected_poly: PackedVector2Array = PackedVector2Array([Vector2(0, -30), Vector2(16, 30), Vector2(-16, 30)])
	assert(col_poly.polygon == expected_poly, "Collision polygon vertices must be strictly preserved")
	print("✓ Test 2: Collision polygon strictly preserved: %s" % str(col_poly.polygon))

	# Test 3: Blue Phase Visual State
	PhaseManager.reset() # BLUE phase
	obs.setup(PhaseManager.Phase.BLUE)
	var blue_col = PhaseManager.phase_colors[PhaseManager.Phase.BLUE]
	assert(obs.visual.color == blue_col, "Active Blue obstacle must match Blue phase color")
	assert(obs.modulate.a == 1.0, "Active obstacle must be 100% opaque")
	print("✓ Test 3: Blue active obstacle opacity and color verified")

	# Test 4: Inactive Ghost State
	obs.setup(PhaseManager.Phase.MAGENTA)
	var magenta_col = PhaseManager.phase_colors[PhaseManager.Phase.MAGENTA]
	assert(obs.visual.color == magenta_col, "Magenta obstacle must match Magenta phase color")
	assert(obs.modulate.a <= 0.22, "Inactive obstacle must be translucent ghost (<= 22% alpha)")
	print("✓ Test 4: Inactive ghost obstacle translucency verified")

	# Test 5: Dynamic Phase Transition
	PhaseManager.toggle_phase() # now MAGENTA
	# Allow smooth tween to complete
	await get_tree().create_timer(0.16).timeout
	assert(obs.modulate.a >= 0.95, "Upon phase switch, matching obstacle becomes active (opaque)")
	print("✓ Test 5: Dynamic phase transition to active state verified")

	print("--- ALL OBSTACLE VISUAL TESTS PASSED SUCCESSFULLY ---")
	get_tree().quit(0)
