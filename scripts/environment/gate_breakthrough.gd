## Cinematic Gate Breakthrough Animation Controller.
## Orchestrates the 5-phase visual sequence when the player breaks through
## the dimensional extraction gate to achieve campaign victory.
##
## Phase 1: Approach & Impact (0.00s - 0.18s) - Runner reaches gate face, sharp restrained contact flare, short camera impulse.
## Phase 2: Dimensional Fracture (0.18s - 0.50s) - Dimensional mirror barrier displays radial spiderweb stress fractures propagating across the glass pane.
## Phase 3: Slow-Motion Breakthrough Dash & Shatter (0.50s - 1.05s) - Physical glass pane shatters into 32 faceted fragments parting vertically while runner simultaneously surges through the breach in a slow-motion dash with 3 subtle afterimage trails.
## Phase 4: Emergence & Settle (1.05s - 1.35s) - Runner emerges past the gate threshold as shattered fragments tumble and fade behind them.
## Phase 5: Victory Reveal (1.35s - 1.45s) - Clean restoration and seamless handoff to existing campaign victory flow.
class_name GateBreakthrough
extends Node2D


signal breakthrough_finished

## Time scaling multiplier (1.0 = normal cinematic, <1.0 = accelerated for automated tests).
var duration_scale: float = 1.0

# Base durations (in seconds at duration_scale = 1.0)
const BASE_P1_DURATION: float = 0.18
const BASE_P2_DURATION: float = 0.32
const BASE_P3_DURATION: float = 0.55
const BASE_P4_DURATION: float = 0.30

var _p1_dur: float = BASE_P1_DURATION
var _p2_dur: float = BASE_P2_DURATION
var _p3_dur: float = BASE_P3_DURATION
var _p4_dur: float = BASE_P4_DURATION

var _target_game: Node2D = null
var _target_gate: ExtractionGate = null
var _target_player: CharacterBody2D = null
var _victory_results: Dictionary = {}

# Visual Node references
var _glass_barrier: Node2D = null
var _impact_node: Node2D = null
var _shockwave_ring: Line2D = null
var _fracture_container: Node2D = null
var _shards_container: Node2D = null
var _afterimages_container: Node2D = null
var _sparks_particles: CPUParticles2D = null
var _player_trail_burst: CPUParticles2D = null

# Active shard simulation data: Array of Dictionaries {node, vel: Vector2, rot_speed: float}
var _active_shards: Array[Dictionary] = []
var _is_shattering: bool = false

# Camera shake state
var _camera_shake_timer: float = 0.0
var _camera_shake_magnitude: float = 0.0

var _main_tween: Tween = null
var _is_running: bool = false
var _ghost_shader: Shader = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 4
	_build_scene_hierarchy()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_cleanup()


func _exit_tree() -> void:
	_cleanup()


func _process(delta: float) -> void:
	# Update camera shake if active
	if _camera_shake_timer > 0.0 and is_instance_valid(_target_game):
		_camera_shake_timer -= delta
		var damp: float = clampf(_camera_shake_timer / 0.12, 0.0, 1.0)
		var offset := Vector2(
			randf_range(-_camera_shake_magnitude, _camera_shake_magnitude) * damp,
			randf_range(-_camera_shake_magnitude, _camera_shake_magnitude) * damp
		)
		_target_game.position = offset
	elif is_instance_valid(_target_game) and _target_game.position != Vector2.ZERO:
		_target_game.position = Vector2.ZERO

	# Simulate active crystal shards tumbling in slow-motion behind the dashing runner
	if _is_shattering and not _active_shards.is_empty():
		for s in _active_shards:
			var node: Node2D = s["node"]
			if is_instance_valid(node):
				node.position += s["vel"] * delta
				node.rotation += s["rot_speed"] * delta
				# Air resistance and gravitational decay
				s["vel"].x = move_toward(s["vel"].x, 50.0, 160.0 * delta)
				s["vel"].y += 120.0 * delta


## Constructs visual containers, particle emitters, and geometry for the sequence.
func _build_scene_hierarchy() -> void:
	# 1. Dimensional Glass Barrier container (fallback / reference)
	_glass_barrier = Node2D.new()
	_glass_barrier.name = "GlassBarrier"
	_glass_barrier.visible = false
	add_child(_glass_barrier)

	# 2. Fracture Container (radial & web stress cracks)
	_fracture_container = Node2D.new()
	_fracture_container.name = "FractureContainer"
	add_child(_fracture_container)

	# 3. Crystal Shards Container (32 faceted polygonal glass pieces)
	_shards_container = Node2D.new()
	_shards_container.name = "ShardsContainer"
	add_child(_shards_container)

	# 4. Afterimages Container (restrained runner ghost silhouettes)
	_afterimages_container = Node2D.new()
	_afterimages_container.name = "AfterimagesContainer"
	_afterimages_container.z_index = -1
	add_child(_afterimages_container)

	# 5. Shockwave Ring (restrained, thin 1.5px micro-pulse)
	_shockwave_ring = Line2D.new()
	_shockwave_ring.name = "ShockwaveRing"
	_shockwave_ring.width = 1.5
	_shockwave_ring.default_color = Color(0.4, 0.95, 1.0, 0.0)
	_shockwave_ring.closed = true
	var ring_pts := PackedVector2Array()
	const SEGMENTS: int = 32
	for i in range(SEGMENTS):
		var ang: float = (float(i) / float(SEGMENTS)) * TAU
		ring_pts.append(Vector2(cos(ang) * 16.0, sin(ang) * 16.0))
	_shockwave_ring.points = ring_pts
	_shockwave_ring.visible = false
	add_child(_shockwave_ring)

	# 6. Impact Flare & Core Glow (restrained, sharp contact point)
	_impact_node = Node2D.new()
	_impact_node.name = "ImpactNode"
	_impact_node.visible = false
	_build_impact_flare(_impact_node)
	add_child(_impact_node)

	# 7. Restrained Crystalline Sparks
	_sparks_particles = CPUParticles2D.new()
	_sparks_particles.name = "SparkParticles"
	_sparks_particles.emitting = false
	_sparks_particles.one_shot = true
	_sparks_particles.amount = 14
	_sparks_particles.lifetime = 0.28
	_sparks_particles.explosiveness = 1.0
	_sparks_particles.spread = 180.0
	_sparks_particles.gravity = Vector2(0, 100)
	_sparks_particles.initial_velocity_min = 60.0
	_sparks_particles.initial_velocity_max = 160.0
	_sparks_particles.scale_amount_min = 1.5
	_sparks_particles.scale_amount_max = 2.5
	_sparks_particles.color = Color(0.2, 0.9, 1.0, 0.85)
	add_child(_sparks_particles)

	# 8. Runner Speed Streaks
	_player_trail_burst = CPUParticles2D.new()
	_player_trail_burst.name = "PlayerTrailBurst"
	_player_trail_burst.emitting = false
	_player_trail_burst.amount = 12
	_player_trail_burst.lifetime = 0.25
	_player_trail_burst.gravity = Vector2(-200, 0)
	_player_trail_burst.initial_velocity_min = 20.0
	_player_trail_burst.initial_velocity_max = 60.0
	_player_trail_burst.scale_amount_min = 1.5
	_player_trail_burst.scale_amount_max = 3.0
	add_child(_player_trail_burst)


## Creates the restrained, sharp contact flare at the impact point.
func _build_impact_flare(parent: Node2D) -> void:
	# Small concentrated cyan aura (radius 16px)
	var aura := Polygon2D.new()
	aura.name = "Aura"
	aura.color = Color(0.0, 0.85, 1.0, 0.35)
	var aura_pts := PackedVector2Array()
	for i in range(16):
		var a: float = (float(i) / 16.0) * TAU
		aura_pts.append(Vector2(cos(a) * 16.0, sin(a) * 16.0))
	aura.polygon = aura_pts
	parent.add_child(aura)

	# Inner diamond core (8px, white-hot center)
	var core := Polygon2D.new()
	core.name = "Core"
	core.color = Color(1.0, 1.0, 1.0, 0.95)
	core.polygon = PackedVector2Array([
		Vector2(0, -8), Vector2(4, 0),
		Vector2(0, 8), Vector2(-4, 0)
	])
	parent.add_child(core)

	# Sharp horizontal magenta flare line (28px long, 1.5px wide)
	var flare_line := Line2D.new()
	flare_line.name = "FlareLine"
	flare_line.width = 1.5
	flare_line.default_color = Color(1.0, 0.25, 0.70, 0.90)
	flare_line.points = PackedVector2Array([Vector2(-14, 0), Vector2(14, 0)])
	parent.add_child(flare_line)


## Starts the cinematic breakthrough sequence.
func start_breakthrough(game: Node2D, gate: ExtractionGate, player: CharacterBody2D, results: Dictionary) -> void:
	if _is_running:
		return
	_is_running = true

	_p1_dur = BASE_P1_DURATION * duration_scale
	_p2_dur = BASE_P2_DURATION * duration_scale
	_p3_dur = BASE_P3_DURATION * duration_scale
	_p4_dur = BASE_P4_DURATION * duration_scale

	_target_game = game
	_target_gate = gate
	_target_player = player
	_victory_results = results

	# Freeze gate scrolling and world scrolling during the cinematic
	if is_instance_valid(gate):
		gate.is_scrolling = false
	GameManager.is_cinematic = true
	GameManager.game_speed = 0.0

	# Align breakthrough effect directly at the extraction gate's world position
	global_position = gate.global_position

	# Lock player movement and grant cinematic invulnerability
	if player.has_method("start_gate_breakthrough"):
		player.start_gate_breakthrough()
	else:
		player.is_invulnerable = true
		player.velocity = Vector2.ZERO

	# Contact point is at the front surface of the glass pane (x = -32 relative to gate center)
	var impact_pt := Vector2(gate.global_position.x - 30.0, player.global_position.y)

	_impact_node.global_position = impact_pt
	_shockwave_ring.global_position = impact_pt
	_sparks_particles.global_position = impact_pt

	# Build fracture network branching from impact point across gate glass pane
	_generate_spiderweb_fracture(impact_pt)

	_run_cinematic_timeline(impact_pt)


## Coordinates the 5 sequential stages with clean tween interpolation.
func _run_cinematic_timeline(impact_pt: Vector2) -> void:
	if _main_tween and _main_tween.is_valid():
		_main_tween.kill()
	_main_tween = create_tween()

	var impact_x: float = _target_gate.global_position.x - 30.0 if is_instance_valid(_target_gate) else impact_pt.x
	var exit_x: float = _target_gate.global_position.x + 190.0 if is_instance_valid(_target_gate) else (impact_pt.x + 220.0)

	# ==========================================================================
	# PHASE 1: APPROACH & IMPACT (0.00s -> P1_DUR)
	# ==========================================================================
	_main_tween.tween_callback(func():
		_impact_node.visible = true
		_impact_node.scale = Vector2(0.4, 0.4)
		_impact_node.modulate.a = 1.0

		# Audio: Harmonic energy chime on barrier impact
		if AudioManager:
			AudioManager.play_core_collect()

		# Short, restrained camera impulse (3px magnitude)
		_camera_shake_magnitude = 3.0
		_camera_shake_timer = _p1_dur * 0.6
	)

	# Flash scales up slightly and quickly fades out
	_main_tween.parallel().tween_property(_impact_node, "scale", Vector2(1.0, 1.0), _p1_dur * 0.4)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_main_tween.parallel().tween_property(_impact_node, "modulate:a", 0.0, _p1_dur)\
		.set_ease(Tween.EASE_IN)

	# Align player snugly against the front face of the glass barrier
	if is_instance_valid(_target_player):
		_main_tween.parallel().tween_property(_target_player, "global_position:x", impact_x, _p1_dur)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# ==========================================================================
	# PHASE 2: DIMENSIONAL FRACTURE (P1_DUR -> P1_DUR + P2_DUR)
	# ==========================================================================
	_main_tween.tween_callback(func():
		_impact_node.visible = false

		# Reveal branching stress fractures rapidly spreading across the glass surface
		for child in _fracture_container.get_children():
			if child is Line2D:
				child.visible = true
				child.modulate.a = 0.0
				var crack_tw := create_tween()
				crack_tw.tween_property(child, "modulate:a", 1.0, _p2_dur * 0.4)\
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

		# Gate's glass pane pulses with internal electric stress along the fractures
		if is_instance_valid(_target_gate) and _target_gate.glass_pane:
			var stress_tw := create_tween().set_loops(3)
			stress_tw.tween_property(_target_gate.glass_pane, "modulate:a", 0.90, _p2_dur * 0.16)
			stress_tw.tween_property(_target_gate.glass_pane, "modulate:a", 0.40, _p2_dur * 0.16)
	)

	_main_tween.tween_interval(_p2_dur)

	# ==========================================================================
	# PHASE 3: SLOW-MOTION BREAKTHROUGH DASH & SHATTER (P1+P2 -> P1+P2+P3)
	# ==========================================================================
	_main_tween.tween_callback(func():
		# 1. Dimensional glass barrier shatters
		if is_instance_valid(_target_gate):
			_target_gate.hide_barrier()
		if _fracture_container:
			_fracture_container.visible = false

		# 2. Audio: Sharp crystalline mirror shatter & dash whoosh
		if AudioManager:
			AudioManager.play_shield_break()
			AudioManager.play_flip()

		# 3. Restrained micro-pulse shockwave ring (thin 1.5px line, expands only to 40px radius)
		if _shockwave_ring:
			_shockwave_ring.visible = true
			_shockwave_ring.scale = Vector2(0.2, 0.2)
			_shockwave_ring.default_color = Color(0.5, 0.95, 1.0, 0.80)
			var shock_tw := create_tween().set_parallel(true)
			shock_tw.tween_property(_shockwave_ring, "scale", Vector2(2.5, 2.5), _p3_dur * 0.22)\
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			shock_tw.tween_property(_shockwave_ring, "default_color:a", 0.0, _p3_dur * 0.22)\
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

		# 4. Restrained sparks burst at breach point
		if _sparks_particles:
			_sparks_particles.restart()

		# 5. Spawn 32 faceted glass mirror shards that physically explode outward to clear runner's breach
		_spawn_crystal_shards(impact_pt)
		_is_shattering = true

		# Restrained camera impulse on rupture (4px)
		_camera_shake_magnitude = 4.0
		_camera_shake_timer = _p3_dur * 0.25
	)

	# Runner surges forward through the breach in a synchronized breakthrough dash
	if is_instance_valid(_target_player):
		_main_tween.parallel().tween_property(_target_player, "global_position:x", exit_x, _p3_dur)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		# Spawn 3 subtle afterimage ghost silhouettes along the dash trajectory
		_main_tween.parallel().tween_callback(_spawn_player_afterimage).set_delay(_p3_dur * 0.12)
		_main_tween.parallel().tween_callback(_spawn_player_afterimage).set_delay(_p3_dur * 0.30)
		_main_tween.parallel().tween_callback(_spawn_player_afterimage).set_delay(_p3_dur * 0.50)

	_main_tween.tween_interval(_p3_dur)

	# ==========================================================================
	# PHASE 4: EMERGENCE & SETTLE (P1+P2+P3 -> P1+P2+P3+P4)
	# ==========================================================================
	_main_tween.tween_callback(func():
		# Fade out crystal shards tumbling behind the runner
		var fade_tw := create_tween()
		fade_tw.tween_property(_shards_container, "modulate:a", 0.0, _p4_dur * 0.8)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	)

	_main_tween.tween_interval(_p4_dur)

	# ==========================================================================
	# PHASE 5: VICTORY REVEAL & HANDOFF
	# ==========================================================================
	_main_tween.tween_callback(func():
		_finish_cinematic()
	)


## Generates procedural spiderweb fracture lines radiating from impact point across the glass pane.
func _generate_spiderweb_fracture(impact_pt: Vector2) -> void:
	for child in _fracture_container.get_children():
		child.queue_free()

	# Gate local bounds: width = 64px (±32px), height = 640px (±320px)
	var local_impact := to_local(impact_pt)
	local_impact.x = clampf(local_impact.x, -30.0, 30.0)

	const PRIMARY_BRANCHES: int = 14
	for b in range(PRIMARY_BRANCHES):
		var line := Line2D.new()
		line.width = 1.8
		line.antialiased = true
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND

		# Alternate cyan, magenta, and white highlights
		if b % 3 == 0:
			line.default_color = Color(0.0, 0.85, 1.0, 0.95) # Cyan
		elif b % 3 == 1:
			line.default_color = Color(1.0, 0.22, 0.68, 0.95) # Magenta
		else:
			line.default_color = Color(0.95, 0.98, 1.0, 1.0) # White core

		# Direction: half spread up (-Y), half spread down (+Y)
		var base_angle: float
		if b < 7:
			base_angle = -PI * 0.5 + ((float(b) - 3.0) * (PI / 8.0))
		else:
			base_angle = PI * 0.5 + ((float(b - 7) - 3.0) * (PI / 8.0))

		var pts := PackedVector2Array([local_impact])
		var cur_pt := local_impact
		var seg_count: int = randi_range(4, 6)

		for s in range(seg_count):
			var step_len: float = randf_range(30.0, 55.0)
			var angle_dev: float = randf_range(-0.30, 0.30)
			var cur_angle: float = base_angle + angle_dev
			cur_pt += Vector2(cos(cur_angle) * step_len, sin(cur_angle) * step_len)
			cur_pt.x = clampf(cur_pt.x, -32.0, 32.0)
			pts.append(cur_pt)

		line.points = pts
		line.visible = false
		_fracture_container.add_child(line)

		# Add transverse connecting ribs to create realistic spiderweb glass cracks
		if pts.size() >= 3 and b % 2 == 0:
			var rib := Line2D.new()
			rib.width = 1.2
			rib.default_color = line.default_color.lightened(0.2)
			var sub_pt: Vector2 = pts[randi_range(1, pts.size() - 2)]
			var lateral_dir: float = 1.0 if (randf() > 0.5) else -1.0
			var rib_pts := PackedVector2Array([
				sub_pt,
				Vector2(clampf(sub_pt.x + lateral_dir * randf_range(10.0, 24.0), -32.0, 32.0), sub_pt.y + randf_range(-14.0, 14.0))
			])
			rib.points = rib_pts
			rib.visible = false
			_fracture_container.add_child(rib)


## Spawns 32 faceted polygonal crystal shards that physically compose the glass barrier.
func _spawn_crystal_shards(impact_pt: Vector2) -> void:
	_active_shards.clear()
	for child in _shards_container.get_children():
		child.queue_free()

	_shards_container.modulate.a = 1.0
	var local_impact := to_local(impact_pt)

	# Partition the 64px x 640px glass pane into 16 vertical bands, each cut into 2 faceted shards (16 * 2 = 32 shards)
	const BANDS: int = 16
	const BAND_HEIGHT: float = 640.0 / float(BANDS) # 40.0 px per band

	for k in range(BANDS):
		var y0: float = -320.0 + float(k) * BAND_HEIGHT
		var y1: float = y0 + BAND_HEIGHT
		var x_cut: float = randf_range(-12.0, 12.0)
		var y_cut: float = y0 + (BAND_HEIGHT * 0.5) + randf_range(-6.0, 6.0)

		# Scale factor for 40-50% dimension reduction with natural per-shard variation
		var dy_impact: float = abs(y_cut - local_impact.y)
		var scale_a: float = randf_range(0.44, 0.54) if (dy_impact < 90.0) else randf_range(0.50, 0.60)
		var scale_b: float = randf_range(0.44, 0.54) if (dy_impact < 90.0) else randf_range(0.50, 0.60)

		# Shard A (Left facet)
		var poly_a := PackedVector2Array([
			Vector2(-32.0, y0),
			Vector2(x_cut, y0),
			Vector2(x_cut, y_cut),
			Vector2(-32.0, y1)
		])
		_create_glass_shard(_scale_polygon(poly_a, scale_a), y_cut, local_impact, k * 2)

		# Shard B (Right facet)
		var poly_b := PackedVector2Array([
			Vector2(x_cut, y0),
			Vector2(32.0, y0),
			Vector2(32.0, y1),
			Vector2(x_cut, y_cut)
		])
		_create_glass_shard(_scale_polygon(poly_b, scale_b), y_cut, local_impact, k * 2 + 1)


## Scales polygon vertices toward its centroid to achieve delicate glass shard dimensions.
func _scale_polygon(verts: PackedVector2Array, scale_factor: float) -> PackedVector2Array:
	if verts.is_empty():
		return verts
	var center := Vector2.ZERO
	for pt in verts:
		center += pt
	center /= float(verts.size())

	var scaled := PackedVector2Array()
	for pt in verts:
		scaled.append(center + (pt - center) * scale_factor)
	return scaled


## Creates and launches an individual glass shard polygon with specular edge highlight.
func _create_glass_shard(verts: PackedVector2Array, y_mid: float, local_impact: Vector2, idx: int) -> void:
	var shard := Polygon2D.new()
	shard.polygon = verts

	# Color styling from reference art: Cyan, Magenta, Electric Blue with lighter, crisper glass transparency
	var col: Color
	if idx % 3 == 0:
		col = Color(0.0, 0.85, 1.0, 0.78) # Cyan
	elif idx % 3 == 1:
		col = Color(1.0, 0.20, 0.65, 0.78) # Magenta
	else:
		col = Color(0.25, 0.55, 1.0, 0.78) # Electric Blue

	shard.color = col

	# Specular glass edge line (delicate, crisp highlight)
	var edge := Line2D.new()
	edge.width = 0.9
	edge.default_color = Color(1.0, 1.0, 1.0, 0.75)
	edge.points = PackedVector2Array([verts[0], verts[1]])
	shard.add_child(edge)

	# Initial position matches the physical gate pane
	shard.position = Vector2.ZERO
	_shards_container.add_child(shard)

	# Outward velocity: shards near impact burst forward and outward to clear the breach
	var dy: float = abs(y_mid - local_impact.y)
	var forward_speed: float
	var vy: float

	if dy < 80.0:
		# Direct impact zone: blow wide open vertically
		forward_speed = randf_range(280.0, 440.0)
		vy = randf_range(-180.0, -340.0) if (y_mid < local_impact.y) else randf_range(180.0, 340.0)
	elif dy < 180.0:
		# Mid-elevation shards
		forward_speed = randf_range(200.0, 320.0)
		vy = randf_range(-100.0, -240.0) if (y_mid < local_impact.y) else randf_range(100.0, 240.0)
	else:
		# Outer boundaries: disperse and tumble
		forward_speed = randf_range(140.0, 240.0)
		vy = randf_range(-50.0, -150.0) if (y_mid < local_impact.y) else randf_range(50.0, 150.0)

	var vel := Vector2(forward_speed, vy)
	var rot_speed: float = randf_range(-6.0, 6.0)

	_active_shards.append({
		"node": shard,
		"vel": vel,
		"rot_speed": rot_speed
	})


func _get_ghost_shader() -> Shader:
	if not _ghost_shader:
		_ghost_shader = Shader.new()
		_ghost_shader.code = """shader_type canvas_item;
uniform vec4 ghost_color : source_color = vec4(0.0, 0.85, 1.0, 0.65);
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.1) {
		discard;
	}
	COLOR = vec4(ghost_color.rgb, tex.a * ghost_color.a * COLOR.a);
}"""
	return _ghost_shader


## Spawns a restrained afterimage ghost silhouette of the runner along the breakthrough dash trajectory.
func _spawn_player_afterimage() -> void:
	if not is_instance_valid(_target_player):
		return
	var sprite: Sprite2D = _target_player.get_node_or_null("Visuals/RunnerSprite")
	if not sprite or not sprite.texture:
		return

	var ghost := Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.scale = sprite.global_scale
	ghost.rotation = sprite.global_rotation

	# Add to container FIRST so global_position aligns with the scene tree
	_afterimages_container.add_child(ghost)
	ghost.global_position = sprite.global_position

	# Create ghost silhouette material tinted with active phase color
	var smat := ShaderMaterial.new()
	smat.shader = _get_ghost_shader()
	var p_color: Color = PhaseManager.get_current_color()
	smat.set_shader_parameter("ghost_color", Color(p_color.r, p_color.g, p_color.b, 0.55))
	ghost.material = smat

	var ghost_tw := create_tween()
	ghost_tw.tween_property(ghost, "modulate:a", 0.0, 0.35 * duration_scale)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ghost_tw.tween_callback(ghost.queue_free)


## Concludes the animation, restores player state, and fires the victory flow.
func _finish_cinematic() -> void:
	if not _is_running:
		return
	_is_running = false
	_is_shattering = false
	GameManager.is_cinematic = false

	# Settle camera offset
	if is_instance_valid(_target_game):
		_target_game.position = Vector2.ZERO

	# Stop particle burst
	if _player_trail_burst:
		_player_trail_burst.emitting = false

	# Restore player controller state
	if is_instance_valid(_target_player):
		if _target_player.has_method("end_gate_breakthrough"):
			_target_player.end_gate_breakthrough()
		_target_player.is_invulnerable = false

	# Hand off to the existing campaign victory flow
	GameManager.trigger_level_victory(_victory_results)

	breakthrough_finished.emit()

	queue_free()


func _cleanup() -> void:
	if _main_tween and _main_tween.is_valid():
		_main_tween.kill()
	if is_instance_valid(_target_game) and _target_game.position != Vector2.ZERO:
		_target_game.position = Vector2.ZERO
	_is_running = false
	_is_shattering = false
	GameManager.is_cinematic = false
