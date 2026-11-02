extends Node

const ARTIFACT_DIR: String = "C:/Users/nilay/.gemini/antigravity-ide/brain/168cd6c5-01d5-4f99-a71f-b22b8e539d64"


func _ready() -> void:
	print("Starting Campaign World Select screen visual capture...")

	# Simulate completing World 1 to unlock World 2
	ProgressionManager._set_defaults()
	ProgressionManager.unlock_world(2)

	var menu_scene: PackedScene = preload("res://scenes/ui/campaign_menu.tscn")
	var menu: Control = menu_scene.instantiate()
	add_child(menu)

	# Select World 2
	menu.select_world(2)

	for i in range(15):
		await get_tree().process_frame

	var img: Image = get_viewport().get_texture().get_image()
	if img:
		img.save_png(ARTIFACT_DIR + "/campaign_world_select_world2_preview.png")
		print("✓ Captured: campaign_world_select_world2_preview.png (1280x720)")

	get_tree().quit(0)
