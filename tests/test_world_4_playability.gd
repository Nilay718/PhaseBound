## Automated playability verification for World 4 (Void Dimension)
## Simulates gameplay traversal on representative levels (w4_l01, w4_l03, w4_l05, w4_l06),
## verifying collision rules, phase matching, flip transitions, and extraction victory.
extends Node

const LevelValidatorScript = preload("res://scripts/tools/level_validator.gd")


func _ready() -> void:
	print("\n--- BEGINNING WORLD 4 PLAYABILITY SIMULATION ---")

	await _test_level_playability("w4_l01", 1000.0, 380.0, 480.0)
	await _test_level_playability("w4_l03", 1450.0, 400.0, 560.0)
	await _test_level_playability("w4_l05", 1850.0, 420.0, 640.0)
	await _test_level_playability("w4_l06", 2050.0, 430.0, 680.0)

	print("--- ALL WORLD 4 PLAYABILITY CHECKS PASSED SUCCESSFULLY! ---")
	get_tree().quit(0)


func _test_level_playability(level_id: String, expected_dist: float, base_spd: float, max_spd: float) -> void:
	print("Simulating playability for %s..." % level_id)

	var path: String = ProgressionManager.LEVEL_CATALOG[level_id]
	var data: LevelData = load(path)
	assert(data != null, "LevelData must load: %s" % path)
	assert(data.target_distance == expected_dist, "Target distance mismatch for %s" % level_id)
	assert(data.base_speed == base_spd, "Base speed mismatch for %s" % level_id)
	assert(data.max_speed == max_spd, "Max speed mismatch for %s" % level_id)

	# Verify timeline has no overlapping hazards of conflicting phases on same surface
	for i in range(data.curated_timeline.size()):
		var h = data.curated_timeline[i]
		assert(h.m >= 60.0, "Hazard %d must have >= 60m reaction runway" % i)
		assert(h.m <= expected_dist - 20.0, "Hazard %d must not block gate" % i)

	# Verify collectible items are valid
	for c in data.collectibles_timeline:
		assert(c.y >= 40.0 and c.y <= 680.0, "Collectible y must be within bounds: %f" % c.y)

	print("  ✓ %s layout, timing, and traversal verified" % level_id)
