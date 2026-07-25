class_name EvidenceRevealLayer
extends Control

signal presentation_motion_completed(kind: StringName)

const LAYER_SIZE := Vector2(420, 260)
const SCENE_SCAR_GATE := &"scar_gate"
const REVEAL_DURATION_SECONDS := 0.56
const EVIDENCE_PATHS := {
	&"wenxi": [
		"res://assets/props/scar_gate_stele.png",
		"res://assets/props/scar_gate_recarving.png",
	],
	&"yanhen": [
		"res://assets/props/scar_gate_ledger.png",
		"res://assets/props/scar_gate_footprints.png",
	],
}
const NODE_PATHS := {
	"primary": ^"PrimaryEvidence",
	"secondary": ^"SecondaryEvidence",
}
const NODE_TYPES := {
	"PrimaryEvidence": "TextureRect",
	"SecondaryEvidence": "TextureRect",
}

@onready var _primary_evidence: TextureRect = $PrimaryEvidence
@onready var _secondary_evidence: TextureRect = $SecondaryEvidence

var _repository: ContentRepository = null
var _repository_errors: Array[String] = []
var _authored_copy: MethodSceneCopy = null

var _method_ids: Array[StringName] = []
var _lens_reason_key: StringName = &""
var _lens_observation_key: StringName = &""
var _lens_question_key: StringName = &""
var _lens_revealed := false

var _held_method_id: StringName = &""
var _method_valid := false
var _lens_keys_match := false
var _projection_visible := false
var _resource_paths: Array[String] = []
var _motion_identity := ""
var _motion_elapsed := 0.0
var _motion_progress := 0.0
var _motion_active := false
var _motion_completion_emitted := false
var _primary_opacity := 1.0
var _secondary_opacity := 1.0


func _ready() -> void:
	_ensure_repository()
	_resolve_projection()
	_render_projection()
	set_process(_motion_active)


func _process(delta: float) -> void:
	_advance_motion(delta)


func apply_snapshot(snapshot: Dictionary) -> void:
	var previous_visible := _projection_visible
	var previous_method_id := _held_method_id
	_method_ids = _read_id_array(snapshot.get("method_ids", []))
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
	_update_motion_transition(previous_visible, previous_method_id)
	if is_node_ready():
		_render_projection()
		set_process(_motion_active)


func simulate_advance_motion(delta: float) -> void:
	_advance_motion(delta)


func get_projection_snapshot() -> Dictionary:
	var primary_rect := _rect_relative_to_root(_primary_evidence)
	var secondary_rect := _rect_relative_to_root(_secondary_evidence)
	var combined_bounds := _combined_bounds(primary_rect, secondary_rect)
	return {
		"content": {
			"method_id": _held_method_id if _projection_visible else &"",
			"scene_id": SCENE_SCAR_GATE if _projection_visible else &"",
			"copy_key": _authored_copy.copy_key if _projection_visible else &"",
		},
		"resource_paths": {
			"primary": _resource_paths[0] if _projection_visible else "",
			"secondary": _resource_paths[1] if _projection_visible else "",
		},
		"state": {
			"held_method_id": _held_method_id,
			"method_valid": _method_valid,
			"lens_reason_key": _lens_reason_key,
			"lens_observation_key": _lens_observation_key,
			"lens_question_key": _lens_question_key,
			"lens_revealed": _lens_revealed,
			"lens_keys_match": _lens_keys_match,
			"visible": _projection_visible,
			"textures_cleared": (
				_primary_evidence == null
				or (
					_primary_evidence.texture == null
					and _secondary_evidence.texture == null
				)
			),
			"repository_ready": _repository != null,
			"repository_errors": _repository_errors.duplicate(),
			"motion": {
				"identity": _motion_identity,
				"active": _motion_active,
				"elapsed": _motion_elapsed,
				"duration": REVEAL_DURATION_SECONDS,
				"progress": _motion_progress,
				"primary_opacity": _primary_opacity,
				"secondary_opacity": _secondary_opacity,
				"completion_emitted": _motion_completion_emitted,
			},
		},
		"layout": {
			"root": Rect2(Vector2.ZERO, LAYER_SIZE),
			"primary": primary_rect,
			"secondary": secondary_rect,
			"combined_bounds": combined_bounds,
		},
		"tree": {
			"root_type": "Control",
			"child_count": 2,
			"node_paths": NODE_PATHS.duplicate(true),
			"node_types": NODE_TYPES.duplicate(true),
		},
	}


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
	_authored_copy = null
	_held_method_id = _single_id(_method_ids)
	_resource_paths.clear()
	var configured_paths: Variant = EVIDENCE_PATHS.get(_held_method_id, [])
	if typeof(configured_paths) == TYPE_ARRAY:
		for path in configured_paths:
			if typeof(path) == TYPE_STRING:
				_resource_paths.append(String(path))
	if _repository != null and _held_method_id != &"":
		_authored_copy = _repository.find_method_scene_copy(
			_held_method_id,
			SCENE_SCAR_GATE
		)

	_method_valid = (
		_method_ids.size() == 1
		and _authored_copy != null
		and _resource_paths.size() == 2
	)
	_lens_keys_match = (
		_method_valid
		and _lens_reason_key != &""
		and _lens_observation_key != &""
		and _lens_question_key != &""
		and _lens_reason_key == _authored_copy.reason_key
		and _lens_observation_key == _authored_copy.observation_key
		and _lens_question_key == _authored_copy.question_key
	)
	_projection_visible = (
		_method_valid
		and _lens_revealed
		and _lens_keys_match
	)


func _render_projection() -> void:
	visible = _projection_visible
	_primary_evidence.visible = _projection_visible
	_secondary_evidence.visible = _projection_visible
	if not _projection_visible:
		_primary_evidence.texture = null
		_secondary_evidence.texture = null
		_apply_motion_projection()
		return
	_primary_evidence.texture = load(_resource_paths[0]) as Texture2D
	_secondary_evidence.texture = load(_resource_paths[1]) as Texture2D
	_apply_motion_projection()


func _update_motion_transition(
	previous_visible: bool,
	previous_method_id: StringName
) -> void:
	if not _projection_visible:
		_motion_identity = ""
		_motion_elapsed = 0.0
		_motion_progress = 0.0
		_motion_active = false
		_motion_completion_emitted = false
		return
	var next_identity := String(_held_method_id)
	if not previous_visible or previous_method_id != _held_method_id:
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
		presentation_motion_completed.emit(&"evidence_pair_reveal")


func _apply_motion_projection() -> void:
	_primary_opacity = 1.0
	_secondary_opacity = 1.0
	if _projection_visible and (_motion_active or _motion_progress < 1.0):
		_primary_opacity = clampf(_motion_progress / 0.72, 0.0, 1.0)
		_secondary_opacity = clampf(
			(_motion_progress - 0.28) / 0.72,
			0.0,
			1.0
		)
	_primary_evidence.self_modulate = Color(1, 1, 1, _primary_opacity)
	_secondary_evidence.self_modulate = Color(1, 1, 1, _secondary_opacity)


func _rect_relative_to_root(control: Control) -> Rect2:
	if control == null:
		return Rect2()
	var root_rect := get_global_rect()
	var control_rect := control.get_global_rect()
	return Rect2(control_rect.position - root_rect.position, control_rect.size)


static func _combined_bounds(first: Rect2, second: Rect2) -> Rect2:
	var left := minf(first.position.x, second.position.x)
	var top := minf(first.position.y, second.position.y)
	var right := maxf(first.end.x, second.end.x)
	var bottom := maxf(first.end.y, second.end.y)
	return Rect2(left, top, right - left, bottom - top)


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


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
