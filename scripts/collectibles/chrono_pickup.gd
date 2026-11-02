## Collectible Chrono Slow power-up.
## Dilates temporal flow, reducing obstacle and hazard scrolling speed by 40%.
## Visually represented as a glowing amber-gold and cyan chronometer dial
## with rotating temporal dilation rings.
class_name ChronoPickup
extends Area2D


## Duration of the time dilation awarded on pickup (in seconds).
@export var chrono_duration: float = 6.0

## Atomic collection flag ensuring this pickup triggers at most once.
var _is_collected: bool = false

@onready var dial_outer: Line2D = $DialOuter
@onready var dial_inner: Line2D = $DialInner
@onready var core_gem: Polygon2D = $CoreGem
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var collect_particles: CPUParticles2D = $CollectParticles

var _float_tween: Tween = null
var _pulse_tween: Tween = null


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

	# Continuous chronometer dial rotation
	if dial_outer:
		dial_outer.rotation += 2.0 * delta
	if dial_inner:
		dial_inner.rotation -= 3.2 * delta

	# Off-screen cleanup
	if position.x < -120.0:
		queue_free()


## Configures chrono duration.
func setup(duration: float = 6.0) -> void:
	chrono_duration = duration


func _start_animations() -> void:
	if not is_inside_tree():
		return
	_cleanup_tweens()

	# Vertical hover animation
	_float_tween = create_tween().set_loops()
	_float_tween.tween_property(self, "position:y", position.y - 5.0, 0.7)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_float_tween.tween_property(self, "position:y", position.y + 5.0, 0.7)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Chrono pulse animation
	if core_gem:
		_pulse_tween = create_tween().set_loops()
		_pulse_tween.tween_property(core_gem, "scale", Vector2(1.2, 1.2), 0.4)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_pulse_tween.tween_property(core_gem, "scale", Vector2(0.85, 0.85), 0.4)\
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


## Atomically collects the chrono pickup and activates slow.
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
		PowerUpManager.activate_power_up(PowerUpManager.Type.CHRONO_SLOW, chrono_duration)

	_play_collection_effects()


func _play_collection_effects() -> void:
	_cleanup_tweens()

	if collect_particles:
		collect_particles.emitting = true

	# Amber-gold temporal warp burst and fade
	var pop_tween := create_tween().set_parallel(true)
	pop_tween.tween_property(self, "scale", scale * 1.6, 0.22)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pop_tween.tween_property(self, "modulate:a", 0.0, 0.22)\
		.set_ease(Tween.EASE_IN)
	pop_tween.finished.connect(queue_free)
