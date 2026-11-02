extends Node

const ARTIFACT_DIR: String = "C:/Users/nilay/.gemini/antigravity/brain/168cd6c5-01d5-4f99-a71f-b22b8e539d64"

func _ready() -> void:
	print("Capturing Campaign Menu World 2 in Development Testing Unlock Mode...")

	# Ensure dev mode is enabled
	ProgressionManager.set_dev_unlock_all_worlds(true)
	ProgressionManager.load_data()

	var menu_scene: PackedScene = preload("res://scenes/ui/campaign_menu.tscn")
	var menu: Control = menu_scene.instantiate()
	add_child(menu)

	# Select World 2
	menu.select_world(2)

	for i in range(15):
		await get_tree().process_frame

	var img: Image = get_viewport().get_texture().get_image()
	if img:
		img.save_png(ARTIFACT_DIR + "/campaign_menu_dev_unlock_world2_preview.png")
		print("✓ Captured: campaign_menu_dev_unlock_world2_preview.png")

	get_tree().quit(0)
