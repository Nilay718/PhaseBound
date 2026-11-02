## Defines color palettes, parallax layer properties, props, and ambient effects
## for a specific PHASEBOUND world environment.
## Separates visual configuration from runtime rendering logic.
class_name WorldThemeData
extends Resource


@export var world_id: int = 1
@export var world_name: String = "NEON CITY"
@export var subtitle: String = "The Sprawling Metropolis"

## Sky & Atmosphere Colors
@export var sky_top_color: Color = Color(0.024, 0.027, 0.047, 1.0)
@export var sky_bottom_color: Color = Color(0.055, 0.063, 0.118, 1.0)
@export var horizon_glow_color: Color = Color(0.12, 0.15, 0.28, 0.2)
@export var ambient_haze_blue: Color = Color(0.0, 0.83, 1.0, 0.12)
@export var ambient_haze_magenta: Color = Color(1.0, 0.16, 0.51, 0.12)

## Architectural Palettes
@export var far_silhouette_color: Color = Color(0.047, 0.055, 0.098, 1.0)
@export var far_accent_color: Color = Color(0.075, 0.086, 0.15, 1.0)
@export var mid_building_color: Color = Color(0.078, 0.09, 0.157, 1.0)
@export var mid_edge_color: Color = Color(0.12, 0.14, 0.24, 0.8)

## Parallax Speeds (multipliers relative to game_speed)
@export var far_parallax_speed: float = 0.08
@export var mid_parallax_speed: float = 0.22
@export var near_parallax_speed: float = 0.45

## World Features & Props
@export var has_holographic_billboards: bool = true
@export var billboard_texts: Array[String] = ["PHASE FORWARD", "TWO REALITIES ONE YOU"]
@export var has_transit_drones: bool = true
@export var drone_speed_multiplier: float = 0.5
@export var has_skyway_bridges: bool = true
@export var has_moon: bool = true
@export var moon_color: Color = Color(0.35, 0.85, 1.0, 0.45)

## World 2 & 3 Themed Feature Flags & Accents
@export var accent_plasma_color: Color = Color(1.0, 0.45, 0.0, 0.85)
@export var secondary_accent_color: Color = Color(0.0, 0.85, 1.0, 0.85)
@export var has_reactor_columns: bool = false
@export var has_conduit_pipes: bool = false
@export var has_steam_vents: bool = false
@export var has_broken_portal_ring: bool = false
@export var has_ruined_arches: bool = false
@export var has_electrical_arcs: bool = false
@export var has_phase_fractures: bool = false

## World 4 & 5 Themed Feature Flags & Accents
@export var has_cosmic_vortex: bool = false
@export var has_floating_islands: bool = false
@export var has_energy_beams: bool = false
@export var has_starfield: bool = false
@export var has_phase_engine_core: bool = false
@export var has_containment_rings: bool = false
@export var has_cathedral_pillars: bool = false
@export var has_converging_conduits: bool = false


## Ambient Particles
@export var has_ambient_particles: bool = true
@export var particle_amount: int = 16
@export var particle_color: Color = Color(0.3, 0.85, 1.0, 0.4)
@export var particle_direction: Vector2 = Vector2(-1.0, 0.2)
@export var particle_gravity: Vector2 = Vector2(0.0, 0.0)
@export var particle_initial_velocity_min: float = 10.0
@export var particle_initial_velocity_max: float = 30.0
@export var particle_spread: float = 25.0

