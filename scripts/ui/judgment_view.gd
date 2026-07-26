class_name JudgmentView
extends Control

signal judgment_intent_requested(event: Dictionary)
signal lens_intent_requested(event: Dictionary)
signal route_outcome_intent_requested(event: Dictionary)

const SCENE_ID := &"scar_gate"
const CANVAS_SIZE := Vector2(1280.0, 720.0)
const SCENIC_WIDTH := 704.0
const PHASE_METHOD_LENS := &"method_lens"
const PHASE_SCAR_GATE_FINAL := &"scar_gate_final"
const PHASE_ROUTE_OUTCOME := &"route_outcome"
const INITIAL_STAGE_TEXT := "初次判断"
const METHOD_STAGE_TEXT := "方法视角"
const FINAL_STAGE_TEXT := "再次判断"
const INITIAL_ACTION_PREFIX := "初次选择："
const OBSERVATION_LENS_POSITION := Vector2(38.0, 438.0)
const OBSERVATION_FINAL_POSITION := Vector2(-602.0, 438.0)
const ATMOSPHERE_CYCLE_SECONDS := 7.2
const FOG_DRIFT_AMPLITUDE := 42.0
const LIGHT_DRIFT_AMPLITUDE := 26.0
const FOG_OPACITY_BASE := 0.07
const FOG_OPACITY_AMPLITUDE := 0.03
const LIGHT_OPACITY_BASE := 0.055
const LIGHT_OPACITY_AMPLITUDE := 0.025
const FOG_BASE_POSITION := Vector2(-42.0, 0.0)
const LIGHT_BASE_POSITION := Vector2(-26.0, 0.0)

@onready var _far_layer: TextureRect = $ScarGateFar
@onready var _mid_layer: TextureRect = $ScarGateMid
@onready var _foreground_layer: TextureRect = $ScarGateForeground
@onready var _scenic_atmosphere: Control = $ScenicAtmosphere
@onready var _fog_drift: TextureRect = $ScenicAtmosphere/FogDrift
@onready var _light_drift: TextureRect = $ScenicAtmosphere/LightDrift
@onready var _information_region: Control = $InformationRegion
@onready var _stage_label: Label = $InformationRegion/StageLabel
@onready var _heading: Label = $InformationRegion/Heading
@onready var _fact_block: Control = $InformationRegion/FactBlock
@onready var _common_fact: Label = $InformationRegion/FactBlock/CommonFact
@onready var _conflict: Label = $InformationRegion/FactBlock/Conflict
@onready var _initial_strip: Control = $InformationRegion/InitialEvidenceStrip
@onready var _initial_action_label: Label = (
	$InformationRegion/InitialEvidenceStrip/InitialActionLabel
)
@onready var _reason_band: Control = $InformationRegion/MatchReasonBand
@onready var _reason_label: Label = $InformationRegion/MatchReasonBand/ReasonLabel
@onready var _observation_question_band: Control = (
	$InformationRegion/ObservationQuestionBand
)
@onready var _observation_label: Label = (
	$InformationRegion/ObservationQuestionBand/ObservationLabel
)
@onready var _question_label: Label = (
	$InformationRegion/ObservationQuestionBand/QuestionLabel
)
@onready var _choice_control: ChoiceCommitControl = (
	$InformationRegion/ChoiceCommitControl
)
@onready var _method_card: MethodCardControl = $MethodCardControl
@onready var _evidence_layer: EvidenceRevealLayer = $EvidenceRevealLayer
@onready var _route_feedback: RouteFeedbackOverlay = $RouteFeedbackOverlay

var _content_loaded := false
var _content_errors: Array[String] = []
var _repository: ContentRepository = null
var _scene_content: SceneRequirement = null
var _snapshot := {
	"phase_id": JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL,
	"pending_action": &"",
	"initial_action": &"",
	"final_action": &"",
	"method_ids": [],
	"eligibility_scene_id": &"",
	"eligible_method_ids": [],
	"reason_copy_keys": {},
	"lens_reason_key": &"",
	"lens_observation_key": &"",
	"lens_question_key": &"",
	"lens_revealed": false,
	"route_mark_key": &"",
}
var _initial_action_text := ""
var _final_action_text := ""
var _reason_text := ""
var _observation_text := ""
var _question_text := ""
var _lens_phase := false
var _final_phase := false
var _route_outcome_phase := false
var _choice_phase := false
var _initial_strip_visible := false
var _reason_visible := false
var _observation_question_visible := false
var _method_card_visible := false
var _evidence_visible := false
var _atmosphere_active := false
var _atmosphere_elapsed := 0.0
var _fog_offset := 0.0
var _light_offset := 0.0
var _fog_opacity := 0.0
var _light_opacity := 0.0


func _ready() -> void:
	_choice_control.judgment_intent_requested.connect(
		_on_child_judgment_intent_requested
	)
	_method_card.lens_intent_requested.connect(
		_on_child_lens_intent_requested
	)
	_route_feedback.route_outcome_intent_requested.connect(
		_on_child_route_outcome_intent_requested
	)
	_load_authored_content()
	apply_snapshot(_snapshot)


func _process(delta: float) -> void:
	_advance_atmosphere(delta)


func apply_snapshot(snapshot: Dictionary) -> void:
	var atmosphere_was_active := _atmosphere_active
	var reason_copy_keys: Variant = snapshot.get("reason_copy_keys", {})
	_snapshot = {
		"phase_id": _as_string_name(snapshot.get("phase_id", &"")),
		"pending_action": _as_string_name(snapshot.get("pending_action", &"")),
		"initial_action": _as_string_name(snapshot.get("initial_action", &"")),
		"final_action": _as_string_name(snapshot.get("final_action", &"")),
		"method_ids": _read_id_array(snapshot.get("method_ids", [])),
		"eligibility_scene_id": _as_string_name(
			snapshot.get("eligibility_scene_id", &"")
		),
		"eligible_method_ids": _read_id_array(
			snapshot.get("eligible_method_ids", [])
		),
		"reason_copy_keys": (
			reason_copy_keys.duplicate(true)
			if typeof(reason_copy_keys) == TYPE_DICTIONARY
			else {}
		),
		"lens_reason_key": _as_string_name(
			snapshot.get("lens_reason_key", &"")
		),
		"lens_observation_key": _as_string_name(
			snapshot.get("lens_observation_key", &"")
		),
		"lens_question_key": _as_string_name(
			snapshot.get("lens_question_key", &"")
		),
		"lens_revealed": bool(snapshot.get("lens_revealed", false)),
		"route_mark_key": _as_string_name(
			snapshot.get("route_mark_key", &"")
		),
	}
	if is_node_ready():
		_choice_control.apply_snapshot(_snapshot)
		_method_card.apply_snapshot(_snapshot)
		_route_feedback.apply_snapshot(_snapshot)
		_render_projection()
		_update_atmosphere_transition(atmosphere_was_active)
		set_process(_atmosphere_active)


func simulate_preselect(action_id: StringName) -> void:
	if not _choice_phase:
		return
	_choice_control.simulate_preselect(action_id)


func simulate_commit() -> void:
	if not _choice_phase:
		return
	_choice_control.simulate_commit()


func simulate_activate_method() -> void:
	if not _lens_phase:
		return
	_method_card.simulate_activate()


func simulate_reveal_perspective() -> void:
	if not _lens_phase:
		return
	_method_card.simulate_reveal()


func simulate_complete_route_feedback() -> void:
	_route_feedback.simulate_complete()


func simulate_advance_presentation(delta: float) -> void:
	_advance_atmosphere(delta)
	_method_card.simulate_advance_motion(delta)
	_evidence_layer.simulate_advance_motion(delta)
	_route_feedback.simulate_advance_motion(delta)


func get_content_layout_snapshot() -> Dictionary:
	var choice_projection := _choice_control.get_projection_snapshot()
	var method_projection := _method_card.get_projection_snapshot()
	var evidence_projection := _evidence_layer.get_projection_snapshot()
	var feedback_projection := _route_feedback.get_projection_snapshot()
	var choice_layout: Dictionary = choice_projection["layout"]
	var choice_origin := _rect_relative_to_view(_choice_control).position
	var rows: Array[Rect2] = []
	for row_rect in choice_layout["choice_rows"]:
		rows.append(_offset_rect(row_rect, choice_origin))

	return {
		"content": {
			"loaded": _content_loaded,
			"errors": _content_errors.duplicate(),
			"scene_id": (
				_scene_content.scene_id if _scene_content != null else &""
			),
			"stage_label": _stage_label.text,
			"title": _heading.text,
			"common_fact": _common_fact.text,
			"conflict": _conflict.text,
			"action_ids": choice_projection["content"]["action_ids"].duplicate(),
			"action_labels": (
				choice_projection["content"]["action_labels"].duplicate()
			),
			"commit_label": choice_projection["content"]["commit_text"],
			"initial_action_text": _initial_action_text,
			"final_action_text": _final_action_text,
			"reason": _reason_text,
			"observation": _observation_text,
			"question": _question_text,
			"method_card": {
				"content": method_projection["content"].duplicate(true),
				"authored_keys": method_projection["authored_keys"].duplicate(true),
				"resource_paths": method_projection["resource_paths"].duplicate(true),
			},
			"evidence": {
				"content": evidence_projection["content"].duplicate(true),
				"resource_paths": evidence_projection["resource_paths"].duplicate(true),
			},
			"route_feedback": feedback_projection["content"].duplicate(true),
			"background_layers": [
				_texture_resource_path(_far_layer),
				_texture_resource_path(_mid_layer),
				_texture_resource_path(_foreground_layer),
			],
			"atmosphere_layers": [
				_texture_resource_path(_fog_drift),
				_texture_resource_path(_light_drift),
			],
		},
		"layout": {
			"canvas": Rect2(Vector2.ZERO, size),
			"scenic_region": Rect2(
				Vector2.ZERO,
				Vector2(SCENIC_WIDTH, CANVAS_SIZE.y)
			),
			"scenic_atmosphere": _rect_relative_to_view(_scenic_atmosphere),
			"information_region": _rect_relative_to_view(_information_region),
			"stage_label": _rect_relative_to_view(_stage_label),
			"heading": _rect_relative_to_view(_heading),
			"fact_conflict": _rect_relative_to_view(_fact_block),
			"initial_strip": _rect_relative_to_view(_initial_strip),
			"reason_band": _rect_relative_to_view(_reason_band),
			"observation_question_band": _rect_relative_to_view(
				_observation_question_band
			),
			"method_card": _rect_relative_to_view(_method_card),
			"evidence_layer": _rect_relative_to_view(_evidence_layer),
			"route_feedback": _rect_relative_to_view(_route_feedback),
			"choice_group": _offset_rect(
				choice_layout["choice_group"],
				choice_origin
			),
			"choice_rows": rows,
			"commit": _offset_rect(choice_layout["commit"], choice_origin),
		},
		"state": {
			"phase_id": _snapshot["phase_id"],
			"pending_action": _snapshot["pending_action"],
			"initial_action": _snapshot["initial_action"],
			"final_action": _snapshot["final_action"],
			"route_mark_key": _snapshot["route_mark_key"],
			"choice": choice_projection["state"].duplicate(true),
			"choice_visible": _choice_control.visible,
			"choice_interactive": (
				_choice_phase
				and not bool(choice_projection["state"]["locked"])
			),
			"lens_phase": _lens_phase,
			"final_phase": _final_phase,
			"route_outcome_phase": _route_outcome_phase,
			"initial_strip_visible": _initial_strip_visible,
			"reason_visible": _reason_visible,
			"observation_question_visible": _observation_question_visible,
			"method_card_visible": _method_card_visible,
			"evidence_visible": _evidence_visible,
			"method_card": method_projection["state"].duplicate(true),
			"evidence": evidence_projection["state"].duplicate(true),
			"route_feedback_visible": bool(
				feedback_projection["state"]["visible"]
			),
			"route_feedback": feedback_projection["state"].duplicate(true),
			"presentation_motion": {
				"atmosphere_active": _atmosphere_active,
				"atmosphere_elapsed": _atmosphere_elapsed,
				"atmosphere_cycle": ATMOSPHERE_CYCLE_SECONDS,
				"fog_offset": _fog_offset,
				"light_offset": _light_offset,
				"fog_opacity": _fog_opacity,
				"light_opacity": _light_opacity,
				"method_card": method_projection["state"]["motion"].duplicate(true),
				"evidence": evidence_projection["state"]["motion"].duplicate(true),
				"route_feedback": feedback_projection["state"]["motion"].duplicate(true),
			},
		},
		"tree": {
			"scenic_atmosphere": ^"ScenicAtmosphere",
			"fog_drift": ^"ScenicAtmosphere/FogDrift",
			"light_drift": ^"ScenicAtmosphere/LightDrift",
			"initial_strip": ^"InformationRegion/InitialEvidenceStrip",
			"reason_band": ^"InformationRegion/MatchReasonBand",
			"observation_question_band": ^"InformationRegion/ObservationQuestionBand",
			"method_card": ^"MethodCardControl",
			"evidence_layer": ^"EvidenceRevealLayer",
			"route_feedback": ^"RouteFeedbackOverlay",
		},
	}


func _load_authored_content() -> void:
	_content_loaded = false
	_content_errors.clear()
	_repository = null
	_scene_content = null
	var repository := ContentRepository.new()
	if not repository.load_all():
		_content_errors.append_array(repository.get_errors())
		push_error("JudgmentView could not load authored scene content")
		return
	_repository = repository
	_scene_content = repository.get_scene_requirement(SCENE_ID)
	if _scene_content == null:
		_content_errors.append("missing scar_gate scene requirement")
		push_error("JudgmentView could not find scar_gate scene content")
		return
	_heading.text = _scene_content.title
	_common_fact.text = _scene_content.common_fact
	_conflict.text = _scene_content.conflict
	_choice_control.configure_action_labels(_scene_content.action_labels)
	_content_loaded = true


func _render_projection() -> void:
	var phase_id: StringName = _snapshot["phase_id"]
	_lens_phase = phase_id == PHASE_METHOD_LENS
	_final_phase = phase_id == PHASE_SCAR_GATE_FINAL
	_route_outcome_phase = phase_id == PHASE_ROUTE_OUTCOME
	_choice_phase = phase_id in [
		JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL,
		PHASE_SCAR_GATE_FINAL,
	]
	if _final_phase or _route_outcome_phase:
		_stage_label.text = FINAL_STAGE_TEXT
	elif _lens_phase:
		_stage_label.text = METHOD_STAGE_TEXT
	else:
		_stage_label.text = INITIAL_STAGE_TEXT
	_fact_block.visible = true
	_apply_choice_mode()

	_initial_action_text = _resolve_initial_action_text(
		_snapshot["initial_action"]
	)
	_final_action_text = _resolve_action_label(_snapshot["final_action"])
	_initial_strip_visible = (
		(_lens_phase or _final_phase or _route_outcome_phase)
		and not _initial_action_text.is_empty()
	)
	_initial_action_label.text = _initial_action_text
	_initial_strip.visible = _initial_strip_visible
	_observation_question_band.position = (
		OBSERVATION_FINAL_POSITION
		if _final_phase or _route_outcome_phase
		else OBSERVATION_LENS_POSITION
	)

	_reason_text = ""
	_observation_text = ""
	_question_text = ""
	_reason_visible = false
	_observation_question_visible = false
	_evidence_visible = false
	_reason_label.text = ""
	_observation_label.text = ""
	_question_label.text = ""

	var method_projection := _method_card.get_projection_snapshot()
	var method_state: Dictionary = method_projection["state"]
	var method_content: Dictionary = method_projection["content"]
	_method_card_visible = _lens_phase and bool(method_state["valid"])
	_method_card.visible = _method_card_visible

	if _method_card_visible and bool(method_state["activated"]):
		_reason_text = String(method_content["reason"])
		_reason_visible = not _reason_text.is_empty()
	_reason_label.text = _reason_text
	_reason_band.visible = _reason_visible

	var authored_copy := _resolve_revealed_copy()
	var revealed_copy_valid := (
		authored_copy != null
		and (_lens_phase or _final_phase or _route_outcome_phase)
	)
	if revealed_copy_valid:
		_observation_text = authored_copy.observation
		_question_text = authored_copy.question
		_observation_question_visible = true
	_observation_label.text = _observation_text
	_question_label.text = _question_text
	_observation_question_band.visible = _observation_question_visible

	var evidence_snapshot: Dictionary = _snapshot.duplicate(true)
	evidence_snapshot["lens_revealed"] = revealed_copy_valid and _lens_phase
	_evidence_layer.apply_snapshot(evidence_snapshot)
	var evidence_projection := _evidence_layer.get_projection_snapshot()
	_evidence_visible = (
		_lens_phase
		and revealed_copy_valid
		and bool(evidence_projection["state"]["visible"])
	)
	_evidence_layer.visible = _evidence_visible


func _update_atmosphere_transition(was_active: bool) -> void:
	_atmosphere_active = _snapshot["phase_id"] in [
		JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL,
		PHASE_METHOD_LENS,
		PHASE_SCAR_GATE_FINAL,
		PHASE_ROUTE_OUTCOME,
	]
	if _atmosphere_active and not was_active:
		_atmosphere_elapsed = 0.0
	elif not _atmosphere_active:
		_atmosphere_elapsed = 0.0
	_apply_atmosphere_projection()


func _advance_atmosphere(delta: float) -> void:
	if not _atmosphere_active or delta <= 0.0:
		return
	_atmosphere_elapsed = fposmod(
		_atmosphere_elapsed + delta,
		ATMOSPHERE_CYCLE_SECONDS
	)
	_apply_atmosphere_projection()


func _apply_atmosphere_projection() -> void:
	if not is_node_ready():
		return
	var phase := (_atmosphere_elapsed / ATMOSPHERE_CYCLE_SECONDS) * TAU
	var drift := sin(phase)
	var breath := cos(phase)
	_fog_offset = drift * FOG_DRIFT_AMPLITUDE if _atmosphere_active else 0.0
	_light_offset = -drift * LIGHT_DRIFT_AMPLITUDE if _atmosphere_active else 0.0
	_fog_opacity = (
		FOG_OPACITY_BASE + breath * FOG_OPACITY_AMPLITUDE
		if _atmosphere_active
		else 0.0
	)
	_light_opacity = (
		LIGHT_OPACITY_BASE - breath * LIGHT_OPACITY_AMPLITUDE
		if _atmosphere_active
		else 0.0
	)
	_fog_drift.position = FOG_BASE_POSITION + Vector2(_fog_offset, 0.0)
	_light_drift.position = LIGHT_BASE_POSITION + Vector2(_light_offset, 0.0)
	_fog_drift.self_modulate = Color(0.82, 0.92, 0.88, _fog_opacity)
	_light_drift.self_modulate = Color(1.0, 0.94, 0.76, _light_opacity)


func _apply_choice_mode() -> void:
	_choice_control.visible = _choice_phase
	_choice_control.mouse_filter = (
		Control.MOUSE_FILTER_STOP
		if _choice_phase
		else Control.MOUSE_FILTER_IGNORE
	)
	var buttons: Array[Button] = [
		_choice_control.get_node("ChoiceGroup/ObeyStopButton") as Button,
		_choice_control.get_node("ChoiceGroup/CrossCarefullyButton") as Button,
		_choice_control.get_node("ChoiceGroup/DeferJudgmentButton") as Button,
		_choice_control.get_node("CommitButton") as Button,
	]
	for button in buttons:
		if button == null:
			continue
		if not _choice_phase:
			button.disabled = true
			button.focus_mode = Control.FOCUS_NONE
		else:
			button.focus_mode = Control.FOCUS_ALL


func _resolve_initial_action_text(action_id: StringName) -> String:
	var label := _resolve_action_label(action_id)
	return INITIAL_ACTION_PREFIX + label if not label.is_empty() else ""


func _resolve_action_label(action_id: StringName) -> String:
	if _scene_content == null or action_id == &"":
		return ""
	for key in _scene_content.action_labels.keys():
		if _as_string_name(key) != action_id:
			continue
		var value: Variant = _scene_content.action_labels[key]
		return String(value) if typeof(value) == TYPE_STRING else ""
	return ""


func _resolve_revealed_copy() -> MethodSceneCopy:
	if (
		_repository == null
		or _snapshot["method_ids"].size() != 1
		or _snapshot["eligibility_scene_id"] != SCENE_ID
		or not bool(_snapshot["lens_revealed"])
	):
		return null
	var method_id := _as_string_name(_snapshot["method_ids"][0])
	if method_id == &"" or not _snapshot["eligible_method_ids"].has(method_id):
		return null
	var authored_copy := _repository.find_method_scene_copy(method_id, SCENE_ID)
	if authored_copy == null:
		return null
	var reason_key := _dictionary_id_value(
		_snapshot["reason_copy_keys"],
		method_id
	)
	if (
		reason_key != authored_copy.reason_key
		or _snapshot["lens_reason_key"] != authored_copy.reason_key
		or _snapshot["lens_observation_key"] != authored_copy.observation_key
		or _snapshot["lens_question_key"] != authored_copy.question_key
	):
		return null
	return authored_copy


func _on_child_judgment_intent_requested(event: Dictionary) -> void:
	judgment_intent_requested.emit(event.duplicate(true))


func _on_child_lens_intent_requested(event: Dictionary) -> void:
	lens_intent_requested.emit(event.duplicate(true))


func _on_child_route_outcome_intent_requested(event: Dictionary) -> void:
	route_outcome_intent_requested.emit(event.duplicate(true))


func _rect_relative_to_view(control: Control) -> Rect2:
	var view_rect := get_global_rect()
	var control_rect := control.get_global_rect()
	return Rect2(control_rect.position - view_rect.position, control_rect.size)


static func _offset_rect(rect: Rect2, offset: Vector2) -> Rect2:
	return Rect2(rect.position + offset, rect.size)


static func _texture_resource_path(texture_rect: TextureRect) -> String:
	if texture_rect.texture == null:
		return ""
	return texture_rect.texture.resource_path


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
	values: Dictionary,
	expected_key: StringName
) -> StringName:
	for key in values.keys():
		if _as_string_name(key) == expected_key:
			return _as_string_name(values[key])
	return &""


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
