class_name JudgmentSystem
extends System

const LOGIC_GROUP := "logic"

const EVENT_KIND_JUDGMENT_INTENT := &"judgment_intent"
const INTENT_PRESELECT_ACTION := &"preselect_action"
const INTENT_COMMIT_INITIAL_ACTION := &"commit_initial_action"
const INTENT_COMMIT_FINAL_ACTION := &"commit_final_action"
const INTENT_USE_METHOD := &"use_method"

const RESULT_ACCEPTED := &"accepted"
const RESULT_INVALID_EVENT := &"invalid_event"
const RESULT_UNKNOWN_EVENT_KIND := &"unknown_event_kind"
const RESULT_UNKNOWN_JUDGMENT_INTENT := &"unknown_judgment_intent"
const RESULT_INVALID_PAYLOAD := &"invalid_payload"
const RESULT_WRONG_PHASE := &"wrong_phase"
const RESULT_WRONG_SCENE := &"wrong_scene"
const RESULT_INVALID_ACTION := &"invalid_action"
const RESULT_NO_ACTION_SELECTED := &"no_action_selected"
const RESULT_INITIAL_ACTION_ALREADY_COMMITTED := &"initial_action_already_committed"
const RESULT_FINAL_ACTION_ALREADY_COMMITTED := &"final_action_already_committed"
const RESULT_METHOD_NOT_HELD := &"method_not_held"
const RESULT_ELIGIBILITY_SCENE_MISMATCH := &"eligibility_scene_mismatch"
const RESULT_METHOD_NOT_ELIGIBLE := &"method_not_eligible"
const RESULT_METHOD_ALREADY_USED := &"method_already_used"
const RESULT_INVALID_SESSION_STATE := &"invalid_session_state"

var _action_labels: Dictionary = {}
var _repository_errors: Array[String] = []
var _last_results: Array[Dictionary] = []


func setup() -> void:
	_load_action_labels()


func deps() -> Dictionary[int, Array]:
	return {
		Runs.After: [JourneyFlowSystem],
		Runs.Before: [],
	}


func query() -> QueryBuilder:
	return q.with_all([
		C_JourneyPhase,
		C_JourneyIntentQueue,
		C_JudgmentRecord,
		C_SceneProgress,
		C_MethodInventory,
		C_EligibilityState,
	])


func process(entities: Array[Entity], _components: Array, _delta: float) -> void:
	_last_results.clear()
	for entity in entities:
		_process_session(entity)


func get_last_results() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in _last_results:
		result.append(item.duplicate(true))
	return result


static func make_judgment_intent(
	intent_id: StringName,
	payload: Dictionary = {}
) -> Dictionary:
	return {
		"kind": EVENT_KIND_JUDGMENT_INTENT,
		"type": intent_id,
		"payload": payload.duplicate(true),
	}


static func make_preselect_action(action_id: StringName) -> Dictionary:
	return make_judgment_intent(
		INTENT_PRESELECT_ACTION,
		{"action_id": action_id}
	)


static func make_commit_initial_action() -> Dictionary:
	return make_judgment_intent(INTENT_COMMIT_INITIAL_ACTION)


static func make_commit_final_action() -> Dictionary:
	return make_judgment_intent(INTENT_COMMIT_FINAL_ACTION)


static func make_use_method(method_id: StringName) -> Dictionary:
	return make_judgment_intent(INTENT_USE_METHOD, {"method_id": method_id})


static func create_simulation_state(
	phase_id: StringName = JourneyFlowSystem.PHASE_TITLE,
	scene_id: StringName = &"",
	record_scene_id: StringName = &"",
	pending_action: StringName = &"",
	initial_action: StringName = &"",
	method_id: StringName = &"",
	held_method_ids: Array[StringName] = [],
	eligibility_scene_id: StringName = &"",
	eligible_method_ids: Array[StringName] = [],
	final_action: StringName = &""
) -> Dictionary:
	return {
		"phase_id": phase_id,
		"scene_id": scene_id,
		"record_scene_id": record_scene_id,
		"pending_action": pending_action,
		"initial_action": initial_action,
		"method_id": method_id,
		"final_action": final_action,
		"method_ids": held_method_ids.duplicate(),
		"eligibility_scene_id": eligibility_scene_id,
		"eligible_method_ids": eligible_method_ids.duplicate(),
	}


static func simulate_preselect_action(
	state: Dictionary,
	action_id: StringName,
	action_labels: Dictionary
) -> Dictionary:
	return simulate_event(state, make_preselect_action(action_id), action_labels)


static func simulate_commit_initial_action(
	state: Dictionary,
	action_labels: Dictionary
) -> Dictionary:
	return simulate_event(state, make_commit_initial_action(), action_labels)


static func simulate_commit_final_action(
	state: Dictionary,
	action_labels: Dictionary
) -> Dictionary:
	return simulate_event(state, make_commit_final_action(), action_labels)


static func simulate_use_method(
	state: Dictionary,
	method_id: StringName,
	action_labels: Dictionary = {}
) -> Dictionary:
	return simulate_event(state, make_use_method(method_id), action_labels)


static func simulate_event(
	state: Dictionary,
	event: Dictionary,
	action_labels: Dictionary
) -> Dictionary:
	var next_state: Dictionary = state.duplicate(true)
	var event_kind := &""
	var event_type := &""
	var action_id := &""
	var result := _result(
		false,
		RESULT_INVALID_EVENT,
		event_kind,
		event_type,
		_state_id(next_state, "phase_id"),
		_state_id(next_state, "scene_id"),
		action_id
	)
	var transition := {
		"state": next_state,
		"result": result,
		"checkpoint": {},
	}

	if not event.has("kind") or not event.has("type"):
		return transition
	if typeof(event.get("payload", {})) != TYPE_DICTIONARY:
		return transition

	event_kind = _as_string_name(event["kind"])
	event_type = _as_string_name(event["type"])
	result["event_kind"] = event_kind
	result["event_type"] = event_type
	if event_kind != EVENT_KIND_JUDGMENT_INTENT:
		result["code"] = RESULT_UNKNOWN_EVENT_KIND
		return transition
	if event_type not in [
		INTENT_PRESELECT_ACTION,
		INTENT_COMMIT_INITIAL_ACTION,
		INTENT_COMMIT_FINAL_ACTION,
		INTENT_USE_METHOD,
	]:
		result["code"] = RESULT_UNKNOWN_JUDGMENT_INTENT
		return transition
	if event_type == INTENT_USE_METHOD:
		return _simulate_use_method_event(
			next_state,
			event_kind,
			event_type,
			event.get("payload", {})
		)
	var phase_id := _state_id(next_state, "phase_id")
	if phase_id not in [
		JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL,
		JourneyFlowSystem.PHASE_SCAR_GATE_FINAL,
	]:
		result["code"] = RESULT_WRONG_PHASE
		return transition
	if _state_id(next_state, "scene_id") != JourneyFlowSystem.SCENE_SCAR_GATE:
		result["code"] = RESULT_WRONG_SCENE
		return transition
	if (
		event_type == INTENT_COMMIT_INITIAL_ACTION
		and phase_id != JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL
	):
		result["code"] = RESULT_WRONG_PHASE
		return transition
	if (
		event_type == INTENT_COMMIT_FINAL_ACTION
		and phase_id != JourneyFlowSystem.PHASE_SCAR_GATE_FINAL
	):
		result["code"] = RESULT_WRONG_PHASE
		return transition
	if (
		phase_id == JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL
		and _state_id(next_state, "initial_action") != &""
	):
		result["code"] = RESULT_INITIAL_ACTION_ALREADY_COMMITTED
		return transition
	if phase_id == JourneyFlowSystem.PHASE_SCAR_GATE_FINAL:
		if _state_id(next_state, "final_action") != &"":
			result["code"] = RESULT_FINAL_ACTION_ALREADY_COMMITTED
			return transition
		if not _is_valid_final_session(next_state, action_labels):
			result["code"] = RESULT_INVALID_SESSION_STATE
			return transition

	var payload: Dictionary = event.get("payload", {})
	if event_type == INTENT_PRESELECT_ACTION:
		if payload.size() != 1 or not payload.has("action_id"):
			result["code"] = RESULT_INVALID_PAYLOAD
			return transition
		action_id = _as_string_name(payload["action_id"])
		result["action_id"] = action_id
		if not _is_valid_action(action_id, action_labels):
			result["code"] = RESULT_INVALID_ACTION
			return transition
		next_state["pending_action"] = action_id
		transition["result"] = _result(
			true,
			RESULT_ACCEPTED,
			event_kind,
			event_type,
			_state_id(next_state, "phase_id"),
			_state_id(next_state, "scene_id"),
			action_id
		)
		return transition

	if not payload.is_empty():
		result["code"] = RESULT_INVALID_PAYLOAD
		return transition
	action_id = _state_id(next_state, "pending_action")
	result["action_id"] = action_id
	if action_id == &"":
		result["code"] = RESULT_NO_ACTION_SELECTED
		return transition
	if not _is_valid_action(action_id, action_labels):
		result["code"] = RESULT_INVALID_ACTION
		return transition

	next_state["pending_action"] = &""
	var checkpoint_id := JourneyFlowSystem.CHECKPOINT_INITIAL_JUDGMENT_COMMITTED
	if phase_id == JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL:
		next_state["record_scene_id"] = JourneyFlowSystem.SCENE_SCAR_GATE
		next_state["initial_action"] = action_id
	else:
		next_state["final_action"] = action_id
		checkpoint_id = JourneyFlowSystem.CHECKPOINT_FINAL_JUDGMENT_COMMITTED
	transition["result"] = _result(
		true,
		RESULT_ACCEPTED,
		event_kind,
		event_type,
		_state_id(next_state, "phase_id"),
		_state_id(next_state, "scene_id"),
		action_id
	)
	transition["checkpoint"] = JourneyFlowSystem.make_checkpoint(
		checkpoint_id,
		{"scene_id": JourneyFlowSystem.SCENE_SCAR_GATE}
	)
	return transition


func _process_session(entity: Entity) -> void:
	var queue := entity.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	var owned_events: Array[Dictionary] = []
	var retained_events: Array[Dictionary] = []
	for item in queue.items:
		var event_copy: Dictionary = item.duplicate(true)
		if _as_string_name(item.get("kind", &"")) == EVENT_KIND_JUDGMENT_INTENT:
			owned_events.append(event_copy)
		else:
			retained_events.append(event_copy)

	var state := _state_from_entity(entity)
	var checkpoints: Array[Dictionary] = []
	for event in owned_events:
		var transition := simulate_event(state, event, _action_labels)
		state = transition["state"]
		var event_result: Dictionary = transition["result"]
		_last_results.append(event_result.duplicate(true))
		var checkpoint: Dictionary = transition["checkpoint"]
		if not checkpoint.is_empty():
			checkpoints.append(checkpoint.duplicate(true))

	_apply_state_to_entity(entity, state)
	queue.items.clear()
	queue.items.append_array(retained_events)
	queue.items.append_array(checkpoints)


func _state_from_entity(entity: Entity) -> Dictionary:
	var phase := entity.get_component(C_JourneyPhase) as C_JourneyPhase
	var scene := entity.get_component(C_SceneProgress) as C_SceneProgress
	var judgment := entity.get_component(C_JudgmentRecord) as C_JudgmentRecord
	var inventory := entity.get_component(C_MethodInventory) as C_MethodInventory
	var eligibility := entity.get_component(C_EligibilityState) as C_EligibilityState
	return create_simulation_state(
		phase.phase_id,
		scene.scene_id,
		judgment.scene_id,
		judgment.pending_action,
		judgment.initial_action,
		judgment.method_id,
		inventory.method_ids,
		eligibility.scene_id,
		eligibility.eligible_method_ids,
		judgment.final_action
	)


func _apply_state_to_entity(entity: Entity, state: Dictionary) -> void:
	var judgment := entity.get_component(C_JudgmentRecord) as C_JudgmentRecord
	judgment.scene_id = _state_id(state, "record_scene_id")
	judgment.pending_action = _state_id(state, "pending_action")
	judgment.initial_action = _state_id(state, "initial_action")
	judgment.method_id = _state_id(state, "method_id")
	judgment.final_action = _state_id(state, "final_action")


static func _simulate_use_method_event(
	state: Dictionary,
	event_kind: StringName,
	event_type: StringName,
	payload: Dictionary
) -> Dictionary:
	var result := _result(
		false,
		RESULT_INVALID_PAYLOAD,
		event_kind,
		event_type,
		_state_id(state, "phase_id"),
		_state_id(state, "scene_id"),
		&""
	)
	var transition := {
		"state": state,
		"result": result,
		"checkpoint": {},
	}
	if payload.size() != 1 or not payload.has("method_id"):
		return transition
	var method_id := _as_string_name(payload["method_id"])
	result["method_id"] = method_id
	if method_id == &"":
		return transition
	if _state_id(state, "phase_id") != JourneyFlowSystem.PHASE_SCAR_GATE_FINAL:
		result["code"] = RESULT_WRONG_PHASE
		return transition
	if _state_id(state, "scene_id") != JourneyFlowSystem.SCENE_SCAR_GATE:
		result["code"] = RESULT_WRONG_SCENE
		return transition
	if (
		_state_id(state, "record_scene_id") != JourneyFlowSystem.SCENE_SCAR_GATE
		or _state_id(state, "initial_action") == &""
	):
		result["code"] = RESULT_INVALID_SESSION_STATE
		return transition
	if _state_id(state, "method_id") != &"":
		result["code"] = RESULT_METHOD_ALREADY_USED
		return transition
	var held_method_ids: Array = state.get("method_ids", [])
	if held_method_ids.size() != 1 or _as_string_name(held_method_ids[0]) != method_id:
		result["code"] = RESULT_METHOD_NOT_HELD
		return transition
	if (
		_state_id(state, "eligibility_scene_id")
		!= JourneyFlowSystem.SCENE_SCAR_GATE
	):
		result["code"] = RESULT_ELIGIBILITY_SCENE_MISMATCH
		return transition
	if not _array_has_id(state.get("eligible_method_ids", []), method_id):
		result["code"] = RESULT_METHOD_NOT_ELIGIBLE
		return transition

	state["method_id"] = method_id
	transition["result"] = _result(
		true,
		RESULT_ACCEPTED,
		event_kind,
		event_type,
		_state_id(state, "phase_id"),
		_state_id(state, "scene_id"),
		&""
	)
	transition["result"]["method_id"] = method_id
	return transition


func _load_action_labels() -> void:
	_action_labels.clear()
	_repository_errors.clear()
	var repository := ContentRepository.new()
	if not repository.load_all():
		_repository_errors = repository.get_errors()
		return
	var scene := repository.get_scene_requirement(JourneyFlowSystem.SCENE_SCAR_GATE)
	if scene == null:
		_repository_errors.append("missing scar_gate scene requirement")
		return
	_action_labels = scene.action_labels.duplicate(true)


static func _is_valid_action(
	action_id: StringName,
	action_labels: Dictionary
) -> bool:
	if action_id == &"":
		return false
	for authored_action_id in action_labels.keys():
		if _as_string_name(authored_action_id) == action_id:
			return true
	return false


static func _is_valid_final_session(
	state: Dictionary,
	action_labels: Dictionary
) -> bool:
	return (
		_state_id(state, "record_scene_id") == JourneyFlowSystem.SCENE_SCAR_GATE
		and _is_valid_action(_state_id(state, "initial_action"), action_labels)
		and _state_id(state, "method_id") != &""
	)


static func _array_has_id(values: Array, expected: StringName) -> bool:
	for value in values:
		if _as_string_name(value) == expected:
			return true
	return false


static func _result(
	accepted: bool,
	code: StringName,
	event_kind: StringName,
	event_type: StringName,
	phase_id: StringName,
	scene_id: StringName,
	action_id: StringName
) -> Dictionary:
	return {
		"accepted": accepted,
		"code": code,
		"event_kind": event_kind,
		"event_type": event_type,
		"phase_id": phase_id,
		"scene_id": scene_id,
		"action_id": action_id,
	}


static func _state_id(state: Dictionary, key: String) -> StringName:
	return _as_string_name(state.get(key, &""))


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
