## Centralized audio manager for PhaseBound.
## Autoload singleton — available globally as AudioManager.
## Manages background music looping, sound effects, audio buses, volume fading, and persistence.
extends Node


## Audio streams for all 5 worlds.
var bgm_stream: AudioStreamWAV = preload("res://assets/audio/bgm_cyberpunk.wav")
var bgm_world_2_stream: AudioStreamWAV = preload("res://assets/audio/bgm_world_2_reactor_zone.wav")
var bgm_world_3_stream: AudioStreamWAV = preload("res://assets/audio/bgm_world_3_lost_sector.wav")
var bgm_world_4_stream: AudioStreamWAV = preload("res://assets/audio/bgm_world_4_void_dimension.wav")
var bgm_world_5_stream: AudioStreamWAV = preload("res://assets/audio/bgm_world_5_core_chamber.wav")

## World ID (1-5) to AudioStreamWAV mapping.
var world_bgm_streams: Dictionary = {
	1: bgm_stream,
	2: bgm_world_2_stream,
	3: bgm_world_3_stream,
	4: bgm_world_4_stream,
	5: bgm_world_5_stream,
}

var sfx_flip_stream: AudioStreamWAV = preload("res://assets/audio/sfx_flip.wav")
var sfx_death_stream: AudioStreamWAV = preload("res://assets/audio/sfx_death.wav")
var sfx_game_over_stream: AudioStreamWAV = preload("res://assets/audio/sfx_game_over.wav")
var sfx_shard_stream: AudioStreamWAV = preload("res://assets/audio/sfx_shard.wav")
var sfx_core_stream: AudioStreamWAV = preload("res://assets/audio/sfx_core.wav")
var sfx_shield_pickup_stream: AudioStreamWAV = preload("res://assets/audio/sfx_shield_pickup.wav")
var sfx_shield_break_stream: AudioStreamWAV = preload("res://assets/audio/sfx_shield_break.wav")
var sfx_magnet_pickup_stream: AudioStreamWAV = preload("res://assets/audio/sfx_magnet_pickup.wav")
var sfx_chrono_pickup_stream: AudioStreamWAV = preload("res://assets/audio/sfx_chrono_pickup.wav")
var sfx_multiplier_pickup_stream: AudioStreamWAV = preload("res://assets/audio/sfx_multiplier_pickup.wav")

## Spoken voice announcement streams for Quantum Singularity cycles.
var voice_cycle_streams: Dictionary = {
	1: preload("res://assets/audio/voice_cycle_1.wav"),
	2: preload("res://assets/audio/voice_cycle_2.wav"),
	3: preload("res://assets/audio/voice_cycle_3.wav"),
	4: preload("res://assets/audio/voice_cycle_4.wav"),
	5: preload("res://assets/audio/voice_cycle_5.wav"),
	6: preload("res://assets/audio/voice_cycle_6.wav"),
	7: preload("res://assets/audio/voice_cycle_7.wav"),
	8: preload("res://assets/audio/voice_cycle_8.wav"),
	9: preload("res://assets/audio/voice_cycle_9.wav"),
	10: preload("res://assets/audio/voice_cycle_10.wav"),
}
var voice_cycle_overcharge_stream: AudioStreamWAV = preload("res://assets/audio/voice_cycle_overcharge.wav")

## Dual BGM player nodes for smooth crossfades and backwards-compatible primary handle.
var _bgm_player: AudioStreamPlayer
var _bgm_player_a: AudioStreamPlayer
var _bgm_player_b: AudioStreamPlayer
var _active_bgm_player: AudioStreamPlayer

## Active world soundtrack tracking
var current_bgm_world_id: int = 1
var _sfx_flip_player: AudioStreamPlayer
var _sfx_death_player: AudioStreamPlayer
var _sfx_game_over_player: AudioStreamPlayer
var _sfx_shard_player: AudioStreamPlayer
var _sfx_core_player: AudioStreamPlayer
var _sfx_shield_pickup_player: AudioStreamPlayer
var _sfx_shield_break_player: AudioStreamPlayer
var _sfx_magnet_pickup_player: AudioStreamPlayer
var _sfx_chrono_pickup_player: AudioStreamPlayer
var _sfx_multiplier_pickup_player: AudioStreamPlayer

## Spoken voice announcement player and ducking state
var _voice_player: AudioStreamPlayer
var _voice_duck_tween: Tween = null
var _announced_cycles_in_run: Dictionary = {}

## Linear volume levels (0.0 to 1.0).
var bgm_volume: float = 0.8
var sfx_volume: float = 0.9

## Tween for smooth BGM volume transitions.
var _bgm_tween: Tween = null
var _is_fading_out: bool = false

## Debounce timestamps (in seconds) to prevent same-frame audio spam.
var _last_flip_time: float = 0.0
var _last_shard_time: float = 0.0
var _last_core_time: float = 0.0
var _last_shield_pickup_time: float = 0.0
var _last_shield_break_time: float = 0.0
var _last_magnet_pickup_time: float = 0.0
var _last_chrono_pickup_time: float = 0.0
var _last_multiplier_pickup_time: float = 0.0
const FLIP_DEBOUNCE_INTERVAL: float = 0.08
const SHARD_DEBOUNCE_INTERVAL: float = 0.04
const SHIELD_DEBOUNCE_INTERVAL: float = 0.06
const POWERUP_DEBOUNCE_INTERVAL: float = 0.06



func _ready() -> void:
	# Keep audio active even when game tree is paused
	process_mode = Node.PROCESS_MODE_ALWAYS

	_ensure_audio_buses()
	_setup_audio_players()

	# Configure BGM seamless looping across all 5 worlds
	for st in world_bgm_streams.values():
		if st is AudioStreamWAV:
			st.loop_mode = AudioStreamWAV.LOOP_FORWARD
			st.loop_end = int(st.get_length() * st.mix_rate)

	# Connect to game state and world transition signals
	GameManager.game_started.connect(_on_game_started)
	GameManager.game_over_triggered.connect(_on_game_over)
	if EnvironmentManager and not EnvironmentManager.world_transition_started.is_connected(_on_world_transition_started):
		EnvironmentManager.world_transition_started.connect(_on_world_transition_started)
	if EnvironmentManager and not EnvironmentManager.quantum_singularity_entered.is_connected(_on_quantum_singularity_entered):
		EnvironmentManager.quantum_singularity_entered.connect(_on_quantum_singularity_entered)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if _bgm_tween and _bgm_tween.is_valid():
			_bgm_tween.kill()
		if _voice_duck_tween and _voice_duck_tween.is_valid():
			_voice_duck_tween.kill()


## Fallback bus verification to guarantee buses exist on all platforms and tests.
func _ensure_audio_buses() -> void:
	if AudioServer.get_bus_index("BGM") == -1:
		var idx: int = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "BGM")
		AudioServer.set_bus_send(idx, "Master")

	if AudioServer.get_bus_index("SFX") == -1:
		var idx: int = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")

	set_bgm_volume(bgm_volume)
	set_sfx_volume(sfx_volume)


## Instantiates and configures audio player nodes on their respective buses.
func _setup_audio_players() -> void:
	_bgm_player_a = AudioStreamPlayer.new()
	_bgm_player_a.name = "BGMPlayer"
	_bgm_player_a.stream = bgm_stream
	_bgm_player_a.bus = &"BGM"
	_bgm_player_a.volume_db = 0.0
	_bgm_player_a.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_bgm_player_a)

	_bgm_player_b = AudioStreamPlayer.new()
	_bgm_player_b.name = "BGMPlayerCrossfade"
	_bgm_player_b.stream = bgm_stream
	_bgm_player_b.bus = &"BGM"
	_bgm_player_b.volume_db = -40.0
	_bgm_player_b.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_bgm_player_b)

	_active_bgm_player = _bgm_player_a
	_bgm_player = _bgm_player_a

	_sfx_flip_player = AudioStreamPlayer.new()
	_sfx_flip_player.name = "SFXFlipPlayer"
	_sfx_flip_player.stream = sfx_flip_stream
	_sfx_flip_player.bus = &"SFX"
	_sfx_flip_player.volume_db = 0.0
	_sfx_flip_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sfx_flip_player)

	_sfx_death_player = AudioStreamPlayer.new()
	_sfx_death_player.name = "SFXDeathPlayer"
	_sfx_death_player.stream = sfx_death_stream
	_sfx_death_player.bus = &"SFX"
	_sfx_death_player.volume_db = 0.0
	_sfx_death_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sfx_death_player)

	_sfx_game_over_player = AudioStreamPlayer.new()
	_sfx_game_over_player.name = "SFXGameOverPlayer"
	_sfx_game_over_player.stream = sfx_game_over_stream
	_sfx_game_over_player.bus = &"SFX"
	_sfx_game_over_player.volume_db = -2.0
	_sfx_game_over_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sfx_game_over_player)

	_sfx_shard_player = AudioStreamPlayer.new()
	_sfx_shard_player.name = "SFXShardPlayer"
	_sfx_shard_player.stream = sfx_shard_stream
	_sfx_shard_player.bus = &"SFX"
	_sfx_shard_player.volume_db = -3.0
	_sfx_shard_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sfx_shard_player)

	_sfx_core_player = AudioStreamPlayer.new()
	_sfx_core_player.name = "SFXCorePlayer"
	_sfx_core_player.stream = sfx_core_stream
	_sfx_core_player.bus = &"SFX"
	_sfx_core_player.volume_db = 0.0
	_sfx_core_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sfx_core_player)

	_sfx_shield_pickup_player = AudioStreamPlayer.new()
	_sfx_shield_pickup_player.name = "SFXShieldPickupPlayer"
	_sfx_shield_pickup_player.stream = sfx_shield_pickup_stream
	_sfx_shield_pickup_player.bus = &"SFX"
	_sfx_shield_pickup_player.volume_db = -1.0
	_sfx_shield_pickup_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sfx_shield_pickup_player)

	_sfx_shield_break_player = AudioStreamPlayer.new()
	_sfx_shield_break_player.name = "SFXShieldBreakPlayer"
	_sfx_shield_break_player.stream = sfx_shield_break_stream
	_sfx_shield_break_player.bus = &"SFX"
	_sfx_shield_break_player.volume_db = 0.0
	_sfx_shield_break_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sfx_shield_break_player)

	_sfx_magnet_pickup_player = AudioStreamPlayer.new()
	_sfx_magnet_pickup_player.name = "SFXMagnetPickupPlayer"
	_sfx_magnet_pickup_player.stream = sfx_magnet_pickup_stream
	_sfx_magnet_pickup_player.bus = &"SFX"
	_sfx_magnet_pickup_player.volume_db = -1.0
	_sfx_magnet_pickup_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sfx_magnet_pickup_player)

	_sfx_chrono_pickup_player = AudioStreamPlayer.new()
	_sfx_chrono_pickup_player.name = "SFXChronoPickupPlayer"
	_sfx_chrono_pickup_player.stream = sfx_chrono_pickup_stream
	_sfx_chrono_pickup_player.bus = &"SFX"
	_sfx_chrono_pickup_player.volume_db = -1.0
	_sfx_chrono_pickup_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sfx_chrono_pickup_player)

	_sfx_multiplier_pickup_player = AudioStreamPlayer.new()
	_sfx_multiplier_pickup_player.name = "SFXMultiplierPickupPlayer"
	_sfx_multiplier_pickup_player.stream = sfx_multiplier_pickup_stream
	_sfx_multiplier_pickup_player.bus = &"SFX"
	_sfx_multiplier_pickup_player.volume_db = -1.0
	_sfx_multiplier_pickup_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sfx_multiplier_pickup_player)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VoicePlayer"
	_voice_player.bus = &"Master"
	_voice_player.volume_db = 2.0
	_voice_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_voice_player)



## Updates BGM bus volume from linear value (0.0 to 1.0).
func set_bgm_volume(linear: float) -> void:
	bgm_volume = clampf(linear, 0.0, 1.0)
	var idx: int = AudioServer.get_bus_index("BGM")
	if idx != -1:
		AudioServer.set_bus_mute(idx, bgm_volume <= 0.001)
		if bgm_volume > 0.001:
			AudioServer.set_bus_volume_db(idx, linear_to_db(bgm_volume))


## Updates SFX bus volume from linear value (0.0 to 1.0).
func set_sfx_volume(linear: float) -> void:
	sfx_volume = clampf(linear, 0.0, 1.0)
	var idx: int = AudioServer.get_bus_index("SFX")
	if idx != -1:
		AudioServer.set_bus_mute(idx, sfx_volume <= 0.001)
		if sfx_volume > 0.001:
			AudioServer.set_bus_volume_db(idx, linear_to_db(sfx_volume))


## Starts or restores background music with smooth volume fade-in on the active player.
func play_bgm(fade_duration: float = 0.4) -> void:
	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_is_fading_out = false

	if not _active_bgm_player:
		_active_bgm_player = _bgm_player_a
	_bgm_player = _active_bgm_player

	# If active player doesn't have the default stream or was playing another world, restore default
	if current_bgm_world_id != 1 or not _active_bgm_player.stream:
		current_bgm_world_id = 1
		_active_bgm_player.stream = world_bgm_streams.get(1, bgm_stream)

	if not _active_bgm_player.playing:
		_active_bgm_player.volume_db = -40.0
		_active_bgm_player.play()

	_bgm_tween = create_tween()
	_bgm_tween.tween_property(_active_bgm_player, "volume_db", 0.0, fade_duration)\
		.set_ease(Tween.EASE_OUT)


## Fades out all active background music players over duration.
func fade_out_bgm(fade_duration: float = 0.5) -> void:
	var playing_players: Array[AudioStreamPlayer] = []
	if _bgm_player_a and _bgm_player_a.playing:
		playing_players.append(_bgm_player_a)
	if _bgm_player_b and _bgm_player_b.playing:
		playing_players.append(_bgm_player_b)

	if playing_players.is_empty():
		return

	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()

	_is_fading_out = true
	_bgm_tween = create_tween().set_parallel(true)
	for p in playing_players:
		_bgm_tween.tween_property(p, "volume_db", -40.0, fade_duration)\
			.set_ease(Tween.EASE_IN)
	_bgm_tween.chain().tween_callback(func():
		_is_fading_out = false
		for p in playing_players:
			p.stop()
			p.volume_db = 0.0
	)


## Stops all background music immediately.
func stop_bgm() -> void:
	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_restore_bgm_ducking()
	_is_fading_out = false
	if _bgm_player_a:
		_bgm_player_a.stop()
		_bgm_player_a.volume_db = 0.0
	if _bgm_player_b:
		_bgm_player_b.stop()
		_bgm_player_b.volume_db = 0.0


## Seamlessly switches background music to the track designated for target_world_id.
## If already playing the specified world's track, playback continues smoothly without restart.
## Across different worlds, executes an approximately 1.4s equal-power crossfade between dual players.
func switch_to_world_music(world_id: int, crossfade_duration: float = 1.4, force_restart: bool = false) -> void:
	if not world_bgm_streams.has(world_id):
		world_id = 1

	# If this world's track is already actively playing and not fading out, preserve continuity unless forced
	if not force_restart and not _is_fading_out and _active_bgm_player and _active_bgm_player.playing and current_bgm_world_id == world_id:
		return

	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_is_fading_out = false

	var next_stream: AudioStreamWAV = world_bgm_streams[world_id]
	current_bgm_world_id = world_id

	# If no player is currently active/playing or force_restart, start cleanly on the primary player
	if force_restart or not _active_bgm_player or not _active_bgm_player.playing:
		if force_restart:
			if _bgm_player_a:
				_bgm_player_a.stop()
				_bgm_player_a.volume_db = 0.0
			if _bgm_player_b:
				_bgm_player_b.stop()
				_bgm_player_b.volume_db = 0.0

		if not _active_bgm_player:
			_active_bgm_player = _bgm_player_a
		_bgm_player = _active_bgm_player
		_active_bgm_player.stream = next_stream
		_active_bgm_player.volume_db = -40.0
		_active_bgm_player.play(0.0)

		_bgm_tween = create_tween()
		_bgm_tween.tween_property(_active_bgm_player, "volume_db", 0.0, 0.4).set_ease(Tween.EASE_OUT)
		return

	# Dual-player crossfade: swap between Player A and Player B
	var outgoing_player: AudioStreamPlayer = _active_bgm_player
	var incoming_player: AudioStreamPlayer = _bgm_player_b if outgoing_player == _bgm_player_a else _bgm_player_a

	if incoming_player.playing:
		incoming_player.stop()

	incoming_player.stream = next_stream
	incoming_player.volume_db = -40.0
	incoming_player.play(0.0)

	_active_bgm_player = incoming_player
	_bgm_player = _active_bgm_player

	_bgm_tween = create_tween().set_parallel(true)
	_bgm_tween.tween_property(outgoing_player, "volume_db", -40.0, crossfade_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_bgm_tween.tween_property(incoming_player, "volume_db", 0.0, crossfade_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var prev_player: AudioStreamPlayer = outgoing_player
	_bgm_tween.chain().tween_callback(func():
		if prev_player != _active_bgm_player:
			prev_player.stop()
			prev_player.volume_db = 0.0
	)


## Plays the futuristic gravity-flip energy whoosh sound (debounced).
func play_flip() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last_flip_time < FLIP_DEBOUNCE_INTERVAL:
		return
	_last_flip_time = now

	_sfx_flip_player.play()


## Plays the digital collapse player death sound.
func play_death() -> void:
	_sfx_death_player.play()
	fade_out_bgm(0.4)


## Plays the game over confirmation chime.
func play_game_over() -> void:
	_sfx_game_over_player.play()


## Plays the high-frequency crystal chime when an Energy Shard is harvested.
func play_shard_collect() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last_shard_time < SHARD_DEBOUNCE_INTERVAL:
		return
	_last_shard_time = now

	_sfx_shard_player.play()


## Plays the resonant harmonic chime when a rare Phase Core is acquired.
func play_core_collect() -> void:
	_sfx_core_player.play()


## Plays the rising cyber barrier charge sound when a Shield power-up is activated.
func play_shield_pickup() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last_shield_pickup_time < SHIELD_DEBOUNCE_INTERVAL:
		return
	_last_shield_pickup_time = now

	_sfx_shield_pickup_player.play()


## Plays the sharp energy shatter sound when a Shield absorbs an obstacle collision.
func play_shield_break() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last_shield_break_time < SHIELD_DEBOUNCE_INTERVAL:
		return
	_last_shield_break_time = now

	_sfx_shield_break_player.play()


## Plays the electromagnetic hum and lock-on sound when an Energy Magnet is acquired.
func play_magnet_pickup() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last_magnet_pickup_time < POWERUP_DEBOUNCE_INTERVAL:
		return
	_last_magnet_pickup_time = now

	_sfx_magnet_pickup_player.play()


## Plays the temporal distortion time-warp sound when Chrono Slow is activated.
func play_chrono_pickup() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last_chrono_pickup_time < POWERUP_DEBOUNCE_INTERVAL:
		return
	_last_chrono_pickup_time = now

	_sfx_chrono_pickup_player.play()


## Plays the golden arpeggio chime when a Score Multiplier is acquired.
func play_multiplier_pickup() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last_multiplier_pickup_time < POWERUP_DEBOUNCE_INTERVAL:
		return
	_last_multiplier_pickup_time = now

	_sfx_multiplier_pickup_player.play()



## Resets and starts background music cleanly for a fresh Endless Mode run.
## Guarantees World 1 soundtrack is loaded and playing, cancels any pending
## transition or death tweens, and stops obsolete players from prior runs.
func _start_fresh_endless_music() -> void:
	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_restore_bgm_ducking()
	_announced_cycles_in_run.clear()
	_is_fading_out = false

	# Stop both players cleanly to eliminate obsolete soundtracks
	if _bgm_player_a:
		_bgm_player_a.stop()
		_bgm_player_a.volume_db = 0.0
	if _bgm_player_b:
		_bgm_player_b.stop()
		_bgm_player_b.volume_db = 0.0

	# Attune primary player to World 1
	_active_bgm_player = _bgm_player_a
	_bgm_player = _active_bgm_player
	current_bgm_world_id = 1

	var w1_stream: AudioStreamWAV = world_bgm_streams.get(1, bgm_stream)
	_active_bgm_player.stream = w1_stream
	_active_bgm_player.volume_db = -40.0
	_active_bgm_player.play(0.0)

	_bgm_tween = create_tween()
	_bgm_tween.tween_property(_active_bgm_player, "volume_db", 0.0, 0.4).set_ease(Tween.EASE_OUT)


func _on_game_started() -> void:
	if EnvironmentManager and not EnvironmentManager.world_transition_started.is_connected(_on_world_transition_started):
		EnvironmentManager.world_transition_started.connect(_on_world_transition_started)

	if GameManager.current_mode == GameManager.GameMode.CAMPAIGN and GameManager.current_level_data:
		var target_world: int = GameManager.current_level_data.world_id
		# In Campaign Mode, preserve continuity if already playing the same world's music (and not fading out)
		if _active_bgm_player and _active_bgm_player.playing and not _is_fading_out and current_bgm_world_id == target_world:
			return
		switch_to_world_music(target_world, 0.4, true)
	else:
		# In Endless Mode, a fresh run always begins in World 1 (Neon City).
		# Cleanly reset and start World 1 soundtrack, eliminating any obsolete music from prior runs.
		_start_fresh_endless_music()


func _on_world_transition_started(_from_world: int, to_world: int, duration: float) -> void:
	switch_to_world_music(to_world, duration)


func _on_game_over() -> void:
	_restore_bgm_ducking()
	play_game_over()


## Immediately cancels voice ducking and restores BGM bus volume to its configured level.
func _restore_bgm_ducking() -> void:
	if _voice_duck_tween and _voice_duck_tween.is_valid():
		_voice_duck_tween.kill()
	var bgm_bus_idx: int = AudioServer.get_bus_index("BGM")
	if bgm_bus_idx != -1:
		if bgm_volume <= 0.001:
			AudioServer.set_bus_volume_db(bgm_bus_idx, -80.0)
		else:
			AudioServer.set_bus_volume_db(bgm_bus_idx, linear_to_db(bgm_volume))
	if _voice_player:
		_voice_player.stop()


## Plays a clear spoken voice announcement for a newly entered cycle
## and briefly ducks the background music before restoring it smoothly.
func play_cycle_announcement(cycle: int) -> void:
	if _announced_cycles_in_run.get(cycle, false):
		return
	_announced_cycles_in_run[cycle] = true

	var stream: AudioStreamWAV = voice_cycle_streams.get(cycle, voice_cycle_overcharge_stream)
	if not stream:
		return

	if _voice_player:
		_voice_player.stop()
		_voice_player.stream = stream
		_voice_player.play()

	_duck_bgm_for_voice(stream.get_length())


func _duck_bgm_for_voice(voice_duration: float) -> void:
	var bgm_bus_idx: int = AudioServer.get_bus_index("BGM")
	if bgm_bus_idx == -1:
		return

	if _voice_duck_tween and _voice_duck_tween.is_valid():
		_voice_duck_tween.kill()

	var target_normal_db: float = linear_to_db(maxf(bgm_volume, 0.001))
	var ducked_db: float = target_normal_db - 14.0

	_voice_duck_tween = create_tween()
	_voice_duck_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	# Duck quickly over 0.15s
	_voice_duck_tween.tween_method(
		func(val: float): AudioServer.set_bus_volume_db(bgm_bus_idx, val),
		AudioServer.get_bus_volume_db(bgm_bus_idx),
		ducked_db,
		0.15
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Hold ducking while voice speaks
	var hold_time: float = maxf(0.5, voice_duration - 0.2)
	_voice_duck_tween.tween_interval(hold_time)

	# Smoothly restore BGM volume over 0.45s
	_voice_duck_tween.tween_method(
		func(val: float): AudioServer.set_bus_volume_db(bgm_bus_idx, val),
		ducked_db,
		target_normal_db,
		0.45
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _on_quantum_singularity_entered(new_cycle: int) -> void:
	play_cycle_announcement(new_cycle)
