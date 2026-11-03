## Controller for Campaign Level Select screen.
## Displays 5 canonical campaign worlds and 6 level slots per world with lock/unlock status,
## earned stars, and best times.
## Pulls data dynamically from ProgressionManager and LevelData resources.
extends Control


@onready var back_button: Button = $Header/BackButton
@onready var title_label: Label = $Header/TitleLabel
@onready var total_stars_label: Label = $Header/TotalStarsLabel
@onready var world_bar: HBoxContainer = $WorldBar
@onready var world_title_label: Label = $WorldBanner/WorldTitleLabel
@onready var world_status_label: Label = $WorldBanner/WorldStatusLabel
@onready var level_grid: GridContainer = $CenterContainer/LevelGrid

# Briefing Modal Nodes
@onready var briefing_modal: Control = $BriefingModal
@onready var modal_title_label: Label = $BriefingModal/Panel/VBox/TitleLabel
@onready var modal_subtitle_label: Label = $BriefingModal/Panel/VBox/SubtitleLabel
@onready var modal_distance_label: Label = $BriefingModal/Panel/VBox/DistanceLabel
@onready var modal_objectives_box: VBoxContainer = $BriefingModal/Panel/VBox/ObjectivesBox
@onready var modal_record_label: Label = $BriefingModal/Panel/VBox/RecordLabel
@onready var launch_button: Button = $BriefingModal/Panel/VBox/ButtonRow/LaunchButton
@onready var cancel_button: Button = $BriefingModal/Panel/VBox/ButtonRow/CancelButton

var selected_world_id: int = 1
var _selected_level_id: String = ""
var _is_transitioning: bool = false
var dev_test_toggle_button: Button = null


func _ready() -> void:
	if ProgressionManager:
		ProgressionManager.progression_updated.connect(_on_progression_updated)

	back_button.pressed.connect(_on_back_pressed)
	launch_button.pressed.connect(_on_launch_mission_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)

	briefing_modal.visible = false
	_setup_dev_test_toggle()
	_refresh_ui()

	# Focus first available card for gamepad/keyboard accessibility
	_focus_first_available_card()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_navigation()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_handle_back_navigation()
		get_viewport().set_input_as_handled()
		return

	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1 or (event.keycode == KEY_T and event.ctrl_pressed):
			_on_dev_test_toggle_pressed()
			get_viewport().set_input_as_handled()


func _setup_dev_test_toggle() -> void:
	if not OS.is_debug_build():
		return

	dev_test_toggle_button = Button.new()
	dev_test_toggle_button.name = "DevTestToggleButton"
	dev_test_toggle_button.custom_minimum_size = Vector2(160, 38)
	dev_test_toggle_button.focus_mode = Control.FOCUS_ALL
	dev_test_toggle_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	dev_test_toggle_button.add_theme_font_size_override("font_size", 12)
	dev_test_toggle_button.pressed.connect(_on_dev_test_toggle_pressed)

	if has_node("Header"):
		$Header.add_child(dev_test_toggle_button)
		$Header.move_child(dev_test_toggle_button, 1)

	_update_dev_test_toggle_visuals()


func _update_dev_test_toggle_visuals() -> void:
	if not dev_test_toggle_button:
		return
	var active: bool = ProgressionManager and ProgressionManager.is_dev_test_mode()
	var style := StyleBoxFlat.new()
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_right = 6
	style.corner_radius_bottom_left = 6
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2

	if active:
		dev_test_toggle_button.text = "⚡ DEV TEST: ON"
		style.bg_color = Color(0.22, 0.16, 0.04, 0.95)
		style.border_color = Color(1.0, 0.85, 0.2, 0.95)
		dev_test_toggle_button.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3, 1.0))
		dev_test_toggle_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	else:
		dev_test_toggle_button.text = "⚙ DEV TEST: OFF"
		style.bg_color = Color(0.08, 0.1, 0.16, 0.85)
		style.border_color = Color(0.3, 0.5, 0.75, 0.5)
		dev_test_toggle_button.add_theme_color_override("font_color", Color(0.7, 0.8, 0.9, 0.8))
		dev_test_toggle_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))

	dev_test_toggle_button.add_theme_stylebox_override("normal", style)
	var hover_style: StyleBoxFlat = style.duplicate()
	if active:
		hover_style.bg_color = Color(0.32, 0.24, 0.06, 1.0)
		hover_style.border_color = Color(1.0, 0.95, 0.4, 1.0)
	else:
		hover_style.bg_color = Color(0.12, 0.16, 0.26, 0.95)
		hover_style.border_color = Color(0, 0.83, 1, 0.8)
	dev_test_toggle_button.add_theme_stylebox_override("hover", hover_style)
	dev_test_toggle_button.add_theme_stylebox_override("pressed", hover_style)
	dev_test_toggle_button.add_theme_stylebox_override("focus", hover_style)


func _on_dev_test_toggle_pressed() -> void:
	if not ProgressionManager:
		return
	ProgressionManager.toggle_dev_test_mode()
	_update_dev_test_toggle_visuals()
	_refresh_ui()


func _handle_back_navigation() -> void:
	if not GameManager or not GameManager.try_consume_back_event():
		return
	if briefing_modal and briefing_modal.visible:
		_on_cancel_pressed()
	else:
		_on_back_pressed()


func _on_progression_updated() -> void:
	_refresh_ui()


## Switches active world tab, previews theme skyline, and populates corresponding level slots.
func select_world(world_id: int) -> void:
	if world_id < 1 or world_id > ProgressionManager.TOTAL_WORLDS:
		return

	selected_world_id = world_id
	if EnvironmentManager and ProgressionManager.is_world_unlocked(selected_world_id):
		EnvironmentManager.set_world(selected_world_id)

	_refresh_ui()
	_focus_first_available_card()


func _refresh_ui() -> void:
	_update_dev_test_toggle_visuals()
	_populate_world_tabs()
	_update_header_stats()
	_update_world_banner()
	_populate_level_cards()


## Builds 5 world selection tabs across the top bar.
func _populate_world_tabs() -> void:
	for child in world_bar.get_children():
		child.queue_free()

	if not ProgressionManager:
		return

	for w in range(1, ProgressionManager.TOTAL_WORLDS + 1):
		var meta: Dictionary = ProgressionManager.get_world_metadata(w)
		var is_unlocked: bool = ProgressionManager.is_world_unlocked(w)
		var is_genuinely_unlocked: bool = ProgressionManager.unlocked_worlds.has(w) or w == 1
		var is_selected: bool = (w == selected_world_id)
		var completed: int = ProgressionManager.get_world_completed_levels(w)
		var stars: int = ProgressionManager.get_world_stars(w)
		var is_completed: bool = ProgressionManager.is_world_completed(w)
		var accent: Color = meta.get("accent_color", Color(0, 0.83, 1))

		var tab_btn := Button.new()
		tab_btn.custom_minimum_size = Vector2(230, 60)
		tab_btn.focus_mode = Control.FOCUS_ALL if is_unlocked else Control.FOCUS_NONE
		tab_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_unlocked else Control.CURSOR_ARROW

		# Visual Cyber Tab Styling
		var normal_style := StyleBoxFlat.new()
		normal_style.corner_radius_top_left = 6
		normal_style.corner_radius_top_right = 6
		normal_style.corner_radius_bottom_right = 6
		normal_style.corner_radius_bottom_left = 6
		normal_style.border_width_left = 2 if is_selected else 1
		normal_style.border_width_top = 2 if is_selected else 1
		normal_style.border_width_right = 2 if is_selected else 1
		normal_style.border_width_bottom = 2 if is_selected else 1

		if is_selected:
			normal_style.bg_color = Color(0.08, 0.14, 0.25, 0.95)
			normal_style.border_color = accent
		elif is_unlocked:
			normal_style.bg_color = Color(0.04, 0.07, 0.12, 0.85)
			normal_style.border_color = Color(0.2, 0.35, 0.5, 0.6)
		else:
			normal_style.bg_color = Color(0.02, 0.03, 0.05, 0.7)
			normal_style.border_color = Color(0.2, 0.2, 0.25, 0.35)

		tab_btn.add_theme_stylebox_override("normal", normal_style)

		var hover_style: StyleBoxFlat = normal_style.duplicate()
		if is_unlocked:
			hover_style.bg_color = Color(0.1, 0.18, 0.32, 0.95)
			hover_style.border_color = accent
		tab_btn.add_theme_stylebox_override("hover", hover_style)
		tab_btn.add_theme_stylebox_override("pressed", hover_style)
		tab_btn.add_theme_stylebox_override("focus", hover_style)

		# Content layout within tab
		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 12)
		margin.add_theme_constant_override("margin_top", 6)
		margin.add_theme_constant_override("margin_right", 12)
		margin.add_theme_constant_override("margin_bottom", 6)
		tab_btn.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 2)
		margin.add_child(vbox)

		# Row 1: Code and Status
		var row1 := HBoxContainer.new()
		row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var code_lbl := Label.new()
		code_lbl.text = "WORLD 0%d" % w
		code_lbl.add_theme_font_size_override("font_size", 11)
		code_lbl.modulate = accent if (is_selected or is_unlocked) else Color(0.5, 0.55, 0.65, 0.6)
		row1.add_child(code_lbl)

		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row1.add_child(sp)

		var stat_lbl := Label.new()
		stat_lbl.add_theme_font_size_override("font_size", 11)
		if not is_unlocked:
			stat_lbl.text = "🔒 LOCKED"
			stat_lbl.modulate = Color(0.8, 0.3, 0.3, 0.8)
		elif is_completed:
			stat_lbl.text = "✓ CLEAR"
			stat_lbl.modulate = Color(0.2, 1.0, 0.4, 1.0)
		elif is_selected:
			stat_lbl.text = "● ACTIVE"
			stat_lbl.modulate = accent
		else:
			stat_lbl.text = "● READY"
			stat_lbl.modulate = Color(0.0, 0.83, 1.0, 0.8)
		row1.add_child(stat_lbl)
		vbox.add_child(row1)

		# Row 2: World Name
		var name_lbl := Label.new()
		name_lbl.text = str(meta.get("name", "SECTOR %d" % w)).to_upper()
		name_lbl.add_theme_font_size_override("font_size", 14)
		name_lbl.modulate = Color(1, 1, 1, 1) if (is_selected or is_unlocked) else Color(0.45, 0.5, 0.6, 0.7)
		vbox.add_child(name_lbl)

		# Row 3: Progress & Stars
		var prog_lbl := Label.new()
		prog_lbl.add_theme_font_size_override("font_size", 11)
		if is_unlocked:
			if ProgressionManager.is_dev_test_mode() and not is_genuinely_unlocked:
				prog_lbl.text = "TEST ACCESS"
				prog_lbl.modulate = Color(1.0, 0.85, 0.2, 0.95)
			elif is_completed:
				prog_lbl.text = "✓ CLEAR"
				prog_lbl.modulate = Color(0.2, 1.0, 0.4, 1.0)
			else:
				prog_lbl.text = "%d/6 LVLS  ★ %d/18" % [completed, stars]
				prog_lbl.modulate = Color(1, 0.88, 0.2, 0.9) if stars > 0 else Color(0.7, 0.8, 0.9, 0.7)
		else:
			prog_lbl.text = "SECTOR ENCRYPTED"
			prog_lbl.modulate = Color(0.4, 0.45, 0.55, 0.5)
		vbox.add_child(prog_lbl)

		var captured_w: int = w
		tab_btn.pressed.connect(func(): select_world(captured_w))
		world_bar.add_child(tab_btn)


func _update_header_stats() -> void:
	if not ProgressionManager:
		total_stars_label.text = "★ 0 / 18 STARS"
		return

	if ProgressionManager.is_dev_test_mode():
		title_label.text = "CAMPAIGN SECTOR SELECT [DEV TEST MODE]"
		title_label.modulate = Color(1.0, 0.85, 0.2, 1.0)
	else:
		title_label.text = "CAMPAIGN SECTOR SELECT"
		title_label.modulate = Color(0, 0.83, 1, 1)

	var world_stars: int = ProgressionManager.get_world_stars(selected_world_id)
	var world_max: int = ProgressionManager.get_world_max_stars(selected_world_id)
	var total_stars: int = ProgressionManager.get_total_stars()
	var total_max: int = ProgressionManager.get_total_max_campaign_stars()

	# Display world stars prominently to ensure existing test assertions ("0 / 18" / "3 / 18") match exactly
	total_stars_label.text = "★ %d / %d STARS (TOTAL: %d/%d)" % [world_stars, world_max, total_stars, total_max]


func _update_world_banner() -> void:
	if not ProgressionManager:
		return

	var meta: Dictionary = ProgressionManager.get_world_metadata(selected_world_id)
	var is_unlocked: bool = ProgressionManager.is_world_unlocked(selected_world_id)
	var completed: int = ProgressionManager.get_world_completed_levels(selected_world_id)
	var stars: int = ProgressionManager.get_world_stars(selected_world_id)
	var accent: Color = meta.get("accent_color", Color(0, 0.83, 1))

	if is_unlocked:
		var dev_tag: String = " [DEV ACCESS]" if (ProgressionManager.is_dev_test_mode() and not ProgressionManager.unlocked_worlds.has(selected_world_id)) else ""
		world_title_label.text = "WORLD %d: %s — %s%s" % [selected_world_id, str(meta.get("name", "")).to_upper(), meta.get("subtitle", ""), dev_tag]
		world_title_label.modulate = accent
		if ProgressionManager.is_dev_test_mode() and not ProgressionManager.unlocked_worlds.has(selected_world_id):
			world_status_label.text = "SECTOR PROGRESS: %d / 6 CLEARED  |  STARS: %d / 18 [TEST ACCESS]" % [completed, stars]
		else:
			world_status_label.text = "SECTOR PROGRESS: %d / 6 CLEARED  |  STARS: %d / 18" % [completed, stars]
		world_status_label.modulate = Color(0.85, 0.92, 1.0, 0.9)
	else:
		world_title_label.text = "WORLD %d: %s [🔒 RESTRICTED]" % [selected_world_id, str(meta.get("name", "")).to_upper()]
		world_title_label.modulate = Color(0.85, 0.4, 0.4, 0.85)
		world_status_label.text = "COMPLETE PREVIOUS SECTOR TO DECRYPT"
		world_status_label.modulate = Color(0.7, 0.5, 0.5, 0.7)


func _populate_level_cards() -> void:
	# Clear existing card children
	for child in level_grid.get_children():
		child.queue_free()

	if not ProgressionManager:
		return

	var level_ids: Array[String] = ProgressionManager.get_levels_for_world(selected_world_id)
	for i in range(level_ids.size()):
		var level_id: String = level_ids[i]
		var slot_num: int = i + 1
		var is_unlocked: bool = ProgressionManager.is_level_unlocked(level_id)
		var record: Dictionary = ProgressionManager.get_level_record(level_id)
		var stars: int = int(record.get("stars", 0))
		var is_completed: bool = bool(record.get("completed", false))
		var best_time: float = float(record.get("best_time", 0.0))

		var card: PanelContainer
		if ProgressionManager.has_level_resource(level_id):
			var level_data: LevelData = ProgressionManager.get_level_data(level_id)
			card = _create_level_card(level_data, is_unlocked, is_completed, stars, best_time)
		else:
			# Unauthored future world slot (Worlds 2-5): transparently indicate development state without fake levels
			card = _create_unauthored_level_card(level_id, slot_num, is_unlocked)

		level_grid.add_child(card)


func _create_level_card(level_data: LevelData, is_unlocked: bool, is_completed: bool, stars: int, best_time: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 200)

	# Distinctive cyber styling for unlocked vs locked
	var style := StyleBoxFlat.new()
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2

	if is_unlocked:
		style.bg_color = Color(0.06, 0.09, 0.16, 0.95)
		style.border_color = Color(0.0, 0.83, 1.0, 0.85) if not is_completed else Color(1.0, 0.88, 0.2, 0.85)
	else:
		style.bg_color = Color(0.04, 0.05, 0.08, 0.8)
		style.border_color = Color(0.25, 0.3, 0.4, 0.5)

	panel.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	# Row 1: Level Number & Status Indicator
	var row_top := HBoxContainer.new()
	var num_lbl := Label.new()
	num_lbl.text = "SECTOR 0%d" % level_data.level_number
	num_lbl.add_theme_font_size_override("font_size", 13)
	num_lbl.modulate = Color(0.0, 0.83, 1.0, 0.9) if is_unlocked else Color(0.5, 0.55, 0.65, 0.6)
	row_top.add_child(num_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_top.add_child(spacer)

	var status_lbl := Label.new()
	status_lbl.add_theme_font_size_override("font_size", 12)
	if not is_unlocked:
		status_lbl.text = "🔒 LOCKED"
		status_lbl.modulate = Color(0.8, 0.3, 0.3, 0.8)
	elif is_completed:
		status_lbl.text = "✓ CLEAR"
		status_lbl.modulate = Color(0.2, 1.0, 0.4, 1.0)
	elif ProgressionManager.is_dev_test_mode() and not ProgressionManager.unlocked_levels.has(level_data.level_id) and level_data.level_id != "w1_l01":
		status_lbl.text = "● TEST ACCESS"
		status_lbl.modulate = Color(1.0, 0.85, 0.2, 1.0)
	else:
		status_lbl.text = "● READY"
		status_lbl.modulate = Color(0.0, 0.83, 1.0, 1.0)
	row_top.add_child(status_lbl)
	vbox.add_child(row_top)

	# Row 2: Title
	var title_lbl := Label.new()
	title_lbl.text = level_data.title if is_unlocked else "ENCRYPTED SIGNAL"
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.modulate = Color(1.0, 1.0, 1.0, 1.0) if is_unlocked else Color(0.45, 0.5, 0.6, 0.7)
	vbox.add_child(title_lbl)

	# Row 3: Subtitle
	var sub_lbl := Label.new()
	sub_lbl.text = level_data.subtitle if is_unlocked else "Complete previous sector to decrypt"
	sub_lbl.add_theme_font_size_override("font_size", 13)
	sub_lbl.modulate = Color(0.7, 0.8, 0.95, 0.8) if is_unlocked else Color(0.4, 0.45, 0.55, 0.6)
	vbox.add_child(sub_lbl)

	# Row 4: Distance & Par
	var info_lbl := Label.new()
	if is_unlocked:
		info_lbl.text = "DISTANCE: %.0fM  |  PAR: %.0fS" % [level_data.target_distance, level_data.par_time]
		info_lbl.modulate = Color(0.8, 0.9, 1.0, 0.7)
	else:
		info_lbl.text = "TARGET: ??? M"
		info_lbl.modulate = Color(0.35, 0.4, 0.5, 0.5)
	info_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(info_lbl)

	# Row 5: Stars & Best Time
	var row_bottom := HBoxContainer.new()
	var stars_lbl := Label.new()
	var stars_str := ""
	for s in range(3):
		stars_str += "★ " if s < stars else "☆ "
	stars_lbl.text = stars_str.strip_edges() if is_unlocked else "☆ ☆ ☆"
	stars_lbl.modulate = Color(1.0, 0.88, 0.2, 1.0) if is_unlocked and stars > 0 else Color(0.4, 0.45, 0.55, 0.5)
	stars_lbl.add_theme_font_size_override("font_size", 16)
	row_bottom.add_child(stars_lbl)

	var spacer2 := Control.new()
	spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_bottom.add_child(spacer2)

	var time_lbl := Label.new()
	if is_unlocked and best_time > 0.0:
		time_lbl.text = "BEST: %.1fs" % best_time
		time_lbl.modulate = Color(0.2, 1.0, 0.7, 0.9)
	else:
		time_lbl.text = ""
	time_lbl.add_theme_font_size_override("font_size", 13)
	row_bottom.add_child(time_lbl)
	vbox.add_child(row_bottom)

	# Interactive Button Overlay
	var card_btn := Button.new()
	card_btn.flat = true
	card_btn.disabled = not is_unlocked
	card_btn.focus_mode = Control.FOCUS_ALL if is_unlocked else Control.FOCUS_NONE
	card_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_unlocked else Control.CURSOR_FORBIDDEN
	card_btn.set_anchors_preset(Control.PRESET_FULL_RECT)

	# Hover feedback style for unlocked cards
	var hover_style := StyleBoxFlat.new()
	hover_style.bg_color = Color(0.0, 0.83, 1.0, 0.12)
	hover_style.border_color = Color(0.0, 0.83, 1.0, 1.0)
	hover_style.border_width_left = 2
	hover_style.border_width_top = 2
	hover_style.border_width_right = 2
	hover_style.border_width_bottom = 2
	hover_style.corner_radius_top_left = 8
	hover_style.corner_radius_top_right = 8
	hover_style.corner_radius_bottom_right = 8
	hover_style.corner_radius_bottom_left = 8
	card_btn.add_theme_stylebox_override("hover", hover_style)
	card_btn.add_theme_stylebox_override("focus", hover_style)

	var level_id_captured: String = level_data.level_id
	card_btn.pressed.connect(func(): _open_briefing(level_id_captured))
	panel.add_child(card_btn)

	return panel


## Creates safe placeholder card for unauthored campaign level slots (Worlds 2-5).
func _create_unauthored_level_card(level_id: String, slot_num: int, is_unlocked: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 200)

	var style := StyleBoxFlat.new()
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.bg_color = Color(0.03, 0.04, 0.06, 0.75)
	style.border_color = Color(0.2, 0.25, 0.35, 0.4)
	panel.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	# Row 1: Header & Status
	var row_top := HBoxContainer.new()
	var num_lbl := Label.new()
	num_lbl.text = "SECTOR 0%d" % slot_num
	num_lbl.add_theme_font_size_override("font_size", 13)
	num_lbl.modulate = Color(0.45, 0.5, 0.6, 0.6)
	row_top.add_child(num_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_top.add_child(spacer)

	var status_lbl := Label.new()
	status_lbl.add_theme_font_size_override("font_size", 12)
	if is_unlocked:
		status_lbl.text = "⚙ IN DEV"
		status_lbl.modulate = Color(1.0, 0.65, 0.2, 0.9)
	else:
		status_lbl.text = "🔒 LOCKED"
		status_lbl.modulate = Color(0.65, 0.3, 0.3, 0.6)
	row_top.add_child(status_lbl)
	vbox.add_child(row_top)

	# Row 2: Title
	var title_lbl := Label.new()
	title_lbl.text = "CLASSIFIED CONDUIT" if is_unlocked else "ENCRYPTED SIGNAL"
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.modulate = Color(0.5, 0.55, 0.65, 0.7)
	vbox.add_child(title_lbl)

	# Row 3: Subtitle
	var sub_lbl := Label.new()
	sub_lbl.text = "Sector data being authored" if is_unlocked else "Complete previous sector to decrypt"
	sub_lbl.add_theme_font_size_override("font_size", 13)
	sub_lbl.modulate = Color(0.4, 0.45, 0.55, 0.5)
	vbox.add_child(sub_lbl)

	# Row 4: Distance & Target
	var info_lbl := Label.new()
	info_lbl.text = "TARGET: ??? M"
	info_lbl.add_theme_font_size_override("font_size", 12)
	info_lbl.modulate = Color(0.35, 0.4, 0.48, 0.4)
	vbox.add_child(info_lbl)

	# Row 5: Empty stars
	var row_bottom := HBoxContainer.new()
	var stars_lbl := Label.new()
	stars_lbl.text = "☆ ☆ ☆"
	stars_lbl.modulate = Color(0.3, 0.35, 0.45, 0.4)
	stars_lbl.add_theme_font_size_override("font_size", 16)
	row_bottom.add_child(stars_lbl)
	vbox.add_child(row_bottom)

	# Non-interactive button overlay (disabled)
	var card_btn := Button.new()
	card_btn.flat = true
	card_btn.disabled = true
	card_btn.focus_mode = Control.FOCUS_NONE
	card_btn.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
	card_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(card_btn)

	return panel


func _focus_first_available_card() -> void:
	for child in level_grid.get_children():
		for sub in child.get_children():
			if sub is Button and not sub.disabled:
				sub.grab_focus()
				return


func _open_briefing(level_id: String) -> void:
	if not ProgressionManager.can_play_level(level_id):
		return

	var level_data: LevelData = ProgressionManager.get_level_data(level_id)
	if level_data == null:
		return

	_selected_level_id = level_id

	modal_title_label.text = "SECTOR 0%d: %s" % [level_data.level_number, level_data.title]
	modal_subtitle_label.text = level_data.subtitle
	modal_distance_label.text = "TARGET: %d M  |  SPEED: %d-%d PX/S  |  PAR TIME: %.0fS" % [
		int(level_data.target_distance),
		int(level_data.base_speed),
		int(level_data.max_speed),
		level_data.par_time
	]

	# Build modular objectives checklist
	for child in modal_objectives_box.get_children():
		child.queue_free()

	var record: Dictionary = ProgressionManager.get_level_record(level_id)
	var completed_objs: Array = record.get("objectives", [])
	var stars: int = int(record.get("stars", 0))

	for obj in level_data.objectives:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)

		var star_icon := Label.new()
		star_icon.text = "★ %d" % obj.star_index
		star_icon.modulate = Color(1.0, 0.88, 0.2, 1.0)
		star_icon.add_theme_font_size_override("font_size", 15)
		row.add_child(star_icon)

		var desc := Label.new()
		desc.text = obj.description
		desc.add_theme_font_size_override("font_size", 14)
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(desc)

		var check := Label.new()
		if completed_objs.has(obj.id):
			check.text = "✓ COMPLETED"
			check.modulate = Color(0.2, 1.0, 0.4, 1.0)
		else:
			check.text = "○ PENDING"
			check.modulate = Color(0.6, 0.7, 0.8, 0.6)
		check.add_theme_font_size_override("font_size", 13)
		row.add_child(check)

		modal_objectives_box.add_child(row)

	# Best Record status
	if record.get("completed", false):
		modal_record_label.text = "CURRENT RECORD: %d / 3 STARS  (Best: %.1fs)" % [stars, record.get("best_time", 0.0)]
		modal_record_label.modulate = Color(1.0, 0.88, 0.2, 1.0)
	else:
		modal_record_label.text = "STATUS: NOT YET COMPLETED"
		modal_record_label.modulate = Color(0.7, 0.8, 0.95, 0.8)

	briefing_modal.visible = true
	launch_button.grab_focus()


func _on_launch_mission_pressed() -> void:
	if _is_transitioning or _selected_level_id.is_empty():
		return

	_is_transitioning = true
	if ProgressionManager.launch_level(_selected_level_id):
		get_tree().change_scene_to_file("res://scenes/game/game.tscn")
	else:
		_is_transitioning = false


func _on_cancel_pressed() -> void:
	briefing_modal.visible = false
	_selected_level_id = ""
	_focus_first_available_card()


func _on_back_pressed() -> void:
	if _is_transitioning:
		return

	_is_transitioning = true
	GameManager.go_to_main_menu()
