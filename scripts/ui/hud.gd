## HUD and in-game pause/game-over/victory overlay controller for PhaseBound.
## Processes inputs continuously even when the scene tree is paused.
extends CanvasLayer

# Mission Objective HUD controller


const DEFAULT_SCORE_COLOR: Color = Color(0.92, 0.96, 1.0, 1.0)
const MULTIPLIER_SCORE_COLOR: Color = Color(1.0, 0.85, 0.2, 1.0)

# Top bar elements
@onready var score_label: Label = $MarginContainer/TopBar/ScoreLabel
@onready var distance_label: Label = $MarginContainer/TopBar/DistanceLabel
@onready var best_label: Label = $MarginContainer/TopBar/BestLabel
@onready var phase_label: Label = $MarginContainer/TopBar/PhaseBadge/PhaseLabel
@onready var pause_button: Button = $MarginContainer/TopBar/PauseButton
@onready var progress_container: Control = $MarginContainer/TopBar/LevelProgress
@onready var progress_bar: ProgressBar = $MarginContainer/TopBar/LevelProgress/ProgressBar
@onready var shard_label: Label = $MarginContainer/TopBar/ShardBadge/HBox/ShardCount
@onready var core_label: Label = $MarginContainer/TopBar/CoreBadge/HBox/CoreCount
@onready var shield_badge: PanelContainer = $MarginContainer/TopBar/ShieldBadge
@onready var shield_time_label: Label = $MarginContainer/TopBar/ShieldBadge/HBox/ShieldTime
@onready var magnet_badge: PanelContainer = $MarginContainer/TopBar/MagnetBadge
@onready var magnet_time_label: Label = $MarginContainer/TopBar/MagnetBadge/HBox/MagnetTime
@onready var chrono_badge: PanelContainer = $MarginContainer/TopBar/ChronoBadge
@onready var chrono_time_label: Label = $MarginContainer/TopBar/ChronoBadge/HBox/ChronoTime
@onready var multiplier_badge: PanelContainer = $MarginContainer/TopBar/MultiplierBadge
@onready var multiplier_time_label: Label = $MarginContainer/TopBar/MultiplierBadge/HBox/MultiplierTime
@onready var multiplier_icon: Label = get_node_or_null("MarginContainer/TopBar/MultiplierBadge/HBox/MultiplierIcon")
@onready var mission_objective_hud: Control = $MissionObjectiveHUD
@onready var cycle_badge: PanelContainer = $MarginContainer/TopBar/CycleBadge
@onready var cycle_label: Label = $MarginContainer/TopBar/CycleBadge/HBox/CycleLabel
@onready var cycle_summary_label: Label = $GameOverPanel/VBox/CycleSummaryLabel
@onready var quantum_distortion: ColorRect = $QuantumDistortion
@onready var world_badge: PanelContainer = $MarginContainer/TopBar/WorldBadge
@onready var world_label: Label = $MarginContainer/TopBar/WorldBadge/HBox/WorldLabel
@onready var world_icon: Label = $MarginContainer/TopBar/WorldBadge/HBox/WorldIcon

@onready var cycle_announcement_overlay: Control = $CycleAnnouncementOverlay
@onready var cycle_complete_label: Label = $CycleAnnouncementOverlay/PanelContainer/VBox/CycleCompleteLabel
@onready var runner_ack_label: Label = $CycleAnnouncementOverlay/PanelContainer/VBox/RunnerAckLabel
@onready var cycle_entry_label: Label = $CycleAnnouncementOverlay/PanelContainer/VBox/CycleEntryLabel
@onready var feature_summary_label: Label = $CycleAnnouncementOverlay/PanelContainer/VBox/FeatureSummaryLabel
@onready var cycle_continue_button: Button = $CycleAnnouncementOverlay/PanelContainer/VBox/ButtonRow/ContinueButton
@onready var cycle_skip_button: Button = $CycleAnnouncementOverlay/PanelContainer/VBox/ButtonRow/SkipButton
@onready var cycle_close_button: Button = $CycleAnnouncementOverlay/PanelContainer/CloseButton

var _cycle_overlay_tween: Tween = null
var _last_announced_cycle: int = 0
var _is_cycle_announcement_open: bool = false

# Pause overlay elements
@onready var pause_panel: Control = $PausePanel
@onready var pause_distance_label: Label = $PausePanel/VBox/DistanceLabel
@onready var pause_shards_label: Label = $PausePanel/VBox/ShardsLabel
@onready var resume_button: Button = $PausePanel/VBox/ResumeButton
@onready var pause_restart_button: Button = $PausePanel/VBox/RestartButton
@onready var pause_menu_button: Button = $PausePanel/VBox/MainMenuButton
@onready var pause_title_label: Label = $PausePanel/VBox/TitleLabel
@onready var pause_subtitle_label: Label = get_node_or_null("PausePanel/VBox/SubtitleLabel")
@onready var pause_campaign_card: Control = get_node_or_null("PausePanel/VBox/CampaignCard")
@onready var campaign_progress_label: Label = get_node_or_null("PausePanel/VBox/CampaignCard/CampaignVBox/CampaignProgressLabel")
@onready var campaign_progress_bar: ProgressBar = get_node_or_null("PausePanel/VBox/CampaignCard/CampaignVBox/CampaignProgressBar")
@onready var campaign_obj1_label: Label = get_node_or_null("PausePanel/VBox/CampaignCard/CampaignVBox/ObjectivesList/Obj1Label")
@onready var campaign_obj2_label: Label = get_node_or_null("PausePanel/VBox/CampaignCard/CampaignVBox/ObjectivesList/Obj2Label")
@onready var campaign_obj3_label: Label = get_node_or_null("PausePanel/VBox/CampaignCard/CampaignVBox/ObjectivesList/Obj3Label")

@onready var pause_endless_card: Control = get_node_or_null("PausePanel/VBox/EndlessCard")
@onready var endless_score_val: Label = get_node_or_null("PausePanel/VBox/EndlessCard/EndlessGrid/ScoreRow/ScoreVal")
@onready var endless_best_score_val: Label = get_node_or_null("PausePanel/VBox/EndlessCard/EndlessGrid/BestScoreRow/BestScoreVal")
@onready var endless_dist_val: Label = get_node_or_null("PausePanel/VBox/EndlessCard/EndlessGrid/DistRow/DistVal")
@onready var endless_best_dist_val: Label = get_node_or_null("PausePanel/VBox/EndlessCard/EndlessGrid/BestDistRow/BestDistVal")
@onready var endless_shards_val: Label = get_node_or_null("PausePanel/VBox/EndlessCard/EndlessGrid/ShardsRow/ShardsVal")
@onready var endless_banked_shards_val: Label = get_node_or_null("PausePanel/VBox/EndlessCard/EndlessGrid/BankedShardsRow/BankedShardsVal")
@onready var endless_mult_val: Label = get_node_or_null("PausePanel/VBox/EndlessCard/EndlessGrid/MultRow/MultVal")
@onready var endless_highest_cycle_val: Label = get_node_or_null("PausePanel/VBox/EndlessCard/EndlessGrid/CycleRow/CycleVal")

# Celebration elements
@onready var celebration_box: Control = get_node_or_null("GameOverPanel/VBox/CelebrationBox")
@onready var celebration_score_label: Label = get_node_or_null("GameOverPanel/VBox/CelebrationBox/CelebrationVBox/CelebrationScoreLabel")
@onready var celebration_dist_label: Label = get_node_or_null("GameOverPanel/VBox/CelebrationBox/CelebrationVBox/CelebrationDistLabel")

# Game Over overlay elements
@onready var game_over_panel: Control = $GameOverPanel
@onready var game_over_title: Label = $GameOverPanel/VBox/TitleLabel
@onready var final_score_label: Label = $GameOverPanel/VBox/FinalScoreLabel
@onready var record_score_label: Label = $GameOverPanel/VBox/BestScoreLabel
@onready var game_over_shards_label: Label = $GameOverPanel/VBox/ShardsLabel
@onready var new_record_label: Label = $GameOverPanel/VBox/NewRecordBadge
@onready var restart_button: Button = $GameOverPanel/VBox/ButtonRow/RestartButton
@onready var game_over_menu_button: Button = $GameOverPanel/VBox/ButtonRow/MainMenuButton

# Victory overlay elements
@onready var victory_panel: Control = $VictoryPanel
@onready var victory_title: Label = $VictoryPanel/VBox/TitleLabel
@onready var victory_stars_label: Label = $VictoryPanel/VBox/StarsLabel
@onready var victory_level_label: Label = $VictoryPanel/VBox/LevelLabel
@onready var victory_objectives_box: VBoxContainer = $VictoryPanel/VBox/ObjectivesBox
@onready var victory_metrics_label: Label = $VictoryPanel/VBox/MetricsLabel
@onready var victory_collectibles_label: Label = $VictoryPanel/VBox/CollectiblesLabel
@onready var victory_retry_button: Button = $VictoryPanel/VBox/ButtonRow/RetryButton
@onready var victory_continue_button: Button = $VictoryPanel/VBox/ButtonRow/ContinueButton
@onready var victory_menu_button: Button = $VictoryPanel/VBox/ButtonRow/MainMenuButton

## Delay before restart input is accepted to avoid accidental immediate restarts.
const RESTART_DEBOUNCE_TIME: float = 0.4
var _can_restart: bool = false
var _restart_timer: float = 0.0

# Sector Arrival Transition Banner
var _sector_banner: PanelContainer = null
var _sector_title_label: Label = null
var _sector_subtitle_label: Label = null
var _sector_banner_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	pause_panel.visible = false
	game_over_panel.visible = false
	victory_panel.visible = false
	new_record_label.visible = false
	_can_restart = false
	_restart_timer = 0.0

	# Ensure GameOverPanel overlay does not intercept button clicks
	game_over_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var go_color_rect: Control = game_over_panel.get_node_or_null("ColorRect")
	if go_color_rect:
		go_color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var go_vbox: Control = game_over_panel.get_node_or_null("VBox")
	if go_vbox:
		go_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Ensure TopBar containers do not consume gameplay clicks outside buttons
	var mc: Control = get_node_or_null("MarginContainer")
	if mc:
		_configure_top_bar_mouse_filters(mc)

	# Connect manager signals
	GameManager.game_over_triggered.connect(_on_game_over)
	GameManager.game_paused.connect(_on_game_paused)
	GameManager.game_resumed.connect(_on_game_resumed)
	GameManager.level_victory_triggered.connect(_on_level_victory)
	GameManager.shards_collected_updated.connect(_on_shards_updated)
	GameManager.phase_core_collected.connect(_on_core_collected)
	PhaseManager.phase_changed.connect(_on_phase_changed)
	GameManager.cycle_updated.connect(_on_cycle_updated)
	if EnvironmentManager:
		EnvironmentManager.quantum_singularity_entered.connect(_on_quantum_singularity_entered)

	if EnvironmentManager:
		EnvironmentManager.world_transition_started.connect(_on_world_transition_started)
		EnvironmentManager.world_transition_completed.connect(_on_world_transition_completed)
		EnvironmentManager.world_theme_changed.connect(_on_world_theme_changed)

	_setup_sector_banner()

	if PowerUpManager:
		PowerUpManager.power_up_activated.connect(_on_power_up_activated)
		PowerUpManager.power_up_expired.connect(_on_power_up_expired)
		PowerUpManager.power_up_consumed.connect(_on_power_up_consumed)
		PowerUpManager.power_up_updated.connect(_on_power_up_updated)
		PowerUpManager.power_ups_cleared.connect(_on_power_ups_cleared)
		PowerUpManager.multiplier_stacks_updated.connect(_on_multiplier_stacks_updated)
		_update_power_up_badges()

	# Connect TopBar buttons
	pause_button.pressed.connect(_on_pause_pressed)

	# Connect Pause buttons
	resume_button.pressed.connect(_on_resume_pressed)
	pause_restart_button.pressed.connect(_on_restart_pressed)
	pause_menu_button.pressed.connect(_on_menu_pressed)

	# Connect Game Over buttons
	restart_button.pressed.connect(_on_restart_pressed)
	game_over_menu_button.pressed.connect(_on_menu_pressed)

	# Connect Victory buttons
	victory_retry_button.pressed.connect(_on_restart_pressed)
	victory_continue_button.pressed.connect(_on_continue_pressed)
	victory_menu_button.pressed.connect(_on_menu_pressed)

	# Connect Cycle Announcement overlay dismissal buttons
	if cycle_continue_button:
		cycle_continue_button.pressed.connect(dismiss_cycle_announcement)
	if cycle_skip_button:
		cycle_skip_button.pressed.connect(dismiss_cycle_announcement)
	if cycle_close_button:
		cycle_close_button.pressed.connect(dismiss_cycle_announcement)

	GameManager.high_score_updated.connect(func(_val: int): _update_best_display())
	_configure_mode_ui()
	_update_phase_display(PhaseManager.current_phase)
	_update_best_display()


func _configure_mode_ui() -> void:
	if GameManager.current_mode == GameManager.GameMode.CAMPAIGN and GameManager.current_level_data:
		progress_container.visible = true
		best_label.visible = false
		if distance_label:
			distance_label.visible = false
		score_label.add_theme_color_override("font_color", DEFAULT_SCORE_COLOR)
		progress_bar.max_value = GameManager.current_level_data.target_distance
		progress_bar.value = 0.0
		core_label.text = "%d / 1" % GameManager.run_phase_cores.size()
		if mission_objective_hud:
			mission_objective_hud.setup_level(GameManager.current_level_data)
			mission_objective_hud.visible = true
		if cycle_badge:
			cycle_badge.visible = false
		if world_badge:
			world_badge.visible = false
	else:
		progress_container.visible = false
		best_label.visible = true
		if distance_label:
			distance_label.visible = true
		core_label.text = "%d" % GameManager.run_phase_cores.size()
		if mission_objective_hud:
			mission_objective_hud.visible = false
		if cycle_badge:
			cycle_badge.visible = true
			_update_cycle_badge_display(GameManager.get_current_cycle())
		_last_announced_cycle = 0
		_is_cycle_announcement_open = false
		if world_badge:
			world_badge.visible = true
			var cur_w: int = EnvironmentManager.get_current_world_id() if EnvironmentManager else 1
			_update_world_badge_display(cur_w)

	shard_label.text = "%d" % GameManager.run_shards


func _process(delta: float) -> void:
	if GameManager.is_playing:
		if GameManager.current_mode == GameManager.GameMode.CAMPAIGN and GameManager.current_level_data:
			var target_m: float = GameManager.current_level_data.target_distance
			score_label.text = "%d / %d M" % [clampi(GameManager.score, 0, int(target_m)), int(target_m)]
			progress_bar.value = float(GameManager.score)
		else:
			var has_mult: bool = PowerUpManager and PowerUpManager.has_multiplier()
			var factor: int = PowerUpManager.get_multiplier_factor() if has_mult else 1
			var mult_tag: String = " (x%d)" % factor if has_mult else ""
			score_label.text = "SCORE: %s%s" % [_format_number(GameManager.score), mult_tag]
			if has_mult:
				score_label.add_theme_color_override("font_color", MULTIPLIER_SCORE_COLOR)
			else:
				score_label.add_theme_color_override("font_color", DEFAULT_SCORE_COLOR)
			if distance_label:
				distance_label.text = "DIST: %s M" % _format_number(int(GameManager.distance_travelled))
			if cycle_label:
				_update_cycle_badge_display(GameManager.get_current_cycle())
	elif GameManager.current_state == GameManager.State.GAME_OVER and not _can_restart:
		_restart_timer += delta
		if _restart_timer >= RESTART_DEBOUNCE_TIME:
			_can_restart = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_request()


func _input(event: InputEvent) -> void:
	# ESC / Android Back button toggles pause, dismisses cycle announcement, or navigates back
	if event.is_action_pressed("ui_cancel"):
		_handle_back_request()
		get_viewport().set_input_as_handled()


func _handle_back_request() -> void:
	if not GameManager or not GameManager.try_consume_back_event():
		return

	# If Endless Mode cycle announcement overlay is open, dismiss it
	if _is_cycle_announcement_open:
		dismiss_cycle_announcement()
		return

	# During active gameplay, open pause menu and pause gameplay
	if GameManager.current_state == GameManager.State.PLAYING:
		GameManager.pause_game()
		return

	# When pause menu is open, do not silently resume or terminate; navigate back to previous screen (menu)
	if GameManager.current_state == GameManager.State.PAUSED:
		_on_menu_pressed()
		return

	# On Game Over or Victory screens, navigate back to previous screen (menu)
	if GameManager.current_state == GameManager.State.GAME_OVER or GameManager.current_state == GameManager.State.VICTORY:
		_on_menu_pressed()
		return


func _unhandled_input(event: InputEvent) -> void:
	if _is_cycle_announcement_open:
		get_viewport().set_input_as_handled()
		return
	# Game over quick restart via tap/space on unhandled area (outside buttons)
	if GameManager.current_state == GameManager.State.GAME_OVER and _can_restart:
		if event.is_action_pressed("phase_flip") or (event is InputEventScreenTouch and event.pressed):
			get_viewport().set_input_as_handled()
			GameManager.restart()


func _on_phase_changed(new_phase: int) -> void:
	_update_phase_display(new_phase)


func _update_phase_display(phase: int) -> void:
	var phase_color: Color = PhaseManager.get_current_color()
	if phase == PhaseManager.Phase.BLUE:
		phase_label.text = "● BLUE PHASE"
	else:
		phase_label.text = "● MAGENTA PHASE"
	phase_label.add_theme_color_override("font_color", phase_color)


func _update_best_display() -> void:
	best_label.text = "BEST: %s PTS" % _format_number(GameManager.high_score)


func _on_shards_updated(total: int) -> void:
	shard_label.text = "%d" % total


func _on_core_collected(_core_id: String) -> void:
	if GameManager.current_mode == GameManager.GameMode.CAMPAIGN:
		core_label.text = "%d / 1" % GameManager.run_phase_cores.size()
	else:
		core_label.text = "%d" % GameManager.run_phase_cores.size()


func _update_power_up_badges() -> void:
	if not PowerUpManager:
		return

	if shield_badge:
		shield_badge.visible = PowerUpManager.has_shield()
		if shield_badge.visible:
			var time_left: float = PowerUpManager.get_power_up_time_left(PowerUpManager.Type.SHIELD)
			shield_time_label.text = "%ds" % int(ceil(time_left))

	if magnet_badge:
		magnet_badge.visible = PowerUpManager.has_magnet()
		if magnet_badge.visible:
			var time_left: float = PowerUpManager.get_power_up_time_left(PowerUpManager.Type.MAGNET)
			magnet_time_label.text = "%ds" % int(ceil(time_left))

	if chrono_badge:
		chrono_badge.visible = PowerUpManager.has_chrono_slow()
		if chrono_badge.visible:
			var time_left: float = PowerUpManager.get_power_up_time_left(PowerUpManager.Type.CHRONO_SLOW)
			chrono_time_label.text = "%ds" % int(ceil(time_left))

	if multiplier_badge:
		multiplier_badge.visible = PowerUpManager.has_multiplier()
		if multiplier_badge.visible:
			_update_multiplier_badge_content()


func _on_power_up_activated(type: int, duration: float) -> void:
	if type == PowerUpManager.Type.SHIELD:
		shield_badge.visible = true
		shield_time_label.text = "%ds" % int(ceil(duration))
	elif type == PowerUpManager.Type.MAGNET:
		magnet_badge.visible = true
		magnet_time_label.text = "%ds" % int(ceil(duration))
	elif type == PowerUpManager.Type.CHRONO_SLOW:
		chrono_badge.visible = true
		chrono_time_label.text = "%ds" % int(ceil(duration))
	elif type == PowerUpManager.Type.MULTIPLIER:
		multiplier_badge.visible = true
		_update_multiplier_badge_content()
		score_label.add_theme_color_override("font_color", MULTIPLIER_SCORE_COLOR)


func _on_power_up_updated(type: int, time_left: float, _dur: float) -> void:
	if type == PowerUpManager.Type.SHIELD:
		shield_time_label.text = "%ds" % int(ceil(time_left))
	elif type == PowerUpManager.Type.MAGNET:
		magnet_time_label.text = "%ds" % int(ceil(time_left))
	elif type == PowerUpManager.Type.CHRONO_SLOW:
		chrono_time_label.text = "%ds" % int(ceil(time_left))
	elif type == PowerUpManager.Type.MULTIPLIER:
		if PowerUpManager and PowerUpManager.get_multiplier_stack_count() > 1:
			_update_multiplier_badge_content()
		else:
			multiplier_time_label.text = "%ds" % int(ceil(time_left))


func _on_multiplier_stacks_updated(stacks_count: int, multiplier_factor: int) -> void:
	if stacks_count <= 0:
		if multiplier_badge:
			multiplier_badge.visible = false
		if multiplier_icon:
			multiplier_icon.text = "⚡2X"
		if score_label:
			score_label.add_theme_color_override("font_color", DEFAULT_SCORE_COLOR)
	else:
		if multiplier_badge:
			multiplier_badge.visible = true
			if multiplier_icon:
				multiplier_icon.text = "⚡%dX" % multiplier_factor
		if score_label:
			score_label.add_theme_color_override("font_color", MULTIPLIER_SCORE_COLOR)
		_update_multiplier_badge_content()


func _update_multiplier_badge_content() -> void:
	if not multiplier_badge or not PowerUpManager:
		return
	if not PowerUpManager.has_multiplier():
		multiplier_badge.visible = false
		if score_label:
			score_label.add_theme_color_override("font_color", DEFAULT_SCORE_COLOR)
		return

	multiplier_badge.visible = true
	var factor: int = PowerUpManager.get_multiplier_factor()
	if multiplier_icon:
		multiplier_icon.text = "⚡%dX" % factor

	var stacks: Array[Dictionary] = PowerUpManager.get_multiplier_stacks()
	if stacks.size() <= 1:
		var time_left: float = PowerUpManager.get_power_up_time_left(PowerUpManager.Type.MULTIPLIER)
		multiplier_time_label.text = "%ds" % int(ceil(time_left))
	else:
		var times: Array[int] = []
		for s in stacks:
			times.append(int(ceil(float(s.get("time_left", 0.0)))))
		times.sort()
		multiplier_time_label.text = "%ds (%ds)" % [times[0], times[times.size() - 1]]


func _on_power_up_expired(type: int) -> void:
	if type == PowerUpManager.Type.SHIELD:
		shield_badge.visible = false
	elif type == PowerUpManager.Type.MAGNET:
		magnet_badge.visible = false
	elif type == PowerUpManager.Type.CHRONO_SLOW:
		chrono_badge.visible = false
	elif type == PowerUpManager.Type.MULTIPLIER:
		multiplier_badge.visible = false
		score_label.add_theme_color_override("font_color", DEFAULT_SCORE_COLOR)


func _on_power_up_consumed(type: int) -> void:
	if type == PowerUpManager.Type.SHIELD:
		shield_badge.visible = false
	elif type == PowerUpManager.Type.MAGNET:
		magnet_badge.visible = false
	elif type == PowerUpManager.Type.CHRONO_SLOW:
		chrono_badge.visible = false
	elif type == PowerUpManager.Type.MULTIPLIER:
		multiplier_badge.visible = false
		score_label.add_theme_color_override("font_color", DEFAULT_SCORE_COLOR)


func _on_power_ups_cleared() -> void:
	if shield_badge:
		shield_badge.visible = false
	if magnet_badge:
		magnet_badge.visible = false
	if chrono_badge:
		chrono_badge.visible = false
	if multiplier_badge:
		multiplier_badge.visible = false
	if multiplier_icon:
		multiplier_icon.text = "⚡2X" 
	if score_label:
		score_label.add_theme_color_override("font_color", DEFAULT_SCORE_COLOR)


func _on_pause_pressed() -> void:
	if _is_cycle_announcement_open:
		return
	GameManager.pause_game()


func _on_resume_pressed() -> void:
	GameManager.resume_game()


func _find_objective_tracker() -> ObjectiveTracker:
	return get_tree().root.find_child("ObjectiveTracker", true, false) as ObjectiveTracker


func _update_campaign_pause_objectives() -> void:
	if not GameManager or not GameManager.current_level_data:
		return
	var objs: Array = GameManager.current_level_data.objectives
	var labels: Array[Label] = [campaign_obj1_label, campaign_obj2_label, campaign_obj3_label]

	var tracker: ObjectiveTracker = _find_objective_tracker()
	var flips_used: int = tracker.flip_count if tracker else 0
	var shards_collected: int = GameManager.physical_shards if ("physical_shards" in GameManager) else GameManager.run_shards

	for i in range(3):
		var lbl: Label = labels[i]
		if not lbl:
			continue
		if i < objs.size():
			var obj: LevelObjective = objs[i]
			lbl.visible = true
			match obj.type:
				LevelObjective.ObjectiveType.REACH_GATE:
					var target: int = int(obj.target_value)
					var curr: int = GameManager.score
					var done: bool = (curr >= target)
					lbl.text = "★ %d  ⚑ Reach Gate (%d M) — %d M [%s]" % [i + 1, target, curr, "REACHED" if done else "IN PROGRESS"]
					lbl.add_theme_color_override("font_color", Color(0.2, 1.0, 0.45) if done else Color(0.85, 0.9, 0.96))
				LevelObjective.ObjectiveType.MAX_FLIPS:
					var budget: int = int(obj.target_value)
					var failed: bool = (flips_used > budget)
					lbl.text = "★ %d  ⤾ Flip Budget (Max: %d) — %d Used [%s]" % [i + 1, budget, flips_used, "FAILED" if failed else "ON TRACK"]
					lbl.add_theme_color_override("font_color", Color(1.0, 0.25, 0.35) if failed else Color(0.2, 1.0, 0.45))
				LevelObjective.ObjectiveType.COLLECT_SHARDS:
					var req: int = int(obj.target_value)
					var met: bool = (shards_collected >= req)
					lbl.text = "★ %d  ◆ Energy Shards (%d Req) — %d Banked [%s]" % [i + 1, req, shards_collected, "COMPLETE" if met else "COLLECTING"]
					lbl.add_theme_color_override("font_color", Color(0.2, 1.0, 0.45) if met else Color(0.85, 0.9, 0.96))
				LevelObjective.ObjectiveType.NO_DAMAGE:
					var dmg: int = tracker.damage_taken if tracker else 0
					var intact: bool = (dmg == 0)
					lbl.text = "★ %d  🛡 Hull Integrity — %s" % [i + 1, "INTACT (0 DAMAGE)" if intact else "DAMAGED"]
					lbl.add_theme_color_override("font_color", Color(0.2, 1.0, 0.45) if intact else Color(1.0, 0.25, 0.35))
				_:
					lbl.text = "★ %d  %s" % [i + 1, obj.description]
					lbl.add_theme_color_override("font_color", Color(0.85, 0.9, 0.96))
		else:
			lbl.visible = false


func _on_game_paused() -> void:
	if _sector_banner_tween and _sector_banner_tween.is_valid():
		_sector_banner_tween.pause()

	var is_campaign: bool = (GameManager.current_mode == GameManager.GameMode.CAMPAIGN and GameManager.current_level_data != null)

	if is_campaign:
		# Header
		if pause_title_label:
			pause_title_label.text = "TACTICAL PAUSE"
		if pause_subtitle_label:
			pause_subtitle_label.text = "%s // %s" % [GameManager.current_level_data.title.to_upper(), GameManager.current_level_data.subtitle.to_upper()]
		
		# Show Campaign Card, hide Endless Card
		if pause_campaign_card:
			pause_campaign_card.visible = true
		if pause_endless_card:
			pause_endless_card.visible = false

		# Update Campaign Progress
		var target_dist: float = maxf(GameManager.current_level_data.target_distance, 1.0)
		var current_dist: float = float(GameManager.score)
		var progress_pct: int = int(clampf((current_dist / target_dist) * 100.0, 0.0, 100.0))
		
		if campaign_progress_label:
			campaign_progress_label.text = "EXTRACTION GATE: %d M / %d M (%d%%)" % [int(current_dist), int(target_dist), progress_pct]
		if campaign_progress_bar:
			campaign_progress_bar.max_value = target_dist
			campaign_progress_bar.value = current_dist

		# Update Objectives list
		_update_campaign_pause_objectives()

		pause_distance_label.text = "PROGRESS: %d M / %d M" % [GameManager.score, int(GameManager.current_level_data.target_distance)]
		pause_menu_button.text = "CAMPAIGN MENU"
		pause_restart_button.text = "RESTART LEVEL"
	else:
		# Header
		if pause_title_label:
			pause_title_label.text = "ENDLESS RUN SUSPENDED"
		if pause_subtitle_label:
			pause_subtitle_label.text = "CYCLE %02d // SPEED: %d PX/S" % [GameManager.current_cycle, int(GameManager.game_speed)]
		
		# Show Endless Card, hide Campaign Card
		if pause_campaign_card:
			pause_campaign_card.visible = false
		if pause_endless_card:
			pause_endless_card.visible = true

		# Telemetry
		var cur_dist: int = int(round(GameManager.distance_travelled))
		var cur_score: int = GameManager.score
		var cur_shards: int = GameManager.run_shards
		var mult_factor: int = PowerUpManager.get_multiplier_factor() if PowerUpManager else 1

		if endless_score_val:
			endless_score_val.text = "%s PTS" % _format_number(cur_score)
		if endless_dist_val:
			endless_dist_val.text = "%s M" % _format_number(cur_dist)
		if endless_shards_val:
			endless_shards_val.text = "%s ◆" % _format_number(cur_shards)
		if endless_mult_val:
			endless_mult_val.text = "%d.0x %s" % [mult_factor, "ACTIVE" if mult_factor > 1 else "BASE"]
			if mult_factor > 1:
				endless_mult_val.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
			else:
				endless_mult_val.add_theme_color_override("font_color", Color(0.85, 0.9, 0.96))

		var best_score: int = ProgressionManager.endless_high_score if ProgressionManager else GameManager.high_score
		var best_dist: int = ProgressionManager.endless_best_distance if ProgressionManager else GameManager.best_distance
		var banked_shards: int = ProgressionManager.get_endless_shards() if ProgressionManager else 0
		var highest_cycle: int = ProgressionManager.get_endless_highest_cycle() if ProgressionManager else 1

		if endless_best_score_val:
			endless_best_score_val.text = "%s PTS" % _format_number(best_score)
		if endless_best_dist_val:
			endless_best_dist_val.text = "%s M" % _format_number(best_dist)
		if endless_banked_shards_val:
			endless_banked_shards_val.text = "%s ◆" % _format_number(banked_shards)
		if endless_highest_cycle_val:
			endless_highest_cycle_val.text = "CYCLE %02d" % highest_cycle

		pause_distance_label.text = "DISTANCE: %s M  |  SCORE: %s PTS" % [_format_number(cur_dist), _format_number(cur_score)]
		pause_menu_button.text = "MAIN MENU"
		pause_restart_button.text = "RESTART RUN"

	pause_shards_label.text = "SHARDS COLLECTED: %d" % GameManager.run_shards
	pause_panel.visible = true


func _on_game_resumed() -> void:
	if _sector_banner_tween and _sector_banner_tween.is_valid():
		_sector_banner_tween.play()
	pause_panel.visible = false


func _play_celebration_pulse() -> void:
	if not new_record_label:
		return
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	new_record_label.scale = Vector2(0.85, 0.85)
	new_record_label.pivot_offset = new_record_label.size * 0.5
	tween.tween_property(new_record_label, "scale", Vector2(1.15, 1.15), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(new_record_label, "scale", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_game_over() -> void:
	if _is_cycle_announcement_open:
		_is_cycle_announcement_open = false
		if GameManager:
			GameManager.is_cycle_paused = false
		if get_tree().paused and GameManager.current_state != GameManager.State.PAUSED:
			get_tree().paused = false
	if _cycle_overlay_tween and _cycle_overlay_tween.is_valid():
		_cycle_overlay_tween.kill()
	if cycle_announcement_overlay:
		cycle_announcement_overlay.visible = false
	if mission_objective_hud:
		mission_objective_hud.visible = false
	if _sector_banner_tween and _sector_banner_tween.is_valid():
		_sector_banner_tween.kill()
	if _sector_banner:
		_sector_banner.visible = false

	if GameManager.current_mode == GameManager.GameMode.CAMPAIGN and GameManager.current_level_data:
		game_over_title.text = "MISSION FAILED"
		new_record_label.visible = false
		record_score_label.visible = false
		if celebration_box:
			celebration_box.visible = false
		if cycle_summary_label:
			cycle_summary_label.visible = false
		final_score_label.text = "DISTANCE REACHED: %d M / %d M" % [GameManager.score, int(GameManager.current_level_data.target_distance)]
		restart_button.text = "RETRY MISSION"
		game_over_menu_button.text = "CAMPAIGN MENU"
	else:
		game_over_title.text = "PHASE COLLAPSE"
		var cur_dist_int: int = int(round(GameManager.distance_travelled))
		var cur_score_int: int = GameManager.score

		var is_new_score: bool = GameManager.last_run_new_high_score
		var is_new_dist: bool = GameManager.last_run_new_best_distance
		var any_new_record: bool = (is_new_score or is_new_dist)

		new_record_label.visible = any_new_record

		if any_new_record:
			if is_new_score and is_new_dist:
				new_record_label.text = "★ NEW HIGH SCORE & BEST DISTANCE! ★"
				new_record_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
			elif is_new_score:
				new_record_label.text = "★ NEW HIGH SCORE! ★"
				new_record_label.add_theme_color_override("font_color", Color(0.0, 0.83, 1.0))
			else:
				new_record_label.text = "★ NEW BEST DISTANCE! ★"
				new_record_label.add_theme_color_override("font_color", Color(1.0, 0.25, 0.65))

			if celebration_box:
				celebration_box.visible = true
				if celebration_score_label:
					if is_new_score:
						celebration_score_label.visible = true
						celebration_score_label.text = "NEW HIGH SCORE: %s PTS  (PREV: %s PTS)" % [
							_format_number(cur_score_int),
							_format_number(GameManager.last_run_prev_high_score)
						]
					else:
						celebration_score_label.visible = false

				if celebration_dist_label:
					if is_new_dist:
						celebration_dist_label.visible = true
						celebration_dist_label.text = "NEW BEST DISTANCE: %s M  (PREV: %s M)" % [
							_format_number(cur_dist_int),
							_format_number(GameManager.last_run_prev_best_distance)
						]
					else:
						celebration_dist_label.visible = false

			# Play celebration sound & animation
			if AudioManager:
				AudioManager.play_core_collect()
			_play_celebration_pulse()
		else:
			if celebration_box:
				celebration_box.visible = false

		record_score_label.visible = true
		record_score_label.text = "BEST SCORE: %s PTS  |  BEST DIST: %s M" % [
			_format_number(GameManager.high_score),
			_format_number(GameManager.best_distance)
		]
		final_score_label.text = "FINAL SCORE: %s PTS  (DIST: %s M)" % [
			_format_number(cur_score_int),
			_format_number(cur_dist_int)
		]
		if cycle_summary_label:
			cycle_summary_label.visible = true
			cycle_summary_label.text = "HIGHEST CYCLE REACHED: CYCLE %02d" % GameManager.get_highest_cycle()
		restart_button.text = "RESTART RUN"
		game_over_menu_button.text = "MAIN MENU"

	if score_label:
		score_label.add_theme_color_override("font_color", DEFAULT_SCORE_COLOR)

	game_over_shards_label.text = "SHARDS HARVESTED: %d" % GameManager.run_shards
	game_over_panel.visible = true
	_can_restart = false
	_restart_timer = 0.0


func _on_level_victory(results: Dictionary) -> void:
	if score_label:
		score_label.add_theme_color_override("font_color", DEFAULT_SCORE_COLOR)
	if mission_objective_hud:
		mission_objective_hud.visible = false
	var stars: int = results.get("stars", 1)
	var time: float = results.get("time", 0.0)
	var flips: int = results.get("flips", 0)

	# Update stars representation: e.g. "★ ★ ★"
	var stars_text: String = ""
	for i in range(3):
		if i < stars:
			stars_text += "★ "
		else:
			stars_text += "☆ "
	victory_stars_label.text = stars_text.strip_edges()

	if GameManager.current_level_data:
		victory_level_label.text = "%s - %s" % [GameManager.current_level_data.title, GameManager.current_level_data.subtitle]
	else:
		victory_level_label.text = "LEVEL COMPLETE"

	victory_metrics_label.text = "TIME: %.1fs  |  GRAVITY FLIPS: %d" % [time, flips]

	var core_status: String = "SECURED" if GameManager.run_phase_cores.size() > 0 else "MISSED"
	victory_collectibles_label.text = "SHARDS HARVESTED: %d  |  PHASE CORE: %s" % [GameManager.run_shards, core_status]

	# Build objective checklist
	for child in victory_objectives_box.get_children():
		child.queue_free()

	var statuses: Array = results.get("objective_statuses", [])
	for status in statuses:
		var row := HBoxContainer.new()
		var icon_lbl := Label.new()
		icon_lbl.custom_minimum_size = Vector2(24, 0)
		if status.get("achieved", false):
			icon_lbl.text = "✓"
			icon_lbl.modulate = Color(0.2, 1.0, 0.4, 1.0)
		else:
			icon_lbl.text = "✗"
			icon_lbl.modulate = Color(0.9, 0.3, 0.3, 0.8)

		var desc_lbl := Label.new()
		desc_lbl.text = status.get("description", "")
		desc_lbl.add_theme_font_size_override("font_size", 15)
		if status.get("achieved", false):
			desc_lbl.modulate = Color(0.9, 0.95, 1.0, 1.0)
		else:
			desc_lbl.modulate = Color(0.6, 0.65, 0.75, 0.7)

		row.add_child(icon_lbl)
		row.add_child(desc_lbl)
		victory_objectives_box.add_child(row)

	# Configure NEXT MISSION button dynamically based on campaign progression
	if GameManager.current_mode == GameManager.GameMode.CAMPAIGN and GameManager.current_level_data and ProgressionManager:
		var current_id: String = GameManager.current_level_data.level_id
		if ProgressionManager.is_final_campaign_level(current_id):
			victory_title.text = "CAMPAIGN COMPLETE"
			victory_level_label.text = "THE PHASE ENGINE IS SECURED — REALITY RESTORED"
			victory_continue_button.text = "CAMPAIGN VICTORY"
		else:
			var current_lvl_num := ProgressionManager.get_level_num_from_level_id(current_id)
			var next_id: String = ProgressionManager.get_next_level_id(current_id)
			if current_lvl_num == ProgressionManager.LEVELS_PER_WORLD:
				victory_title.text = "SECTOR CLEARED"
				victory_continue_button.text = "NEXT WORLD"
			elif next_id != "" and ProgressionManager.can_play_level(next_id):
				victory_continue_button.text = "NEXT MISSION"
			else:
				victory_continue_button.text = "CAMPAIGN MENU"
	else:
		victory_continue_button.text = "CONTINUE"

	victory_panel.visible = true


func _on_restart_pressed() -> void:
	if _sector_banner_tween and _sector_banner_tween.is_valid():
		_sector_banner_tween.kill()
	if _sector_banner:
		_sector_banner.visible = false
	GameManager.restart()


func _on_continue_pressed() -> void:
	if _sector_banner_tween and _sector_banner_tween.is_valid():
		_sector_banner_tween.kill()
	if _sector_banner:
		_sector_banner.visible = false

	if GameManager.current_mode == GameManager.GameMode.CAMPAIGN:
		if GameManager.current_level_data and ProgressionManager:
			var current_id: String = GameManager.current_level_data.level_id
			if ProgressionManager.is_final_campaign_level(current_id):
				GameManager.go_to_campaign_menu()
				return

			var current_lvl_num := ProgressionManager.get_level_num_from_level_id(current_id)
			var next_id: String = ProgressionManager.get_next_level_id(current_id)

			# If completing Level 6 of a world, route to campaign menu to view the newly unlocked world
			if current_lvl_num == ProgressionManager.LEVELS_PER_WORLD:
				GameManager.go_to_campaign_menu()
				return

			# If next level in the same world is unlocked and playable, seamlessly launch it
			if next_id != "" and ProgressionManager.can_play_level(next_id):
				if ProgressionManager.launch_level(next_id):
					if get_tree().paused:
						get_tree().paused = false
					get_tree().reload_current_scene()
					return

		# Safe fallback if next resource is unauthored, missing, or moving between worlds
		GameManager.go_to_campaign_menu()
	else:
		GameManager.go_to_main_menu()


func _on_menu_pressed() -> void:
	if _sector_banner_tween and _sector_banner_tween.is_valid():
		_sector_banner_tween.kill()
	if _sector_banner:
		_sector_banner.visible = false
	if GameManager.current_mode == GameManager.GameMode.CAMPAIGN:
		GameManager.go_to_campaign_menu()
	else:
		GameManager.go_to_main_menu()


# ==============================================================================
# SECTOR ARRIVAL ANNOUNCEMENT BANNER
# ==============================================================================

func _setup_sector_banner() -> void:
	if _sector_banner:
		return

	_sector_banner = PanelContainer.new()
	_sector_banner.name = "SectorTransitionBanner"
	_sector_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sector_banner.visible = false
	_sector_banner.modulate.a = 0.0

	_sector_banner.anchors_preset = Control.PRESET_CENTER_TOP
	_sector_banner.offset_left = -280.0
	_sector_banner.offset_right = 280.0
	_sector_banner.offset_top = 74.0
	_sector_banner.offset_bottom = 124.0

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.09, 0.90)
	style.border_width_left = 2
	style.border_width_top = 1
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.0, 0.83, 1.0, 0.8)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_right = 6
	style.corner_radius_bottom_left = 6
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	_sector_banner.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 2)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sector_banner.add_child(vbox)

	_sector_title_label = Label.new()
	_sector_title_label.name = "SectorTitle"
	_sector_title_label.text = "[ SECTOR 01 // NEON CITY ]"
	_sector_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sector_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sector_title_label.add_theme_font_size_override("font_size", 14)
	_sector_title_label.add_theme_color_override("font_color", Color(0.0, 0.83, 1.0, 1.0))
	_sector_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_sector_title_label)

	_sector_subtitle_label = Label.new()
	_sector_subtitle_label.name = "SectorSubtitle"
	_sector_subtitle_label.text = "METROPOLITAN GRID"
	_sector_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sector_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sector_subtitle_label.add_theme_font_size_override("font_size", 11)
	_sector_subtitle_label.add_theme_color_override("font_color", Color(0.8, 0.88, 0.98, 0.75))
	_sector_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_sector_subtitle_label)

	add_child(_sector_banner)


func _on_world_transition_started(_from_world: int, to_world: int, duration: float) -> void:
	_update_world_badge_display(to_world)
	show_sector_banner(to_world, duration)


func _on_world_transition_completed(to_world: int) -> void:
	_update_world_badge_display(to_world)


func _on_world_theme_changed(theme: WorldThemeData) -> void:
	if theme:
		_update_world_badge_display(theme.world_id)


func _update_world_badge_display(world_id: int) -> void:
	if not world_label:
		return
	var w_name: String = "NEON CITY"
	if EnvironmentManager and EnvironmentManager.has_method("get_world_name"):
		w_name = EnvironmentManager.get_world_name(world_id)
	elif EnvironmentManager:
		var milestone: Dictionary = EnvironmentManager.get_milestone_for_distance(float((world_id - 1) * 1000))
		w_name = milestone.get("name", "NEON CITY")
	world_label.text = "WORLD %d | %s" % [world_id, w_name]

	var accent_color := Color(0.0, 0.83, 1.0, 1.0)
	match world_id:
		2: accent_color = Color(1.0, 0.55, 0.1, 1.0)
		3: accent_color = Color(0.3, 0.9, 0.5, 1.0)
		4: accent_color = Color(0.75, 0.35, 1.0, 1.0)
		5: accent_color = Color(1.0, 0.25, 0.65, 1.0)
		_: accent_color = Color(0.0, 0.83, 1.0, 1.0)

	if world_icon:
		world_icon.add_theme_color_override("font_color", accent_color)


## Triggers a non-obstructive visual cue banner for the incoming world.
func show_sector_banner(world_id: int, duration: float = 1.4) -> void:
	if not _sector_banner or not is_instance_valid(_sector_banner):
		_setup_sector_banner()

	if _sector_banner_tween and _sector_banner_tween.is_valid():
		_sector_banner_tween.kill()

	var theme: WorldThemeData = EnvironmentManager.get_theme(world_id) if EnvironmentManager else null
	var world_name: String = theme.world_name if theme else "SECTOR %02d" % world_id
	var accent_color: Color = Color(0.0, 0.83, 1.0, 1.0)
	var subtitle_text: String = "SECTOR ENTRY"

	match world_id:
		2:
			accent_color = Color(1.0, 0.55, 0.1, 1.0)
			subtitle_text = "PLASMA CONDUITS & COOLING TOWERS"
		3:
			accent_color = Color(0.3, 0.9, 0.5, 1.0)
			subtitle_text = "OVERGROWN RUINS & COLLAPSED CATHEDRALS"
		4:
			accent_color = Color(0.75, 0.35, 1.0, 1.0)
			subtitle_text = "SINGULARITY VORTEX & ZERO-G VOID"
		5:
			accent_color = Color(1.0, 0.25, 0.65, 1.0)
			subtitle_text = "MONUMENTAL PHASE ENGINE & QUANTUM CORE"
		_:
			accent_color = Color(0.0, 0.83, 1.0, 1.0)
			subtitle_text = "METROPOLITAN GRID"

	_sector_title_label.text = "[ SECTOR 0%d // %s ]" % [world_id, world_name]
	_sector_title_label.add_theme_color_override("font_color", accent_color)
	_sector_subtitle_label.text = subtitle_text

	var style: StyleBoxFlat = _sector_banner.get_theme_stylebox("panel")
	if style:
		style.border_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.85)

	_sector_banner.visible = true
	_sector_banner.modulate.a = 0.0

	_sector_banner_tween = create_tween()
	_sector_banner_tween.tween_property(_sector_banner, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_sector_banner_tween.tween_interval(maxf(duration, 1.6))
	_sector_banner_tween.tween_property(_sector_banner, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_sector_banner_tween.finished.connect(func():
		if is_instance_valid(_sector_banner):
			_sector_banner.visible = false
	)


func _configure_top_bar_mouse_filters(node: Node) -> void:
	if not node:
		return
	if node is Button:
		node.mouse_filter = Control.MOUSE_FILTER_STOP
	elif node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_configure_top_bar_mouse_filters(child)


func _on_cycle_updated(new_cycle: int) -> void:
	_update_cycle_badge_display(new_cycle)


func _update_cycle_badge_display(cycle: int) -> void:
	if not cycle_label:
		return
	if cycle >= 2:
		cycle_label.text = "CYCLE %02d [OVERCHARGED]" % cycle
		cycle_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.28, 1.0))
	else:
		cycle_label.text = "CYCLE 01"
		cycle_label.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 1.0))


func _on_quantum_singularity_entered(new_cycle: int) -> void:
	show_cycle_announcement(new_cycle)


## Displays the polished Cycle Completion and Entry announcement overlay at the 5,000m cycle boundary,
## freezes gameplay completely, and remains visible indefinitely until manually dismissed by the runner.
func show_cycle_announcement(cycle: int) -> void:
	if cycle == _last_announced_cycle:
		return
	_last_announced_cycle = cycle
	_is_cycle_announcement_open = true

	# Freeze gameplay completely: player movement, obstacles, spawning, distance, physics
	get_tree().paused = true
	if GameManager:
		GameManager.is_cycle_paused = true

	var prev_cycle: int = maxi(1, cycle - 1)
	if cycle_complete_label:
		cycle_complete_label.text = "CYCLE %02d COMPLETE" % prev_cycle

	if runner_ack_label:
		runner_ack_label.text = "CONGRATULATIONS, RUNNER"

	if cycle_entry_label:
		if cycle == 2:
			cycle_entry_label.text = "ENTERING CYCLE 02: OVERCHARGE"
		else:
			cycle_entry_label.text = "ENTERING CYCLE %02d: OVERCHARGE" % cycle

	if feature_summary_label:
		feature_summary_label.text = "Advanced hazard patterns. Tighter pacing. Greater rewards to chase."

	if _cycle_overlay_tween and _cycle_overlay_tween.is_valid():
		_cycle_overlay_tween.kill()

	if cycle_announcement_overlay:
		cycle_announcement_overlay.visible = true
		cycle_announcement_overlay.modulate.a = 0.0

		_cycle_overlay_tween = create_tween()
		_cycle_overlay_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_cycle_overlay_tween.tween_property(cycle_announcement_overlay, "modulate:a", 1.0, 0.25)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Quantum distortion flash & fade (runs even when tree is paused)
	if quantum_distortion:
		var dist_tween := create_tween()
		dist_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		quantum_distortion.modulate.a = 0.0
		dist_tween.tween_property(quantum_distortion, "modulate:a", 0.45, 0.15)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		dist_tween.tween_property(quantum_distortion, "modulate:a", 0.0, 0.55)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Dismisses the cycle announcement overlay and unfreezes gameplay from the exact paused state.
func dismiss_cycle_announcement() -> void:
	if not _is_cycle_announcement_open:
		return
	_is_cycle_announcement_open = false

	if _cycle_overlay_tween and _cycle_overlay_tween.is_valid():
		_cycle_overlay_tween.kill()

	if cycle_announcement_overlay:
		cycle_announcement_overlay.visible = false
		cycle_announcement_overlay.modulate.a = 1.0

	# Unfreeze gameplay completely, seamlessly preserving safe corridor and runner momentum
	get_tree().paused = false
	if GameManager:
		GameManager.is_cycle_paused = false


func show_singularity_transition(cycle: int) -> void:
	show_cycle_announcement(cycle)


## Formats integer with thousands separators (e.g. 2,840)
func _format_number(amount: int) -> String:
	if amount < 0:
		return "-" + _format_number(-amount)
	var s: String = str(amount)
	var result: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			result = "," + result
		result = s[i] + result
		count += 1
	return result
