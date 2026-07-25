class_name JourneyTimingProbe
extends Node

signal journey_timing_recorded(record: Dictionary)

const BUDGET_TARGET_MS := 240000

var _entity_id := -1
var _started := false
var _finished := false
var _started_at_ms := 0
var _finished_at_ms := 0
var _last_observed_ms := 0
var _wall_elapsed_ms := 0
var _active_elapsed_ms := 0
var _paused_elapsed_ms := 0
var _was_paused := false
var _last_phase_id: StringName = &""
var _last_record: Dictionary = {}


func apply_snapshot(snapshot: Dictionary, now_ms: int = -1) -> Dictionary:
	var observed_ms := now_ms if now_ms >= 0 else Time.get_ticks_msec()
	var entity_id := int(snapshot.get("entity_id", -1))
	if entity_id != _entity_id:
		_reset_for_entity(entity_id, observed_ms)

	var phase_id := _as_string_name(snapshot.get("phase_id", &""))
	var paused := bool(snapshot.get("paused", false))
	if phase_id == JourneyFlowSystem.PHASE_TITLE:
		_reset_for_entity(entity_id, observed_ms)
		_last_phase_id = phase_id
		return get_state_snapshot()
	if not _started:
		if phase_id == JourneyFlowSystem.PHASE_PROLOGUE_1:
			_start_run(observed_ms, paused)
		_last_phase_id = phase_id
		return get_state_snapshot()
	if _finished:
		_last_phase_id = phase_id
		return get_state_snapshot()

	_accrue_until(observed_ms)
	_was_paused = paused
	_last_phase_id = phase_id
	if phase_id == JourneyFlowSystem.PHASE_TRAVEL_NOTE:
		_finish_run(observed_ms)
	return get_state_snapshot()


func simulate_apply_snapshot(
	snapshot: Dictionary,
	now_ms: int
) -> Dictionary:
	return apply_snapshot(snapshot, now_ms)


func get_state_snapshot() -> Dictionary:
	return {
		"entity_id": _entity_id,
		"started": _started,
		"finished": _finished,
		"started_at_ms": _started_at_ms,
		"finished_at_ms": _finished_at_ms,
		"wall_elapsed_ms": _wall_elapsed_ms,
		"active_elapsed_ms": _active_elapsed_ms,
		"paused_elapsed_ms": _paused_elapsed_ms,
		"budget_target_ms": BUDGET_TARGET_MS,
		"within_budget": (
			_active_elapsed_ms < BUDGET_TARGET_MS if _finished else false
		),
		"paused": _was_paused if _started and not _finished else false,
		"last_phase_id": _last_phase_id,
		"last_record": _last_record.duplicate(true),
	}


func get_last_record() -> Dictionary:
	return _last_record.duplicate(true)


func _reset_for_entity(entity_id: int, observed_ms: int) -> void:
	_entity_id = entity_id
	_started = false
	_finished = false
	_started_at_ms = 0
	_finished_at_ms = 0
	_last_observed_ms = observed_ms
	_wall_elapsed_ms = 0
	_active_elapsed_ms = 0
	_paused_elapsed_ms = 0
	_was_paused = false
	_last_phase_id = &""
	_last_record.clear()


func _start_run(observed_ms: int, paused: bool) -> void:
	_started = true
	_finished = false
	_started_at_ms = observed_ms
	_finished_at_ms = 0
	_last_observed_ms = observed_ms
	_wall_elapsed_ms = 0
	_active_elapsed_ms = 0
	_paused_elapsed_ms = 0
	_was_paused = paused
	_last_record.clear()


func _accrue_until(observed_ms: int) -> void:
	var delta_ms := maxi(0, observed_ms - _last_observed_ms)
	_wall_elapsed_ms += delta_ms
	if _was_paused:
		_paused_elapsed_ms += delta_ms
	else:
		_active_elapsed_ms += delta_ms
	_last_observed_ms = maxi(_last_observed_ms, observed_ms)


func _finish_run(observed_ms: int) -> void:
	_finished = true
	_finished_at_ms = observed_ms
	_was_paused = false
	_last_record = {
		"entity_id": _entity_id,
		"started_at_ms": _started_at_ms,
		"finished_at_ms": _finished_at_ms,
		"wall_elapsed_ms": _wall_elapsed_ms,
		"active_elapsed_ms": _active_elapsed_ms,
		"paused_elapsed_ms": _paused_elapsed_ms,
		"budget_target_ms": BUDGET_TARGET_MS,
		"within_budget": _active_elapsed_ms < BUDGET_TARGET_MS,
	}
	journey_timing_recorded.emit(_last_record.duplicate(true))


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
