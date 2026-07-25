class_name JourneyFlowSystem
extends System

signal session_reset_requested(target_phase: StringName)

const LOGIC_GROUP := "logic"

const EVENT_KIND_UI_INTENT := &"ui_intent"
const EVENT_KIND_CHECKPOINT := &"checkpoint"

const INTENT_START_JOURNEY := &"start_journey"
const INTENT_ADVANCE_PROLOGUE := &"advance_prologue"
const INTENT_COMMIT_ROUTE := &"commit_route"
const INTENT_TOGGLE_PAUSE := &"toggle_pause"
const INTENT_CONTINUE_JOURNEY := &"continue_journey"
const INTENT_RESTART_JOURNEY := &"restart_journey"
const INTENT_CANCEL_RESTART := &"cancel_restart"
const INTENT_CONFIRM_RESTART := &"confirm_restart"
const INTENT_RETURN_TITLE := &"return_title"

const LIFECYCLE_INTENTS := [
	INTENT_TOGGLE_PAUSE,
	INTENT_CONTINUE_JOURNEY,
	INTENT_RESTART_JOURNEY,
	INTENT_CANCEL_RESTART,
	INTENT_CONFIRM_RESTART,
	INTENT_RETURN_TITLE,
]

const CHECKPOINT_GUIDE_ENCOUNTER_COMPLETED := &"guide_encounter_completed"
const CHECKPOINT_GUIDE_REWARD_COMPLETED := &"guide_reward_completed"
const CHECKPOINT_ROUTE_TRAVEL_COMPLETED := &"route_travel_completed"
const CHECKPOINT_INITIAL_JUDGMENT_COMMITTED := &"initial_judgment_committed"
const CHECKPOINT_METHOD_LENS_COMPLETED := &"method_lens_completed"
const CHECKPOINT_FINAL_JUDGMENT_COMMITTED := &"final_judgment_committed"
const CHECKPOINT_ROUTE_OUTCOME_COMPLETED := &"route_outcome_completed"

const PHASE_TITLE := &"title"
const PHASE_PROLOGUE_1 := &"prologue_1"
const PHASE_PROLOGUE_2 := &"prologue_2"
const PHASE_MAP := &"map"
const PHASE_GUIDE_ENCOUNTER := &"guide_encounter"
const PHASE_GUIDE_REWARD := &"guide_reward"
const PHASE_ROUTE_TRAVEL := &"route_travel"
const PHASE_SCAR_GATE_INITIAL := &"scar_gate_initial"
const PHASE_METHOD_LENS := &"method_lens"
const PHASE_SCAR_GATE_FINAL := &"scar_gate_final"
const PHASE_ROUTE_OUTCOME := &"route_outcome"
const PHASE_TRAVEL_NOTE := &"travel_note"

const SCENE_SCAR_GATE := &"scar_gate"

const PHASE_PATH := [
	PHASE_TITLE,
	PHASE_PROLOGUE_1,
	PHASE_PROLOGUE_2,
	PHASE_MAP,
	PHASE_GUIDE_ENCOUNTER,
	PHASE_GUIDE_REWARD,
	PHASE_ROUTE_TRAVEL,
	PHASE_SCAR_GATE_INITIAL,
	PHASE_METHOD_LENS,
	PHASE_SCAR_GATE_FINAL,
	PHASE_ROUTE_OUTCOME,
	PHASE_TRAVEL_NOTE,
]

const ROUTE_BUNDLES := {
	&"azen": {
		"guide_id": &"azen",
		"route_id": &"azen_route",
		"method_id": &"wenxi",
		"unchosen_guide_id": &"liqing",
	},
	&"liqing": {
		"guide_id": &"liqing",
		"route_id": &"liqing_route",
		"method_id": &"yanhen",
		"unchosen_guide_id": &"azen",
	},
}

const LEGAL_TRANSITIONS := {
	PHASE_TITLE: {
		EVENT_KIND_UI_INTENT: {INTENT_START_JOURNEY: PHASE_PROLOGUE_1},
	},
	PHASE_PROLOGUE_1: {
		EVENT_KIND_UI_INTENT: {INTENT_ADVANCE_PROLOGUE: PHASE_PROLOGUE_2},
	},
	PHASE_PROLOGUE_2: {
		EVENT_KIND_UI_INTENT: {INTENT_ADVANCE_PROLOGUE: PHASE_MAP},
	},
	PHASE_MAP: {
		EVENT_KIND_UI_INTENT: {INTENT_COMMIT_ROUTE: PHASE_GUIDE_ENCOUNTER},
	},
	PHASE_GUIDE_ENCOUNTER: {
		EVENT_KIND_CHECKPOINT: {
			CHECKPOINT_GUIDE_ENCOUNTER_COMPLETED: PHASE_GUIDE_REWARD,
		},
	},
	PHASE_GUIDE_REWARD: {
		EVENT_KIND_CHECKPOINT: {
			CHECKPOINT_GUIDE_REWARD_COMPLETED: PHASE_ROUTE_TRAVEL,
		},
	},
	PHASE_ROUTE_TRAVEL: {
		EVENT_KIND_CHECKPOINT: {
			CHECKPOINT_ROUTE_TRAVEL_COMPLETED: PHASE_SCAR_GATE_INITIAL,
		},
	},
	PHASE_SCAR_GATE_INITIAL: {
		EVENT_KIND_CHECKPOINT: {
			CHECKPOINT_INITIAL_JUDGMENT_COMMITTED: PHASE_METHOD_LENS,
		},
	},
	PHASE_METHOD_LENS: {
		EVENT_KIND_CHECKPOINT: {
			CHECKPOINT_METHOD_LENS_COMPLETED: PHASE_SCAR_GATE_FINAL,
		},
	},
	PHASE_SCAR_GATE_FINAL: {
		EVENT_KIND_CHECKPOINT: {
			CHECKPOINT_FINAL_JUDGMENT_COMMITTED: PHASE_ROUTE_OUTCOME,
		},
	},
	PHASE_ROUTE_OUTCOME: {
		EVENT_KIND_CHECKPOINT: {
			CHECKPOINT_ROUTE_OUTCOME_COMPLETED: PHASE_TRAVEL_NOTE,
		},
	},
}

const CHECKPOINT_SOURCE_PHASES := {
	CHECKPOINT_GUIDE_ENCOUNTER_COMPLETED: PHASE_GUIDE_ENCOUNTER,
	CHECKPOINT_GUIDE_REWARD_COMPLETED: PHASE_GUIDE_REWARD,
	CHECKPOINT_ROUTE_TRAVEL_COMPLETED: PHASE_ROUTE_TRAVEL,
	CHECKPOINT_INITIAL_JUDGMENT_COMMITTED: PHASE_SCAR_GATE_INITIAL,
	CHECKPOINT_METHOD_LENS_COMPLETED: PHASE_METHOD_LENS,
	CHECKPOINT_FINAL_JUDGMENT_COMMITTED: PHASE_SCAR_GATE_FINAL,
	CHECKPOINT_ROUTE_OUTCOME_COMPLETED: PHASE_ROUTE_OUTCOME,
}

var _content_repository: ContentRepository = null
var _repository_errors: Array[String] = []
var _last_results: Array[Dictionary] = []


func setup() -> void:
	_load_content_repository()


func query() -> QueryBuilder:
	return q.with_all([
		C_JourneyPhase,
		C_JourneyIntentQueue,
		C_RouteChoice,
		C_MethodInventory,
		C_SceneProgress,
		C_EligibilityState,
		C_PauseState,
		C_AudioState,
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


func get_last_result() -> Dictionary:
	if _last_results.is_empty():
		return {}
	return _last_results.back().duplicate(true)


static func make_ui_intent(intent_id: StringName, payload: Dictionary = {}) -> Dictionary:
	return {
		"kind": EVENT_KIND_UI_INTENT,
		"type": intent_id,
		"payload": payload.duplicate(true),
	}


static func make_checkpoint(
	checkpoint_id: StringName,
	payload: Dictionary = {}
) -> Dictionary:
	return {
		"kind": EVENT_KIND_CHECKPOINT,
		"type": checkpoint_id,
		"payload": payload.duplicate(true),
	}


static func create_simulation_state() -> Dictionary:
	var method_ids: Array[StringName] = []
	var eligible_method_ids: Array[StringName] = []
	return {
		"phase_id": PHASE_TITLE,
		"entered_at_ms": 0,
		"guide_id": &"",
		"route_id": &"",
		"unchosen_guide_id": &"",
		"method_ids": method_ids,
		"scene_id": &"",
		"scene_completed": false,
		"eligibility_scene_id": &"",
		"eligible_method_ids": eligible_method_ids,
		"reason_copy_keys": {},
		"paused": false,
		"restart_confirmation_open": false,
		"muted": false,
		"user_gesture_received": false,
		"reset_pending": false,
	}


static func simulate_intent(
	state: Dictionary,
	intent_id: StringName,
	payload: Dictionary = {}
) -> Dictionary:
	return simulate_event(state, make_ui_intent(intent_id, payload))


static func simulate_checkpoint(
	state: Dictionary,
	checkpoint_id: StringName,
	payload: Dictionary = {},
	eligibility_context: Dictionary = {}
) -> Dictionary:
	return simulate_event(
		state,
		make_checkpoint(checkpoint_id, payload),
		eligibility_context
	)


static func simulate_event(
	state: Dictionary,
	event: Dictionary,
	eligibility_context: Dictionary = {}
) -> Dictionary:
	var next_state := state.duplicate(true)
	var from_phase := _state_id(next_state, "phase_id")
	var result := _result(false, &"invalid_event", &"", &"", from_phase, from_phase)

	if not event.has("kind") or not event.has("type"):
		return {"state": next_state, "result": result}
	if typeof(event.get("payload", {})) != TYPE_DICTIONARY:
		return {"state": next_state, "result": result}

	var event_kind := _as_string_name(event["kind"])
	var event_type := _as_string_name(event["type"])
	var payload: Dictionary = event.get("payload", {})
	result["event_kind"] = event_kind
	result["event_type"] = event_type

	if event_kind not in [EVENT_KIND_UI_INTENT, EVENT_KIND_CHECKPOINT]:
		result["code"] = &"unknown_event_kind"
		return {"state": next_state, "result": result}
	if event_kind == EVENT_KIND_UI_INTENT and not _is_known_intent(event_type):
		result["code"] = &"unknown_intent"
		return {"state": next_state, "result": result}
	if event_kind == EVENT_KIND_CHECKPOINT and not _is_known_checkpoint(event_type):
		result["code"] = &"unknown_checkpoint"
		return {"state": next_state, "result": result}
	if bool(next_state.get("reset_pending", false)):
		result["code"] = &"session_reset_pending"
		return {"state": next_state, "result": result}

	if event_kind == EVENT_KIND_UI_INTENT and event_type in LIFECYCLE_INTENTS:
		return _simulate_lifecycle_intent(
			next_state,
			event_type,
			payload,
			from_phase
		)
	if event_kind == EVENT_KIND_UI_INTENT and bool(next_state.get("paused", false)):
		result["code"] = &"paused"
		return {"state": next_state, "result": result}

	if (
		event_kind == EVENT_KIND_UI_INTENT
		and event_type == INTENT_COMMIT_ROUTE
		and _state_id(next_state, "route_id") != &""
	):
		result["code"] = &"route_already_committed"
		return {"state": next_state, "result": result}

	var next_phase := _next_phase(from_phase, event_kind, event_type)
	if next_phase == &"":
		result["code"] = _illegal_transition_code(from_phase, event_kind, event_type)
		return {"state": next_state, "result": result}

	var payload_code := _validate_payload(
		next_state,
		event_kind,
		event_type,
		payload,
		eligibility_context
	)
	if payload_code != &"accepted":
		result["code"] = payload_code
		return {"state": next_state, "result": result}

	_apply_accepted_event(next_state, event_type, payload, eligibility_context)
	next_state["phase_id"] = next_phase
	result = _result(
		true,
		&"accepted",
		event_kind,
		event_type,
		from_phase,
		next_phase
	)
	return {"state": next_state, "result": result}


static func _simulate_lifecycle_intent(
	state: Dictionary,
	event_type: StringName,
	payload: Dictionary,
	phase_id: StringName
) -> Dictionary:
	var result := _result(
		false,
		&"invalid_lifecycle_state",
		EVENT_KIND_UI_INTENT,
		event_type,
		phase_id,
		phase_id
	)
	if not payload.is_empty():
		result["code"] = &"invalid_payload"
		return {"state": state, "result": result}

	var paused := bool(state.get("paused", false))
	var confirmation_open := bool(
		state.get("restart_confirmation_open", false)
	)
	match event_type:
		INTENT_TOGGLE_PAUSE:
			if confirmation_open:
				result["code"] = &"restart_confirmation_open"
				return {"state": state, "result": result}
			state["paused"] = not paused
		INTENT_CONTINUE_JOURNEY:
			if not paused or confirmation_open:
				return {"state": state, "result": result}
			state["paused"] = false
		INTENT_RESTART_JOURNEY:
			if confirmation_open:
				result["code"] = &"restart_confirmation_open"
				return {"state": state, "result": result}
			state["paused"] = true
			state["restart_confirmation_open"] = true
		INTENT_CANCEL_RESTART:
			if not paused or not confirmation_open:
				return {"state": state, "result": result}
			state["restart_confirmation_open"] = false
		INTENT_CONFIRM_RESTART:
			if not paused or not confirmation_open:
				return {"state": state, "result": result}
			state["reset_pending"] = true
			result = _result(
				true,
				&"accepted",
				EVENT_KIND_UI_INTENT,
				event_type,
				phase_id,
				PHASE_PROLOGUE_1
			)
			result["reset_target"] = PHASE_PROLOGUE_1
			return {"state": state, "result": result}
		INTENT_RETURN_TITLE:
			state["reset_pending"] = true
			result = _result(
				true,
				&"accepted",
				EVENT_KIND_UI_INTENT,
				event_type,
				phase_id,
				PHASE_TITLE
			)
			result["reset_target"] = PHASE_TITLE
			return {"state": state, "result": result}
		_:
			result["code"] = &"unknown_intent"
			return {"state": state, "result": result}

	result["accepted"] = true
	result["code"] = &"accepted"
	return {"state": state, "result": result}


static func simulate_complete_route(
	guide_id: StringName,
	eligibility_context: Dictionary
) -> Dictionary:
	var state := create_simulation_state()
	var results: Array[Dictionary] = []
	var bundle := route_bundle_for_guide(guide_id)
	var events: Array[Dictionary] = [
		make_ui_intent(INTENT_START_JOURNEY),
		make_ui_intent(INTENT_ADVANCE_PROLOGUE),
		make_ui_intent(INTENT_ADVANCE_PROLOGUE),
		make_ui_intent(INTENT_COMMIT_ROUTE, bundle),
		make_checkpoint(
			CHECKPOINT_GUIDE_ENCOUNTER_COMPLETED,
			{"guide_id": bundle.get("guide_id", &"")}
		),
		make_checkpoint(
			CHECKPOINT_GUIDE_REWARD_COMPLETED,
			{"method_id": bundle.get("method_id", &"")}
		),
		make_checkpoint(
			CHECKPOINT_ROUTE_TRAVEL_COMPLETED,
			{
				"route_id": bundle.get("route_id", &""),
				"scene_id": SCENE_SCAR_GATE,
			}
		),
		make_checkpoint(
			CHECKPOINT_INITIAL_JUDGMENT_COMMITTED,
			{"scene_id": SCENE_SCAR_GATE}
		),
		make_checkpoint(
			CHECKPOINT_METHOD_LENS_COMPLETED,
			{
				"scene_id": SCENE_SCAR_GATE,
				"method_id": bundle.get("method_id", &""),
			}
		),
		make_checkpoint(
			CHECKPOINT_FINAL_JUDGMENT_COMMITTED,
			{"scene_id": SCENE_SCAR_GATE}
		),
		make_checkpoint(
			CHECKPOINT_ROUTE_OUTCOME_COMPLETED,
			{"scene_id": SCENE_SCAR_GATE}
		),
	]

	for event in events:
		var context := (
			eligibility_context
			if _as_string_name(event["type"]) == CHECKPOINT_ROUTE_TRAVEL_COMPLETED
			else {}
		)
		var transition := simulate_event(state, event, context)
		state = transition["state"]
		results.append(transition["result"])
	return {
		"accepted": _all_results_accepted(results),
		"state": state,
		"results": results,
	}


static func simulate_full_route(
	guide_id: StringName,
	eligibility_context: Dictionary
) -> Dictionary:
	return simulate_complete_route(guide_id, eligibility_context)


static func route_bundle_for_guide(guide_id: StringName) -> Dictionary:
	if not ROUTE_BUNDLES.has(guide_id):
		return {}
	return ROUTE_BUNDLES[guide_id].duplicate(true)


static func get_phase_path() -> Array[StringName]:
	var result: Array[StringName] = []
	for phase_id in PHASE_PATH:
		result.append(phase_id)
	return result


static func get_legal_transition_table() -> Dictionary:
	return LEGAL_TRANSITIONS.duplicate(true)


func _process_session(entity: Entity) -> void:
	var queue := entity.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	var owned_events: Array[Dictionary] = []
	var retained_events: Array[Dictionary] = []
	for item in queue.items:
		var event_copy: Dictionary = item.duplicate(true)
		var event_kind := _as_string_name(item.get("kind", &""))
		if event_kind in [EVENT_KIND_UI_INTENT, EVENT_KIND_CHECKPOINT]:
			owned_events.append(event_copy)
		else:
			retained_events.append(event_copy)
	queue.items.clear()
	queue.items.append_array(retained_events)

	var state := _state_from_entity(entity)
	for event in owned_events:
		var context: Dictionary = {}
		if (
			_as_string_name(event.get("kind", &"")) == EVENT_KIND_CHECKPOINT
			and _as_string_name(event.get("type", &""))
			== CHECKPOINT_ROUTE_TRAVEL_COMPLETED
		):
			context = _eligibility_context(state)
		var transition := simulate_event(state, event, context)
		state = transition["state"]
		var event_result: Dictionary = transition["result"]
		_last_results.append(event_result.duplicate(true))
		if event_result.get("accepted", false) and event_result.has("reset_target"):
			session_reset_requested.emit(event_result["reset_target"])

	_apply_state_to_entity(entity, state)


func _eligibility_context(state: Dictionary) -> Dictionary:
	if _content_repository == null:
		_load_content_repository()
	if _content_repository == null:
		return {
			"evaluated": false,
			"errors": _repository_errors.duplicate(),
		}

	var held_method_ids: Array[StringName] = []
	for method_id in state.get("method_ids", []):
		held_method_ids.append(StringName(method_id))
	var snapshot := MethodEligibilitySystem.simulate_eligibility(
		held_method_ids,
		_content_repository.get_scene_requirement(SCENE_SCAR_GATE),
		_content_repository.get_method_definitions(),
		_content_repository.get_method_scene_copies()
	)
	return {
		"evaluated": true,
		"scene_id": snapshot.scene_id,
		"eligible_method_ids": snapshot.eligible_method_ids.duplicate(),
		"reason_copy_keys": snapshot.reason_copy_keys.duplicate(true),
	}


func _load_content_repository() -> void:
	var repository := ContentRepository.new()
	if repository.load_all():
		_content_repository = repository
		_repository_errors.clear()
		return
	_content_repository = null
	_repository_errors = repository.get_errors()


func _state_from_entity(entity: Entity) -> Dictionary:
	var phase := entity.get_component(C_JourneyPhase) as C_JourneyPhase
	var route := entity.get_component(C_RouteChoice) as C_RouteChoice
	var inventory := entity.get_component(C_MethodInventory) as C_MethodInventory
	var scene := entity.get_component(C_SceneProgress) as C_SceneProgress
	var eligibility := entity.get_component(C_EligibilityState) as C_EligibilityState
	var pause := entity.get_component(C_PauseState) as C_PauseState
	var audio := entity.get_component(C_AudioState) as C_AudioState
	return {
		"phase_id": phase.phase_id,
		"entered_at_ms": phase.entered_at_ms,
		"guide_id": route.guide_id,
		"route_id": route.route_id,
		"unchosen_guide_id": route.unchosen_guide_id,
		"method_ids": inventory.method_ids.duplicate(),
		"scene_id": scene.scene_id,
		"scene_completed": scene.completed,
		"eligibility_scene_id": eligibility.scene_id,
		"eligible_method_ids": eligibility.eligible_method_ids.duplicate(),
		"reason_copy_keys": eligibility.reason_copy_keys.duplicate(true),
		"paused": pause.paused,
		"restart_confirmation_open": pause.restart_confirmation_open,
		"muted": audio.muted,
		"user_gesture_received": audio.user_gesture_received,
		"reset_pending": false,
	}


func _apply_state_to_entity(entity: Entity, state: Dictionary) -> void:
	var phase := entity.get_component(C_JourneyPhase) as C_JourneyPhase
	var route := entity.get_component(C_RouteChoice) as C_RouteChoice
	var inventory := entity.get_component(C_MethodInventory) as C_MethodInventory
	var scene := entity.get_component(C_SceneProgress) as C_SceneProgress
	var eligibility := entity.get_component(C_EligibilityState) as C_EligibilityState
	var pause := entity.get_component(C_PauseState) as C_PauseState
	var audio := entity.get_component(C_AudioState) as C_AudioState

	var next_phase := _state_id(state, "phase_id")
	if phase.phase_id != next_phase:
		phase.phase_id = next_phase
		phase.entered_at_ms = Time.get_ticks_msec()
	route.guide_id = _state_id(state, "guide_id")
	route.route_id = _state_id(state, "route_id")
	route.unchosen_guide_id = _state_id(state, "unchosen_guide_id")
	inventory.method_ids.clear()
	for method_id in state.get("method_ids", []):
		inventory.method_ids.append(StringName(method_id))
	scene.scene_id = _state_id(state, "scene_id")
	scene.completed = bool(state.get("scene_completed", false))
	eligibility.scene_id = _state_id(state, "eligibility_scene_id")
	eligibility.eligible_method_ids.clear()
	for method_id in state.get("eligible_method_ids", []):
		eligibility.eligible_method_ids.append(StringName(method_id))
	eligibility.reason_copy_keys = state.get("reason_copy_keys", {}).duplicate(true)
	pause.paused = bool(state.get("paused", false))
	pause.restart_confirmation_open = bool(
		state.get("restart_confirmation_open", false)
	)
	audio.user_gesture_received = bool(
		state.get("user_gesture_received", false)
	)


static func _validate_payload(
	state: Dictionary,
	event_kind: StringName,
	event_type: StringName,
	payload: Dictionary,
	eligibility_context: Dictionary
) -> StringName:
	if event_kind == EVENT_KIND_UI_INTENT:
		if event_type == INTENT_COMMIT_ROUTE:
			return _validate_route_bundle(state, payload)
		if not payload.is_empty():
			return &"invalid_payload"
		return &"accepted"

	match event_type:
		CHECKPOINT_GUIDE_ENCOUNTER_COMPLETED:
			return _matching_id_code(payload, "guide_id", _state_id(state, "guide_id"))
		CHECKPOINT_GUIDE_REWARD_COMPLETED:
			var method_ids: Array = state.get("method_ids", [])
			if method_ids.size() != 1:
				return &"invalid_session_state"
			return _matching_id_code(payload, "method_id", StringName(method_ids[0]))
		CHECKPOINT_ROUTE_TRAVEL_COMPLETED:
			var route_code := _matching_id_code(
				payload,
				"route_id",
				_state_id(state, "route_id")
			)
			if route_code != &"accepted":
				return route_code
			var scene_code := _matching_id_code(payload, "scene_id", SCENE_SCAR_GATE)
			if scene_code != &"accepted":
				return scene_code
			return _validate_eligibility(state, eligibility_context)
		CHECKPOINT_INITIAL_JUDGMENT_COMMITTED:
			return _matching_id_code(payload, "scene_id", SCENE_SCAR_GATE)
		CHECKPOINT_METHOD_LENS_COMPLETED:
			var lens_scene_code := _matching_id_code(payload, "scene_id", SCENE_SCAR_GATE)
			if lens_scene_code != &"accepted":
				return lens_scene_code
			var lens_methods: Array = state.get("method_ids", [])
			if lens_methods.size() != 1:
				return &"invalid_session_state"
			return _matching_id_code(payload, "method_id", StringName(lens_methods[0]))
		CHECKPOINT_FINAL_JUDGMENT_COMMITTED, CHECKPOINT_ROUTE_OUTCOME_COMPLETED:
			return _matching_id_code(payload, "scene_id", SCENE_SCAR_GATE)
	return &"invalid_payload"


static func _validate_route_bundle(state: Dictionary, payload: Dictionary) -> StringName:
	if (
		_state_id(state, "guide_id") != &""
		or _state_id(state, "route_id") != &""
		or not state.get("method_ids", []).is_empty()
	):
		return &"route_already_committed"
	for field_name in ["guide_id", "route_id", "method_id"]:
		if not payload.has(field_name) or _as_string_name(payload[field_name]) == &"":
			return &"invalid_payload"
	var guide_id := _as_string_name(payload["guide_id"])
	if not ROUTE_BUNDLES.has(guide_id):
		return &"invalid_route_bundle"
	var authored: Dictionary = ROUTE_BUNDLES[guide_id]
	for field_name in ["guide_id", "route_id", "method_id"]:
		if _as_string_name(payload[field_name]) != _as_string_name(authored[field_name]):
			return &"invalid_route_bundle"
	return &"accepted"


static func _validate_eligibility(
	state: Dictionary,
	eligibility_context: Dictionary
) -> StringName:
	if not bool(eligibility_context.get("evaluated", false)):
		return &"eligibility_not_evaluated"
	if _as_string_name(eligibility_context.get("scene_id", &"")) != SCENE_SCAR_GATE:
		return &"eligibility_scene_mismatch"
	var method_ids: Array = state.get("method_ids", [])
	if method_ids.size() != 1:
		return &"invalid_session_state"
	var held_method_id := StringName(method_ids[0])
	var eligible_method_ids: Array = eligibility_context.get("eligible_method_ids", [])
	if not eligible_method_ids.has(held_method_id):
		return &"method_not_eligible"
	var reason_copy_keys: Dictionary = eligibility_context.get("reason_copy_keys", {})
	if not reason_copy_keys.has(held_method_id):
		return &"missing_eligibility_reason"
	return &"accepted"


static func _apply_accepted_event(
	state: Dictionary,
	event_type: StringName,
	payload: Dictionary,
	eligibility_context: Dictionary
) -> void:
	if event_type == INTENT_START_JOURNEY:
		state["user_gesture_received"] = true
	elif event_type == INTENT_COMMIT_ROUTE:
		var guide_id := _as_string_name(payload["guide_id"])
		var authored: Dictionary = ROUTE_BUNDLES[guide_id]
		state["guide_id"] = authored["guide_id"]
		state["route_id"] = authored["route_id"]
		state["unchosen_guide_id"] = authored["unchosen_guide_id"]
		state["method_ids"] = [authored["method_id"]]
	elif event_type == CHECKPOINT_ROUTE_TRAVEL_COMPLETED:
		state["scene_id"] = SCENE_SCAR_GATE
		state["scene_completed"] = false
		state["eligibility_scene_id"] = eligibility_context["scene_id"]
		state["eligible_method_ids"] = eligibility_context.get(
			"eligible_method_ids",
			[]
		).duplicate()
		state["reason_copy_keys"] = eligibility_context.get(
			"reason_copy_keys",
			{}
		).duplicate(true)
	elif event_type == CHECKPOINT_FINAL_JUDGMENT_COMMITTED:
		state["scene_completed"] = true


static func _matching_id_code(
	payload: Dictionary,
	field_name: String,
	expected: StringName
) -> StringName:
	if not payload.has(field_name):
		return &"invalid_payload"
	if _as_string_name(payload[field_name]) != expected:
		return &"invalid_payload"
	return &"accepted"


static func _next_phase(
	phase_id: StringName,
	event_kind: StringName,
	event_type: StringName
) -> StringName:
	var phase_transitions: Dictionary = LEGAL_TRANSITIONS.get(phase_id, {})
	var kind_transitions: Dictionary = phase_transitions.get(event_kind, {})
	return _as_string_name(kind_transitions.get(event_type, &""))


static func _illegal_transition_code(
	phase_id: StringName,
	event_kind: StringName,
	event_type: StringName
) -> StringName:
	if event_kind != EVENT_KIND_CHECKPOINT or not CHECKPOINT_SOURCE_PHASES.has(event_type):
		return &"illegal_transition"
	var current_index := PHASE_PATH.find(phase_id)
	var source_index := PHASE_PATH.find(CHECKPOINT_SOURCE_PHASES[event_type])
	if current_index > source_index:
		return &"duplicate_checkpoint"
	return &"illegal_transition"


static func _is_known_intent(event_type: StringName) -> bool:
	return event_type in [
		INTENT_START_JOURNEY,
		INTENT_ADVANCE_PROLOGUE,
		INTENT_COMMIT_ROUTE,
		INTENT_TOGGLE_PAUSE,
		INTENT_CONTINUE_JOURNEY,
		INTENT_RESTART_JOURNEY,
		INTENT_CANCEL_RESTART,
		INTENT_CONFIRM_RESTART,
		INTENT_RETURN_TITLE,
	]


static func _is_known_checkpoint(event_type: StringName) -> bool:
	return CHECKPOINT_SOURCE_PHASES.has(event_type)


static func _result(
	accepted: bool,
	code: StringName,
	event_kind: StringName,
	event_type: StringName,
	from_phase: StringName,
	to_phase: StringName
) -> Dictionary:
	return {
		"accepted": accepted,
		"code": code,
		"event_kind": event_kind,
		"event_type": event_type,
		"from_phase": from_phase,
		"to_phase": to_phase,
	}


static func _state_id(state: Dictionary, key: String) -> StringName:
	return _as_string_name(state.get(key, &""))


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)


static func _all_results_accepted(results: Array[Dictionary]) -> bool:
	for result in results:
		if not bool(result.get("accepted", false)):
			return false
	return true
