## A rare transcendent Phase Core artifact.
## Unlike Energy Shards, Phase Cores harbor dual-polarity energy and are collectible in both phases.
## Each campaign level contains 1 optional Phase Core; Endless Mode features rare spawns.
## Tracks persistent acquisition separately from ordinary shards.
class_name PhaseCore
extends Area2D


## Unique identifier for this core (e.g. "core_w1_l01").
@export var core_id: String = ""

## Atomic collection flag ensuring this core is collected at most once.
var _is_collected: bool = false

## True if this core was already acquired in a previous campaign run.
var is_already_unlocked: bool = false

@onready var core_white: Polygon2D = $CoreWhite
@onready var blue_hemi: Polygon2D = $BlueHemi
@onready var magenta_hemi: Polygon2D = $MagentaHemi
@onready var orbital_ring: Node2D = $OrbitalRing
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var collect_particles: CPUParticles2D = $CollectParticles

var _pulse_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("collectibles")
	body_entered.connect(_on_body_entered)

	_check_unlocked_state()
	_start_core_animations()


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

	# Continuous orbital rotation
	if orbital_ring:
		orbital_ring.rotation += 2.4 * delta

	# Off-screen cleanup
	if position.x < -120.0:
		queue_free()


## Configures the unique ID for this core.
func setup(id: String) -> void:
	core_id = id
	if is_inside_tree():
		_check_unlocked_state()


## Checks ProgressionManager to see if this core was previously collected.
## If already secured, renders as a holographic echo to signify prior acquisition.
func _check_unlocked_state() -> void:
	if not is_node_ready():
		return

	if ProgressionManager and not core_id.is_empty():
		is_already_unlocked = ProgressionManager.is_phase_core_collected(core_id)
		if is_already_unlocked:
			modulate = Color(0.7, 0.85, 1.0, 0.45)
		else:
			modulate = Color(1.0, 1.0, 1.0, 1.0)


func _start_core_animations() -> void:
	if not is_inside_tree():
		return
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()

	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(core_white, "scale", Vector2(1.2, 1.2), 0.45)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse_tween.tween_property(core_white, "scale", Vector2(0.9, 0.9), 0.45)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _cleanup_tweens() -> void:
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()


func _on_body_entered(body: Node2D) -> void:
	if _is_collected:
		return
	if body.is_in_group("player"):
		_collect()


## Atomically collects the Phase Core and awards persistent credit.
func _collect() -> void:
	if _is_collected:
		return
	_is_collected = true

	# Atomic disabling of collision detection to prevent duplicate triggers
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)

	GameManager.collect_phase_core(core_id)
	_play_collection_effects()


func _play_collection_effects() -> void:
	_cleanup_tweens()

	if collect_particles:
		collect_particles.emitting = true

	# Expanding resonant implosion & burst
	var burst_tween := create_tween().set_parallel(true)
	burst_tween.tween_property(self, "scale", scale * 1.8, 0.28)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	burst_tween.tween_property(self, "modulate:a", 0.0, 0.28)\
		.set_ease(Tween.EASE_IN)
	burst_tween.finished.connect(queue_free)


## Phase Cores are high-energy resonant singularities and immune to magnetic attraction.
## Deliberate player trajectory is required to collect them.
func attract_toward(_target_pos: Vector2, _delta: float, _speed: float = 1200.0) -> void:
	# Intentional no-op: Phase Cores cannot be magnetically attracted
	return
