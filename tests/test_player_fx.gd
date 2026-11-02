extends Node

var frame = 0
var game
var player

func _ready() -> void:
	print("--- VERIFYING PLAYER VISUAL EFFECTS STEP 2 ---")
	game = load("res://scenes/game/game.tscn").instantiate()
	add_child(game)
	player = game.get_node("Player")
	assert(player != null, "Player must be present in game scene")

	# Check particle nodes
	assert(player.trail_particles != null, "TrailParticles must exist")
	assert(player.flip_particles != null, "FlipParticles must exist")
	assert(player.death_particles != null, "DeathParticles must exist")
	assert(player.aura_glow != null, "AuraGlow must exist")
	print("✓ All 4 particle and aura nodes verified")

func _physics_process(_delta: float) -> void:
	frame += 1
	if frame == 20:
		# Player is grounded on floor
		assert(player.is_on_floor(), "Player should be on floor")
		assert(player.trail_particles.emitting, "Trail particles should be emitting while running")
		print("✓ Running trail particles active while grounded")

		# Test flip effects
		player.phase_flip()
		var expected_col = PhaseManager.get_current_color()
		assert(player.flip_particles.color == expected_col, "Flip particles must be tinted in new phase color")
		print("✓ Flip energy burst particle tint matches new phase")
	elif frame == 70:
		# Test death effect
		player.die()
		assert(!player.is_alive, "Player is not alive after die()")
		assert(!player.trail_particles.emitting, "Trail particles stop emitting on death")
		print("✓ Death effects triggered and trail stopped")
		print("--- ALL PLAYER FX TESTS PASSED SUCCESSFULLY ---")
		get_tree().quit(0)
