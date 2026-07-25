class_name RouteFeedbackOverlay
extends Control

signal route_outcome_intent_requested(event: Dictionary)
signal presentation_motion_completed(kind: StringName)

const SCENE_ID := &"scar_gate"
const STAMP_PATH := "res://assets/ui/decision_stamp.png"
const FONT_PATH := "res://assets/fonts/NotoSansSC-Regular.ttf"
const SAME_SENTENCE := "看过这一视角后，你仍选择“%s”。"
const CHANGED_SENTENCE := "看过这一视角后，你从“%s”调整为“%s”。"
const REVEAL_DURATION_SECONDS := 0.8
const ROUTE_POINTS := {
	&"route_mark.obey_stop": [
		Vector2(104, 604),
		Vector2(338, 574),
		Vector2(524, 612),
		Vector2(642, 674),
	],
	&"route_mark.cross_carefully": [
		Vector2(92, 642),
		Vector2(326, 596),
		Vector2(594, 622),
		Vector2(866, 566),
		Vector2(1178, 610),
	],
	&"route_mark.defer_judgment": [
		Vector2(132, 626),
		Vector2(354, 584),
		Vector2(568, 626),
		Vector2(782, 584),
		Vector2(1004, 626),
	],
}

@onready var _input_blocker: Button = $InputBlocker
@onready var _route_line: Line2D = $RouteLine
@onready var _feedback_surface: NinePatchRect = $FeedbackSurface
@onready var _decision_stamp: TextureRect = $DecisionStamp
@onready var _feedback_sentence: Label = $FeedbackSentence

var _content_loaded := false
var _content_errors: Array[String] = []
var _action_labels: Dictionary = {}
var _phase_id: StringName = &""
var _initial_action: StringName = &""
var _final_action: StringName = &""
var _route_mark_key: StringName = &""
var _sentence := ""
var _projection_visible := false
var _completion_requested := false
var _projection_identity := ""
var _target_route_points := PackedVector2Array()
var _motion_elapsed := 0.0
var _motion_progress := 0.0
var _motion_active := false
var _motion_completion_emitted := false
var _stamp_opacity := 1.0
var _sentence_opacity := 1.0
var _line_progress := 1.0


func _ready() -> void:
	_input_blocker.pressed.connect(_on_input_blocker_pressed)
	_load_action_labels()
	var previous_visible := _projection_visible
	_render_projection()
	_update_motion_transition(previous_visible, "")
	_apply_motion_projection()
	set_process(_motion_active)


func _process(delta: float) -> void:
	_advance_motion(delta)


func apply_snapshot(snapshot: Dictionary) -> void:
	var previous_visible := _projection_visible
	var previous_identity := _projection_identity
	_phase_id = _as_string_name(snapshot.get("phase_id", &""))
	_initial_action = _as_string_name(snapshot.get("initial_action", &""))
	_final_action = _as_string_name(snapshot.get("final_action", &""))
	_route_mark_key = _as_string_name(snapshot.get("route_mark_key", &""))
	var next_identity := "%s|%s|%s|%s" % [
		_phase_id,
		_initial_action,
		_final_action,
		_route_mark_key,
	]
	if next_identity != _projection_identity:
		_completion_requested = false
	_projection_identity = next_identity
	if is_node_ready():
		_render_projection()
		_update_motion_transition(previous_visible, previous_identity)
		_apply_motion_projection()
		set_process(_motion_active)


func simulate_complete() -> void:
	_handle_completion_request()


func simulate_advance_motion(delta: float) -> void:
	_advance_motion(delta)


func get_projection_snapshot() -> Dictionary:
	return {
		"content": {
			"loaded": _content_loaded,
			"errors": _content_errors.duplicate(),
			"sentence": _sentence,
			"initial_label": _action_label(_initial_action),
			"final_label": _action_label(_final_action),
		},
		"state": {
			"phase_id": _phase_id,
			"initial_action": _initial_action,
			"final_action": _final_action,
			"route_mark_key": _route_mark_key,
			"visible": _projection_visible,
			"completion_requested": _completion_requested,
			"motion": {
				"active": _motion_active,
				"elapsed": _motion_elapsed,
				"duration": REVEAL_DURATION_SECONDS,
				"progress": _motion_progress,
				"stamp_opacity": _stamp_opacity,
				"sentence_opacity": _sentence_opacity,
				"line_progress": _line_progress,
				"completion_emitted": _motion_completion_emitted,
			},
		},
		"layout": {
			"canvas": Rect2(Vector2.ZERO, size),
			"surface": _rect_relative_to_root(_feedback_surface),
			"stamp": _rect_relative_to_root(_decision_stamp),
			"sentence": _rect_relative_to_root(_feedback_sentence),
			"route_line_bounds": _points_bounds(_target_route_points),
		},
		"resource_paths": {
			"decision_stamp": _texture_resource_path(_decision_stamp),
			"font": _font_resource_path(_feedback_sentence),
		},
		"route_points": _target_route_points.duplicate(),
		"visible_route_points": _route_line.points.duplicate(),
		"tree": {
			"input_blocker": ^"InputBlocker",
			"route_line": ^"RouteLine",
			"surface": ^"FeedbackSurface",
			"stamp": ^"DecisionStamp",
			"sentence": ^"FeedbackSentence",
		},
	}


func _load_action_labels() -> void:
	_content_loaded = false
	_content_errors.clear()
	_action_labels.clear()
	var repository := ContentRepository.new()
	if not repository.load_all():
		_content_errors.append_array(repository.get_errors())
		return
	var scene := repository.get_scene_requirement(SCENE_ID)
	if scene == null:
		_content_errors.append("missing scar_gate scene requirement")
		return
	_action_labels = scene.action_labels.duplicate(true)
	_content_loaded = true


func _render_projection() -> void:
	var expected_route_mark := RouteOutcomeSystem.route_mark_for_final_action(
		_final_action
	)
	_projection_visible = (
		_content_loaded
		and _phase_id == JourneyFlowSystem.PHASE_ROUTE_OUTCOME
		and _is_authored_action(_initial_action)
		and _is_authored_action(_final_action)
		and expected_route_mark != &""
		and _route_mark_key == expected_route_mark
	)
	_sentence = ""
	_target_route_points.clear()
	if _projection_visible:
		_sentence = _build_sentence()
		var point_values: Array = ROUTE_POINTS.get(
			_route_mark_key,
			[]
		)
		_target_route_points = PackedVector2Array(point_values)
	_feedback_sentence.text = _sentence
	visible = _projection_visible
	_input_blocker.disabled = not _projection_visible or _completion_requested
	_apply_motion_projection()


func _update_motion_transition(
	previous_visible: bool,
	previous_identity: String
) -> void:
	if not _projection_visible:
		_motion_elapsed = 0.0
		_motion_progress = 0.0
		_motion_active = false
		_motion_completion_emitted = false
		return
	if not previous_visible or previous_identity != _projection_identity:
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
		presentation_motion_completed.emit(&"route_feedback_reveal")


func _apply_motion_projection() -> void:
	_stamp_opacity = 1.0
	_sentence_opacity = 1.0
	_line_progress = 1.0
	if _projection_visible and (_motion_active or _motion_progress < 1.0):
		_stamp_opacity = clampf(_motion_progress / 0.5, 0.0, 1.0)
		_sentence_opacity = clampf(
			(_motion_progress - 0.12) / 0.58,
			0.0,
			1.0
		)
		_line_progress = clampf(
			(_motion_progress - 0.22) / 0.78,
			0.0,
			1.0
		)
	_decision_stamp.self_modulate = Color(1, 1, 1, _stamp_opacity)
	_feedback_sentence.self_modulate = Color(1, 1, 1, _sentence_opacity)
	_route_line.points = (
		_partial_points(_target_route_points, _line_progress)
		if _projection_visible
		else PackedVector2Array()
	)


func _build_sentence() -> String:
	var initial_label := _action_label(_initial_action)
	var final_label := _action_label(_final_action)
	if _initial_action == _final_action:
		return SAME_SENTENCE % final_label
	return CHANGED_SENTENCE % [initial_label, final_label]


func _handle_completion_request() -> void:
	if not _projection_visible or _completion_requested:
		return
	_completion_requested = true
	_input_blocker.disabled = true
	route_outcome_intent_requested.emit(
		RouteOutcomeSystem.make_complete_route_outcome()
	)


func _on_input_blocker_pressed() -> void:
	_handle_completion_request()


func _is_authored_action(action_id: StringName) -> bool:
	return not _action_label(action_id).is_empty()


func _action_label(action_id: StringName) -> String:
	for key in _action_labels.keys():
		if _as_string_name(key) != action_id:
			continue
		var value: Variant = _action_labels[key]
		return String(value) if typeof(value) == TYPE_STRING else ""
	return ""


func _rect_relative_to_root(control: Control) -> Rect2:
	var root_rect := get_global_rect()
	var control_rect := control.get_global_rect()
	return Rect2(control_rect.position - root_rect.position, control_rect.size)


static func _points_bounds(points: PackedVector2Array) -> Rect2:
	if points.is_empty():
		return Rect2()
	var minimum := points[0]
	var maximum := points[0]
	for point in points:
		minimum = minimum.min(point)
		maximum = maximum.max(point)
	return Rect2(minimum, maximum - minimum)


static func _partial_points(
	points: PackedVector2Array,
	progress: float
) -> PackedVector2Array:
	if points.is_empty() or progress <= 0.0:
		return PackedVector2Array()
	if progress >= 1.0 or points.size() == 1:
		return points.duplicate()
	var total_length := 0.0
	for index in range(1, points.size()):
		total_length += points[index - 1].distance_to(points[index])
	var remaining := total_length * progress
	var visible_points := PackedVector2Array([points[0]])
	for index in range(1, points.size()):
		var start := points[index - 1]
		var finish := points[index]
		var segment_length := start.distance_to(finish)
		if remaining >= segment_length:
			visible_points.append(finish)
			remaining -= segment_length
			continue
		if segment_length > 0.0:
			visible_points.append(start.lerp(finish, remaining / segment_length))
		break
	return visible_points


static func _texture_resource_path(texture_rect: TextureRect) -> String:
	return (
		texture_rect.texture.resource_path
		if texture_rect.texture != null
		else ""
	)


static func _font_resource_path(label: Label) -> String:
	var font := label.get_theme_font("font")
	return font.resource_path if font != null else ""


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
