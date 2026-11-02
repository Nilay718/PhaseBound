## Main game controller.
## Initializes the run, coordinates boundaries, ambient lighting, and campaign extraction gates.
extends Node2D


@onready var ceiling_light: ColorRect = $Boundaries/Ceiling/EdgeGlow
@onready var ceiling_halo: ColorRect = $Boundaries/Ceiling/OuterHalo
@onready var floor_light: ColorRect = $Boundaries/Floor/EdgeGlow
@onready var floor_halo: ColorRect = $Boundaries/Floor/OuterHalo
@onready var player: CharacterBody2D = $Player

var extraction_gate_scene: PackedScene = preload("res://scenes/environment/extraction_gate.tscn")
var breakthrough_scene: PackedScene = preload("res://scenes/environment/gate_breakthrough.tscn")

var _glow_tween: Tween = null
var _gate_spawned: bool = false
var objective_tracker: ObjectiveTracker = null

## Cinematic gate breakthrough configuration.
var play_breakthrough_cinematic: bool = true
var cinematic_duration_multiplier: float = 1.0
var _is_cinematic_playing: bool = false
var _active_breakthrough: Node2D = null
var _spawned_gate: ExtractionGate = null

signal breakthrough_completed


func _ready() -> void:
	PhaseManager.reset()
	_gate_spawned = false
	_is_cinematic_playing = false

	# Accelerate cinematic in headless test environments to preserve snappy test execution
	if DisplayServer.get_name() == "headless":
		cinematic_duration_multiplier = 0.05
	else:
		cinematic_duration_multiplier = 1.0

	# Initialize Campaign objective tracker if in Campaign Mode
	if GameManager.current_mode == GameManager.GameMode.CAMPAIGN:
		objective_tracker = ObjectiveTracker.new()
		objective_tracker.name = "ObjectiveTracker"
		add_child(objective_tracker)

	GameManager.start_game()
	if PhaseManager and not PhaseManager.phase_changed.is_connected(_on_phase_changed):
		PhaseManager.phase_changed.connect(_on_phase_changed)
	if GameManager and GameManager.has_signal("cycle_updated") and not GameManager.cycle_updated.is_connected(_on_cycle_updated):
		GameManager.cycle_updated.connect(_on_cycle_updated)
	_update_boundary_glow(PhaseManager.current_phase, false)

	# Ensure background scenery and boundary visuals do not intercept mouse/touch input
	if has_node("Background"):
		_set_ignore_mouse(get_node("Background"))
	if has_node("Boundaries"):
		_set_ignore_mouse(get_node("Boundaries"))


## Recursively sets mouse_filter = IGNORE on all non-button visual controls.
func _set_ignore_mouse(node: Node) -> void:
	if not node:
		return
	if node is Control and not node is Button:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_set_ignore_mouse(child)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if _glow_tween and _glow_tween.is_valid():
			_glow_tween.kill()
		if _active_breakthrough and is_instance_valid(_active_breakthrough):
			_active_breakthrough.queue_free()


func _process(_delta: float) -> void:
	if GameManager.current_mode == GameManager.GameMode.CAMPAIGN and GameManager.current_level_data:
		if not _gate_spawned and GameManager.score >= GameManager.current_level_data.target_distance:
			_spawn_extraction_gate()


func _on_phase_changed(new_phase: int) -> void:
	_update_boundary_glow(new_phase, true)


## Spawns the physical finish-line portal in Campaign Mode.
func _spawn_extraction_gate() -> void:
	_gate_spawned = true
	var gate: ExtractionGate = extraction_gate_scene.instantiate()
	gate.position = Vector2(1350.0, 360.0)
	gate.gate_entered.connect(_on_extraction_gate_entered)
	_spawned_gate = gate
	add_child(gate)


func _on_extraction_gate_entered() -> void:
	if not GameManager.is_playing:
		return
	if _is_cinematic_playing:
		return

	var results: Dictionary = {}
	if objective_tracker and GameManager.current_level_data:
		results = objective_tracker.evaluate_objectives(GameManager.current_level_data, true)
	else:
		results = {
			"stars": 1,
			"time": 0.0,
			"flips": 0,
			"damage": 0,
			"completed_objectives": ["reach_gate"],
			"objective_statuses": []
		}

	var target_gate: ExtractionGate = _spawned_gate
	if not target_gate or not is_instance_valid(target_gate):
		for child in get_children():
			if child is ExtractionGate:
				target_gate = child
				break

	if play_breakthrough_cinematic and is_inside_tree() and target_gate and is_instance_valid(target_gate) and player and is_instance_valid(player):
		_is_cinematic_playing = true
		_play_gate_breakthrough(target_gate, results)
	else:
		GameManager.trigger_level_victory(results)


## Plays the cinematic gate breakthrough sequence.
func _play_gate_breakthrough(target_gate: ExtractionGate, results: Dictionary) -> void:
	var effect: Node2D = breakthrough_scene.instantiate()
	effect.duration_scale = cinematic_duration_multiplier
	_active_breakthrough = effect
	add_child(effect)

	effect.breakthrough_finished.connect(func():
		_is_cinematic_playing = false
		_active_breakthrough = null
		breakthrough_completed.emit()
	)

	effect.start_breakthrough(self, target_gate, player, results)


func _on_cycle_updated(_new_cycle: int) -> void:
	_update_boundary_glow(PhaseManager.current_phase, true)


## Smoothly updates boundary neon intensity and halos according to active phase.
func _update_boundary_glow(phase: int, animate: bool = true) -> void:
	var blue_color: Color = PhaseManager.phase_colors[PhaseManager.Phase.BLUE]
	var magenta_color: Color = PhaseManager.phase_colors[PhaseManager.Phase.MAGENTA]

	var is_overcharged: bool = (GameManager != null and GameManager.get_current_cycle() >= 2)
	var halo_base_active: float = 0.38 if is_overcharged else 0.22
	var halo_base_inactive: float = 0.10 if is_overcharged else 0.04

	var target_floor_light: Color
	var target_floor_halo: Color
	var target_ceiling_light: Color
	var target_ceiling_halo: Color

	if phase == PhaseManager.Phase.BLUE:
		target_floor_light = blue_color
		target_floor_halo = Color(blue_color.r, blue_color.g, blue_color.b, halo_base_active)
		target_ceiling_light = Color(magenta_color.r * 0.35, magenta_color.g * 0.35, magenta_color.b * 0.35, 0.7)
		target_ceiling_halo = Color(magenta_color.r, magenta_color.g, magenta_color.b, halo_base_inactive)
	else:
		target_floor_light = Color(blue_color.r * 0.35, blue_color.g * 0.35, blue_color.b * 0.35, 0.7)
		target_floor_halo = Color(blue_color.r, blue_color.g, blue_color.b, halo_base_inactive)
		target_ceiling_light = magenta_color
		target_ceiling_halo = Color(magenta_color.r, magenta_color.g, magenta_color.b, halo_base_active)

	if animate and is_inside_tree():
		if _glow_tween and _glow_tween.is_valid():
			_glow_tween.kill()
		_glow_tween = create_tween().set_parallel(true)
		_glow_tween.tween_property(floor_light, "color", target_floor_light, 0.2)
		_glow_tween.tween_property(floor_halo, "color", target_floor_halo, 0.2)
		_glow_tween.tween_property(ceiling_light, "color", target_ceiling_light, 0.2)
		_glow_tween.tween_property(ceiling_halo, "color", target_ceiling_halo, 0.2)
	else:
		floor_light.color = target_floor_light
		floor_halo.color = target_floor_halo
		ceiling_light.color = target_ceiling_light
		ceiling_halo.color = target_ceiling_halo
