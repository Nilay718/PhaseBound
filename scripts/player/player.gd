## Player character controller.
## Handles gravity, Phase Flip, visual feedback, running cycle, particle bursts, and death.
## Features modular defensive shield absorption and post-hit invulnerability.
extends CharacterBody2D


## Gravity acceleration (pixels per second squared).
const GRAVITY: float = 1800.0

## Initial velocity applied when flipping gravity.
const FLIP_IMPULSE: float = 600.0

## Speed cap to prevent tunneling through floor/ceiling.
const MAX_VELOCITY: float = 1200.0

## Duration of post-hit invulnerability window after shield break (in seconds).
const INVULNERABILITY_DURATION: float = 0.8

## Current gravity direction: 1 = down (floor), -1 = up (ceiling).
var gravity_direction: int = 1

## Whether the player is alive and can act.
var is_alive: bool = true

## Post-hit invulnerability state to prevent immediate re-collision kill.
var is_invulnerable: bool = false
var _invulnerability_timer: float = 0.0

## Cinematic gate breakthrough state.
var is_in_cinematic: bool = false

## Preloaded runner textures for seamless animation state transitions.
const TEX_IDLE = preload("res://assets/sprites/player/runner_idle.png")
const TEX_FLIP = preload("res://assets/sprites/player/runner_flip.png")
const TEX_LAND = preload("res://assets/sprites/player/runner_land.png")

## Preloaded sequential run cycle animation frames (6-frame continuous stride).
const RUN_FRAMES: Array[Texture2D] = [
	preload("res://assets/sprites/player/runner_run_1.png"),
	preload("res://assets/sprites/player/runner_run_2.png"),
	preload("res://assets/sprites/player/runner_run_3.png"),
	preload("res://assets/sprites/player/runner_run_4.png"),
	preload("res://assets/sprites/player/runner_run_5.png"),
	preload("res://assets/sprites/player/runner_run_6.png"),
]
const TEX_RUN = preload("res://assets/sprites/player/runner_run_1.png")

## Reference to the visual container — this node gets flipped and animated.
@onready var visuals: Node2D = $Visuals

## Redesigned cyberpunk runner sprite.
@onready var runner_sprite: Sprite2D = $Visuals/RunnerSprite

## References to polygons for color changes.
@onready var body_polygon: Polygon2D = $Visuals/Body
@onready var head_polygon: Polygon2D = $Visuals/Head
@onready var aura_glow: Polygon2D = $Visuals/AuraGlow
@onready var visor_polygon: Polygon2D = $Visuals/Visor
@onready var core_polygon: Polygon2D = $Visuals/CoreGlow
@onready var legs_polygon: Polygon2D = $Visuals/Legs
@onready var skin_accent: Polygon2D = $Visuals/SkinAccent
@onready var shield_bubble: Node2D = $Visuals/ShieldBubble
@onready var magnet_aura: Node2D = $Visuals/MagnetAura
@onready var chrono_aura: Node2D = $Visuals/ChronoAura
@onready var multiplier_aura: Node2D = $Visuals/MultiplierAura

## Cosmetic skin state.
var current_skin_id: String = "default"
var _current_skin_data: Dictionary = {}

## Particle effects.
@onready var trail_particles: CPUParticles2D = $TrailParticles
@onready var flip_particles: CPUParticles2D = $FlipParticles
@onready var death_particles: CPUParticles2D = $DeathParticles
@onready var shield_break_particles: CPUParticles2D = $ShieldBreakParticles

## Energy Magnet constants.
const MAGNET_RADIUS: float = 600.0
const MAGNET_PULL_SPEED: float = 1200.0

## Active tweens for visuals to prevent stacking on rapid state changes.
var _flip_tween: Tween = null
var _shield_tween: Tween = null
var _multiplier_tween: Tween = null
var _magnet_tween: Tween = null

## Internal timer for running cycle bob and stride lean.
var _run_cycle: float = 0.0

## Running animation progression timer.
var _run_anim_timer: float = 0.0

## Landing recovery animation timer.
var _landing_timer: float = 0.0

## Flip airborne state and frame debounce to prevent duplicate triggers (e.g. simultaneous mouse+touch emulation).
var _is_flipping: bool = false
var _last_flip_frame: int = -1

## Configurable input buffer duration for gravity flips (seconds).
@export var flip_input_buffer_duration: float = 0.10
var _flip_buffer_timer: float = 0.0



func _ready() -> void:
	add_to_group("player")
	up_direction = Vector2.UP
	is_alive = true
	is_invulnerable = false
	_invulnerability_timer = 0.0
	_is_flipping = false
	_last_flip_frame = -1
	_flip_buffer_timer = 0.0

	# Ensure pause/resume clears pending input buffers
	if GameManager:
		if not GameManager.game_paused.is_connected(clear_input_buffer):
			GameManager.game_paused.connect(clear_input_buffer)
		if not GameManager.game_resumed.is_connected(clear_input_buffer):
			GameManager.game_resumed.connect(clear_input_buffer)

	# Ensure visuals container is reset to clean baseline
	if visuals:
		visuals.modulate = Color.WHITE
		visuals.scale = Vector2.ONE

	# Ensure runner sprite material is an independent instance and hit_flash is cleared
	if runner_sprite and runner_sprite.material:
		runner_sprite.material = runner_sprite.material.duplicate()
		if runner_sprite.material is ShaderMaterial:
			(runner_sprite.material as ShaderMaterial).set_shader_parameter("hit_flash", 0.0)

	# Keep unwanted placeholder aura glow polygon hidden from presentation
	if aura_glow:
		aura_glow.visible = false

	# Connect to PhaseManager to maintain authoritative phase color synchronization
	if PhaseManager and not PhaseManager.phase_changed.is_connected(_on_phase_changed):
		PhaseManager.phase_changed.connect(_on_phase_changed)

	# Apply initial cosmetic skin and listen for changes
	if ProgressionManager and not ProgressionManager.skin_equipped.is_connected(_on_skin_equipped):
		ProgressionManager.skin_equipped.connect(_on_skin_equipped)
	apply_skin()

	_connect_power_up_signals()
	if PowerUpManager:
		if PowerUpManager.has_shield():
			_activate_shield_visual()
		else:
			_deactivate_shield_visual(false)
		if PowerUpManager.has_magnet():
			_activate_magnet_visual()
		if PowerUpManager.has_chrono_slow():
			_activate_chrono_visual()
		if PowerUpManager.has_multiplier():
			_activate_multiplier_visual()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_cleanup_all_tweens()


func _exit_tree() -> void:
	_cleanup_all_tweens()


func _physics_process(delta: float) -> void:
	if not is_alive or not GameManager.is_playing:
		if trail_particles and trail_particles.emitting:
			trail_particles.emitting = false
		return

	# Decay flip input buffer timer
	if _flip_buffer_timer > 0.0:
		_flip_buffer_timer -= delta
		if _flip_buffer_timer < 0.0:
			_flip_buffer_timer = 0.0

	# Handle post-hit invulnerability countdown and blinking
	if is_invulnerable and not is_in_cinematic:
		_invulnerability_timer -= delta
		if _invulnerability_timer <= 0.0:
			is_invulnerable = false
			_invulnerability_timer = 0.0
			visuals.modulate.a = 1.0
		else:
			# High-frequency cyberpunk blink during invulnerability
			var blink_tick: int = int(_invulnerability_timer * 18.0)
			visuals.modulate.a = 0.35 if (blink_tick % 2 == 0) else 1.0

	# Update landing recovery timer
	if _landing_timer > 0.0:
		_landing_timer -= delta

	# Apply gravity in the current direction (bypassed during cinematic breakthrough)
	if not is_in_cinematic:
		velocity.y += GRAVITY * gravity_direction * delta

		# Clamp velocity to prevent tunneling
		velocity.y = clampf(velocity.y, -MAX_VELOCITY, MAX_VELOCITY)

		var previously_airborne: bool = not is_on_floor()

		# Move and collide with floor/ceiling
		move_and_slide()

		# Detect touchdown from mid-air to trigger tactile landing recovery animation
		if previously_airborne and is_on_floor():
			_is_flipping = false
			_landing_timer = 0.10
			if runner_sprite:
				runner_sprite.texture = TEX_LAND

		# Execute buffered flip if a valid surface was reached within the buffer window
		if _flip_buffer_timer > 0.0 and is_on_floor() and not _is_flipping and Engine.get_physics_frames() != _last_flip_frame:
			_flip_buffer_timer = 0.0
			phase_flip()

	# Attract nearby eligible collectibles if Energy Magnet is active
	if PowerUpManager and PowerUpManager.has_magnet():
		_process_magnet_attraction(delta)

	# Rotate Chrono dial during active temporal distortion
	if chrono_aura and chrono_aura.visible:
		chrono_aura.rotation += 2.4 * delta

	# Rotate Multiplier ring during active score boost
	if multiplier_aura and multiplier_aura.visible:
		var ring: Line2D = multiplier_aura.get_node_or_null("MultiplierRing")
		if ring:
			ring.rotation += 3.0 * delta

	# Update subtle running animation and footfall dust/spark trail
	_update_running_effects(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not is_alive or not GameManager.is_playing or is_in_cinematic:
		return

	if event.is_echo():
		return

	var is_flip := false
	if event.is_action_pressed("phase_flip"):
		is_flip = true
	elif event is InputEventScreenTouch and event.pressed:
		is_flip = true

	if is_flip:
		var cur_frame := Engine.get_physics_frames()
		if not _is_flipping and cur_frame != _last_flip_frame and is_on_floor():
			_flip_buffer_timer = 0.0
			phase_flip()
			get_viewport().set_input_as_handled()
		else:
			# Buffer the flip request to be executed on landing if within the window
			_flip_buffer_timer = flip_input_buffer_duration
			get_viewport().set_input_as_handled()


func _input(_event: InputEvent) -> void:
	# Deprecated hook: Gameplay inputs are routed through _unhandled_input so that
	# UI controls (e.g. PauseButton) consume mouse/touch events before player flips.
	pass


## Clears any buffered flip request (e.g. on pause, respawn, or run restart).
func clear_input_buffer() -> void:
	_flip_buffer_timer = 0.0


## Execute the Phase Flip: reverse gravity, switch dimension, and trigger visual burst.
## Parameter force: allows bypassing grounded check (used in automated unit testing).
func phase_flip(force: bool = false) -> void:
	_flip_buffer_timer = 0.0
	var cur_frame := Engine.get_physics_frames()
	if not force:
		if _is_flipping or cur_frame == _last_flip_frame or not is_on_floor():
			return

	_is_flipping = true
	_last_flip_frame = cur_frame

	# Reverse gravity direction
	gravity_direction *= -1

	# Tell CharacterBody2D which way is "up" for floor detection
	if gravity_direction == 1:
		up_direction = Vector2.UP
	else:
		up_direction = Vector2.DOWN

	# Launch toward the new surface
	velocity.y = FLIP_IMPULSE * gravity_direction

	# Switch the active phase
	PhaseManager.toggle_phase()
	_update_visual_color()
	AudioManager.play_flip()

	# Switch runner sprite to aerodynamic airborne flip pose
	if runner_sprite:
		runner_sprite.texture = TEX_FLIP

	# Energy burst particles at takeoff
	if flip_particles:
		flip_particles.color = PhaseManager.get_current_color()
		flip_particles.restart()

	# Acrobatic flip animation with squash, stretch, and spring bounce
	if _flip_tween and _flip_tween.is_valid():
		_flip_tween.kill()

	_flip_tween = create_tween().set_parallel(false)
	# Step 1: Launch stretch in jump direction
	_flip_tween.tween_property(visuals, "scale", Vector2(0.8, 1.25 * float(gravity_direction)), 0.06)\
		.set_ease(Tween.EASE_OUT)
	# Step 2: Spring settle into target orientation with elastic bounce
	_flip_tween.tween_property(visuals, "scale", Vector2(1.0, float(gravity_direction)), 0.15)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## Procedural running bob, footfall sparks, and continuous 6-frame running cycle animation.
func _update_running_effects(delta: float) -> void:
	if is_on_floor():
		if runner_sprite:
			if _landing_timer > 0.0:
				runner_sprite.texture = TEX_LAND
			else:
				# Advance continuous 6-frame running stride cycle proportional to gameplay travel speed
				var speed: float = 460.0 if is_in_cinematic else (GameManager.game_speed if (GameManager and GameManager.is_playing) else 340.0)
				var fps: float = clampf(speed * 0.035, 9.0, 24.0)
				_run_anim_timer += delta * fps
				var frame_idx: int = int(_run_anim_timer) % RUN_FRAMES.size()
				runner_sprite.texture = RUN_FRAMES[frame_idx]

		# Advance rhythmic run cycle proportional to game speed
		_run_cycle += delta * (GameManager.game_speed * 0.04)
		var bob_y: float = sin(_run_cycle) * 1.0
		var forward_lean: float = 0.04 * float(gravity_direction)

		visuals.position.y = bob_y
		visuals.rotation = forward_lean

		# Trail particles at runner's contact point
		if trail_particles:
			trail_particles.position.y = 20.0 * float(gravity_direction)
			trail_particles.emitting = true
	else:
		# Mid-air: display aerodynamic flip leap pose, clear bob, and stop ground sparks
		if runner_sprite and runner_sprite.texture != TEX_FLIP:
			runner_sprite.texture = TEX_FLIP

		visuals.position.y = 0.0
		visuals.rotation = 0.0
		if trail_particles and trail_particles.emitting:
			trail_particles.emitting = false


## Called when the player collides with a dangerous obstacle.
func die() -> void:
	if not is_alive or is_in_cinematic:
		return

	# 1. Post-hit invulnerability check
	if is_invulnerable:
		return

	# 2. Defensive Shield absorption check
	if PowerUpManager and PowerUpManager.has_shield():
		_absorb_hit_with_shield()
		return

	# 3. Fatal crash flow
	is_alive = false
	velocity = Vector2.ZERO
	clear_input_buffer()

	if GameManager:
		GameManager.player_damaged.emit()

	if trail_particles:
		trail_particles.emitting = false

	# Flash red on death
	if runner_sprite and runner_sprite.material is ShaderMaterial:
		(runner_sprite.material as ShaderMaterial).set_shader_parameter("hit_flash", 1.0)
	body_polygon.color = Color(1.0, 0.15, 0.15, 1.0)
	head_polygon.color = Color(1.0, 0.35, 0.25, 1.0)
	if aura_glow:
		aura_glow.color = Color(1.0, 0.1, 0.1, 0.45)

	# Trigger digital collapse particle burst
	if death_particles:
		death_particles.restart()

	# Dissolve character into spark cloud
	var death_tween: Tween = create_tween().set_parallel(true)
	death_tween.tween_property(visuals, "scale", Vector2.ZERO, 0.14)\
		.set_ease(Tween.EASE_IN)
	death_tween.tween_property(visuals, "modulate:a", 0.0, 0.14)

	AudioManager.play_death()
	GameManager.trigger_game_over()


## Activates cinematic breakthrough mode. Player cannot flip or die during extraction.
func start_gate_breakthrough() -> void:
	is_in_cinematic = true
	is_invulnerable = true
	_invulnerability_timer = 99.0
	velocity = Vector2.ZERO


## Concludes cinematic breakthrough mode.
func end_gate_breakthrough() -> void:
	is_in_cinematic = false
	is_invulnerable = false
	_invulnerability_timer = 0.0
	if visuals:
		visuals.modulate.a = 1.0


## Absorbs a lethal obstacle hit using active Shield protection.
func _absorb_hit_with_shield() -> void:
	PowerUpManager.consume_shield()
	AudioManager.play_shield_break()

	if shield_break_particles:
		shield_break_particles.restart()

	# Register hit for damage / objective tracking
	if GameManager:
		GameManager.player_damaged.emit()

	# Trigger non-exploitable 0.8s post-hit invulnerability
	is_invulnerable = true
	_invulnerability_timer = INVULNERABILITY_DURATION


func _activate_shield_visual() -> void:
	if not shield_bubble:
		return
	shield_bubble.visible = true
	shield_bubble.scale = Vector2.ONE
	shield_bubble.modulate.a = 1.0

	if _shield_tween and _shield_tween.is_valid():
		_shield_tween.kill()
	_shield_tween = create_tween().set_loops()
	_shield_tween.tween_property(shield_bubble, "scale", Vector2(1.08, 1.08), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_shield_tween.tween_property(shield_bubble, "scale", Vector2(0.95, 0.95), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _deactivate_shield_visual(animate_shatter: bool) -> void:
	if not shield_bubble:
		return
	if _shield_tween and _shield_tween.is_valid():
		_shield_tween.kill()

	if animate_shatter and shield_bubble.visible:
		var shatter_tween := create_tween().set_parallel(true)
		shatter_tween.tween_property(shield_bubble, "scale", Vector2(1.4, 1.4), 0.16)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		shatter_tween.tween_property(shield_bubble, "modulate:a", 0.0, 0.16)
		shatter_tween.finished.connect(func(): if shield_bubble: shield_bubble.visible = false)
	else:
		shield_bubble.visible = false


func _connect_power_up_signals() -> void:
	if not PowerUpManager:
		return
	PowerUpManager.power_up_activated.connect(_on_power_up_activated)
	PowerUpManager.power_up_expired.connect(_on_power_up_expired)
	PowerUpManager.power_up_consumed.connect(_on_power_up_consumed)
	PowerUpManager.power_ups_cleared.connect(_on_power_ups_cleared)


func _on_power_up_activated(type: int, _duration: float) -> void:
	if type == PowerUpManager.Type.SHIELD:
		_activate_shield_visual()
	elif type == PowerUpManager.Type.MAGNET:
		_activate_magnet_visual()
	elif type == PowerUpManager.Type.CHRONO_SLOW:
		_activate_chrono_visual()
	elif type == PowerUpManager.Type.MULTIPLIER:
		_activate_multiplier_visual()


func _on_power_up_expired(type: int) -> void:
	if type == PowerUpManager.Type.SHIELD:
		_deactivate_shield_visual(false)
	elif type == PowerUpManager.Type.MAGNET:
		_deactivate_magnet_visual()
	elif type == PowerUpManager.Type.CHRONO_SLOW:
		_deactivate_chrono_visual()
	elif type == PowerUpManager.Type.MULTIPLIER:
		_deactivate_multiplier_visual()


func _on_power_up_consumed(type: int) -> void:
	if type == PowerUpManager.Type.SHIELD:
		_deactivate_shield_visual(true)
	elif type == PowerUpManager.Type.MAGNET:
		_deactivate_magnet_visual()
	elif type == PowerUpManager.Type.CHRONO_SLOW:
		_deactivate_chrono_visual()
	elif type == PowerUpManager.Type.MULTIPLIER:
		_deactivate_multiplier_visual()


func _on_power_ups_cleared() -> void:
	_deactivate_shield_visual(false)
	_deactivate_magnet_visual()
	_deactivate_chrono_visual()
	_deactivate_multiplier_visual()
	is_invulnerable = false
	_invulnerability_timer = 0.0
	if visuals:
		visuals.modulate.a = 1.0


## Attracts nearby eligible collectibles within 600px radius.
## Strictly enforces phase-attunement for Energy Shards. Phase Cores are excluded and require deliberate navigation.
## Does not restrict attraction based on player gravity direction, shard side, or vertical separation across surfaces.
func _process_magnet_attraction(delta: float) -> void:
	if not PowerUpManager or not PowerUpManager.has_magnet():
		return

	var collectibles: Array[Node] = get_tree().get_nodes_in_group("collectibles")
	for node in collectibles:
		if not is_instance_valid(node) or not node.is_inside_tree():
			continue
		var dist_x: float = absf(global_position.x - node.global_position.x)
		if dist_x <= MAGNET_RADIUS:
			if node is EnergyShard:
				var shard: EnergyShard = node as EnergyShard
				if not shard._is_collected and shard.is_collectible:
					shard.attract_toward(global_position, delta, MAGNET_PULL_SPEED)


func _activate_magnet_visual() -> void:
	if magnet_aura:
		magnet_aura.visible = true
		if _magnet_tween and _magnet_tween.is_valid():
			_magnet_tween.kill()
		_magnet_tween = create_tween()
		_magnet_tween.tween_property(magnet_aura, "modulate:a", 1.0, 0.15)


func _deactivate_magnet_visual() -> void:
	if _magnet_tween and _magnet_tween.is_valid():
		_magnet_tween.kill()
		_magnet_tween = null
	if magnet_aura:
		magnet_aura.visible = false


func _activate_chrono_visual() -> void:
	if chrono_aura:
		chrono_aura.visible = true
		chrono_aura.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(chrono_aura, "modulate:a", 1.0, 0.2)


func _deactivate_chrono_visual() -> void:
	if chrono_aura:
		chrono_aura.visible = false


func _activate_multiplier_visual() -> void:
	if not multiplier_aura:
		return
	multiplier_aura.visible = true
	multiplier_aura.modulate.a = 0.0
	if _multiplier_tween and _multiplier_tween.is_valid():
		_multiplier_tween.kill()
	_multiplier_tween = create_tween().set_loops()
	_multiplier_tween.tween_property(multiplier_aura, "modulate:a", 1.0, 0.25)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_multiplier_tween.tween_property(multiplier_aura, "scale", Vector2(1.12, 1.12), 0.4)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_multiplier_tween.tween_property(multiplier_aura, "scale", Vector2(0.95, 0.95), 0.4)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _deactivate_multiplier_visual() -> void:
	if _multiplier_tween and _multiplier_tween.is_valid():
		_multiplier_tween.kill()
	if multiplier_aura:
		multiplier_aura.visible = false
		multiplier_aura.scale = Vector2.ONE


func _cleanup_all_tweens() -> void:
	if _flip_tween and _flip_tween.is_valid():
		_flip_tween.kill()
	if _shield_tween and _shield_tween.is_valid():
		_shield_tween.kill()
	if _multiplier_tween and _multiplier_tween.is_valid():
		_multiplier_tween.kill()


## Update player colors to match the currently active phase.
## Preserves 100% Blue/Magenta phase readability on RunnerSprite, Body, Head, and AuraGlow across all skins.
func _update_visual_color() -> void:
	var phase_color: Color = PhaseManager.get_current_color()
	if runner_sprite and runner_sprite.material is ShaderMaterial:
		var mat: ShaderMaterial = runner_sprite.material as ShaderMaterial
		mat.set_shader_parameter("phase_color", phase_color)
		mat.set_shader_parameter("outline_color", Color(phase_color.r, phase_color.g, phase_color.b, 0.75))
		if is_alive:
			mat.set_shader_parameter("hit_flash", 0.0)
	if body_polygon:
		body_polygon.color = phase_color
	if head_polygon:
		head_polygon.color = phase_color.lightened(0.3)
	if aura_glow:
		aura_glow.color = Color(phase_color.r, phase_color.g, phase_color.b, 0.25)
		aura_glow.visible = false
	if trail_particles:
		var mult: Color = _current_skin_data.get("trail_mult", Color.WHITE)
		trail_particles.color = Color(phase_color.r * mult.r, phase_color.g * mult.g, phase_color.b * mult.b, 0.6)


## Applies cosmetic skin styling without altering collision geometry, dimensions, or physics.
func apply_skin(skin_id: String = "") -> void:
	if skin_id.is_empty():
		if ProgressionManager:
			current_skin_id = ProgressionManager.get_equipped_skin()
		else:
			current_skin_id = "default"
	else:
		current_skin_id = skin_id

	if ProgressionManager:
		_current_skin_data = ProgressionManager.get_skin_data(current_skin_id)
	else:
		_current_skin_data = {}

	if runner_sprite and runner_sprite.material is ShaderMaterial:
		var mat: ShaderMaterial = runner_sprite.material as ShaderMaterial
		mat.set_shader_parameter("hit_flash", 0.0)
		if _current_skin_data.has("legs_color"):
			mat.set_shader_parameter("armor_color", _current_skin_data["legs_color"])
		if _current_skin_data.has("visor_color"):
			mat.set_shader_parameter("visor_color", _current_skin_data["visor_color"])
		if _current_skin_data.has("core_color"):
			mat.set_shader_parameter("core_color", _current_skin_data["core_color"])
		if _current_skin_data.has("accent_color"):
			mat.set_shader_parameter("accent_color", _current_skin_data["accent_color"])

	if visor_polygon and _current_skin_data.has("visor_color"):
		visor_polygon.color = _current_skin_data["visor_color"]
	if core_polygon and _current_skin_data.has("core_color"):
		core_polygon.color = _current_skin_data["core_color"]
	if legs_polygon and _current_skin_data.has("legs_color"):
		legs_polygon.color = _current_skin_data["legs_color"]

	if skin_accent:
		if _current_skin_data.has("accent_points"):
			var pts: Array = _current_skin_data["accent_points"]
			var packed_pts := PackedVector2Array()
			for pt in pts:
				if pt is Vector2:
					packed_pts.append(pt)
			skin_accent.polygon = packed_pts
		else:
			skin_accent.polygon = PackedVector2Array()

		if _current_skin_data.has("accent_color"):
			skin_accent.color = _current_skin_data["accent_color"]
		else:
			skin_accent.color = Color(1, 1, 1, 0)

	_update_visual_color()


func _on_skin_equipped(skin_id: String) -> void:
	apply_skin(skin_id)


func _on_phase_changed(_new_phase: int) -> void:
	_update_visual_color()



