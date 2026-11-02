## Represents the physical finish line portal in Campaign Mode.
## Spans the corridor height so the runner triggers victory whether on floor or ceiling.
class_name ExtractionGate
extends Area2D


signal gate_entered

var _is_active: bool = true
var is_scrolling: bool = true
var _pulse_tween: Tween = null
var glass_pane: Node2D = null

@onready var portal_core: ColorRect = $PortalCore
@onready var pillar_blue: Line2D = $PillarBlue
@onready var pillar_magenta: Line2D = $PillarMagenta


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_setup_glass_mirror_pane()
	_start_portal_animation()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if _pulse_tween and _pulse_tween.is_valid():
			_pulse_tween.kill()


func _physics_process(delta: float) -> void:
	if not is_scrolling:
		return

	# Scroll left with the world
	position.x -= GameManager.game_speed * delta

	# Off-screen cleanup
	if position.x < -200.0:
		queue_free()


## Configures the dimensional glass mirror pane between the blue and magenta pillars.
func _setup_glass_mirror_pane() -> void:
	# Hide raw solid rectangles in favor of the transparent glass pane
	if portal_core:
		portal_core.visible = false
	var glow = get_node_or_null("CoreGlow")
	if glow:
		glow.visible = false

	glass_pane = Node2D.new()
	glass_pane.name = "GlassPane"

	# Transparent glass fill between pillars: width 64px (x in [-32, 32]), height 640px (y in [-320, 320])
	var fill := Polygon2D.new()
	fill.name = "PaneFill"
	fill.polygon = PackedVector2Array([
		Vector2(-32, -320), Vector2(32, -320),
		Vector2(32, 320), Vector2(-32, 320)
	])
	# Subtle transparent cyan-to-magenta glass surface (allowing world background to remain visible)
	fill.color = Color(0.12, 0.60, 0.95, 0.30)
	glass_pane.add_child(fill)

	# Left specular edge (adjacent to blue pillar)
	var edge_l := Line2D.new()
	edge_l.width = 1.8
	edge_l.default_color = Color(0.40, 0.92, 1.0, 0.85)
	edge_l.points = PackedVector2Array([Vector2(-32, -320), Vector2(-32, 320)])
	glass_pane.add_child(edge_l)

	# Right specular edge (adjacent to magenta pillar)
	var edge_r := Line2D.new()
	edge_r.width = 1.8
	edge_r.default_color = Color(1.0, 0.28, 0.70, 0.85)
	edge_r.points = PackedVector2Array([Vector2(32, -320), Vector2(32, 320)])
	glass_pane.add_child(edge_r)

	# Diagonal reflection sheen cuts (giving unmistakable glass pane read)
	var sheen1 := Line2D.new()
	sheen1.width = 1.4
	sheen1.default_color = Color(1.0, 1.0, 1.0, 0.32)
	sheen1.points = PackedVector2Array([Vector2(-24, -200), Vector2(24, -130)])
	glass_pane.add_child(sheen1)

	var sheen2 := Line2D.new()
	sheen2.width = 1.4
	sheen2.default_color = Color(1.0, 1.0, 1.0, 0.32)
	sheen2.points = PackedVector2Array([Vector2(-24, 90), Vector2(24, 160)])
	glass_pane.add_child(sheen2)

	add_child(glass_pane)


func _start_portal_animation() -> void:
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()

	_pulse_tween = create_tween().set_loops()
	if glass_pane:
		_pulse_tween.tween_property(glass_pane, "modulate:a", 0.60, 0.5)\
			.set_ease(Tween.EASE_IN_OUT)
		_pulse_tween.tween_property(glass_pane, "modulate:a", 1.0, 0.5)\
			.set_ease(Tween.EASE_IN_OUT)


func _on_body_entered(body: Node2D) -> void:
	if not _is_active:
		return

	if body.is_in_group("player"):
		_is_active = false
		is_scrolling = false
		gate_entered.emit()


## Hides the intact dimensional barrier when shattered by the runner.
func hide_barrier() -> void:
	if glass_pane:
		glass_pane.visible = false
	if portal_core:
		portal_core.visible = false
	var particles = get_node_or_null("CPUParticles2D")
	if particles:
		particles.emitting = false
