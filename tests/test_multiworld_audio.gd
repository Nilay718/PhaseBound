extends Node


func _ready() -> void:
	print("--- STARTING MULTI-WORLD AUDIO SYSTEM TESTS ---")

	# Test 1: Verify all 5 world streams loaded in AudioManager.world_bgm_streams with LOOP_FORWARD
	assert(AudioManager != null, "AudioManager autoload must be present")
	assert(AudioManager.world_bgm_streams.size() == 5, "AudioManager must have 5 world BGM streams registered")
	for w in range(1, 6):
		assert(AudioManager.world_bgm_streams.has(w), "Stream for World %d must exist" % w)
		var stream: AudioStreamWAV = AudioManager.world_bgm_streams[w]
		assert(stream != null, "Stream for World %d must not be null" % w)
		assert(stream.get_length() >= 10.0, "Stream for World %d must be at least 10 seconds long" % w)
		assert(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Stream for World %d must loop forward" % w)
	print("✓ Test 1: All 5 world BGM streams verified with LOOP_FORWARD and valid lengths")

	# Test 2: Dual player configuration exists and backward compatibility
	assert(AudioManager._bgm_player_a != null, "_bgm_player_a must exist")
	assert(AudioManager._bgm_player_b != null, "_bgm_player_b must exist")
	assert(AudioManager._bgm_player_a.name == "BGMPlayer", "_bgm_player_a must be named BGMPlayer for test compatibility")
	assert(AudioManager._bgm_player_b.name == "BGMPlayerCrossfade", "_bgm_player_b must be named BGMPlayerCrossfade")
	assert(AudioManager._bgm_player == AudioManager._active_bgm_player, "_bgm_player must reference the active BGM player")
	print("✓ Test 2: Dual BGM player nodes and backward-compatible references confirmed")

	# Test 3: World music selection for each world (1 to 5)
	for w in range(1, 6):
		AudioManager.stop_bgm()
		AudioManager.switch_to_world_music(w, 0.1)
		assert(AudioManager.current_bgm_world_id == w, "Current BGM world ID must be %d" % w)
		assert(AudioManager._active_bgm_player.playing, "Active player must be playing for World %d" % w)
		assert(AudioManager._active_bgm_player.stream == AudioManager.world_bgm_streams[w], "Active player stream must match World %d stream" % w)
	print("✓ Test 3: switch_to_world_music correctly selects and plays tracks for Worlds 1 through 5")

	# Test 4: Same-world continuity guard (prevent unnecessary restarts)
	AudioManager.switch_to_world_music(2, 0.1)
	var active_before = AudioManager._active_bgm_player
	var world_before = AudioManager.current_bgm_world_id
	# Calling switch_to_world_music for the same world should return early and preserve player
	AudioManager.switch_to_world_music(2, 0.1)
	assert(AudioManager._active_bgm_player == active_before, "Active player must not change on same-world switch")
	assert(AudioManager.current_bgm_world_id == world_before, "World ID must remain unchanged")
	assert(AudioManager._active_bgm_player.playing, "Active player must remain playing without restart")
	print("✓ Test 4: Same-world music switch preserves playback continuity without restart")

	# Test 5: Dual-player crossfade alternates players between transitions
	AudioManager.switch_to_world_music(3, 0.2)
	var player_for_w3 = AudioManager._active_bgm_player
	AudioManager.switch_to_world_music(4, 0.2)
	var player_for_w4 = AudioManager._active_bgm_player
	assert(player_for_w3 != player_for_w4, "Crossfade must switch between Player A and Player B")
	assert(AudioManager._bgm_player == player_for_w4, "Primary _bgm_player handle must point to the new active player")
	assert(player_for_w4.stream == AudioManager.world_bgm_streams[4], "New player must play World 4 stream")
	print("✓ Test 5: Dual-player crossfade correctly alternates between Player A and Player B")

	# Test 6: Endless Mode signal integration (EnvironmentManager.world_transition_started)
	if EnvironmentManager:
		AudioManager.switch_to_world_music(1, 0.1)
		assert(AudioManager.current_bgm_world_id == 1, "Initial world must be 1")
		EnvironmentManager.world_transition_started.emit(1, 5, 1.4)
		assert(AudioManager.current_bgm_world_id == 5, "World transition signal must update BGM world to 5")
		assert(AudioManager._active_bgm_player.stream == AudioManager.world_bgm_streams[5], "World transition signal must trigger World 5 track")
		print("✓ Test 6: EnvironmentManager.world_transition_started signal triggers crossfade to target world")

	# Test 7: Campaign Mode game_started signal syncs to level world_id
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	var dummy_level = LevelData.new()
	dummy_level.world_id = 3
	GameManager.current_level_data = dummy_level
	GameManager.game_started.emit()
	assert(AudioManager.current_bgm_world_id == 3, "Campaign game_started must select level world_id (World 3)")
	assert(AudioManager._active_bgm_player.stream == AudioManager.world_bgm_streams[3], "Active player must play World 3 track")
	print("✓ Test 7: Campaign level start triggers correct world-specific BGM")

	# Test 8: Stop BGM and fade out BGM cleanly reset players
	AudioManager.stop_bgm()
	assert(not AudioManager._bgm_player_a.playing, "Player A must be stopped")
	assert(not AudioManager._bgm_player_b.playing, "Player B must be stopped")
	print("✓ Test 8: stop_bgm stops all BGM players cleanly")

	print("--- ALL MULTI-WORLD AUDIO TESTS PASSED SUCCESSFULLY ---")
	get_tree().quit(0)

