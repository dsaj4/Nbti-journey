class_name TravelNoteSystem
extends System

const LOGIC_GROUP := "logic"
const SAFETY_STATEMENT := "本结果只描述本次虚构旅途，不是诊断、评价或现实建议。"
const SAME_DECISION_TEMPLATE := "看过这一视角后，你仍选择“%s”。"
const CHANGED_DECISION_TEMPLATE := "看过这一视角后，你从“%s”调整为“%s”。"

var _content_repository: ContentRepository = null
var _repository_errors: Array[String] = []
var _last_fields: Dictionary = {}


func setup() -> void:
	_load_content_repository()


func deps() -> Dictionary[int, Array]:
	return {
		Runs.After: [RouteOutcomeSystem],
		Runs.Before: [],
	}


func query() -> QueryBuilder:
	return q.with_all([
		C_JourneyPhase,
		C_RouteChoice,
		C_MethodInventory,
		C_EligibilityState,
		C_JudgmentRecord,
		C_RouteOutcome,
		C_TravelNoteSnapshot,
	])


func process(entities: Array[Entity], _components: Array, _delta: float) -> void:
	_last_fields.clear()
	for entity in entities:
		var next_state := simulate_materialize(
			_state_from_entity(entity),
			_content_repository
		)
		_apply_state_to_entity(entity, next_state)
		_last_fields = next_state.get("fields", {}).duplicate(true)


func get_last_fields() -> Dictionary:
	return _last_fields.duplicate(true)


func get_repository_errors() -> Array[String]:
	var result: Array[String] = []
	result.append_array(_repository_errors)
	return result


static func create_simulation_state(overrides: Dictionary = {}) -> Dictionary:
	var method_ids: Array[StringName] = []
	var eligible_method_ids: Array[StringName] = []
	var state := {
		"phase_id": JourneyFlowSystem.PHASE_TITLE,
		"guide_id": &"",
		"route_id": &"",
		"unchosen_guide_id": &"",
		"method_ids": method_ids,
		"eligibility_scene_id": &"",
		"eligible_method_ids": eligible_method_ids,
		"reason_copy_keys": {},
		"judgment_scene_id": &"",
		"initial_action": &"",
		"used_method_id": &"",
		"final_action": &"",
		"route_outcome_action": &"",
		"route_mark_key": &"",
		"fields": {},
	}
	state.merge(overrides.duplicate(true), true)
	return state


static func simulate_materialize(
	state: Dictionary,
	repository: ContentRepository
) -> Dictionary:
	var next_state := state.duplicate(true)
	next_state["fields"] = {}
	if repository == null:
		return next_state
	if _state_id(next_state, "phase_id") != JourneyFlowSystem.PHASE_TRAVEL_NOTE:
		return next_state

	var scene_id := _state_id(next_state, "judgment_scene_id")
	if scene_id != JourneyFlowSystem.SCENE_SCAR_GATE:
		return next_state
	var scene := repository.get_scene_requirement(scene_id)
	if scene == null:
		return next_state

	var method_ids := _read_id_array(next_state.get("method_ids", []))
	if method_ids.size() != 1:
		return next_state
	var method_id := method_ids[0]
	if method_id != _state_id(next_state, "used_method_id"):
		return next_state
	var method := repository.get_method_definition(method_id)
	if method == null:
		return next_state

	var guide_id := _state_id(next_state, "guide_id")
	var route_id := _state_id(next_state, "route_id")
	var unchosen_guide_id := _state_id(next_state, "unchosen_guide_id")
	if guide_id == &"" or route_id == &"" or method.guide_id != guide_id:
		return next_state
	if unchosen_guide_id == &"" or unchosen_guide_id == guide_id:
		return next_state
	var unchosen_guide := _resolve_guide(repository, unchosen_guide_id)
	if (
		unchosen_guide.is_empty()
		or _as_string_name(unchosen_guide.get("guide_id", &""))
		!= unchosen_guide_id
	):
		return next_state

	if _state_id(next_state, "eligibility_scene_id") != scene_id:
		return next_state
	var eligible_method_ids := _read_id_array(
		next_state.get("eligible_method_ids", [])
	)
	if not eligible_method_ids.has(method_id):
		return next_state
	var copy := repository.find_method_scene_copy(method_id, scene_id)
	if copy == null:
		return next_state
	var reason_key := _dictionary_id_value(
		next_state.get("reason_copy_keys", {}),
		method_id
	)
	if reason_key == &"" or reason_key != copy.reason_key:
		return next_state

	var initial_action_id := _state_id(next_state, "initial_action")
	var final_action_id := _state_id(next_state, "final_action")
	var initial_action := _action_label(scene.action_labels, initial_action_id)
	var final_action := _action_label(scene.action_labels, final_action_id)
	if initial_action.is_empty() or final_action.is_empty():
		return next_state
	if _state_id(next_state, "route_outcome_action") != final_action_id:
		return next_state
	var expected_route_mark := RouteOutcomeSystem.route_mark_for_final_action(
		final_action_id
	)
	if (
		expected_route_mark == &""
		or _state_id(next_state, "route_mark_key") != expected_route_mark
	):
		return next_state

	var decision_summary := (
		SAME_DECISION_TEMPLATE % final_action
		if initial_action_id == final_action_id
		else CHANGED_DECISION_TEMPLATE % [initial_action, final_action]
	)
	next_state["fields"] = {
		"scene_id": scene_id,
		"location": scene.title,
		"guide_id": guide_id,
		"guide": method.guide_name,
		"route_id": route_id,
		"method_id": method_id,
		"method": method.title,
		"match_reason": copy.reason,
		"initial_action_id": initial_action_id,
		"initial_action": initial_action,
		"observation": copy.observation,
		"final_action_id": final_action_id,
		"final_action": final_action,
		"decision_summary": decision_summary,
		"unchosen_guide_id": unchosen_guide_id,
		"unchosen_guide": String(unchosen_guide["guide"]),
		"route_mark_key": expected_route_mark,
		"safety_statement": SAFETY_STATEMENT,
	}
	return next_state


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
	var eligibility := entity.get_component(C_EligibilityState) as C_EligibilityState
	var judgment := entity.get_component(C_JudgmentRecord) as C_JudgmentRecord
	var outcome := entity.get_component(C_RouteOutcome) as C_RouteOutcome
	var note := entity.get_component(C_TravelNoteSnapshot) as C_TravelNoteSnapshot
	return create_simulation_state({
		"phase_id": phase.phase_id,
		"guide_id": route.guide_id,
		"route_id": route.route_id,
		"unchosen_guide_id": route.unchosen_guide_id,
		"method_ids": inventory.method_ids.duplicate(),
		"eligibility_scene_id": eligibility.scene_id,
		"eligible_method_ids": eligibility.eligible_method_ids.duplicate(),
		"reason_copy_keys": eligibility.reason_copy_keys.duplicate(true),
		"judgment_scene_id": judgment.scene_id,
		"initial_action": judgment.initial_action,
		"used_method_id": judgment.method_id,
		"final_action": judgment.final_action,
		"route_outcome_action": outcome.final_action,
		"route_mark_key": outcome.route_mark_key,
		"fields": note.fields.duplicate(true),
	})


func _apply_state_to_entity(entity: Entity, state: Dictionary) -> void:
	var note := entity.get_component(C_TravelNoteSnapshot) as C_TravelNoteSnapshot
	var fields: Variant = state.get("fields", {})
	note.fields = fields.duplicate(true) if typeof(fields) == TYPE_DICTIONARY else {}


static func _resolve_guide(
	repository: ContentRepository,
	guide_id: StringName
) -> Dictionary:
	for definition in repository.get_method_definitions():
		if definition.guide_id != guide_id:
			continue
		return {
			"guide_id": definition.guide_id,
			"guide": definition.guide_name,
		}
	return {}


static func _read_id_array(value: Variant) -> Array[StringName]:
	var result: Array[StringName] = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for item in value:
		var item_id := _as_string_name(item)
		if item_id != &"":
			result.append(item_id)
	return result


static func _dictionary_id_value(
	values: Variant,
	expected_key: StringName
) -> StringName:
	if typeof(values) != TYPE_DICTIONARY:
		return &""
	for key in values.keys():
		if _as_string_name(key) == expected_key:
			return _as_string_name(values[key])
	return &""


static func _action_label(values: Dictionary, action_id: StringName) -> String:
	for key in values.keys():
		if _as_string_name(key) != action_id:
			continue
		var value: Variant = values[key]
		return String(value) if typeof(value) == TYPE_STRING else ""
	return ""


static func _state_id(state: Dictionary, key: String) -> StringName:
	return _as_string_name(state.get(key, &""))


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
