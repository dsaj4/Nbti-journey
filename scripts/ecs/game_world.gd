class_name GameWorld
extends Node

const LOGIC_GROUP := "logic"

var _world: World
var _flow_system: JourneyFlowSystem
var _judgment_system: JudgmentSystem
var _method_lens_system: MethodLensSystem
var _route_outcome_system: RouteOutcomeSystem
var _route_ink_system: RouteInkSystem
var _travel_note_system: TravelNoteSystem
var _session_factory := JourneySessionFactory.new()
var _session: JourneySession
var _pending_reset_target: StringName = &""
var _initialized := false


func _init() -> void:
	_world = World.new()
	_world.name = "JourneyWorld"
	_world.entity_nodes_root = NodePath(".")
	_world.system_nodes_root = NodePath(".")
	add_child(_world)


func _ready() -> void:
	if _initialized:
		return
	_flow_system = JourneyFlowSystem.new()
	_flow_system.name = "JourneyFlowSystem"
	_flow_system.group = LOGIC_GROUP
	_flow_system.session_reset_requested.connect(_on_session_reset_requested)
	_world.add_system(_flow_system, true)
	_judgment_system = JudgmentSystem.new()
	_judgment_system.name = "JudgmentSystem"
	_judgment_system.group = LOGIC_GROUP
	_world.add_system(_judgment_system, true)
	_method_lens_system = MethodLensSystem.new()
	_method_lens_system.name = "MethodLensSystem"
	_method_lens_system.group = LOGIC_GROUP
	_world.add_system(_method_lens_system, true)
	_route_outcome_system = RouteOutcomeSystem.new()
	_route_outcome_system.name = "RouteOutcomeSystem"
	_route_outcome_system.group = LOGIC_GROUP
	_world.add_system(_route_outcome_system, true)
	_route_ink_system = RouteInkSystem.new()
	_route_ink_system.name = "RouteInkSystem"
	_route_ink_system.group = LOGIC_GROUP
	_route_ink_system.route_completed.connect(_on_route_completed)
	_world.add_system(_route_ink_system, true)
	_travel_note_system = TravelNoteSystem.new()
	_travel_note_system.name = "TravelNoteSystem"
	_travel_note_system.group = LOGIC_GROUP
	_world.add_system(_travel_note_system, true)
	ECS.set("world", _world)
	_session = _session_factory.create_session(_world)
	_initialized = true


func _process(delta: float) -> void:
	process_logic(delta)


func _exit_tree() -> void:
	if ECS.world == _world:
		ECS.set("world", null)


func process_logic(delta: float = 0.0) -> Array[Dictionary]:
	if not _initialized:
		return []
	var logic_delta := 0.0 if _is_session_paused() else delta
	var results := _process_logic_once(logic_delta)
	if _pending_reset_target != &"":
		var reset_target := _pending_reset_target
		_pending_reset_target = &""
		_session = _session_factory.replace_session(_world)
		if reset_target == JourneyFlowSystem.PHASE_PROLOGUE_1:
			enqueue_ui_intent(JourneyFlowSystem.INTENT_START_JOURNEY)
			results.append_array(_process_logic_once(0.0))
	return results


func enqueue_ui_intent(
	intent_id: StringName,
	payload: Dictionary = {}
) -> Dictionary:
	var event := JourneyFlowSystem.make_ui_intent(intent_id, payload)
	_get_intent_queue().items.append(event.duplicate(true))
	return event


func enqueue_checkpoint(
	checkpoint_id: StringName,
	payload: Dictionary = {}
) -> Dictionary:
	var event := JourneyFlowSystem.make_checkpoint(checkpoint_id, payload)
	_get_intent_queue().items.append(event.duplicate(true))
	return event


func enqueue_judgment_intent(
	intent_id: StringName,
	payload: Dictionary = {}
) -> Dictionary:
	var event := JudgmentSystem.make_judgment_intent(intent_id, payload)
	_get_intent_queue().items.append(event.duplicate(true))
	return event


func enqueue_lens_intent(
	intent_id: StringName,
	payload: Dictionary = {}
) -> Dictionary:
	var event := MethodLensSystem.make_lens_intent(intent_id, payload)
	_get_intent_queue().items.append(event.duplicate(true))
	return event


func enqueue_route_outcome_intent(
	intent_id: StringName,
	payload: Dictionary = {}
) -> Dictionary:
	var event := RouteOutcomeSystem.make_route_outcome_intent(intent_id, payload)
	_get_intent_queue().items.append(event.duplicate(true))
	return event


func simulate_ui_intent(
	intent_id: StringName,
	payload: Dictionary = {}
) -> Dictionary:
	enqueue_ui_intent(intent_id, payload)
	var results := process_logic()
	return results.front() if not results.is_empty() else {}


func simulate_checkpoint(
	checkpoint_id: StringName,
	payload: Dictionary = {}
) -> Dictionary:
	enqueue_checkpoint(checkpoint_id, payload)
	var results := process_logic()
	return results.front() if not results.is_empty() else {}


func simulate_lens_intent(
	intent_id: StringName,
	payload: Dictionary = {}
) -> Dictionary:
	enqueue_lens_intent(intent_id, payload)
	var results := process_logic()
	return _first_result_for_kind(
		results,
		MethodLensSystem.EVENT_KIND_LENS_INTENT
	)


func simulate_route_outcome_intent(
	intent_id: StringName,
	payload: Dictionary = {}
) -> Dictionary:
	enqueue_route_outcome_intent(intent_id, payload)
	var results := process_logic()
	return _first_result_for_kind(
		results,
		RouteOutcomeSystem.EVENT_KIND_ROUTE_OUTCOME_INTENT
	)


func simulate_start_journey() -> Dictionary:
	return simulate_ui_intent(JourneyFlowSystem.INTENT_START_JOURNEY)


func simulate_advance_prologue() -> Dictionary:
	return simulate_ui_intent(JourneyFlowSystem.INTENT_ADVANCE_PROLOGUE)


func simulate_commit_route(
	guide_id: StringName,
	route_id: StringName = &"",
	method_id: StringName = &""
) -> Dictionary:
	var bundle := JourneyFlowSystem.route_bundle_for_guide(guide_id)
	var payload := {
		"guide_id": guide_id,
		"route_id": route_id if route_id != &"" else bundle.get("route_id", &""),
		"method_id": method_id if method_id != &"" else bundle.get("method_id", &""),
	}
	return simulate_ui_intent(JourneyFlowSystem.INTENT_COMMIT_ROUTE, payload)


func simulate_guide_encounter_completed() -> Dictionary:
	var route := _session.get_component(C_RouteChoice) as C_RouteChoice
	return simulate_checkpoint(
		JourneyFlowSystem.CHECKPOINT_GUIDE_ENCOUNTER_COMPLETED,
		{"guide_id": route.guide_id}
	)


func simulate_guide_reward_completed() -> Dictionary:
	var inventory := _session.get_component(C_MethodInventory) as C_MethodInventory
	var method_id: StringName = (
		inventory.method_ids[0]
		if inventory.method_ids.size() == 1
		else &""
	)
	return simulate_checkpoint(
		JourneyFlowSystem.CHECKPOINT_GUIDE_REWARD_COMPLETED,
		{"method_id": method_id}
	)


func simulate_route_travel_completed() -> Dictionary:
	var frame_results := process_logic(
		_route_ink_system.route_duration_seconds
	)
	var checkpoint_pending_snapshot := get_session_snapshot()
	var handoff_results := process_logic(0.0)
	var result := _first_result_for_kind(
		handoff_results,
		JourneyFlowSystem.EVENT_KIND_CHECKPOINT
	)
	result["route_frame_results"] = frame_results.duplicate(true)
	result["handoff_results"] = handoff_results.duplicate(true)
	result["checkpoint_pending_snapshot"] = checkpoint_pending_snapshot
	result["snapshot"] = get_session_snapshot()
	return result


func simulate_initial_judgment(action_id: StringName) -> Dictionary:
	enqueue_judgment_intent(
		JudgmentSystem.INTENT_PRESELECT_ACTION,
		{"action_id": action_id}
	)
	enqueue_judgment_intent(JudgmentSystem.INTENT_COMMIT_INITIAL_ACTION)
	var results := process_logic()
	var checkpoint_pending_snapshot := get_session_snapshot()
	results.append_array(process_logic())
	return {
		"accepted": _all_results_accepted(results),
		"results": results,
		"checkpoint_pending_snapshot": checkpoint_pending_snapshot,
		"snapshot": get_session_snapshot(),
	}


func simulate_initial_judgment_committed(action_id: StringName = &"") -> Dictionary:
	var resolved_action_id := (
		action_id if action_id != &"" else _first_authored_initial_action_id()
	)
	if resolved_action_id == &"":
		return {
			"accepted": false,
			"code": &"content_unavailable",
		}
	var simulation := simulate_initial_judgment(resolved_action_id)
	var results: Array = simulation.get("results", [])
	return results.back().duplicate(true) if not results.is_empty() else {}


func simulate_activate_method(method_id: StringName = &"") -> Dictionary:
	var inventory := _session.get_component(C_MethodInventory) as C_MethodInventory
	var resolved_method_id: StringName = (
		method_id
		if method_id != &""
		else (
		inventory.method_ids[0]
		if inventory.method_ids.size() == 1
		else &""
		)
	)
	return simulate_lens_intent(
		MethodLensSystem.INTENT_ACTIVATE_METHOD,
		{"method_id": resolved_method_id}
	)


func simulate_reveal_perspective() -> Dictionary:
	enqueue_lens_intent(MethodLensSystem.INTENT_REVEAL_PERSPECTIVE)
	var results := process_logic()
	var result := _first_result_for_kind(
		results,
		MethodLensSystem.EVENT_KIND_LENS_INTENT
	)
	result["results"] = results.duplicate(true)
	result["checkpoint_pending_snapshot"] = get_session_snapshot()
	return result


func simulate_method_lens_completed() -> Dictionary:
	var activation_result := simulate_activate_method()
	if not bool(activation_result.get("accepted", false)):
		return {
			"accepted": false,
			"code": activation_result.get("code", &"activation_rejected"),
			"activation_result": activation_result.duplicate(true),
		}
	var reveal_result := simulate_reveal_perspective()
	if not bool(reveal_result.get("accepted", false)):
		return {
			"accepted": false,
			"code": reveal_result.get("code", &"reveal_rejected"),
			"activation_result": activation_result.duplicate(true),
			"reveal_result": reveal_result.duplicate(true),
		}
	var checkpoint_pending_snapshot: Dictionary = reveal_result.get(
		"checkpoint_pending_snapshot",
		{}
	).duplicate(true)
	var next_step_results := process_logic()
	return {
		"accepted": _all_results_accepted(next_step_results),
		"code": &"accepted" if _all_results_accepted(next_step_results) else &"handoff_rejected",
		"activation_result": activation_result.duplicate(true),
		"reveal_result": reveal_result.duplicate(true),
		"next_step_results": next_step_results.duplicate(true),
		"checkpoint_pending_snapshot": checkpoint_pending_snapshot,
		"snapshot": get_session_snapshot(),
	}


func simulate_final_judgment(action_id: StringName) -> Dictionary:
	enqueue_judgment_intent(
		JudgmentSystem.INTENT_PRESELECT_ACTION,
		{"action_id": action_id}
	)
	enqueue_judgment_intent(JudgmentSystem.INTENT_COMMIT_FINAL_ACTION)
	var results := process_logic()
	var checkpoint_pending_snapshot := get_session_snapshot()
	results.append_array(process_logic())
	return {
		"accepted": _all_results_accepted(results),
		"results": results,
		"checkpoint_pending_snapshot": checkpoint_pending_snapshot,
		"snapshot": get_session_snapshot(),
	}


func simulate_final_judgment_committed(
	action_id: StringName = &""
) -> Dictionary:
	var judgment := _session.get_component(C_JudgmentRecord) as C_JudgmentRecord
	var resolved_action_id := action_id
	if resolved_action_id == &"":
		resolved_action_id = judgment.initial_action
	if resolved_action_id == &"":
		resolved_action_id = _first_authored_initial_action_id()
	return simulate_final_judgment(resolved_action_id)


func simulate_route_outcome_completed() -> Dictionary:
	enqueue_route_outcome_intent(
		RouteOutcomeSystem.INTENT_COMPLETE_ROUTE_OUTCOME
	)
	var results := process_logic()
	var checkpoint_pending_snapshot := get_session_snapshot()
	results.append_array(process_logic())
	return {
		"accepted": _all_results_accepted(results),
		"results": results,
		"checkpoint_pending_snapshot": checkpoint_pending_snapshot,
		"snapshot": get_session_snapshot(),
	}


func simulate_restart() -> Dictionary:
	var request := simulate_restart_request()
	if not bool(request.get("accepted", false)):
		return request
	return simulate_confirm_restart()


func simulate_restart_request() -> Dictionary:
	return simulate_ui_intent(JourneyFlowSystem.INTENT_RESTART_JOURNEY)


func simulate_confirmed_restart() -> Dictionary:
	return simulate_restart()


func simulate_toggle_pause() -> Dictionary:
	return simulate_ui_intent(JourneyFlowSystem.INTENT_TOGGLE_PAUSE)


func simulate_continue_journey() -> Dictionary:
	return simulate_ui_intent(JourneyFlowSystem.INTENT_CONTINUE_JOURNEY)


func simulate_cancel_restart() -> Dictionary:
	return simulate_ui_intent(JourneyFlowSystem.INTENT_CANCEL_RESTART)


func simulate_confirm_restart() -> Dictionary:
	return simulate_ui_intent(JourneyFlowSystem.INTENT_CONFIRM_RESTART)


func simulate_return_title() -> Dictionary:
	return simulate_ui_intent(JourneyFlowSystem.INTENT_RETURN_TITLE)


func simulate_complete_route(
	guide_id: StringName,
	initial_action: StringName = &"",
	final_action: StringName = &""
) -> Dictionary:
	var resolved_initial_action := initial_action
	if resolved_initial_action == &"":
		resolved_initial_action = _first_authored_initial_action_id()
	var resolved_final_action := final_action
	if resolved_final_action == &"":
		resolved_final_action = resolved_initial_action
	var results: Array[Dictionary] = []
	results.append(simulate_start_journey())
	results.append(simulate_advance_prologue())
	results.append(simulate_advance_prologue())
	results.append(simulate_commit_route(guide_id))
	results.append(simulate_guide_encounter_completed())
	results.append(simulate_guide_reward_completed())
	results.append(simulate_route_travel_completed())
	results.append(simulate_initial_judgment_committed(resolved_initial_action))
	results.append(simulate_method_lens_completed())
	results.append(simulate_final_judgment_committed(resolved_final_action))
	results.append(simulate_route_outcome_completed())
	return {
		"accepted": _all_results_accepted(results),
		"results": results,
		"snapshot": get_session_snapshot(),
	}


func simulate_full_route(
	guide_id: StringName,
	initial_action: StringName = &"",
	final_action: StringName = &""
) -> Dictionary:
	return simulate_complete_route(guide_id, initial_action, final_action)


func get_session_snapshot() -> Dictionary:
	var phase := _session.get_component(C_JourneyPhase) as C_JourneyPhase
	var queue := _session.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	var route := _session.get_component(C_RouteChoice) as C_RouteChoice
	var inventory := _session.get_component(C_MethodInventory) as C_MethodInventory
	var scene := _session.get_component(C_SceneProgress) as C_SceneProgress
	var pause := _session.get_component(C_PauseState) as C_PauseState
	var audio := _session.get_component(C_AudioState) as C_AudioState
	var judgment := _session.get_component(C_JudgmentRecord) as C_JudgmentRecord
	var eligibility := _session.get_component(C_EligibilityState) as C_EligibilityState
	var lens := _session.get_component(C_LensPresentationState) as C_LensPresentationState
	var ink := _session.get_component(C_RouteInkProgress) as C_RouteInkProgress
	var outcome := _session.get_component(C_RouteOutcome) as C_RouteOutcome
	var note := _session.get_component(C_TravelNoteSnapshot) as C_TravelNoteSnapshot
	return {
		"entity_name": _session.name,
		"entity_id": _session.id,
		"phase_id": phase.phase_id,
		"entered_at_ms": phase.entered_at_ms,
		"queued_intents": queue.items.duplicate(true),
		"guide_id": route.guide_id,
		"route_id": route.route_id,
		"unchosen_guide_id": route.unchosen_guide_id,
		"method_ids": inventory.method_ids.duplicate(),
		"scene_id": scene.scene_id,
		"scene_completed": scene.completed,
		"paused": pause.paused,
		"restart_confirmation_open": pause.restart_confirmation_open,
		"muted": audio.muted,
		"user_gesture_received": audio.user_gesture_received,
		"pending_action": judgment.pending_action,
		"judgment_scene_id": judgment.scene_id,
		"initial_action": judgment.initial_action,
		"used_method_id": judgment.method_id,
		"final_action": judgment.final_action,
		"eligibility_scene_id": eligibility.scene_id,
		"eligible_method_ids": eligibility.eligible_method_ids.duplicate(),
		"reason_copy_keys": eligibility.reason_copy_keys.duplicate(true),
		"lens_reason_key": lens.reason_key,
		"lens_observation_key": lens.observation_key,
		"lens_question_key": lens.question_key,
		"lens_revealed": lens.revealed,
		"route_ink_progress": ink.normalized_progress,
		"route_ink_complete": ink.complete,
		"route_outcome_action": outcome.final_action,
		"route_mark_key": outcome.route_mark_key,
		"travel_note_fields": note.fields.duplicate(true),
	}


func get_world() -> World:
	return _world


func get_session() -> JourneySession:
	return _session


func get_flow_system() -> JourneyFlowSystem:
	return _flow_system


func get_judgment_system() -> JudgmentSystem:
	return _judgment_system


func get_method_lens_system() -> MethodLensSystem:
	return _method_lens_system


func get_route_outcome_system() -> RouteOutcomeSystem:
	return _route_outcome_system


func get_route_ink_system() -> RouteInkSystem:
	return _route_ink_system


func get_travel_note_system() -> TravelNoteSystem:
	return _travel_note_system


func get_travel_note_fields() -> Dictionary:
	var note := _session.get_component(C_TravelNoteSnapshot) as C_TravelNoteSnapshot
	return note.fields.duplicate(true)


func get_session_count() -> int:
	return _session_factory.count_sessions(_world)


func get_logic_system_count() -> int:
	return _world.systems_by_group.get(LOGIC_GROUP, []).size()


func _get_intent_queue() -> C_JourneyIntentQueue:
	return _session.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue


func _is_session_paused() -> bool:
	if _session == null:
		return false
	var pause := _session.get_component(C_PauseState) as C_PauseState
	return pause != null and pause.paused


func _process_logic_once(delta: float) -> Array[Dictionary]:
	_world.process(delta, LOGIC_GROUP)
	var results := _flow_system.get_last_results()
	results.append_array(_judgment_system.get_last_results())
	results.append_array(_method_lens_system.get_last_results())
	results.append_array(_route_outcome_system.get_last_results())
	return results


func _first_authored_initial_action_id() -> StringName:
	var repository := ContentRepository.new()
	if not repository.load_all():
		return &""
	var scene := repository.get_scene_requirement(JourneyFlowSystem.SCENE_SCAR_GATE)
	if scene == null:
		return &""
	var action_ids: Array[StringName] = []
	for action_id in scene.action_labels.keys():
		action_ids.append(StringName(action_id))
	action_ids.sort()
	return action_ids.front() if not action_ids.is_empty() else &""


func _on_session_reset_requested(target_phase: StringName) -> void:
	_pending_reset_target = target_phase


func _on_route_completed(route_id: StringName) -> void:
	var route := _session.get_component(C_RouteChoice) as C_RouteChoice
	if route.route_id != route_id:
		return
	enqueue_checkpoint(
		JourneyFlowSystem.CHECKPOINT_ROUTE_TRAVEL_COMPLETED,
		{
			"route_id": route_id,
			"scene_id": JourneyFlowSystem.SCENE_SCAR_GATE,
		}
	)


func _all_results_accepted(results: Array[Dictionary]) -> bool:
	for result in results:
		if not bool(result.get("accepted", false)):
			return false
	return true


func _first_result_for_kind(
	results: Array[Dictionary],
	event_kind: StringName
) -> Dictionary:
	for result in results:
		if StringName(result.get("event_kind", &"")) == event_kind:
			return result.duplicate(true)
	return {}
