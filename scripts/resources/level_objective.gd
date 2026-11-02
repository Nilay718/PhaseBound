## Defines a modular objective for Campaign Mode levels in PhaseBound.
class_name LevelObjective
extends Resource


enum ObjectiveType {
	REACH_GATE,         # Primary: Reach the Extraction Gate alive
	TIME_LIMIT,         # Complete run within target_value seconds
	MAX_FLIPS,          # Complete run with <= target_value gravity flips
	NO_DAMAGE,          # Complete run without taking damage (future-proofed)
	COLLECT_SHARDS,     # Collect at least target_value Energy Shards (Phase 8+)
	PHASE_CONSERVATION  # Special phase endurance challenge
}

@export var id: String = "reach_gate"
@export var description: String = "Reach the Extraction Gate"
@export var star_index: int = 1
@export var type: ObjectiveType = ObjectiveType.REACH_GATE
@export var target_value: float = 0.0
