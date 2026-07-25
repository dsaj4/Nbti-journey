class_name ChoiceCommitControl
extends Control

signal judgment_intent_requested(event: Dictionary)

const ACTION_IDS: Array[StringName] = [
	&"obey_stop",
	&"cross_carefully",
	&"defer_judgment",
]
const ATLAS_REGION_NAMES := {
	"normal": "button_surface",
	"focus": "focus_frame",
	"selected": "selected_frame",
	"disabled": "disabled_surface",
}
const _BUTTON_PATHS := {
	&"obey_stop": ^"ChoiceGroup/ObeyStopButton",
	&"cross_carefully": ^"ChoiceGroup/CrossCarefullyButton",
	&"defer_judgment": ^"ChoiceGroup/DeferJudgmentButton",
}

@onready var _choice_group: Control = $ChoiceGroup
@onready var _commit_button: Button = $CommitButton

var _buttons: Dictionary = {}
var _action_labels: Dictionary = {}
var _phase_id: StringName = &""
var _pending_action: StringName = &""
var _initial_action: StringName = &""
var _final_action: StringName = &""
var _selected_action: StringName = &""
var _locked := false
var _active := false


func _ready() -> void:
	for action_id in ACTION_IDS:
		var button := get_node(_BUTTON_PATHS[action_id]) as Button
		_buttons[action_id] = button
		button.pressed.connect(_on_choice_pressed.bind(action_id))
	_commit_button.pressed.connect(_on_commit_pressed)
	_render_projection()
	call_deferred("_focus_first_choice")


func configure_action_labels(action_labels: Dictionary) -> void:
	_action_labels.clear()
	for action_id in ACTION_IDS:
		var label := _find_action_label(action_labels, action_id)
		if not label.is_empty():
			_action_labels[action_id] = label
	if is_node_ready():
		_render_projection()


func apply_snapshot(snapshot: Dictionary) -> void:
	_phase_id = _as_string_name(snapshot.get("phase_id", &""))
	_pending_action = _as_string_name(snapshot.get("pending_action", &""))
	_initial_action = _as_string_name(snapshot.get("initial_action", &""))
	_final_action = _as_string_name(snapshot.get("final_action", &""))
	_active = _phase_id in [
		JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL,
		JourneyFlowSystem.PHASE_SCAR_GATE_FINAL,
	]
	_locked = _resolve_committed_action() != &""
	_selected_action = _resolve_selected_action()
	if is_node_ready():
		_render_projection()


func simulate_preselect(action_id: StringName) -> void:
	_handle_preselect(action_id)


func simulate_commit() -> void:
	_handle_commit()


func get_projection_snapshot() -> Dictionary:
	var labels: Array[String] = []
	var row_rects: Array[Rect2] = []
	var choice_disabled: Array[bool] = []
	var selected_frames_visible: Array[bool] = []
	for action_id in ACTION_IDS:
		labels.append(String(_action_labels.get(action_id, "")))
		var button := _buttons.get(action_id) as Button
		if button == null:
			row_rects.append(Rect2())
			choice_disabled.append(false)
			selected_frames_visible.append(false)
			continue
		row_rects.append(_rect_relative_to_root(button))
		choice_disabled.append(button.disabled)
		var selected_frame := button.get_node("SelectedFrame") as NinePatchRect
		selected_frames_visible.append(selected_frame.visible)

	var focus_order: Array[StringName] = []
	focus_order.append_array(ACTION_IDS)
	focus_order.append(&"commit")
	return {
		"content": {
			"action_ids": ACTION_IDS.duplicate(),
			"action_labels": labels,
			"commit_text": _commit_button.text if _commit_button != null else "",
		},
		"state": {
			"phase_id": _phase_id,
			"pending_action": _pending_action,
			"initial_action": _initial_action,
			"final_action": _final_action,
			"selected_action": _selected_action,
			"active": _active,
			"locked": _locked,
			"choice_disabled": choice_disabled,
			"selected_frames_visible": selected_frames_visible,
			"commit_disabled": (
				_commit_button.disabled if _commit_button != null else true
			),
		},
		"layout": {
			"choice_group": (
				_rect_relative_to_root(_choice_group)
				if _choice_group != null
				else Rect2()
			),
			"choice_rows": row_rects,
			"commit": (
				_rect_relative_to_root(_commit_button)
				if _commit_button != null
				else Rect2()
			),
		},
		"focus_order": focus_order,
		"atlas_regions": ATLAS_REGION_NAMES.duplicate(true),
	}


func _on_choice_pressed(action_id: StringName) -> void:
	_handle_preselect(action_id)


func _on_commit_pressed() -> void:
	_handle_commit()


func _handle_preselect(action_id: StringName) -> void:
	if not _active or _locked or not _is_configured_action(action_id):
		return
	var button := _buttons.get(action_id) as Button
	if button == null or button.disabled:
		return
	judgment_intent_requested.emit(
		JudgmentSystem.make_preselect_action(action_id)
	)


func _handle_commit() -> void:
	if not _active or _locked or _selected_action == &"":
		return
	if _commit_button == null or _commit_button.disabled:
		return
	var event := JudgmentSystem.make_commit_initial_action()
	if _phase_id == JourneyFlowSystem.PHASE_SCAR_GATE_FINAL:
		event = JudgmentSystem.make_commit_final_action()
	judgment_intent_requested.emit(event)


func _render_projection() -> void:
	_selected_action = _resolve_selected_action()
	for action_id in ACTION_IDS:
		var button := _buttons.get(action_id) as Button
		if button == null:
			continue
		button.text = String(_action_labels.get(action_id, ""))
		button.disabled = not _active or _locked
		var selected_frame := button.get_node("SelectedFrame") as NinePatchRect
		selected_frame.visible = action_id == _selected_action
	_commit_button.disabled = not _active or _locked or _selected_action == &""


func _resolve_selected_action() -> StringName:
	var committed_action := _resolve_committed_action()
	if _is_configured_action(committed_action):
		return committed_action
	if _is_configured_action(_pending_action):
		return _pending_action
	return &""


func _resolve_committed_action() -> StringName:
	if _phase_id == JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL:
		return _initial_action
	if _phase_id == JourneyFlowSystem.PHASE_SCAR_GATE_FINAL:
		return _final_action
	return &""


func _is_configured_action(action_id: StringName) -> bool:
	return ACTION_IDS.has(action_id) and _action_labels.has(action_id)


func _focus_first_choice() -> void:
	if not _active or _locked or not is_inside_tree():
		return
	var first_button := _buttons.get(ACTION_IDS[0]) as Button
	if first_button != null and not first_button.disabled:
		first_button.grab_focus()


func _rect_relative_to_root(control: Control) -> Rect2:
	var root_rect := get_global_rect()
	var control_rect := control.get_global_rect()
	return Rect2(control_rect.position - root_rect.position, control_rect.size)


static func _find_action_label(
	action_labels: Dictionary,
	action_id: StringName
) -> String:
	for key in action_labels.keys():
		if _as_string_name(key) != action_id:
			continue
		var value: Variant = action_labels[key]
		if typeof(value) == TYPE_STRING:
			return String(value)
	return ""


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
