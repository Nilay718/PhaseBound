extends Node


func _ready() -> void:
	print("--- STARTING ENDLESS RESTART AUDIO REGRESSION TESTS ---")

	# Test 1: World 3 music is playing, then a fresh Endless run begins: World 1 music is selected
	AudioManager.switch_to_world_music(3, 0.1)
	assert(AudioManager.current_bgm_world_id == 3, "Setup: World 3 music must be active")
	AudioManager.play_death() # Player dies in World 3

	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_level_data = null
	GameManager.start_game()

	assert(AudioManager.current_bgm_world_id == 1, "Restarting Endless run must set current_bgm_world_id to 1")
	assert(AudioManager._active_bgm_player.stream == AudioManager.world_bgm_streams[1], "Active player must play World 1 stream")
	assert(AudioManager._active_bgm_player.playing, "Active player must be playing World 1")
	assert(not AudioManager._bgm_player_b.playing, "Obsolete crossfade player must be stopped")
	print("✓ Test 1: Restart from World 3 restores World 1 music and stops obsolete player")

	# Test 2: Repeat the scenario starting from World 2, World 4, and World 5
	for w in [2, 4, 5]:
		AudioManager.switch_to_world_music(w, 0.1)
		assert(AudioManager.current_bgm_world_id == w, "Setup: World %d music must be active" % w)
		AudioManager.play_death()

		GameManager.current_mode = GameManager.GameMode.ENDLESS
		GameManager.current_level_data = null
		GameManager.start_game()

		assert(AudioManager.current_bgm_world_id == 1, "Restart from World %d must reset current_bgm_world_id to 1" % w)
		assert(AudioManager._active_bgm_player.stream == AudioManager.world_bgm_streams[1], "Active player must play World 1 stream after World %d" % w)
		assert(AudioManager._active_bgm_player.playing, "Active player must be playing after World %d" % w)
		assert(not AudioManager._bgm_player_b.playing, "Crossfade player must be stopped after World %d" % w)
	print("✓ Test 2: Restart scenarios from Worlds 2, 4, and 5 reliably restore World 1 music")

	# Test 3: Restart during or immediately after a world crossfade: previous world cannot take over
	AudioManager.switch_to_world_music(1, 0.1)
	AudioManager.switch_to_world_music(2, 2.0) # Slow 2.0s crossfade in flight
	assert(AudioManager._bgm_tween != null and AudioManager._bgm_tween.is_valid(), "Crossfade tween must be active")

	# Immediate restart while crossfade tween is mid-flight
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_level_data = null
	GameManager.start_game()

	assert(AudioManager.current_bgm_world_id == 1, "Current world must be 1 on restart during crossfade")
	assert(AudioManager._active_bgm_player.stream == AudioManager.world_bgm_streams[1], "Active player must be World 1")
	assert(AudioManager._active_bgm_player.playing, "Active player must be playing")
	assert(not AudioManager._bgm_player_b.playing, "Outgoing/incoming crossfade player must be stopped")

	# Wait 0.3s to verify old tween cannot fire and take over
	await get_tree().create_timer(0.3).timeout
	assert(AudioManager.current_bgm_world_id == 1, "World ID must remain 1 after timer")
	assert(AudioManager._active_bgm_player.playing, "Active player must still be playing World 1")
	assert(AudioManager._active_bgm_player.stream == AudioManager.world_bgm_streams[1], "Stream must remain World 1")
	print("✓ Test 3: Restart during mid-flight crossfade safely supersedes old transition without takeover")

	# Test 4: Fresh Endless run starts with correct music even if previous run ended in World 1
	AudioManager.switch_to_world_music(1, 0.1)
	AudioManager.play_death() # Initiate death fade-out
	assert(AudioManager._is_fading_out, "Audio manager must record fading out state")

	# Immediate restart while death fade-out is active
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_level_data = null
	GameManager.start_game()

	assert(not AudioManager._is_fading_out, "_is_fading_out must be cleared on fresh run")
	assert(AudioManager.current_bgm_world_id == 1, "World ID must be 1")
	assert(AudioManager._active_bgm_player.playing, "Active player must be playing on restart")
	assert(AudioManager._active_bgm_player.stream == AudioManager.world_bgm_streams[1], "Stream must be World 1")

	# Wait past the death fade duration (0.4s) to ensure death callback did not silence player
	await get_tree().create_timer(0.5).timeout
	assert(AudioManager._active_bgm_player.playing, "Player must remain playing; death callback must not silence it")
	print("✓ Test 4: Restart from World 1 cancels death fade-out and continues playback")

	# Test 5: Normal World 1 -> World 2 -> World 3 transitions still crossfade correctly
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_level_data = null
	GameManager.start_game()
	assert(AudioManager.current_bgm_world_id == 1, "Run starts in World 1")

	# Transition to World 2
	EnvironmentManager.world_transition_started.emit(1, 2, 0.2)
	assert(AudioManager.current_bgm_world_id == 2, "Transition must switch to World 2")
	assert(AudioManager._active_bgm_player.stream == AudioManager.world_bgm_streams[2], "Active player must play World 2")
	assert(AudioManager._active_bgm_player == AudioManager._bgm_player_b, "Player B must be active after crossfade")

	# Transition to World 3
	EnvironmentManager.world_transition_started.emit(2, 3, 0.2)
	assert(AudioManager.current_bgm_world_id == 3, "Transition must switch to World 3")
	assert(AudioManager._active_bgm_player.stream == AudioManager.world_bgm_streams[3], "Active player must play World 3")
	assert(AudioManager._active_bgm_player == AudioManager._bgm_player_a, "Player A must be active after second crossfade")
	print("✓ Test 5: In-run Endless transitions (W1 -> W2 -> W3) crossfade players correctly")

	# Test 6: Campaign levels within the same world continue their existing soundtrack without restarting
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	var level_w2_01 = LevelData.new()
	level_w2_01.world_id = 2
	GameManager.current_level_data = level_w2_01
	GameManager.start_game()
	assert(AudioManager.current_bgm_world_id == 2, "Campaign starts World 2 music")

	var active_w2_player = AudioManager._active_bgm_player
	var w2_stream = active_w2_player.stream

	# Advance to Level 2 in World 2 without death
	var level_w2_02 = LevelData.new()
	level_w2_02.world_id = 2
	GameManager.current_level_data = level_w2_02
	GameManager.start_game()

	assert(AudioManager.current_bgm_world_id == 2, "World ID must remain 2")
	assert(AudioManager._active_bgm_player == active_w2_player, "Active player must not change across same-world Campaign levels")
	assert(AudioManager._active_bgm_player.playing, "Player must remain playing")
	assert(AudioManager._active_bgm_player.stream == w2_stream, "Stream must remain unchanged")
	print("✓ Test 6: Campaign level progression in same world maintains audio continuity without restart")

	print("--- ALL ENDLESS RESTART AUDIO TESTS PASSED SUCCESSFULLY ---")
	get_tree().quit(0)

