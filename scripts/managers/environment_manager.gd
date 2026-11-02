## Central environment and world theming manager for PhaseBound.
## Autoload singleton — available globally as EnvironmentManager.
## Manages active world themes, palettes, visual configurations, and dynamic
## Endless Mode world progression transitions across Campaign and Endless modes.
extends Node


## Signal emitted whenever the active world theme changes (instant snap or after transition).
signal world_theme_changed(theme: WorldThemeData)

## Signal emitted when a dynamic world transition begins.
signal world_transition_started(from_world: int, to_world: int, duration: float)

## Signal emitted when a dynamic world transition finishes and the new world is fully active.
signal world_transition_completed(to_world: int)

## Signal emitted if an active transition is aborted (e.g. death, restart, menu exit).
signal transition_cancelled

## Signal emitted when crossing a 5000m cycle boundary into a new Quantum Singularity cycle.
signal quantum_singularity_entered(new_cycle: int)

## Signal emitted when cycle overcharge state activates (Cycle >= 2) or resets (Cycle 1).
signal cycle_overcharge_changed(is_overcharged: bool, cycle: int)

## Centralized distance constants for Endless Mode Quantum Singularity Cycle System.
const CYCLE_DISTANCE: float = 5000.0
const WORLD_INTERVAL: float = 1000.0
const WORLDS_PER_CYCLE: int = 5

## Centralized distance milestones (in meters) for Endless Mode world progression.
## Pacing: ~30-45s per world, reaching Core Chamber at ~2+ minutes of high-speed survival.
const ENDLESS_WORLD_MILESTONES: Array[Dictionary] = [
	{ "world_id": 1, "distance": 0.0, "name": "NEON CITY", "subtitle": "SECTOR 01 // METROPOLITAN GRID" },
	{ "world_id": 2, "distance": 1000.0, "name": "REACTOR ZONE", "subtitle": "SECTOR 02 // PLASMA CONDUITS & COOLING TOWERS" },
	{ "world_id": 3, "distance": 2000.0, "name": "THE LOST SECTOR", "subtitle": "SECTOR 03 // OVERGROWN RUINS & COLLAPSED CATHEDRALS" },
	{ "world_id": 4, "distance": 3000.0, "name": "VOID DIMENSION", "subtitle": "SECTOR 04 // SINGULARITY VORTEX & ZERO-G VOID" },
	{ "world_id": 5, "distance": 4000.0, "name": "CORE CHAMBER", "subtitle": "SECTOR 05 // MONUMENTAL PHASE ENGINE & QUANTUM CORE" },
]

## Registry of available world themes: world_id (int) -> WorldThemeData
var _themes: Dictionary = {}

## Currently active world ID and theme resource.
var current_world_id: int = 1
var current_theme: WorldThemeData = null

## Preloaded themes for established worlds.
var default_world_1_theme: WorldThemeData = preload("res://resources/themes/theme_world_1_neon_city.tres")
var world_2_theme: WorldThemeData = preload("res://resources/themes/theme_world_2_reactor_zone.tres")
var world_3_theme: WorldThemeData = preload("res://resources/themes/theme_world_3_lost_sector.tres")
var world_4_theme: WorldThemeData = preload("res://resources/themes/theme_world_4_void_dimension.tres")
var world_5_theme: WorldThemeData = preload("res://resources/themes/theme_world_5_core_chamber.tres")

## Transition state tracking
var is_transitioning: bool = false
var _transition_target_world: int = 1
var _last_triggered_world_index: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Register baseline themes across all 5 worlds
	register_theme(default_world_1_theme)
	register_theme(world_2_theme)
	register_theme(world_3_theme)
	register_theme(world_4_theme)
	register_theme(world_5_theme)

	# Initialize to World 1
	set_world(1)

	# Connect to GameManager run lifecycle signals
	GameManager.game_started.connect(_on_game_started)
	GameManager.game_over_triggered.connect(_on_game_over)
	GameManager.level_victory_triggered.connect(_on_level_victory)


func _process(_delta: float) -> void:
	# Only evaluate Endless progression when actively playing and unpaused
	if not GameManager or not GameManager.is_playing:
		return
	if get_tree().paused:
		return
	if GameManager.current_mode != GameManager.GameMode.ENDLESS:
		return
	if is_transitioning:
		return

	# Evaluate next threshold strictly in sequence using actual travelled distance (not earned score)
	var current_dist: float = GameManager.get_distance_travelled() if GameManager.has_method("get_distance_travelled") else float(GameManager.score)
	var next_idx: int = _last_triggered_world_index + 1
	var next_threshold: float = float(next_idx * 1000)
	if current_dist >= next_threshold:
		_last_triggered_world_index = next_idx
		var target_world: int = (next_idx % WORLDS_PER_CYCLE) + 1
		var target_cycle: int = int(next_idx / WORLDS_PER_CYCLE) + 1

		# Emit quantum singularity signal when crossing a 5000m cycle boundary
		if next_idx % WORLDS_PER_CYCLE == 0:
			quantum_singularity_entered.emit(target_cycle)
			cycle_overcharge_changed.emit(target_cycle >= 2, target_cycle)

		transition_to_world(target_world)


## Registers a WorldThemeData into the manager.
func register_theme(theme: WorldThemeData) -> void:
	if not theme:
		return
	_themes[theme.world_id] = theme


## Retrieves the theme for the specified world_id, falling back to World 1 if not found.
func get_theme(world_id: int) -> WorldThemeData:
	if _themes.has(world_id):
		return _themes[world_id]
	return default_world_1_theme


## Immediately sets the active world theme by world_id and emits world_theme_changed.
## Used for run start, campaign level selection, menu return, and standalone tests.
func set_world(world_id: int) -> void:
	cancel_active_transition()
	var target_theme: WorldThemeData = get_theme(world_id)
	current_world_id = target_theme.world_id
	current_theme = target_theme
	world_theme_changed.emit(current_theme)


## Initiates a smooth visual transition to the target world over duration seconds.
func transition_to_world(world_id: int, duration: float = 1.4) -> void:
	var target_theme: WorldThemeData = get_theme(world_id)
	if target_theme.world_id == current_world_id and not is_transitioning:
		return

	if is_transitioning:
		cancel_active_transition()

	is_transitioning = true
	_transition_target_world = target_theme.world_id
	world_transition_started.emit(current_world_id, target_theme.world_id, duration)


## Called by ParallaxSkyline when the visual transition tween successfully finishes.
func notify_transition_completed(completed_world_id: int) -> void:
	if not is_transitioning and current_world_id == completed_world_id:
		return

	is_transitioning = false
	current_world_id = completed_world_id
	current_theme = get_theme(completed_world_id)
	world_theme_changed.emit(current_theme)
	world_transition_completed.emit(completed_world_id)


## Aborts any active transition cleanly without leaving dangling timers or state.
func cancel_active_transition() -> void:
	if is_transitioning:
		is_transitioning = false
		transition_cancelled.emit()


## Convenience accessor for current theme.
func get_current_theme() -> WorldThemeData:
	if not current_theme:
		current_theme = get_theme(current_world_id)
	return current_theme


## Convenience accessor for current world ID.
func get_current_world_id() -> int:
	return current_world_id


## Returns the milestone configuration for a given distance, seamlessly mapping across all Quantum Singularity cycles.
func get_milestone_for_distance(distance: float) -> Dictionary:
	var idx: int = maxi(0, int(distance / WORLD_INTERVAL))
	var world_idx: int = idx % WORLDS_PER_CYCLE
	var cycle: int = get_cycle_for_distance(distance)
	var base_milestone: Dictionary = ENDLESS_WORLD_MILESTONES[world_idx]
	return {
		"world_id": base_milestone["world_id"],
		"cycle": cycle,
		"distance": float(idx * 1000),
		"name": base_milestone["name"],
		"subtitle": base_milestone["subtitle"]
	}


## Returns the distance of the next upcoming Endless milestone threshold in meters.
func get_next_milestone_distance() -> float:
	var next_idx: int = _last_triggered_world_index + 1
	return float(next_idx * 1000)


## Returns the Quantum Singularity cycle number for a given distance (starts at Cycle 1).
func get_cycle_for_distance(distance: float) -> int:
	return maxi(1, int(distance / CYCLE_DISTANCE) + 1)


## Returns the world ID (1-5) for a given distance across any cycle.
func get_world_for_distance(distance: float) -> int:
	var idx: int = maxi(0, int(distance / WORLD_INTERVAL))
	return (idx % WORLDS_PER_CYCLE) + 1


## Returns the official world name for a given world ID (1-5).
func get_world_name(world_id: int) -> String:
	var idx: int = clampi(world_id - 1, 0, WORLDS_PER_CYCLE - 1)
	return ENDLESS_WORLD_MILESTONES[idx]["name"]


## Returns the current cycle number based on active distance travelled.
func get_current_cycle() -> int:
	var cur_dist: float = GameManager.get_distance_travelled() if GameManager else 0.0
	return get_cycle_for_distance(cur_dist)


## Returns whether the current cycle is in Overcharged state (Cycle >= 2 in Endless Mode).
func is_cycle_overcharged() -> bool:
	if GameManager and GameManager.current_mode != GameManager.GameMode.ENDLESS:
		return false
	return get_current_cycle() >= 2


## Synchronizes world with current campaign level or defaults to World 1 for Endless runs.
func _on_game_started() -> void:
	cancel_active_transition()
	_last_triggered_world_index = 0
	cycle_overcharge_changed.emit(false, 1)

	if GameManager.current_mode == GameManager.GameMode.CAMPAIGN and GameManager.current_level_data:
		set_world(GameManager.current_level_data.world_id)
	else:
		set_world(1)


func _on_game_over() -> void:
	cancel_active_transition()


func _on_level_victory(_results: Dictionary) -> void:
	cancel_active_transition()


## Resets environment state, progression indices, and active transitions.
func reset() -> void:
	cancel_active_transition()
	_last_triggered_world_index = 0
	cycle_overcharge_changed.emit(false, 1)
	set_world(1)

