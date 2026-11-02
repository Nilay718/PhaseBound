## A collectible Energy Shard attuned to either the Blue or Magenta dimension.
## Collectible only when the player's phase matches the shard's assigned phase.
## In the opposite phase, the shard remains visible as a translucent ghost crystal (alpha 0.25).
## Guaranteed atomic single-collection on contact.
class_name EnergyShard
extends Area2D


## The phase dimension this shard belongs to (BLUE or MAGENTA).
@export var shard_phase: int = PhaseManager.Phase.BLUE

## Value awarded upon collection.
@export var shard_value: int = 1

## True only when the player's active phase matches this shard's phase.
var is_collectible: bool = false

## Atomic collection flag ensuring this shard is collected at most once.
var _is_collected: bool = false

@onready var aura_polygon: Polygon2D = $AuraPolygon
@onready var base_polygon: Polygon2D = $BasePolygon
@onready var inner_glow: Polygon2D = $InnerGlow
@onready var spine_line: Line2D = $SpineLine
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var collect_particles: CPUParticles2D = $CollectParticles

var _float_tween: Tween = null
var _alpha_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("collectibles")
	body_entered.connect(_on_body_entered)
	PhaseManager.phase_changed.connect(_on_phase_changed)
	_apply_phase_visuals(false)
	_start_floating_animation()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_cleanup_tweens()


func _exit_tree() -> void:
	_cleanup_tweens()


func _physics_process(delta: float) -> void:
	if not GameManager.is_playing:
		return

	# Scroll left at current game speed
	position.x -= GameManager.game_speed * delta

	# Clean up when off-screen left
	if position.x < -120.0:
		queue_free()


## Configures shard phase and updates visual appearance.
func setup(phase: int, value: int = 1) -> void:
	shard_phase = phase
	shard_value = value
	if is_inside_tree():
		_apply_phase_visuals(false)


func _on_phase_changed(_new_phase: int) -> void:
	_apply_phase_visuals(true)
	_check_immediate_collection()


## Updates color, ghost transparency, and collectibility based on active phase.
func _apply_phase_visuals(animate: bool) -> void:
	if not is_node_ready():
		return

	is_collectible = (shard_phase == PhaseManager.current_phase)
	var phase_color: Color = PhaseManager.phase_colors[shard_phase]

	if base_polygon:
		base_polygon.color = phase_color
	if inner_glow:
		inner_glow.color = phase_color.lightened(0.65)
	if aura_polygon:
		aura_polygon.color = Color(phase_color.r, phase_color.g, phase_color.b, 0.32)
	if spine_line:
		spine_line.default_color = Color(1.0, 1.0, 1.0, 0.95 if is_collectible else 0.4)
	if collect_particles:
		collect_particles.color = phase_color

	var target_alpha: float = 1.0 if is_collectible else 0.25

	if animate and is_inside_tree():
		if _alpha_tween and _alpha_tween.is_valid():
			_alpha_tween.kill()
		_alpha_tween = create_tween()
		_alpha_tween.tween_property(self, "modulate:a", target_alpha, 0.12).set_ease(Tween.EASE_OUT)
	else:
		modulate.a = target_alpha


## Gentle floating/hovering animation to make crystals feel alive.
func _start_floating_animation() -> void:
	if not is_inside_tree():
		return
	if _float_tween and _float_tween.is_valid():
		_float_tween.kill()

	_float_tween = create_tween().set_loops()
	_float_tween.tween_property(base_polygon, "position:y", -4.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_float_tween.parallel().tween_property(inner_glow, "position:y", -4.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_float_tween.parallel().tween_property(spine_line, "position:y", -4.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_float_tween.tween_property(base_polygon, "position:y", 4.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_float_tween.parallel().tween_property(inner_glow, "position:y", 4.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_float_tween.parallel().tween_property(spine_line, "position:y", 4.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _cleanup_tweens() -> void:
	if _float_tween and _float_tween.is_valid():
		_float_tween.kill()
	if _alpha_tween and _alpha_tween.is_valid():
		_alpha_tween.kill()


func _on_body_entered(body: Node2D) -> void:
	if _is_collected or not is_collectible:
		return
	if body.is_in_group("player"):
		_collect()


## Checks if the player flips into matching phase while already overlapping this shard.
func _check_immediate_collection() -> void:
	if _is_collected or not is_collectible:
		return

	for body in get_overlapping_bodies():
		if body.is_in_group("player"):
			_collect()
			break


## Atomically collects the shard and triggers feedback.
func _collect() -> void:
	if _is_collected:
		return
	_is_collected = true

	# Atomic disabling of collision detection to prevent duplicate triggers
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)

	GameManager.collect_shard(shard_value)
	_play_collection_effects()


func _play_collection_effects() -> void:
	_cleanup_tweens()

	if collect_particles:
		collect_particles.emitting = true

	# Quick crystalline pop and fade out
	var pop_tween := create_tween().set_parallel(true)
	pop_tween.tween_property(self, "scale", scale * 1.5, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pop_tween.tween_property(self, "modulate:a", 0.0, 0.18).set_ease(Tween.EASE_IN)
	pop_tween.finished.connect(queue_free)


## Attracts this shard toward target position when Energy Magnet is active.
## Strictly respects phase-attunement: incompatible ghost shards are NEVER attracted or collected.
func attract_toward(target_pos: Vector2, delta: float, speed: float = 1200.0) -> void:
	if _is_collected or not is_collectible:
		return
	global_position = global_position.move_toward(target_pos, speed * delta)
	if global_position.distance_to(target_pos) <= 28.0:
		_collect()
