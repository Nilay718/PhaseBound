## Monitors runtime run metrics during Campaign Mode and evaluates star objectives.
class_name ObjectiveTracker
extends Node


var elapsed_time: float = 0.0
var flip_count: int = 0
var damage_taken: int = 0
var shards_collected: int = 0


func _ready() -> void:
	elapsed_time = 0.0
	flip_count = 0
	damage_taken = 0
	shards_collected = 0

	PhaseManager.phase_changed.connect(_on_phase_changed)
	if GameManager.has_signal("physical_shards_updated"):
		GameManager.physical_shards_updated.connect(_on_shards_updated)
	else:
		GameManager.shards_collected_updated.connect(_on_shards_updated)
	GameManager.player_damaged.connect(_on_player_damaged)
	if GameManager.has_signal("game_started"):
		GameManager.game_started.connect(_on_game_started)


func _on_game_started() -> void:
	elapsed_time = 0.0
	flip_count = 0
	damage_taken = 0
	shards_collected = 0


func _process(delta: float) -> void:
	if GameManager.is_playing:
		elapsed_time += delta


func _on_phase_changed(_new_phase: int) -> void:
	if GameManager.is_playing:
		flip_count += 1


func _on_shards_updated(total: int) -> void:
	shards_collected = total


func _on_player_damaged() -> void:
	if GameManager.is_playing:
		damage_taken += 1


## Directly records a hit / damage event.
func record_damage() -> void:
	damage_taken += 1



## Evaluates completed objectives against the provided LevelData configuration.
func evaluate_objectives(level_data: LevelData, reached_gate: bool) -> Dictionary:
	var completed_ids: Array = []
	var objective_statuses: Array = []
	var stars_earned: int = 0

	if not level_data or level_data.objectives.is_empty():
		if reached_gate:
			stars_earned = 1
			completed_ids.append("reach_gate")
		return {
			"stars": stars_earned,
			"time": elapsed_time,
			"flips": flip_count,
			"damage": damage_taken,
			"completed_objectives": completed_ids,
			"objective_statuses": objective_statuses
		}

	for obj in level_data.objectives:
		var achieved: bool = false

		match obj.type:
			LevelObjective.ObjectiveType.REACH_GATE:
				achieved = reached_gate

			LevelObjective.ObjectiveType.TIME_LIMIT:
				achieved = reached_gate and (elapsed_time <= obj.target_value)

			LevelObjective.ObjectiveType.MAX_FLIPS:
				achieved = reached_gate and (flip_count <= int(obj.target_value))

			LevelObjective.ObjectiveType.NO_DAMAGE:
				achieved = reached_gate and (damage_taken == 0)

			LevelObjective.ObjectiveType.COLLECT_SHARDS:
				achieved = reached_gate and (shards_collected >= int(obj.target_value))

			_:
				achieved = false

		if achieved:
			completed_ids.append(obj.id)
			stars_earned += 1

		objective_statuses.append({
			"id": obj.id,
			"description": obj.description,
			"star_index": obj.star_index,
			"achieved": achieved
		})

	# Ensure at least 1 star if gate reached, capped at 3
	if reached_gate and stars_earned == 0:
		stars_earned = 1
	stars_earned = clampi(stars_earned, 0, 3)

	return {
		"stars": stars_earned,
		"time": elapsed_time,
		"flips": flip_count,
		"damage": damage_taken,
		"completed_objectives": completed_ids,
		"objective_statuses": objective_statuses
	}
