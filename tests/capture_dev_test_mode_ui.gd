extends Node

const ARTIFACT_DIR: String = "user://captures"
const SANDBOX_SAVE: String = "user://test_sandbox/test_capture_save.cfg"

func _ready() -> void:
	if not DirAccess.dir_exists_absolute(ARTIFACT_DIR):
		DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	print("Capturing Developer Level Testing Mode UI screenshots...")
	ProgressionManager.set_custom_save_path(SANDBOX_SAVE)

	# 1. Capture DEV TEST MODE: ON viewing World 4
	ProgressionManager._set_defaults()
	ProgressionManager.enable_dev_test_mode()

	var menu_scene: PackedScene = preload("res://scenes/ui/campaign_menu.tscn")
	var menu: Control = menu_scene.instantiate()
	add_child(menu)

	# Select World 4 (Void Dimension)
	menu.select_world(4)

	for i in range(15):
		await get_tree().process_frame

	var img_on: Image = get_viewport().get_texture().get_image()
	if img_on:
		img_on.save_png(ARTIFACT_DIR + "/campaign_menu_dev_test_mode_world4.png")
		print("✓ Captured: campaign_menu_dev_test_mode_world4.png")

	menu.queue_free()
	await get_tree().process_frame

	# 2. Capture DEV TEST MODE: OFF (Normal Progression) viewing World 4
	ProgressionManager.disable_dev_test_mode()
	var menu_off: Control = menu_scene.instantiate()
	add_child(menu_off)

	menu_off.select_world(4)

	for i in range(15):
		await get_tree().process_frame

	var img_off: Image = get_viewport().get_texture().get_image()
	if img_off:
		img_off.save_png(ARTIFACT_DIR + "/campaign_menu_normal_mode_world4_locked.png")
		print("✓ Captured: campaign_menu_normal_mode_world4_locked.png")

	menu_off.queue_free()
	await get_tree().process_frame

	if FileAccess.file_exists(SANDBOX_SAVE):
		DirAccess.remove_absolute(SANDBOX_SAVE)
	ProgressionManager.reset_save_path()

	get_tree().quit(0)
