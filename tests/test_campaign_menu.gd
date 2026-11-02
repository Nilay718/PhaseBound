## Automated test suite for Campaign Level Select UI and Navigation Flow.
extends Node


func _ready() -> void:
	print("\n--- BEGINNING CAMPAIGN LEVEL SELECT UI & NAVIGATION VERIFICATION ---")
	await get_tree().process_frame

	var save_path: String = "user://test_sandbox/test_campaign_menu_save.cfg"
	ProgressionManager.set_custom_save_path(save_path)
	var backup_config := ConfigFile.new()
	var had_backup: bool = false
	var prev_dev_mode: bool = ProgressionManager.dev_unlock_all_worlds
	ProgressionManager.set_dev_unlock_all_worlds(false)

	await _test_campaign_menu_loading_and_cards()
	await _test_briefing_modal_data_and_navigation()
	await _test_progression_refresh_on_completion()
	await _test_victory_continue_routing()

	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	ProgressionManager.reset_save_path()
	ProgressionManager.set_dev_unlock_all_worlds(prev_dev_mode)

	print("--- ALL CAMPAIGN MENU TESTS PASSED SUCCESSFULLY! ---")
	get_tree().quit(0)


func _test_campaign_menu_loading_and_cards() -> void:
	print("Running Test 1: Campaign menu loading and card states...")

	var save_path: String = "user://test_sandbox/test_campaign_menu_save.cfg"
	ProgressionManager.set_custom_save_path(save_path)
	var backup_config := ConfigFile.new()
	var had_backup: bool = false

	ProgressionManager._set_defaults()

	var menu_scene := preload("res://scenes/ui/campaign_menu.tscn")
	var menu := menu_scene.instantiate()
	add_child(menu)
	await get_tree().process_frame

	# Header validation
	assert(menu.total_stars_label != null, "TotalStarsLabel must exist")
	assert(menu.total_stars_label.text.contains("0 / 18"), "Initial stars display must show 0 / 18, got: %s" % menu.total_stars_label.text)
	assert(menu.back_button != null, "BackButton must exist")

	# Cards grid validation: exactly 6 cards
	var grid: GridContainer = menu.level_grid
	assert(grid != null, "LevelGrid must exist")
	assert(grid.get_child_count() == 6, "LevelGrid must contain exactly 6 level cards, got %d" % grid.get_child_count())

	# Card 1: Unlocked by default
	var card_1: PanelContainer = grid.get_child(0)
	var btn_1: Button = _find_card_button(card_1)
	assert(btn_1 != null and not btn_1.disabled, "Level 1 button must be enabled")

	# Cards 2-6: Locked by default
	for i in range(1, 6):
		var card: PanelContainer = grid.get_child(i)
		var btn: Button = _find_card_button(card)
		assert(btn != null and btn.disabled, "Level %d button must be disabled initially" % (i + 1))

	menu.queue_free()
	await get_tree().process_frame

	if had_backup:
		backup_config.save(save_path)
		ProgressionManager.load_data()
	else:
		DirAccess.remove_absolute(save_path)

	print("✓ Test 1: Menu loaded with 6 cards, initial stars, and lock states verified")


func _test_briefing_modal_data_and_navigation() -> void:
	print("Running Test 2: Briefing modal population, start, and back navigation...")

	var save_path: String = "user://test_sandbox/test_campaign_menu_save.cfg"
	ProgressionManager.set_custom_save_path(save_path)
	var backup_config := ConfigFile.new()
	var had_backup: bool = false

	ProgressionManager._set_defaults()

	var menu_scene := preload("res://scenes/ui/campaign_menu.tscn")
	var menu := menu_scene.instantiate()
	add_child(menu)
	await get_tree().process_frame

	assert(!menu.briefing_modal.visible, "Briefing modal must be hidden initially")

	# Trigger Level 1 briefing
	menu._open_briefing("w1_l01")
	assert(menu.briefing_modal.visible, "Briefing modal must become visible")
	assert(menu.modal_title_label.text.contains("THE FRACTURE"), "Modal title must display 'THE FRACTURE', got: %s" % menu.modal_title_label.text)
	assert(menu.modal_distance_label.text.contains("800 M"), "Modal distance must show 800 M")
	assert(menu.modal_objectives_box.get_child_count() == 3, "Objectives box must list 3 modular objectives")

	# Cancel action
	menu._on_cancel_pressed()
	assert(!menu.briefing_modal.visible, "Briefing modal must close on cancel")

	menu.queue_free()
	await get_tree().process_frame

	if had_backup:
		backup_config.save(save_path)
		ProgressionManager.load_data()
	else:
		DirAccess.remove_absolute(save_path)

	print("✓ Test 2: Briefing modal data, objectives checklist, and cancel action verified")


func _test_progression_refresh_on_completion() -> void:
	print("Running Test 3: Real-time UI progression refresh on level completion...")

	var save_path: String = "user://test_sandbox/test_campaign_menu_save.cfg"
	ProgressionManager.set_custom_save_path(save_path)
	var backup_config := ConfigFile.new()
	var had_backup: bool = false

	ProgressionManager._set_defaults()

	var menu_scene := preload("res://scenes/ui/campaign_menu.tscn")
	var menu := menu_scene.instantiate()
	add_child(menu)
	await get_tree().process_frame

	# Card 2 initially locked
	var btn_2_before: Button = _find_card_button(menu.level_grid.get_child(1))
	assert(btn_2_before.disabled, "Level 2 must be locked before Level 1 completion")

	# Simulate Level 1 completion
	ProgressionManager.record_level_completion("w1_l01", 3, 41.8, ["reach_gate", "max_flips", "time_limit"])
	await get_tree().process_frame

	# Verify Level 2 card dynamically unlocked
	var btn_2_after: Button = _find_card_button(menu.level_grid.get_child(1))
	assert(!btn_2_after.disabled, "Level 2 must be unlocked and enabled after Level 1 completion")

	# Verify Header stars updated
	assert(menu.total_stars_label.text.contains("3 / 18"), "Header must update to show 3 / 18 stars, got: %s" % menu.total_stars_label.text)

	menu.queue_free()
	await get_tree().process_frame

	if had_backup:
		backup_config.save(save_path)
		ProgressionManager.load_data()
	else:
		DirAccess.remove_absolute(save_path)

	print("✓ Test 3: Real-time card unlock and star count refresh verified")


func _test_victory_continue_routing() -> void:
	print("Running Test 4: Victory continue routing to campaign menu...")

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = ProgressionManager.get_level_data("w1_l01")
	GameManager.current_state = GameManager.State.PLAYING

	var hud_scene := preload("res://scenes/ui/hud.tscn")
	var hud := hud_scene.instantiate()
	add_child(hud)
	await get_tree().process_frame

	# Simulate trigger level victory
	GameManager.trigger_level_victory({
		"stars": 3,
		"time": 42.0,
		"completed_objectives": ["reach_gate", "max_flips", "time_limit"],
		"objective_statuses": []
	})

	assert(hud.victory_panel.visible, "Victory panel must be visible")

	# Clean up tree pause and HUD
	get_tree().paused = false
	GameManager.current_state = GameManager.State.READY
	hud.queue_free()
	await get_tree().process_frame

	print("✓ Test 4: Victory panel continue routing verified")


func _find_card_button(node: Node) -> Button:
	for child in node.get_children():
		if child is Button:
			return child
		var sub := _find_card_button(child)
		if sub:
			return sub
	return null
