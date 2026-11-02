## Real-time Mission Objective HUD for Campaign Mode in PhaseBound.
## Displays live, authoritative mission objectives (Reach Gate, Max Flips,
## Energy Shards, No Damage, Time Limit) with dynamic progress and status feedback.
## All nodes strictly ignore mouse/touch input to avoid gameplay interference.
class_name MissionObjectiveHUD
extends PanelContainer


const ICON_GATE: String = "⚑"
const ICON_FLIPS: String = "⤾"
const ICON_SHARDS: String = "◆"
const ICON_DAMAGE: String = "🛡"
const ICON_TIME: String = "⏱"
const ICON_DEFAULT: String = "•"

const STATUS_CHECK: String = "✓"
const STATUS_CROSS: String = "✗"
const STATUS_PENDING: String = "○"

const COLOR_CYAN: Color = Color(0.0, 0.83, 1.0, 1.0)
const COLOR_MAGENTA: Color = Color(1.0, 0.25, 0.65, 1.0)
const COLOR_GOLD: Color = Color(1.0, 0.85, 0.3, 1.0)
const COLOR_GREEN: Color = Color(0.2, 1.0, 0.45, 1.0)
const COLOR_RED: Color = Color(1.0, 0.25, 0.35, 1.0)
const COLOR_MUTED: Color = Color(0.65, 0.75, 0.9, 0.7)
const COLOR_WHITE: Color = Color(0.92, 0.96, 1.0, 1.0)

class ObjectiveRow:
	var objective: LevelObjective
	var container: HBoxContainer
	var star_label: Label
	var icon_label: Label
	var title_label: Label
	var value_label: Label
	var status_label: Label
	var is_completed: bool = false
	var is_failed: bool = false

var _tracked_rows: Array[ObjectiveRow] = []
var _vbox: VBoxContainer = null
var _header_label: Label = null
var _rows_container: VBoxContainer = null
var _current_level_data: LevelData = null
var _is_active: bool = false

## Local fallback counters if ObjectiveTracker node is decoupled (e.g. isolated test environments)
var _fallback_flips: int = 0
var _fallback_damage: int = 0
var _fallback_time: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_apply_cyberpunk_style()
	_build_base_hierarchy()

	# Connect authoritative gameplay events
	PhaseManager.phase_changed.connect(_on_phase_changed)
	if GameManager.has_signal("physical_shards_updated"):
		GameManager.physical_shards_updated.connect(_on_shards_updated)
	else:
		GameManager.shards_collected_updated.connect(_on_shards_updated)
	GameManager.player_damaged.connect(_on_player_damaged)
	GameManager.level_victory_triggered.connect(_on_level_victory)
	GameManager.game_over_triggered.connect(_on_game_over)
	if GameManager.has_signal("game_started"):
		GameManager.game_started.connect(_on_game_started)

	# Auto-configure if level data is already set in GameManager
	if GameManager.current_mode == GameManager.GameMode.CAMPAIGN and GameManager.current_level_data:
		setup_level(GameManager.current_level_data)
	else:
		visible = false
		_is_active = false


func _process(delta: float) -> void:
	if not _is_active or not visible or not GameManager.is_playing:
		return

	_fallback_time += delta

	# Process real-time updates for distance and time limit objectives
	for row in _tracked_rows:
		match row.objective.type:
			LevelObjective.ObjectiveType.REACH_GATE:
				_update_reach_gate_row(row)
			LevelObjective.ObjectiveType.TIME_LIMIT:
				_update_time_limit_row(row)


## Configures the HUD for the specified campaign level and instantiates objective rows.
func setup_level(level_data: LevelData) -> void:
	_current_level_data = level_data
	_fallback_flips = 0
	_fallback_damage = 0
	_fallback_time = 0.0

	_clear_rows()

	if not level_data or level_data.objectives.is_empty():
		visible = false
		_is_active = false
		return

	_is_active = true
	visible = (GameManager.current_mode != GameManager.GameMode.ENDLESS)

	# Instantiate rows for each authored objective
	for obj in level_data.objectives:
		var row := _create_objective_row(obj)
		_tracked_rows.append(row)
		_rows_container.add_child(row.container)

	_update_all_rows(false)


func _apply_cyberpunk_style() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.09, 0.82)
	style.border_width_left = 2
	style.border_width_top = 1
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.0, 0.83, 1.0, 0.55)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_right = 6
	style.corner_radius_bottom_left = 6
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	add_theme_stylebox_override("panel", style)


func _build_base_hierarchy() -> void:
	for child in get_children():
		child.queue_free()

	_vbox = VBoxContainer.new()
	_vbox.name = "ContentVBox"
	_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vbox.add_theme_constant_override("separation", 4)
	add_child(_vbox)

	# Panel Header
	_header_label = Label.new()
	_header_label.name = "HeaderLabel"
	_header_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_label.text = "MISSION DIRECTIVES"
	_header_label.add_theme_font_size_override("font_size", 11)
	_header_label.add_theme_color_override("font_color", COLOR_CYAN)
	_vbox.add_child(_header_label)

	# Rows container
	_rows_container = VBoxContainer.new()
	_rows_container.name = "RowsContainer"
	_rows_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows_container.add_theme_constant_override("separation", 3)
	_vbox.add_child(_rows_container)


func _create_objective_row(obj: LevelObjective) -> ObjectiveRow:
	var row := ObjectiveRow.new()
	row.objective = obj

	var hbox := HBoxContainer.new()
	hbox.name = "Row_%s" % obj.id
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 6)
	row.container = hbox

	# 1. Star Badge (★ 1, ★ 2, ★ 3)
	var star := Label.new()
	star.name = "Star"
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star.text = "★%d" % obj.star_index
	star.custom_minimum_size = Vector2(24, 0)
	star.add_theme_font_size_override("font_size", 12)
	star.add_theme_color_override("font_color", COLOR_GOLD)
	hbox.add_child(star)
	row.star_label = star

	# 2. Objective Icon (⚑, ⤾, ◆, 🛡, ⏱)
	var icon := Label.new()
	icon.name = "Icon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = Vector2(16, 0)
	icon.add_theme_font_size_override("font_size", 13)
	match obj.type:
		LevelObjective.ObjectiveType.REACH_GATE:
			icon.text = ICON_GATE
			icon.add_theme_color_override("font_color", COLOR_CYAN)
		LevelObjective.ObjectiveType.MAX_FLIPS:
			icon.text = ICON_FLIPS
			icon.add_theme_color_override("font_color", COLOR_MAGENTA)
		LevelObjective.ObjectiveType.COLLECT_SHARDS:
			icon.text = ICON_SHARDS
			icon.add_theme_color_override("font_color", COLOR_CYAN)
		LevelObjective.ObjectiveType.NO_DAMAGE:
			icon.text = ICON_DAMAGE
			icon.add_theme_color_override("font_color", COLOR_GREEN)
		LevelObjective.ObjectiveType.TIME_LIMIT:
			icon.text = ICON_TIME
			icon.add_theme_color_override("font_color", COLOR_GOLD)
		_:
			icon.text = ICON_DEFAULT
			icon.add_theme_color_override("font_color", COLOR_MUTED)
	hbox.add_child(icon)
	row.icon_label = icon

	# 3. Objective Title
	var title := Label.new()
	title.name = "Title"
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", COLOR_WHITE)
	match obj.type:
		LevelObjective.ObjectiveType.REACH_GATE:
			title.text = "Extraction Gate"
		LevelObjective.ObjectiveType.MAX_FLIPS:
			title.text = "Flips"
		LevelObjective.ObjectiveType.COLLECT_SHARDS:
			title.text = "Energy Shards"
		LevelObjective.ObjectiveType.NO_DAMAGE:
			title.text = "No Damage"
		LevelObjective.ObjectiveType.TIME_LIMIT:
			title.text = "Time Limit"
		_:
			title.text = obj.description
	hbox.add_child(title)
	row.title_label = title

	# Spacer
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	# 4. Progress / Value Label
	var val := Label.new()
	val.name = "Value"
	val.mouse_filter = Control.MOUSE_FILTER_IGNORE
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.add_theme_font_size_override("font_size", 12)
	val.add_theme_color_override("font_color", COLOR_WHITE)
	hbox.add_child(val)
	row.value_label = val

	# 5. Status Indicator (✓, ✗, ○)
	var status := Label.new()
	status.name = "Status"
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.custom_minimum_size = Vector2(18, 0)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 13)
	status.add_theme_color_override("font_color", COLOR_MUTED)
	status.text = STATUS_PENDING
	hbox.add_child(status)
	row.status_label = status

	return row


func _clear_rows() -> void:
	_tracked_rows.clear()
	if _rows_container and is_instance_valid(_rows_container):
		for child in _rows_container.get_children():
			child.queue_free()


func _update_all_rows(animate_changes: bool = true) -> void:
	for row in _tracked_rows:
		match row.objective.type:
			LevelObjective.ObjectiveType.REACH_GATE:
				_update_reach_gate_row(row)
			LevelObjective.ObjectiveType.MAX_FLIPS:
				_update_max_flips_row(row, animate_changes)
			LevelObjective.ObjectiveType.COLLECT_SHARDS:
				_update_collect_shards_row(row, animate_changes)
			LevelObjective.ObjectiveType.NO_DAMAGE:
				_update_no_damage_row(row, animate_changes)
			LevelObjective.ObjectiveType.TIME_LIMIT:
				_update_time_limit_row(row)
			_:
				_update_unsupported_row(row)


func _update_reach_gate_row(row: ObjectiveRow) -> void:
	var target_m: float = _current_level_data.target_distance if _current_level_data else 1000.0
	var current_m: int = clampi(GameManager.score, 0, int(target_m))
	row.value_label.text = "%d / %d M" % [current_m, int(target_m)]

	if row.is_completed:
		row.status_label.text = STATUS_CHECK
		row.status_label.add_theme_color_override("font_color", COLOR_GREEN)
	else:
		row.status_label.text = STATUS_PENDING
		row.status_label.add_theme_color_override("font_color", COLOR_MUTED)


func _update_max_flips_row(row: ObjectiveRow, animate: bool = true) -> void:
	var max_flips: int = int(row.objective.target_value)
	var current_flips: int = _get_runtime_flips()

	row.value_label.text = "%d / %d" % [current_flips, max_flips]

	if current_flips > max_flips:
		if not row.is_failed:
			row.is_failed = true
			if animate:
				_play_failure_punch(row.container)
		row.is_completed = false
		row.value_label.add_theme_color_override("font_color", COLOR_RED)
		row.status_label.text = STATUS_CROSS
		row.status_label.add_theme_color_override("font_color", COLOR_RED)
	elif row.is_completed:
		row.is_failed = false
		row.value_label.add_theme_color_override("font_color", COLOR_GREEN)
		row.status_label.text = STATUS_CHECK
		row.status_label.add_theme_color_override("font_color", COLOR_GREEN)
	else:
		row.is_failed = false
		row.value_label.add_theme_color_override("font_color", COLOR_WHITE)
		row.status_label.text = STATUS_PENDING
		row.status_label.add_theme_color_override("font_color", COLOR_MUTED)


func _update_collect_shards_row(row: ObjectiveRow, animate: bool = true) -> void:
	var target_shards: int = int(row.objective.target_value)
	var current_shards: int = _get_runtime_shards()

	row.value_label.text = "%d / %d" % [current_shards, target_shards]

	if current_shards >= target_shards:
		if not row.is_completed:
			row.is_completed = true
			if animate:
				_play_completion_punch(row.container)
		row.value_label.add_theme_color_override("font_color", COLOR_GREEN)
		row.status_label.text = STATUS_CHECK
		row.status_label.add_theme_color_override("font_color", COLOR_GREEN)
	else:
		row.is_completed = false
		row.value_label.add_theme_color_override("font_color", COLOR_WHITE)
		row.status_label.text = STATUS_PENDING
		row.status_label.add_theme_color_override("font_color", COLOR_MUTED)


func _update_no_damage_row(row: ObjectiveRow, animate: bool = true) -> void:
	var damage: int = _get_runtime_damage()

	if damage == 0:
		row.is_failed = false
		row.value_label.text = "INTACT"
		row.value_label.add_theme_color_override("font_color", COLOR_GREEN)
		row.status_label.text = STATUS_CHECK
		row.status_label.add_theme_color_override("font_color", COLOR_GREEN)
	else:
		if not row.is_failed:
			row.is_failed = true
			if animate:
				_play_failure_punch(row.container)
		row.value_label.text = "FAILED"
		row.value_label.add_theme_color_override("font_color", COLOR_RED)
		row.status_label.text = STATUS_CROSS
		row.status_label.add_theme_color_override("font_color", COLOR_RED)


func _update_time_limit_row(row: ObjectiveRow) -> void:
	var target_time: float = row.objective.target_value
	var elapsed: float = _get_runtime_time()

	row.value_label.text = "%.1fs / %.1fs" % [elapsed, target_time]

	if elapsed <= target_time:
		row.is_failed = false
		# Highlight warning amber if within 5 seconds of expiring
		if (target_time - elapsed) <= 5.0:
			row.value_label.add_theme_color_override("font_color", COLOR_GOLD)
		else:
			row.value_label.add_theme_color_override("font_color", COLOR_WHITE)
		row.status_label.text = STATUS_CHECK
		row.status_label.add_theme_color_override("font_color", COLOR_GREEN)
	else:
		row.is_failed = true
		row.value_label.add_theme_color_override("font_color", COLOR_RED)
		row.status_label.text = STATUS_CROSS
		row.status_label.add_theme_color_override("font_color", COLOR_RED)


func _update_unsupported_row(row: ObjectiveRow) -> void:
	# For unsupported types such as PHASE_CONSERVATION:
	# Show description without misleading progress counters
	row.value_label.text = "--"
	row.value_label.add_theme_color_override("font_color", COLOR_MUTED)
	row.status_label.text = STATUS_PENDING
	row.status_label.add_theme_color_override("font_color", COLOR_MUTED)


## Authoritative data accessors
func _get_runtime_flips() -> int:
	var tracker: ObjectiveTracker = _find_objective_tracker()
	if tracker:
		return max(tracker.flip_count, _fallback_flips)
	return _fallback_flips


func _get_runtime_shards() -> int:
	if GameManager and "physical_shards" in GameManager:
		return GameManager.physical_shards
	var tracker: ObjectiveTracker = _find_objective_tracker()
	if tracker:
		return tracker.shards_collected
	return GameManager.run_shards if GameManager else 0


func _get_runtime_damage() -> int:
	var tracker: ObjectiveTracker = _find_objective_tracker()
	if tracker:
		return max(tracker.damage_taken, _fallback_damage)
	return _fallback_damage


func _get_runtime_time() -> float:
	var tracker: ObjectiveTracker = _find_objective_tracker()
	if tracker:
		return tracker.elapsed_time
	return _fallback_time


func _find_objective_tracker() -> ObjectiveTracker:
	var tree := get_tree()
	if not tree:
		return null
	var scene = tree.current_scene
	if scene and scene.get("objective_tracker") != null:
		return scene.objective_tracker
	# Fallback search
	var node = tree.root.find_child("ObjectiveTracker", true, false)
	if node is ObjectiveTracker:
		return node
	return null


# Signal Listeners
func _on_game_started() -> void:
	_fallback_flips = 0
	_fallback_damage = 0
	_fallback_time = 0.0
	for row in _tracked_rows:
		row.is_completed = false
		row.is_failed = false
	_update_all_rows(false)


func _on_phase_changed(_new_phase: int) -> void:
	if not _is_active or not GameManager.is_playing:
		return
	_fallback_flips += 1
	for row in _tracked_rows:
		if row.objective.type == LevelObjective.ObjectiveType.MAX_FLIPS:
			_update_max_flips_row(row, true)


func _on_shards_updated(_total: int) -> void:
	if not _is_active:
		return
	for row in _tracked_rows:
		if row.objective.type == LevelObjective.ObjectiveType.COLLECT_SHARDS:
			_update_collect_shards_row(row, true)


func _on_player_damaged() -> void:
	if not _is_active or not GameManager.is_playing:
		return
	_fallback_damage += 1
	for row in _tracked_rows:
		if row.objective.type == LevelObjective.ObjectiveType.NO_DAMAGE:
			_update_no_damage_row(row, true)


func _on_level_victory(results: Dictionary) -> void:
	for row in _tracked_rows:
		if row.objective.type == LevelObjective.ObjectiveType.REACH_GATE:
			row.is_completed = true
			row.status_label.text = STATUS_CHECK
			row.status_label.add_theme_color_override("font_color", COLOR_GREEN)
		elif row.objective.type == LevelObjective.ObjectiveType.MAX_FLIPS:
			var max_flips: int = int(row.objective.target_value)
			var flips: int = _get_runtime_flips()
			if flips <= max_flips:
				row.is_completed = true
				row.is_failed = false
				row.value_label.add_theme_color_override("font_color", COLOR_GREEN)
				row.status_label.text = STATUS_CHECK
				row.status_label.add_theme_color_override("font_color", COLOR_GREEN)
			else:
				row.is_completed = false
				row.is_failed = true
				row.value_label.add_theme_color_override("font_color", COLOR_RED)
				row.status_label.text = STATUS_CROSS
				row.status_label.add_theme_color_override("font_color", COLOR_RED)
	visible = false


func _on_game_over() -> void:
	visible = false


## Restrained, snappy completion punch animation
func _play_completion_punch(row_container: Control) -> void:
	if not row_container or not is_inside_tree():
		return
	var tween := create_tween()
	row_container.modulate = Color(1.4, 1.4, 1.4, 1.0)
	tween.tween_property(row_container, "modulate", Color.WHITE, 0.28)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Restrained failure alert punch animation
func _play_failure_punch(row_container: Control) -> void:
	if not row_container or not is_inside_tree():
		return
	var tween := create_tween()
	row_container.modulate = Color(1.5, 0.4, 0.4, 1.0)
	tween.tween_property(row_container, "modulate", Color.WHITE, 0.35)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
