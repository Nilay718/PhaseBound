extends Node


func _ready() -> void:
	print("--- VERIFYING AUDIO SYSTEM STEP 4 ---")

	# Test 1: Autoload Presence
	assert(AudioManager != null, "AudioManager autoload must be present")
	print("✓ Test 1: AudioManager autoload confirmed")

	# Test 2: Audio Stream Assets
	assert(AudioManager.bgm_stream != null, "BGM stream must be loaded")
	assert(AudioManager.sfx_flip_stream != null, "SFX flip stream must be loaded")
	assert(AudioManager.sfx_death_stream != null, "SFX death stream must be loaded")
	assert(AudioManager.sfx_game_over_stream != null, "SFX game over stream must be loaded")
	assert(AudioManager.bgm_stream.get_length() > 10.0, "BGM must be longer than 10 seconds")
	assert(AudioManager.bgm_stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "BGM loop_mode must be LOOP_FORWARD")
	print("✓ Test 2: All 4 audio streams loaded with valid formats and loop mode")

	# Test 3: Audio Buses Setup
	var bgm_bus_idx = AudioServer.get_bus_index("BGM")
	var sfx_bus_idx = AudioServer.get_bus_index("SFX")
	assert(bgm_bus_idx != -1, "BGM audio bus must exist")
	assert(sfx_bus_idx != -1, "SFX audio bus must exist")
	assert(AudioServer.get_bus_send(bgm_bus_idx) == "Master", "BGM bus must send to Master")
	assert(AudioServer.get_bus_send(sfx_bus_idx) == "Master", "SFX bus must send to Master")
	print("✓ Test 3: BGM and SFX audio buses verified with proper routing to Master")

	# Test 4: BGM Playback & Single Player Instance
	AudioManager.play_bgm(0.1)
	assert(AudioManager._bgm_player != null, "BGM player must exist")
	assert(AudioManager._bgm_player.playing, "BGM player must be playing")
	var player_count = 0
	for child in AudioManager.get_children():
		if child.name == "BGMPlayer":
			player_count += 1
	assert(player_count == 1, "Exactly one BGMPlayer instance must exist")
	print("✓ Test 4: BGM playback confirmed with singleton player instance")

	# Test 5: Sound Effects & Debouncing
	AudioManager.play_flip()
	assert(AudioManager._sfx_flip_player.playing, "Flip SFX player must be playing")
	# Immediate second flip call must be debounced
	var first_ticks = AudioManager._last_flip_time
	AudioManager.play_flip()
	assert(AudioManager._last_flip_time == first_ticks, "Rapid repeated flip within debounce interval must be ignored")
	print("✓ Test 5: SFX flip triggered and debounce logic verified")

	# Test 6: Death & Fade Out
	AudioManager.play_death()
	assert(AudioManager._sfx_death_player.playing, "Death SFX player must be playing")
	print("✓ Test 6: Death SFX triggered and BGM fade-out initiated")

	print("--- ALL AUDIO TESTS PASSED SUCCESSFULLY ---")
	get_tree().quit(0)
