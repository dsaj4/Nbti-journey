class_name MethodCardControl
extends Control

signal lens_intent_requested(event: Dictionary)
signal presentation_motion_completed(kind: StringName)

const CARD_SIZE := Vector2(260, 360)
const PHASE_GUIDE_REWARD := &"guide_reward"
const PHASE_METHOD_LENS := &"method_lens"
const PHASE_SCAR_GATE_FINAL := &"scar_gate_final"
const SCENE_SCAR_GATE := &"scar_gate"
const REVEAL_TEXT := "展开视角"
const REWARD_TEXT := "已获得"
const REVEAL_DURATION_SECONDS := 0.48

const FRAME_PATH := "res://assets/ui/method_card_frame.png"
const FONT_PATH := "res://assets/fonts/NotoSansSC-Regular.ttf"
const BUTTON_ATLAS_PATH := "res://assets/ui/ui_panel_kit.png"
const EMBLEM_PATHS := {
	&"wenxi": "res://assets/cards/wenxi_emblem.png",
	&"yanhen": "res://assets/cards/yanhen_emblem.png",
}
const ATLAS_REGION_NAMES := {
	"normal": "button_surface",
	"focus": "focus_frame",
	"disabled": "disabled_surface",
}
const NODE_PATHS := {
	"frame": ^"CardFrame",
	"emblem": ^"Emblem",
	"title": ^"TitleLabel",
	"prompt": ^"PromptLabel",
	"blind_spot": ^"BlindSpotLabel",
	"activate": ^"ActivationButton",
	"reveal": ^"RevealButton",
}
const NODE_TYPES := {
	"CardFrame": "TextureRect",
	"Emblem": "TextureRect",
	"TitleLabel": "Label",
	"PromptLabel": "Label",
	"BlindSpotLabel": "Label",
	"ActivationButton": "Button",
	"RevealButton": "Button",
}

@onready var _card_frame: TextureRect = $CardFrame
@onready var _emblem: TextureRect = $Emblem
@onready var _title_label: Label = $TitleLabel
@onready var _prompt_label: Label = $PromptLabel
@onready var _blind_spot_label: Label = $BlindSpotLabel
@onready var _activation_button: Button = $ActivationButton
@onready var _reveal_button: Button = $RevealButton

var _repository: ContentRepository = null
var _repository_errors: Array[String] = []
var _method_definition: MethodDefinition = null
var _authored_copy: MethodSceneCopy = null

var _phase_id: StringName = &""
var _guide_id: StringName = &""
var _route_id: StringName = &""
var _method_ids: Array[StringName] = []
var _eligibility_scene_id: StringName = &""
var _eligible_method_ids: Array[StringName] = []
var _reason_copy_keys: Dictionary = {}
var _lens_reason_key: StringName = &""
var _lens_observation_key: StringName = &""
var _lens_question_key: StringName = &""
var _lens_revealed := false

var _held_method_id: StringName = &""
var _emblem_path := ""
var _eligibility_valid := false
var _reward_mode := false
var _reward_valid := false
var _valid := false
var _has_lens_state := false
var _lens_keys_match := false
var _activated := false
var _activation_enabled := false
var _reveal_visible := false
var _reveal_enabled := false
var _focus_pending := false
var _motion_identity := ""
var _motion_elapsed := 0.0
var _motion_progress := 0.0
var _motion_active := false
var _motion_completion_emitted := false


func _ready() -> void:
	_activation_button.pressed.connect(_on_activation_pressed)
	_reveal_button.pressed.connect(_on_reveal_pressed)
	_ensure_repository()
	_resolve_projection()
	_render_projection()
	set_process(_motion_active)
	if _focus_pending:
		_focus_pending = false
		call_deferred("_focus_available_control")


func _process(delta: float) -> void:
	_advance_motion(delta)


func apply_snapshot(snapshot: Dictionary) -> void:
	var previous_valid := _valid
	var previous_method_id := _held_method_id
	var previous_activation_enabled := _activation_enabled
	var previous_reveal_enabled := _reveal_enabled
	_phase_id = _as_string_name(snapshot.get("phase_id", &""))
	_guide_id = _as_string_name(snapshot.get("guide_id", &""))
	_route_id = _as_string_name(snapshot.get("route_id", &""))
	_method_ids = _read_id_array(snapshot.get("method_ids", []))
	_eligibility_scene_id = _as_string_name(
		snapshot.get("eligibility_scene_id", &"")
	)
	_eligible_method_ids = _read_id_array(
		snapshot.get("eligible_method_ids", [])
	)
	var reason_copy_keys: Variant = snapshot.get("reason_copy_keys", {})
	_reason_copy_keys = (
		reason_copy_keys.duplicate(true)
		if typeof(reason_copy_keys) == TYPE_DICTIONARY
		else {}
	)
	_lens_reason_key = _as_string_name(snapshot.get("lens_reason_key", &""))
	_lens_observation_key = _as_string_name(
		snapshot.get("lens_observation_key", &"")
	)
	_lens_question_key = _as_string_name(
		snapshot.get("lens_question_key", &"")
	)
	_lens_revealed = bool(snapshot.get("lens_revealed", false))

	_ensure_repository()
	_resolve_projection()
	_update_motion_transition(previous_valid, previous_method_id)
	_focus_pending = (
		(_activation_enabled and not previous_activation_enabled)
		or (_reveal_enabled and not previous_reveal_enabled)
	)
	if is_node_ready():
		_render_projection()
		set_process(_motion_active)
		if _focus_pending:
			_focus_pending = false
			call_deferred("_focus_available_control")


func simulate_activate() -> void:
	_handle_activate()


func simulate_reveal() -> void:
	_handle_reveal()


func simulate_advance_motion(delta: float) -> void:
	_advance_motion(delta)


func get_projection_snapshot() -> Dictionary:
	var has_authored_copy := _valid and _authored_copy != null
	var content := {
		"method_id": _held_method_id if _valid else &"",
		"title": _method_definition.title if _valid else "",
		"prompt": _method_definition.prompt if _valid else "",
		"blind_spot": _method_definition.blind_spot if _valid else "",
		"reason": _authored_copy.reason if _activated and has_authored_copy else "",
		"reveal_text": _reveal_button.text if _reveal_button != null else "",
	}
	var authored_keys := {
		"title": _method_definition.title_key if _valid else &"",
		"prompt": _method_definition.prompt_key if _valid else &"",
		"blind_spot": _method_definition.blind_spot_key if _valid else &"",
		"reason": _authored_copy.reason_key if has_authored_copy else &"",
		"observation": _authored_copy.observation_key if has_authored_copy else &"",
		"question": _authored_copy.question_key if has_authored_copy else &"",
	}
	return {
		"content": content,
		"authored_keys": authored_keys,
		"state": {
			"phase_id": _phase_id,
			"guide_id": _guide_id,
			"route_id": _route_id,
			"held_method_id": _held_method_id,
			"eligibility_scene_id": _eligibility_scene_id,
			"eligibility_valid": _eligibility_valid,
			"reward_mode": _reward_mode,
			"reward_valid": _reward_valid,
			"valid": _valid,
			"has_lens_state": _has_lens_state,
			"lens_keys_match": _lens_keys_match,
			"activated": _activated,
			"revealed": _lens_revealed,
			"card_visible": _valid,
			"activation_visible": _valid and not _reward_mode,
			"activation_disabled": not _activation_enabled,
			"reveal_visible": _reveal_visible,
			"reveal_disabled": not _reveal_enabled,
			"lens_reason_key": _lens_reason_key,
			"lens_observation_key": _lens_observation_key,
			"lens_question_key": _lens_question_key,
			"repository_ready": _repository != null,
			"repository_errors": _repository_errors.duplicate(),
			"motion": {
				"identity": _motion_identity,
				"active": _motion_active,
				"elapsed": _motion_elapsed,
				"duration": REVEAL_DURATION_SECONDS,
				"progress": _motion_progress,
				"completion_emitted": _motion_completion_emitted,
			},
		},
		"layout": {
			"root": Rect2(Vector2.ZERO, CARD_SIZE),
			"frame": _rect_relative_to_root(_card_frame),
			"emblem": _rect_relative_to_root(_emblem),
			"title": _rect_relative_to_root(_title_label),
			"prompt": _rect_relative_to_root(_prompt_label),
			"blind_spot": _rect_relative_to_root(_blind_spot_label),
			"activate": _rect_relative_to_root(_activation_button),
			"reveal": _rect_relative_to_root(_reveal_button),
		},
		"resource_paths": {
			"frame": FRAME_PATH,
			"emblem": _emblem_path if _valid else "",
			"font": FONT_PATH,
			"button_atlas": BUTTON_ATLAS_PATH,
		},
		"focus_order": [^"ActivationButton", ^"RevealButton"],
		"atlas_regions": ATLAS_REGION_NAMES.duplicate(true),
		"tree": {
			"root_type": "Control",
			"node_paths": NODE_PATHS.duplicate(true),
			"node_types": NODE_TYPES.duplicate(true),
		},
	}


func _on_activation_pressed() -> void:
	_handle_activate()


func _on_reveal_pressed() -> void:
	_handle_reveal()


func _handle_activate() -> void:
	if not _activation_enabled or _held_method_id == &"":
		return
	lens_intent_requested.emit(
		MethodLensSystem.make_activate_method(_held_method_id)
	)


func _handle_reveal() -> void:
	if not _reveal_enabled:
		return
	lens_intent_requested.emit(
		MethodLensSystem.make_reveal_perspective()
	)


func _ensure_repository() -> void:
	if _repository != null:
		return
	var repository := ContentRepository.new()
	if repository.load_all():
		_repository = repository
		_repository_errors.clear()
		return
	_repository_errors = repository.get_errors()


func _resolve_projection() -> void:
	_method_definition = null
	_authored_copy = null
	_held_method_id = _single_id(_method_ids)
	_emblem_path = String(EMBLEM_PATHS.get(_held_method_id, ""))
	if _repository != null and _held_method_id != &"":
		_method_definition = _repository.get_method_definition(_held_method_id)
		_authored_copy = _repository.find_method_scene_copy(
			_held_method_id,
			SCENE_SCAR_GATE
		)

	var eligible_reason_key := _dictionary_id_value(
		_reason_copy_keys,
		_held_method_id
	)
	_eligibility_valid = (
		_method_ids.size() == 1
		and _method_definition != null
		and _authored_copy != null
		and not _emblem_path.is_empty()
		and _eligibility_scene_id == SCENE_SCAR_GATE
		and _eligible_method_ids.has(_held_method_id)
		and eligible_reason_key != &""
		and eligible_reason_key == _authored_copy.reason_key
	)
	_reward_mode = _phase_id == PHASE_GUIDE_REWARD
	var route_bundle := JourneyFlowSystem.route_bundle_for_guide(_guide_id)
	_reward_valid = (
		_reward_mode
		and _method_ids.size() == 1
		and _method_definition != null
		and not _emblem_path.is_empty()
		and _method_definition.guide_id == _guide_id
		and not route_bundle.is_empty()
		and _as_string_name(route_bundle.get("route_id", &"")) == _route_id
		and _as_string_name(route_bundle.get("method_id", &"")) == _held_method_id
	)
	var phase_supported := _phase_id in [
		PHASE_METHOD_LENS,
		PHASE_SCAR_GATE_FINAL,
	]
	_valid = _reward_valid or (_eligibility_valid and phase_supported)
	_has_lens_state = (
		_lens_reason_key != &""
		or _lens_observation_key != &""
		or _lens_question_key != &""
		or _lens_revealed
	)
	_lens_keys_match = (
		_valid
		and _lens_reason_key != &""
		and _lens_observation_key != &""
		and _lens_question_key != &""
		and _lens_reason_key == _authored_copy.reason_key
		and _lens_observation_key == _authored_copy.observation_key
		and _lens_question_key == _authored_copy.question_key
	)
	_activated = _lens_keys_match
	_activation_enabled = (
		_valid
		and _phase_id == PHASE_METHOD_LENS
		and not _has_lens_state
	)
	_reveal_visible = _reward_valid or _activated
	_reveal_enabled = (
		_valid
		and _phase_id == PHASE_METHOD_LENS
		and _activated
		and not _lens_revealed
	)


func _render_projection() -> void:
	_card_frame.visible = _valid
	_emblem.visible = _valid
	_title_label.visible = _valid
	_prompt_label.visible = _valid
	_blind_spot_label.visible = _valid
	_activation_button.visible = _valid and not _reward_mode
	_activation_button.disabled = not _activation_enabled
	_activation_button.focus_mode = (
		Control.FOCUS_ALL if _activation_enabled else Control.FOCUS_NONE
	)
	_reveal_button.visible = _reveal_visible
	_reveal_button.disabled = not _reveal_enabled
	_reveal_button.focus_mode = (
		Control.FOCUS_ALL if _reveal_enabled else Control.FOCUS_NONE
	)
	_reveal_button.text = REWARD_TEXT if _reward_valid else REVEAL_TEXT

	_title_label.text = _method_definition.title if _valid else ""
	_prompt_label.text = _method_definition.prompt if _valid else ""
	_blind_spot_label.text = _method_definition.blind_spot if _valid else ""
	_emblem.texture = (
		load(_emblem_path) as Texture2D
		if _valid
		else null
	)
	_apply_motion_projection()


func _update_motion_transition(
	previous_valid: bool,
	previous_method_id: StringName
) -> void:
	if not _valid:
		_motion_identity = ""
		_motion_elapsed = 0.0
		_motion_progress = 0.0
		_motion_active = false
		_motion_completion_emitted = false
		return
	var next_identity := String(_held_method_id)
	if not previous_valid or previous_method_id != _held_method_id:
		_motion_identity = next_identity
		_motion_elapsed = 0.0
		_motion_progress = 0.0
		_motion_active = true
		_motion_completion_emitted = false
	elif _motion_identity.is_empty():
		_motion_identity = next_identity


func _advance_motion(delta: float) -> void:
	if not _motion_active or delta <= 0.0:
		return
	_motion_elapsed = minf(_motion_elapsed + delta, REVEAL_DURATION_SECONDS)
	_motion_progress = clampf(
		_motion_elapsed / REVEAL_DURATION_SECONDS,
		0.0,
		1.0
	)
	if _motion_progress >= 1.0:
		_motion_active = false
		set_process(false)
	_apply_motion_projection()
	if not _motion_active and not _motion_completion_emitted:
		_motion_completion_emitted = true
		presentation_motion_completed.emit(&"method_card_unfold")


func _apply_motion_projection() -> void:
	var frame_alpha := 1.0
	var content_alpha := 1.0
	if _valid and (_motion_active or _motion_progress < 1.0):
		frame_alpha = lerpf(0.55, 1.0, _motion_progress)
		content_alpha = clampf((_motion_progress - 0.16) / 0.84, 0.0, 1.0)
	_card_frame.self_modulate = Color(1, 1, 1, frame_alpha)
	for control in [
		_emblem,
		_title_label,
		_prompt_label,
		_blind_spot_label,
		_activation_button,
		_reveal_button,
	]:
		control.self_modulate = Color(1, 1, 1, content_alpha)


func _focus_available_control() -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	if _activation_enabled:
		_activation_button.grab_focus()
	elif _reveal_enabled:
		_reveal_button.grab_focus()


func _rect_relative_to_root(control: Control) -> Rect2:
	if control == null:
		return Rect2()
	var root_rect := get_global_rect()
	var control_rect := control.get_global_rect()
	return Rect2(control_rect.position - root_rect.position, control_rect.size)


static func _read_id_array(value: Variant) -> Array[StringName]:
	var result: Array[StringName] = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for item in value:
		var item_id := _as_string_name(item)
		if item_id != &"":
			result.append(item_id)
	return result


static func _single_id(values: Array[StringName]) -> StringName:
	if values.size() != 1:
		return &""
	return values[0]


static func _dictionary_id_value(
	values: Dictionary,
	expected: StringName
) -> StringName:
	for key in values.keys():
		if _as_string_name(key) == expected:
			return _as_string_name(values[key])
	return &""


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
