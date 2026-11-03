extends Node

const ARTIFACT_DIR: String = "user://captures"


func _ready() -> void:
	if not DirAccess.dir_exists_absolute(ARTIFACT_DIR):
		DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	print("Starting Wardrobe UI visual capture...")

	# Baseline progression: World 2 completed so Reactor Hazard is unlocked
	ProgressionManager._set_defaults()
	for i in range(1, 7):
		ProgressionManager.level_records["w2_l%02d" % i] = {"completed": true, "stars": 3}

	var menu_scene: PackedScene = preload("res://scenes/ui/main_menu.tscn")
	var menu: Control = menu_scene.instantiate()
	add_child(menu)

	for i in range(10):
		await get_tree().process_frame

	# 1. Capture Main Menu with WARDROBE button
	var img1: Image = get_viewport().get_texture().get_image()
	if img1:
		img1.save_png(ARTIFACT_DIR + "/main_menu_with_wardrobe_button.png")
		print("✓ Captured: main_menu_with_wardrobe_button.png")

	# 2. Open Wardrobe (Neon Runner, Blue Phase)
	menu._on_wardrobe_pressed()
	for i in range(10):
		await get_tree().process_frame

	var img2: Image = get_viewport().get_texture().get_image()
	if img2:
		img2.save_png(ARTIFACT_DIR + "/wardrobe_default_blue_phase.png")
		print("✓ Captured: wardrobe_default_blue_phase.png")

	# 3. Preview Reactor Hazard, toggle to Magenta Phase
	menu._select_wardrobe_skin("reactor")
	menu._on_wardrobe_toggle_phase_pressed()
	for i in range(10):
		await get_tree().process_frame

	var img3: Image = get_viewport().get_texture().get_image()
	if img3:
		img3.save_png(ARTIFACT_DIR + "/wardrobe_reactor_magenta_phase.png")
		print("✓ Captured: wardrobe_reactor_magenta_phase.png")

	# 4. Preview Void Walker (Locked state)
	menu._select_wardrobe_skin("void")
	for i in range(10):
		await get_tree().process_frame

	var img4: Image = get_viewport().get_texture().get_image()
	if img4:
		img4.save_png(ARTIFACT_DIR + "/wardrobe_void_locked_preview.png")
		print("✓ Captured: wardrobe_void_locked_preview.png")

	# 5. Preview Phase Pilot (toggle back to Blue)
	menu._select_wardrobe_skin("core_master")
	menu._on_wardrobe_toggle_phase_pressed()
	for i in range(10):
		await get_tree().process_frame

	var img5: Image = get_viewport().get_texture().get_image()
	if img5:
		img5.save_png(ARTIFACT_DIR + "/wardrobe_phase_pilot_blue_phase.png")
		print("✓ Captured: wardrobe_phase_pilot_blue_phase.png")

	get_tree().quit(0)
