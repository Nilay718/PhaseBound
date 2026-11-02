## Modular layered parallax environment controller for PhaseBound.
## Dynamically configures architectural skylines, holographic billboards, flying transit drones,
## industrial reactors, crumbling gothic ruins, surreal cosmic voids, and the monumental Phase Engine
## based on the active WorldThemeData from EnvironmentManager.
extends Node2D


## Width of a repeating chunk in pixels. 1920 covers ultra-wide displays cleanly.
const CHUNK_WIDTH: float = 1920.0

@onready var sky_background: ColorRect = $SkyBackground
@onready var midline_vignette: ColorRect = $MidlineVignette
@onready var cyber_moon: Node2D = $CyberMoon

@onready var far_skyline: Node2D = $FarSkyline
@onready var far_chunk_a: Node2D = $FarSkyline/ChunkA
@onready var far_chunk_b: Node2D = $FarSkyline/ChunkB

@onready var mid_skyline: Node2D = $MidSkyline
@onready var mid_chunk_a: Node2D = $MidSkyline/ChunkA
@onready var mid_chunk_b: Node2D = $MidSkyline/ChunkB

@onready var near_transit_layer: Node2D = $NearTransitLayer
@onready var floor_ambient: ColorRect = $PhaseAtmosphere/FloorAmbient
@onready var ceiling_ambient: ColorRect = $PhaseAtmosphere/CeilingAmbient
@onready var ambient_particles: CPUParticles2D = $AmbientParticles

## Active theme reference
var current_theme: WorldThemeData = null

## Internal transit drone / floating prop data: Array of { "node": Node2D, "base_speed": float, "y_pos": float, "wave_offset": float }
var _transit_drones: Array[Dictionary] = []

## References to animated neon/plasma elements for phase reactivity
var _phase_neon_items_blue: Array[CanvasItem] = []
var _phase_neon_items_magenta: Array[CanvasItem] = []

## Internal animation references for Void Dimension and Core Chamber
var _animated_vortices: Array[Node2D] = []
var _animated_engine_rings_cw: Array[Node2D] = []
var _animated_engine_rings_ccw: Array[Node2D] = []
var _animated_engine_cores: Array[Node2D] = []
var _engine_pulse_timer: float = 0.0

## Dynamic World Transition State & Incoming Chunk Group
var _is_transitioning: bool = false
var _incoming_theme: WorldThemeData = null
var _transition_tween: Tween = null
var _incoming_layer: Node2D = null
var _incoming_far_chunk_a: Node2D = null
var _incoming_far_chunk_b: Node2D = null
var _incoming_mid_chunk_a: Node2D = null
var _incoming_mid_chunk_b: Node2D = null
var _incoming_near_transit: Node2D = null
var _incoming_drones: Array[Dictionary] = []
var _horizon_warp: ColorRect = null

## Overcharge visual state (Cycle >= 2 in Endless Mode)
var is_overcharged: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE

	# Connect to EnvironmentManager theme changes and dynamic transitions
	if EnvironmentManager:
		EnvironmentManager.world_theme_changed.connect(_on_world_theme_changed)
		EnvironmentManager.world_transition_started.connect(_on_world_transition_started)
		EnvironmentManager.transition_cancelled.connect(_on_transition_cancelled)
		if EnvironmentManager.has_signal("cycle_overcharge_changed"):
			EnvironmentManager.cycle_overcharge_changed.connect(_on_cycle_overcharge_changed)
		current_theme = EnvironmentManager.get_current_theme()
		if EnvironmentManager.has_method("is_cycle_overcharged"):
			is_overcharged = EnvironmentManager.is_cycle_overcharged()
	else:
		current_theme = preload("res://resources/themes/theme_world_1_neon_city.tres")

	if GameManager and GameManager.has_signal("cycle_updated"):
		GameManager.cycle_updated.connect(_on_game_cycle_updated)

	_apply_theme(current_theme)
	_set_ignore_mouse(self)

	# Connect to PhaseManager for real-time dimension atmosphere shifts
	PhaseManager.phase_changed.connect(_on_phase_changed)
	_update_ambient_phase(PhaseManager.current_phase, false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		cancel_transition()


func _process(delta: float) -> void:
	if not GameManager.is_playing:
		return
	scroll(GameManager.game_speed, delta)
	_update_world_animations(delta)


## Scrolls all environment depth layers according to their theme speed multipliers.
## Callable externally (e.g. from Main Menu) to provide smooth idle scrolling.
func scroll(base_speed: float, delta: float) -> void:
	if not current_theme:
		return

	# 1. Far Skyline Layer
	var far_delta: float = base_speed * current_theme.far_parallax_speed * delta
	far_chunk_a.position.x -= far_delta
	far_chunk_b.position.x -= far_delta
	if far_chunk_a.position.x <= -CHUNK_WIDTH:
		far_chunk_a.position.x = far_chunk_b.position.x + CHUNK_WIDTH
	if far_chunk_b.position.x <= -CHUNK_WIDTH:
		far_chunk_b.position.x = far_chunk_a.position.x + CHUNK_WIDTH

	# 2. Mid Skyline Layer
	var mid_delta: float = base_speed * current_theme.mid_parallax_speed * delta
	mid_chunk_a.position.x -= mid_delta
	mid_chunk_b.position.x -= mid_delta
	if mid_chunk_a.position.x <= -CHUNK_WIDTH:
		mid_chunk_a.position.x = mid_chunk_b.position.x + CHUNK_WIDTH
	if mid_chunk_b.position.x <= -CHUNK_WIDTH:
		mid_chunk_b.position.x = mid_chunk_a.position.x + CHUNK_WIDTH

	# 3. Near Transit Drones / Floating Props
	_update_transit_drones(base_speed, delta)

	# 4. Synchronously Scroll Incoming Chunks during Active World Transition
	if _is_transitioning and is_instance_valid(_incoming_layer) and _incoming_theme:
		var in_far_delta: float = base_speed * _incoming_theme.far_parallax_speed * delta
		_incoming_far_chunk_a.position.x -= in_far_delta
		_incoming_far_chunk_b.position.x -= in_far_delta
		if _incoming_far_chunk_a.position.x <= -CHUNK_WIDTH:
			_incoming_far_chunk_a.position.x = _incoming_far_chunk_b.position.x + CHUNK_WIDTH
		if _incoming_far_chunk_b.position.x <= -CHUNK_WIDTH:
			_incoming_far_chunk_b.position.x = _incoming_far_chunk_a.position.x + CHUNK_WIDTH

		var in_mid_delta: float = base_speed * _incoming_theme.mid_parallax_speed * delta
		_incoming_mid_chunk_a.position.x -= in_mid_delta
		_incoming_mid_chunk_b.position.x -= in_mid_delta
		if _incoming_mid_chunk_a.position.x <= -CHUNK_WIDTH:
			_incoming_mid_chunk_a.position.x = _incoming_mid_chunk_b.position.x + CHUNK_WIDTH
		if _incoming_mid_chunk_b.position.x <= -CHUNK_WIDTH:
			_incoming_mid_chunk_b.position.x = _incoming_mid_chunk_a.position.x + CHUNK_WIDTH

		_update_drones_list(_incoming_drones, base_speed, delta)


## Updates real-time world animations (Vortex rotation in W4, Engine containment rings & pulsing in W5).
func _update_world_animations(delta: float) -> void:
	var anim_mult: float = 1.45 if is_overcharged else 1.0

	# Animate Event-Horizon Vortices (World 4)
	for vortex in _animated_vortices:
		if is_instance_valid(vortex):
			vortex.rotation += 0.25 * delta * anim_mult

	# Animate Phase Engine (World 5)
	_engine_pulse_timer += delta * 3.0 * anim_mult
	var pulse: float = 1.0 + (sin(_engine_pulse_timer) * 0.08)
	for ring in _animated_engine_rings_cw:
		if is_instance_valid(ring):
			ring.rotation += 0.35 * delta * anim_mult
	for ring in _animated_engine_rings_ccw:
		if is_instance_valid(ring):
			ring.rotation -= 0.45 * delta * anim_mult
	for core_node in _animated_engine_cores:
		if is_instance_valid(core_node):
			core_node.scale = Vector2(pulse, pulse)


func _on_cycle_overcharge_changed(overcharged: bool, _cycle: int) -> void:
	set_overcharged(overcharged)


func _on_game_cycle_updated(new_cycle: int) -> void:
	set_overcharged(new_cycle >= 2)


## Updates visual parameters for Overcharged Cycle state while preserving world theme identities.
func set_overcharged(overcharged: bool) -> void:
	if is_overcharged == overcharged:
		return
	is_overcharged = overcharged
	_apply_overcharge_visuals()


## Applies overcharge atmospheric particle density, horizon energy, and ambient haze.
func _apply_overcharge_visuals() -> void:
	if not current_theme:
		return

	if ambient_particles:
		if is_overcharged:
			ambient_particles.amount = int(float(current_theme.particle_amount) * 1.75)
			ambient_particles.speed_scale = 1.35
			ambient_particles.initial_velocity_min = current_theme.particle_initial_velocity_min * 1.5
			ambient_particles.initial_velocity_max = current_theme.particle_initial_velocity_max * 1.5
		else:
			ambient_particles.amount = current_theme.particle_amount
			ambient_particles.speed_scale = 1.0
			ambient_particles.initial_velocity_min = current_theme.particle_initial_velocity_min
			ambient_particles.initial_velocity_max = current_theme.particle_initial_velocity_max
		ambient_particles.restart()

	if midline_vignette:
		if is_overcharged:
			midline_vignette.size.y = 4.0
			midline_vignette.position.y = 358.0
			midline_vignette.color = Color(current_theme.horizon_glow_color.r * 1.3, current_theme.horizon_glow_color.g * 1.3, current_theme.horizon_glow_color.b * 1.3, 0.40)
		else:
			midline_vignette.size.y = 2.0
			midline_vignette.position.y = 359.0
			midline_vignette.color = current_theme.horizon_glow_color

	_update_ambient_phase(PhaseManager.current_phase, false)


func _on_world_theme_changed(new_theme: WorldThemeData) -> void:
	# Ignore if already matching current theme and not in transition
	if current_theme == new_theme and not _is_transitioning:
		return
	# If transition is actively adopting this theme, avoid duplicate instant rebuild
	if _is_transitioning and _incoming_theme == new_theme:
		return
	_apply_theme(new_theme)


func _on_world_transition_started(_from_world: int, to_world: int, duration: float) -> void:
	var target_theme: WorldThemeData = EnvironmentManager.get_theme(to_world) if EnvironmentManager else null
	if target_theme:
		start_transition(target_theme, duration)


func _on_transition_cancelled() -> void:
	cancel_transition()


## Smoothly crossfades between the current environment and the incoming target theme over duration seconds.
func start_transition(to_theme: WorldThemeData, duration: float = 1.4) -> void:
	if not to_theme:
		return
	if current_theme and to_theme.world_id == current_theme.world_id and not _is_transitioning:
		return

	# Cleanly abort any running transition before starting a new one
	cancel_transition()

	_is_transitioning = true
	_incoming_theme = to_theme

	# 1. Create temporary incoming layer group
	_incoming_layer = Node2D.new()
	_incoming_layer.name = "IncomingLayerGroup"
	_incoming_layer.modulate.a = 0.0
	add_child(_incoming_layer)
	if has_node("PhaseAtmosphere"):
		move_child(_incoming_layer, get_node("PhaseAtmosphere").get_index())

	var incoming_far := Node2D.new()
	incoming_far.name = "IncomingFarSkyline"
	_incoming_layer.add_child(incoming_far)

	_incoming_far_chunk_a = Node2D.new()
	_incoming_far_chunk_a.name = "ChunkA"
	_incoming_far_chunk_a.position = far_chunk_a.position
	incoming_far.add_child(_incoming_far_chunk_a)

	_incoming_far_chunk_b = Node2D.new()
	_incoming_far_chunk_b.name = "ChunkB"
	_incoming_far_chunk_b.position = far_chunk_b.position
	incoming_far.add_child(_incoming_far_chunk_b)

	var incoming_mid := Node2D.new()
	incoming_mid.name = "IncomingMidSkyline"
	_incoming_layer.add_child(incoming_mid)

	_incoming_mid_chunk_a = Node2D.new()
	_incoming_mid_chunk_a.name = "ChunkA"
	_incoming_mid_chunk_a.position = mid_chunk_a.position
	incoming_mid.add_child(_incoming_mid_chunk_a)

	_incoming_mid_chunk_b = Node2D.new()
	_incoming_mid_chunk_b.name = "ChunkB"
	_incoming_mid_chunk_b.position = mid_chunk_b.position
	incoming_mid.add_child(_incoming_mid_chunk_b)

	_incoming_near_transit = Node2D.new()
	_incoming_near_transit.name = "IncomingNearTransitLayer"
	_incoming_layer.add_child(_incoming_near_transit)

	# 2. Build incoming world architecture and near props
	_build_skyline_for_chunks(to_theme, _incoming_far_chunk_a, _incoming_far_chunk_b, _incoming_mid_chunk_a, _incoming_mid_chunk_b)
	_incoming_drones.clear()
	_setup_near_layer_custom(to_theme, _incoming_near_transit, _incoming_drones)

	# 3. Setup subtle reality warp horizon cue
	_setup_horizon_warp()
	if _horizon_warp:
		_horizon_warp.color = to_theme.horizon_glow_color
		_horizon_warp.color.a = 0.0
		_horizon_warp.visible = true

	# 4. Construct parallel crossfade tween
	_transition_tween = create_tween().set_parallel(true)

	# Fade out active layers
	_transition_tween.tween_property(far_skyline, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_transition_tween.tween_property(mid_skyline, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_transition_tween.tween_property(near_transit_layer, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Fade in incoming layers
	_transition_tween.tween_property(_incoming_layer, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Blend sky background & horizon glow
	_transition_tween.tween_property(sky_background, "color", to_theme.sky_top_color, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_transition_tween.tween_property(midline_vignette, "color", to_theme.horizon_glow_color, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Celestial moon transition
	if to_theme.has_moon:
		cyber_moon.visible = true
		_transition_tween.tween_property(cyber_moon, "modulate", to_theme.moon_color, duration)
	else:
		_transition_tween.tween_property(cyber_moon, "modulate:a", 0.0, duration * 0.5)

	# Dimensional horizon warp flare sweep
	if _horizon_warp:
		var warp_seq: Tween = create_tween()
		warp_seq.tween_property(_horizon_warp, "color:a", 0.28, duration * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		warp_seq.tween_property(_horizon_warp, "color:a", 0.0, duration * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	_transition_tween.finished.connect(_on_transition_finished.bind(to_theme))


## Cleans up active transition on completion and adopts incoming chunk children into primary containers.
func _on_transition_finished(target_theme: WorldThemeData) -> void:
	if not _is_transitioning or not is_instance_valid(_incoming_layer):
		return

	# 1. Clear old children from primary chunks
	for chunk in [far_chunk_a, far_chunk_b, mid_chunk_a, mid_chunk_b]:
		for child in chunk.get_children():
			child.queue_free()
	for child in near_transit_layer.get_children():
		child.queue_free()

	# 2. Synchronize primary chunk positions with incoming scroll positions
	far_chunk_a.position = _incoming_far_chunk_a.position
	far_chunk_b.position = _incoming_far_chunk_b.position
	mid_chunk_a.position = _incoming_mid_chunk_a.position
	mid_chunk_b.position = _incoming_mid_chunk_b.position

	# 3. Reparent incoming children to primary chunks
	_transfer_chunk_children(_incoming_far_chunk_a, far_chunk_a)
	_transfer_chunk_children(_incoming_far_chunk_b, far_chunk_b)
	_transfer_chunk_children(_incoming_mid_chunk_a, mid_chunk_a)
	_transfer_chunk_children(_incoming_mid_chunk_b, mid_chunk_b)
	_transfer_chunk_children(_incoming_near_transit, near_transit_layer)

	# 4. Transfer drone tracking data
	_transit_drones = _incoming_drones
	_incoming_drones = []

	# 5. Restore primary layer opacities
	far_skyline.modulate.a = 1.0
	mid_skyline.modulate.a = 1.0
	near_transit_layer.modulate.a = 1.0

	# 6. Safely remove incoming container
	_incoming_layer.queue_free()
	_incoming_layer = null
	_incoming_far_chunk_a = null
	_incoming_far_chunk_b = null
	_incoming_mid_chunk_a = null
	_incoming_mid_chunk_b = null
	_incoming_near_transit = null

	# 7. Update current theme & elements
	current_theme = target_theme
	cyber_moon.visible = target_theme.has_moon

	# 8. Reconfigure ambient particles
	if ambient_particles:
		ambient_particles.visible = target_theme.has_ambient_particles
		if target_theme.has_ambient_particles:
			ambient_particles.amount = target_theme.particle_amount
			ambient_particles.color = target_theme.particle_color
			ambient_particles.direction = target_theme.particle_direction
			ambient_particles.gravity = target_theme.particle_gravity
			ambient_particles.initial_velocity_min = target_theme.particle_initial_velocity_min
			ambient_particles.initial_velocity_max = target_theme.particle_initial_velocity_max
			ambient_particles.spread = target_theme.particle_spread
			ambient_particles.restart()

	_cleanup_animated_elements()
	_update_ambient_phase(PhaseManager.current_phase, false)

	if _horizon_warp:
		_horizon_warp.visible = false

	_set_ignore_mouse(self)
	_is_transitioning = false
	_incoming_theme = null

	if EnvironmentManager:
		EnvironmentManager.notify_transition_completed(target_theme.world_id)


## Cancels any running transition cleanly and restores primary layer opacities.
func cancel_transition() -> void:
	if _transition_tween and _transition_tween.is_valid():
		_transition_tween.kill()
		_transition_tween = null

	if is_instance_valid(_incoming_layer):
		_incoming_layer.queue_free()
		_incoming_layer = null

	_incoming_far_chunk_a = null
	_incoming_far_chunk_b = null
	_incoming_mid_chunk_a = null
	_incoming_mid_chunk_b = null
	_incoming_near_transit = null
	_incoming_drones.clear()

	if _horizon_warp:
		_horizon_warp.visible = false

	if far_skyline:
		far_skyline.modulate.a = 1.0
	if mid_skyline:
		mid_skyline.modulate.a = 1.0
	if near_transit_layer:
		near_transit_layer.modulate.a = 1.0

	_is_transitioning = false
	_incoming_theme = null


func _transfer_chunk_children(from_node: Node, to_node: Node) -> void:
	var children: Array = from_node.get_children()
	for child in children:
		child.reparent(to_node, false)


func _cleanup_animated_elements() -> void:
	_phase_neon_items_blue = _phase_neon_items_blue.filter(func(item): return is_instance_valid(item))
	_phase_neon_items_magenta = _phase_neon_items_magenta.filter(func(item): return is_instance_valid(item))
	_animated_vortices = _animated_vortices.filter(func(item): return is_instance_valid(item))
	_animated_engine_rings_cw = _animated_engine_rings_cw.filter(func(item): return is_instance_valid(item))
	_animated_engine_rings_ccw = _animated_engine_rings_ccw.filter(func(item): return is_instance_valid(item))
	_animated_engine_cores = _animated_engine_cores.filter(func(item): return is_instance_valid(item))


func _setup_horizon_warp() -> void:
	if not _horizon_warp:
		_horizon_warp = ColorRect.new()
		_horizon_warp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_horizon_warp.name = "HorizonWarpSweep"
		_horizon_warp.position = Vector2(-600.0, 358.0)
		_horizon_warp.size = Vector2(3200.0, 4.0)
		_horizon_warp.color = Color(0.0, 0.83, 1.0, 0.0)
		_horizon_warp.visible = false
		add_child(_horizon_warp)
		if has_node("PhaseAtmosphere"):
			move_child(_horizon_warp, get_node("PhaseAtmosphere").get_index())


func _on_phase_changed(new_phase: int) -> void:
	_update_ambient_phase(new_phase, true)


## Reconfigures palettes, layers, and visual assets based on the active WorldThemeData.
func _apply_theme(theme: WorldThemeData) -> void:
	cancel_transition()
	current_theme = theme
	if not theme:
		return

	# Apply sky colors

	if sky_background:
		sky_background.color = theme.sky_top_color
	if midline_vignette:
		midline_vignette.color = theme.horizon_glow_color

	# Apply moon settings
	if cyber_moon:
		cyber_moon.visible = theme.has_moon
		if theme.has_moon:
			cyber_moon.modulate = theme.moon_color

	# Apply particle settings
	if ambient_particles:
		ambient_particles.visible = theme.has_ambient_particles
		if theme.has_ambient_particles:
			ambient_particles.amount = theme.particle_amount
			ambient_particles.color = theme.particle_color
			ambient_particles.direction = theme.particle_direction
			ambient_particles.gravity = theme.particle_gravity
			ambient_particles.initial_velocity_min = theme.particle_initial_velocity_min
			ambient_particles.initial_velocity_max = theme.particle_initial_velocity_max
			ambient_particles.spread = theme.particle_spread
			ambient_particles.restart()

	# Build modular environment architecture
	_build_skyline(theme)

	# Build near layer props & drones
	_setup_near_layer(theme)

	_apply_overcharge_visuals()
	_set_ignore_mouse(self)


## Recursively ensures all visual controls in ParallaxSkyline ignore mouse clicks.
func _set_ignore_mouse(node: Node) -> void:
	if not node:
		return
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_set_ignore_mouse(child)


## Master dispatch for generating environment chunks based on world theme.
func _build_skyline(theme: WorldThemeData) -> void:
	_cleanup_animated_elements()

	# Clear previous chunk nodes
	for chunk in [far_chunk_a, far_chunk_b, mid_chunk_a, mid_chunk_b]:
		for child in chunk.get_children():
			child.queue_free()

	_build_skyline_for_chunks(theme, far_chunk_a, far_chunk_b, mid_chunk_a, mid_chunk_b)


## Generates environment chunks for specified target chunks.
func _build_skyline_for_chunks(theme: WorldThemeData, f_a: Node2D, f_b: Node2D, m_a: Node2D, m_b: Node2D) -> void:
	match theme.world_id:
		2:
			for chunk in [f_a, f_b]:
				_populate_reactor_far_chunk(chunk, theme)
			for chunk in [m_a, m_b]:
				_populate_reactor_mid_chunk(chunk, theme)
		3:
			for chunk in [f_a, f_b]:
				_populate_lost_sector_far_chunk(chunk, theme)
			for chunk in [m_a, m_b]:
				_populate_lost_sector_mid_chunk(chunk, theme)
		4:
			for chunk in [f_a, f_b]:
				_populate_void_dimension_far_chunk(chunk, theme)
			for chunk in [m_a, m_b]:
				_populate_void_dimension_mid_chunk(chunk, theme)
		5:
			for chunk in [f_a, f_b]:
				_populate_core_chamber_far_chunk(chunk, theme)
			for chunk in [m_a, m_b]:
				_populate_core_chamber_mid_chunk(chunk, theme)
		_:
			_build_neon_city_skyline_chunks(theme, f_a, f_b, m_a, m_b)


## Master dispatch for near background layer props.
func _setup_near_layer(theme: WorldThemeData) -> void:
	_transit_drones.clear()
	for child in near_transit_layer.get_children():
		child.queue_free()

	_setup_near_layer_custom(theme, near_transit_layer, _transit_drones)


func _setup_near_layer_custom(theme: WorldThemeData, target_layer: Node2D, drone_list: Array) -> void:
	match theme.world_id:
		2:
			_setup_reactor_near_layer(theme, target_layer, drone_list)
		3:
			_setup_lost_sector_near_layer(theme, target_layer, drone_list)
		4:
			_setup_void_dimension_near_layer(theme, target_layer, drone_list)
		5:
			_setup_core_chamber_near_layer(theme, target_layer, drone_list)
		_:
			_setup_transit_drones(theme, target_layer, drone_list)


# ==============================================================================
# WORLD 1: NEON CITY IMPLEMENTATION
# ==============================================================================

func _build_neon_city_skyline(theme: WorldThemeData) -> void:
	_build_neon_city_skyline_chunks(theme, far_chunk_a, far_chunk_b, mid_chunk_a, mid_chunk_b)


func _build_neon_city_skyline_chunks(theme: WorldThemeData, f_a: Node2D, f_b: Node2D, m_a: Node2D, m_b: Node2D) -> void:
	var far_buildings: Array = [
		[0.0, 150.0, 310.0, "stepped"],
		[160.0, 180.0, 260.0, "angled_left"],
		[350.0, 130.0, 370.0, "spire"],
		[490.0, 200.0, 230.0, "flat"],
		[700.0, 160.0, 340.0, "antenna"],
		[870.0, 170.0, 270.0, "angled_right"],
		[1050.0, 140.0, 380.0, "stepped"],
		[1200.0, 210.0, 240.0, "flat"],
		[1420.0, 160.0, 300.0, "angled_left"],
		[1590.0, 150.0, 350.0, "spire"],
		[1750.0, 160.0, 260.0, "flat"]
	]

	for chunk in [f_a, f_b]:
		_populate_far_chunk(chunk, far_buildings, theme)

	var mid_buildings: Array = [
		[0.0, 170.0, 250.0, "billboard_phase_forward"],
		[190.0, 140.0, 290.0, "windows"],
		[350.0, 180.0, 210.0, "bridge_left"],
		[550.0, 190.0, 270.0, "billboard_two_realities"],
		[760.0, 160.0, 300.0, "windows"],
		[940.0, 150.0, 230.0, "angled"],
		[1110.0, 180.0, 280.0, "hologram_diamond"],
		[1310.0, 150.0, 220.0, "windows"],
		[1480.0, 180.0, 310.0, "bridge_right"],
		[1680.0, 150.0, 260.0, "windows"],
		[1840.0, 120.0, 220.0, "flat"]
	]

	for chunk in [m_a, m_b]:
		_populate_mid_chunk(chunk, mid_buildings, theme)



func _populate_far_chunk(chunk: Node2D, building_specs: Array, theme: WorldThemeData) -> void:
	var base_color: Color = theme.far_silhouette_color
	var accent_color: Color = theme.far_accent_color

	for spec in building_specs:
		var x: float = spec[0]
		var w: float = spec[1]
		var h: float = spec[2]
		var roof_type: String = spec[3]
		var base_y: float = 680.0
		var top_y: float = base_y - h

		var body := Polygon2D.new()
		body.color = base_color

		match roof_type:
			"flat":
				body.polygon = PackedVector2Array([
					Vector2(x, base_y),
					Vector2(x, top_y),
					Vector2(x + w, top_y),
					Vector2(x + w, base_y)
				])
			"angled_left":
				body.polygon = PackedVector2Array([
					Vector2(x, base_y),
					Vector2(x, top_y + 35.0),
					Vector2(x + w, top_y),
					Vector2(x + w, base_y)
				])
			"angled_right":
				body.polygon = PackedVector2Array([
					Vector2(x, base_y),
					Vector2(x, top_y),
					Vector2(x + w, top_y + 35.0),
					Vector2(x + w, base_y)
				])
			"stepped":
				body.polygon = PackedVector2Array([
					Vector2(x, base_y),
					Vector2(x, top_y + 40.0),
					Vector2(x + 22.0, top_y + 40.0),
					Vector2(x + 22.0, top_y),
					Vector2(x + w - 22.0, top_y),
					Vector2(x + w - 22.0, top_y + 40.0),
					Vector2(x + w, top_y + 40.0),
					Vector2(x + w, base_y)
				])
			"spire", "antenna":
				body.polygon = PackedVector2Array([
					Vector2(x, base_y),
					Vector2(x, top_y + 25.0),
					Vector2(x + (w * 0.45), top_y + 25.0),
					Vector2(x + (w * 0.5), top_y - 30.0),
					Vector2(x + (w * 0.55), top_y + 25.0),
					Vector2(x + w, top_y + 25.0),
					Vector2(x + w, base_y)
				])
				var beacon := ColorRect.new()
				beacon.color = Color(1.0, 0.25, 0.45, 0.85)
				beacon.position = Vector2(x + (w * 0.5) - 2.0, top_y - 32.0)
				beacon.size = Vector2(4.0, 4.0)
				chunk.add_child(beacon)

		chunk.add_child(body)

		var rib := ColorRect.new()
		rib.color = accent_color
		rib.position = Vector2(x + (w * 0.5) - 1.0, top_y + 10.0)
		rib.size = Vector2(2.0, h - 10.0)
		chunk.add_child(rib)


func _populate_mid_chunk(chunk: Node2D, building_specs: Array, theme: WorldThemeData) -> void:
	var body_color: Color = theme.mid_building_color
	var edge_color: Color = theme.mid_edge_color

	for spec in building_specs:
		var x: float = spec[0]
		var w: float = spec[1]
		var h: float = spec[2]
		var style: String = spec[3]
		var base_y: float = 680.0
		var top_y: float = base_y - h

		var body := Polygon2D.new()
		body.color = body_color

		if style == "angled":
			body.polygon = PackedVector2Array([
				Vector2(x, base_y),
				Vector2(x, top_y + 30.0),
				Vector2(x + w, top_y),
				Vector2(x + w, base_y)
			])
		else:
			body.polygon = PackedVector2Array([
				Vector2(x, base_y),
				Vector2(x, top_y),
				Vector2(x + w, top_y),
				Vector2(x + w, base_y)
			])
		chunk.add_child(body)

		var roof_line := Line2D.new()
		roof_line.width = 2.0
		roof_line.default_color = edge_color
		roof_line.add_point(Vector2(x, top_y if style != "angled" else top_y + 30.0))
		roof_line.add_point(Vector2(x + w, top_y))
		chunk.add_child(roof_line)

		match style:
			"windows":
				_add_window_grid(chunk, x, top_y + 30.0, w, h - 50.0)
			"billboard_phase_forward":
				_add_hologram_phase_forward(chunk, x + 15.0, top_y + 35.0, w - 30.0, 36.0)
				_add_window_grid(chunk, x, top_y + 85.0, w, h - 105.0)
			"billboard_two_realities":
				_add_hologram_two_realities(chunk, x + 15.0, top_y + 35.0, w - 30.0, 36.0)
				_add_window_grid(chunk, x, top_y + 85.0, w, h - 105.0)
			"hologram_diamond":
				_add_hologram_diamond_crest(chunk, x + (w * 0.5), top_y + 40.0)
				_add_window_grid(chunk, x, top_y + 80.0, w, h - 100.0)
			"bridge_left", "bridge_right":
				_add_elevated_skyway(chunk, x, top_y + 70.0, w + 60.0)
				_add_window_grid(chunk, x, top_y + 30.0, w, h - 50.0)


func _add_window_grid(chunk: Node2D, x: float, y: float, w: float, h: float) -> void:
	var cols: int = int((w - 24.0) / 16.0)
	var rows: int = int((h - 24.0) / 22.0)
	if cols <= 0 or rows <= 0:
		return

	var amber_window := Color(1.0, 0.85, 0.5, 0.24)
	var cyan_window := Color(0.2, 0.85, 1.0, 0.20)

	for r in range(rows):
		for c in range(cols):
			var hash_val: int = int(x * 17 + y * 11 + r * 37 + c * 19) % 100
			if hash_val < 38:
				var win := ColorRect.new()
				win.color = cyan_window if hash_val % 3 == 0 else amber_window
				win.position = Vector2(x + 14.0 + (c * 16.0), y + (r * 22.0))
				win.size = Vector2(6.0, 10.0)
				chunk.add_child(win)


func _add_hologram_phase_forward(chunk: Node2D, x: float, y: float, w: float, h: float) -> void:
	var back := ColorRect.new()
	back.color = Color(0.015, 0.035, 0.07, 0.95)
	back.position = Vector2(x, y)
	back.size = Vector2(w, h)
	chunk.add_child(back)

	var border := Line2D.new()
	border.width = 1.6
	border.default_color = Color(0.0, 0.83, 1.0, 0.85)
	border.points = PackedVector2Array([
		Vector2(x, y), Vector2(x + w, y),
		Vector2(x + w, y + h), Vector2(x, y + h), Vector2(x, y)
	])
	chunk.add_child(border)
	_phase_neon_items_blue.append(border)

	var diamond := Line2D.new()
	diamond.width = 1.4
	diamond.default_color = Color(0.4, 0.95, 1.0, 0.95)
	diamond.points = PackedVector2Array([
		Vector2(x + 14.0, y + 10.0),
		Vector2(x + 18.0, y + 15.0),
		Vector2(x + 14.0, y + 20.0),
		Vector2(x + 10.0, y + 15.0),
		Vector2(x + 14.0, y + 10.0)
	])
	chunk.add_child(diamond)

	var label := Label.new()
	label.position = Vector2(x + 24.0, y + 2.0)
	label.size = Vector2(w - 26.0, h - 4.0)
	label.text = "PHASE\nFORWARD"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(0.2, 0.92, 1.0, 0.95))
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.4, 0.8, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	chunk.add_child(label)


func _add_hologram_two_realities(chunk: Node2D, x: float, y: float, w: float, h: float) -> void:
	var back := ColorRect.new()
	back.color = Color(0.06, 0.015, 0.045, 0.95)
	back.position = Vector2(x, y)
	back.size = Vector2(w, h)
	chunk.add_child(back)

	var border := Line2D.new()
	border.width = 1.6
	border.default_color = Color(1.0, 0.16, 0.51, 0.85)
	border.points = PackedVector2Array([
		Vector2(x, y), Vector2(x + w, y),
		Vector2(x + w, y + h), Vector2(x, y + h), Vector2(x, y)
	])
	chunk.add_child(border)
	_phase_neon_items_magenta.append(border)

	var chev := Line2D.new()
	chev.width = 1.4
	chev.default_color = Color(1.0, 0.45, 0.75, 0.95)
	chev.points = PackedVector2Array([
		Vector2(x + 10.0, y + 10.0), Vector2(x + 15.0, y + 15.0), Vector2(x + 10.0, y + 20.0),
		Vector2(x + 15.0, y + 15.0), Vector2(x + 20.0, y + 10.0)
	])
	chunk.add_child(chev)

	var label := Label.new()
	label.position = Vector2(x + 24.0, y + 2.0)
	label.size = Vector2(w - 26.0, h - 4.0)
	label.text = "TWO REALITIES\nONE YOU"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.75, 0.95))
	label.add_theme_color_override("font_shadow_color", Color(0.6, 0.0, 0.3, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	chunk.add_child(label)


func _add_hologram_diamond_crest(chunk: Node2D, center_x: float, center_y: float) -> void:
	var ring := Line2D.new()
	ring.width = 1.2
	ring.default_color = Color(0.0, 0.83, 1.0, 0.7)
	ring.points = PackedVector2Array([
		Vector2(center_x, center_y - 18.0),
		Vector2(center_x + 18.0, center_y),
		Vector2(center_x, center_y + 18.0),
		Vector2(center_x - 18.0, center_y),
		Vector2(center_x, center_y - 18.0)
	])
	chunk.add_child(ring)

	var inner := Line2D.new()
	inner.width = 1.0
	inner.default_color = Color(1.0, 0.2, 0.6, 0.8)
	inner.points = PackedVector2Array([
		Vector2(center_x, center_y - 10.0),
		Vector2(center_x + 10.0, center_y),
		Vector2(center_x, center_y + 10.0),
		Vector2(center_x - 10.0, center_y),
		Vector2(center_x, center_y - 10.0)
	])
	chunk.add_child(inner)


func _add_elevated_skyway(chunk: Node2D, x: float, y: float, w: float) -> void:
	var beam := ColorRect.new()
	beam.color = Color(0.06, 0.07, 0.12, 0.9)
	beam.position = Vector2(x - 20.0, y)
	beam.size = Vector2(w, 8.0)
	chunk.add_child(beam)

	var light_strip := Line2D.new()
	light_strip.width = 1.4
	light_strip.default_color = Color(0.0, 0.83, 1.0, 0.5)
	light_strip.points = PackedVector2Array([
		Vector2(x - 20.0, y + 4.0),
		Vector2(x - 20.0 + w, y + 4.0)
	])
	chunk.add_child(light_strip)


func _setup_transit_drones(theme: WorldThemeData, target_layer: Node2D = near_transit_layer, drone_list: Array = _transit_drones) -> void:
	if not theme.has_transit_drones:
		return

	var drone_configs: Array = [
		{ "y": 140.0, "speed": 160.0, "phase": PhaseManager.Phase.BLUE, "initial_x": 400.0 },
		{ "y": 200.0, "speed": 210.0, "phase": PhaseManager.Phase.MAGENTA, "initial_x": 1100.0 },
		{ "y": 260.0, "speed": 140.0, "phase": PhaseManager.Phase.BLUE, "initial_x": 1700.0 }
	]

	for cfg in drone_configs:
		var drone_node := Node2D.new()
		drone_node.position = Vector2(cfg["initial_x"], cfg["y"])

		var is_blue: bool = (cfg["phase"] == PhaseManager.Phase.BLUE)
		var thruster_col: Color = Color(0.0, 0.83, 1.0, 0.8) if is_blue else Color(1.0, 0.16, 0.51, 0.8)

		var fuselage := Polygon2D.new()
		fuselage.color = Color(0.07, 0.08, 0.14, 0.9)
		fuselage.polygon = PackedVector2Array([
			Vector2(-16.0, -3.0),
			Vector2(12.0, -2.0),
			Vector2(18.0, 0.0),
			Vector2(12.0, 2.0),
			Vector2(-16.0, 3.0)
		])
		drone_node.add_child(fuselage)

		var canopy := ColorRect.new()
		canopy.color = Color(0.9, 0.96, 1.0, 0.8)
		canopy.position = Vector2(4.0, -1.5)
		canopy.size = Vector2(8.0, 3.0)
		drone_node.add_child(canopy)

		var trail1 := Line2D.new()
		trail1.width = 1.4
		trail1.default_color = thruster_col
		trail1.points = PackedVector2Array([Vector2(-16.0, -2.0), Vector2(-36.0, -2.0)])
		drone_node.add_child(trail1)

		var trail2 := Line2D.new()
		trail2.width = 1.4
		trail2.default_color = thruster_col
		trail2.points = PackedVector2Array([Vector2(-16.0, 2.0), Vector2(-36.0, 2.0)])
		drone_node.add_child(trail2)

		target_layer.add_child(drone_node)

		drone_list.append({
			"node": drone_node,
			"base_speed": cfg["speed"],
			"y_pos": cfg["y"],
			"wave_offset": randf() * TAU
		})



# ==============================================================================
# WORLD 2: REACTOR ZONE IMPLEMENTATION
# ==============================================================================

func _build_reactor_skyline(theme: WorldThemeData) -> void:
	for chunk in [far_chunk_a, far_chunk_b]:
		_populate_reactor_far_chunk(chunk, theme)

	for chunk in [mid_chunk_a, mid_chunk_b]:
		_populate_reactor_mid_chunk(chunk, theme)


## Builds industrial silhouettes, cooling towers, and exhaust stacks.
func _populate_reactor_far_chunk(chunk: Node2D, theme: WorldThemeData) -> void:
	var base_col: Color = theme.far_silhouette_color
	var accent_col: Color = theme.far_accent_color

	var specs: Array = [
		[0.0, 220.0, 320.0, "cooling_tower"],
		[240.0, 160.0, 270.0, "exhaust_stacks"],
		[430.0, 200.0, 350.0, "pylon_truss"],
		[660.0, 240.0, 310.0, "cooling_tower"],
		[930.0, 190.0, 260.0, "sawtooth_plant"],
		[1140.0, 170.0, 340.0, "exhaust_stacks"],
		[1340.0, 260.0, 380.0, "cooling_tower"],
		[1630.0, 180.0, 280.0, "pylon_truss"],
		[1830.0, 90.0, 250.0, "sawtooth_plant"]
	]

	for item in specs:
		var x: float = item[0]
		var w: float = item[1]
		var h: float = item[2]
		var type: String = item[3]
		var base_y: float = 680.0
		var top_y: float = base_y - h

		match type:
			"cooling_tower":
				var tower := Polygon2D.new()
				tower.color = base_col
				tower.polygon = PackedVector2Array([
					Vector2(x, base_y),
					Vector2(x + 25.0, top_y + (h * 0.45)),
					Vector2(x + 18.0, top_y),
					Vector2(x + w - 18.0, top_y),
					Vector2(x + w - 25.0, top_y + (h * 0.45)),
					Vector2(x + w, base_y)
				])
				chunk.add_child(tower)

				var rim := Line2D.new()
				rim.width = 2.0
				rim.default_color = Color(1.0, 0.45, 0.0, 0.6)
				rim.points = PackedVector2Array([
					Vector2(x + 18.0, top_y),
					Vector2(x + w - 18.0, top_y)
				])
				chunk.add_child(rim)

			"exhaust_stacks":
				var plant := Polygon2D.new()
				plant.color = base_col
				plant.polygon = PackedVector2Array([
					Vector2(x, base_y),
					Vector2(x, top_y + 60.0),
					Vector2(x + w, top_y + 60.0),
					Vector2(x + w, base_y)
				])
				chunk.add_child(plant)

				for i in range(3):
					var stack_x: float = x + 25.0 + (i * 45.0)
					var stack := ColorRect.new()
					stack.color = accent_col
					stack.position = Vector2(stack_x, top_y)
					stack.size = Vector2(16.0, 60.0)
					chunk.add_child(stack)

					var flare := ColorRect.new()
					flare.color = Color(1.0, 0.5, 0.05, 0.85)
					flare.position = Vector2(stack_x - 1.0, top_y - 4.0)
					flare.size = Vector2(18.0, 4.0)
					chunk.add_child(flare)

			"pylon_truss":
				var pylon := Line2D.new()
				pylon.width = 2.0
				pylon.default_color = accent_col
				pylon.points = PackedVector2Array([
					Vector2(x + 20.0, base_y),
					Vector2(x + (w * 0.5), top_y),
					Vector2(x + w - 20.0, base_y)
				])
				chunk.add_child(pylon)

				var cross1 := Line2D.new()
				cross1.width = 1.6
				cross1.default_color = accent_col
				cross1.points = PackedVector2Array([
					Vector2(x + 10.0, top_y + (h * 0.35)),
					Vector2(x + w - 10.0, top_y + (h * 0.35))
				])
				chunk.add_child(cross1)

			"sawtooth_plant":
				var saw := Polygon2D.new()
				saw.color = base_col
				var pts := PackedVector2Array([Vector2(x, base_y)])
				var tooth_w: float = w / 3.0
				for i in range(3):
					var tx: float = x + (i * tooth_w)
					pts.append(Vector2(tx, top_y + 30.0))
					pts.append(Vector2(tx + tooth_w, top_y))
				pts.append(Vector2(x + w, base_y))
				saw.polygon = pts
				chunk.add_child(saw)


## Builds massive reactor columns, conduits, gantries, and molten plasma chambers.
func _populate_reactor_mid_chunk(chunk: Node2D, theme: WorldThemeData) -> void:
	var base_col: Color = theme.mid_building_color
	var edge_col: Color = theme.mid_edge_color
	var base_y: float = 680.0

	# 1. Background Industrial Catwalks & Buildings
	var mid_blocks: Array = [
		[0.0, 180.0, 260.0],
		[200.0, 150.0, 300.0],
		[370.0, 240.0, 240.0],
		[940.0, 170.0, 290.0],
		[1130.0, 140.0, 250.0],
		[1540.0, 180.0, 310.0],
		[1740.0, 180.0, 250.0]
	]
	for b in mid_blocks:
		var bx: float = b[0]
		var bw: float = b[1]
		var bh: float = b[2]
		var b_body := Polygon2D.new()
		b_body.color = base_col
		b_body.polygon = PackedVector2Array([
			Vector2(bx, base_y),
			Vector2(bx, base_y - bh),
			Vector2(bx + bw, base_y - bh),
			Vector2(bx + bw, base_y)
		])
		chunk.add_child(b_body)

		var b_edge := Line2D.new()
		b_edge.width = 1.6
		b_edge.default_color = edge_col
		b_edge.points = PackedVector2Array([Vector2(bx, base_y - bh), Vector2(bx + bw, base_y - bh)])
		chunk.add_child(b_edge)

	# 2. GIANT PHASE REACTOR CORE COLUMN (x = 640.0)
	var rc_x: float = 640.0
	var rc_w: float = 270.0
	var rc_h: float = 400.0
	var rc_top: float = base_y - rc_h

	var core_shell := Polygon2D.new()
	core_shell.color = Color(0.05, 0.06, 0.08, 1.0)
	core_shell.polygon = PackedVector2Array([
		Vector2(rc_x, base_y),
		Vector2(rc_x + 15.0, rc_top + 30.0),
		Vector2(rc_x + 35.0, rc_top),
		Vector2(rc_x + rc_w - 35.0, rc_top),
		Vector2(rc_x + rc_w - 15.0, rc_top + 30.0),
		Vector2(rc_x + rc_w, base_y)
	])
	chunk.add_child(core_shell)

	# Radiant vertical cyan coolant channel
	var channel_center: float = rc_x + (rc_w * 0.5)
	var glow_shaft := Line2D.new()
	glow_shaft.width = 34.0
	glow_shaft.default_color = Color(0.0, 0.85, 1.0, 0.45)
	glow_shaft.points = PackedVector2Array([
		Vector2(channel_center, base_y),
		Vector2(channel_center, rc_top + 10.0)
	])
	chunk.add_child(glow_shaft)
	_phase_neon_items_blue.append(glow_shaft)

	var inner_shaft := Line2D.new()
	inner_shaft.width = 14.0
	inner_shaft.default_color = Color(0.6, 0.95, 1.0, 0.95)
	inner_shaft.points = PackedVector2Array([
		Vector2(channel_center, base_y),
		Vector2(channel_center, rc_top + 10.0)
	])
	chunk.add_child(inner_shaft)

	# 4 Heavy horizontal steel containment clamp bands across the cylinder
	for i in range(4):
		var band_y: float = rc_top + 50.0 + (i * 85.0)
		var band := ColorRect.new()
		band.color = Color(0.12, 0.14, 0.18, 0.95)
		band.position = Vector2(rc_x + 10.0, band_y)
		band.size = Vector2(rc_w - 20.0, 16.0)
		chunk.add_child(band)

		for l in range(5):
			var led := ColorRect.new()
			led.color = Color(1.0, 0.6, 0.05, 0.9) if (i + l) % 2 == 0 else Color(0.0, 0.85, 1.0, 0.85)
			led.position = Vector2(rc_x + 24.0 + (l * 46.0), band_y + 4.0)
			led.size = Vector2(6.0, 8.0)
			chunk.add_child(led)

	# Status Readout Panel
	var panel := ColorRect.new()
	panel.color = Color(0.02, 0.03, 0.05, 0.9)
	panel.position = Vector2(rc_x + (rc_w * 0.5) - 45.0, rc_top + 18.0)
	panel.size = Vector2(90.0, 22.0)
	chunk.add_child(panel)

	var panel_label := Label.new()
	panel_label.position = panel.position
	panel_label.size = panel.size
	panel_label.text = "REACTOR // 02"
	panel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel_label.add_theme_font_size_override("font_size", 9)
	panel_label.add_theme_color_override("font_color", Color(0.0, 0.9, 1.0, 0.9))
	chunk.add_child(panel_label)

	# 3. MOLTEN PLASMA THERMAL REACTOR TOWER (x = 1290.0)
	var th_x: float = 1290.0
	var th_w: float = 230.0
	var th_h: float = 360.0
	var th_top: float = base_y - th_h

	var th_body := Polygon2D.new()
	th_body.color = Color(0.055, 0.065, 0.085, 1.0)
	th_body.polygon = PackedVector2Array([
		Vector2(th_x, base_y),
		Vector2(th_x, th_top + 60.0),
		Vector2(th_x - 25.0, th_top + 40.0),
		Vector2(th_x - 25.0, th_top),
		Vector2(th_x + th_w + 25.0, th_top),
		Vector2(th_x + th_w + 25.0, th_top + 40.0),
		Vector2(th_x + th_w, th_top + 60.0),
		Vector2(th_x + th_w, base_y)
	])
	chunk.add_child(th_body)

	var plasma_glow := Line2D.new()
	plasma_glow.width = 30.0
	plasma_glow.default_color = Color(1.0, 0.45, 0.0, 0.55)
	plasma_glow.points = PackedVector2Array([
		Vector2(th_x + (th_w * 0.5), th_top + 15.0),
		Vector2(th_x + (th_w * 0.5), base_y)
	])
	chunk.add_child(plasma_glow)
	_phase_neon_items_magenta.append(plasma_glow)

	var plasma_core := Line2D.new()
	plasma_core.width = 12.0
	plasma_core.default_color = Color(1.0, 0.8, 0.3, 0.95)
	plasma_core.points = PackedVector2Array([
		Vector2(th_x + (th_w * 0.5), th_top + 15.0),
		Vector2(th_x + (th_w * 0.5), base_y)
	])
	chunk.add_child(plasma_core)

	# 4. DUAL CONDUIT PIPING SYSTEM
	var coolant_pipe := Line2D.new()
	coolant_pipe.width = 4.0
	coolant_pipe.default_color = Color(0.0, 0.85, 1.0, 0.85)
	coolant_pipe.points = PackedVector2Array([
		Vector2(0.0, 420.0),
		Vector2(640.0, 420.0),
		Vector2(660.0, 440.0),
		Vector2(910.0, 440.0),
		Vector2(930.0, 420.0),
		Vector2(1920.0, 420.0)
	])
	chunk.add_child(coolant_pipe)
	_phase_neon_items_blue.append(coolant_pipe)

	var plasma_pipe := Line2D.new()
	plasma_pipe.width = 4.0
	plasma_pipe.default_color = Color(1.0, 0.45, 0.0, 0.85)
	plasma_pipe.points = PackedVector2Array([
		Vector2(0.0, 520.0),
		Vector2(1290.0, 520.0),
		Vector2(1310.0, 540.0),
		Vector2(1520.0, 540.0),
		Vector2(1540.0, 520.0),
		Vector2(1920.0, 520.0)
	])
	chunk.add_child(plasma_pipe)
	_phase_neon_items_magenta.append(plasma_pipe)

	# 5. INDUSTRIAL GANTRIES WITH CAUTION STRIPING
	var gantry_spans: Array = [
		[200.0, 440.0, 160.0],
		[920.0, 480.0, 180.0],
		[1520.0, 450.0, 160.0]
	]
	for g in gantry_spans:
		var gx: float = g[0]
		var gy: float = g[1]
		var gw: float = g[2]

		var g_beam := ColorRect.new()
		g_beam.color = Color(0.09, 0.1, 0.13, 0.95)
		g_beam.position = Vector2(gx, gy)
		g_beam.size = Vector2(gw, 12.0)
		chunk.add_child(g_beam)

		var stripe_count: int = int(gw / 18.0)
		for s in range(stripe_count):
			var sx: float = gx + (s * 18.0)
			var stripe := Line2D.new()
			stripe.width = 2.0
			stripe.default_color = Color(1.0, 0.75, 0.1, 0.75)
			stripe.points = PackedVector2Array([Vector2(sx, gy + 11.0), Vector2(sx + 8.0, gy + 1.0)])
			chunk.add_child(stripe)

		var beacon := ColorRect.new()
		beacon.color = Color(1.0, 0.55, 0.0, 0.95)
		beacon.position = Vector2(gx + (gw * 0.5) - 3.0, gy - 6.0)
		beacon.size = Vector2(6.0, 6.0)
		chunk.add_child(beacon)

	# 6. ELECTRICAL ARC
	var arc := Line2D.new()
	arc.width = 1.4
	arc.default_color = Color(0.3, 0.9, 1.0, 0.85)
	arc.points = PackedVector2Array([
		Vector2(rc_x + rc_w - 15.0, rc_top + 40.0),
		Vector2(rc_x + rc_w + 30.0, rc_top + 45.0),
		Vector2(rc_x + rc_w + 55.0, rc_top + 38.0),
		Vector2(rc_x + rc_w + 80.0, rc_top + 44.0),
		Vector2(940.0, rc_top + 40.0)
	])
	chunk.add_child(arc)
	_phase_neon_items_blue.append(arc)


func _setup_reactor_near_layer(theme: WorldThemeData, target_layer: Node2D = near_transit_layer, drone_list: Array = _transit_drones) -> void:
	var crane_rail := ColorRect.new()
	crane_rail.color = Color(0.04, 0.05, 0.07, 0.85)
	crane_rail.position = Vector2(-200.0, 50.0)
	crane_rail.size = Vector2(2800.0, 10.0)
	target_layer.add_child(crane_rail)

	var drone_configs: Array = [
		{ "y": 140.0, "speed": 130.0, "initial_x": 350.0, "beacon": Color(1.0, 0.55, 0.0, 0.9) },
		{ "y": 210.0, "speed": 170.0, "initial_x": 1050.0, "beacon": Color(0.0, 0.85, 1.0, 0.9) },
		{ "y": 270.0, "speed": 120.0, "initial_x": 1650.0, "beacon": Color(1.0, 0.55, 0.0, 0.9) }
	]

	for cfg in drone_configs:
		var drone_node := Node2D.new()
		drone_node.position = Vector2(cfg["initial_x"], cfg["y"])

		var body := Polygon2D.new()
		body.color = Color(0.08, 0.09, 0.12, 0.95)
		body.polygon = PackedVector2Array([
			Vector2(-20.0, -6.0),
			Vector2(14.0, -5.0),
			Vector2(20.0, 0.0),
			Vector2(14.0, 5.0),
			Vector2(-20.0, 6.0)
		])
		drone_node.add_child(body)

		var strobe := ColorRect.new()
		strobe.color = cfg["beacon"]
		strobe.position = Vector2(-3.0, -10.0)
		strobe.size = Vector2(6.0, 4.0)
		drone_node.add_child(strobe)

		var plume := Line2D.new()
		plume.width = 2.0
		plume.default_color = Color(1.0, 0.45, 0.0, 0.85)
		plume.points = PackedVector2Array([Vector2(-20.0, 0.0), Vector2(-42.0, 0.0)])
		drone_node.add_child(plume)

		target_layer.add_child(drone_node)

		drone_list.append({
			"node": drone_node,
			"base_speed": cfg["speed"],
			"y_pos": cfg["y"],
			"wave_offset": randf() * TAU
		})



# ==============================================================================
# WORLD 3: THE LOST SECTOR IMPLEMENTATION
# ==============================================================================

func _build_lost_sector_skyline(theme: WorldThemeData) -> void:
	for chunk in [far_chunk_a, far_chunk_b]:
		_populate_lost_sector_far_chunk(chunk, theme)

	for chunk in [mid_chunk_a, mid_chunk_b]:
		_populate_lost_sector_mid_chunk(chunk, theme)


func _populate_lost_sector_far_chunk(chunk: Node2D, theme: WorldThemeData) -> void:
	var base_col: Color = theme.far_silhouette_color
	var accent_col: Color = theme.far_accent_color
	var base_y: float = 680.0

	var specs: Array = [
		[0.0, 180.0, 360.0, "broken_needle"],
		[200.0, 190.0, 270.0, "hollow_skeleton"],
		[410.0, 170.0, 400.0, "gothic_ruin"],
		[600.0, 220.0, 300.0, "broken_needle"],
		[840.0, 180.0, 370.0, "hollow_skeleton"],
		[1040.0, 210.0, 320.0, "gothic_ruin"],
		[1270.0, 180.0, 410.0, "broken_needle"],
		[1470.0, 200.0, 280.0, "hollow_skeleton"],
		[1690.0, 180.0, 360.0, "gothic_ruin"],
		[1880.0, 80.0, 260.0, "broken_needle"]
	]

	for item in specs:
		var x: float = item[0]
		var w: float = item[1]
		var h: float = item[2]
		var type: String = item[3]
		var top_y: float = base_y - h

		match type:
			"broken_needle":
				var spire := Polygon2D.new()
				spire.color = base_col
				spire.polygon = PackedVector2Array([
					Vector2(x, base_y),
					Vector2(x + 10.0, top_y + 40.0),
					Vector2(x + (w * 0.4), top_y),
					Vector2(x + (w * 0.55), top_y + 25.0),
					Vector2(x + (w * 0.7), top_y + 10.0),
					Vector2(x + w, top_y + 45.0),
					Vector2(x + w, base_y)
				])
				chunk.add_child(spire)

			"hollow_skeleton":
				var tower := Polygon2D.new()
				tower.color = base_col
				tower.polygon = PackedVector2Array([
					Vector2(x, base_y),
					Vector2(x, top_y),
					Vector2(x + w, top_y + 35.0),
					Vector2(x + w, base_y)
				])
				chunk.add_child(tower)

				var cavity := Polygon2D.new()
				cavity.color = theme.sky_bottom_color
				cavity.polygon = PackedVector2Array([
					Vector2(x + 30.0, top_y + 60.0),
					Vector2(x + w - 30.0, top_y + 75.0),
					Vector2(x + w - 30.0, top_y + 160.0),
					Vector2(x + 30.0, top_y + 150.0)
				])
				chunk.add_child(cavity)

			"gothic_ruin":
				var arch_tower := Polygon2D.new()
				arch_tower.color = base_col
				arch_tower.polygon = PackedVector2Array([
					Vector2(x, base_y),
					Vector2(x, top_y + 30.0),
					Vector2(x + (w * 0.3), top_y),
					Vector2(x + (w * 0.5), top_y + 15.0),
					Vector2(x + (w * 0.7), top_y),
					Vector2(x + w, top_y + 30.0),
					Vector2(x + w, base_y)
				])
				chunk.add_child(arch_tower)

				var rib := Line2D.new()
				rib.width = 1.4
				rib.default_color = accent_col
				rib.points = PackedVector2Array([
					Vector2(x + (w * 0.5), top_y + 20.0),
					Vector2(x + (w * 0.5), base_y)
				])
				chunk.add_child(rib)


func _populate_lost_sector_mid_chunk(chunk: Node2D, theme: WorldThemeData) -> void:
	var base_col: Color = theme.mid_building_color
	var edge_col: Color = theme.mid_edge_color
	var base_y: float = 680.0

	# 1. Background Fractured Towers
	var towers: Array = [
		[0.0, 190.0, 280.0],
		[210.0, 170.0, 310.0],
		[400.0, 200.0, 260.0],
		[1060.0, 180.0, 320.0],
		[1260.0, 160.0, 270.0],
		[1520.0, 190.0, 330.0],
		[1730.0, 180.0, 260.0]
	]

	for t in towers:
		var tx: float = t[0]
		var tw: float = t[1]
		var th: float = t[2]
		var top_y: float = base_y - th

		var b_body := Polygon2D.new()
		b_body.color = base_col
		b_body.polygon = PackedVector2Array([
			Vector2(tx, base_y),
			Vector2(tx, top_y + 20.0),
			Vector2(tx + (tw * 0.4), top_y),
			Vector2(tx + tw, top_y + 30.0),
			Vector2(tx + tw, base_y)
		])
		chunk.add_child(b_body)

		var b_edge := Line2D.new()
		b_edge.width = 1.6
		b_edge.default_color = edge_col
		b_edge.points = PackedVector2Array([
			Vector2(tx, top_y + 20.0),
			Vector2(tx + (tw * 0.4), top_y),
			Vector2(tx + tw, top_y + 30.0)
		])
		chunk.add_child(b_edge)

		var fissure := Line2D.new()
		fissure.width = 1.8
		fissure.default_color = Color(1.0, 0.16, 0.55, 0.85)
		fissure.points = PackedVector2Array([
			Vector2(tx + 20.0, top_y + 50.0),
			Vector2(tx + 45.0, top_y + 85.0),
			Vector2(tx + 35.0, top_y + 120.0),
			Vector2(tx + 65.0, top_y + 160.0)
		])
		chunk.add_child(fissure)
		_phase_neon_items_magenta.append(fissure)

	# 2. MONUMENTAL BROKEN PORTAL RING
	var ring_center := Vector2(780.0, 320.0)
	var outer_r: float = 95.0
	var inner_r: float = 76.0

	var seg_count: int = 36
	var main_arc_pts := PackedVector2Array()

	for s in range(seg_count + 1):
		var angle: float = -PI + (float(s) / float(seg_count) * TAU)
		if angle > -1.22 and angle < -0.26:
			continue
		main_arc_pts.append(ring_center + Vector2(cos(angle) * outer_r, sin(angle) * outer_r))

	var portal_main := Line2D.new()
	portal_main.width = 10.0
	portal_main.default_color = Color(0.08, 0.07, 0.13, 0.95)
	portal_main.points = main_arc_pts
	chunk.add_child(portal_main)

	var inner_glow := Line2D.new()
	inner_glow.width = 3.0
	inner_glow.default_color = Color(0.65, 0.2, 1.0, 0.85)
	var inner_pts := PackedVector2Array()
	for s in range(seg_count + 1):
		var angle: float = -PI + (float(s) / float(seg_count) * TAU)
		if angle > -1.22 and angle < -0.26:
			continue
		inner_pts.append(ring_center + Vector2(cos(angle) * inner_r, sin(angle) * inner_r))
	inner_glow.points = inner_pts
	chunk.add_child(inner_glow)
	_phase_neon_items_magenta.append(inner_glow)

	var cyan_runes := Line2D.new()
	cyan_runes.width = 1.8
	cyan_runes.default_color = Color(0.0, 0.85, 1.0, 0.85)
	cyan_runes.points = main_arc_pts
	chunk.add_child(cyan_runes)
	_phase_neon_items_blue.append(cyan_runes)

	var frag1 := Line2D.new()
	frag1.width = 8.0
	frag1.default_color = Color(0.1, 0.08, 0.16, 0.95)
	frag1.points = PackedVector2Array([
		ring_center + Vector2(cos(-1.0) * (outer_r + 14.0), sin(-1.0) * (outer_r + 14.0)),
		ring_center + Vector2(cos(-0.8) * (outer_r + 16.0), sin(-0.8) * (outer_r + 16.0))
	])
	chunk.add_child(frag1)

	var frag2 := Line2D.new()
	frag2.width = 8.0
	frag2.default_color = Color(0.1, 0.08, 0.16, 0.95)
	frag2.points = PackedVector2Array([
		ring_center + Vector2(cos(-0.6) * (outer_r + 8.0), sin(-0.6) * (outer_r + 8.0)),
		ring_center + Vector2(cos(-0.4) * (outer_r + 6.0), sin(-0.4) * (outer_r + 6.0))
	])
	chunk.add_child(frag2)

	var rift_arc := Line2D.new()
	rift_arc.width = 1.8
	rift_arc.default_color = Color(0.85, 0.35, 1.0, 0.95)
	rift_arc.points = PackedVector2Array([
		ring_center + Vector2(cos(-1.22) * outer_r, sin(-1.22) * outer_r),
		ring_center + Vector2(cos(-0.9) * (outer_r + 15.0), sin(-0.9) * (outer_r + 15.0)),
		ring_center + Vector2(cos(-0.6) * (outer_r + 7.0), sin(-0.6) * (outer_r + 7.0)),
		ring_center + Vector2(cos(-0.26) * outer_r, sin(-0.26) * outer_r)
	])
	chunk.add_child(rift_arc)
	_phase_neon_items_magenta.append(rift_arc)

	# 3. COLLAPSED ELEVATED HIGHWAY & DANGLING CABLES
	var bridge_x: float = 460.0
	var bridge_y: float = 440.0
	var bridge_w: float = 190.0

	var span := Polygon2D.new()
	span.color = Color(0.07, 0.065, 0.1, 0.95)
	span.polygon = PackedVector2Array([
		Vector2(bridge_x, bridge_y),
		Vector2(bridge_x + bridge_w, bridge_y),
		Vector2(bridge_x + bridge_w - 15.0, bridge_y + 12.0),
		Vector2(bridge_x, bridge_y + 12.0)
	])
	chunk.add_child(span)

	var rebar := Line2D.new()
	rebar.width = 1.4
	rebar.default_color = Color(0.4, 0.35, 0.5, 0.8)
	rebar.points = PackedVector2Array([
		Vector2(bridge_x + bridge_w - 5.0, bridge_y + 4.0),
		Vector2(bridge_x + bridge_w + 14.0, bridge_y + 8.0)
	])
	chunk.add_child(rebar)

	for c in range(3):
		var cable := Line2D.new()
		cable.width = 1.2
		cable.default_color = Color(0.15, 0.14, 0.22, 0.85)
		var cx: float = bridge_x + 40.0 + (c * 45.0)
		cable.points = PackedVector2Array([
			Vector2(cx, bridge_y + 12.0),
			Vector2(cx + 8.0, bridge_y + 45.0 + (c * 15.0)),
			Vector2(cx + 4.0, bridge_y + 75.0 + (c * 20.0))
		])
		chunk.add_child(cable)

		var spark := ColorRect.new()
		spark.color = Color(0.0, 0.85, 1.0, 0.9) if c % 2 == 0 else Color(1.0, 0.2, 0.6, 0.9)
		spark.position = Vector2(cx + 3.0, bridge_y + 74.0 + (c * 20.0))
		spark.size = Vector2(3.0, 3.0)
		chunk.add_child(spark)

	# 4. DECAYING GLITCHED WARNING SIGNAGE
	var sign_x: float = 1420.0
	var sign_y: float = 430.0
	var sign_box := ColorRect.new()
	sign_box.color = Color(0.04, 0.02, 0.07, 0.9)
	sign_box.position = Vector2(sign_x, sign_y)
	sign_box.size = Vector2(100.0, 24.0)
	chunk.add_child(sign_box)

	var sign_border := Line2D.new()
	sign_border.width = 1.2
	sign_border.default_color = Color(1.0, 0.16, 0.55, 0.65)
	sign_border.points = PackedVector2Array([
		Vector2(sign_x, sign_y),
		Vector2(sign_x + 100.0, sign_y),
		Vector2(sign_x + 100.0, sign_y + 24.0),
		Vector2(sign_x, sign_y + 24.0),
		Vector2(sign_x, sign_y)
	])
	chunk.add_child(sign_border)
	_phase_neon_items_magenta.append(sign_border)

	var sign_label := Label.new()
	sign_label.position = sign_box.position
	sign_label.size = sign_box.size
	sign_label.text = "SECTOR // FAULT"
	sign_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sign_label.add_theme_font_size_override("font_size", 9)
	sign_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.7, 0.85))
	chunk.add_child(sign_label)


func _setup_lost_sector_near_layer(theme: WorldThemeData, target_layer: Node2D = near_transit_layer, drone_list: Array = _transit_drones) -> void:
	var debris_configs: Array = [
		{ "y": 130.0, "speed": 110.0, "initial_x": 420.0, "scale": 1.0 },
		{ "y": 190.0, "speed": 140.0, "initial_x": 1150.0, "scale": 1.2 },
		{ "y": 250.0, "speed": 100.0, "initial_x": 1680.0, "scale": 0.8 }
	]

	for cfg in debris_configs:
		var shard_node := Node2D.new()
		shard_node.position = Vector2(cfg["initial_x"], cfg["y"])

		var shard := Polygon2D.new()
		shard.color = Color(0.06, 0.05, 0.09, 0.95)
		var sc: float = cfg["scale"]
		shard.polygon = PackedVector2Array([
			Vector2(-14.0 * sc, -18.0 * sc),
			Vector2(10.0 * sc, -14.0 * sc),
			Vector2(16.0 * sc, 4.0 * sc),
			Vector2(8.0 * sc, 16.0 * sc),
			Vector2(-12.0 * sc, 12.0 * sc)
		])
		shard_node.add_child(shard)

		var vein := Line2D.new()
		vein.width = 1.2
		vein.default_color = Color(0.7, 0.25, 1.0, 0.8)
		vein.points = PackedVector2Array([
			Vector2(-6.0 * sc, -12.0 * sc),
			Vector2(2.0 * sc, 0.0),
			Vector2(-4.0 * sc, 10.0 * sc)
		])
		shard_node.add_child(vein)

		target_layer.add_child(shard_node)

		drone_list.append({
			"node": shard_node,
			"base_speed": cfg["speed"],
			"y_pos": cfg["y"],
			"wave_offset": randf() * TAU
		})



# ==============================================================================
# WORLD 4: VOID DIMENSION IMPLEMENTATION
# ==============================================================================

func _build_void_dimension_skyline(theme: WorldThemeData) -> void:
	for chunk in [far_chunk_a, far_chunk_b]:
		_populate_void_dimension_far_chunk(chunk, theme)

	for chunk in [mid_chunk_a, mid_chunk_b]:
		_populate_void_dimension_mid_chunk(chunk, theme)


## Builds cosmic starfield and distant zero-g floating obsidian monoliths.
func _populate_void_dimension_far_chunk(chunk: Node2D, theme: WorldThemeData) -> void:
	var star_cols: Array[Color] = [
		Color(0.85, 0.95, 1.0, 0.8),
		Color(0.4, 0.85, 1.0, 0.65),
		Color(0.85, 0.45, 1.0, 0.65),
		Color(1.0, 1.0, 1.0, 0.9)
	]
	for i in range(40):
		var star := ColorRect.new()
		var sx: float = fposmod(float(i * 137 + 43), 1900.0) + 10.0
		var sy: float = fposmod(float(i * 229 + 67), 620.0) + 40.0
		var sz: float = 2.0 if (i % 3 != 0) else 3.0
		star.position = Vector2(sx, sy)
		star.size = Vector2(sz, sz)
		star.color = star_cols[i % star_cols.size()]
		chunk.add_child(star)

	var monolith_specs: Array = [
		[320.0, 140.0, 240.0],
		[880.0, 160.0, 280.0],
		[1540.0, 130.0, 220.0]
	]
	for m in monolith_specs:
		var mx: float = m[0]
		var mw: float = m[1]
		var mh: float = m[2]
		var my: float = 280.0

		var mono := Polygon2D.new()
		mono.color = theme.far_silhouette_color
		mono.polygon = PackedVector2Array([
			Vector2(mx, my),
			Vector2(mx + (mw * 0.4), my - (mh * 0.5)),
			Vector2(mx + mw, my - (mh * 0.3)),
			Vector2(mx + (mw * 0.8), my + (mh * 0.5)),
			Vector2(mx + (mw * 0.2), my + (mh * 0.4))
		])
		chunk.add_child(mono)

		var mono_edge := Line2D.new()
		mono_edge.width = 1.4
		mono_edge.default_color = theme.far_accent_color
		mono_edge.points = mono.polygon
		chunk.add_child(mono_edge)


## Builds Event-Horizon Vortex, floating obsidian islands, and vertical radiant energy beams.
func _populate_void_dimension_mid_chunk(chunk: Node2D, theme: WorldThemeData) -> void:
	# 1. SWIRLING EVENT-HORIZON VORTEX (Centerpiece of Void Dimension)
	var vortex_center := Vector2(1360.0, 260.0)
	var vortex_root := Node2D.new()
	vortex_root.position = vortex_center
	chunk.add_child(vortex_root)
	_animated_vortices.append(vortex_root)

	var arm_angles: Array[float] = [0.0, TAU / 3.0, (TAU * 2.0) / 3.0]
	for a in arm_angles:
		var arm := Line2D.new()
		arm.width = 3.5
		arm.default_color = Color(0.8, 0.18, 1.0, 0.7)
		var pts := PackedVector2Array()
		for step in range(12):
			var t: float = float(step) / 11.0
			var rad: float = 30.0 + (t * 75.0)
			var ang: float = a + (t * 2.2)
			pts.append(Vector2(cos(ang) * rad, sin(ang) * rad))
		arm.points = pts
		vortex_root.add_child(arm)
		_phase_neon_items_magenta.append(arm)

	for a in arm_angles:
		var arm_cyan := Line2D.new()
		arm_cyan.width = 2.4
		arm_cyan.default_color = Color(0.0, 0.85, 1.0, 0.75)
		var pts := PackedVector2Array()
		for step in range(10):
			var t: float = float(step) / 9.0
			var rad: float = 24.0 + (t * 55.0)
			var ang: float = a + PI + (t * 2.0)
			pts.append(Vector2(cos(ang) * rad, sin(ang) * rad))
		arm_cyan.points = pts
		vortex_root.add_child(arm_cyan)
		_phase_neon_items_blue.append(arm_cyan)

	var photon_ring := Line2D.new()
	photon_ring.width = 2.0
	photon_ring.default_color = Color(0.85, 0.95, 1.0, 0.9)
	var r_pts := PackedVector2Array()
	for s in range(25):
		var ang: float = float(s) / 24.0 * TAU
		r_pts.append(Vector2(cos(ang) * 44.0, sin(ang) * 44.0))
	photon_ring.points = r_pts
	vortex_root.add_child(photon_ring)

	var singularity := Polygon2D.new()
	singularity.color = Color(0.005, 0.005, 0.015, 1.0)
	var s_pts := PackedVector2Array()
	for s in range(20):
		var ang: float = float(s) / 20.0 * TAU
		s_pts.append(Vector2(cos(ang) * 32.0, sin(ang) * 32.0))
	singularity.polygon = s_pts
	vortex_root.add_child(singularity)

	# 2. FLOATING SHATTERED OBSIDIAN ISLANDS
	var islands: Array = [
		[120.0, 480.0, 240.0, 90.0, false],
		[520.0, 360.0, 220.0, 80.0, true],
		[920.0, 490.0, 260.0, 95.0, false],
		[1680.0, 390.0, 210.0, 75.0, true]
	]

	for isl in islands:
		var ix: float = isl[0]
		var iy: float = isl[1]
		var iw: float = isl[2]
		var ih: float = isl[3]
		var has_beam: bool = isl[4]

		var island_body := Polygon2D.new()
		island_body.color = theme.mid_building_color
		island_body.polygon = PackedVector2Array([
			Vector2(ix, iy),
			Vector2(ix + iw, iy),
			Vector2(ix + (iw * 0.85), iy + (ih * 0.6)),
			Vector2(ix + (iw * 0.55), iy + ih),
			Vector2(ix + (iw * 0.4), iy + (ih * 0.7)),
			Vector2(ix + (iw * 0.15), iy + (ih * 0.9))
		])
		chunk.add_child(island_body)

		var top_edge := Line2D.new()
		top_edge.width = 2.0
		top_edge.default_color = Color(0.1, 0.75, 1.0, 0.75)
		top_edge.points = PackedVector2Array([Vector2(ix, iy), Vector2(ix + iw, iy)])
		chunk.add_child(top_edge)

		var crystal_1 := Polygon2D.new()
		crystal_1.color = Color(0.0, 0.85, 1.0, 0.9)
		crystal_1.polygon = PackedVector2Array([
			Vector2(ix + 35.0, iy - 16.0),
			Vector2(ix + 42.0, iy),
			Vector2(ix + 35.0, iy + 16.0),
			Vector2(ix + 28.0, iy)
		])
		chunk.add_child(crystal_1)
		_phase_neon_items_blue.append(crystal_1)

		var crystal_2 := Polygon2D.new()
		crystal_2.color = Color(0.9, 0.2, 0.8, 0.9)
		crystal_2.polygon = PackedVector2Array([
			Vector2(ix + iw - 45.0, iy - 14.0),
			Vector2(ix + iw - 38.0, iy),
			Vector2(ix + iw - 45.0, iy + 14.0),
			Vector2(ix + iw - 52.0, iy)
		])
		chunk.add_child(crystal_2)
		_phase_neon_items_magenta.append(crystal_2)

		if has_beam:
			var beam_x: float = ix + (iw * 0.5)
			var outer_beam := Line2D.new()
			outer_beam.width = 16.0
			outer_beam.default_color = Color(0.0, 0.85, 1.0, 0.45)
			outer_beam.points = PackedVector2Array([Vector2(beam_x, iy), Vector2(beam_x, 40.0)])
			chunk.add_child(outer_beam)
			_phase_neon_items_blue.append(outer_beam)

			var inner_beam := Line2D.new()
			inner_beam.width = 5.0
			inner_beam.default_color = Color(0.8, 0.98, 1.0, 0.95)
			inner_beam.points = PackedVector2Array([Vector2(beam_x, iy), Vector2(beam_x, 40.0)])
			chunk.add_child(inner_beam)


func _setup_void_dimension_near_layer(theme: WorldThemeData, target_layer: Node2D = near_transit_layer, drone_list: Array = _transit_drones) -> void:
	var shard_configs: Array = [
		{ "y": 140.0, "speed": 95.0, "initial_x": 380.0, "scale": 1.1 },
		{ "y": 230.0, "speed": 130.0, "initial_x": 1080.0, "scale": 1.3 },
		{ "y": 300.0, "speed": 110.0, "initial_x": 1640.0, "scale": 0.9 }
	]

	for cfg in shard_configs:
		var node := Node2D.new()
		node.position = Vector2(cfg["initial_x"], cfg["y"])

		var sc: float = cfg["scale"]
		var shard := Polygon2D.new()
		shard.color = Color(0.04, 0.045, 0.075, 0.95)
		shard.polygon = PackedVector2Array([
			Vector2(-16.0 * sc, 0.0),
			Vector2(0.0, -22.0 * sc),
			Vector2(20.0 * sc, -8.0 * sc),
			Vector2(14.0 * sc, 18.0 * sc),
			Vector2(-8.0 * sc, 14.0 * sc)
		])
		node.add_child(shard)

		var vein := Line2D.new()
		vein.width = 1.2
		vein.default_color = Color(0.4, 0.85, 1.0, 0.85)
		vein.points = PackedVector2Array([
			Vector2(-6.0 * sc, -14.0 * sc),
			Vector2(4.0 * sc, 0.0),
			Vector2(-2.0 * sc, 12.0 * sc)
		])
		node.add_child(vein)

		target_layer.add_child(node)

		drone_list.append({
			"node": node,
			"base_speed": cfg["speed"],
			"y_pos": cfg["y"],
			"wave_offset": randf() * TAU
		})



# ==============================================================================
# WORLD 5: CORE CHAMBER IMPLEMENTATION
# ==============================================================================

func _build_core_chamber_skyline(theme: WorldThemeData) -> void:
	for chunk in [far_chunk_a, far_chunk_b]:
		_populate_core_chamber_far_chunk(chunk, theme)

	for chunk in [mid_chunk_a, mid_chunk_b]:
		_populate_core_chamber_mid_chunk(chunk, theme)


## Builds monumental cathedral buttresses and distant containment towers.
func _populate_core_chamber_far_chunk(chunk: Node2D, theme: WorldThemeData) -> void:
	var base_col: Color = theme.far_silhouette_color
	var accent_col: Color = theme.far_accent_color
	var base_y: float = 680.0

	var pylon_xs: Array[float] = [160.0, 680.0, 1240.0, 1760.0]
	for idx in range(pylon_xs.size()):
		var px: float = pylon_xs[idx]
		var pw: float = 120.0
		var ph: float = 460.0
		var p_top: float = base_y - ph

		var p_body := Polygon2D.new()
		p_body.color = base_col
		p_body.polygon = PackedVector2Array([
			Vector2(px, base_y),
			Vector2(px + 15.0, p_top + 40.0),
			Vector2(px + 25.0, p_top),
			Vector2(px + pw - 25.0, p_top),
			Vector2(px + pw - 15.0, p_top + 40.0),
			Vector2(px + pw, base_y)
		])
		chunk.add_child(p_body)

		var is_left: bool = (idx < 2)
		var chan := Line2D.new()
		chan.width = 2.0
		chan.default_color = Color(0.0, 0.85, 1.0, 0.75) if is_left else Color(1.0, 0.16, 0.6, 0.75)
		chan.points = PackedVector2Array([
			Vector2(px + (pw * 0.5), base_y),
			Vector2(px + (pw * 0.5), p_top + 10.0)
		])
		chunk.add_child(chan)
		if is_left:
			_phase_neon_items_blue.append(chan)
		else:
			_phase_neon_items_magenta.append(chan)

	var buttress_pairs: Array = [
		[Vector2(0.0, 680.0), Vector2(400.0, 120.0), Vector2(420.0, 140.0), Vector2(50.0, 680.0)],
		[Vector2(1920.0, 680.0), Vector2(1520.0, 120.0), Vector2(1500.0, 140.0), Vector2(1870.0, 680.0)]
	]
	for b in buttress_pairs:
		var arch := Polygon2D.new()
		arch.color = base_col
		arch.polygon = PackedVector2Array([b[0], b[1], b[2], b[3]])
		chunk.add_child(arch)

		var arch_line := Line2D.new()
		arch_line.width = 1.6
		arch_line.default_color = accent_col
		arch_line.points = PackedVector2Array([b[0], b[1]])
		chunk.add_child(arch_line)


## Builds monumental cathedral pillars, converging conduits, and the colossal Phase Engine.
func _populate_core_chamber_mid_chunk(chunk: Node2D, theme: WorldThemeData) -> void:
	var base_col: Color = theme.mid_building_color
	var edge_col: Color = theme.mid_edge_color
	var base_y: float = 680.0

	# 1. MONUMENTAL FLANKING CATHEDRAL PILLARS (Left and Right of Engine)
	var pillars: Array = [
		[340.0, 160.0, 460.0, true],
		[1580.0, 160.0, 460.0, false]
	]

	for p in pillars:
		var px: float = p[0]
		var pw: float = p[1]
		var ph: float = p[2]
		var is_cyan: bool = p[3]
		var p_top: float = base_y - ph

		var p_body := Polygon2D.new()
		p_body.color = base_col
		p_body.polygon = PackedVector2Array([
			Vector2(px, base_y),
			Vector2(px + 10.0, p_top + 50.0),
			Vector2(px + 25.0, p_top),
			Vector2(px + pw - 25.0, p_top),
			Vector2(px + pw - 10.0, p_top + 50.0),
			Vector2(px + pw, base_y)
		])
		chunk.add_child(p_body)

		var p_edge := Line2D.new()
		p_edge.width = 2.0
		p_edge.default_color = edge_col
		p_edge.points = PackedVector2Array([
			Vector2(px + 25.0, p_top),
			Vector2(px + pw - 25.0, p_top)
		])
		chunk.add_child(p_edge)

		var chan := Line2D.new()
		chan.width = 4.0
		chan.default_color = Color(0.0, 0.9, 1.0, 0.85) if is_cyan else Color(1.0, 0.1, 0.6, 0.85)
		chan.points = PackedVector2Array([
			Vector2(px + (pw * 0.5), base_y),
			Vector2(px + (pw * 0.5), p_top + 20.0)
		])
		chunk.add_child(chan)
		if is_cyan:
			_phase_neon_items_blue.append(chan)
		else:
			_phase_neon_items_magenta.append(chan)

	# 2. CONVERGING POWER CONDUITS STREAMING INTO ENGINE
	var left_conduit := Line2D.new()
	left_conduit.width = 3.5
	left_conduit.default_color = Color(0.0, 0.9, 1.0, 0.85)
	left_conduit.points = PackedVector2Array([
		Vector2(500.0, 340.0),
		Vector2(700.0, 340.0),
		Vector2(750.0, 360.0),
		Vector2(845.0, 360.0)
	])
	chunk.add_child(left_conduit)
	_phase_neon_items_blue.append(left_conduit)

	var right_conduit := Line2D.new()
	right_conduit.width = 3.5
	right_conduit.default_color = Color(1.0, 0.1, 0.6, 0.85)
	right_conduit.points = PackedVector2Array([
		Vector2(1580.0, 340.0),
		Vector2(1220.0, 340.0),
		Vector2(1170.0, 360.0),
		Vector2(1075.0, 360.0)
	])
	chunk.add_child(right_conduit)
	_phase_neon_items_magenta.append(right_conduit)

	# 3. THE COLOSSAL PHASE ENGINE (Centerpiece of World 5)
	var engine_center := Vector2(960.0, 340.0)

	var pedestal := Polygon2D.new()
	pedestal.color = Color(0.04, 0.045, 0.07, 0.98)
	pedestal.polygon = PackedVector2Array([
		Vector2(840.0, base_y),
		Vector2(880.0, 480.0),
		Vector2(1040.0, 480.0),
		Vector2(1080.0, base_y)
	])
	chunk.add_child(pedestal)

	var ceiling_clamp := Polygon2D.new()
	ceiling_clamp.color = Color(0.04, 0.045, 0.07, 0.98)
	ceiling_clamp.polygon = PackedVector2Array([
		Vector2(870.0, 40.0),
		Vector2(890.0, 200.0),
		Vector2(1030.0, 200.0),
		Vector2(1050.0, 40.0)
	])
	chunk.add_child(ceiling_clamp)

	# Animated Ring 1: Outer Clockwise Containment Ring (R = 115)
	var ring1_node := Node2D.new()
	ring1_node.position = engine_center
	chunk.add_child(ring1_node)
	_animated_engine_rings_cw.append(ring1_node)

	var ring1 := Line2D.new()
	ring1.width = 3.0
	ring1.default_color = Color(0.2, 0.7, 1.0, 0.8)
	var r1_pts := PackedVector2Array()
	for s in range(33):
		var ang: float = float(s) / 32.0 * TAU
		r1_pts.append(Vector2(cos(ang) * 115.0, sin(ang) * 115.0))
	ring1.points = r1_pts
	ring1_node.add_child(ring1)

	for cb in range(4):
		var ang: float = float(cb) * (PI * 0.5)
		var bracket := ColorRect.new()
		bracket.color = Color(0.8, 0.95, 1.0, 0.9)
		bracket.position = Vector2(cos(ang) * 115.0 - 5.0, sin(ang) * 115.0 - 5.0)
		bracket.size = Vector2(10.0, 10.0)
		ring1_node.add_child(bracket)

	# Animated Ring 2: Middle Counter-Clockwise Ring (R = 86)
	var ring2_node := Node2D.new()
	ring2_node.position = engine_center
	chunk.add_child(ring2_node)
	_animated_engine_rings_ccw.append(ring2_node)

	var ring2 := Line2D.new()
	ring2.width = 2.4
	ring2.default_color = Color(0.9, 0.15, 0.7, 0.85)
	var r2_pts := PackedVector2Array()
	for s in range(25):
		var ang: float = float(s) / 24.0 * TAU
		r2_pts.append(Vector2(cos(ang) * 86.0, sin(ang) * 86.0))
	ring2.points = r2_pts
	ring2_node.add_child(ring2)
	_phase_neon_items_magenta.append(ring2)

	# Animated Ring 3: Inner Clockwise High-Intensity Energy Ring (R = 60)
	var ring3_node := Node2D.new()
	ring3_node.position = engine_center
	chunk.add_child(ring3_node)
	_animated_engine_rings_cw.append(ring3_node)

	var ring3 := Line2D.new()
	ring3.width = 1.8
	ring3.default_color = Color(0.7, 0.95, 1.0, 0.9)
	var r3_pts := PackedVector2Array()
	for s in range(21):
		var ang: float = float(s) / 20.0 * TAU
		r3_pts.append(Vector2(cos(ang) * 60.0, sin(ang) * 60.0))
	ring3.points = r3_pts
	ring3_node.add_child(ring3)

	# DUAL-PHASE GEOMETRIC DIAMOND ENGINE CORE
	var core_node := Node2D.new()
	core_node.position = engine_center
	chunk.add_child(core_node)
	_animated_engine_cores.append(core_node)

	var left_diamond := Polygon2D.new()
	left_diamond.color = Color(0.0, 0.9, 1.0, 0.95)
	left_diamond.polygon = PackedVector2Array([
		Vector2(0.0, -32.0),
		Vector2(-24.0, 0.0),
		Vector2(0.0, 32.0)
	])
	core_node.add_child(left_diamond)
	_phase_neon_items_blue.append(left_diamond)

	var right_diamond := Polygon2D.new()
	right_diamond.color = Color(1.0, 0.1, 0.6, 0.95)
	right_diamond.polygon = PackedVector2Array([
		Vector2(0.0, -32.0),
		Vector2(24.0, 0.0),
		Vector2(0.0, 32.0)
	])
	core_node.add_child(right_diamond)
	_phase_neon_items_magenta.append(right_diamond)

	var nexus := Polygon2D.new()
	nexus.color = Color(1.0, 1.0, 1.0, 1.0)
	nexus.polygon = PackedVector2Array([
		Vector2(0.0, -12.0),
		Vector2(10.0, 0.0),
		Vector2(0.0, 12.0),
		Vector2(-10.0, 0.0)
	])
	core_node.add_child(nexus)


func _setup_core_chamber_near_layer(theme: WorldThemeData, target_layer: Node2D = near_transit_layer, drone_list: Array = _transit_drones) -> void:
	var upper_gantry := ColorRect.new()
	upper_gantry.color = Color(0.03, 0.035, 0.05, 0.88)
	upper_gantry.position = Vector2(-200.0, 50.0)
	upper_gantry.size = Vector2(2800.0, 12.0)
	target_layer.add_child(upper_gantry)

	var lower_gantry := ColorRect.new()
	lower_gantry.color = Color(0.03, 0.035, 0.05, 0.88)
	lower_gantry.position = Vector2(-200.0, 640.0)
	lower_gantry.size = Vector2(2800.0, 12.0)
	target_layer.add_child(lower_gantry)

	var packet_configs: Array = [
		{ "y": 120.0, "speed": 180.0, "initial_x": 450.0, "color": Color(0.0, 0.9, 1.0, 0.9) },
		{ "y": 220.0, "speed": 220.0, "initial_x": 1150.0, "color": Color(1.0, 0.2, 0.7, 0.9) },
		{ "y": 280.0, "speed": 160.0, "initial_x": 1720.0, "color": Color(0.0, 0.9, 1.0, 0.9) }
	]

	for cfg in packet_configs:
		var node := Node2D.new()
		node.position = Vector2(cfg["initial_x"], cfg["y"])

		var pkt := Polygon2D.new()
		pkt.color = cfg["color"]
		pkt.polygon = PackedVector2Array([
			Vector2(-12.0, 0.0),
			Vector2(0.0, -4.0),
			Vector2(12.0, 0.0),
			Vector2(0.0, 4.0)
		])
		node.add_child(pkt)

		var trail := Line2D.new()
		trail.width = 2.0
		trail.default_color = cfg["color"]
		trail.points = PackedVector2Array([Vector2(-12.0, 0.0), Vector2(-34.0, 0.0)])
		node.add_child(trail)

		target_layer.add_child(node)

		drone_list.append({
			"node": node,
			"base_speed": cfg["speed"],
			"y_pos": cfg["y"],
			"wave_offset": randf() * TAU
		})


# ==============================================================================
# COMMON UTILITIES & RUNTIME BEHAVIORS
# ==============================================================================

## Updates transit drone / floating debris positions and wraps them around off-screen.
func _update_transit_drones(game_speed: float, delta: float) -> void:
	_update_drones_list(_transit_drones, game_speed, delta)


## Updates any drone / floating prop tracking list.
func _update_drones_list(drones: Array, game_speed: float, delta: float) -> void:
	for drone in drones:
		var node: Node2D = drone.get("node", null)
		if not is_instance_valid(node):
			continue
		var speed: float = drone["base_speed"] + (game_speed * 0.25)
		node.position.x -= speed * delta

		# Gentle vertical float
		drone["wave_offset"] += 2.0 * delta
		node.position.y = drone["y_pos"] + (sin(drone["wave_offset"]) * 4.0)

		# Wrap around when completely off-screen left
		if node.position.x < -100.0:
			node.position.x = CHUNK_WIDTH + randf_range(50.0, 350.0)



## Smoothly updates atmospheric haze, moon modulation, particles, and phase neons according to player phase.
func _update_ambient_phase(phase: int, animate: bool) -> void:
	if not current_theme:
		return

	var target_floor_color: Color
	var target_ceiling_color: Color
	var blue_col: Color = current_theme.ambient_haze_blue
	var magenta_col: Color = current_theme.ambient_haze_magenta
	var haze_scale: float = 1.6 if is_overcharged else 1.0
	var moon_alpha: float = 0.65 if is_overcharged else 0.40

	if phase == PhaseManager.Phase.BLUE:
		target_floor_color = Color(blue_col.r, blue_col.g, blue_col.b, minf(1.0, blue_col.a * haze_scale))
		target_ceiling_color = Color(magenta_col.r, magenta_col.g, magenta_col.b, minf(1.0, 0.03 * haze_scale))
	else:
		target_floor_color = Color(blue_col.r, blue_col.g, blue_col.b, minf(1.0, 0.03 * haze_scale))
		target_ceiling_color = Color(magenta_col.r, magenta_col.g, magenta_col.b, minf(1.0, magenta_col.a * haze_scale))

	var blue_alpha: float = 1.0 if phase == PhaseManager.Phase.BLUE else 0.45
	var mag_alpha: float = 1.0 if phase == PhaseManager.Phase.MAGENTA else 0.45

	if animate and is_inside_tree():
		var tween: Tween = create_tween().set_parallel(true)
		tween.tween_property(floor_ambient, "color", target_floor_color, 0.25)
		tween.tween_property(ceiling_ambient, "color", target_ceiling_color, 0.25)

		if cyber_moon and cyber_moon.visible:
			var moon_target: Color = blue_col if phase == PhaseManager.Phase.BLUE else magenta_col
			moon_target.a = moon_alpha
			tween.tween_property(cyber_moon, "modulate", moon_target, 0.3)

		if ambient_particles:
			var part_col: Color = Color(0.2, 0.85, 1.0, 0.45 if is_overcharged else 0.35) if phase == PhaseManager.Phase.BLUE else Color(1.0, 0.2, 0.6, 0.45 if is_overcharged else 0.35)
			tween.tween_property(ambient_particles, "color", part_col, 0.3)

		for item in _phase_neon_items_blue:
			if is_instance_valid(item):
				tween.tween_property(item, "modulate:a", blue_alpha, 0.25)

		for item in _phase_neon_items_magenta:
			if is_instance_valid(item):
				tween.tween_property(item, "modulate:a", mag_alpha, 0.25)
	else:
		if floor_ambient:
			floor_ambient.color = target_floor_color
		if ceiling_ambient:
			ceiling_ambient.color = target_ceiling_color
		if cyber_moon and cyber_moon.visible:
			var moon_target: Color = blue_col if phase == PhaseManager.Phase.BLUE else magenta_col
			moon_target.a = moon_alpha
			cyber_moon.modulate = moon_target
		if ambient_particles:
			ambient_particles.color = Color(0.2, 0.85, 1.0, 0.45 if is_overcharged else 0.35) if phase == PhaseManager.Phase.BLUE else Color(1.0, 0.2, 0.6, 0.45 if is_overcharged else 0.35)

		for item in _phase_neon_items_blue:
			if is_instance_valid(item):
				item.modulate.a = blue_alpha
		for item in _phase_neon_items_magenta:
			if is_instance_valid(item):
				item.modulate.a = mag_alpha
