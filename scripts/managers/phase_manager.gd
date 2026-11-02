## Tracks the currently active phase (dimension).
## Autoload singleton — available globally as PhaseManager.
extends Node


## Emitted when the active phase changes.
signal phase_changed(new_phase: int)

## The two phases (dimensions) in the game.
enum Phase { BLUE, MAGENTA }

## Currently active phase. Starts as BLUE (floor/normal gravity).
var current_phase: Phase = Phase.BLUE

## Color for each phase — used by player, obstacles, and UI.
var phase_colors: Dictionary = {
	Phase.BLUE: Color(0.0, 0.83, 1.0, 1.0),      # Cyan-blue
	Phase.MAGENTA: Color(1.0, 0.25, 0.65, 1.0),   # Magenta-pink
}


## Switch to the opposite phase and notify all listeners.
func toggle_phase() -> void:
	if current_phase == Phase.BLUE:
		current_phase = Phase.MAGENTA
	else:
		current_phase = Phase.BLUE
	phase_changed.emit(current_phase)


## Reset to default Blue phase. Called on scene reload.
func reset() -> void:
	current_phase = Phase.BLUE
	phase_changed.emit(current_phase)


## Get the color for the currently active phase.
func get_current_color() -> Color:
	return phase_colors[current_phase]


## Get the color for the currently inactive phase.
func get_inactive_color() -> Color:
	if current_phase == Phase.BLUE:
		return phase_colors[Phase.MAGENTA]
	return phase_colors[Phase.BLUE]
