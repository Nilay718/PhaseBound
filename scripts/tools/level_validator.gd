## Static Level Validator for PhaseBound.
## Inspects LevelData resources for resource integrity, chronological ordering,
## gravity-flip safety physics, collectible validity, and objective feasibility.
## Runs without altering gameplay state or physics invariants.
class_name LevelValidator
extends RefCounted


enum Severity {
	INFO,
	WARNING,
	ERROR
}

## Traversal constants derived from measured physics engine simulation:
## Grounded-only gravity flip traversal: 0.5833s (35 ticks @ 60Hz across 592px corridor)
## Recommended baseline landing + human reaction margin: 0.12s -> 0.70s total window
const MIN_FLIGHT_TIME_SECONDS: float = 0.5833
const SAFE_FLIP_TIME_SECONDS: float = 0.7000
const METERS_PER_PIXEL: float = 0.05
const CEILING_Y: float = 40.0
const FLOOR_Y: float = 680.0
const MIN_FIRST_HAZARD_METERS: float = 60.0


class Finding:
	var severity: int # Severity enum
	var level_id: String
	var resource_path: String
	var position: float # meter position (-1.0 if not localized)
	var message: String
	var code: String

	func _init(p_severity: int, p_level_id: String, p_path: String, p_pos: float, p_code: String, p_msg: String) -> void:
		severity = p_severity
		level_id = p_level_id
		resource_path = p_path
		position = p_pos
		code = p_code
		message = p_msg

	func to_dict() -> Dictionary:
		var sev_name := "INFO"
		if severity == Severity.WARNING:
			sev_name = "WARNING"
		elif severity == Severity.ERROR:
			sev_name = "ERROR"
		return {
			"severity": sev_name,
			"level_id": level_id,
			"resource_path": resource_path,
			"position": position,
			"code": code,
			"message": message
		}


class ValidationReport:
	var level_id: String = ""
	var resource_path: String = ""
	var findings: Array[Finding] = []

	var error_count: int:
		get:
			var c := 0
			for f in findings:
				if f.severity == Severity.ERROR:
					c += 1
			return c

	var warning_count: int:
		get:
			var c := 0
			for f in findings:
				if f.severity == Severity.WARNING:
					c += 1
			return c

	var info_count: int:
		get:
			var c := 0
			for f in findings:
				if f.severity == Severity.INFO:
					c += 1
			return c

	var is_valid: bool:
		get:
			return error_count == 0

	func add_error(p_code: String, p_msg: String, p_pos: float = -1.0) -> void:
		findings.append(Finding.new(Severity.ERROR, level_id, resource_path, p_pos, p_code, p_msg))

	func add_warning(p_code: String, p_msg: String, p_pos: float = -1.0) -> void:
		findings.append(Finding.new(Severity.WARNING, level_id, resource_path, p_pos, p_code, p_msg))

	func add_info(p_code: String, p_msg: String, p_pos: float = -1.0) -> void:
		findings.append(Finding.new(Severity.INFO, level_id, resource_path, p_pos, p_code, p_msg))

	func format_report() -> String:
		var lines: Array[String] = []
		lines.append("[%s] Level: %s (%s) - %d Errors, %d Warnings, %d Infos" % [
			"PASS" if is_valid else "FAIL",
			level_id if not level_id.is_empty() else "UNKNOWN",
			resource_path if not resource_path.is_empty() else "memory",
			error_count, warning_count, info_count
		])
		for f in findings:
			var sev := "INFO"
			if f.severity == Severity.WARNING:
				sev = "WARN"
			elif f.severity == Severity.ERROR:
				sev = "ERR "
			var pos_str := " (m=%.1f)" % f.position if f.position >= 0.0 else ""
			lines.append("  [%s] %s%s: %s" % [sev, f.code, pos_str, f.message])
		return "\n".join(lines)


## Validates a LevelData file located at resource_path.
static func validate_level_file(path: String) -> ValidationReport:
	var report := ValidationReport.new()
	report.resource_path = path

	if not FileAccess.file_exists(path):
		report.add_error("ERR_FILE_NOT_FOUND", "Resource file does not exist: %s" % path)
		return report

	var res := load(path)
	if not res:
		report.add_error("ERR_LOAD_FAILED", "Failed to load resource from: %s" % path)
		return report

	if not (res is LevelData):
		report.add_error("ERR_INVALID_TYPE", "Resource at '%s' is not of class LevelData (got %s)" % [path, res.get_class()])
		return report

	return validate_level_data(res as LevelData, path)


## Validates an instantiated LevelData resource.
static func validate_level_data(level_data: LevelData, path: String = "") -> ValidationReport:
	var report := ValidationReport.new()
	report.resource_path = path

	if not level_data:
		report.add_error("ERR_NULL_DATA", "LevelData reference is null")
		return report

	report.level_id = level_data.level_id

	# 1. Resource Metadata Integrity
	_check_metadata(level_data, report)

	# 2. Objective Feasibility
	_check_objectives(level_data, report)

	# 3. Hazard Timeline: Sorting, Validity, Flip Safety
	_check_curated_hazards(level_data, report)

	# 4. Collectibles Timeline: Sorting, Bounds, Core uniqueness
	_check_collectibles(level_data, report)

	return report


static func _check_metadata(level_data: LevelData, report: ValidationReport) -> void:
	if level_data.level_id.is_empty():
		report.add_error("ERR_EMPTY_ID", "LevelData has empty level_id")
	else:
		var regex := RegEx.new()
		regex.compile("^w[1-5]_l0[1-6]$")
		if not regex.search(level_data.level_id):
			report.add_warning("WARN_NONSTANDARD_ID", "level_id '%s' does not match standard pattern 'w{world}_l0{level}'" % level_data.level_id)

	if level_data.world_id < 1 or level_data.world_id > 5:
		report.add_error("ERR_INVALID_WORLD_ID", "world_id %d out of valid bounds [1, 5]" % level_data.world_id)

	if level_data.level_number < 1 or level_data.level_number > 6:
		report.add_error("ERR_INVALID_LEVEL_NUM", "level_number %d out of valid bounds [1, 6]" % level_data.level_number)

	if level_data.title.strip_edges().is_empty():
		report.add_error("ERR_EMPTY_TITLE", "LevelData title must not be empty")

	if level_data.subtitle.strip_edges().is_empty():
		report.add_error("ERR_EMPTY_SUBTITLE", "LevelData subtitle must not be empty")

	if is_nan(level_data.target_distance) or is_inf(level_data.target_distance) or level_data.target_distance <= 0.0:
		report.add_error("ERR_INVALID_DISTANCE", "target_distance must be a positive finite number (got %f)" % level_data.target_distance)

	if is_nan(level_data.base_speed) or is_inf(level_data.base_speed) or level_data.base_speed <= 0.0:
		report.add_error("ERR_INVALID_BASE_SPEED", "base_speed must be a positive finite number (got %f)" % level_data.base_speed)

	if is_nan(level_data.max_speed) or is_inf(level_data.max_speed) or level_data.max_speed < level_data.base_speed:
		report.add_error("ERR_INVALID_MAX_SPEED", "max_speed (%f) must be >= base_speed (%f)" % [level_data.max_speed, level_data.base_speed])

	if is_nan(level_data.par_time) or is_inf(level_data.par_time) or level_data.par_time <= 0.0:
		report.add_error("ERR_INVALID_PAR_TIME", "par_time must be a positive finite number (got %f)" % level_data.par_time)


static func _check_objectives(level_data: LevelData, report: ValidationReport) -> void:
	if level_data.objectives.is_empty():
		report.add_error("ERR_NO_OBJECTIVES", "Level has no objectives defined")
		return

	var star_indices: Array[int] = []
	var has_gate_obj := false

	for obj in level_data.objectives:
		if not obj:
			report.add_error("ERR_NULL_OBJECTIVE", "Null objective entry found in objectives array")
			continue

		if obj.id.strip_edges().is_empty():
			report.add_error("ERR_EMPTY_OBJ_ID", "Objective has empty id")

		if obj.description.strip_edges().is_empty():
			report.add_error("ERR_EMPTY_OBJ_DESC", "Objective '%s' has empty description" % obj.id)

		if star_indices.has(obj.star_index):
			report.add_error("ERR_DUPLICATE_STAR_INDEX", "Duplicate star_index %d on objective '%s'" % [obj.star_index, obj.id])
		else:
			star_indices.append(obj.star_index)

		if obj.type == LevelObjective.ObjectiveType.REACH_GATE:
			has_gate_obj = true
			if obj.star_index != 1:
				report.add_warning("WARN_GATE_NOT_STAR_1", "REACH_GATE objective has star_index %d (conventionally 1)" % obj.star_index)

	if not has_gate_obj:
		report.add_error("ERR_MISSING_GATE_OBJ", "Level must define a REACH_GATE objective")

	# Par time physical feasibility check:
	# Minimum time to reach gate at max_speed across the entire distance:
	if level_data.target_distance > 0.0 and level_data.max_speed > 0.0:
		var min_time: float = level_data.target_distance / (level_data.max_speed * METERS_PER_PIXEL)
		if level_data.par_time < min_time:
			report.add_error("ERR_IMPOSSIBLE_PAR_TIME", "par_time (%.1fs) is physically impossible: at max_speed %.0f px/s (%.1f m/s), distance %.1fm takes at least %.1fs" % [
				level_data.par_time, level_data.max_speed, level_data.max_speed * METERS_PER_PIXEL, level_data.target_distance, min_time
			])


static func _check_curated_hazards(level_data: LevelData, report: ValidationReport) -> void:
	var timeline := level_data.curated_timeline
	if timeline.is_empty():
		report.add_warning("WARN_EMPTY_TIMELINE", "curated_timeline has no hazards")
		return

	var last_m: float = -1.0
	var first_hazard_m: float = -1.0

	for i in range(timeline.size()):
		var event: Dictionary = timeline[i]
		if not event.has("m"):
			report.add_error("ERR_HAZARD_MISSING_M", "Hazard at index %d missing 'm' property" % i)
			continue

		var m: float = float(event["m"])
		if is_nan(m) or is_inf(m) or m < 0.0:
			report.add_error("ERR_HAZARD_INVALID_M", "Hazard at index %d has invalid 'm' position: %f" % [i, m], m)
			continue

		if first_hazard_m < 0.0:
			first_hazard_m = m

		# Chronological sorting check
		if m < last_m:
			report.add_error("ERR_HAZARD_OUT_OF_ORDER", "Hazard at index %d (m=%.1f) placed before previous hazard (m=%.1f)" % [i, m, last_m], m)

		# Surface check
		var surface: String = event.get("surface", "")
		if surface != "floor" and surface != "ceiling":
			report.add_error("ERR_HAZARD_INVALID_SURFACE", "Hazard at index %d has invalid surface '%s' (expected 'floor' or 'ceiling')" % [i, surface], m)

		# Phase check
		var phase: int = int(event.get("phase", -1))
		if phase != 0 and phase != 1:
			report.add_error("ERR_HAZARD_INVALID_PHASE", "Hazard at index %d has invalid phase %d (expected 0 or 1)" % [i, phase], m)

		# Optional Pulse Validation
		if event.has("pulse_interval"):
			var p_int: float = float(event["pulse_interval"])
			if is_nan(p_int) or is_inf(p_int) or p_int < 0.8:
				report.add_error("ERR_INVALID_PULSE_INTERVAL", "Hazard at index %d has invalid or unsafe pulse_interval %.2fs (must be >= 0.8s)" % [i, p_int], m)
			if event.has("pulse_warning"):
				var p_warn: float = float(event["pulse_warning"])
				if is_nan(p_warn) or is_inf(p_warn) or p_warn < 0.3 or p_warn >= p_int:
					report.add_error("ERR_INVALID_PULSE_WARNING", "Hazard at index %d has invalid pulse_warning %.2fs (must be in [0.3s, %.2fs))" % [i, p_warn, p_int], m)

		# Optional Cloaked Hazard Validation
		if event.has("cloaked") and bool(event["cloaked"]):
			if event.has("reveal_distance"):
				var r_dist: float = float(event["reveal_distance"])
				if is_nan(r_dist) or is_inf(r_dist) or r_dist < 400.0:
					report.add_error("ERR_INVALID_REVEAL_DISTANCE", "Cloaked hazard at index %d has invalid or unsafe reveal_distance %.1fpx (must be >= 400.0px)" % [i, r_dist], m)

		# Optional Void Phase Shift Hazard Validation (World 4)
		if event.has("void_shift") and bool(event["void_shift"]):
			var s_dist: float = float(event.get("void_shift_dist", 480.0))
			var w_dist: float = float(event.get("void_warning_dist", 680.0))
			if is_nan(s_dist) or is_inf(s_dist) or s_dist < 400.0:
				report.add_error("ERR_INVALID_VOID_SHIFT_DIST", "Void shift hazard at index %d has invalid or unsafe void_shift_dist %.1fpx (must be >= 400.0px)" % [i, s_dist], m)
			if is_nan(w_dist) or is_inf(w_dist) or w_dist <= s_dist:
				report.add_error("ERR_INVALID_VOID_WARN_DIST", "Void shift hazard at index %d has invalid void_warning_dist %.1fpx (must be > void_shift_dist %.1fpx)" % [i, w_dist, s_dist], m)

		# Extraction gate boundary check
		if level_data.target_distance > 0.0 and m >= (level_data.target_distance - 20.0):
			report.add_warning("WARN_HAZARD_NEAR_GATE", "Hazard at index %d (m=%.1f) is placed at or past Extraction Gate boundary (%.1fm)" % [i, m, level_data.target_distance], m)

		last_m = m

	# First hazard reaction window
	if first_hazard_m >= 0.0 and first_hazard_m < MIN_FIRST_HAZARD_METERS:
		report.add_warning("WARN_EARLY_HAZARD", "First hazard at %.1fm provides less than %.1fm runway for player reaction" % [first_hazard_m, MIN_FIRST_HAZARD_METERS], first_hazard_m)

	# Gravity-flip safety check on consecutive hazards
	_check_flip_safety(level_data, report)


static func _check_flip_safety(level_data: LevelData, report: ValidationReport) -> void:
	var timeline := level_data.curated_timeline
	var v_base: float = level_data.base_speed
	var v_max: float = level_data.max_speed

	var min_flight_dist_base: float = v_base * MIN_FLIGHT_TIME_SECONDS * METERS_PER_PIXEL
	var min_flight_dist_max: float = v_max * MIN_FLIGHT_TIME_SECONDS * METERS_PER_PIXEL
	var safe_flip_dist_max: float = v_max * SAFE_FLIP_TIME_SECONDS * METERS_PER_PIXEL

	for i in range(timeline.size() - 1):
		var h1: Dictionary = timeline[i]
		var h2: Dictionary = timeline[i + 1]

		var m1: float = float(h1.get("m", 0.0))
		var m2: float = float(h2.get("m", 0.0))
		var s1: String = h1.get("surface", "floor")
		var s2: String = h2.get("surface", "floor")
		var p1: int = int(h1.get("phase", 0))
		var p2: int = int(h2.get("phase", 0))

		var delta_m: float = m2 - m1

		# Simultaneous hazard check at exact same meter
		if delta_m == 0.0:
			if s1 == s2 and p1 == p2:
				report.add_error("ERR_HAZARD_DUPLICATE", "Duplicate identical hazard on %s (phase %d) at m=%.1f" % [s1, p1, m1], m1)
			elif s1 != s2 and p1 == p2:
				var is_pulse: bool = h1.has("pulse_interval") or h2.has("pulse_interval")
				if is_pulse:
					var p_int1: float = float(h1.get("pulse_interval", 0.0))
					var p_int2: float = float(h2.get("pulse_interval", 0.0))
					if p_int1 != p_int2:
						report.add_error("ERR_DESYNC_PULSE_GATE", "Dual-gate at m=%.1f has desynchronized pulse intervals (%.2fs vs %.2fs)" % [m1, p_int1, p_int2], m1)
					else:
						report.add_info("INFO_PULSING_REACTOR_GATE", "Simultaneous floor + ceiling pulsing reactor gate at m=%.1f (interval=%.2fs)" % [m1, p_int1], m1)
				else:
					report.add_info("INFO_PHASE_FILTER", "Simultaneous floor + ceiling hazards in phase %d at m=%.1f create a phase filter requiring opposite phase to traverse" % [p1, m1], m1)
			elif s1 != s2 and p1 != p2:
				report.add_error("ERR_DUAL_GATE_OPPOSITE_PHASE", "Simultaneous dual-gate at m=%.1f has opposite phases (%s=%d vs %s=%d) creating an impassable double-lethal barrier" % [m1, s1, p1, s2, p2], m1)
			continue

		# Consecutive opposite-surface hazards
		if s1 != s2:
			# If delta_m is shorter than minimum physical flight time at base speed: physically impossible
			if delta_m < min_flight_dist_base:
				report.add_error("ERR_UNSAFE_FLIP_IMPOSSIBLE", "Consecutive opposite hazards (%s at %.1fm -> %s at %.1fm, gap=%.1fm) cannot be cleared: requires >= %.1fm for 0.58s flight" % [
					s1, m1, s2, m2, delta_m, min_flight_dist_base
				], m1)
			elif delta_m < min_flight_dist_max:
				report.add_warning("WARN_UNSAFE_FLIP_HIGH_SPEED", "Opposite-surface hazard gap (%.1fm from %.1fm to %.1fm) is below physical flight distance at max_speed (requires %.1fm at %.0f px/s)" % [
					delta_m, m1, m2, min_flight_dist_max, v_max
				], m1)
			elif delta_m < safe_flip_dist_max:
				report.add_warning("WARN_TIGHT_FLIP_REACTION", "Tight flip reaction window: gap of %.1fm between %.1fm (%s) and %.1fm (%s) gives < 0.70s at max_speed %.0f px/s (recommended >= %.1fm)" % [
					delta_m, m1, s1, m2, s2, v_max, safe_flip_dist_max
				], m1)

		# Cloaked hazard approach runway check
		if bool(h2.get("cloaked", false)):
			if delta_m < 40.0:
				report.add_warning("WARN_TIGHT_CLOAK_RUNWAY", "Cloaked hazard at m=%.1f has only %.1fm gap from preceding hazard (recommended >= 40.0m)" % [m2, delta_m], m2)


static func _check_collectibles(level_data: LevelData, report: ValidationReport) -> void:
	var col_timeline := level_data.collectibles_timeline
	if col_timeline.is_empty():
		report.add_warning("WARN_EMPTY_COLLECTIBLES", "collectibles_timeline has no items")
		return

	var last_m: float = -1.0
	var core_count: int = 0
	var shard_count: int = 0

	for i in range(col_timeline.size()):
		var item: Dictionary = col_timeline[i]
		if not item.has("m"):
			report.add_error("ERR_COL_MISSING_M", "Collectible at index %d missing 'm'" % i)
			continue

		var m: float = float(item["m"])
		if is_nan(m) or is_inf(m) or m < 0.0:
			report.add_error("ERR_COL_INVALID_M", "Collectible at index %d has invalid 'm': %f" % [i, m], m)
			continue

		# Chronological sorting check
		if m < last_m:
			report.add_error("ERR_COL_OUT_OF_ORDER", "Collectible at index %d (m=%.1f) placed before previous collectible (m=%.1f)" % [i, m, last_m], m)

		# Y position bound check (corridor height is 40.0 to 680.0)
		var y: float = float(item.get("y", 360.0))
		if y < CEILING_Y or y > FLOOR_Y:
			report.add_error("ERR_COL_OUT_OF_BOUNDS_Y", "Collectible at index %d (m=%.1f) has y=%.1f outside bounds [%.1f, %.1f]" % [i, m, y, CEILING_Y, FLOOR_Y], m)

		# Collectible type check
		var col_type: String = item.get("type", "shard")
		match col_type:
			"core":
				core_count += 1
				var expected_id: String = "core_" + level_data.level_id
				var core_id: String = item.get("id", "")
				if core_id.is_empty():
					report.add_error("ERR_CORE_MISSING_ID", "Phase Core at index %d missing 'id'" % i, m)
				elif core_id != expected_id:
					report.add_warning("WARN_CORE_ID_MISMATCH", "Phase Core id '%s' does not match convention '%s'" % [core_id, expected_id], m)

			"shard":
				shard_count += 1
				var phase: int = int(item.get("phase", -1))
				if phase != 0 and phase != 1:
					report.add_error("ERR_SHARD_INVALID_PHASE", "Shard at index %d has invalid phase %d" % [i, phase], m)
				elif y > 450.0 and phase != 0:
					report.add_error("ERR_SHARD_PHASE_MISMATCH", "Floor shard at m=%.1f (y=%.1f) has phase %d (expected phase 0 for floor runner)" % [m, y, phase], m)
				elif y < 250.0 and phase != 1:
					report.add_error("ERR_SHARD_PHASE_MISMATCH", "Ceiling shard at m=%.1f (y=%.1f) has phase %d (expected phase 1 for ceiling runner)" % [m, y, phase], m)

			"shield", "magnet", "chrono", "multiplier":
				var duration: float = float(item.get("duration", 0.0))
				if duration <= 0.0:
					report.add_warning("WARN_POWERUP_ZERO_DURATION", "Powerup '%s' at index %d has zero or negative duration" % [col_type, i], m)

			_:
				report.add_error("ERR_UNKNOWN_COL_TYPE", "Collectible at index %d has unsupported type '%s'" % [i, col_type], m)

		last_m = m

	# Exactly 1 Phase Core per campaign level
	if core_count != 1:
		report.add_error("ERR_CORE_COUNT", "Level has %d Phase Cores (expected exactly 1 per level)" % core_count)

	if shard_count < 5:
		report.add_warning("WARN_LOW_SHARD_COUNT", "Level has %d shards (recommended >= 5 for campaign engagement)" % shard_count)
