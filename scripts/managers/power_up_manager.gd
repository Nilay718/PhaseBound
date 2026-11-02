## Central manager for temporary in-run power-ups in PhaseBound.
## Autoload singleton — available globally as PowerUpManager.
## Provides a modular, reusable framework supporting Shield, Magnet, Chrono Slow, and Multiplier.
extends Node


## Supported power-up types.
enum Type {
	SHIELD,
	MAGNET,
	CHRONO_SLOW,
	MULTIPLIER
}

## Power-up lifecycle signals.
signal power_up_activated(type: int, duration: float)
signal power_up_consumed(type: int)
signal power_up_expired(type: int)
signal power_up_updated(type: int, time_left: float, duration: float)
signal power_ups_cleared
signal multiplier_stacks_updated(stacks_count: int, multiplier_factor: int)


## Configurable baseline durations (in seconds).
@export var shield_duration: float = 20.0
@export var magnet_duration: float = 12.0
@export var chrono_duration: float = 6.0
@export var multiplier_duration: float = 8.0

## Active power-ups table: Type -> { "time_left": float, "duration": float }
var _active_power_ups: Dictionary = {}

## Independent timed multiplier stacks: [ { "time_left": float, "duration": float }, ... ]
var _multiplier_stacks: Array[Dictionary] = []


func _ready() -> void:
	# Pausable process mode: automatically freezes timers when tree is paused
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	if not GameManager.is_playing:
		return
	if _active_power_ups.is_empty() and _multiplier_stacks.is_empty():
		return

	# 1. Update non-multiplier powerups in _active_power_ups
	var expired_types: Array[Type] = []

	for type in _active_power_ups.keys():
		if type == Type.MULTIPLIER:
			continue
		var data: Dictionary = _active_power_ups[type]
		data["time_left"] -= delta

		if data["time_left"] <= 0.0:
			expired_types.append(type)
		else:
			power_up_updated.emit(type, data["time_left"], data["duration"])

	for exp_type in expired_types:
		_active_power_ups.erase(exp_type)
		power_up_expired.emit(exp_type)

	# 2. Update independent multiplier stacks
	if not _multiplier_stacks.is_empty():
		var i: int = _multiplier_stacks.size() - 1
		var stack_removed: bool = false
		while i >= 0:
			var stack: Dictionary = _multiplier_stacks[i]
			stack["time_left"] -= delta
			if stack["time_left"] <= 0.0:
				_multiplier_stacks.remove_at(i)
				stack_removed = true
			i -= 1

		if _multiplier_stacks.is_empty():
			if _active_power_ups.has(Type.MULTIPLIER):
				_active_power_ups.erase(Type.MULTIPLIER)
			power_up_expired.emit(Type.MULTIPLIER)
			multiplier_stacks_updated.emit(0, 1)
		else:
			var min_left: float = get_multiplier_min_time_left()
			_active_power_ups[Type.MULTIPLIER] = {
				"time_left": min_left,
				"duration": multiplier_duration
			}
			power_up_updated.emit(Type.MULTIPLIER, min_left, multiplier_duration)
			if stack_removed:
				multiplier_stacks_updated.emit(_multiplier_stacks.size(), get_multiplier_factor())


## Activates or refreshes a power-up for the specified or default duration.
func activate_power_up(type: Type, custom_duration: float = -1.0) -> void:
	var dur: float = custom_duration
	if dur <= 0.0:
		dur = _get_default_duration(type)

	if type == Type.MULTIPLIER:
		_multiplier_stacks.append({
			"time_left": dur,
			"duration": dur
		})
		_active_power_ups[Type.MULTIPLIER] = {
			"time_left": get_multiplier_min_time_left(),
			"duration": dur
		}
		if AudioManager:
			AudioManager.play_multiplier_pickup()
		power_up_activated.emit(type, dur)
		power_up_updated.emit(type, get_multiplier_min_time_left(), dur)
		multiplier_stacks_updated.emit(_multiplier_stacks.size(), get_multiplier_factor())
		return

	_active_power_ups[type] = {
		"time_left": dur,
		"duration": dur
	}

	if AudioManager:
		if type == Type.SHIELD:
			AudioManager.play_shield_pickup()
		elif type == Type.MAGNET:
			AudioManager.play_magnet_pickup()
		elif type == Type.CHRONO_SLOW:
			AudioManager.play_chrono_pickup()

	power_up_activated.emit(type, dur)
	power_up_updated.emit(type, dur, dur)


## Returns true if the specified power-up is currently active.
func is_power_up_active(type: Type) -> bool:
	if type == Type.MULTIPLIER:
		return has_multiplier()
	return _active_power_ups.has(type)


## Convenience accessor for Shield state.
func has_shield() -> bool:
	return is_power_up_active(Type.SHIELD)


## Convenience accessor for Energy Magnet state.
func has_magnet() -> bool:
	return is_power_up_active(Type.MAGNET)


## Convenience accessor for Chrono Slow state.
func has_chrono_slow() -> bool:
	return is_power_up_active(Type.CHRONO_SLOW)


## Convenience accessor for Score Multiplier state.
func has_multiplier() -> bool:
	return _multiplier_stacks.size() > 0 or _active_power_ups.has(Type.MULTIPLIER)


## Returns current combined multiplier factor based on active stacks (2^N: 1 stack = 2X, 2 stacks = 4X, etc.).
func get_multiplier_factor() -> int:
	var n: int = _multiplier_stacks.size()
	if n <= 0:
		return 1
	return 1 << n


## Returns the number of currently active multiplier stacks.
func get_multiplier_stack_count() -> int:
	return _multiplier_stacks.size()


## Returns a duplicate list of active multiplier stack dictionaries.
func get_multiplier_stacks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in _multiplier_stacks:
		out.append(s.duplicate())
	return out


## Returns the shortest time remaining among active multiplier stacks (time until current tier drops).
func get_multiplier_min_time_left() -> float:
	if _multiplier_stacks.is_empty():
		return 0.0
	var min_t: float = INF
	for s in _multiplier_stacks:
		var t: float = float(s.get("time_left", 0.0))
		if t < min_t:
			min_t = t
	return min_t if min_t != INF else 0.0


## Returns the longest time remaining among active multiplier stacks (time until all stacks expire).
func get_multiplier_max_time_left() -> float:
	if _multiplier_stacks.is_empty():
		return 0.0
	var max_t: float = 0.0
	for s in _multiplier_stacks:
		var t: float = float(s.get("time_left", 0.0))
		if t > max_t:
			max_t = t
	return max_t


## Returns remaining time for the specified power-up, or 0.0 if inactive.
func get_power_up_time_left(type: Type) -> float:
	if type == Type.MULTIPLIER:
		return get_multiplier_min_time_left()
	if _active_power_ups.has(type):
		return float(_active_power_ups[type].get("time_left", 0.0))
	return 0.0


## Returns total duration for the specified power-up, or 0.0 if inactive.
func get_power_up_duration(type: Type) -> float:
	if type == Type.MULTIPLIER:
		return multiplier_duration
	if _active_power_ups.has(type):
		return float(_active_power_ups[type].get("duration", 0.0))
	return 0.0


## Consumes an active power-up upon single-use hit absorption (e.g. Shield).
## Returns true if consumed, false if not active.
func consume_power_up(type: Type) -> bool:
	if type == Type.MULTIPLIER:
		if not _multiplier_stacks.is_empty():
			_multiplier_stacks.remove_at(0)
			if _multiplier_stacks.is_empty():
				_active_power_ups.erase(Type.MULTIPLIER)
				power_up_consumed.emit(Type.MULTIPLIER)
				power_up_expired.emit(Type.MULTIPLIER)
				multiplier_stacks_updated.emit(0, 1)
			else:
				multiplier_stacks_updated.emit(_multiplier_stacks.size(), get_multiplier_factor())
			return true
		return false
	if _active_power_ups.has(type):
		_active_power_ups.erase(type)
		power_up_consumed.emit(type)
		return true
	return false


## Convenience method for consuming active Shield.
func consume_shield() -> bool:
	return consume_power_up(Type.SHIELD)


## Explicitly deactivates and removes an active power-up.
func deactivate_power_up(type: Type) -> void:
	if type == Type.MULTIPLIER:
		_multiplier_stacks.clear()
		_active_power_ups.erase(Type.MULTIPLIER)
		power_up_expired.emit(Type.MULTIPLIER)
		multiplier_stacks_updated.emit(0, 1)
		return
	if _active_power_ups.has(type):
		_active_power_ups.erase(type)
		power_up_expired.emit(type)


## Clears all active power-ups and resets state. Called on run start, restart, and game over.
func reset() -> void:
	_multiplier_stacks.clear()
	_active_power_ups.clear()
	power_ups_cleared.emit()


func _get_default_duration(type: Type) -> float:
	match type:
		Type.SHIELD:
			return shield_duration
		Type.MAGNET:
			return magnet_duration
		Type.CHRONO_SLOW:
			return chrono_duration
		Type.MULTIPLIER:
			return multiplier_duration
		_:
			return 15.0
