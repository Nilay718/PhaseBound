## Collectible Energy Magnet power-up.
## Attracts nearby eligible Energy Shards within 600px radius.
## Visually represented as a dual-polarized horseshoe magnet (cyan left pole, magenta right pole)
## with an oscillating electromagnetic aura.
class_name MagnetPickup
extends Area2D


## Duration of the magnetic attraction field awarded on pickup (in seconds).
@export var magnet_duration: float = 12.0

## Atomic collection flag ensuring this pickup triggers at most once.
var _is_collected: bool = false

@onready var magnetic_ring: Line2D = $MagneticRing
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var collect_particles: CPUParticles2D = $CollectParticles

var _pulse_tween: Tween = null
var _float_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	body_entered.connect(_on_body_entered)
	_start_animations()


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

	# Off-screen cleanup
	if position.x < -120.0:
		queue_free()


## Configures magnet duration.
func setup(duration: float = 12.0) -> void:
	magnet_duration = duration


func _start_animations() -> void:
	if not is_inside_tree():
		return
	_cleanup_tweens()

	# Vertical hover animation
	_float_tween = create_tween().set_loops()
	_float_tween.tween_property(self, "position:y", position.y - 5.0, 0.65)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_float_tween.tween_property(self, "position:y", position.y + 5.0, 0.65)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Electromagnetic wave pulse
	if magnetic_ring:
		_pulse_tween = create_tween().set_loops()
		_pulse_tween.tween_property(magnetic_ring, "scale", Vector2(1.18, 1.18), 0.45)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_pulse_tween.tween_property(magnetic_ring, "scale", Vector2(0.92, 0.92), 0.45)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _cleanup_tweens() -> void:
	if _float_tween and _float_tween.is_valid():
		_float_tween.kill()
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()


func _on_body_entered(body: Node2D) -> void:
	if _is_collected:
		return
	if body.is_in_group("player"):
		_collect()


## Atomically collects the magnet pickup and activates magnetic attraction.
func _collect() -> void:
	if _is_collected:
		return
	_is_collected = true

	# Atomic disabling of collision detection to guarantee single-pickup
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)

	if PowerUpManager:
		PowerUpManager.activate_power_up(PowerUpManager.Type.MAGNET, magnet_duration)

	_play_collection_effects()


func _play_collection_effects() -> void:
	_cleanup_tweens()

	if collect_particles:
		collect_particles.emitting = true

	# Dual cyan/magenta electromagnetic burst and fade
	var pop_tween := create_tween().set_parallel(true)
	pop_tween.tween_property(self, "scale", scale * 1.5, 0.2)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pop_tween.tween_property(self, "modulate:a", 0.0, 0.2)\
		.set_ease(Tween.EASE_IN)
	pop_tween.finished.connect(queue_free)
