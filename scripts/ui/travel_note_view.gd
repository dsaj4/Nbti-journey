class_name TravelNoteView
extends Control

signal ui_intent_requested(event: Dictionary)
signal presentation_motion_completed(kind: StringName)

const BACKGROUND_PATH := "res://assets/backgrounds/journey_map_first_segment.png"
const FRAME_PATH := "res://assets/ui/travel_note_frame.png"
const ROUTE_MOTIF_PATH := "res://assets/ui/travel_note_route_motif.png"
const STAMP_PATH := "res://assets/ui/decision_stamp.png"
const ATLAS_PATH := "res://assets/ui/ui_panel_kit.png"
const FONT_PATH := "res://assets/fonts/NotoSansSC-Regular.ttf"
const REVEAL_DURATION_SECONDS := 1.0
const ATLAS_REGION_NAMES := {
	"normal": "button_surface",
	"focus": "focus_frame",
	"disabled": "disabled_surface",
}
const REQUIRED_ID_FIELDS := [
	"scene_id",
	"guide_id",
	"route_id",
	"method_id",
	"initial_action_id",
	"final_action_id",
	"unchosen_guide_id",
	"route_mark_key",
]
const REQUIRED_TEXT_FIELDS := [
	"location",
	"guide",
	"method",
	"match_reason",
	"initial_action",
	"observation",
	"final_action",
	"decision_summary",
	"unchosen_guide",
	"safety_statement",
]

@onready var _landscape: TextureRect = $Landscape
@onready var _note_frame: TextureRect = $NoteFrame
@onready var _header: Label = $Header
@onready var _decision_stamp: TextureRect = $DecisionStamp
@onready var _left_column: Control = $LeftEvidenceColumn
@onready var _location_value: Label = $LeftEvidenceColumn/LocationValue
@onready var _guide_value: Label = $LeftEvidenceColumn/GuideValue
@onready var _method_value: Label = $LeftEvidenceColumn/MethodValue
@onready var _reason_value: Label = $LeftEvidenceColumn/MatchReasonValue
@onready var _unchosen_guide_value: Label = $LeftEvidenceColumn/UnchosenGuideValue
@onready var _right_column: Control = $RightJudgmentColumn
@onready var _initial_action_value: Label = $RightJudgmentColumn/InitialActionValue
@onready var _observation_value: Label = $RightJudgmentColumn/ObservationValue
@onready var _final_action_value: Label = $RightJudgmentColumn/FinalActionValue
@onready var _decision_summary_value: Label = (
	$RightJudgmentColumn/DecisionSummaryValue
)
@onready var _route_motif: TextureRect = $RouteMotif
@onready var _safety_statement: Label = $SafetyStatement
@onready var _commands: Control = $Commands
@onready var _restart_button: Button = $Commands/RestartButton
@onready var _return_title_button: Button = $Commands/ReturnTitleButton

var _fields: Dictionary = {}
var _projection_valid := false
var _initial_focus_pending := false
var _projection_identity := ""
var _motion_elapsed := 0.0
var _motion_progress := 0.0
var _motion_active := false
var _motion_completion_emitted := false
var _header_opacity := 1.0
var _left_fields_opacity := 1.0
var _right_fields_opacity := 1.0
var _footer_opacity := 1.0


func _ready() -> void:
	_restart_button.pressed.connect(_on_restart_pressed)
	_return_title_button.pressed.connect(_on_return_title_pressed)
	_render_projection()
	set_process(_motion_active)


func _process(delta: float) -> void:
	_advance_motion(delta)


func apply_snapshot(snapshot: Dictionary) -> void:
	var was_valid := _projection_valid
	var previous_identity := _projection_identity
	_fields = _read_fields(snapshot.get("travel_note_fields", {}))
	_projection_valid = not _fields.is_empty()
	_projection_identity = _fields_identity(_fields)
	_initial_focus_pending = _projection_valid and not was_valid
	_update_motion_transition(was_valid, previous_identity)
	if is_node_ready():
		_render_projection()
		set_process(_motion_active)


func simulate_restart() -> void:
	_handle_restart()


func simulate_return_title() -> void:
	_handle_return_title()


func simulate_advance_motion(delta: float) -> void:
	_advance_motion(delta)


func get_content_layout_snapshot() -> Dictionary:
	return {
		"content": {
			"fields": _fields.duplicate(true),
			"header": _header.text,
			"location": _location_value.text,
			"guide": _guide_value.text,
			"method": _method_value.text,
			"match_reason": _reason_value.text,
			"initial_action": _initial_action_value.text,
			"observation": _observation_value.text,
			"final_action": _final_action_value.text,
			"decision_summary": _decision_summary_value.text,
			"unchosen_guide": _unchosen_guide_value.text,
			"safety_statement": _safety_statement.text,
			"restart_command": _restart_button.text,
			"return_title_command": _return_title_button.text,
		},
		"state": {
			"valid": _projection_valid,
			"visible": visible,
			"restart_disabled": _restart_button.disabled,
			"return_title_disabled": _return_title_button.disabled,
			"restart_focus_mode": _restart_button.focus_mode,
			"return_title_focus_mode": _return_title_button.focus_mode,
			"motion": {
				"identity": _projection_identity,
				"active": _motion_active,
				"elapsed": _motion_elapsed,
				"duration": REVEAL_DURATION_SECONDS,
				"progress": _motion_progress,
				"header_opacity": _header_opacity,
				"left_fields_opacity": _left_fields_opacity,
				"right_fields_opacity": _right_fields_opacity,
				"footer_opacity": _footer_opacity,
				"completion_emitted": _motion_completion_emitted,
			},
		},
		"layout": {
			"canvas": Rect2(Vector2.ZERO, size),
			"landscape": _rect_relative_to_root(_landscape),
			"note_frame": _rect_relative_to_root(_note_frame),
			"header": _rect_relative_to_root(_header),
			"decision_stamp": _rect_relative_to_root(_decision_stamp),
			"left_column": _rect_relative_to_root(_left_column),
			"right_column": _rect_relative_to_root(_right_column),
			"route_motif": _rect_relative_to_root(_route_motif),
			"safety_statement": _rect_relative_to_root(_safety_statement),
			"commands": _rect_relative_to_root(_commands),
			"restart_button": _rect_relative_to_root(_restart_button),
			"return_title_button": _rect_relative_to_root(_return_title_button),
			"left_values": {
				"location": _rect_relative_to_root(_location_value),
				"guide": _rect_relative_to_root(_guide_value),
				"method": _rect_relative_to_root(_method_value),
				"match_reason": _rect_relative_to_root(_reason_value),
				"unchosen_guide": _rect_relative_to_root(
					_unchosen_guide_value
				),
			},
			"right_values": {
				"initial_action": _rect_relative_to_root(_initial_action_value),
				"observation": _rect_relative_to_root(_observation_value),
				"final_action": _rect_relative_to_root(_final_action_value),
				"decision_summary": _rect_relative_to_root(
					_decision_summary_value
				),
			},
		},
		"resource_paths": {
			"landscape": _texture_resource_path(_landscape),
			"note_frame": _texture_resource_path(_note_frame),
			"route_motif": _texture_resource_path(_route_motif),
			"decision_stamp": _texture_resource_path(_decision_stamp),
			"font": _font_resource_path(_header),
			"button_atlas": _button_atlas_path(_restart_button),
		},
		"atlas_regions": ATLAS_REGION_NAMES.duplicate(true),
		"focus_order": [
			^"Commands/RestartButton",
			^"Commands/ReturnTitleButton",
		],
		"tree": {
			"landscape": ^"Landscape",
			"note_frame": ^"NoteFrame",
			"header": ^"Header",
			"decision_stamp": ^"DecisionStamp",
			"left_column": ^"LeftEvidenceColumn",
			"right_column": ^"RightJudgmentColumn",
			"route_motif": ^"RouteMotif",
			"safety_statement": ^"SafetyStatement",
			"commands": ^"Commands",
			"restart_button": ^"Commands/RestartButton",
			"return_title_button": ^"Commands/ReturnTitleButton",
		},
	}


func get_projection_snapshot() -> Dictionary:
	return get_content_layout_snapshot()


func _render_projection() -> void:
	_location_value.text = String(_fields.get("location", ""))
	_guide_value.text = String(_fields.get("guide", ""))
	_method_value.text = String(_fields.get("method", ""))
	_reason_value.text = String(_fields.get("match_reason", ""))
	_unchosen_guide_value.text = String(_fields.get("unchosen_guide", ""))
	_initial_action_value.text = String(_fields.get("initial_action", ""))
	_observation_value.text = String(_fields.get("observation", ""))
	_final_action_value.text = String(_fields.get("final_action", ""))
	_decision_summary_value.text = String(_fields.get("decision_summary", ""))
	_safety_statement.text = String(_fields.get("safety_statement", ""))
	visible = _projection_valid
	_restart_button.disabled = not _projection_valid
	_return_title_button.disabled = not _projection_valid
	var focus_mode := Control.FOCUS_ALL if _projection_valid else Control.FOCUS_NONE
	_restart_button.focus_mode = focus_mode
	_return_title_button.focus_mode = focus_mode
	if not _projection_valid:
		_initial_focus_pending = false
		_restart_button.release_focus()
		_return_title_button.release_focus()
	elif _initial_focus_pending:
		_initial_focus_pending = false
		call_deferred("_focus_restart")
	_apply_motion_projection()


func _update_motion_transition(
	was_valid: bool,
	previous_identity: String
) -> void:
	if not _projection_valid:
		_motion_elapsed = 0.0
		_motion_progress = 0.0
		_motion_active = false
		_motion_completion_emitted = false
		return
	if not was_valid or previous_identity != _projection_identity:
		_motion_elapsed = 0.0
		_motion_progress = 0.0
		_motion_active = true
		_motion_completion_emitted = false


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
		presentation_motion_completed.emit(&"travel_note_reveal")


func _apply_motion_projection() -> void:
	_header_opacity = 1.0
	_left_fields_opacity = 1.0
	_right_fields_opacity = 1.0
	_footer_opacity = 1.0
	if _projection_valid and (_motion_active or _motion_progress < 1.0):
		_header_opacity = clampf(_motion_progress / 0.34, 0.0, 1.0)
		_left_fields_opacity = clampf(
			(_motion_progress - 0.08) / 0.52,
			0.0,
			1.0
		)
		_right_fields_opacity = clampf(
			(_motion_progress - 0.22) / 0.54,
			0.0,
			1.0
		)
		_footer_opacity = clampf(
			(_motion_progress - 0.48) / 0.52,
			0.0,
			1.0
		)
	_header.self_modulate = Color(1, 1, 1, _header_opacity)
	_decision_stamp.self_modulate = Color(1, 1, 1, _header_opacity)
	_left_column.self_modulate = Color(1, 1, 1, _left_fields_opacity)
	_right_column.self_modulate = Color(1, 1, 1, _right_fields_opacity)
	_route_motif.self_modulate = Color(1, 1, 1, _footer_opacity)
	_safety_statement.self_modulate = Color(1, 1, 1, _footer_opacity)
	_commands.self_modulate = Color.WHITE


func _handle_restart() -> void:
	if not _projection_valid or _restart_button.disabled:
		return
	ui_intent_requested.emit(
		JourneyFlowSystem.make_ui_intent(
			JourneyFlowSystem.INTENT_RESTART_JOURNEY
		)
	)


func _handle_return_title() -> void:
	if not _projection_valid or _return_title_button.disabled:
		return
	ui_intent_requested.emit(
		JourneyFlowSystem.make_ui_intent(
			JourneyFlowSystem.INTENT_RETURN_TITLE
		)
	)


func _on_restart_pressed() -> void:
	_handle_restart()


func _on_return_title_pressed() -> void:
	_handle_return_title()


func _focus_restart() -> void:
	if (
		_projection_valid
		and is_inside_tree()
		and not _restart_button.disabled
	):
		_restart_button.grab_focus()


func _rect_relative_to_root(control: Control) -> Rect2:
	var root_rect := get_global_rect()
	var control_rect := control.get_global_rect()
	return Rect2(control_rect.position - root_rect.position, control_rect.size)


static func _read_fields(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	var source: Dictionary = value
	var result: Dictionary = {}
	for field_name in REQUIRED_ID_FIELDS:
		var field_id := _as_string_name(source.get(field_name, &""))
		if field_id == &"":
			return {}
		result[field_name] = field_id
	for field_name in REQUIRED_TEXT_FIELDS:
		var field_value: Variant = source.get(field_name, "")
		if (
			typeof(field_value) != TYPE_STRING
			or String(field_value).strip_edges().is_empty()
		):
			return {}
		result[field_name] = String(field_value)
	return result


static func _fields_identity(fields: Dictionary) -> String:
	if fields.is_empty():
		return ""
	var parts: PackedStringArray = []
	for field_name in REQUIRED_ID_FIELDS:
		parts.append(String(fields.get(field_name, &"")))
	return "|".join(parts)


static func _texture_resource_path(texture_rect: TextureRect) -> String:
	return (
		texture_rect.texture.resource_path
		if texture_rect.texture != null
		else ""
	)


static func _font_resource_path(label: Label) -> String:
	var font := label.get_theme_font("font")
	return font.resource_path if font != null else ""


static func _button_atlas_path(button: Button) -> String:
	var style := button.get_theme_stylebox("normal") as StyleBoxTexture
	if style == null or not style.texture is AtlasTexture:
		return ""
	var texture := style.texture as AtlasTexture
	return texture.atlas.resource_path if texture.atlas != null else ""


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
