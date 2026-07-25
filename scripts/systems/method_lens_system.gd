class_name MethodLensSystem
extends System

const LOGIC_GROUP := "logic"

const EVENT_KIND_LENS_INTENT := &"lens_intent"
const INTENT_ACTIVATE_METHOD := &"activate_method"
const INTENT_REVEAL_PERSPECTIVE := &"reveal_perspective"

const RESULT_ACCEPTED := &"accepted"
const RESULT_INVALID_EVENT := &"invalid_event"
const RESULT_UNKNOWN_EVENT_KIND := &"unknown_event_kind"
const RESULT_UNKNOWN_LENS_INTENT := &"unknown_lens_intent"
const RESULT_INVALID_PAYLOAD := &"invalid_payload"
const RESULT_WRONG_PHASE := &"wrong_phase"
const RESULT_WRONG_SCENE := &"wrong_scene"
const RESULT_METHOD_NOT_HELD := &"method_not_held"
const RESULT_ELIGIBILITY_SCENE_MISMATCH := &"eligibility_scene_mismatch"
const RESULT_METHOD_NOT_ELIGIBLE := &"method_not_eligible"
const RESULT_MISSING_ELIGIBILITY_REASON := &"missing_eligibility_reason"
const RESULT_MISSING_AUTHORED_COPY := &"missing_authored_copy"
const RESULT_REASON_KEY_MISMATCH := &"reason_key_mismatch"
const RESULT_ALREADY_ACTIVATED := &"already_activated"
const RESULT_NOT_ACTIVATED := &"not_activated"
const RESULT_ALREADY_REVEALED := &"already_revealed"

var _content_repository: ContentRepository = null
var _repository_errors: Array[String] = []
var _last_results: Array[Dictionary] = []


func setup() -> void:
	_load_content_repository()


func deps() -> Dictionary[int, Array]:
	return {
		Runs.After: [JudgmentSystem],
		Runs.Before: [],
	}


func query() -> QueryBuilder:
	return q.with_all([
		C_JourneyPhase,
		C_JourneyIntentQueue,
		C_MethodInventory,
		C_EligibilityState,
		C_SceneProgress,
		C_LensPresentationState,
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


func get_repository_errors() -> Array[String]:
	var result: Array[String] = []
	result.append_array(_repository_errors)
	return result


static func make_lens_intent(
	intent_id: StringName,
	payload: Dictionary = {}
) -> Dictionary:
	return {
		"kind": EVENT_KIND_LENS_INTENT,
		"type": intent_id,
		"payload": payload.duplicate(true),
	}


static func make_activate_method(method_id: StringName) -> Dictionary:
	return make_lens_intent(
		INTENT_ACTIVATE_METHOD,
		{"method_id": method_id}
	)


static func make_reveal_perspective() -> Dictionary:
	return make_lens_intent(INTENT_REVEAL_PERSPECTIVE)


static func create_simulation_state(
	phase_id: StringName = JourneyFlowSystem.PHASE_METHOD_LENS,
	scene_id: StringName = JourneyFlowSystem.SCENE_SCAR_GATE,
	held_method_ids: Array[StringName] = [],
	eligibility_scene_id: StringName = &"",
	eligible_method_ids: Array[StringName] = [],
	reason_copy_keys: Dictionary = {},
	reason_key: StringName = &"",
	observation_key: StringName = &"",
	question_key: StringName = &"",
	revealed: bool = false
) -> Dictionary:
	return {
		"phase_id": phase_id,
		"scene_id": scene_id,
		"method_ids": held_method_ids.duplicate(),
		"eligibility_scene_id": eligibility_scene_id,
		"eligible_method_ids": eligible_method_ids.duplicate(),
		"reason_copy_keys": reason_copy_keys.duplicate(true),
		"reason_key": reason_key,
		"observation_key": observation_key,
		"question_key": question_key,
		"revealed": revealed,
	}


static func simulate_activate_method(
	state: Dictionary,
	method_id: StringName,
	authored_copy: MethodSceneCopy
) -> Dictionary:
	return simulate_event(state, make_activate_method(method_id), authored_copy)


static func simulate_reveal_perspective(
	state: Dictionary,
	authored_copy: MethodSceneCopy
) -> Dictionary:
	return simulate_event(state, make_reveal_perspective(), authored_copy)


static func simulate_event(
	state: Dictionary,
	event: Dictionary,
	authored_copy: MethodSceneCopy
) -> Dictionary:
	var next_state: Dictionary = state.duplicate(true)
	var result := _result(
		false,
		RESULT_INVALID_EVENT,
		&"",
		&"",
		_state_id(next_state, "phase_id"),
		_state_id(next_state, "scene_id"),
		&""
	)
	var handoff_events: Array[Dictionary] = []
	var transition := {
		"state": next_state,
		"result": result,
		"handoff_events": handoff_events,
	}

	if not event.has("kind") or not event.has("type"):
		return transition
	if typeof(event.get("payload", {})) != TYPE_DICTIONARY:
		return transition

	var event_kind := _as_string_name(event["kind"])
	var event_type := _as_string_name(event["type"])
	result["event_kind"] = event_kind
	result["event_type"] = event_type
	if event_kind != EVENT_KIND_LENS_INTENT:
		result["code"] = RESULT_UNKNOWN_EVENT_KIND
		return transition
	if event_type not in [INTENT_ACTIVATE_METHOD, INTENT_REVEAL_PERSPECTIVE]:
		result["code"] = RESULT_UNKNOWN_LENS_INTENT
		return transition
	if _state_id(next_state, "phase_id") != JourneyFlowSystem.PHASE_METHOD_LENS:
		result["code"] = RESULT_WRONG_PHASE
		return transition
	if _state_id(next_state, "scene_id") != JourneyFlowSystem.SCENE_SCAR_GATE:
		result["code"] = RESULT_WRONG_SCENE
		return transition

	var payload: Dictionary = event.get("payload", {})
	var method_id := &""
	if event_type == INTENT_ACTIVATE_METHOD:
		if payload.size() != 1 or not payload.has("method_id"):
			result["code"] = RESULT_INVALID_PAYLOAD
			return transition
		method_id = _as_string_name(payload["method_id"])
		if method_id == &"":
			result["code"] = RESULT_INVALID_PAYLOAD
			return transition
	else:
		if not payload.is_empty():
			result["code"] = RESULT_INVALID_PAYLOAD
			return transition
		method_id = _single_held_method(next_state)
	result["method_id"] = method_id

	var validation_code := _validate_session_method(
		next_state,
		method_id,
		authored_copy
	)
	if validation_code != RESULT_ACCEPTED:
		result["code"] = validation_code
		return transition

	if event_type == INTENT_ACTIVATE_METHOD:
		if _has_activation_state(next_state):
			result["code"] = RESULT_ALREADY_ACTIVATED
			return transition
		next_state["reason_key"] = authored_copy.reason_key
		next_state["observation_key"] = authored_copy.observation_key
		next_state["question_key"] = authored_copy.question_key
		next_state["revealed"] = false
	else:
		if not _matches_activated_copy(next_state, authored_copy):
			result["code"] = RESULT_NOT_ACTIVATED
			return transition
		if bool(next_state.get("revealed", false)):
			result["code"] = RESULT_ALREADY_REVEALED
			return transition
		next_state["revealed"] = true
		handoff_events.append(JudgmentSystem.make_use_method(method_id))
		handoff_events.append(
			JourneyFlowSystem.make_checkpoint(
				JourneyFlowSystem.CHECKPOINT_METHOD_LENS_COMPLETED,
				{
					"scene_id": JourneyFlowSystem.SCENE_SCAR_GATE,
					"method_id": method_id,
				}
			)
		)

	transition["result"] = _result(
		true,
		RESULT_ACCEPTED,
		event_kind,
		event_type,
		_state_id(next_state, "phase_id"),
		_state_id(next_state, "scene_id"),
		method_id
	)
	return transition


func _process_session(entity: Entity) -> void:
	var queue := entity.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	var owned_events: Array[Dictionary] = []
	var retained_events: Array[Dictionary] = []
	for item in queue.items:
		var event_copy: Dictionary = item.duplicate(true)
		if _as_string_name(item.get("kind", &"")) == EVENT_KIND_LENS_INTENT:
			owned_events.append(event_copy)
		else:
			retained_events.append(event_copy)

	var state := _state_from_entity(entity)
	var handoff_events: Array[Dictionary] = []
	for event in owned_events:
		var method_id := _method_id_for_event(state, event)
		var authored_copy := _find_authored_copy(method_id, _state_id(state, "scene_id"))
		var transition := simulate_event(state, event, authored_copy)
		state = transition["state"]
		var event_result: Dictionary = transition["result"]
		_last_results.append(event_result.duplicate(true))
		for handoff in transition["handoff_events"]:
			handoff_events.append(handoff.duplicate(true))

	_apply_state_to_entity(entity, state)
	queue.items.clear()
	queue.items.append_array(retained_events)
	queue.items.append_array(handoff_events)


func _state_from_entity(entity: Entity) -> Dictionary:
	var phase := entity.get_component(C_JourneyPhase) as C_JourneyPhase
	var inventory := entity.get_component(C_MethodInventory) as C_MethodInventory
	var eligibility := entity.get_component(C_EligibilityState) as C_EligibilityState
	var scene := entity.get_component(C_SceneProgress) as C_SceneProgress
	var lens := entity.get_component(C_LensPresentationState) as C_LensPresentationState
	return create_simulation_state(
		phase.phase_id,
		scene.scene_id,
		inventory.method_ids,
		eligibility.scene_id,
		eligibility.eligible_method_ids,
		eligibility.reason_copy_keys,
		lens.reason_key,
		lens.observation_key,
		lens.question_key,
		lens.revealed
	)


func _apply_state_to_entity(entity: Entity, state: Dictionary) -> void:
	var lens := entity.get_component(C_LensPresentationState) as C_LensPresentationState
	lens.reason_key = _state_id(state, "reason_key")
	lens.observation_key = _state_id(state, "observation_key")
	lens.question_key = _state_id(state, "question_key")
	lens.revealed = bool(state.get("revealed", false))


func _find_authored_copy(
	method_id: StringName,
	scene_id: StringName
) -> MethodSceneCopy:
	if _content_repository == null:
		_load_content_repository()
	if _content_repository == null or method_id == &"" or scene_id == &"":
		return null
	return _content_repository.find_method_scene_copy(method_id, scene_id)


func _load_content_repository() -> void:
	var repository := ContentRepository.new()
	if repository.load_all():
		_content_repository = repository
		_repository_errors.clear()
		return
	_content_repository = null
	_repository_errors = repository.get_errors()


static func _method_id_for_event(
	state: Dictionary,
	event: Dictionary
) -> StringName:
	if _as_string_name(event.get("type", &"")) == INTENT_ACTIVATE_METHOD:
		var payload: Variant = event.get("payload", {})
		if typeof(payload) == TYPE_DICTIONARY:
			var payload_dictionary: Dictionary = payload
			return _as_string_name(payload_dictionary.get("method_id", &""))
	return _single_held_method(state)


static func _validate_session_method(
	state: Dictionary,
	method_id: StringName,
	authored_copy: MethodSceneCopy
) -> StringName:
	var held_method_ids: Array = state.get("method_ids", [])
	if held_method_ids.size() != 1 or method_id == &"":
		return RESULT_METHOD_NOT_HELD
	if _as_string_name(held_method_ids[0]) != method_id:
		return RESULT_METHOD_NOT_HELD
	if (
		_state_id(state, "eligibility_scene_id")
		!= JourneyFlowSystem.SCENE_SCAR_GATE
	):
		return RESULT_ELIGIBILITY_SCENE_MISMATCH
	if not _array_has_id(state.get("eligible_method_ids", []), method_id):
		return RESULT_METHOD_NOT_ELIGIBLE
	var reason_copy_keys: Dictionary = state.get("reason_copy_keys", {})
	var eligible_reason_key := _dictionary_id_value(reason_copy_keys, method_id)
	if eligible_reason_key == &"":
		return RESULT_MISSING_ELIGIBILITY_REASON
	if (
		authored_copy == null
		or authored_copy.method_id != method_id
		or authored_copy.scene_id != JourneyFlowSystem.SCENE_SCAR_GATE
	):
		return RESULT_MISSING_AUTHORED_COPY
	if authored_copy.reason_key != eligible_reason_key:
		return RESULT_REASON_KEY_MISMATCH
	return RESULT_ACCEPTED


static func _has_activation_state(state: Dictionary) -> bool:
	return (
		_state_id(state, "reason_key") != &""
		or _state_id(state, "observation_key") != &""
		or _state_id(state, "question_key") != &""
		or bool(state.get("revealed", false))
	)


static func _matches_activated_copy(
	state: Dictionary,
	authored_copy: MethodSceneCopy
) -> bool:
	if authored_copy == null:
		return false
	return (
		_state_id(state, "reason_key") == authored_copy.reason_key
		and _state_id(state, "observation_key") == authored_copy.observation_key
		and _state_id(state, "question_key") == authored_copy.question_key
		and authored_copy.reason_key != &""
		and authored_copy.observation_key != &""
		and authored_copy.question_key != &""
	)


static func _single_held_method(state: Dictionary) -> StringName:
	var method_ids: Array = state.get("method_ids", [])
	if method_ids.size() != 1:
		return &""
	return _as_string_name(method_ids[0])


static func _array_has_id(values: Array, expected: StringName) -> bool:
	for value in values:
		if _as_string_name(value) == expected:
			return true
	return false


static func _dictionary_id_value(
	values: Dictionary,
	expected: StringName
) -> StringName:
	for key in values.keys():
		if _as_string_name(key) == expected:
			return _as_string_name(values[key])
	return &""


static func _result(
	accepted: bool,
	code: StringName,
	event_kind: StringName,
	event_type: StringName,
	phase_id: StringName,
	scene_id: StringName,
	method_id: StringName
) -> Dictionary:
	return {
		"accepted": accepted,
		"code": code,
		"event_kind": event_kind,
		"event_type": event_type,
		"phase_id": phase_id,
		"scene_id": scene_id,
		"method_id": method_id,
	}


static func _state_id(state: Dictionary, key: String) -> StringName:
	return _as_string_name(state.get(key, &""))


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
