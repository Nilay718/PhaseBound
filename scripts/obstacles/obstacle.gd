## A polished cyberpunk phase-aware hazard obstacle.
## Lethal only when its assigned phase matches the active dimension.
## When active: displays high-voltage neon glow, laser core spine, and subtle energy pulse.
## When inactive: transforms into a translucent "ghost" the player can pass through safely.
## Supports optional deterministic pulsing (Reactor Gates) that oscillate between Blue and Magenta.
## Supports optional cloaked relic hazards (The Lost Sector) that conceal phase until reveal distance.
extends Area2D


## Signals for dynamic obstacle events
signal phase_pulsed(new_phase: int)
signal pulse_warning_started(next_phase: int)
signal relic_revealed(actual_phase: int)
signal void_shift_warning_started(next_phase: int)
signal void_shifted(new_phase: int)

## Default configuration for World 3 Cloaked Relic Hazards
const DEFAULT_REVEAL_DISTANCE: float = 560.0
const DEFAULT_PLAYER_X: float = 220.0

## The phase this obstacle belongs to (BLUE or MAGENTA).
var obstacle_phase: int = PhaseManager.Phase.BLUE

## Dynamic pulsing configuration (Reactor Gates)
var is_pulsing: bool = false
var pulse_interval: float = 0.0
var pulse_offset: float = 0.0
var pulse_warning_duration: float = 0.6
var pulse_timer: float = 0.0
var is_warning: bool = false
var _safe_overlapping_bodies: Array[Node2D] = []

## Cloaked Relic Hazard configuration (World 3)
var is_cloaked: bool = false
var reveal_distance: float = DEFAULT_REVEAL_DISTANCE
var is_revealed: bool = false

## Void Phase Instability configuration (World 4)
var is_void_shift: bool = false
var void_warning_distance: float = 680.0
var void_shift_distance: float = 480.0
var is_void_warning: bool = false
var is_void_shifted: bool = false

@onready var visual: Polygon2D = $Visual
@onready var inner_glow: Polygon2D = $InnerGlow
@onready var outer_aura: Polygon2D = $OuterAura
@onready var core_spine: Line2D = $CoreSpine
@onready var base_glow: Polygon2D = $BaseGlow

var _pulse_tween: Tween = null
var _alpha_tween: Tween = null
var _warning_tween: Tween = null
var _ghost_warn_tween: Tween = null
var _pulse_punch_tween: Tween = null
var _relic_shimmer_tween: Tween = null
var _reveal_tween: Tween = null
var _void_warning_tween: Tween = null
var _void_shift_punch_tween: Tween = null


func _ready() -> void:
	PhaseManager.phase_changed.connect(_on_phase_changed)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	if is_cloaked and not is_revealed:
		_apply_cloaked_relic_style()
	else:
		_apply_phase_visuals(false)
		if is_pulsing:
			_apply_reactor_gate_style()
		if is_void_shift and outer_aura:
			outer_aura.color = Color(0.70, 0.20, 0.95, 0.40)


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

	# Process deterministic reactor pulse (World 2)
	if is_pulsing and pulse_interval > 0.0:
		_process_pulse(delta)

	# Check cloaked relic reveal threshold (World 3)
	if is_cloaked and not is_revealed:
		var dist_to_player: float = position.x - _get_player_x()
		if dist_to_player <= reveal_distance:
			reveal()

	# Process spatial Void Phase Shift (World 4)
	if is_void_shift and not is_void_shifted:
		var dist_to_player: float = position.x - _get_player_x()
		if dist_to_player <= void_warning_distance and not is_void_warning:
			_start_void_warning()
		if dist_to_player <= void_shift_distance:
			_trigger_void_phase_switch()

	# Cleanup when off-screen left
	if position.x < -120.0:
		queue_free()


## Returns player X position for spatial reveal calculations, with safe fallback.
func _get_player_x() -> float:
	var player = get_tree().get_first_node_in_group("player") if is_inside_tree() else null
	if player and is_instance_valid(player):
		return player.global_position.x
	return DEFAULT_PLAYER_X


## Configures the obstacle's phase, optional deterministic pulse properties, cloaking, and void phase shifts.
## Backward-compatible: omitting optional parameters keeps the obstacle 100% static and uncloaked.
func setup(
	phase: int,
	p_pulse_interval: float = 0.0,
	p_pulse_offset: float = 0.0,
	p_warning_duration: float = 0.6,
	p_is_cloaked: bool = false,
	p_reveal_distance: float = DEFAULT_REVEAL_DISTANCE,
	p_is_void_shift: bool = false,
	p_void_warning_distance: float = 680.0,
	p_void_shift_distance: float = 480.0
) -> void:
	obstacle_phase = phase
	pulse_interval = p_pulse_interval
	pulse_offset = p_pulse_offset
	pulse_warning_duration = p_warning_duration
	is_pulsing = (pulse_interval > 0.0)
	pulse_timer = pulse_offset
	is_warning = false
	_safe_overlapping_bodies.clear()

	is_cloaked = p_is_cloaked
	reveal_distance = p_reveal_distance
	is_revealed = not is_cloaked

	is_void_shift = p_is_void_shift
	void_warning_distance = p_void_warning_distance
	void_shift_distance = p_void_shift_distance
	is_void_warning = false
	is_void_shifted = false

	if is_inside_tree():
		if is_cloaked and not is_revealed:
			_apply_cloaked_relic_style()
		else:
			_apply_phase_visuals(false)
			if is_pulsing:
				_apply_reactor_gate_style()
			if is_void_shift and outer_aura:
				outer_aura.color = Color(0.70, 0.20, 0.95, 0.40)


## Reveals a cloaked relic hazard, transitioning it smoothly to its true collision phase.
func reveal() -> void:
	if not is_cloaked or is_revealed:
		return
	is_revealed = true
	_apply_reveal_transition()
	relic_revealed.emit(obstacle_phase)


## Holographic relic presentation for State A (Distant Cloak).
## Masks the true phase using a symmetric cyan-magenta dual tone and subtle quantum shimmer.
func _apply_cloaked_relic_style() -> void:
	if not is_node_ready():
		return

	# Perfectly balanced dual-tone (equidistant between Blue #00D4FF and Magenta #FF1493)
	var relic_body_color := Color(0.68, 0.42, 0.98, 0.85)
	var relic_glow_color := Color(0.85, 0.75, 1.0, 0.80)
	var relic_aura_color := Color(0.60, 0.35, 0.90, 0.30)

	visual.color = relic_body_color
	inner_glow.color = relic_glow_color
	if outer_aura:
		outer_aura.color = relic_aura_color
	if base_glow:
		base_glow.color = relic_body_color
	if core_spine:
		core_spine.default_color = Color(1.0, 1.0, 1.0, 0.85)
		core_spine.width = 2.0

	modulate.a = 0.85

	# Subtle, symmetric holographic shimmer (oscillates between faint cyan and faint magenta tints)
	if _relic_shimmer_tween and _relic_shimmer_tween.is_valid():
		_relic_shimmer_tween.kill()

	if is_inside_tree():
		_relic_shimmer_tween = create_tween().set_loops()
		# Slight cyan tint
		_relic_shimmer_tween.tween_property(inner_glow, "modulate", Color(0.82, 0.96, 1.0, 0.9), 0.22)\
			.set_ease(Tween.EASE_IN_OUT)
		# Slight magenta tint
		_relic_shimmer_tween.tween_property(inner_glow, "modulate", Color(1.0, 0.82, 0.96, 0.9), 0.22)\
			.set_ease(Tween.EASE_IN_OUT)


## Smooth visual stabilization from holographic relic (State A) to true phase (State C).
func _apply_reveal_transition() -> void:
	if _relic_shimmer_tween and _relic_shimmer_tween.is_valid():
		_relic_shimmer_tween.kill()
		_relic_shimmer_tween = null
	if inner_glow:
		inner_glow.modulate = Color.WHITE

	# Authoritative phase visual update (colors, active/ghost state, energy pulsing)
	_apply_phase_visuals(true)

	if not is_inside_tree() or not is_node_ready():
		return

	if _reveal_tween and _reveal_tween.is_valid():
		_reveal_tween.kill()

	# Holographic stabilization pulse on core spine
	if core_spine:
		_reveal_tween = create_tween()
		_reveal_tween.tween_property(core_spine, "width", 3.5, 0.08).set_ease(Tween.EASE_OUT)
		var final_spine_width: float = 3.0 if is_pulsing else 2.0
		_reveal_tween.tween_property(core_spine, "width", final_spine_width, 0.08).set_ease(Tween.EASE_IN)


## Advances deterministic pulse timer and manages telegraphed polarity transitions.
func _process_pulse(delta: float) -> void:
	# Advance pulse timer scaled with game_speed / un_slowed_speed to ensure Chrono Slow
	# expands reaction time proportionally while maintaining spatial synchronization
	var speed_scale: float = 1.0
	if GameManager and GameManager.un_slowed_speed > 0.0:
		speed_scale = GameManager.game_speed / GameManager.un_slowed_speed

	pulse_timer += delta * speed_scale

	var time_until_switch: float = pulse_interval - pulse_timer
	if time_until_switch <= pulse_warning_duration and not is_warning:
		_start_pulse_warning()

	if pulse_timer >= pulse_interval:
		pulse_timer -= pulse_interval
		_trigger_pulse_phase_switch()


## Starts readable charge-up animation predicting the exact upcoming phase color.
func _start_pulse_warning() -> void:
	is_warning = true
	var next_phase: int = (obstacle_phase + 1) % 2
	var next_color: Color = PhaseManager.phase_colors[next_phase]
	pulse_warning_started.emit(next_phase)

	if not is_inside_tree() or not is_node_ready():
		return

	if _warning_tween and _warning_tween.is_valid():
		_warning_tween.kill()

	_warning_tween = create_tween().set_loops()
	# High-frequency cyberpunk charging oscillation on core spine and base glow targeting next_color
	var spine_target_color := next_color.lightened(0.4)
	spine_target_color.a = 1.0
	_warning_tween.tween_property(core_spine, "default_color", spine_target_color, 0.08)\
		.set_ease(Tween.EASE_OUT)
	_warning_tween.tween_property(core_spine, "default_color", Color.WHITE, 0.08)\
		.set_ease(Tween.EASE_IN)

	# Elevate core spine width during warning to telegraph charge
	if core_spine:
		core_spine.width = 4.0

	# If currently in ghost state, elevate root modulate.a smoothly to 0.65 so warning charge is prominently visible
	if obstacle_phase != PhaseManager.current_phase:
		if _ghost_warn_tween and _ghost_warn_tween.is_valid():
			_ghost_warn_tween.kill()
		_ghost_warn_tween = create_tween()
		_ghost_warn_tween.tween_property(self, "modulate:a", 0.65, 0.15).set_ease(Tween.EASE_OUT)


## Executes the deterministic polarity flip and updates visual and collision state.
func _trigger_pulse_phase_switch() -> void:
	is_warning = false
	if _warning_tween and _warning_tween.is_valid():
		_warning_tween.kill()
		_warning_tween = null
	if _ghost_warn_tween and _ghost_warn_tween.is_valid():
		_ghost_warn_tween.kill()
		_ghost_warn_tween = null

	# Toggle to opposite phase
	obstacle_phase = (obstacle_phase + 1) % 2

	# Overlap protection: any player body already inside at the instant of switch
	# is granted safe exit passage to avoid unfair telefragging
	_safe_overlapping_bodies.clear()
	for body in get_overlapping_bodies():
		if body.is_in_group("player"):
			_safe_overlapping_bodies.append(body)

	# Update colors and opacity
	_apply_phase_visuals(true)
	_apply_reactor_gate_style()

	# Visual punch on switch
	if is_inside_tree():
		if _pulse_punch_tween and _pulse_punch_tween.is_valid():
			_pulse_punch_tween.kill()
		_pulse_punch_tween = create_tween()
		_pulse_punch_tween.tween_property(visual, "scale:x", 1.22, 0.06).set_ease(Tween.EASE_OUT)
		_pulse_punch_tween.tween_property(visual, "scale:x", 1.0, 0.10).set_ease(Tween.EASE_IN)

	phase_pulsed.emit(obstacle_phase)
	_check_immediate_collision()


## Visual distinction for Reactor Gates.
func _apply_reactor_gate_style() -> void:
	if not is_pulsing or not is_node_ready():
		return
	if not is_warning and core_spine:
		core_spine.width = 3.0


## Emitted by PhaseManager when dimension flips.
func _on_phase_changed(_new_phase: int) -> void:
	if is_warning and _ghost_warn_tween and _ghost_warn_tween.is_valid():
		_ghost_warn_tween.kill()
		_ghost_warn_tween = null

	# If this obstacle is cloaked and has not yet been revealed, keep holographic appearance
	if is_cloaked and not is_revealed:
		return

	_apply_phase_visuals(true)
	_check_immediate_collision()


## Updates color, ghost transparency, and energy pulsing based on active phase.
func _apply_phase_visuals(animate: bool) -> void:
	if not is_node_ready():
		return

	var is_active: bool = (obstacle_phase == PhaseManager.current_phase)
	var phase_color: Color = PhaseManager.phase_colors[obstacle_phase]

	visual.color = phase_color
	inner_glow.color = phase_color.lightened(0.5)

	if outer_aura:
		outer_aura.color = Color(phase_color.r, phase_color.g, phase_color.b, 0.28)
	if base_glow:
		base_glow.color = phase_color
	if core_spine and not is_warning:
		core_spine.default_color = Color(1.0, 1.0, 1.0, 0.95 if is_active else 0.4)
		core_spine.width = 3.0 if is_pulsing else 2.0

	var target_alpha: float = 1.0 if is_active else 0.20

	if animate and is_inside_tree():
		if _alpha_tween and _alpha_tween.is_valid():
			_alpha_tween.kill()
		_alpha_tween = create_tween()
		_alpha_tween.tween_property(self, "modulate:a", target_alpha, 0.12)\
			.set_ease(Tween.EASE_OUT)
	else:
		modulate.a = target_alpha

	# Energy pulse feedback
	if is_active and is_inside_tree():
		_start_active_pulse()
	else:
		_stop_active_pulse()


## Subtle high-voltage breathing pulse on the inner core when hazard is active.
func _start_active_pulse() -> void:
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(inner_glow, "modulate:a", 0.72, 0.35)\
		.set_ease(Tween.EASE_IN_OUT)
	_pulse_tween.tween_property(inner_glow, "modulate:a", 1.0, 0.35)\
		.set_ease(Tween.EASE_IN_OUT)


func _stop_active_pulse() -> void:
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
	if inner_glow:
		inner_glow.modulate.a = 1.0


## Starts readable Void Phase Instability warning predicting the impending polarity flip.
func _start_void_warning() -> void:
	is_void_warning = true
	var next_phase: int = (obstacle_phase + 1) % 2
	var next_color: Color = PhaseManager.phase_colors[next_phase]
	void_shift_warning_started.emit(next_phase)

	if not is_inside_tree() or not is_node_ready():
		return

	if _void_warning_tween and _void_warning_tween.is_valid():
		_void_warning_tween.kill()

	_void_warning_tween = create_tween().set_loops()
	# High-frequency chromatic void glitch animation on core spine and inner glow
	var spine_target: Color = next_color.lightened(0.5)
	spine_target.a = 1.0
	_void_warning_tween.tween_property(core_spine, "default_color", spine_target, 0.07)\
		.set_ease(Tween.EASE_OUT)
	_void_warning_tween.tween_property(core_spine, "default_color", Color.WHITE, 0.07)\
		.set_ease(Tween.EASE_IN)

	if core_spine:
		core_spine.width = 4.5

	if obstacle_phase != PhaseManager.current_phase:
		if _ghost_warn_tween and _ghost_warn_tween.is_valid():
			_ghost_warn_tween.kill()
		_ghost_warn_tween = create_tween()
		_ghost_warn_tween.tween_property(self, "modulate:a", 0.70, 0.12).set_ease(Tween.EASE_OUT)


## Executes the Void Phase Switch and updates visual and collision state.
func _trigger_void_phase_switch() -> void:
	is_void_shifted = true
	is_void_warning = false
	if _void_warning_tween and _void_warning_tween.is_valid():
		_void_warning_tween.kill()
		_void_warning_tween = null
	if _ghost_warn_tween and _ghost_warn_tween.is_valid():
		_ghost_warn_tween.kill()
		_ghost_warn_tween = null

	# Invert phase
	obstacle_phase = (obstacle_phase + 1) % 2

	# Overlap protection: any player already overlapping is granted safe passage
	_safe_overlapping_bodies.clear()
	for body in get_overlapping_bodies():
		if body.is_in_group("player"):
			_safe_overlapping_bodies.append(body)

	_apply_phase_visuals(true)

	# Void distortion punch
	if is_inside_tree():
		if _void_shift_punch_tween and _void_shift_punch_tween.is_valid():
			_void_shift_punch_tween.kill()
		_void_shift_punch_tween = create_tween()
		_void_shift_punch_tween.tween_property(visual, "scale:x", 1.30, 0.06).set_ease(Tween.EASE_OUT)
		_void_shift_punch_tween.tween_property(visual, "scale:x", 1.0, 0.12).set_ease(Tween.EASE_IN)

	void_shifted.emit(obstacle_phase)
	_check_immediate_collision()


func _cleanup_tweens() -> void:
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
	if _alpha_tween and _alpha_tween.is_valid():
		_alpha_tween.kill()
	if _warning_tween and _warning_tween.is_valid():
		_warning_tween.kill()
	if _ghost_warn_tween and _ghost_warn_tween.is_valid():
		_ghost_warn_tween.kill()
	if _pulse_punch_tween and _pulse_punch_tween.is_valid():
		_pulse_punch_tween.kill()
	if _relic_shimmer_tween and _relic_shimmer_tween.is_valid():
		_relic_shimmer_tween.kill()
	if _reveal_tween and _reveal_tween.is_valid():
		_reveal_tween.kill()
	if _void_warning_tween and _void_warning_tween.is_valid():
		_void_warning_tween.kill()
	if _void_shift_punch_tween and _void_shift_punch_tween.is_valid():
		_void_shift_punch_tween.kill()


## Safety failsafe: returns true if an opposite-surface obstacle within horizontal
## collision reach is also lethal, creating an illegal double-lethal wall.
func _is_crossing_double_lethal() -> bool:
	var parent := get_parent()
	if not parent:
		return false

	if obstacle_phase != PhaseManager.current_phase:
		return false

	var my_on_ceiling: bool = scale.y < 0.0 or position.y < 360.0

	for child in parent.get_children():
		if child == self or not (child is Area2D) or child.is_queued_for_deletion():
			continue
		if not ("obstacle_phase" in child):
			continue
		if absf(child.position.x - position.x) <= 40.0:
			var other_on_ceiling: bool = child.scale.y < 0.0 or child.position.y < 360.0
			if other_on_ceiling != my_on_ceiling:
				var other_lethal_phase: int = PhaseManager.Phase.MAGENTA if other_on_ceiling else PhaseManager.Phase.BLUE
				if child.obstacle_phase == other_lethal_phase:
					return true
	return false


## Called when a physics body enters this obstacle's area.
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and obstacle_phase == PhaseManager.current_phase:
		if _safe_overlapping_bodies.has(body):
			return
		if _is_crossing_double_lethal():
			push_warning("Prevented death: detected illegal double-lethal gate crossing at x=%.1f" % position.x)
			return
		if body.has_method("die"):
			body.die()


## Cleans up safe exit tracking when player exits the obstacle shape.
func _on_body_exited(body: Node2D) -> void:
	_safe_overlapping_bodies.erase(body)


## If player flips phase while already overlapping this obstacle, kill immediately.
func _check_immediate_collision() -> void:
	if obstacle_phase != PhaseManager.current_phase:
		return

	if _is_crossing_double_lethal():
		return

	# Clean safe bodies array of any freed or invalid nodes
	_safe_overlapping_bodies = _safe_overlapping_bodies.filter(func(b): return is_instance_valid(b))

	for body in get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("die"):
			if _safe_overlapping_bodies.has(body):
				continue
			body.die()
			break
