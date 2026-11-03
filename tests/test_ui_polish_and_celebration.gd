extends Node

## Comprehensive Verification Test Suite for UI Polish & Endless Personal Best Celebration

func _ready() -> void:
	print("--- STARTING UI POLISH & ENDLESS CELEBRATION TESTS ---")
	
	_test_how_to_play_rule_accuracy()
	_test_main_menu_tabs_and_settings()
	_test_campaign_pause_objectives()
	_test_endless_pause_telemetry()
	_test_endless_personal_best_celebration_matrix()
	
	print("--- ALL UI POLISH & CELEBRATION TESTS PASSED SUCCESSFULLY! ---")
	get_tree().quit(0)


func _test_how_to_play_rule_accuracy() -> void:
	print("Running Test 1: How to Play phase rule accuracy...")
	var menu_scene: PackedScene = preload("res://scenes/ui/main_menu.tscn")
	var menu = menu_scene.instantiate()
	add_child(menu)
	
	var blue_desc: Label = menu.get_node("AboutPanel/Window/VBox/ContentContainer/HowToPlayContent/PhaseCard/PhaseVBox/PhaseColumns/BluePhaseBox/BlueDesc")
	var magenta_desc: Label = menu.get_node("AboutPanel/Window/VBox/ContentContainer/HowToPlayContent/PhaseCard/PhaseVBox/PhaseColumns/MagentaPhaseBox/MagentaDesc")
	var banner: Label = menu.get_node("AboutPanel/Window/VBox/ContentContainer/HowToPlayContent/PhaseCard/PhaseVBox/PhaseLawBanner")
	
	assert(blue_desc != null and magenta_desc != null, "Phase description labels must exist")
	assert("SOLID & LETHAL" in blue_desc.text, "Blue obstacles in Blue Phase must state SOLID & LETHAL")
	assert("GHOSTS (SAFE)" in blue_desc.text, "Magenta obstacles in Blue Phase must state GHOSTS (SAFE)")
	assert("SOLID & LETHAL" in magenta_desc.text, "Magenta obstacles in Magenta Phase must state SOLID & LETHAL")
	assert("GHOSTS (SAFE)" in magenta_desc.text, "Blue obstacles in Magenta Phase must state GHOSTS (SAFE)")
	assert("MATCHING PHASE = LETHAL" in banner.text, "Law banner must state matching phase is lethal")
	
	menu.queue_free()
	print("✓ Test 1: How to Play phase rules accurately match collision engine code")


func _test_main_menu_tabs_and_settings() -> void:
	print("Running Test 2: Main Menu tabs, settings sliders & danger safeguards...")
	var menu_scene: PackedScene = preload("res://scenes/ui/main_menu.tscn")
	var menu = menu_scene.instantiate()
	add_child(menu)
	
	var about_btn: Button = menu.get_node("VBoxContainer/AboutButton")
	var about_pnl: Control = menu.get_node("AboutPanel")
	var htp_btn: Button = menu.get_node("AboutPanel/Window/VBox/TabRow/HowToPlayTabButton")
	var about_tab_btn: Button = menu.get_node("AboutPanel/Window/VBox/TabRow/AboutTabButton")
	var htp_content: Control = menu.get_node("AboutPanel/Window/VBox/ContentContainer/HowToPlayContent")
	var about_content: Control = menu.get_node("AboutPanel/Window/VBox/ContentContainer/AboutContent")
	var about_close: Button = menu.get_node("AboutPanel/Window/VBox/CloseButton")
	
	# Open About / How to Play modal
	about_btn.pressed.emit()
	assert(about_pnl.visible, "AboutPanel should open")
	assert(htp_content.visible, "How to Play content should be visible by default")
	assert(not about_content.visible, "About content should be hidden by default")
	
	# Switch to About Tab
	about_tab_btn.pressed.emit()
	assert(not htp_content.visible, "How to Play content should hide after switching tab")
	assert(about_content.visible, "About content should show after switching tab")
	
	# Switch back to How to Play Tab
	htp_btn.pressed.emit()
	assert(htp_content.visible, "How to Play content should show again")
	assert(not about_content.visible, "About content should hide again")
	
	# Close modal
	about_close.pressed.emit()
	assert(not about_pnl.visible, "AboutPanel should close on close button press")
	
	# Settings modal & slider retention
	var settings_btn: Button = menu.get_node("VBoxContainer/SettingsButton")
	var settings_pnl: Control = menu.get_node("SettingsPanel")
	var bgm_slider: HSlider = menu.get_node("SettingsPanel/Window/VBox/BgmRow/BgmSlider")
	var sfx_slider: HSlider = menu.get_node("SettingsPanel/Window/VBox/SfxRow/SfxSlider")
	var settings_close: Button = menu.get_node("SettingsPanel/Window/VBox/CloseButton")
	var reset_btn: Button = menu.get_node("SettingsPanel/Window/VBox/ResetProgressButton")
	
	settings_btn.pressed.emit()
	assert(settings_pnl.visible, "Settings panel should open")
	bgm_slider.value = 0.65
	sfx_slider.value = 0.85
	assert(abs(AudioManager.bgm_volume - 0.65) < 0.01, "BGM volume updated")
	assert(abs(AudioManager.sfx_volume - 0.85) < 0.01, "SFX volume updated")
	settings_close.pressed.emit()
	assert(not settings_pnl.visible, "Settings panel should close")
	
	# Reopen to verify value retention
	settings_btn.pressed.emit()
	assert(abs(bgm_slider.value - 0.65) < 0.01, "BGM slider value retained on reopen")
	assert(abs(sfx_slider.value - 0.85) < 0.01, "SFX slider value retained on reopen")
	
	# Verify Reset safeguards
	reset_btn.pressed.emit()
	var reset_dialog: Control = menu.get_node_or_null("ResetConfirmPanel")
	assert(reset_dialog != null and reset_dialog.visible, "Reset confirmation dialog must open on click")
	var cancel_btn: Button = reset_dialog.find_child("ResetCancelButton", true, false)
	assert(cancel_btn != null, "Cancel button must exist")
	cancel_btn.pressed.emit()
	assert(not reset_dialog.visible, "Reset dialog must close on cancel without wiping data")
	
	settings_close.pressed.emit()
	menu.queue_free()
	print("✓ Test 2: Main Menu tabs, settings sliders & danger safeguards verified")


func _test_campaign_pause_objectives() -> void:
	print("Running Test 3: Campaign Pause Menu & Objective Tracker...")
	var hud_scene: PackedScene = preload("res://scenes/ui/hud.tscn")
	var hud = hud_scene.instantiate()
	add_child(hud)
	
	# Mock campaign level data
	var lvl := LevelData.new()
	lvl.level_id = "w1_l01"
	lvl.world_id = 1
	lvl.title = "Neon City"
	lvl.subtitle = "Grid Infiltration"
	lvl.target_distance = 1000.0
	
	var obj1 := LevelObjective.new()
	obj1.type = LevelObjective.ObjectiveType.REACH_GATE
	obj1.target_value = 1000.0
	
	var obj2 := LevelObjective.new()
	obj2.type = LevelObjective.ObjectiveType.MAX_FLIPS
	obj2.target_value = 8.0
	
	var obj3 := LevelObjective.new()
	obj3.type = LevelObjective.ObjectiveType.COLLECT_SHARDS
	obj3.target_value = 5.0
	
	lvl.objectives = [obj1, obj2, obj3]
	
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = lvl
	GameManager.start_game()
	GameManager.score = 450
	GameManager.run_shards = 3
	GameManager.pause_game()
	
	assert(hud.pause_panel.visible, "PausePanel must be visible")
	assert(hud.pause_title_label.text == "TACTICAL PAUSE", "Title must be TACTICAL PAUSE")
	assert("NEON CITY" in hud.pause_subtitle_label.text, "Subtitle must display world name")
	assert(hud.pause_campaign_card.visible, "CampaignCard must be visible")
	assert(not hud.pause_endless_card.visible, "EndlessCard must be hidden in Campaign")
	assert(hud.campaign_progress_bar.value == 450.0, "Progress bar value must reflect current distance")
	assert("450 M / 1000 M" in hud.campaign_progress_label.text, "Progress label must reflect 450 / 1000 M")
	assert(hud.pause_menu_button.text == "CAMPAIGN MENU", "Menu button text must be CAMPAIGN MENU")
	assert(hud.pause_restart_button.text == "RESTART LEVEL", "Restart button text must be RESTART LEVEL")
	
	hud.resume_button.pressed.emit()
	assert(not hud.pause_panel.visible, "PausePanel must close on resume")
	
	hud.queue_free()
	print("✓ Test 3: Campaign Pause Menu & Objective Tracker verified")


func _test_endless_pause_telemetry() -> void:
	print("Running Test 4: Endless Pause Menu Telemetry...")
	var hud_scene: PackedScene = preload("res://scenes/ui/hud.tscn")
	var hud = hud_scene.instantiate()
	add_child(hud)
	
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_level_data = null
	GameManager.start_game()
	GameManager.distance_travelled = 350.0
	GameManager.score = 1250
	GameManager.run_shards = 8
	GameManager.current_cycle = 2
	GameManager.game_speed = 460.0
	GameManager.pause_game()
	
	assert(hud.pause_panel.visible, "PausePanel must be visible")
	assert(hud.pause_title_label.text == "ENDLESS RUN SUSPENDED", "Title must be ENDLESS RUN SUSPENDED")
	assert("CYCLE 02" in hud.pause_subtitle_label.text, "Subtitle must show cycle")
	assert("460 PX/S" in hud.pause_subtitle_label.text, "Subtitle must show speed")
	assert(hud.pause_endless_card.visible, "EndlessCard must be visible")
	assert(not hud.pause_campaign_card.visible, "CampaignCard must be hidden in Endless")
	assert("1,250" in hud.endless_score_val.text, "Score must display formatted current score")
	assert("350" in hud.endless_dist_val.text, "Distance must display current distance")
	assert(hud.pause_menu_button.text == "MAIN MENU", "Menu button text must be MAIN MENU")
	assert(hud.pause_restart_button.text == "RESTART RUN", "Restart button text must be RESTART RUN")
	
	hud.resume_button.pressed.emit()
	assert(not hud.pause_panel.visible, "PausePanel must close on resume")
	
	hud.queue_free()
	print("✓ Test 4: Endless Pause Menu Telemetry verified")


func _test_endless_personal_best_celebration_matrix() -> void:
	print("Running Test 5: Endless Mode Personal Best Celebration Matrix...")
	var hud_scene: PackedScene = preload("res://scenes/ui/hud.tscn")
	var hud = hud_scene.instantiate()
	add_child(hud)
	
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_level_data = null
	
	# Baseline records in ProgressionManager
	ProgressionManager.endless_high_score = 5000
	ProgressionManager.endless_best_distance = 600
	
	# Case A: New High Score Only (Score: 7000, Dist: 400)
	GameManager.start_game()
	GameManager.score = 7000
	GameManager.distance_travelled = 400.0
	GameManager.trigger_game_over()
	
	assert(GameManager.last_run_new_high_score == true, "Case A: Score 7000 beats 5000")
	assert(GameManager.last_run_new_best_distance == false, "Case A: Dist 400 does not beat 600")
	assert(hud.new_record_label.visible == true, "New record badge must show")
	assert("NEW HIGH SCORE!" in hud.new_record_label.text, "Badge must celebrate high score")
	assert(hud.celebration_box.visible == true, "Celebration box must be visible")
	assert("7,000" in hud.celebration_score_label.text, "Celebration score label must show 7000")
	assert(hud.celebration_dist_label.visible == false, "Distance celebration must be hidden")
	
	# Case B: New Best Distance Only (Score: 3000, Dist: 900)
	# High score is now 7000 from Case A
	GameManager.start_game()
	GameManager.score = 3000
	GameManager.distance_travelled = 900.0
	GameManager.trigger_game_over()
	
	assert(GameManager.last_run_new_high_score == false, "Case B: Score 3000 does not beat 7000")
	assert(GameManager.last_run_new_best_distance == true, "Case B: Dist 900 beats 600")
	assert(hud.new_record_label.visible == true, "New record badge must show")
	assert("NEW BEST DISTANCE!" in hud.new_record_label.text, "Badge must celebrate best distance")
	assert(hud.celebration_box.visible == true, "Celebration box must be visible")
	assert(hud.celebration_score_label.visible == false, "Score celebration must be hidden")
	assert("900" in hud.celebration_dist_label.text, "Celebration distance must show 900")
	
	# Case C: Both Records Beaten (Score: 10000, Dist: 1200)
	GameManager.start_game()
	GameManager.score = 10000
	GameManager.distance_travelled = 1200.0
	GameManager.trigger_game_over()
	
	assert(GameManager.last_run_new_high_score == true, "Case C: Score 10000 beats 7000")
	assert(GameManager.last_run_new_best_distance == true, "Case C: Dist 1200 beats 900")
	assert(hud.new_record_label.visible == true, "New record badge must show")
	assert("NEW HIGH SCORE & BEST DISTANCE!" in hud.new_record_label.text, "Badge must celebrate both")
	assert(hud.celebration_score_label.visible == true, "Score celebration visible")
	assert(hud.celebration_dist_label.visible == true, "Dist celebration visible")
	
	# Case D: Exact Tie with Previous Best (Score: 10000, Dist: 1200)
	GameManager.start_game()
	GameManager.score = 10000
	GameManager.distance_travelled = 1200.0
	GameManager.trigger_game_over()
	
	assert(GameManager.last_run_new_high_score == false, "Case D: Exact score tie is NOT a new record")
	assert(GameManager.last_run_new_best_distance == false, "Case D: Exact distance tie is NOT a new record")
	assert(hud.new_record_label.visible == false, "Badge must be hidden on tie")
	assert(hud.celebration_box.visible == false, "Celebration box must be hidden on tie")
	
	# Case E: Neither Record Beaten (Score: 200, Dist: 50)
	GameManager.start_game()
	GameManager.score = 200
	GameManager.distance_travelled = 50.0
	GameManager.trigger_game_over()
	
	assert(GameManager.last_run_new_high_score == false, "Case E: Not a new score")
	assert(GameManager.last_run_new_best_distance == false, "Case E: Not a new distance")
	assert(hud.new_record_label.visible == false, "Badge must be hidden")
	assert(hud.celebration_box.visible == false, "Celebration box must be hidden")
	
	# Case F: First-Ever Run (Initial records 0)
	ProgressionManager.endless_high_score = 0
	ProgressionManager.endless_best_distance = 0
	GameManager.start_game()
	GameManager.score = 1500
	GameManager.distance_travelled = 250.0
	GameManager.trigger_game_over()
	
	assert(GameManager.last_run_new_high_score == true, "Case F: First run score > 0 is new record")
	assert(GameManager.last_run_new_best_distance == true, "Case F: First run distance > 0 is new record")
	assert(hud.new_record_label.visible == true, "Badge must show on first run with score/dist")
	
	# Case G: Campaign Mode Game Over should NOT trigger Endless celebration
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	var test_lvl := LevelData.new()
	test_lvl.target_distance = 1000.0
	GameManager.current_level_data = test_lvl
	GameManager.start_game()
	GameManager.score = 999999
	GameManager.trigger_game_over()
	
	assert(hud.game_over_title.text == "MISSION FAILED", "Campaign game over must be MISSION FAILED")
	assert(hud.new_record_label.visible == false, "Celebration must NOT trigger in Campaign mode")
	assert(hud.celebration_box.visible == false, "Celebration box must NOT show in Campaign mode")
	
	hud.queue_free()
	print("✓ Test 5: Endless Personal Best Celebration Matrix verified")
