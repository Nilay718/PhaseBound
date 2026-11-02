## Collectible Shield power-up that grants single-hit crash protection.
## Visually represented as a faceted electric-cyan cyberpunk crest with a pulsating hexagonal energy aura.
## Universal pickup collectible in both phases.
class_name ShieldPickup
extends Area2D


## Configurable duration of the shield barrier awarded on pickup (in seconds).
@export var shield_duration: float = 20.0

## Atomic collection flag ensuring this pickup triggers at most once.
var _is_collected: bool = false

@onready var crest_aura: Polygon2D = $CrestAura
@onready var crest_left: Polygon2D = $CrestLeft
@onready var crest_right: Polygon2D = $CrestRight
@onready var crest_core: Polygon2D = $CrestCore
@onready var hex_ring: Line2D = $HexRing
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


## Configures shield duration.
func setup(duration: float = 20.0) -> void:
	shield_duration = duration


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

	# Hex ring pulse
	if hex_ring:
		_pulse_tween = create_tween().set_loops()
		_pulse_tween.tween_property(hex_ring, "scale", Vector2(1.12, 1.12), 0.5)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_pulse_tween.tween_property(hex_ring, "scale", Vector2(0.95, 0.95), 0.5)\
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


## Atomically collects the shield pickup and activates barrier.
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
		PowerUpManager.activate_power_up(PowerUpManager.Type.SHIELD, shield_duration)

	_play_collection_effects()


func _play_collection_effects() -> void:
	_cleanup_tweens()

	if collect_particles:
		collect_particles.emitting = true

	# Rapid energy burst pop and fade
	var pop_tween := create_tween().set_parallel(true)
	pop_tween.tween_property(self, "scale", scale * 1.6, 0.2)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pop_tween.tween_property(self, "modulate:a", 0.0, 0.2)\
		.set_ease(Tween.EASE_IN)
	pop_tween.finished.connect(queue_free)
