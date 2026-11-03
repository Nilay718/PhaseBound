extends Node

const ARTIFACT_DIR: String = "user://captures"
const SANDBOX_SAVE: String = "user://test_sandbox/test_capture_release_save.cfg"

func _ready() -> void:
	if not DirAccess.dir_exists_absolute(ARTIFACT_DIR):
		DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	print("Capturing Final Release Campaign Menu UI screenshots...")
	ProgressionManager.set_custom_save_path(SANDBOX_SAVE)
	ProgressionManager._set_defaults()

	var menu_scene: PackedScene = preload("res://scenes/ui/campaign_menu.tscn")

	# 1. Capture World 1
	var menu_w1: Control = menu_scene.instantiate()
	add_child(menu_w1)
	menu_w1.select_world(1)

	for i in range(15):
		await get_tree().process_frame

	var img_w1: Image = get_viewport().get_texture().get_image()
	if img_w1:
		img_w1.save_png(ARTIFACT_DIR + "/campaign_menu_release_w1_active.png")
		print("✓ Captured: campaign_menu_release_w1_active.png")

	menu_w1.queue_free()
	await get_tree().process_frame

	# 2. Capture World 2 (Locked)
	var menu_w2: Control = menu_scene.instantiate()
	add_child(menu_w2)
	menu_w2.select_world(2)

	for i in range(15):
		await get_tree().process_frame

	var img_w2: Image = get_viewport().get_texture().get_image()
	if img_w2:
		img_w2.save_png(ARTIFACT_DIR + "/campaign_menu_release_w2_locked.png")
		print("✓ Captured: campaign_menu_release_w2_locked.png")

	menu_w2.queue_free()

	# Cleanup sandbox
	if FileAccess.file_exists(SANDBOX_SAVE):
		DirAccess.remove_absolute(SANDBOX_SAVE)
	ProgressionManager.reset_save_path()

	get_tree().quit(0)

