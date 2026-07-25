class_name RouteOutcomeSystem
extends System

const LOGIC_GROUP := "logic"

const EVENT_KIND_ROUTE_OUTCOME_INTENT := &"route_outcome_intent"
const INTENT_COMPLETE_ROUTE_OUTCOME := &"complete_route_outcome"

const RESULT_ACCEPTED := &"accepted"
const RESULT_INVALID_EVENT := &"invalid_event"
const RESULT_UNKNOWN_EVENT_KIND := &"unknown_event_kind"
const RESULT_UNKNOWN_OUTCOME_INTENT := &"unknown_outcome_intent"
const RESULT_INVALID_PAYLOAD := &"invalid_payload"
const RESULT_WRONG_PHASE := &"wrong_phase"
const RESULT_OUTCOME_NOT_READY := &"outcome_not_ready"
const RESULT_COMPLETION_ALREADY_REQUESTED := &"completion_already_requested"

const ROUTE_MARK_KEYS := {
	&"obey_stop": &"route_mark.obey_stop",
	&"cross_carefully": &"route_mark.cross_carefully",
	&"defer_judgment": &"route_mark.defer_judgment",
}

var _last_results: Array[Dictionary] = []


func deps() -> Dictionary[int, Array]:
	return {
		Runs.After: [MethodLensSystem],
		Runs.Before: [],
	}


func query() -> QueryBuilder:
	return q.with_all([
		C_JourneyPhase,
		C_JourneyIntentQueue,
		C_JudgmentRecord,
		C_RouteOutcome,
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


static func make_route_outcome_intent(
	intent_id: StringName,
	payload: Dictionary = {}
) -> Dictionary:
	return {
		"kind": EVENT_KIND_ROUTE_OUTCOME_INTENT,
		"type": intent_id,
		"payload": payload.duplicate(true),
	}


static func make_complete_route_outcome() -> Dictionary:
	return make_route_outcome_intent(INTENT_COMPLETE_ROUTE_OUTCOME)


static func route_mark_for_final_action(final_action: StringName) -> StringName:
	return _as_string_name(ROUTE_MARK_KEYS.get(final_action, &""))


static func create_simulation_state(
	phase_id: StringName = JourneyFlowSystem.PHASE_TITLE,
	final_action: StringName = &"",
	outcome_final_action: StringName = &"",
	route_mark_key: StringName = &"",
	completion_requested: bool = false
) -> Dictionary:
	return {
		"phase_id": phase_id,
		"final_action": final_action,
		"outcome_final_action": outcome_final_action,
		"route_mark_key": route_mark_key,
		"completion_requested": completion_requested,
	}


static func simulate_materialize(state: Dictionary) -> Dictionary:
	var next_state := state.duplicate(true)
	if _state_id(next_state, "phase_id") != JourneyFlowSystem.PHASE_ROUTE_OUTCOME:
		return next_state
	var final_action := _state_id(next_state, "final_action")
	var route_mark_key := route_mark_for_final_action(final_action)
	if route_mark_key == &"":
		next_state["outcome_final_action"] = &""
		next_state["route_mark_key"] = &""
		return next_state
	next_state["outcome_final_action"] = final_action
	next_state["route_mark_key"] = route_mark_key
	return next_state


static func simulate_complete_route_outcome(state: Dictionary) -> Dictionary:
	return simulate_event(state, make_complete_route_outcome())


static func simulate_event(state: Dictionary, event: Dictionary) -> Dictionary:
	var next_state := state.duplicate(true)
	var result := _result(false, RESULT_INVALID_EVENT, &"", &"")
	var transition := {
		"state": next_state,
		"result": result,
		"checkpoint": {},
	}
	if not event.has("kind") or not event.has("type"):
		return transition
	if typeof(event.get("payload", {})) != TYPE_DICTIONARY:
		return transition

	var event_kind := _as_string_name(event["kind"])
	var event_type := _as_string_name(event["type"])
	result["event_kind"] = event_kind
	result["event_type"] = event_type
	if event_kind != EVENT_KIND_ROUTE_OUTCOME_INTENT:
		result["code"] = RESULT_UNKNOWN_EVENT_KIND
		return transition
	if event_type != INTENT_COMPLETE_ROUTE_OUTCOME:
		result["code"] = RESULT_UNKNOWN_OUTCOME_INTENT
		return transition
	if not event.get("payload", {}).is_empty():
		result["code"] = RESULT_INVALID_PAYLOAD
		return transition
	if _state_id(next_state, "phase_id") != JourneyFlowSystem.PHASE_ROUTE_OUTCOME:
		result["code"] = RESULT_WRONG_PHASE
		return transition
	if bool(next_state.get("completion_requested", false)):
		result["code"] = RESULT_COMPLETION_ALREADY_REQUESTED
		return transition
	var final_action := _state_id(next_state, "final_action")
	var route_mark_key := route_mark_for_final_action(final_action)
	if (
		route_mark_key == &""
		or _state_id(next_state, "outcome_final_action") != final_action
		or _state_id(next_state, "route_mark_key") != route_mark_key
	):
		result["code"] = RESULT_OUTCOME_NOT_READY
		return transition

	next_state["completion_requested"] = true
	transition["result"] = _result(
		true,
		RESULT_ACCEPTED,
		event_kind,
		event_type
	)
	transition["checkpoint"] = JourneyFlowSystem.make_checkpoint(
		JourneyFlowSystem.CHECKPOINT_ROUTE_OUTCOME_COMPLETED,
		{"scene_id": JourneyFlowSystem.SCENE_SCAR_GATE}
	)
	return transition


func _process_session(entity: Entity) -> void:
	var queue := entity.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	var state := simulate_materialize(_state_from_entity(entity))
	_apply_state_to_entity(entity, state)

	var owned_events: Array[Dictionary] = []
	var retained_events: Array[Dictionary] = []
	for item in queue.items:
		var event_copy: Dictionary = item.duplicate(true)
		if _as_string_name(item.get("kind", &"")) == EVENT_KIND_ROUTE_OUTCOME_INTENT:
			owned_events.append(event_copy)
		else:
			retained_events.append(event_copy)

	var checkpoints: Array[Dictionary] = []
	for event in owned_events:
		var transition := simulate_event(state, event)
		state = transition["state"]
		_last_results.append(transition["result"].duplicate(true))
		var checkpoint: Dictionary = transition["checkpoint"]
		if not checkpoint.is_empty():
			checkpoints.append(checkpoint.duplicate(true))

	queue.items.clear()
	queue.items.append_array(retained_events)
	queue.items.append_array(checkpoints)


func _state_from_entity(entity: Entity) -> Dictionary:
	var phase := entity.get_component(C_JourneyPhase) as C_JourneyPhase
	var judgment := entity.get_component(C_JudgmentRecord) as C_JudgmentRecord
	var outcome := entity.get_component(C_RouteOutcome) as C_RouteOutcome
	return create_simulation_state(
		phase.phase_id,
		judgment.final_action,
		outcome.final_action,
		outcome.route_mark_key
	)


func _apply_state_to_entity(entity: Entity, state: Dictionary) -> void:
	var outcome := entity.get_component(C_RouteOutcome) as C_RouteOutcome
	outcome.final_action = _state_id(state, "outcome_final_action")
	outcome.route_mark_key = _state_id(state, "route_mark_key")


static func _result(
	accepted: bool,
	code: StringName,
	event_kind: StringName,
	event_type: StringName
) -> Dictionary:
	return {
		"accepted": accepted,
		"code": code,
		"event_kind": event_kind,
		"event_type": event_type,
	}


static func _state_id(state: Dictionary, key: String) -> StringName:
	return _as_string_name(state.get(key, &""))


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
