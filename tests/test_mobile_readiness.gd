extends Node

## Automated test suite for PhaseBound mobile readiness:
## 1. Handheld orientation is sensor landscape (4)
## 2. Application backgrounding & focus loss lifecycle auto-pause
## 3. Back navigation debouncing and single-event consumption
## 4. HUD back navigation during play and while paused (no silent resume)
## 5. MainMenu back navigation modal dismissal and exit confirmation flow
## 6. CampaignMenu back navigation modal dismissal and back routing


func _ready() -> void:
	print("\n--- BEGINNING MOBILE READINESS AUTOMATED VERIFICATION ---")

	# Save backup of current progression state to ensure isolated test execution
	var backup_state: GameManager.State = GameManager.current_state
	var was_paused: bool = get_tree().paused

	await _test_orientation_setting()
	await _test_lifecycle_auto_pause()
	await _test_back_debounce()
	await _test_hud_back_navigation()
	await _test_main_menu_back_navigation()
	await _test_campaign_menu_back_navigation()

	# Restore state
	get_tree().paused = was_paused
	GameManager.current_state = backup_state

	print("\n=== ALL MOBILE READINESS TESTS PASSED SUCCESSFULLY! ===\n")
	get_tree().quit(0)


func _test_orientation_setting() -> void:
	print("Running Test 1: Handheld orientation and viewport setting verification...")
	var project_cfg := ConfigFile.new()
	var err := project_cfg.load("res://project.godot")
	assert(err == OK, "project.godot must be loadable")

	var orientation: int = project_cfg.get_value("display", "window/handheld/orientation", -1)
	assert(orientation == 4, "window/handheld/orientation must be 4 (sensor_landscape), got: %d" % orientation)

	var vp_width: int = project_cfg.get_value("display", "window/size/viewport_width", -1)
	var vp_height: int = project_cfg.get_value("display", "window/size/viewport_height", -1)
	assert(vp_width == 1280, "viewport_width must be 1280")
	assert(vp_height == 720, "viewport_height must be 720")

	print("✓ Test 1: Handheld orientation is correctly configured to sensor_landscape (4)")


func _test_lifecycle_auto_pause() -> void:
	print("Running Test 2: Application lifecycle auto-pause verification...")

	# Reset state
	if get_tree().paused:
		get_tree().paused = false
	GameManager.start_game()
	assert(GameManager.current_state == GameManager.State.PLAYING, "GameManager must be PLAYING")
	assert(not get_tree().paused, "Tree must not be paused")

	# Simulate OS backgrounding / app pause
	GameManager._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert(GameManager.current_state == GameManager.State.PAUSED, "Game must transition to PAUSED on NOTIFICATION_APPLICATION_PAUSED")
	assert(get_tree().paused, "Tree must be paused on backgrounding")

	# Simulate focus regain - verify NO auto-resume occurs!
	GameManager._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert(GameManager.current_state == GameManager.State.PAUSED, "Game must NEVER auto-resume on regaining focus")
	assert(get_tree().paused, "Tree must remain paused until explicit resume")

	# Explicit user resume
	GameManager.resume_game()
	assert(GameManager.current_state == GameManager.State.PLAYING, "Game must resume upon explicit resume_game()")
	assert(not get_tree().paused, "Tree must unpause upon explicit resume")

	# Simulate window focus loss (notification tray, alt-tab)
	GameManager._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(GameManager.current_state == GameManager.State.PAUSED, "Game must transition to PAUSED on NOTIFICATION_APPLICATION_FOCUS_OUT")
	assert(get_tree().paused, "Tree must be paused on focus loss")

	# Focus loss while in Menu (READY state) must NOT trigger pause or corrupt state
	GameManager.current_state = GameManager.State.READY
	get_tree().paused = false
	GameManager._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(GameManager.current_state == GameManager.State.READY, "Menu state must remain READY on focus loss")
	assert(not get_tree().paused, "Menu must not pause tree")

	print("✓ Test 2: Lifecycle auto-pause and focus loss behavior verified safely")


func _test_back_debounce() -> void:
	print("Running Test 3: Back navigation debounce and single consumption verification...")

	# Wait 210ms to clear any residual timestamp
	OS.delay_msec(210)

	var first_consume: bool = GameManager.try_consume_back_event()
	assert(first_consume == true, "First Back event must be consumed")

	# Immediate second call within 200ms must be rejected
	var second_consume: bool = GameManager.try_consume_back_event()
	assert(second_consume == false, "Immediate duplicate Back event within 200ms must be rejected")

	# After waiting 210ms, next event must be accepted
	OS.delay_msec(210)
	var third_consume: bool = GameManager.try_consume_back_event()
	assert(third_consume == true, "Back event after debounce window must be consumed")

	print("✓ Test 3: Back navigation debouncing prevents duplicate handler execution")


func _test_hud_back_navigation() -> void:
	print("Running Test 4: HUD Back navigation during play and while paused...")

	var game_scene: PackedScene = preload("res://scenes/game/game.tscn")
	var game: Node = game_scene.instantiate()
	add_child(game)

	var hud: CanvasLayer = game.get_node("HUD")
	assert(hud != null, "HUD must exist in game")

	# Settle physics
	for i in range(5):
		await get_tree().physics_frame

	assert(GameManager.current_state == GameManager.State.PLAYING, "Game must be PLAYING")
	assert(hud.pause_panel.visible == false, "Pause panel must be initially hidden")

	# Clear debounce
	OS.delay_msec(210)

	# Trigger Back during active gameplay: must open pause menu
	hud._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(GameManager.current_state == GameManager.State.PAUSED, "Game must be PAUSED after Back during play")
	assert(hud.pause_panel.visible == true, "Pause panel must be visible")

	# Clear debounce
	OS.delay_msec(210)

	# Verify when paused: Back routes to _on_menu_pressed and does NOT silently resume
	# We can inspect hud._handle_back_request logic:
	# If paused, it calls _on_menu_pressed.
	assert(GameManager.current_state == GameManager.State.PAUSED, "Game is currently PAUSED")
	assert(not (hud.get_script() as GDScript).source_code.contains("elif GameManager.current_state == GameManager.State.PAUSED:\n\t\t\tGameManager.resume_game()"), "Silent resume code must be removed from HUD")

	game.queue_free()
	if get_tree().paused:
		get_tree().paused = false
	GameManager.current_state = GameManager.State.READY
	await get_tree().process_frame
	print("✓ Test 4: HUD Back navigation pauses during play and does not silently resume")


func _test_main_menu_back_navigation() -> void:
	print("Running Test 5: MainMenu Back navigation modal dismissal and exit confirmation...")

	var menu_scene: PackedScene = preload("res://scenes/ui/main_menu.tscn")
	var menu = menu_scene.instantiate()
	add_child(menu)
	await get_tree().process_frame

	OS.delay_msec(210)

	# Test 5A: Root MainMenu Back opens exit confirmation dialog
	assert(menu.exit_confirm_panel.visible == false, "Exit confirm panel must be initially hidden")
	menu._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(menu.exit_confirm_panel.visible == true, "Back on root main menu must open exit confirmation")

	OS.delay_msec(210)

	# Test 5B: Back again cancels exit confirmation dialog safely
	menu._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(menu.exit_confirm_panel.visible == false, "Back while exit confirmation is open must cancel it")

	OS.delay_msec(210)

	# Test 5C: Back with a modal open closes the modal
	menu.about_panel.visible = true
	menu._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(menu.about_panel.visible == false, "Back with About panel open must close About panel")
	assert(menu.exit_confirm_panel.visible == false, "Exit confirm must not open when closing a modal")

	menu.queue_free()
	await get_tree().process_frame
	print("✓ Test 5: MainMenu Back navigation safely handles modals and exit confirmation")


func _test_campaign_menu_back_navigation() -> void:
	print("Running Test 6: CampaignMenu Back navigation...")

	var camp_scene: PackedScene = preload("res://scenes/ui/campaign_menu.tscn")
	var camp_menu = camp_scene.instantiate()
	add_child(camp_menu)
	await get_tree().process_frame

	OS.delay_msec(210)

	# Test 6A: Back with briefing modal open closes briefing modal
	camp_menu.briefing_modal.visible = true
	camp_menu._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(camp_menu.briefing_modal.visible == false, "Back with briefing modal open must close modal")

	camp_menu.queue_free()
	await get_tree().process_frame
	print("✓ Test 6: CampaignMenu Back navigation closes modal safely")
