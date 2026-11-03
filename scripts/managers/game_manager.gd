## Manages game state, game mode (Endless vs Campaign), score, pause, and victory flow.
## Autoload singleton — available globally as GameManager.
extends Node


## State signals.
signal game_started
signal game_over_triggered
signal game_paused
signal game_resumed
signal level_victory_triggered(results: Dictionary)
signal high_score_updated(new_high_score: int)
signal best_distance_updated(new_best_distance: int)
signal shards_collected_updated(run_shards: int)
signal physical_shards_updated(physical_shards: int)
signal phase_core_collected(core_id: String)
signal player_damaged
signal cycle_updated(new_cycle: int)
signal quantum_singularity_triggered(new_cycle: int)


## Active game mode.
enum GameMode { ENDLESS, CAMPAIGN }
var current_mode: GameMode = GameMode.ENDLESS

## Quantum Singularity Cycle progression in Endless Mode
const CYCLE_DISTANCE: float = 5000.0
var current_cycle: int = 1
var highest_cycle_in_run: int = 1

## Reference to active level data in Campaign mode.
var current_level_data: LevelData = null

## Possible game states.
enum State { READY, PLAYING, PAUSED, GAME_OVER, VICTORY }

## Current game state.
var current_state: State = State.READY

## Current run score and score accumulator (earned score, multiplied by Score Multiplier).
var score: int = 0
var _score_accum: float = 0.0

## Actual physical distance travelled in metres (pure unmultiplied physical distance).
var distance_travelled: float = 0.0
var _distance_accum: float = 0.0

## Run-local collectibles tracked before banking into persistent save.
var run_shards: int = 0
var physical_shards: int = 0
var run_phase_cores: Array[String] = []


## Persistent all-time best score (synchronized with ProgressionManager).
var high_score: int:
	get:
		if ProgressionManager:
			return ProgressionManager.endless_high_score
		return _high_score_fallback
	set(val):
		_high_score_fallback = val
		if ProgressionManager:
			ProgressionManager.endless_high_score = val

var _high_score_fallback: int = 0

## Persistent all-time best distance in metres (synchronized with ProgressionManager).
var best_distance: int:
	get:
		if ProgressionManager:
			return ProgressionManager.endless_best_distance
		return _best_distance_fallback
	set(val):
		_best_distance_fallback = val
		if ProgressionManager:
			ProgressionManager.endless_best_distance = val

var _best_distance_fallback: int = 0

## Personal best celebration tracking for Endless Game Over
var last_run_new_high_score: bool = false
var last_run_new_best_distance: bool = false
var last_run_prev_high_score: int = 0
var last_run_prev_best_distance: int = 0

## Current obstacle scroll speed in pixels per second.
var game_speed: float = 340.0
var base_speed: float = 340.0
var max_speed: float = 720.0
var un_slowed_speed: float = 340.0
var is_cinematic: bool = false

## Path to persistent local configuration file in user data directory.
const SAVE_PATH: String = "user://phasebound_save.cfg"

## Timestamp of last processed Back event to debounce and prevent duplicate handler processing.
var _last_back_msec: int = -1000

## Dedicated pause flag while cycle announcement overlay is open.
var is_cycle_paused: bool = false

## Convenience property: true only while actively playing (not paused, not game over, not victory).
var is_playing: bool:
	get: return current_state == State.PLAYING and not is_cycle_paused and not get_tree().paused


## Thread-safe/frame-safe back event consumer to ensure a single Back event is only processed once.
func try_consume_back_event() -> bool:
	var now_msec := Time.get_ticks_msec()
	if now_msec - _last_back_msec < 200:
		return false
	_last_back_msec = now_msec
	return true


func _notification(what: int) -> void:
	# Lifecycle auto-pause on OS backgrounding or application focus loss
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if current_state == State.PLAYING and not is_cycle_paused:
			pause_game()


func _ready() -> void:
	# Keep manager active while tree is paused
	process_mode = Node.PROCESS_MODE_ALWAYS

	_register_input_actions()
	load_data()


func _process(delta: float) -> void:
	if get_tree().paused or is_cycle_paused:
		return

	if current_state == State.PLAYING:
		if is_cinematic:
			game_speed = 0.0
			return

		# Difficulty scaling: un-slowed baseline speed increases with physical distance travelled
		un_slowed_speed = minf(base_speed + (distance_travelled * 0.45), max_speed)

		# Physical distance accumulation: strictly follows un-slowed baseline speed (0.05 m per pixel)
		# Represents true physical distance travelled in metres, independent of Score Multiplier
		_distance_accum += (un_slowed_speed * 0.05) * delta
		distance_travelled = _distance_accum

		# Distance and score accumulation strictly follow the un-slowed progression rate
		# In Endless Mode, Score Multiplier scales score earned rate by stackable multiplier (2^N)
		var score_mult: float = float(PowerUpManager.get_multiplier_factor()) if (current_mode == GameMode.ENDLESS and PowerUpManager) else 1.0
		_score_accum += (un_slowed_speed * 0.05 * score_mult) * delta
		score = int(_score_accum)

		# Evaluate Endless Mode Quantum Singularity cycle progression
		if current_mode == GameMode.ENDLESS:
			var evaluated_cycle: int = int(distance_travelled / CYCLE_DISTANCE) + 1
			if evaluated_cycle > current_cycle:
				current_cycle = evaluated_cycle
				if current_cycle > highest_cycle_in_run:
					highest_cycle_in_run = current_cycle
				cycle_updated.emit(current_cycle)
				quantum_singularity_triggered.emit(current_cycle)

		# Effective obstacle scroll speed: reduced by 40% when Chrono Slow is active
		var slow_factor: float = 0.6 if (PowerUpManager and PowerUpManager.has_chrono_slow()) else 1.0
		game_speed = un_slowed_speed * slow_factor


## Returns actual physical distance travelled in metres (pure unmultiplied physical distance).
## Falls back to score if distance_travelled is uninitialized (e.g. synthetic unit tests).
func get_distance_travelled() -> float:
	if distance_travelled > 0.0:
		return distance_travelled
	return float(score)


## Returns the active cycle number in Endless Mode (starts at Cycle 1).
func get_current_cycle() -> int:
	if current_mode != GameMode.ENDLESS:
		return 1
	return current_cycle


## Returns the highest cycle achieved during the active run or saved record.
func get_highest_cycle() -> int:
	if ProgressionManager:
		return maxi(highest_cycle_in_run, ProgressionManager.get_endless_highest_cycle())
	return highest_cycle_in_run


## Register the "phase_flip" input action programmatically as fallback.
func _register_input_actions() -> void:
	if not InputMap.has_action("phase_flip"):
		InputMap.add_action("phase_flip")

		# Spacebar
		var key_event := InputEventKey.new()
		key_event.physical_keycode = KEY_SPACE
		InputMap.action_add_event("phase_flip", key_event)

		# Left mouse button
		var mouse_event := InputEventMouseButton.new()
		mouse_event.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("phase_flip", mouse_event)

	# Ensure KEY_BACK is registered under ui_cancel for Android back key fallback
	if InputMap.has_action("ui_cancel"):
		var has_back := false
		for ev in InputMap.action_get_events("ui_cancel"):
			if ev is InputEventKey and (ev as InputEventKey).physical_keycode == KEY_BACK:
				has_back = true
				break
		if not has_back:
			var back_event := InputEventKey.new()
			back_event.physical_keycode = KEY_BACK
			InputMap.action_add_event("ui_cancel", back_event)


## Starts or restarts a run in the selected mode.
func start_game() -> void:
	if get_tree().paused:
		get_tree().paused = false
	is_cycle_paused = false

	if current_mode == GameMode.CAMPAIGN and current_level_data:
		base_speed = current_level_data.base_speed
		max_speed = current_level_data.max_speed
	else:
		base_speed = 340.0
		max_speed = 720.0

	current_state = State.PLAYING
	is_cinematic = false
	last_run_new_high_score = false
	last_run_new_best_distance = false
	last_run_prev_high_score = high_score
	last_run_prev_best_distance = best_distance
	score = 0
	_score_accum = 0.0
	distance_travelled = 0.0
	_distance_accum = 0.0
	current_cycle = 1
	highest_cycle_in_run = 1
	run_shards = 0
	physical_shards = 0
	run_phase_cores.clear()
	un_slowed_speed = base_speed
	game_speed = base_speed
	if PowerUpManager:
		PowerUpManager.reset()
	shards_collected_updated.emit(run_shards)
	physical_shards_updated.emit(physical_shards)
	game_started.emit()


## Records shard collection during active run.
func collect_shard(amount: int = 1) -> void:
	if not is_playing:
		return
	physical_shards += amount
	var effective_amount: int = amount
	if current_mode == GameMode.CAMPAIGN and PowerUpManager and PowerUpManager.has_multiplier():
		effective_amount = amount * PowerUpManager.get_multiplier_factor()
	run_shards += effective_amount
	shards_collected_updated.emit(run_shards)
	physical_shards_updated.emit(physical_shards)
	if AudioManager:
		AudioManager.play_shard_collect()


## Records rare Phase Core acquisition during active run.
func collect_phase_core(core_id: String) -> void:
	if not is_playing:
		return
	if not run_phase_cores.has(core_id):
		run_phase_cores.append(core_id)
		phase_core_collected.emit(core_id)
		if AudioManager:
			AudioManager.play_core_collect()


## Pauses the active game run.
func pause_game() -> void:
	if current_state != State.PLAYING:
		return

	current_state = State.PAUSED
	get_tree().paused = true
	game_paused.emit()


## Resumes the paused game run.
func resume_game() -> void:
	if current_state != State.PAUSED:
		return

	get_tree().paused = false
	current_state = State.PLAYING
	game_resumed.emit()


## Transition to GAME_OVER state. Called on player death.
func trigger_game_over() -> void:
	if current_state != State.PLAYING:
		return

	current_state = State.GAME_OVER

	# Bank shards collected during Endless run upon game over into Endless balance
	if current_mode == GameMode.ENDLESS and ProgressionManager:
		ProgressionManager.add_endless_shards(run_shards)
		for core_id in run_phase_cores:
			ProgressionManager.record_phase_core(core_id)
		ProgressionManager.record_endless_cycle(highest_cycle_in_run)

	# Check and persist high score & best distance in Endless Mode
	if current_mode == GameMode.ENDLESS:
		var dist_int: int = int(round(distance_travelled))
		last_run_prev_high_score = high_score
		last_run_prev_best_distance = best_distance
		last_run_new_high_score = (score > last_run_prev_high_score)
		last_run_new_best_distance = (dist_int > last_run_prev_best_distance)

		if ProgressionManager:
			if ProgressionManager.record_endless_score(score):
				high_score_updated.emit(high_score)
			if ProgressionManager.record_endless_distance(dist_int):
				best_distance_updated.emit(best_distance)
		else:
			var changed: bool = false
			if score > _high_score_fallback:
				_high_score_fallback = score
				changed = true
				high_score_updated.emit(_high_score_fallback)
			if dist_int > _best_distance_fallback:
				_best_distance_fallback = dist_int
				changed = true
				best_distance_updated.emit(_best_distance_fallback)
			if changed:
				save_data()

	if PowerUpManager:
		PowerUpManager.reset()

	game_over_triggered.emit()


## Transition to VICTORY state. Called when player reaches the Extraction Gate in Campaign Mode.
func trigger_level_victory(results: Dictionary) -> void:
	if current_state != State.PLAYING:
		return

	current_state = State.VICTORY
	is_cinematic = false
	get_tree().paused = true

	# Bank collected shards and permanent level phase cores upon level victory into Campaign balance
	if ProgressionManager:
		ProgressionManager.add_campaign_shards(run_shards)
		for core_id in run_phase_cores:
			ProgressionManager.record_phase_core(core_id)

	# Persist completion and stars via ProgressionManager
	if current_level_data and ProgressionManager:
		ProgressionManager.record_level_completion(
			current_level_data.level_id,
			results.get("stars", 1),
			results.get("time", 0.0),
			results.get("completed_objectives", [])
		)

	if PowerUpManager:
		PowerUpManager.reset()

	level_victory_triggered.emit(results)


## Reset state and reload the current scene.
func restart() -> void:
	if get_tree().paused:
		get_tree().paused = false
	is_cycle_paused = false

	current_state = State.READY
	score = 0
	_score_accum = 0.0
	distance_travelled = 0.0
	_distance_accum = 0.0
	current_cycle = 1
	highest_cycle_in_run = 1
	run_shards = 0
	physical_shards = 0
	run_phase_cores.clear()
	un_slowed_speed = base_speed
	game_speed = base_speed
	if PowerUpManager:
		PowerUpManager.reset()
	if PhaseManager:
		PhaseManager.reset()
	get_tree().reload_current_scene()


## Safely returns to the Main Menu scene.
func go_to_main_menu() -> void:
	if get_tree().paused:
		get_tree().paused = false

	current_state = State.READY
	score = 0
	_score_accum = 0.0
	distance_travelled = 0.0
	_distance_accum = 0.0
	current_cycle = 1
	highest_cycle_in_run = 1
	run_shards = 0
	physical_shards = 0
	run_phase_cores.clear()
	un_slowed_speed = base_speed
	game_speed = base_speed
	if PowerUpManager:
		PowerUpManager.reset()
	if EnvironmentManager:
		EnvironmentManager.reset()
	if PhaseManager:
		PhaseManager.reset()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")



## Safely returns to the Campaign Level Select scene.
func go_to_campaign_menu() -> void:
	if get_tree().paused:
		get_tree().paused = false

	current_state = State.READY
	score = 0
	_score_accum = 0.0
	distance_travelled = 0.0
	_distance_accum = 0.0
	current_cycle = 1
	highest_cycle_in_run = 1
	run_shards = 0
	physical_shards = 0
	run_phase_cores.clear()
	un_slowed_speed = base_speed
	game_speed = base_speed
	if PowerUpManager:
		PowerUpManager.reset()
	if EnvironmentManager:
		EnvironmentManager.reset()
	if PhaseManager:
		PhaseManager.reset()
	get_tree().change_scene_to_file("res://scenes/ui/campaign_menu.tscn")




## Saves persistent data via ProgressionManager with standalone fallback.
func save_data() -> void:
	if ProgressionManager:
		ProgressionManager.save_data()
	else:
		var config := ConfigFile.new()
		config.set_value("records", "high_score", high_score)
		config.set_value("records", "best_distance", best_distance)
		if AudioManager:
			config.set_value("audio", "bgm_volume", AudioManager.bgm_volume)
			config.set_value("audio", "sfx_volume", AudioManager.sfx_volume)
		var err := config.save(SAVE_PATH)
		if err != OK:
			push_warning("Failed to save PhaseBound persistent data: %d" % err)


## Loads persistent data via ProgressionManager with standalone fallback.
func load_data() -> void:
	if ProgressionManager:
		ProgressionManager.load_data()
	else:
		var config := ConfigFile.new()
		var err := config.load(SAVE_PATH)
		if err == OK:
			_high_score_fallback = config.get_value("records", "high_score", 0)
			_best_distance_fallback = int(config.get_value("records", "best_distance", config.get_value("records", "endless_best_distance", 0)))
			var bgm_vol: float = config.get_value("audio", "bgm_volume", 0.8)
			var sfx_vol: float = config.get_value("audio", "sfx_volume", 0.9)
			if AudioManager:
				AudioManager.set_bgm_volume(bgm_vol)
				AudioManager.set_sfx_volume(sfx_vol)
		else:
			_high_score_fallback = 0
			if AudioManager:
				AudioManager.set_bgm_volume(0.8)
				AudioManager.set_sfx_volume(0.9)
