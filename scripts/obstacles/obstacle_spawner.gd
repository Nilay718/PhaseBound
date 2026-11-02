## Spawns obstacles and collectibles in curated pattern chunks for Endless Mode,
## or deterministic timelines for Campaign Mode.
extends Node


## Preloaded obstacle and collectible scenes.
var obstacle_scene: PackedScene = preload("res://scenes/obstacles/obstacle.tscn")
var energy_shard_scene: PackedScene = preload("res://scenes/collectibles/energy_shard.tscn")
var phase_core_scene: PackedScene = preload("res://scenes/collectibles/phase_core.tscn")
var shield_pickup_scene: PackedScene = preload("res://scenes/collectibles/shield_pickup.tscn")
var magnet_pickup_scene: PackedScene = preload("res://scenes/collectibles/magnet_pickup.tscn")
var chrono_pickup_scene: PackedScene = preload("res://scenes/collectibles/chrono_pickup.tscn")
var multiplier_pickup_scene: PackedScene = preload("res://scenes/collectibles/multiplier_pickup.tscn")

## Base spawn X coordinate (off-screen right).
const SPAWN_X: float = 1350.0

## Y center coordinates for floor and ceiling obstacles and collectibles.
const FLOOR_Y: float = 650.0
const CEILING_Y: float = 70.0
const SHARD_FLOOR_Y: float = 610.0
const SHARD_CEILING_Y: float = 110.0
const MID_AIR_Y: float = 360.0

## Endless Mode spawner state
var _spawn_cooldown: float = 0.0
var _startup_delay: float = 2.0
var patterns: Array = []
var advanced_patterns: Array = []

## Quantum Singularity safe corridor state (2.0s obstacle-free transition)
var _safe_corridor_timer: float = 0.0
const SAFE_CORRIDOR_DURATION: float = 2.0
signal safe_corridor_started
signal safe_corridor_ended

## Configurable rare Phase Core spawning in Endless Mode
@export var endless_core_spawn_chance: float = 0.08
@export var endless_core_min_distance: float = 500.0
var _last_endless_core_distance: float = 0.0
const ENDLESS_CORE_COOLDOWN_METERS: float = 750.0

## Configurable rare Shield power-up spawning in Endless Mode
@export var endless_shield_spawn_chance: float = 0.06
@export var endless_shield_min_distance: float = 400.0
var _last_endless_shield_distance: float = 0.0
const ENDLESS_SHIELD_COOLDOWN_METERS: float = 650.0

## Configurable rare Magnet power-up spawning in Endless Mode
@export var endless_magnet_spawn_chance: float = 0.06
@export var endless_magnet_min_distance: float = 350.0
var _last_endless_magnet_distance: float = 0.0
const ENDLESS_MAGNET_COOLDOWN_METERS: float = 600.0

## Configurable rare Chrono Slow power-up spawning in Endless Mode
@export var endless_chrono_spawn_chance: float = 0.06
@export var endless_chrono_min_distance: float = 450.0
var _last_endless_chrono_distance: float = 0.0
const ENDLESS_CHRONO_COOLDOWN_METERS: float = 650.0

## Configurable rare Score Multiplier power-up spawning in Endless Mode
@export var endless_multiplier_spawn_chance: float = 0.06
@export var endless_multiplier_min_distance: float = 500.0
var _last_endless_multiplier_distance: float = 0.0
const ENDLESS_MULTIPLIER_COOLDOWN_METERS: float = 650.0

## Campaign Mode deterministic timeline state
var _timeline: Array[Dictionary] = []
var _timeline_index: int = 0
var _collectibles_timeline: Array[Dictionary] = []
var _collectibles_index: int = 0


func _ready() -> void:
	_init_pattern_library()
	_init_advanced_patterns()

	if EnvironmentManager and not EnvironmentManager.quantum_singularity_entered.is_connected(_on_quantum_singularity_entered):
		EnvironmentManager.quantum_singularity_entered.connect(_on_quantum_singularity_entered)

	if GameManager.current_mode == GameManager.GameMode.CAMPAIGN and GameManager.current_level_data:
		_load_level_timeline(GameManager.current_level_data)


func _process(delta: float) -> void:
	if not GameManager.is_playing:
		return

	if GameManager.current_mode == GameManager.GameMode.CAMPAIGN:
		_process_campaign_spawner(delta)
	else:
		_process_endless_spawner(delta)


## Endless Mode: Random solvable pattern generator with speed-scaling cooldown.
func _process_endless_spawner(delta: float) -> void:
	if _startup_delay > 0.0:
		_startup_delay -= delta
		return

	# Quantum Singularity safe corridor suppresses newly spawned lethal obstacles
	if _safe_corridor_timer > 0.0:
		_safe_corridor_timer -= delta
		if _safe_corridor_timer <= 0.0:
			safe_corridor_ended.emit()
		return

	_spawn_cooldown -= delta
	if _spawn_cooldown <= 0.0:
		_spawn_random_pattern()


## Campaign Mode: Deterministic hazard and collectible playback based on player distance.
func _process_campaign_spawner(_delta: float) -> void:
	var current_distance: float = float(GameManager.score)

	# Process hazards
	while _timeline_index < _timeline.size():
		var next_event: Dictionary = _timeline[_timeline_index]
		if current_distance >= next_event.get("m", 0.0):
			_spawn_curated_hazard(next_event)
			_timeline_index += 1
		else:
			break

	# Process collectibles
	while _collectibles_index < _collectibles_timeline.size():
		var next_col: Dictionary = _collectibles_timeline[_collectibles_index]
		if current_distance >= next_col.get("m", 0.0):
			_spawn_curated_collectible(next_col)
			_collectibles_index += 1
		else:
			break


func _load_level_timeline(level_data: LevelData) -> void:
	_timeline = level_data.curated_timeline.duplicate()
	_timeline_index = 0
	_collectibles_timeline = level_data.collectibles_timeline.duplicate()
	_collectibles_index = 0


func _spawn_curated_hazard(event: Dictionary) -> void:
	var obstacle: Area2D = obstacle_scene.instantiate()
	var on_ceiling: bool = (event.get("surface", "floor") == "ceiling")

	obstacle.position = Vector2(
		SPAWN_X,
		CEILING_Y if on_ceiling else FLOOR_Y
	)
	obstacle.scale.y = -1.0 if on_ceiling else 1.0

	var hazard_phase: int = event.get("phase", PhaseManager.Phase.BLUE)
	var pulse_interval: float = float(event.get("pulse_interval", 0.0))
	var pulse_offset: float = float(event.get("pulse_offset", 0.0))
	var pulse_warning: float = float(event.get("pulse_warning", 0.6))
	var is_cloaked: bool = bool(event.get("cloaked", false))
	var reveal_dist: float = float(event.get("reveal_distance", 560.0))

	var is_void_shift: bool = bool(event.get("void_shift", false))
	var void_warn_dist: float = float(event.get("void_warning_dist", 680.0))
	var void_shift_dist: float = float(event.get("void_shift_dist", 480.0))

	obstacle.setup(
		hazard_phase,
		pulse_interval,
		pulse_offset,
		pulse_warning,
		is_cloaked,
		reveal_dist,
		is_void_shift,
		void_warn_dist,
		void_shift_dist
	)
	get_parent().add_child(obstacle)


func _spawn_curated_collectible(event: Dictionary) -> void:
	var col_type: String = event.get("type", "shard")
	var parent_node: Node = get_parent()

	if col_type == "core":
		var core: PhaseCore = phase_core_scene.instantiate()
		core.position = Vector2(SPAWN_X, event.get("y", MID_AIR_Y))
		core.setup(event.get("id", "core_" + str(int(event.get("m", 0)))))
		parent_node.add_child(core)
	elif col_type == "shield":
		var shield: ShieldPickup = shield_pickup_scene.instantiate()
		shield.position = Vector2(SPAWN_X, event.get("y", MID_AIR_Y))
		shield.setup(event.get("duration", 20.0))
		parent_node.add_child(shield)
	elif col_type == "magnet":
		var magnet: MagnetPickup = magnet_pickup_scene.instantiate()
		magnet.position = Vector2(SPAWN_X, event.get("y", MID_AIR_Y))
		magnet.setup(event.get("duration", 10.0))
		parent_node.add_child(magnet)
	elif col_type == "chrono":
		var chrono: ChronoPickup = chrono_pickup_scene.instantiate()
		chrono.position = Vector2(SPAWN_X, event.get("y", MID_AIR_Y))
		chrono.setup(event.get("duration", 6.0))
		parent_node.add_child(chrono)
	elif col_type == "multiplier":
		var mult: MultiplierPickup = multiplier_pickup_scene.instantiate()
		mult.position = Vector2(SPAWN_X, event.get("y", MID_AIR_Y))
		mult.setup(event.get("duration", 8.0))
		parent_node.add_child(mult)
	else:
		var shard: EnergyShard = energy_shard_scene.instantiate()
		shard.position = Vector2(SPAWN_X, event.get("y", SHARD_FLOOR_Y))
		shard.setup(event.get("phase", PhaseManager.Phase.BLUE), event.get("value", 1))
		parent_node.add_child(shard)


## Builds the curated catalog of solvable challenge chunks and shard lines for Endless Mode.
func _init_pattern_library() -> void:
	patterns = [
		# Pattern 0: Single Floor Hazard (Blue - flip up)
		{
			"duration": 2.2,
			"obstacles": [
				{ "x": 0.0, "surface": "floor", "phase": PhaseManager.Phase.BLUE }
			],
			"shards": [
				{ "x": -80.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 160.0, "y": 420.0, "phase": PhaseManager.Phase.BLUE },
				{ "x": 300.0, "y": SHARD_CEILING_Y, "phase": PhaseManager.Phase.MAGENTA }
			]
		},
		# Pattern 1: Single Ceiling Hazard (Magenta - flip down)
		{
			"duration": 2.2,
			"obstacles": [
				{ "x": 0.0, "surface": "ceiling", "phase": PhaseManager.Phase.MAGENTA }
			],
			"shards": [
				{ "x": -80.0, "y": SHARD_CEILING_Y, "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 160.0, "y": 300.0, "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 300.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.BLUE }
			]
		},
		# Pattern 2: Floor Ghost Pass (Magenta on floor - safe to run through)
		{
			"duration": 2.0,
			"obstacles": [
				{ "x": 0.0, "surface": "floor", "phase": PhaseManager.Phase.MAGENTA }
			],
			"shards": [
				{ "x": 0.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 120.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.BLUE }
			]
		},
		# Pattern 3: Ceiling Ghost Pass (Blue on ceiling - safe to run through)
		{
			"duration": 2.0,
			"obstacles": [
				{ "x": 0.0, "surface": "ceiling", "phase": PhaseManager.Phase.BLUE }
			],
			"shards": [
				{ "x": 0.0, "y": SHARD_CEILING_Y, "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 120.0, "y": SHARD_CEILING_Y, "phase": PhaseManager.Phase.MAGENTA }
			]
		},
		# Pattern 4: Alternating Flip (Floor Blue -> Ceiling Magenta)
		{
			"duration": 3.8,
			"obstacles": [
				{ "x": 0.0, "surface": "floor", "phase": PhaseManager.Phase.BLUE },
				{ "x": 640.0, "surface": "ceiling", "phase": PhaseManager.Phase.MAGENTA }
			],
			"shards": [
				{ "x": 320.0, "y": SHARD_CEILING_Y, "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 800.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.BLUE }
			]
		},
		# Pattern 5: Dual Gate (Stay on Floor: Magenta ghost floor + Magenta solid ceiling)
		{
			"duration": 2.5,
			"obstacles": [
				{ "x": 0.0, "surface": "floor", "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 0.0, "surface": "ceiling", "phase": PhaseManager.Phase.MAGENTA }
			],
			"shards": [
				{ "x": -40.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 40.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.BLUE }
			]
		},
		# Pattern 6: Dual Gate (Flip to Ceiling: Blue solid floor + Blue ghost ceiling)
		{
			"duration": 2.5,
			"obstacles": [
				{ "x": 0.0, "surface": "floor", "phase": PhaseManager.Phase.BLUE },
				{ "x": 0.0, "surface": "ceiling", "phase": PhaseManager.Phase.BLUE }
			],
			"shards": [
				{ "x": -40.0, "y": SHARD_CEILING_Y, "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 40.0, "y": SHARD_CEILING_Y, "phase": PhaseManager.Phase.MAGENTA }
			]
		},
		# Pattern 7: Triple Slalom (Floor Blue -> Ceiling Magenta -> Floor Blue)
		{
			"duration": 5.2,
			"obstacles": [
				{ "x": 0.0, "surface": "floor", "phase": PhaseManager.Phase.BLUE },
				{ "x": 640.0, "surface": "ceiling", "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 1280.0, "surface": "floor", "phase": PhaseManager.Phase.BLUE }
			],
			"shards": [
				{ "x": 320.0, "y": SHARD_CEILING_Y, "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 960.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.BLUE }
			]
		}
	]


## Initializes the curated advanced pattern catalog unlocked in Cycle 2 and beyond.
## Reuses existing hazard mechanics (pulsing gates, cloaked sentries, quad slaloms, dual gates).
## Features intentional risk-reward shard trails while preserving reaction time (>= 560px spacing) and fairness.
func _init_advanced_patterns() -> void:
	advanced_patterns = [
		# Advanced Pattern 0: Pulsing Reactor Gate Slalom (World 2 style)
		{
			"duration": 4.6,
			"obstacles": [
				{ "x": 0.0, "surface": "floor", "phase": PhaseManager.Phase.BLUE, "pulse_interval": 2.4, "pulse_offset": 0.0, "pulse_warning": 0.6 },
				{ "x": 640.0, "surface": "ceiling", "phase": PhaseManager.Phase.MAGENTA, "pulse_interval": 2.4, "pulse_offset": 1.2, "pulse_warning": 0.6 }
			],
			"shards": [
				{ "x": 180.0, "y": 460.0, "phase": PhaseManager.Phase.BLUE },
				{ "x": 320.0, "y": MID_AIR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 460.0, "y": 260.0, "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 800.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.MAGENTA }
			]
		},
		# Advanced Pattern 1: Cloaked Relic Sentry Slalom (World 3 style)
		{
			"duration": 4.0,
			"obstacles": [
				{ "x": 0.0, "surface": "floor", "phase": PhaseManager.Phase.BLUE, "cloaked": true, "reveal_distance": 560.0 },
				{ "x": 640.0, "surface": "ceiling", "phase": PhaseManager.Phase.MAGENTA }
			],
			"shards": [
				{ "x": -40.0, "y": SHARD_CEILING_Y, "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 160.0, "y": SHARD_CEILING_Y, "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 420.0, "y": MID_AIR_Y, "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 750.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.BLUE }
			]
		},
		# Advanced Pattern 2: Quad Rhythm Slalom (Continuous Stride)
		{
			"duration": 6.4,
			"obstacles": [
				{ "x": 0.0, "surface": "floor", "phase": PhaseManager.Phase.BLUE },
				{ "x": 600.0, "surface": "ceiling", "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 1200.0, "surface": "floor", "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 1800.0, "surface": "ceiling", "phase": PhaseManager.Phase.BLUE }
			],
			"shards": [
				{ "x": 300.0, "y": MID_AIR_Y, "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 900.0, "y": MID_AIR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 1500.0, "y": MID_AIR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 2100.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.MAGENTA }
			]
		},
		# Advanced Pattern 3: Alternating Pulsing Dual Barrier
		{
			"duration": 3.8,
			"obstacles": [
				{ "x": 0.0, "surface": "floor", "phase": PhaseManager.Phase.MAGENTA, "pulse_interval": 2.2, "pulse_offset": 0.0, "pulse_warning": 0.6 },
				{ "x": 0.0, "surface": "ceiling", "phase": PhaseManager.Phase.MAGENTA, "pulse_interval": 2.2, "pulse_offset": 1.1, "pulse_warning": 0.6 },
				{ "x": 680.0, "surface": "floor", "phase": PhaseManager.Phase.BLUE }
			],
			"shards": [
				{ "x": -60.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 60.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 340.0, "y": MID_AIR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 680.0, "y": SHARD_CEILING_Y, "phase": PhaseManager.Phase.MAGENTA }
			]
		},
		# Advanced Pattern 4: Inverted Cloaked Vault (Ceiling Ambush)
		{
			"duration": 4.2,
			"obstacles": [
				{ "x": 0.0, "surface": "ceiling", "phase": PhaseManager.Phase.MAGENTA, "cloaked": true, "reveal_distance": 560.0 },
				{ "x": 640.0, "surface": "floor", "phase": PhaseManager.Phase.BLUE, "pulse_interval": 2.4, "pulse_offset": 0.0, "pulse_warning": 0.6 }
			],
			"shards": [
				{ "x": -40.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 160.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 360.0, "y": MID_AIR_Y, "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 760.0, "y": SHARD_CEILING_Y, "phase": PhaseManager.Phase.MAGENTA }
			]
		},
		# Advanced Pattern 5: Double Relic Rhythm Gauntlet
		{
			"duration": 4.4,
			"obstacles": [
				{ "x": 0.0, "surface": "floor", "phase": PhaseManager.Phase.BLUE, "cloaked": true, "reveal_distance": 560.0 },
				{ "x": 640.0, "surface": "ceiling", "phase": PhaseManager.Phase.MAGENTA, "cloaked": true, "reveal_distance": 560.0 }
			],
			"shards": [
				{ "x": 200.0, "y": 260.0, "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 320.0, "y": MID_AIR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 440.0, "y": 460.0, "phase": PhaseManager.Phase.BLUE },
				{ "x": 800.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.MAGENTA }
			]
		},
		# Advanced Pattern 6: Staggered Tri-Pulse Gauntlet
		{
			"duration": 5.4,
			"obstacles": [
				{ "x": 0.0, "surface": "floor", "phase": PhaseManager.Phase.BLUE, "pulse_interval": 2.5, "pulse_offset": 0.0, "pulse_warning": 0.6 },
				{ "x": 640.0, "surface": "ceiling", "phase": PhaseManager.Phase.MAGENTA, "pulse_interval": 2.5, "pulse_offset": 1.25, "pulse_warning": 0.6 },
				{ "x": 1280.0, "surface": "floor", "phase": PhaseManager.Phase.BLUE, "pulse_interval": 2.5, "pulse_offset": 0.0, "pulse_warning": 0.6 }
			],
			"shards": [
				{ "x": 320.0, "y": SHARD_CEILING_Y, "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 640.0, "y": MID_AIR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 960.0, "y": SHARD_FLOOR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 1400.0, "y": SHARD_CEILING_Y, "phase": PhaseManager.Phase.MAGENTA }
			]
		},
		# Advanced Pattern 7: Synchronized Ghost Tunnel
		{
			"duration": 4.2,
			"obstacles": [
				{ "x": 0.0, "surface": "floor", "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 0.0, "surface": "ceiling", "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 640.0, "surface": "floor", "phase": PhaseManager.Phase.BLUE },
				{ "x": 640.0, "surface": "ceiling", "phase": PhaseManager.Phase.BLUE }
			],
			"shards": [
				{ "x": 0.0, "y": MID_AIR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 220.0, "y": MID_AIR_Y, "phase": PhaseManager.Phase.BLUE },
				{ "x": 440.0, "y": MID_AIR_Y, "phase": PhaseManager.Phase.MAGENTA },
				{ "x": 640.0, "y": MID_AIR_Y, "phase": PhaseManager.Phase.MAGENTA }
			]
		}
	]


## Spawns a randomly chosen pattern from the library (Endless Mode).
## In Cycle 1, strictly uses baseline patterns to guarantee existing gameplay invariance.
## In Cycle 2+, heavily emphasizes advanced hazard combinations (75% advanced) with risk-reward shard placement.
func _spawn_random_pattern() -> void:
	var current_cycle: int = GameManager.get_current_cycle() if GameManager else 1
	var pattern: Dictionary = {}

	if current_cycle >= 2 and not advanced_patterns.is_empty():
		if randf() < 0.75:
			pattern = advanced_patterns[randi() % advanced_patterns.size()]
		else:
			pattern = patterns[randi() % patterns.size()]
	else:
		if patterns.is_empty():
			return
		pattern = patterns[randi() % patterns.size()]
	var parent_node: Node = get_parent()

	# Spawn obstacles
	for item in pattern["obstacles"]:
		var obstacle: Area2D = obstacle_scene.instantiate()
		var on_ceiling: bool = (item["surface"] == "ceiling")

		obstacle.position = Vector2(
			SPAWN_X + item["x"],
			CEILING_Y if on_ceiling else FLOOR_Y
		)
		obstacle.scale.y = -1.0 if on_ceiling else 1.0

		var p_pulse_interval: float = float(item.get("pulse_interval", 0.0))
		var p_pulse_offset: float = float(item.get("pulse_offset", 0.0))
		var p_pulse_warning: float = float(item.get("pulse_warning", 0.6))
		var p_cloaked: bool = bool(item.get("cloaked", false))
		var p_reveal_dist: float = float(item.get("reveal_distance", 560.0))

		obstacle.setup(item["phase"], p_pulse_interval, p_pulse_offset, p_pulse_warning, p_cloaked, p_reveal_dist)
		parent_node.add_child(obstacle)

	# Spawn associated shards
	if pattern.has("shards"):
		for shard_item in pattern["shards"]:
			var shard: EnergyShard = energy_shard_scene.instantiate()
			shard.position = Vector2(
				SPAWN_X + shard_item["x"],
				shard_item["y"]
			)
			shard.setup(shard_item["phase"])
			parent_node.add_child(shard)

	# Configurable rare Phase Core spawn in Endless Mode
	if GameManager.score >= endless_core_min_distance:
		var dist_since_last: float = float(GameManager.score) - _last_endless_core_distance
		if dist_since_last >= ENDLESS_CORE_COOLDOWN_METERS and randf() < endless_core_spawn_chance:
			_spawn_endless_phase_core()

	# Configurable rare Shield power-up spawn in Endless Mode
	if GameManager.score >= endless_shield_min_distance:
		var dist_since_last_shield: float = float(GameManager.score) - _last_endless_shield_distance
		if dist_since_last_shield >= ENDLESS_SHIELD_COOLDOWN_METERS and randf() < endless_shield_spawn_chance:
			_spawn_endless_shield()

	# Configurable rare Magnet power-up spawn in Endless Mode
	if GameManager.score >= endless_magnet_min_distance:
		var dist_since_last_magnet: float = float(GameManager.score) - _last_endless_magnet_distance
		if dist_since_last_magnet >= ENDLESS_MAGNET_COOLDOWN_METERS and randf() < endless_magnet_spawn_chance:
			_spawn_endless_magnet()

	# Configurable rare Chrono Slow power-up spawn in Endless Mode
	if GameManager.score >= endless_chrono_min_distance:
		var dist_since_last_chrono: float = float(GameManager.score) - _last_endless_chrono_distance
		if dist_since_last_chrono >= ENDLESS_CHRONO_COOLDOWN_METERS and randf() < endless_chrono_spawn_chance:
			_spawn_endless_chrono()

	# Configurable rare Score Multiplier power-up spawn in Endless Mode
	if GameManager.score >= endless_multiplier_min_distance:
		var dist_since_last_mult: float = float(GameManager.score) - _last_endless_multiplier_distance
		if dist_since_last_mult >= ENDLESS_MULTIPLIER_COOLDOWN_METERS and randf() < endless_multiplier_spawn_chance:
			_spawn_endless_multiplier()

	var speed_factor: float = GameManager.base_speed / GameManager.game_speed
	var cycle_pacing_mult: float = 0.88 if current_cycle >= 2 else 1.0
	_spawn_cooldown = pattern["duration"] * speed_factor * cycle_pacing_mult


## Spawns a rare Phase Core during Endless Mode.
func _spawn_endless_phase_core() -> void:
	var core: PhaseCore = phase_core_scene.instantiate()
	core.position = Vector2(SPAWN_X + 200.0, MID_AIR_Y)
	core.setup("endless_core_" + str(Time.get_ticks_msec()))
	_last_endless_core_distance = float(GameManager.score)
	get_parent().add_child(core)


## Spawns a rare Shield power-up during Endless Mode.
func _spawn_endless_shield() -> void:
	var shield: ShieldPickup = shield_pickup_scene.instantiate()
	shield.position = Vector2(SPAWN_X + 250.0, MID_AIR_Y)
	_last_endless_shield_distance = float(GameManager.score)
	get_parent().add_child(shield)


## Spawns a rare Magnet power-up during Endless Mode.
func _spawn_endless_magnet() -> void:
	var magnet: MagnetPickup = magnet_pickup_scene.instantiate()
	magnet.position = Vector2(SPAWN_X + 250.0, MID_AIR_Y)
	_last_endless_magnet_distance = float(GameManager.score)
	get_parent().add_child(magnet)


## Spawns a rare Chrono Slow power-up during Endless Mode.
func _spawn_endless_chrono() -> void:
	var chrono: ChronoPickup = chrono_pickup_scene.instantiate()
	chrono.position = Vector2(SPAWN_X + 250.0, MID_AIR_Y)
	_last_endless_chrono_distance = float(GameManager.score)
	get_parent().add_child(chrono)


## Spawns a rare Score Multiplier power-up during Endless Mode.
func _spawn_endless_multiplier() -> void:
	var mult: MultiplierPickup = multiplier_pickup_scene.instantiate()
	mult.position = Vector2(SPAWN_X + 250.0, MID_AIR_Y)
	_last_endless_multiplier_distance = float(GameManager.score)
	get_parent().add_child(mult)


## Responds to Quantum Singularity boundary crossing by starting safe corridor and spawning celebratory shard trail.
func _on_quantum_singularity_entered(_new_cycle: int) -> void:
	if GameManager.current_mode == GameManager.GameMode.ENDLESS:
		trigger_safe_corridor(SAFE_CORRIDOR_DURATION)
		_spawn_singularity_shard_trail()


## Activates a temporary corridor where no new lethal obstacles spawn.
func trigger_safe_corridor(duration: float = SAFE_CORRIDOR_DURATION) -> void:
	_safe_corridor_timer = duration
	_spawn_cooldown = maxf(_spawn_cooldown, duration + 0.5)
	safe_corridor_started.emit()


## Spawns a celebratory rhythmic Energy Shard trail through the singularity corridor.
func _spawn_singularity_shard_trail() -> void:
	if not energy_shard_scene:
		return
	var parent_node: Node = get_parent()
	if not parent_node:
		return

	# Trail of 6 shards spaced evenly ahead, alternating phases
	var trail_count: int = 6
	var spacing: float = 120.0
	for i in range(trail_count):
		var shard: EnergyShard = energy_shard_scene.instantiate()
		var phase: PhaseManager.Phase = PhaseManager.Phase.BLUE if (i % 2 == 0) else PhaseManager.Phase.MAGENTA
		var y_pos: float = MID_AIR_Y + sin(float(i) * 0.8) * 120.0
		shard.position = Vector2(SPAWN_X + 150.0 + (float(i) * spacing), y_pos)
		shard.setup(phase)
		parent_node.add_child(shard)

