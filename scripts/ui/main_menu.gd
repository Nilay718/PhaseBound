## Main Menu controller for PhaseBound.
## Handles Campaign vs Endless mode routing, mission briefing, audio settings, and about info.
extends Control


# Main Navigation Buttons & Labels
@onready var campaign_button: Button = $VBoxContainer/CampaignButton
@onready var endless_button: Button = $VBoxContainer/EndlessButton
@onready var wardrobe_button: Button = $VBoxContainer/WardrobeButton
@onready var settings_button: Button = $VBoxContainer/SettingsButton
@onready var about_button: Button = $VBoxContainer/AboutButton
@onready var best_label: Label = $VBoxContainer/BestDistanceLabel
@onready var best_distance_label: Label = best_label
@onready var tagline_label: Label = $VBoxContainer/TaglineLabel
@onready var title_label: Label = $VBoxContainer/TitleLabel

# Mission Briefing Modal (Campaign Mode)
@onready var briefing_panel: Control = $BriefingPanel
@onready var briefing_title: Label = $BriefingPanel/Window/VBox/Title
@onready var briefing_subtitle: Label = $BriefingPanel/Window/VBox/Subtitle
@onready var briefing_distance: Label = $BriefingPanel/Window/VBox/Distance
@onready var briefing_record_label: Label = $BriefingPanel/Window/VBox/RecordLabel
@onready var launch_button: Button = $BriefingPanel/Window/VBox/ButtonRow/LaunchButton
@onready var briefing_back_button: Button = $BriefingPanel/Window/VBox/ButtonRow/BackButton

# Settings Modal
@onready var settings_panel: Control = $SettingsPanel
@onready var bgm_slider: HSlider = $SettingsPanel/Window/VBox/BgmRow/BgmSlider
@onready var bgm_val_label: Label = $SettingsPanel/Window/VBox/BgmRow/BgmValue
@onready var sfx_slider: HSlider = $SettingsPanel/Window/VBox/SfxRow/SfxSlider
@onready var sfx_val_label: Label = $SettingsPanel/Window/VBox/SfxRow/SfxValue
@onready var settings_close_button: Button = $SettingsPanel/Window/VBox/CloseButton
@onready var reset_progress_button: Button = get_node_or_null("SettingsPanel/Window/VBox/ResetProgressButton")

# About Modal
@onready var about_panel: Control = $AboutPanel
@onready var about_close_button: Button = $AboutPanel/Window/VBox/CloseButton
@onready var htp_tab_btn: Button = get_node_or_null("AboutPanel/Window/VBox/TabRow/HowToPlayTabButton")
@onready var about_tab_btn: Button = get_node_or_null("AboutPanel/Window/VBox/TabRow/AboutTabButton")
@onready var htp_content: Control = get_node_or_null("AboutPanel/Window/VBox/ContentContainer/HowToPlayContent")
@onready var about_content: Control = get_node_or_null("AboutPanel/Window/VBox/ContentContainer/AboutContent")
var _sfx_initialized: bool = false

# Wardrobe Modal
@onready var wardrobe_panel: Control = $WardrobePanel
@onready var wardrobe_title: Label = $WardrobePanel/Window/VBox/ContentRow/RightCol/SkinTitle
@onready var wardrobe_subtitle: Label = $WardrobePanel/Window/VBox/ContentRow/RightCol/SkinSubtitle
@onready var wardrobe_description: Label = $WardrobePanel/Window/VBox/ContentRow/RightCol/SkinDescription
@onready var wardrobe_unlock_req: Label = $WardrobePanel/Window/VBox/ContentRow/RightCol/UnlockReqLabel
@onready var wardrobe_equip_button: Button = $WardrobePanel/Window/VBox/ContentRow/RightCol/ActionRow/EquipButton
@onready var wardrobe_purchase_button: Button = get_node_or_null("WardrobePanel/Window/VBox/ContentRow/RightCol/ActionRow/PurchaseButton")
@onready var wardrobe_shard_balance: Label = get_node_or_null("WardrobePanel/Window/VBox/HeaderBox/ShardBalanceLabel")
@onready var wardrobe_toggle_phase_button: Button = $WardrobePanel/Window/VBox/ContentRow/RightCol/ActionRow/TogglePhaseButton
@onready var wardrobe_close_button: Button = $WardrobePanel/Window/VBox/FooterRow/CloseButton

# Wardrobe Preview Polygons
@onready var preview_runner_sprite: Sprite2D = $WardrobePanel/Window/VBox/ContentRow/RightCol/PreviewCard/PreviewCenter/PreviewControl/PreviewVisuals/PreviewRunnerSprite
@onready var preview_aura: Polygon2D = $WardrobePanel/Window/VBox/ContentRow/RightCol/PreviewCard/PreviewCenter/PreviewControl/PreviewVisuals/AuraGlow
@onready var preview_legs: Polygon2D = $WardrobePanel/Window/VBox/ContentRow/RightCol/PreviewCard/PreviewCenter/PreviewControl/PreviewVisuals/Legs
@onready var preview_body: Polygon2D = $WardrobePanel/Window/VBox/ContentRow/RightCol/PreviewCard/PreviewCenter/PreviewControl/PreviewVisuals/Body
@onready var preview_head: Polygon2D = $WardrobePanel/Window/VBox/ContentRow/RightCol/PreviewCard/PreviewCenter/PreviewControl/PreviewVisuals/Head
@onready var preview_visor: Polygon2D = $WardrobePanel/Window/VBox/ContentRow/RightCol/PreviewCard/PreviewCenter/PreviewControl/PreviewVisuals/Visor
@onready var preview_core: Polygon2D = $WardrobePanel/Window/VBox/ContentRow/RightCol/PreviewCard/PreviewCenter/PreviewControl/PreviewVisuals/CoreGlow
@onready var preview_accent: Polygon2D = $WardrobePanel/Window/VBox/ContentRow/RightCol/PreviewCard/PreviewCenter/PreviewControl/PreviewVisuals/SkinAccent

# Skin list button references
@onready var skin_btn_default: Button = $WardrobePanel/Window/VBox/ContentRow/LeftCol/SkinList/Btn_default
@onready var skin_btn_reactor: Button = $WardrobePanel/Window/VBox/ContentRow/LeftCol/SkinList/Btn_reactor
@onready var skin_btn_relic: Button = $WardrobePanel/Window/VBox/ContentRow/LeftCol/SkinList/Btn_relic
@onready var skin_btn_void: Button = $WardrobePanel/Window/VBox/ContentRow/LeftCol/SkinList/Btn_void
@onready var skin_btn_core_master: Button = $WardrobePanel/Window/VBox/ContentRow/LeftCol/SkinList/Btn_core_master
@onready var skin_btn_collector: Button = $WardrobePanel/Window/VBox/ContentRow/LeftCol/SkinList/Btn_collector

# Wardrobe selection state
var _previewed_skin_id: String = "default"
var _preview_phase_is_magenta: bool = false

# Background Parallax
@onready var parallax_skyline: Node2D = $BackgroundLayer/ParallaxSkyline

# Preloaded Level 1 data
var level_01_resource: LevelData = preload("res://resources/levels/world_1/level_01.tres")

# Active animations
var _tagline_tween: Tween = null
var _title_tween: Tween = null


func _ready() -> void:
	if get_tree().paused:
		get_tree().paused = false

	briefing_panel.visible = false
	settings_panel.visible = false
	about_panel.visible = false
	wardrobe_panel.visible = false

	# Mode selection & main navigation
	campaign_button.pressed.connect(_on_campaign_pressed)
	endless_button.pressed.connect(_on_endless_pressed)
	wardrobe_button.pressed.connect(_on_wardrobe_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	about_button.pressed.connect(_on_about_pressed)

	# Briefing modal
	launch_button.pressed.connect(_on_launch_mission_pressed)
	briefing_back_button.pressed.connect(_on_briefing_back_pressed)

	# Settings modal
	bgm_slider.value_changed.connect(_on_bgm_slider_changed)
	sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	settings_close_button.pressed.connect(_on_settings_close_pressed)
	if reset_progress_button:
		reset_progress_button.pressed.connect(_on_reset_progress_pressed)

	# About modal
	about_close_button.pressed.connect(_on_about_close_pressed)
	if htp_tab_btn:
		htp_tab_btn.pressed.connect(_on_htp_tab_pressed)
	if about_tab_btn:
		about_tab_btn.pressed.connect(_on_about_tab_pressed)

	# Wardrobe modal
	wardrobe_equip_button.pressed.connect(_on_wardrobe_equip_pressed)
	if wardrobe_purchase_button:
		wardrobe_purchase_button.pressed.connect(_on_wardrobe_purchase_pressed)
	wardrobe_toggle_phase_button.pressed.connect(_on_wardrobe_toggle_phase_pressed)
	wardrobe_close_button.pressed.connect(_on_wardrobe_close_pressed)

	if GameManager:
		GameManager.high_score_updated.connect(func(_val: int): _update_best_score_display())
		GameManager.best_distance_updated.connect(func(_val: int): _update_best_score_display())
	if ProgressionManager:
		ProgressionManager.progression_updated.connect(_on_progression_updated)
		ProgressionManager.endless_high_score_updated.connect(func(_val: int): _update_best_score_display())
		ProgressionManager.endless_best_distance_updated.connect(func(_val: int): _update_best_score_display())

	skin_btn_default.pressed.connect(func(): _select_wardrobe_skin("default"))
	skin_btn_reactor.pressed.connect(func(): _select_wardrobe_skin("reactor"))
	skin_btn_relic.pressed.connect(func(): _select_wardrobe_skin("relic"))
	skin_btn_void.pressed.connect(func(): _select_wardrobe_skin("void"))
	skin_btn_core_master.pressed.connect(func(): _select_wardrobe_skin("core_master"))
	skin_btn_collector.pressed.connect(func(): _select_wardrobe_skin("collector"))

	_update_best_score_display()
	_init_settings_sliders()
	_setup_exit_dialog()
	_setup_reset_confirm_dialog()

	if AudioManager:
		AudioManager.play_bgm(0.8)

	_start_ui_animations()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_navigation()
	elif what == NOTIFICATION_PREDELETE:
		if _tagline_tween and _tagline_tween.is_valid():
			_tagline_tween.kill()
		if _title_tween and _title_tween.is_valid():
			_title_tween.kill()


func _process(delta: float) -> void:
	if parallax_skyline and parallax_skyline.has_method("scroll"):
		parallax_skyline.scroll(80.0, delta)


func _start_ui_animations() -> void:
	if _tagline_tween and _tagline_tween.is_valid():
		_tagline_tween.kill()

	_tagline_tween = create_tween().set_loops()
	_tagline_tween.tween_property(tagline_label, "modulate:a", 0.45, 1.2)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tagline_tween.tween_property(tagline_label, "modulate:a", 1.0, 1.2)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _update_best_score_display() -> void:
	var score_val: int = GameManager.high_score
	var dist_val: int = GameManager.best_distance
	best_label.text = "★ ALL-TIME BEST SCORE: %s PTS ★\n★ BEST DISTANCE: %s M ★" % [_format_shards(score_val), _format_shards(dist_val)]
	best_label.visible = true


func _init_settings_sliders() -> void:
	_sfx_initialized = false
	if AudioManager:
		bgm_slider.value = AudioManager.bgm_volume
		sfx_slider.value = AudioManager.sfx_volume
		bgm_val_label.text = "%d%%" % int(AudioManager.bgm_volume * 100.0)
		sfx_val_label.text = "%d%%" % int(AudioManager.sfx_volume * 100.0)
	_sfx_initialized = true


var _is_transitioning: bool = false


func _on_campaign_pressed() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	get_tree().change_scene_to_file("res://scenes/ui/campaign_menu.tscn")



func _on_launch_mission_pressed() -> void:
	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = level_01_resource
	get_tree().change_scene_to_file("res://scenes/game/game.tscn")


func _on_briefing_back_pressed() -> void:
	briefing_panel.visible = false


func _on_endless_pressed() -> void:
	GameManager.current_mode = GameManager.GameMode.ENDLESS
	GameManager.current_level_data = null
	get_tree().change_scene_to_file("res://scenes/game/game.tscn")


func _on_settings_pressed() -> void:
	_init_settings_sliders()
	settings_panel.visible = true


func _on_settings_close_pressed() -> void:
	settings_panel.visible = false
	GameManager.save_data()


func _on_bgm_slider_changed(value: float) -> void:
	if AudioManager:
		AudioManager.set_bgm_volume(value)
	bgm_val_label.text = "%d%%" % int(value * 100.0)


func _on_sfx_slider_changed(value: float) -> void:
	if AudioManager:
		AudioManager.set_sfx_volume(value)
		if _sfx_initialized:
			AudioManager.play_shard_collect()
	sfx_val_label.text = "%d%%" % int(value * 100.0)


func _on_about_pressed() -> void:
	_on_htp_tab_pressed()
	about_panel.visible = true


func _on_about_close_pressed() -> void:
	about_panel.visible = false


func _on_htp_tab_pressed() -> void:
	if htp_content:
		htp_content.visible = true
	if about_content:
		about_content.visible = false
	if htp_tab_btn:
		htp_tab_btn.add_theme_color_override("font_color", Color(0, 0.83, 1, 1))
	if about_tab_btn:
		about_tab_btn.add_theme_color_override("font_color", Color(0.65, 0.75, 0.9, 0.8))


func _on_about_tab_pressed() -> void:
	if htp_content:
		htp_content.visible = false
	if about_content:
		about_content.visible = true
	if htp_tab_btn:
		htp_tab_btn.add_theme_color_override("font_color", Color(0.65, 0.75, 0.9, 0.8))
	if about_tab_btn:
		about_tab_btn.add_theme_color_override("font_color", Color(0, 0.83, 1, 1))


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_handle_back_navigation()
		get_viewport().set_input_as_handled()


func _handle_back_navigation() -> void:
	if not GameManager or not GameManager.try_consume_back_event():
		return
	if reset_confirm_panel and reset_confirm_panel.visible:
		_on_reset_cancel_pressed()
	elif exit_confirm_panel and exit_confirm_panel.visible:
		_on_exit_cancel_pressed()
	elif wardrobe_panel and wardrobe_panel.visible:
		_on_wardrobe_close_pressed()
	elif briefing_panel and briefing_panel.visible:
		_on_briefing_back_pressed()
	elif settings_panel and settings_panel.visible:
		_on_settings_close_pressed()
	elif about_panel and about_panel.visible:
		_on_about_close_pressed()
	else:
		_show_exit_confirmation()


var exit_confirm_panel: Control = null
var exit_cancel_btn: Button = null
var exit_quit_btn: Button = null


func _setup_exit_dialog() -> void:
	if exit_confirm_panel:
		return
	exit_confirm_panel = Control.new()
	exit_confirm_panel.name = "ExitConfirmPanel"
	exit_confirm_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	exit_confirm_panel.visible = false

	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.03, 0.04, 0.07, 0.85)
	exit_confirm_panel.add_child(overlay)

	var window := PanelContainer.new()
	window.set_anchors_preset(Control.PRESET_CENTER)
	window.custom_minimum_size = Vector2(420, 200)
	window.offset_left = -210.0
	window.offset_top = -100.0
	window.offset_right = 210.0
	window.offset_bottom = 100.0

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.12, 0.95)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.0, 0.83, 1.0, 0.8)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	style.expand_margin_left = 24.0
	style.expand_margin_top = 24.0
	style.expand_margin_right = 24.0
	style.expand_margin_bottom = 24.0
	window.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	window.add_child(vbox)

	var title := Label.new()
	title.text = "EXIT PHASEBOUND"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.0, 0.83, 1.0))
	vbox.add_child(title)

	var msg := Label.new()
	msg.text = "Terminate session and return to OS?"
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.add_theme_font_size_override("font_size", 15)
	msg.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	vbox.add_child(msg)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(spacer)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 24)
	vbox.add_child(btn_row)

	exit_cancel_btn = Button.new()
	exit_cancel_btn.text = "CANCEL"
	exit_cancel_btn.custom_minimum_size = Vector2(140, 44)
	exit_cancel_btn.pressed.connect(_on_exit_cancel_pressed)
	btn_row.add_child(exit_cancel_btn)

	exit_quit_btn = Button.new()
	exit_quit_btn.text = "QUIT GAME"
	exit_quit_btn.custom_minimum_size = Vector2(140, 44)
	exit_quit_btn.pressed.connect(_on_exit_quit_pressed)
	btn_row.add_child(exit_quit_btn)

	exit_confirm_panel.add_child(window)
	add_child(exit_confirm_panel)


func _show_exit_confirmation() -> void:
	if not exit_confirm_panel:
		_setup_exit_dialog()
	exit_confirm_panel.visible = true
	if exit_cancel_btn:
		exit_cancel_btn.grab_focus()


func _on_exit_cancel_pressed() -> void:
	if exit_confirm_panel:
		exit_confirm_panel.visible = false
	if campaign_button:
		campaign_button.grab_focus()


func _on_exit_quit_pressed() -> void:
	get_tree().quit()


# ==============================================================================
# WARDROBE SYSTEM INTERACTIONS
# ==============================================================================

func _on_wardrobe_pressed() -> void:
	if ProgressionManager:
		_previewed_skin_id = ProgressionManager.get_equipped_skin()
	else:
		_previewed_skin_id = "default"
	_preview_phase_is_magenta = false
	wardrobe_panel.visible = true
	_refresh_wardrobe_ui()
	if wardrobe_close_button:
		wardrobe_close_button.grab_focus()


func _on_wardrobe_close_pressed() -> void:
	wardrobe_panel.visible = false
	if wardrobe_button:
		wardrobe_button.grab_focus()


func _select_wardrobe_skin(skin_id: String) -> void:
	_previewed_skin_id = skin_id
	if AudioManager:
		AudioManager.play_flip()
	_refresh_wardrobe_ui()


func _on_progression_updated() -> void:
	if wardrobe_panel and wardrobe_panel.visible:
		_refresh_wardrobe_ui()


var _is_purchasing: bool = false


func _format_shards(amount: int) -> String:
	var s: String = str(amount)
	var result: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			result = "," + result
		result = s[i] + result
		count += 1
	return result


func _on_wardrobe_purchase_pressed() -> void:
	if _is_purchasing:
		return
	if not ProgressionManager:
		return
	if ProgressionManager.is_skin_unlocked(_previewed_skin_id):
		return

	var price: int = ProgressionManager.get_skin_price(_previewed_skin_id)
	if price <= 0:
		return

	if not ProgressionManager.can_afford(price):
		if wardrobe_unlock_req:
			wardrobe_unlock_req.text = "INSUFFICIENT ENDLESS SHARDS // NEED %s ◆ (BALANCE: %s ◆)" % [_format_shards(price), _format_shards(ProgressionManager.get_endless_shards())]
			wardrobe_unlock_req.modulate = Color(1.0, 0.35, 0.35, 1.0)
		return

	_is_purchasing = true
	var success: bool = ProgressionManager.purchase_skin(_previewed_skin_id)
	_is_purchasing = false

	if success:
		if AudioManager:
			AudioManager.play_core_collect()
		_refresh_wardrobe_ui()
		if wardrobe_unlock_req:
			wardrobe_unlock_req.text = "TRANSACTION CONFIRMED // CHASSIS PERMANENTLY UNLOCKED"
			wardrobe_unlock_req.modulate = Color(0.2, 1.0, 0.6, 1.0)


func _on_wardrobe_equip_pressed() -> void:
	if not ProgressionManager:
		return
	if not ProgressionManager.is_skin_unlocked(_previewed_skin_id):
		var price: int = ProgressionManager.get_skin_price(_previewed_skin_id)
		if price > 0 and ProgressionManager.can_afford(price):
			_on_wardrobe_purchase_pressed()
		return

	var success: bool = ProgressionManager.equip_skin(_previewed_skin_id)
	if success:
		if AudioManager:
			AudioManager.play_flip()
		_refresh_wardrobe_ui()


func _on_wardrobe_toggle_phase_pressed() -> void:
	_preview_phase_is_magenta = !_preview_phase_is_magenta
	if AudioManager:
		AudioManager.play_flip()
	_update_wardrobe_preview_visuals()


func _refresh_wardrobe_ui() -> void:
	if not ProgressionManager:
		return

	# Update spendable balance in header
	if wardrobe_shard_balance:
		wardrobe_shard_balance.text = "AVAILABLE BALANCE: %s ◆ ENDLESS SHARDS" % _format_shards(ProgressionManager.get_endless_shards())
		wardrobe_shard_balance.visible = true

	var catalog: Dictionary = ProgressionManager.get_skin_catalog()
	var equipped_id: String = ProgressionManager.get_equipped_skin()
	var skin_buttons = {
		"default": skin_btn_default,
		"reactor": skin_btn_reactor,
		"relic": skin_btn_relic,
		"void": skin_btn_void,
		"core_master": skin_btn_core_master,
		"collector": skin_btn_collector
	}

	for sid in skin_buttons:
		var btn: Button = skin_buttons[sid]
		if not btn:
			continue
		var sdata: Dictionary = catalog.get(sid, {})
		var sname: String = sdata.get("name", sid)
		var is_unlocked: bool = ProgressionManager.is_skin_unlocked(sid)
		var is_equipped: bool = (sid == equipped_id)
		var is_selected: bool = (sid == _previewed_skin_id)
		var item_price: int = ProgressionManager.get_skin_price(sid)

		var prefix: String = "▶ " if is_selected else "  "
		if is_equipped:
			btn.text = "%s%s [EQUIPPED]" % [prefix, sname]
			btn.modulate = Color(0.2, 0.95, 0.85, 1.0)
		elif not is_unlocked:
			if item_price > 0:
				btn.text = "%s%s [%s ◆]" % [prefix, sname, _format_shards(item_price)]
				btn.modulate = Color(1.0, 0.85, 0.3, 0.9) if ProgressionManager.can_afford(item_price) else Color(0.65, 0.65, 0.75, 0.75)
			else:
				btn.text = "%s%s [LOCKED 🔒]" % [prefix, sname]
				btn.modulate = Color(0.65, 0.65, 0.75, 0.75)
		else:
			btn.text = "%s%s [UNLOCKED]" % [prefix, sname]
			btn.modulate = Color(1.0, 1.0, 1.0, 1.0)

	var selected_data: Dictionary = ProgressionManager.get_skin_data(_previewed_skin_id)
	var is_unlocked: bool = ProgressionManager.is_skin_unlocked(_previewed_skin_id)
	var is_equipped: bool = (_previewed_skin_id == equipped_id)
	var current_price: int = ProgressionManager.get_skin_price(_previewed_skin_id)

	if wardrobe_title:
		wardrobe_title.text = selected_data.get("name", "Unknown").to_upper()
	if wardrobe_subtitle:
		wardrobe_subtitle.text = selected_data.get("subtitle", "")
	if wardrobe_description:
		wardrobe_description.text = selected_data.get("description", "")

	if wardrobe_unlock_req:
		if is_equipped:
			wardrobe_unlock_req.text = "STATUS: CURRENTLY EQUIPPED"
			wardrobe_unlock_req.modulate = Color(0.0, 0.83, 1.0, 1.0)
		elif is_unlocked:
			wardrobe_unlock_req.text = "STATUS: UNLOCKED & READY TO EQUIP"
			wardrobe_unlock_req.modulate = Color(0.2, 0.95, 0.6, 1.0)
		else:
			var milestone_desc: String = selected_data.get("unlock_description", "Locked")
			if current_price > 0:
				wardrobe_unlock_req.text = "FREE MILESTONE: %s\nOR SHARD PROTOCOL: %s ◆ (ENDLESS BALANCE: %s ◆)" % [
					milestone_desc,
					_format_shards(current_price),
					_format_shards(ProgressionManager.get_endless_shards())
				]
			else:
				wardrobe_unlock_req.text = "REQUIREMENT: %s" % milestone_desc
			wardrobe_unlock_req.modulate = Color(1.0, 0.75, 0.25, 1.0)

	if wardrobe_purchase_button:
		if is_unlocked:
			wardrobe_purchase_button.visible = false
			wardrobe_equip_button.visible = true
			if is_equipped:
				wardrobe_equip_button.text = "EQUIPPED"
				wardrobe_equip_button.disabled = true
			else:
				wardrobe_equip_button.text = "EQUIP CHASSIS"
				wardrobe_equip_button.disabled = false
		else:
			wardrobe_equip_button.text = "LOCKED"
			wardrobe_equip_button.disabled = true
			if current_price > 0:
				wardrobe_equip_button.visible = false
				wardrobe_purchase_button.visible = true
				if ProgressionManager.can_afford(current_price):
					wardrobe_purchase_button.text = "BUY CHASSIS (%s ◆)" % _format_shards(current_price)
					wardrobe_purchase_button.disabled = false
					wardrobe_purchase_button.modulate = Color(1.0, 0.85, 0.2, 1.0)
				else:
					wardrobe_purchase_button.text = "NEED %s ◆ (%s HAVE)" % [_format_shards(current_price), _format_shards(ProgressionManager.get_endless_shards())]
					wardrobe_purchase_button.disabled = true
					wardrobe_purchase_button.modulate = Color(0.65, 0.65, 0.75, 0.7)
			else:
				wardrobe_purchase_button.visible = false
				wardrobe_equip_button.visible = true
	else:
		if is_equipped:
			wardrobe_equip_button.text = "EQUIPPED"
			wardrobe_equip_button.disabled = true
		elif is_unlocked:
			wardrobe_equip_button.text = "EQUIP CHASSIS"
			wardrobe_equip_button.disabled = false
		else:
			if current_price > 0 and ProgressionManager.can_afford(current_price):
				wardrobe_equip_button.text = "BUY CHASSIS (%s ◆)" % _format_shards(current_price)
				wardrobe_equip_button.disabled = false
			else:
				wardrobe_equip_button.text = "LOCKED"
				wardrobe_equip_button.disabled = true

	_update_wardrobe_preview_visuals()


func _update_wardrobe_preview_visuals() -> void:
	if not ProgressionManager:
		return

	var sdata: Dictionary = ProgressionManager.get_skin_data(_previewed_skin_id)
	var phase_color: Color = Color(1.0, 0.16, 0.51, 1.0) if _preview_phase_is_magenta else Color(0.0, 0.83, 1.0, 1.0)

	if preview_runner_sprite and preview_runner_sprite.material is ShaderMaterial:
		var mat: ShaderMaterial = preview_runner_sprite.material as ShaderMaterial
		mat.set_shader_parameter("phase_color", phase_color)
		mat.set_shader_parameter("outline_color", Color(phase_color.r, phase_color.g, phase_color.b, 0.75))
		if sdata.has("legs_color"):
			mat.set_shader_parameter("armor_color", sdata["legs_color"])
		if sdata.has("visor_color"):
			mat.set_shader_parameter("visor_color", sdata["visor_color"])
		if sdata.has("core_color"):
			mat.set_shader_parameter("core_color", sdata["core_color"])
		if sdata.has("accent_color"):
			mat.set_shader_parameter("accent_color", sdata["accent_color"])

	if preview_body:
		preview_body.color = phase_color
	if preview_head:
		preview_head.color = phase_color.lightened(0.3)
	if preview_aura:
		preview_aura.color = Color(phase_color.r, phase_color.g, phase_color.b, 0.25)
		preview_aura.visible = false
	if preview_visor and sdata.has("visor_color"):
		preview_visor.color = sdata["visor_color"]
	if preview_core and sdata.has("core_color"):
		preview_core.color = sdata["core_color"]
	if preview_legs and sdata.has("legs_color"):
		preview_legs.color = sdata["legs_color"]

	if preview_accent:
		if sdata.has("accent_points"):
			var pts: Array = sdata["accent_points"]
			var packed_pts := PackedVector2Array()
			for pt in pts:
				if pt is Vector2:
					packed_pts.append(pt)
			preview_accent.polygon = packed_pts
		else:
			preview_accent.polygon = PackedVector2Array()

		if sdata.has("accent_color"):
			preview_accent.color = sdata["accent_color"]
		else:
			preview_accent.color = Color(1, 1, 1, 0)




var reset_confirm_panel: Control = null
var reset_msg_label: Label = null
var reset_cancel_btn: Button = null
var reset_confirm_btn: Button = null


func _setup_reset_confirm_dialog() -> void:
	if reset_confirm_panel:
		return
	reset_confirm_panel = Control.new()
	reset_confirm_panel.name = "ResetConfirmPanel"
	reset_confirm_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	reset_confirm_panel.visible = false
	reset_confirm_panel.z_index = 100

	var overlay := ColorRect.new()
	overlay.name = "ResetOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.03, 0.06, 0.90)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	reset_confirm_panel.add_child(overlay)

	var window := PanelContainer.new()
	window.name = "ResetWindow"
	window.set_anchors_preset(Control.PRESET_CENTER)
	window.custom_minimum_size = Vector2(480, 260)
	window.offset_left = -240.0
	window.offset_top = -130.0
	window.offset_right = 240.0
	window.offset_bottom = 130.0
	window.grow_horizontal = Control.GROW_DIRECTION_BOTH
	window.grow_vertical = Control.GROW_DIRECTION_BOTH
	window.mouse_filter = Control.MOUSE_FILTER_STOP

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.04, 0.08, 0.98)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(1.0, 0.22, 0.32, 0.95)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	style.expand_margin_left = 20.0
	style.expand_margin_top = 20.0
	style.expand_margin_right = 20.0
	style.expand_margin_bottom = 20.0
	window.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	window.add_child(vbox)

	var title := Label.new()
	title.text = "RESET ALL PROGRESS?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(1.0, 0.25, 0.35))
	vbox.add_child(title)

	reset_msg_label = Label.new()
	reset_msg_label.name = "ResetMessageLabel"
	reset_msg_label.text = "This will permanently erase all campaign level completions, stars, Endless high scores, earned Shards, collected Phase Cores, and unlocked skins.\n\nAudio settings will be preserved.\n\nThis action cannot be undone."
	reset_msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reset_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reset_msg_label.add_theme_font_size_override("font_size", 14)
	reset_msg_label.add_theme_color_override("font_color", Color(0.9, 0.88, 0.92))
	vbox.add_child(reset_msg_label)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 24)
	vbox.add_child(btn_row)

	reset_cancel_btn = Button.new()
	reset_cancel_btn.name = "ResetCancelButton"
	reset_cancel_btn.text = "CANCEL"
	reset_cancel_btn.custom_minimum_size = Vector2(140, 44)
	reset_cancel_btn.focus_mode = Control.FOCUS_ALL
	reset_cancel_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	reset_cancel_btn.add_theme_font_size_override("font_size", 15)

	var cancel_style := StyleBoxFlat.new()
	cancel_style.bg_color = Color(0.08, 0.12, 0.18, 0.9)
	cancel_style.border_width_left = 1
	cancel_style.border_width_top = 1
	cancel_style.border_width_right = 1
	cancel_style.border_width_bottom = 1
	cancel_style.border_color = Color(0.0, 0.83, 1.0, 0.8)
	cancel_style.corner_radius_top_left = 6
	cancel_style.corner_radius_top_right = 6
	cancel_style.corner_radius_bottom_right = 6
	cancel_style.corner_radius_bottom_left = 6
	reset_cancel_btn.add_theme_stylebox_override("normal", cancel_style)

	var cancel_hover := cancel_style.duplicate()
	cancel_hover.bg_color = Color(0.12, 0.18, 0.26, 1.0)
	cancel_hover.border_color = Color(0.4, 0.92, 1.0, 1.0)
	reset_cancel_btn.add_theme_stylebox_override("hover", cancel_hover)
	reset_cancel_btn.add_theme_stylebox_override("pressed", cancel_hover)
	reset_cancel_btn.add_theme_stylebox_override("focus", cancel_hover)
	reset_cancel_btn.pressed.connect(_on_reset_cancel_pressed)
	btn_row.add_child(reset_cancel_btn)

	reset_confirm_btn = Button.new()
	reset_confirm_btn.name = "ResetConfirmButton"
	reset_confirm_btn.text = "CONFIRM RESET"
	reset_confirm_btn.custom_minimum_size = Vector2(160, 44)
	reset_confirm_btn.focus_mode = Control.FOCUS_ALL
	reset_confirm_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	reset_confirm_btn.add_theme_font_size_override("font_size", 15)
	reset_confirm_btn.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	reset_confirm_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.7, 0.7))

	var confirm_style := StyleBoxFlat.new()
	confirm_style.bg_color = Color(0.20, 0.05, 0.08, 0.9)
	confirm_style.border_width_left = 1
	confirm_style.border_width_top = 1
	confirm_style.border_width_right = 1
	confirm_style.border_width_bottom = 1
	confirm_style.border_color = Color(1.0, 0.25, 0.35, 0.8)
	confirm_style.corner_radius_top_left = 6
	confirm_style.corner_radius_top_right = 6
	confirm_style.corner_radius_bottom_right = 6
	confirm_style.corner_radius_bottom_left = 6
	reset_confirm_btn.add_theme_stylebox_override("normal", confirm_style)

	var confirm_hover := confirm_style.duplicate()
	confirm_hover.bg_color = Color(0.32, 0.08, 0.12, 1.0)
	confirm_hover.border_color = Color(1.0, 0.45, 0.55, 1.0)
	reset_confirm_btn.add_theme_stylebox_override("hover", confirm_hover)
	reset_confirm_btn.add_theme_stylebox_override("pressed", confirm_hover)
	reset_confirm_btn.add_theme_stylebox_override("focus", confirm_hover)
	reset_confirm_btn.pressed.connect(_on_reset_confirm_pressed)
	btn_row.add_child(reset_confirm_btn)

	reset_confirm_panel.add_child(window)
	add_child(reset_confirm_panel)


func _on_reset_progress_pressed() -> void:
	if not reset_confirm_panel:
		_setup_reset_confirm_dialog()
	if reset_msg_label:
		reset_msg_label.text = "This will permanently erase all campaign level completions, stars, Endless high scores, earned Shards, collected Phase Cores, and unlocked skins.\n\nAudio settings will be preserved.\n\nThis action cannot be undone."
		reset_msg_label.add_theme_color_override("font_color", Color(0.9, 0.88, 0.92))
	reset_confirm_panel.visible = true
	if reset_cancel_btn:
		reset_cancel_btn.grab_focus()


func _on_reset_cancel_pressed() -> void:
	if reset_confirm_panel:
		reset_confirm_panel.visible = false
	if reset_progress_button:
		reset_progress_button.grab_focus()


func _on_reset_confirm_pressed() -> void:
	if not ProgressionManager:
		return

	var err: Error = ProgressionManager.reset_all_progress()
	if err == OK:
		if reset_confirm_panel:
			reset_confirm_panel.visible = false
		_update_best_score_display()
		_select_wardrobe_skin("default")
		_refresh_wardrobe_ui()
		_init_settings_sliders()
		if settings_panel:
			settings_panel.visible = false
	else:
		push_error("MainMenu: Failed to reset progression: error code %d" % err)
		if reset_msg_label:
			reset_msg_label.text = "ERROR: Failed to reset save data (code %d).\nDisk operation failed." % err
			reset_msg_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
