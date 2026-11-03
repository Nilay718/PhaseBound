## Central progression and persistent save manager for PhaseBound.
## Autoload singleton — available globally as ProgressionManager.
## Manages save schema versioning, backward-compatible migration, multi-world progression, level results, and unlocks.
extends Node


signal endless_high_score_updated(new_score: int)
signal endless_best_distance_updated(new_distance: int)
signal level_completed(level_id: String, stars: int)
signal progression_updated
signal skin_equipped(skin_id: String)
signal persistence_failed(error_code: int, operation_name: String)

const DEFAULT_SAVE_PATH: String = "user://phasebound_save.cfg"
const SAVE_PATH: String = DEFAULT_SAVE_PATH
var current_save_path: String = DEFAULT_SAVE_PATH
const CURRENT_SAVE_VERSION: int = 4

var save_generation: int = 0
var save_timestamp: int = 0
var is_save_quarantined: bool = false
var is_future_version_blocked: bool = false

## Cosmetic player skins catalog. Defines visual palettes, silhouette accents, and unlock requirements.
const SKIN_CATALOG: Dictionary = {
	"default": {
		"id": "default",
		"name": "Neon Runner",
		"subtitle": "Standard Issue Cybersuit",
		"description": "The original balanced blue/magenta cyberpunk runner tuned for rapid phase transitions.",
		"unlock_description": "Available by default",
		"price": 0,
		"visor_color": Color(1.0, 1.0, 1.0, 0.95),
		"core_color": Color(1.0, 1.0, 1.0, 0.9),
		"legs_color": Color(0.067, 0.082, 0.157, 1.0),
		"accent_color": Color(0.0, 0.83, 1.0, 0.0),
		"accent_points": [],
		"trail_mult": Color(1.0, 1.0, 1.0, 1.0),
		"requires_world": 0,
		"requires_campaign": false,
		"requires_cores": 0
	},
	"reactor": {
		"id": "reactor",
		"name": "Reactor Hazard",
		"subtitle": "Industrial Hazmat Spec",
		"description": "Reinforced plating and radiant amber visors built to withstand core radiation leaks.",
		"unlock_description": "Complete World 2 (Reactor Zone)",
		"price": 1000,
		"visor_color": Color(1.0, 0.55, 0.0, 1.0),
		"core_color": Color(1.0, 0.8, 0.1, 1.0),
		"legs_color": Color(0.24, 0.20, 0.12, 1.0),
		"accent_color": Color(1.0, 0.45, 0.0, 0.9),
		"accent_points": [Vector2(-8, -4), Vector2(8, -4), Vector2(6, 2), Vector2(-6, 2)],
		"trail_mult": Color(1.0, 0.85, 0.4, 1.0),
		"requires_world": 2,
		"requires_campaign": false,
		"requires_cores": 0
	},
	"relic": {
		"id": "relic",
		"name": "Ancient Drifter",
		"subtitle": "Lost Sector Excavation",
		"description": "Recovered subterranean tech retrofitted with weathered golden conduits.",
		"unlock_description": "Complete World 3 (The Lost Sector)",
		"price": 2000,
		"visor_color": Color(0.2, 0.9, 0.65, 1.0),
		"core_color": Color(0.9, 0.8, 0.25, 1.0),
		"legs_color": Color(0.14, 0.22, 0.18, 1.0),
		"accent_color": Color(0.85, 0.72, 0.2, 0.9),
		"accent_points": [Vector2(-5, -22), Vector2(5, -22), Vector2(3, -15), Vector2(-3, -15)],
		"trail_mult": Color(0.6, 1.0, 0.8, 1.0),
		"requires_world": 3,
		"requires_campaign": false,
		"requires_cores": 0
	},
	"void": {
		"id": "void",
		"name": "Void Walker",
		"subtitle": "Dimensional Rift Harness",
		"description": "Infused with cosmic sub-space energy and deep ultraviolet quantum resonators.",
		"unlock_description": "Complete World 4 (Void Dimension)",
		"price": 3500,
		"visor_color": Color(0.85, 0.25, 1.0, 1.0),
		"core_color": Color(0.95, 0.15, 0.85, 1.0),
		"legs_color": Color(0.08, 0.06, 0.14, 1.0),
		"accent_color": Color(0.65, 0.15, 0.95, 0.9),
		"accent_points": [Vector2(-11, -26), Vector2(-6, -21), Vector2(6, -21), Vector2(11, -26), Vector2(8, -19), Vector2(-8, -19)],
		"trail_mult": Color(0.9, 0.5, 1.0, 1.0),
		"requires_world": 4,
		"requires_campaign": false,
		"requires_cores": 0
	},
	"core_master": {
		"id": "core_master",
		"name": "Phase Pilot",
		"subtitle": "Phase Engine Master",
		"description": "The pinnacle of phase synchronization. Forged inside the stabilized Phase Engine.",
		"unlock_description": "Complete the Full Campaign",
		"price": 8000,
		"visor_color": Color(1.0, 0.2, 0.3, 1.0),
		"core_color": Color(1.0, 0.95, 0.4, 1.0),
		"legs_color": Color(0.2, 0.1, 0.14, 1.0),
		"accent_color": Color(1.0, 0.85, 0.2, 0.9),
		"accent_points": [Vector2(-14, -10), Vector2(-8, -15), Vector2(8, -15), Vector2(14, -10), Vector2(11, -5), Vector2(-11, -5)],
		"trail_mult": Color(1.0, 0.6, 0.4, 1.0),
		"requires_world": 0,
		"requires_campaign": true,
		"requires_cores": 0
	},
	"collector": {
		"id": "collector",
		"name": "Prism Operator",
		"subtitle": "Harmonic Resonance Spec",
		"description": "Harnesses harmonic prism refraction gathered from 15 high-energy Phase Cores.",
		"unlock_description": "Collect 15 Phase Cores",
		"price": 5000,
		"visor_color": Color(0.3, 1.0, 0.85, 1.0),
		"core_color": Color(0.5, 0.95, 1.0, 1.0),
		"legs_color": Color(0.12, 0.16, 0.24, 1.0),
		"accent_color": Color(0.4, 0.85, 1.0, 0.9),
		"accent_points": [Vector2(0, -6), Vector2(6, 0), Vector2(0, 6), Vector2(-6, 0)],
		"trail_mult": Color(0.8, 1.0, 0.9, 1.0),
		"requires_world": 0,
		"requires_campaign": false,
		"requires_cores": 15
	}
}

const TOTAL_WORLDS: int = 5
const LEVELS_PER_WORLD: int = 6
const TOTAL_CAMPAIGN_LEVELS: int = 30
const FINAL_LEVEL_ID: String = "w5_l06"

## Canonical sequence of authored Campaign levels (World 1) for backward compatibility with existing tests.
const LEVEL_SEQUENCE: Array[String] = [
	"w1_l01",
	"w1_l02",
	"w1_l03",
	"w1_l04",
	"w1_l05",
	"w1_l06"
]

## Metadata for all 5 canonical campaign worlds.
const WORLD_METADATA: Dictionary = {
	1: {
		"id": 1,
		"name": "Neon City",
		"sector_code": "SECTOR 01",
		"subtitle": "Fractured Cyberpunk Megacity",
		"description": "High-density skyways and conduits running through the fractured Blue and Magenta phase grid.",
		"theme_path": "res://resources/themes/neon_city_theme.tres",
		"world_type": 1, # EnvironmentManager.WorldType.NEON_CITY
		"accent_color": Color(0.0, 0.83, 1.0, 1.0), # Cyan
		"secondary_color": Color(1.0, 0.16, 0.51, 1.0), # Magenta
		"levels": ["w1_l01", "w1_l02", "w1_l03", "w1_l04", "w1_l05", "w1_l06"]
	},
	2: {
		"id": 2,
		"name": "Reactor Zone",
		"sector_code": "SECTOR 02",
		"subtitle": "Industrial Power Complex",
		"description": "Superheated cooling towers, pulsing coolant conduits, and radioactive exhaust chambers feeding the damaged Phase Engine.",
		"theme_path": "res://resources/themes/reactor_zone_theme.tres",
		"world_type": 2, # EnvironmentManager.WorldType.REACTOR_ZONE
		"accent_color": Color(1.0, 0.45, 0.0, 1.0), # Industrial Orange
		"secondary_color": Color(0.1, 0.85, 0.4, 1.0), # Toxic Green
		"levels": ["w2_l01", "w2_l02", "w2_l03", "w2_l04", "w2_l05", "w2_l06"]
	},
	3: {
		"id": 3,
		"name": "The Lost Sector",
		"sector_code": "SECTOR 03",
		"subtitle": "Ruined Underground Perimeter",
		"description": "Subterranean maintenance labyrinths, collapsed infrastructure, and toxic runoff drains abandoned after the initial catastrophe.",
		"theme_path": "res://resources/themes/lost_sector_theme.tres",
		"world_type": 3, # EnvironmentManager.WorldType.THE_LOST_SECTOR
		"accent_color": Color(0.85, 0.7, 0.15, 1.0), # Amber / Gold
		"secondary_color": Color(0.2, 0.75, 0.6, 1.0), # Sludge Teal
		"levels": ["w3_l01", "w3_l02", "w3_l03", "w3_l04", "w3_l05", "w3_l06"]
	},
	4: {
		"id": 4,
		"name": "Void Dimension",
		"sector_code": "SECTOR 04",
		"subtitle": "Sub-Space Reality Rift",
		"description": "A shattered dimensional abyss where physical architecture dissolves into floating crystalline geometric anomalies.",
		"theme_path": "res://resources/themes/void_dimension_theme.tres",
		"world_type": 4, # EnvironmentManager.WorldType.VOID_DIMENSION
		"accent_color": Color(0.85, 0.1, 0.95, 1.0), # Deep Magenta / Violet
		"secondary_color": Color(0.3, 0.4, 1.0, 1.0), # Cosmic Indigo
		"levels": ["w4_l01", "w4_l02", "w4_l03", "w4_l04", "w4_l05", "w4_l06"]
	},
	5: {
		"id": 5,
		"name": "Core Chamber",
		"sector_code": "SECTOR 05",
		"subtitle": "The Phase Engine Sanctum",
		"description": "The epicenter of reality divergence. Massive energy dynamos and catastrophic gravitational instability surrounding the Phase Engine.",
		"theme_path": "res://resources/themes/core_chamber_theme.tres",
		"world_type": 5, # EnvironmentManager.WorldType.CORE_CHAMBER
		"accent_color": Color(1.0, 0.18, 0.25, 1.0), # Crimson Red
		"secondary_color": Color(1.0, 0.85, 0.2, 1.0), # Core Gold
		"levels": ["w5_l01", "w5_l02", "w5_l03", "w5_l04", "w5_l05", "w5_l06"]
	}
}

## Complete registry mapping all 30 canonical campaign level IDs to their standard Resource paths.
## World 1 resources exist on disk and are playable.
## Worlds 2-5 are defined here for stable catalog resolution but remain unauthored until future milestones.
const LEVEL_CATALOG: Dictionary = {
	# World 1: Neon City (Authored)
	"w1_l01": "res://resources/levels/world_1/level_01.tres",
	"w1_l02": "res://resources/levels/world_1/level_02.tres",
	"w1_l03": "res://resources/levels/world_1/level_03.tres",
	"w1_l04": "res://resources/levels/world_1/level_04.tres",
	"w1_l05": "res://resources/levels/world_1/level_05.tres",
	"w1_l06": "res://resources/levels/world_1/level_06.tres",
	# World 2: Reactor Zone (Unauthored)
	"w2_l01": "res://resources/levels/world_2/level_01.tres",
	"w2_l02": "res://resources/levels/world_2/level_02.tres",
	"w2_l03": "res://resources/levels/world_2/level_03.tres",
	"w2_l04": "res://resources/levels/world_2/level_04.tres",
	"w2_l05": "res://resources/levels/world_2/level_05.tres",
	"w2_l06": "res://resources/levels/world_2/level_06.tres",
	# World 3: The Lost Sector (Unauthored)
	"w3_l01": "res://resources/levels/world_3/level_01.tres",
	"w3_l02": "res://resources/levels/world_3/level_02.tres",
	"w3_l03": "res://resources/levels/world_3/level_03.tres",
	"w3_l04": "res://resources/levels/world_3/level_04.tres",
	"w3_l05": "res://resources/levels/world_3/level_05.tres",
	"w3_l06": "res://resources/levels/world_3/level_06.tres",
	# World 4: Void Dimension (Unauthored)
	"w4_l01": "res://resources/levels/world_4/level_01.tres",
	"w4_l02": "res://resources/levels/world_4/level_02.tres",
	"w4_l03": "res://resources/levels/world_4/level_03.tres",
	"w4_l04": "res://resources/levels/world_4/level_04.tres",
	"w4_l05": "res://resources/levels/world_4/level_05.tres",
	"w4_l06": "res://resources/levels/world_4/level_06.tres",
	# World 5: Core Chamber (Unauthored)
	"w5_l01": "res://resources/levels/world_5/level_01.tres",
	"w5_l02": "res://resources/levels/world_5/level_02.tres",
	"w5_l03": "res://resources/levels/world_5/level_03.tres",
	"w5_l04": "res://resources/levels/world_5/level_04.tres",
	"w5_l05": "res://resources/levels/world_5/level_05.tres",
	"w5_l06": "res://resources/levels/world_5/level_06.tres"
}

# Runtime State Cache
var endless_high_score: int = 0
var endless_best_distance: int = 0
var endless_highest_cycle: int = 1
var unlocked_worlds: Array = [1]
var unlocked_levels: Array = ["w1_l01"]
var level_records: Dictionary = {} # level_id -> { "completed": bool, "stars": int, "best_time": float, "objectives": Array }
var campaign_energy_shards: int = 0
var endless_energy_shards: int = 0
var legacy_energy_shards: int = 0
var lifetime_energy_shards: int = 0

var energy_shards: int:
	get:
		return endless_energy_shards
	set(val):
		endless_energy_shards = val

var phase_cores: int = 0
var collected_phase_cores: Array = []
var unlocked_skins: Array = ["default"]
var equipped_skin: String = "default"
var equipped_trail: String = "default"
var cinematic_viewed: bool = false


## Sets a temporary custom save file path (used exclusively for isolated automated testing).
func set_custom_save_path(path: String) -> void:
	current_save_path = path


## Resets save file path back to canonical user:// location.
func reset_save_path() -> void:
	current_save_path = DEFAULT_SAVE_PATH


## =============================================================================
## DEVELOPMENT / TESTING BYPASS CONFIGURATION (MILESTONE F3)
## =============================================================================
## Master switch for temporary development testing unlock mode.
## When true AND running in a debug build (OS.is_debug_build()), all 5 worlds
## and all 30 campaign levels can be directly selected and launched for manual testing.
##
## TO DISABLE FOR FINAL RELEASE:
## Set DEV_DEFAULT_UNLOCK_ALL to false below.
## Note: As an automated fail-safe, release exports (OS.is_debug_build() == false)
## ALWAYS force this bypass to false regardless of this setting.
const DEV_DEFAULT_UNLOCK_ALL: bool = false

## Runtime property controlling dev testing unlock bypass.
var dev_unlock_all_worlds: bool = DEV_DEFAULT_UNLOCK_ALL

## Runtime property controlling developer testing mode (dev test mode).
var dev_test_mode: bool = DEV_DEFAULT_UNLOCK_ALL


## Returns true if the development testing bypass is actively overriding unlock state.
func is_dev_all_unlocked() -> bool:
	if not OS.is_debug_build():
		return false
	return dev_test_mode or dev_unlock_all_worlds


## Returns true if Developer Test Mode is actively overriding unlock state in a debug build.
func is_dev_test_mode() -> bool:
	return is_dev_all_unlocked()


## Enables or disables Developer Test Mode at runtime in debug builds.
func set_dev_test_mode(enabled: bool) -> void:
	dev_test_mode = enabled and OS.is_debug_build()
	dev_unlock_all_worlds = dev_test_mode
	progression_updated.emit()


## Convenience method to enable Developer Test Mode.
func enable_dev_test_mode() -> void:
	set_dev_test_mode(true)


## Convenience method to disable Developer Test Mode.
func disable_dev_test_mode() -> void:
	set_dev_test_mode(false)


## Toggles Developer Test Mode and returns the new active state.
func toggle_dev_test_mode() -> bool:
	set_dev_test_mode(!is_dev_test_mode())
	return is_dev_test_mode()


## Enables or disables the development testing bypass at runtime.
func set_dev_unlock_all_worlds(enabled: bool) -> void:
	set_dev_test_mode(enabled)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	dev_unlock_all_worlds = false
	dev_test_mode = false
	if OS.is_debug_build():
		# Allow CLI override: e.g. --unlock-all, --dev-test, --test-mode, --normal-progression, --test-sandbox, --save-path=<path>
		for arg in OS.get_cmdline_args():
			if arg == "--unlock-all" or arg == "--dev-test" or arg == "--test-mode":
				dev_test_mode = true
				dev_unlock_all_worlds = true
			elif arg == "--normal-progression":
				dev_test_mode = false
				dev_unlock_all_worlds = false
			elif arg == "--test-sandbox":
				current_save_path = "user://test_sandbox/sandbox_save.cfg"
			elif arg.begins_with("--save-path="):
				current_save_path = arg.substr("--save-path=".length())
	else:
		dev_unlock_all_worlds = false
		dev_test_mode = false

	load_data()


## Validates a loaded ConfigFile against schema rules.
func _validate_save_config(config: ConfigFile) -> Dictionary:
	if config == null:
		return {"valid": false, "error": "null_config"}

	var sections := config.get_sections()
	if sections.is_empty():
		return {"valid": false, "error": "empty_config"}

	var save_version: int = config.get_value("meta", "save_version", 1)
	if save_version > CURRENT_SAVE_VERSION:
		is_future_version_blocked = true
		return {
			"valid": false,
			"error": "future_version",
			"version": save_version,
			"generation": config.get_value("meta", "save_generation", 0),
			"timestamp": config.get_value("meta", "save_timestamp", 0)
		}

	if save_version == 1:
		if not config.has_section("records") and not config.has_section_key("records", "high_score"):
			return {"valid": false, "error": "v1_missing_records", "version": save_version}
	elif save_version in [2, 3]:
		if not config.has_section("progression") and not config.has_section("records"):
			return {"valid": false, "error": "legacy_missing_sections", "version": save_version}
	elif save_version == 4:
		if not config.has_section("progression"):
			return {"valid": false, "error": "v4_missing_progression", "version": save_version}
		var worlds = config.get_value("progression", "unlocked_worlds", null)
		var levels = config.get_value("progression", "unlocked_levels", null)
		if not (worlds is Array) or not (levels is Array):
			return {"valid": false, "error": "v4_invalid_progression_arrays", "version": save_version}

	var gen: int = config.get_value("meta", "save_generation", 0)
	var ts: int = config.get_value("meta", "save_timestamp", 0)
	return {
		"valid": true,
		"version": save_version,
		"generation": gen,
		"timestamp": ts
	}


## Probes a single save file candidate path and validates its structure.
func _probe_candidate(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"exists": false, "valid": false, "path": path}

	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	if err != OK:
		return {"exists": true, "valid": false, "error": "load_error_%d" % err, "path": path}

	var res := _validate_save_config(cfg)
	res["exists"] = true
	res["path"] = path
	res["config"] = cfg
	return res


## Performs an atomic, failure-safe file replacement with .tmp staging, .bak sync, and .old rollback.
func _write_config_atomic(config: ConfigFile, target_path: String) -> Error:
	if is_future_version_blocked:
		push_error("ProgressionManager: Atomic write aborted - future save version active.")
		return ERR_UNAUTHORIZED

	var base_dir := target_path.get_base_dir()
	if not DirAccess.dir_exists_absolute(base_dir):
		var mkdir_err := DirAccess.make_dir_recursive_absolute(base_dir)
		if mkdir_err != OK:
			return mkdir_err

	var target_tmp := target_path + ".tmp"
	var target_bak := target_path + ".bak"
	var target_old := target_path + ".old"

	# Step 1: Write to staging file .tmp and validate
	var save_err := config.save(target_tmp)
	if save_err != OK:
		return save_err

	var verify_tmp := ConfigFile.new()
	if verify_tmp.load(target_tmp) != OK or not _validate_save_config(verify_tmp).get("valid", false):
		if FileAccess.file_exists(target_tmp):
			DirAccess.remove_absolute(target_tmp)
		return ERR_FILE_CORRUPT

	# Step 2: If primary exists and is valid, sync .bak
	if FileAccess.file_exists(target_path):
		var cur_cfg := ConfigFile.new()
		if cur_cfg.load(target_path) == OK and _validate_save_config(cur_cfg).get("valid", false):
			cur_cfg.save(target_bak)

		# Step 3: Rename primary to .old (satisfying Win32 destination constraints)
		if FileAccess.file_exists(target_old):
			DirAccess.remove_absolute(target_old)
		var ren_old_err := DirAccess.rename_absolute(target_path, target_old)
		if ren_old_err != OK:
			if FileAccess.file_exists(target_tmp):
				DirAccess.remove_absolute(target_tmp)
			return ren_old_err

	# Step 4: Promote staging .tmp to primary
	var prom_err := DirAccess.rename_absolute(target_tmp, target_path)
	if prom_err != OK:
		# Rollback from .old
		if FileAccess.file_exists(target_old):
			DirAccess.rename_absolute(target_old, target_path)
		if FileAccess.file_exists(target_tmp):
			DirAccess.remove_absolute(target_tmp)
		return prom_err

	# Step 5: Post-write validation of promoted primary
	var verify_target := ConfigFile.new()
	if verify_target.load(target_path) != OK or not _validate_save_config(verify_target).get("valid", false):
		# Target is corrupt! Roll back from .old
		DirAccess.remove_absolute(target_path)
		if FileAccess.file_exists(target_old):
			DirAccess.rename_absolute(target_old, target_path)
		return ERR_FILE_CORRUPT

	# Step 6: Success - clean up .old
	if FileAccess.file_exists(target_old):
		DirAccess.remove_absolute(target_old)

	return OK


## Loads save data using deterministic candidate evaluation, quarantine, and schema migration.
func load_data(custom_path: String = "") -> void:
	var base_path := custom_path if not custom_path.is_empty() else current_save_path

	var candidate_specs = [
		{"role": "primary", "priority": 4, "path": base_path},
		{"role": "old",     "priority": 3, "path": base_path + ".old"},
		{"role": "tmp",     "priority": 2, "path": base_path + ".tmp"},
		{"role": "bak",     "priority": 1, "path": base_path + ".bak"}
	]

	var probed: Array = []
	for spec in candidate_specs:
		var info = _probe_candidate(spec["path"])
		info["role"] = spec["role"]
		info["priority"] = spec["priority"]
		probed.append(info)

	# Check for future versions in any existing candidates
	for p in probed:
		if p.get("exists", false) and p.get("error", "") == "future_version":
			is_future_version_blocked = true
			push_error("ProgressionManager: Candidate '%s' has unsupported future version (%d). Persistence blocked." % [p["path"], p.get("version", 0)])
			return

	# Collect valid candidates
	var valid_candidates: Array = []
	for p in probed:
		if p.get("exists", false) and p.get("valid", false):
			valid_candidates.append(p)

	if valid_candidates.is_empty():
		var had_existing_file: bool = false
		for p in probed:
			if p.get("exists", false):
				had_existing_file = true
				break

		if not had_existing_file:
			# Clean first boot
			_set_defaults()
			save_generation = 1
			save_timestamp = int(Time.get_unix_time_from_system())
			save_data(base_path)
			return

		# Existing file(s) were corrupt - quarantine
		for p in probed:
			if p.get("exists", false):
				var corrupt_path: String = p["path"]
				var q_path: String = corrupt_path + ".corrupt." + str(Time.get_unix_time_from_system())
				DirAccess.rename_absolute(corrupt_path, q_path)
				push_warning("ProgressionManager: Quarantined corrupt save candidate '%s' to '%s'" % [corrupt_path, q_path])

		is_save_quarantined = true
		_set_defaults()
		save_generation = 1
		save_timestamp = int(Time.get_unix_time_from_system())
		save_data(base_path)
		return

	# Select best candidate by generation, timestamp, and role priority
	var winner = valid_candidates[0]
	for i in range(1, valid_candidates.size()):
		var cand = valid_candidates[i]
		var c_gen: int = cand.get("generation", 0)
		var w_gen: int = winner.get("generation", 0)
		if c_gen > w_gen:
			winner = cand
		elif c_gen == w_gen:
			var c_ts: int = cand.get("timestamp", 0)
			var w_ts: int = winner.get("timestamp", 0)
			if c_ts > w_ts:
				winner = cand
			elif c_ts == w_ts:
				if cand.get("priority", 0) > winner.get("priority", 0):
					winner = cand

	# If winner is not primary, quarantine any corrupt primary and promote winner
	if winner.get("role", "") != "primary":
		if FileAccess.file_exists(base_path):
			var cur_probe := _probe_candidate(base_path)
			if not cur_probe.get("valid", false):
				var q_path: String = base_path + ".corrupt." + str(Time.get_unix_time_from_system())
				DirAccess.rename_absolute(base_path, q_path)
				is_save_quarantined = true
				push_warning("ProgressionManager: Quarantined corrupt primary save to '%s'" % q_path)

		# Promote winner to primary
		_write_config_atomic(winner["config"], base_path)

	# Clean up leftover .tmp or .old that were not the winning candidate
	if winner.get("path", "") != base_path + ".tmp" and FileAccess.file_exists(base_path + ".tmp"):
		DirAccess.remove_absolute(base_path + ".tmp")
	if winner.get("path", "") != base_path + ".old" and FileAccess.file_exists(base_path + ".old"):
		DirAccess.remove_absolute(base_path + ".old")

	# Migrate if older schema
	var winner_config: ConfigFile = winner["config"]
	var save_version: int = winner_config.get_value("meta", "save_version", 1)
	if save_version == 1:
		_migrate_v1_to_v2(winner_config, base_path)
		save_version = 2
	if save_version == 2:
		_migrate_v2_to_v3(winner_config, base_path)
		save_version = 3
	if save_version == 3:
		_migrate_v3_to_v4(winner_config, base_path)
		return

	_apply_v4_config(winner_config, base_path)


## Applies a validated v4 configuration dictionary into runtime cache.
func _apply_v4_config(config: ConfigFile, path_to_load: String) -> void:
	endless_high_score = config.get_value("records", "endless_high_score", config.get_value("records", "high_score", 0))
	endless_best_distance = int(config.get_value("records", "endless_best_distance", config.get_value("records", "best_distance", 0)))
	endless_highest_cycle = config.get_value("records", "endless_highest_cycle", 1)

	var raw_worlds = config.get_value("progression", "unlocked_worlds", [1])
	if raw_worlds is Array and not raw_worlds.is_empty():
		unlocked_worlds = raw_worlds
	else:
		unlocked_worlds = [1]

	var raw_levels = config.get_value("progression", "unlocked_levels", ["w1_l01"])
	if raw_levels is Array and not raw_levels.is_empty():
		unlocked_levels = raw_levels
	else:
		unlocked_levels = ["w1_l01"]

	if not unlocked_worlds.has(1):
		unlocked_worlds.push_front(1)
	if not unlocked_levels.has("w1_l01"):
		unlocked_levels.push_front("w1_l01")

	for w in unlocked_worlds:
		var w_first := "w%d_l01" % int(w)
		if not unlocked_levels.has(w_first):
			unlocked_levels.append(w_first)

	campaign_energy_shards = config.get_value("progression", "campaign_energy_shards", 0)
	endless_energy_shards = config.get_value("progression", "endless_energy_shards", 0)
	legacy_energy_shards = config.get_value("progression", "legacy_energy_shards", 0)
	var saved_lifetime: int = config.get_value("progression", "lifetime_energy_shards", 0)
	lifetime_energy_shards = maxi(saved_lifetime, maxi(campaign_energy_shards + endless_energy_shards, legacy_energy_shards))

	phase_cores = config.get_value("progression", "phase_cores", 0)
	collected_phase_cores = config.get_value("progression", "collected_phase_cores", [])

	var raw_unlocked_skins = config.get_value("progression", "unlocked_skins", ["default"])
	if raw_unlocked_skins is Array:
		unlocked_skins = raw_unlocked_skins
	else:
		unlocked_skins = ["default"]
	if not unlocked_skins.has("default"):
		unlocked_skins.push_front("default")

	var raw_records = config.get_value("levels", "records", {})
	if raw_records is Dictionary:
		level_records = raw_records
	else:
		level_records = {}

	var loaded_skin: String = config.get_value("progression", "equipped_skin", "default")
	if is_skin_unlocked(loaded_skin):
		equipped_skin = loaded_skin
	else:
		equipped_skin = "default"
		save_data(path_to_load)

	equipped_trail = config.get_value("progression", "equipped_trail", "default")
	cinematic_viewed = config.get_value("progression", "cinematic_viewed", false)

	save_generation = config.get_value("meta", "save_generation", 1)
	if save_generation <= 0:
		save_generation = 1
	save_timestamp = config.get_value("meta", "save_timestamp", 0)
	if save_timestamp <= 0:
		save_timestamp = int(Time.get_unix_time_from_system())

	var bgm_vol: float = config.get_value("audio", "bgm_volume", 0.8)
	var sfx_vol: float = config.get_value("audio", "sfx_volume", 0.9)
	if AudioManager:
		AudioManager.set_bgm_volume(bgm_vol)
		AudioManager.set_sfx_volume(sfx_vol)


## Migrates legacy v1 save files without losing high score or audio settings.
func _migrate_v1_to_v2(config: ConfigFile, target_path: String = "") -> void:
	var path_to_save := target_path if not target_path.is_empty() else current_save_path
	var legacy_score: int = config.get_value("records", "high_score", 0)
	endless_high_score = legacy_score
	endless_best_distance = int(config.get_value("records", "endless_best_distance", config.get_value("records", "best_distance", 0)))

	var bgm_vol: float = config.get_value("audio", "bgm_volume", 0.8)
	var sfx_vol: float = config.get_value("audio", "sfx_volume", 0.9)

	_set_defaults()
	endless_high_score = legacy_score

	if AudioManager:
		AudioManager.set_bgm_volume(bgm_vol)
		AudioManager.set_sfx_volume(sfx_vol)

	save_generation = 1
	save_timestamp = int(Time.get_unix_time_from_system())
	save_data(path_to_save)


## Migrates schema v2 to v3: initializes lifetime_energy_shards from spendable shards,
## sets up persistent unlocked_skins array preserving earned milestone skins.
func _migrate_v2_to_v3(config: ConfigFile, target_path: String = "") -> void:
	var path_to_save := target_path if not target_path.is_empty() else current_save_path

	endless_high_score = config.get_value("records", "endless_high_score", config.get_value("records", "high_score", 0))
	endless_best_distance = int(config.get_value("records", "endless_best_distance", config.get_value("records", "best_distance", 0)))

	var raw_worlds = config.get_value("progression", "unlocked_worlds", [1])
	if raw_worlds is Array and not raw_worlds.is_empty():
		unlocked_worlds = raw_worlds
	else:
		unlocked_worlds = [1]

	var raw_levels = config.get_value("progression", "unlocked_levels", ["w1_l01"])
	if raw_levels is Array and not raw_levels.is_empty():
		unlocked_levels = raw_levels
	else:
		unlocked_levels = ["w1_l01"]

	if not unlocked_worlds.has(1):
		unlocked_worlds.push_front(1)
	if not unlocked_levels.has("w1_l01"):
		unlocked_levels.push_front("w1_l01")

	for w in unlocked_worlds:
		var w_first := "w%d_l01" % int(w)
		if not unlocked_levels.has(w_first):
			unlocked_levels.append(w_first)

	var legacy_raw: int = config.get_value("progression", "energy_shards", 0)
	legacy_energy_shards = config.get_value("progression", "legacy_energy_shards", legacy_raw)
	endless_energy_shards = config.get_value("progression", "endless_energy_shards", legacy_raw)
	campaign_energy_shards = config.get_value("progression", "campaign_energy_shards", 0)

	var saved_lifetime: int = config.get_value("progression", "lifetime_energy_shards", legacy_raw)
	lifetime_energy_shards = maxi(legacy_raw, saved_lifetime)

	phase_cores = config.get_value("progression", "phase_cores", 0)
	collected_phase_cores = config.get_value("progression", "collected_phase_cores", [])

	var raw_records = config.get_value("levels", "records", {})
	if raw_records is Dictionary:
		level_records = raw_records
	else:
		level_records = {}

	unlocked_skins = ["default"]
	var raw_unlocked = config.get_value("progression", "unlocked_skins", [])
	if raw_unlocked is Array:
		for s in raw_unlocked:
			if s is String and not unlocked_skins.has(s) and SKIN_CATALOG.has(s):
				unlocked_skins.append(s)

	var loaded_skin: String = config.get_value("progression", "equipped_skin", "default")
	if is_skin_unlocked(loaded_skin):
		equipped_skin = loaded_skin
	else:
		equipped_skin = "default"

	equipped_trail = config.get_value("progression", "equipped_trail", "default")
	cinematic_viewed = config.get_value("progression", "cinematic_viewed", false)

	var bgm_vol: float = config.get_value("audio", "bgm_volume", 0.8)
	var sfx_vol: float = config.get_value("audio", "sfx_volume", 0.9)
	if AudioManager:
		AudioManager.set_bgm_volume(bgm_vol)
		AudioManager.set_sfx_volume(sfx_vol)

	save_generation = 1
	save_timestamp = int(Time.get_unix_time_from_system())
	save_data(path_to_save)


## Migrates schema v3 to v4: separates Campaign and Endless shard balances.
## Non-destructively preserves the unallocated legacy balance into legacy_energy_shards.
func _migrate_v3_to_v4(config: ConfigFile, target_path: String = "") -> void:
	var path_to_save := target_path if not target_path.is_empty() else current_save_path

	endless_high_score = config.get_value("records", "endless_high_score", config.get_value("records", "high_score", 0))
	endless_best_distance = int(config.get_value("records", "endless_best_distance", config.get_value("records", "best_distance", 0)))

	var raw_worlds = config.get_value("progression", "unlocked_worlds", [1])
	unlocked_worlds = raw_worlds if (raw_worlds is Array and not raw_worlds.is_empty()) else [1]
	if not unlocked_worlds.has(1):
		unlocked_worlds.push_front(1)

	var raw_levels = config.get_value("progression", "unlocked_levels", ["w1_l01"])
	unlocked_levels = raw_levels if (raw_levels is Array and not raw_levels.is_empty()) else ["w1_l01"]
	if not unlocked_levels.has("w1_l01"):
		unlocked_levels.push_front("w1_l01")

	for w in unlocked_worlds:
		var w_first := "w%d_l01" % int(w)
		if not unlocked_levels.has(w_first):
			unlocked_levels.append(w_first)

	var legacy_raw: int = config.get_value("progression", "energy_shards", 0)
	legacy_energy_shards = config.get_value("progression", "legacy_energy_shards", legacy_raw)
	endless_energy_shards = config.get_value("progression", "endless_energy_shards", legacy_raw)
	campaign_energy_shards = config.get_value("progression", "campaign_energy_shards", 0)

	var saved_lifetime: int = config.get_value("progression", "lifetime_energy_shards", legacy_raw)
	lifetime_energy_shards = maxi(saved_lifetime, maxi(campaign_energy_shards + endless_energy_shards, legacy_raw))

	phase_cores = config.get_value("progression", "phase_cores", 0)
	collected_phase_cores = config.get_value("progression", "collected_phase_cores", [])

	var raw_records = config.get_value("levels", "records", {})
	level_records = raw_records if raw_records is Dictionary else {}

	unlocked_skins = ["default"]
	var raw_unlocked = config.get_value("progression", "unlocked_skins", [])
	if raw_unlocked is Array:
		for s in raw_unlocked:
			if s is String and not unlocked_skins.has(s) and SKIN_CATALOG.has(s):
				unlocked_skins.append(s)

	var loaded_skin: String = config.get_value("progression", "equipped_skin", "default")
	equipped_skin = loaded_skin if is_skin_unlocked(loaded_skin) else "default"

	equipped_trail = config.get_value("progression", "equipped_trail", "default")
	cinematic_viewed = config.get_value("progression", "cinematic_viewed", false)

	var bgm_vol: float = config.get_value("audio", "bgm_volume", 0.8)
	var sfx_vol: float = config.get_value("audio", "sfx_volume", 0.9)
	if AudioManager:
		AudioManager.set_bgm_volume(bgm_vol)
		AudioManager.set_sfx_volume(sfx_vol)

	save_generation = 1
	save_timestamp = int(Time.get_unix_time_from_system())
	save_data(path_to_save)


func _set_defaults() -> void:
	dev_unlock_all_worlds = false
	dev_test_mode = false
	endless_high_score = 0
	endless_best_distance = 0
	endless_highest_cycle = 1
	unlocked_worlds = [1]
	unlocked_levels = ["w1_l01"]
	level_records = {}
	campaign_energy_shards = 0
	endless_energy_shards = 0
	legacy_energy_shards = 0
	lifetime_energy_shards = 0
	phase_cores = 0
	collected_phase_cores = []
	unlocked_skins = ["default"]
	equipped_skin = "default"
	equipped_trail = "default"
	cinematic_viewed = false


## Resets all progression, records, currency, and skins while strictly preserving audio volumes.
func reset_all_progress() -> Error:
	dev_unlock_all_worlds = false
	dev_test_mode = false
	var bgm_vol: float = 0.8
	var sfx_vol: float = 0.9
	if AudioManager:
		bgm_vol = AudioManager.bgm_volume
		sfx_vol = AudioManager.sfx_volume
	else:
		var cfg := ConfigFile.new()
		if cfg.load(current_save_path) == OK:
			bgm_vol = cfg.get_value("audio", "bgm_volume", 0.8)
			sfx_vol = cfg.get_value("audio", "sfx_volume", 0.9)

	_set_defaults()

	if AudioManager:
		AudioManager.set_bgm_volume(bgm_vol)
		AudioManager.set_sfx_volume(sfx_vol)

	var err := save_data()
	return err


## Saves all progression, high scores, and audio settings to disk atomically.
## Emits progression_updated exactly once on success, or persistence_failed on failure.
func save_data(custom_path: String = "") -> Error:
	if is_future_version_blocked:
		push_error("ProgressionManager: Persistence blocked - future save version detected.")
		return ERR_UNAUTHORIZED

	var path_to_save := custom_path if not custom_path.is_empty() else current_save_path
	var config := ConfigFile.new()

	var next_gen := save_generation + 1
	var next_ts := int(Time.get_unix_time_from_system())

	config.set_value("meta", "save_version", CURRENT_SAVE_VERSION)
	config.set_value("meta", "save_generation", next_gen)
	config.set_value("meta", "save_timestamp", next_ts)

	# Records
	config.set_value("records", "endless_high_score", endless_high_score)
	config.set_value("records", "high_score", endless_high_score)
	config.set_value("records", "endless_best_distance", endless_best_distance)
	config.set_value("records", "best_distance", endless_best_distance)
	config.set_value("records", "endless_highest_cycle", endless_highest_cycle)

	# Progression
	config.set_value("progression", "unlocked_worlds", unlocked_worlds)
	config.set_value("progression", "unlocked_levels", unlocked_levels)
	config.set_value("progression", "campaign_energy_shards", campaign_energy_shards)
	config.set_value("progression", "endless_energy_shards", endless_energy_shards)
	config.set_value("progression", "legacy_energy_shards", legacy_energy_shards)
	config.set_value("progression", "energy_shards", endless_energy_shards)
	config.set_value("progression", "lifetime_energy_shards", lifetime_energy_shards)
	config.set_value("progression", "phase_cores", phase_cores)
	config.set_value("progression", "collected_phase_cores", collected_phase_cores)
	config.set_value("progression", "unlocked_skins", unlocked_skins)
	config.set_value("progression", "equipped_skin", equipped_skin)
	config.set_value("progression", "equipped_trail", equipped_trail)
	config.set_value("progression", "cinematic_viewed", cinematic_viewed)

	# Level records
	config.set_value("levels", "records", level_records)

	# Audio
	if AudioManager:
		config.set_value("audio", "bgm_volume", AudioManager.bgm_volume)
		config.set_value("audio", "sfx_volume", AudioManager.sfx_volume)

	var err := _write_config_atomic(config, path_to_save)
	if err == OK:
		save_generation = next_gen
		save_timestamp = next_ts
		progression_updated.emit()
		return OK
	else:
		push_warning("Failed to save PhaseBound persistent data: %d" % err)
		persistence_failed.emit(err, "save_data")
		return err


func record_endless_score(new_score: int) -> bool:
	if new_score > endless_high_score:
		endless_high_score = new_score
		save_data()
		endless_high_score_updated.emit(endless_high_score)
		return true
	return false


## Records a new best distance for Endless Mode if higher than current record.
func record_endless_distance(new_distance: int, save_to_disk: bool = true) -> bool:
	if new_distance > endless_best_distance:
		endless_best_distance = new_distance
		if save_to_disk:
			save_data()
		endless_best_distance_updated.emit(endless_best_distance)
		return true
	return false


## Returns all-time best distance in meters achieved in Endless Mode.
func get_endless_best_distance() -> int:
	return endless_best_distance


## Records the highest cycle achieved in Endless Mode. Returns true if a new highest cycle was reached.
func record_endless_cycle(cycle: int, save_to_disk: bool = true) -> bool:
	if cycle > endless_highest_cycle:
		endless_highest_cycle = cycle
		if save_to_disk:
			save_data()
		return true
	return false


## Returns the highest cycle achieved in Endless Mode.
func get_endless_highest_cycle() -> int:
	return endless_highest_cycle


## Records or updates completion of a campaign level with strictly monotonic best results.
func record_level_completion(level_id: String, stars: int, time: float, completed_obj_ids: Array) -> void:
	# In Developer Test Mode: Do NOT pollute live save or modify persistent progression.
	if is_dev_test_mode():
		level_completed.emit(level_id, stars)
		return

	var existing: Dictionary = level_records.get(level_id, {
		"completed": false,
		"stars": 0,
		"best_time": 0.0,
		"objectives": []
	})

	var is_improved: bool = false

	if not existing.get("completed", false):
		existing["completed"] = true
		is_improved = true

	# Monotonic stars: higher rating replaces lower; lower never replaces higher
	var current_stars: int = int(existing.get("stars", 0))
	if stars > current_stars:
		existing["stars"] = stars
		is_improved = true
	else:
		existing["stars"] = current_stars

	# Monotonic best time: faster time replaces slower; slower never replaces faster
	var current_time: float = float(existing.get("best_time", 0.0))
	if time > 0.0:
		if current_time <= 0.0 or time < current_time:
			existing["best_time"] = time
			is_improved = true
		else:
			existing["best_time"] = current_time

	# Merge newly completed objectives
	var current_objs: Array = existing.get("objectives", [])
	for obj_id in completed_obj_ids:
		if not current_objs.has(obj_id):
			current_objs.append(obj_id)
			is_improved = true
	existing["objectives"] = current_objs

	level_records[level_id] = existing

	# Automatically unlock next level in sequence if applicable
	_unlock_next_level(level_id)

	save_data()
	level_completed.emit(level_id, stars)


## Unlocks the immediate successor level or the next world.
func _unlock_next_level(current_id: String) -> void:
	var w := get_world_id_from_level_id(current_id)
	var l := get_level_num_from_level_id(current_id)
	if w <= 0 or l <= 0:
		return

	if l < LEVELS_PER_WORLD:
		# Next level in the same world
		var next_id := "w%d_l%02d" % [w, l + 1]
		unlock_level(next_id)
	elif l == LEVELS_PER_WORLD and w < TOTAL_WORLDS:
		# Completed final level of world W: unlock next world W+1 and its Level 1
		unlock_world(w + 1)


## Unlocks a world by ID and guarantees its Level 1 is available.
func unlock_world(world_id: int) -> void:
	if world_id < 1 or world_id > TOTAL_WORLDS:
		return

	var changed: bool = false
	if not unlocked_worlds.has(world_id):
		unlocked_worlds.append(world_id)
		changed = true

	var first_level := "w%d_l01" % world_id
	if not unlocked_levels.has(first_level):
		unlocked_levels.append(first_level)
		changed = true

	if changed:
		save_data()


## Returns true if the world is unlocked. World 1 is always unlocked.
func is_world_unlocked(world_id: int) -> bool:
	if world_id == 1:
		return true
	if is_dev_all_unlocked() and world_id >= 1 and world_id <= TOTAL_WORLDS:
		return true
	return unlocked_worlds.has(world_id)


## Unlocks a level by ID and persists changes if its parent world is unlocked.
func unlock_level(level_id: String) -> void:
	var w := get_world_id_from_level_id(level_id)
	if w > 0 and not is_world_unlocked(w):
		# Cannot unlock a level whose parent world is locked
		return

	if not unlocked_levels.has(level_id):
		unlocked_levels.append(level_id)
		save_data()


## Returns true if the level is unlocked. World 1 Level 1 is always unlocked.
## For any unlocked world, Level 1 is also unlocked.
func is_level_unlocked(level_id: String) -> bool:
	if level_id == "w1_l01":
		return true

	if is_dev_all_unlocked() and LEVEL_CATALOG.has(level_id):
		return true

	var w := get_world_id_from_level_id(level_id)
	var l := get_level_num_from_level_id(level_id)
	if w > 0:
		if not is_world_unlocked(w):
			return false
		if l == 1 and is_world_unlocked(w):
			return true

	return unlocked_levels.has(level_id)


## Checks if the level's underlying .tres resource file physically exists on disk.
func has_level_resource(level_id: String) -> bool:
	if not LEVEL_CATALOG.has(level_id):
		return false
	return ResourceLoader.exists(LEVEL_CATALOG[level_id])


## Returns true if the player is permitted to launch this level (unlocked and resource exists on disk).
func can_play_level(level_id: String) -> bool:
	if not is_level_unlocked(level_id):
		return false
	return has_level_resource(level_id)


## Safely retrieves, loads, and validates a LevelData resource.
## Returns null and logs descriptive warnings if missing, corrupted, or invalid.
func get_level_data(level_id: String) -> LevelData:
	if not LEVEL_CATALOG.has(level_id):
		push_warning("ProgressionManager: Level ID '%s' not found in catalog." % level_id)
		return null

	var path: String = LEVEL_CATALOG[level_id]
	if not ResourceLoader.exists(path):
		push_warning("ProgressionManager: Level resource not found at path: %s" % path)
		return null

	var res := load(path)
	if not (res is LevelData):
		push_error("ProgressionManager: Resource at path '%s' is not of type LevelData." % path)
		return null

	var level_data: LevelData = res as LevelData

	# Structural integrity validation
	if level_data.target_distance <= 0.0:
		push_error("ProgressionManager: LevelData '%s' has non-positive target distance." % level_id)
		return null
	if level_data.max_speed < level_data.base_speed:
		push_error("ProgressionManager: LevelData '%s' max_speed is less than base_speed." % level_id)
		return null
	if level_data.objectives.is_empty():
		push_error("ProgressionManager: LevelData '%s' has empty objectives list." % level_id)
		return null

	return level_data


## Safely retrieves LevelData by zero-based sequence index within LEVEL_SEQUENCE (World 1).
func get_level_data_by_index(index: int) -> LevelData:
	if index < 0 or index >= LEVEL_SEQUENCE.size():
		push_warning("ProgressionManager: Invalid level index %d (valid range: 0..%d)." % [index, LEVEL_SEQUENCE.size() - 1])
		return null
	return get_level_data(LEVEL_SEQUENCE[index])


## Returns level ID at specified sequence index, or empty string if out of bounds.
func get_level_id_by_index(index: int) -> String:
	if index < 0 or index >= LEVEL_SEQUENCE.size():
		return ""
	return LEVEL_SEQUENCE[index]


## Returns sequence index of level ID in LEVEL_SEQUENCE, or -1 if not found.
func get_level_index(level_id: String) -> int:
	return LEVEL_SEQUENCE.find(level_id)


## Returns total number of registered World 1 Campaign levels (preserves existing test expectation of 6).
func get_level_count() -> int:
	return LEVEL_SEQUENCE.size()


## Safely prepares GameManager for launching a level.
## Rejects locked, unauthored, or invalid levels to prevent bypassing UI.
func launch_level(level_id: String) -> bool:
	if not can_play_level(level_id):
		push_warning("ProgressionManager: Cannot launch locked or unknown level: %s" % level_id)
		return false

	var level_data: LevelData = get_level_data(level_id)
	if level_data == null:
		push_error("ProgressionManager: Aborting launch due to invalid LevelData for: %s" % level_id)
		return false

	GameManager.current_mode = GameManager.GameMode.CAMPAIGN
	GameManager.current_level_data = level_data
	return true


## Returns best stars earned on a level, or 0 if not completed.
func get_level_stars(level_id: String) -> int:
	if level_records.has(level_id):
		return int(level_records[level_id].get("stars", 0))
	return 0


## Returns complete record dictionary for a level.
func get_level_record(level_id: String) -> Dictionary:
	return level_records.get(level_id, {
		"completed": false,
		"stars": 0,
		"best_time": 0.0,
		"objectives": []
	})


## Returns total stars earned across all Campaign levels.
func get_total_stars() -> int:
	var total: int = 0
	for id in level_records:
		total += int(level_records[id].get("stars", 0))
	return total


## Returns maximum possible stars for World 1 (preserves existing test expectation of 18).
func get_max_campaign_stars() -> int:
	return LEVEL_SEQUENCE.size() * 3


# ==============================================================================
# MULTI-WORLD CAMPAIGN ARCHITECTURE (MILESTONE 6.1)
# ==============================================================================

## Returns total number of canonical worlds (5).
func get_world_count() -> int:
	return TOTAL_WORLDS


## Returns array of canonical world IDs [1, 2, 3, 4, 5].
func get_world_ids() -> Array[int]:
	return [1, 2, 3, 4, 5]


## Returns metadata dictionary for the specified world ID, or empty dictionary if invalid.
func get_world_metadata(world_id: int) -> Dictionary:
	return WORLD_METADATA.get(world_id, {})


## Returns list of 6 stable level IDs for a given world ID.
func get_levels_for_world(world_id: int) -> Array[String]:
	var meta: Dictionary = WORLD_METADATA.get(world_id, {})
	var lvls: Array = meta.get("levels", [])
	var res: Array[String] = []
	for lvl in lvls:
		res.append(str(lvl))
	return res


## Returns total stars earned within a specific world.
func get_world_stars(world_id: int) -> int:
	var stars: int = 0
	for lvl_id in get_levels_for_world(world_id):
		if level_records.has(lvl_id):
			stars += int(level_records[lvl_id].get("stars", 0))
	return stars


## Returns maximum possible stars for a world (6 * 3 = 18).
func get_world_max_stars(_world_id: int = 1) -> int:
	return LEVELS_PER_WORLD * 3


## Returns count of completed levels in a given world (0 to 6).
func get_world_completed_levels(world_id: int) -> int:
	var completed: int = 0
	for lvl_id in get_levels_for_world(world_id):
		if level_records.has(lvl_id) and level_records[lvl_id].get("completed", false):
			completed += 1
	return completed


## Returns true if all 6 levels in the world are completed.
func is_world_completed(world_id: int) -> bool:
	return get_world_completed_levels(world_id) >= LEVELS_PER_WORLD


## Returns total number of campaign level slots across all 5 worlds (30).
func get_total_campaign_slots() -> int:
	return TOTAL_CAMPAIGN_LEVELS


## Returns total maximum possible campaign stars across all 5 worlds (90).
func get_total_max_campaign_stars() -> int:
	return TOTAL_CAMPAIGN_LEVELS * 3


## Extracts the world integer from a stable level ID (e.g. "w2_l04" -> 2).
func get_world_id_from_level_id(level_id: String) -> int:
	if level_id.begins_with("w") and level_id.length() >= 6:
		var underscore_pos := level_id.find("_")
		if underscore_pos > 1:
			var w_str := level_id.substr(1, underscore_pos - 1)
			if w_str.is_valid_int():
				return w_str.to_int()
	return 0


## Extracts the level integer within its world from a stable level ID (e.g. "w2_l04" -> 4).
func get_level_num_from_level_id(level_id: String) -> int:
	var l_pos := level_id.find("_l")
	if l_pos != -1 and level_id.length() >= l_pos + 3:
		var l_str := level_id.substr(l_pos + 2)
		if l_str.is_valid_int():
			return l_str.to_int()
	return 0


## Returns the successor level ID in campaign sequence, crossing worlds at Level 6.
## Returns empty string if current_id is the final campaign level (w5_l06).
func get_next_level_id(current_id: String) -> String:
	var w := get_world_id_from_level_id(current_id)
	var l := get_level_num_from_level_id(current_id)
	if w <= 0 or l <= 0:
		return ""
	if l < LEVELS_PER_WORLD:
		return "w%d_l%02d" % [w, l + 1]
	elif l == LEVELS_PER_WORLD and w < TOTAL_WORLDS:
		return "w%d_l01" % [w + 1]
	return ""


## Returns the predecessor level ID in campaign sequence, crossing worlds at Level 1.
## Returns empty string if current_id is the first campaign level (w1_l01).
func get_previous_level_id(current_id: String) -> String:
	var w := get_world_id_from_level_id(current_id)
	var l := get_level_num_from_level_id(current_id)
	if w <= 0 or l <= 0:
		return ""
	if l > 1:
		return "w%d_l%02d" % [w, l - 1]
	elif l == 1 and w > 1:
		return "w%d_l06" % [w - 1]
	return ""


## Returns true if level_id is the final campaign level (w5_l06).
func is_final_campaign_level(level_id: String) -> bool:
	return level_id == FINAL_LEVEL_ID


## Returns true if the level has been completed at least once.
func is_level_completed(level_id: String) -> bool:
	return level_records.has(level_id) and bool(level_records[level_id].get("completed", false))


## Returns true if the full campaign has been completed (all 5 worlds and all 30 levels completed).
func is_campaign_completed() -> bool:
	for w in range(1, TOTAL_WORLDS + 1):
		if not is_world_completed(w):
			return false
	return true


# ==============================================================================
# COLLECTIBLES & ECONOMY
# ==============================================================================

## Adds shards collected during an Endless run to the Endless balance and lifetime statistic.
func add_endless_shards(amount: int) -> void:
	if amount > 0:
		endless_energy_shards += amount
		lifetime_energy_shards += amount
		save_data()


## Adds shards collected during a Campaign run to the Campaign balance and lifetime statistic.
func add_campaign_shards(amount: int) -> void:
	if amount > 0:
		campaign_energy_shards += amount
		lifetime_energy_shards += amount
		save_data()


## Backward-compatible routing method based on active GameManager mode.
func add_shards(amount: int) -> void:
	if amount <= 0:
		return
	if GameManager and GameManager.current_mode == GameManager.GameMode.CAMPAIGN:
		add_campaign_shards(amount)
	else:
		add_endless_shards(amount)


## Returns current spendable Endless Energy Shards balance (used for wardrobe).
func get_endless_shards() -> int:
	return endless_energy_shards


## Returns current spendable Campaign Energy Shards balance.
func get_campaign_shards() -> int:
	return campaign_energy_shards


## Returns legacy unallocated Energy Shards preserved during schema migration.
func get_legacy_shards() -> int:
	return legacy_energy_shards


## Returns current spendable balance used for wardrobe shop (Endless shards).
func get_shards() -> int:
	return endless_energy_shards


## Returns total lifetime Energy Shards collected across all runs and modes.
func get_lifetime_shards() -> int:
	return lifetime_energy_shards


## Checks if player can afford an item costing 'amount' Endless shards.
## Validates that amount is strictly positive.
func can_afford(amount: int) -> bool:
	return can_afford_endless(amount)


func can_afford_endless(amount: int) -> bool:
	if amount <= 0:
		return false
	return endless_energy_shards >= amount


func can_afford_campaign(amount: int) -> bool:
	if amount <= 0:
		return false
	return campaign_energy_shards >= amount


## Safely deducts the specified amount of Endless shards and persists save to disk.
## Rejects negative or zero amounts and insufficient balances.
## A failed deduction NEVER alters currency.
func spend_shards(amount: int) -> bool:
	return spend_endless_shards(amount)


func spend_endless_shards(amount: int) -> bool:
	if amount <= 0:
		push_warning("ProgressionManager: Cannot spend invalid shard amount: %d" % amount)
		return false
	if endless_energy_shards < amount:
		push_warning("ProgressionManager: Insufficient Endless shards: have %d, need %d" % [endless_energy_shards, amount])
		return false

	var prev_shards := endless_energy_shards
	endless_energy_shards -= amount
	var err := save_data()
	if err != OK:
		endless_energy_shards = prev_shards
		persistence_failed.emit(err, "spend_endless_shards")
		return false
	return true


func spend_campaign_shards(amount: int) -> bool:
	if amount <= 0:
		push_warning("ProgressionManager: Cannot spend invalid shard amount: %d" % amount)
		return false
	if campaign_energy_shards < amount:
		push_warning("ProgressionManager: Insufficient Campaign shards: have %d, need %d" % [campaign_energy_shards, amount])
		return false

	var prev_shards := campaign_energy_shards
	campaign_energy_shards -= amount
	var err := save_data()
	if err != OK:
		campaign_energy_shards = prev_shards
		persistence_failed.emit(err, "spend_campaign_shards")
		return false
	return true


## Permanently unlocks a skin by ID and persists to disk.
## Rejects invalid skin IDs and skins that are already unlocked.
func unlock_skin(skin_id: String) -> bool:
	if not SKIN_CATALOG.has(skin_id):
		push_warning("ProgressionManager: Cannot unlock invalid skin ID: '%s'" % skin_id)
		return false
	if is_skin_unlocked(skin_id):
		push_warning("ProgressionManager: Skin '%s' is already unlocked" % skin_id)
		return false

	if not unlocked_skins.has(skin_id):
		var prev_skins := unlocked_skins.duplicate()
		unlocked_skins.append(skin_id)
		var err := save_data()
		if err != OK:
			unlocked_skins = prev_skins
			persistence_failed.emit(err, "unlock_skin")
			return false
	return true


## Safely purchases a skin with Endless shards in an atomic transaction.
## Rejects invalid skin IDs, skins already unlocked, non-purchasable skins,
## and insufficient balances.
## A failed purchase NEVER deducts currency.
func purchase_skin(skin_id: String) -> bool:
	if not SKIN_CATALOG.has(skin_id):
		push_warning("ProgressionManager: Cannot purchase invalid skin: '%s'" % skin_id)
		return false
	if is_skin_unlocked(skin_id):
		push_warning("ProgressionManager: Skin '%s' is already unlocked" % skin_id)
		return false

	var price: int = get_skin_price(skin_id)
	if price <= 0:
		push_warning("ProgressionManager: Skin '%s' has no valid purchase price" % skin_id)
		return false
	if not can_afford_endless(price):
		push_warning("ProgressionManager: Insufficient Endless shards for skin '%s' (cost: %d, balance: %d)" % [skin_id, price, endless_energy_shards])
		return false

	var prev_shards := endless_energy_shards
	var prev_skins := unlocked_skins.duplicate()
	endless_energy_shards -= price
	if not unlocked_skins.has(skin_id):
		unlocked_skins.append(skin_id)
	var err := save_data()
	if err != OK:
		endless_energy_shards = prev_shards
		unlocked_skins = prev_skins
		persistence_failed.emit(err, "purchase_skin")
		return false
	return true


## Records collection of a permanent Phase Core (Campaign or Endless).
## Returns true if newly acquired, false if already collected previously.
func record_phase_core(core_id: String) -> bool:
	if core_id.is_empty():
		return false
	if not collected_phase_cores.has(core_id):
		collected_phase_cores.append(core_id)
		phase_cores += 1
		save_data()
		return true
	return false


## Returns true if a specific Phase Core has already been permanently collected.
func is_phase_core_collected(core_id: String) -> bool:
	return collected_phase_cores.has(core_id)


func get_phase_cores() -> int:
	return phase_cores


# ==============================================================================
# COSMETIC SKINS & WARDROBE SYSTEM
# ==============================================================================

## Returns full dictionary of all 6 skins.
func get_skin_catalog() -> Dictionary:
	return SKIN_CATALOG


## Returns canonical list of skin IDs in unlock progression order.
func get_skin_ids() -> Array[String]:
	return ["default", "reactor", "relic", "void", "core_master", "collector"]


## Returns list of all unlocked skin IDs.
func get_unlocked_skins() -> Array:
	return unlocked_skins.duplicate()


## Returns dictionary metadata for a given skin ID, falling back to default.
func get_skin_data(skin_id: String) -> Dictionary:
	if SKIN_CATALOG.has(skin_id):
		return SKIN_CATALOG[skin_id]
	return SKIN_CATALOG["default"]


## Returns shard purchase price for a skin, or 0 if free/unpriced.
func get_skin_price(skin_id: String) -> int:
	if SKIN_CATALOG.has(skin_id):
		return int(SKIN_CATALOG[skin_id].get("price", 0))
	return 0


## Checks whether a skin meets its gameplay milestone unlock requirements.
func is_skin_milestone_unlocked(skin_id: String) -> bool:
	if skin_id == "default":
		return true
	if not SKIN_CATALOG.has(skin_id):
		return false

	var meta: Dictionary = SKIN_CATALOG[skin_id]

	# Full campaign completion requirement (core_master / Phase Pilot)
	if meta.get("requires_campaign", false):
		return is_campaign_completed()

	# Specific world completion requirement (reactor: w2, relic: w3, void: w4)
	var req_world: int = meta.get("requires_world", 0)
	if req_world > 0:
		return is_world_completed(req_world)

	# Lifetime Phase Core collection requirement (collector: 15 cores)
	var req_cores: int = meta.get("requires_cores", 0)
	if req_cores > 0:
		return get_phase_cores() >= req_cores

	return false


## Checks unlock status: unlocked if purchased/registered in unlocked_skins OR milestone fulfilled.
func is_skin_unlocked(skin_id: String) -> bool:
	if skin_id == "default":
		return true
	if not SKIN_CATALOG.has(skin_id):
		return false
	if unlocked_skins.has(skin_id):
		return true
	return is_skin_milestone_unlocked(skin_id)


## Equips an unlocked skin and persists to disk. Rejects locked/invalid skins.
func equip_skin(skin_id: String) -> bool:
	if not is_skin_unlocked(skin_id):
		push_warning("ProgressionManager: Cannot equip locked or invalid skin: '%s'" % skin_id)
		return false

	equipped_skin = skin_id
	save_data()
	skin_equipped.emit(equipped_skin)
	return true


## Returns the currently equipped skin ID, safely falling back to 'default' if invalid/locked.
func get_equipped_skin() -> String:
	if not is_skin_unlocked(equipped_skin):
		equipped_skin = "default"
	return equipped_skin

