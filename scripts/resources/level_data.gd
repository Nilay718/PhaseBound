## Defines all parameters, objectives, and curated hazard sequences for a Campaign level.
class_name LevelData
extends Resource


@export var level_id: String = "w1_l01"
@export var world_id: int = 1
@export var level_number: int = 1
@export var title: String = "THE FRACTURE"
@export var subtitle: String = "Reach Conduit Alpha"

## Target distance in meters at which the Extraction Gate spawns
@export var target_distance: float = 500.0

## Speed bounds for this level in pixels per second
@export var base_speed: float = 340.0
@export var max_speed: float = 420.0

## Target completion time for 3-star rating
@export var par_time: float = 30.0

## Modular objectives list evaluated at level completion
@export var objectives: Array[LevelObjective] = []

## Curated hazard events: array of dictionaries:
## { "m": float, "surface": "floor"|"ceiling", "phase": PhaseManager.Phase }
@export var curated_timeline: Array[Dictionary] = []

## Curated collectible events: array of dictionaries:
## { "m": float, "y": float, "type": "shard"|"core", "phase": PhaseManager.Phase, "id": String }
@export var collectibles_timeline: Array[Dictionary] = []

