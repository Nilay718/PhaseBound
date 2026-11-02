## Automated test suite for Phase 6: Menus, UI, and High Score Persistence.
extends Node


func _ready() -> void:
	print("\n--- BEGINNING PHASE 6 MENUS, UI & PERSISTENCE VERIFICATION ---")
	await get_tree().process_frame

	_test_save_load_persistence()
	_test_pause_resume_mechanics()
	_test_hud_ui_structure()
	_test_main_menu_interactions()

	print("--- ALL PHASE 6 UI & PERSISTENCE TESTS PASSED SUCCESSFULLY! ---")
	get_tree().quit(0)


func _test_save_load_persistence() -> void:
	print("Running Test 1: High score & audio settings persistence...")

	# Backup existing save data if any
	var original_high_score: int = GameManager.high_score
	var original_bgm: float = AudioManager.bgm_volume
	var original_sfx: float = AudioManager.sfx_volume

	# Set custom test values
	GameManager.high_score = 9999
	AudioManager.set_bgm_volume(0.42)
	AudioManager.set_sfx_volume(0.68)
	GameManager.save_data()

	# Clear runtime values to defaults
	GameManager.high_score = 0
	AudioManager.set_bgm_volume(0.8)
	AudioManager.set_sfx_volume(0.9)
	assert(GameManager.high_score == 0, "High score should be temporarily reset")

	# Reload from disk
	GameManager.load_data()
	assert(GameManager.high_score == 9999, "Persistent high score should reload as 9999, got %d" % GameManager.high_score)
	assert(abs(AudioManager.bgm_volume - 0.42) < 0.01, "Persistent BGM volume should reload as ~0.42, got %f" % AudioManager.bgm_volume)
	assert(abs(AudioManager.sfx_volume - 0.68) < 0.01, "Persistent SFX volume should reload as ~0.68, got %f" % AudioManager.sfx_volume)

	# Restore original values
	GameManager.high_score = original_high_score
	AudioManager.set_bgm_volume(original_bgm)
	AudioManager.set_sfx_volume(original_sfx)
	GameManager.save_data()

	print("✓ Test 1: Persistence save/load verified successfully")


func _test_pause_resume_mechanics() -> void:
	print("Running Test 2: Pause and resume mechanics...")

	GameManager.start_game()
	assert(GameManager.current_state == GameManager.State.PLAYING, "Game should be PLAYING")
	assert(not get_tree().paused, "Tree should not be paused")

	# Pause game
	GameManager.pause_game()
	assert(GameManager.current_state == GameManager.State.PAUSED, "Game state should be PAUSED")
	assert(get_tree().paused, "get_tree().paused should be true")

	# Resume game
	GameManager.resume_game()
	assert(GameManager.current_state == GameManager.State.PLAYING, "Game state should return to PLAYING")
	assert(not get_tree().paused, "get_tree().paused should be false")

	print("✓ Test 2: Pause and resume states correctly freeze/unfreeze tree")


func _test_hud_ui_structure() -> void:
	print("Running Test 3: HUD pause and game-over UI structure...")

	var hud_scene := preload("res://scenes/ui/hud.tscn")
	var hud: CanvasLayer = hud_scene.instantiate()
	add_child(hud)

	var pause_btn: Button = hud.get_node("MarginContainer/TopBar/PauseButton")
	var best_lbl: Label = hud.get_node("MarginContainer/TopBar/BestLabel")
	var pause_pnl: Control = hud.get_node("PausePanel")
	var resume_btn: Button = hud.get_node("PausePanel/VBox/ResumeButton")
	var game_over_pnl: Control = hud.get_node("GameOverPanel")

	assert(pause_btn != null, "HUD should have PauseButton")
	assert(best_lbl != null, "HUD should have BestLabel")
	assert(pause_pnl != null, "HUD should have PausePanel")
	assert(resume_btn != null, "PausePanel should have ResumeButton")
	assert(game_over_pnl != null, "HUD should have GameOverPanel")

	# Verify pause button triggers pause
	GameManager.start_game()
	pause_btn.emit_signal("pressed")
	assert(get_tree().paused, "Pause button press should pause game")
	assert(pause_pnl.visible, "PausePanel should be visible on pause")

	# Verify resume button unpauses
	resume_btn.emit_signal("pressed")
	assert(not get_tree().paused, "Resume button press should resume game")
	assert(not pause_pnl.visible, "PausePanel should be hidden on resume")

	hud.queue_free()
	print("✓ Test 3: HUD structure, PauseButton, and ResumeButton verified")


func _test_main_menu_interactions() -> void:
	print("Running Test 4: Main Menu scene and modals...")

	var menu_scene := preload("res://scenes/ui/main_menu.tscn")
	var menu: Control = menu_scene.instantiate()
	add_child(menu)

	var campaign_btn: Button = menu.get_node("VBoxContainer/CampaignButton")
	var endless_btn: Button = menu.get_node("VBoxContainer/EndlessButton")
	var settings_btn: Button = menu.get_node("VBoxContainer/SettingsButton")
	var about_btn: Button = menu.get_node("VBoxContainer/AboutButton")
	var title_lbl: Label = menu.get_node("VBoxContainer/TitleLabel")
	var tagline_lbl: Label = menu.get_node("VBoxContainer/TaglineLabel")
	var settings_pnl: Control = menu.get_node("SettingsPanel")
	var about_pnl: Control = menu.get_node("AboutPanel")
	var bgm_slider: HSlider = menu.get_node("SettingsPanel/Window/VBox/BgmRow/BgmSlider")
	var settings_close: Button = menu.get_node("SettingsPanel/Window/VBox/CloseButton")
	var about_close: Button = menu.get_node("AboutPanel/Window/VBox/CloseButton")

	assert(title_lbl.text == "PHASEBOUND", "Title must be PHASEBOUND")
	assert(tagline_lbl.text == "RUN BETWEEN REALITIES", "Tagline must be RUN BETWEEN REALITIES")
	assert(campaign_btn != null, "CampaignButton must exist")
	assert(endless_btn != null, "EndlessButton must exist")

	# Test Settings Modal opening and closing
	assert(not settings_pnl.visible, "Settings modal should be closed initially")
	settings_btn.emit_signal("pressed")
	assert(settings_pnl.visible, "Settings modal should open on SettingsButton press")

	# Test Volume Slider adjustment
	bgm_slider.value = 0.55
	assert(abs(AudioManager.bgm_volume - 0.55) < 0.01, "AudioManager BGM volume should update to slider value")

	settings_close.emit_signal("pressed")
	assert(not settings_pnl.visible, "Settings modal should close on CloseButton press")

	# Test About Modal opening and closing
	assert(not about_pnl.visible, "About modal should be closed initially")
	about_btn.emit_signal("pressed")
	assert(about_pnl.visible, "About modal should open on AboutButton press")
	about_close.emit_signal("pressed")
	assert(not about_pnl.visible, "About modal should close on CloseButton press")

	menu.queue_free()
	print("✓ Test 4: Main Menu elements, modals, and volume controls verified")
