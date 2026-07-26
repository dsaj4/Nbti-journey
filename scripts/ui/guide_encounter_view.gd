class_name GuideEncounterView
extends Control

signal checkpoint_requested(event: Dictionary)

const CANVAS_SIZE := Vector2(1280, 720)
const ROUTE_MAP_SIZE := Vector2(1280, 504)
const BACKGROUND_PATH := "res://assets/backgrounds/journey_map_first_segment.png"
const FONT_PATH := "res://assets/fonts/NotoSansSC-Regular.ttf"
const ATLAS_PATH := "res://assets/ui/ui_panel_kit.png"
const GUIDE_ART_PATHS := {
	&"azen": {
		"neutral": "res://assets/characters/azen_neutral.png",
		"method": "res://assets/characters/azen_method.png",
	},
	&"liqing": {
		"neutral": "res://assets/characters/liqing_neutral.png",
		"method": "res://assets/characters/liqing_method.png",
	},
}
const ENCOUNTER_COPY := {
	&"azen": "阿岑修补残图，但总会先标出缺失部分，不替旅人补写答案。",
	&"liqing": "砾青为碑石与岩层拓印，只记录能被再次核对的纹路。",
}
const NODE_PATHS := {
	"landscape": ^"Landscape",
	"veil": ^"Veil",
	"route_layer": ^"RouteLayer",
	"route_ink": ^"RouteLayer/RouteInk",
	"identity": ^"GuideIdentity",
	"guide_art": ^"GuideArt",
	"copy": ^"EncounterCopy",
	"method_card": ^"MethodCardControl",
	"continue": ^"ContinueButton",
}

@onready var _landscape: TextureRect = $Landscape
@onready var _veil: ColorRect = $Veil
@onready var _route_layer: Control = $RouteLayer
@onready var _route_ink: Line2D = $RouteLayer/RouteInk
@onready var _identity: Label = $GuideIdentity
@onready var _guide_art: TextureRect = $GuideArt
@onready var _encounter_copy: Label = $EncounterCopy
@onready var _method_card: MethodCardControl = $MethodCardControl
@onready var _continue_button: Button = $ContinueButton

var _repository: ContentRepository = null
var _repository_errors: Array[String] = []
var _phase_id: StringName = &""
var _guide_id: StringName = &""
var _route_id: StringName = &""
var _method_ids: Array[StringName] = []
var _method_definition: MethodDefinition = null
var _valid := false
var _reward_phase := false
var _focus_pending := false
var _guide_art_path := ""


func _ready() -> void:
	_continue_button.pressed.connect(_on_continue_pressed)
	_ensure_repository()
	_resolve_projection()
	_render_projection()


func apply_snapshot(snapshot: Dictionary) -> void:
	var previous_phase := _phase_id
	_phase_id = _as_string_name(snapshot.get("phase_id", &""))
	_guide_id = _as_string_name(snapshot.get("guide_id", &""))
	_route_id = _as_string_name(snapshot.get("route_id", &""))
	_method_ids = _read_id_array(snapshot.get("method_ids", []))
	_reward_phase = _phase_id == JourneyFlowSystem.PHASE_GUIDE_REWARD
	_focus_pending = (
		_phase_id in [
			JourneyFlowSystem.PHASE_GUIDE_ENCOUNTER,
			JourneyFlowSystem.PHASE_GUIDE_REWARD,
		]
		and previous_phase != _phase_id
	)
	_ensure_repository()
	_resolve_projection()
	if is_node_ready():
		_method_card.apply_snapshot(snapshot)
		_render_projection()


func simulate_continue() -> void:
	_handle_continue()


func get_content_layout_snapshot() -> Dictionary:
	return {
		"content": {
			"guide_id": _guide_id if _valid else &"",
			"guide": _method_definition.guide_name if _valid else "",
			"profession": _profession() if _valid else "",
			"method_id": _method_definition.method_id if _valid else &"",
			"method": _method_definition.title if _valid else "",
			"action": _action() if _valid else "",
			"identity": _identity.text,
			"encounter_copy": _encounter_copy.text,
			"continue_command": _continue_button.text,
			"method_card": _method_card.get_projection_snapshot(),
		},
		"state": {
			"phase_id": _phase_id,
			"valid": _valid,
			"reward_phase": _reward_phase,
			"guide_id": _guide_id,
			"route_id": _route_id,
			"method_ids": _method_ids.duplicate(),
			"guide_visible": _guide_art.visible,
			"route_visible": _route_ink.visible,
			"method_card_visible": _method_card.visible,
			"continue_disabled": _continue_button.disabled,
			"repository_ready": _repository != null,
			"repository_errors": _repository_errors.duplicate(),
		},
		"layout": {
			"canvas": Rect2(Vector2.ZERO, CANVAS_SIZE),
			"landscape": _rect_relative_to_root(_landscape),
			"veil": _rect_relative_to_root(_veil),
			"route_layer": _rect_relative_to_root(_route_layer),
			"identity": _rect_relative_to_root(_identity),
			"guide_art": _rect_relative_to_root(_guide_art),
			"copy": _rect_relative_to_root(_encounter_copy),
			"method_card": _rect_relative_to_root(_method_card),
			"continue": _rect_relative_to_root(_continue_button),
		},
		"route_points": _route_ink.points.duplicate(),
		"resource_paths": {
			"background": _texture_path(_landscape),
			"guide_art": _guide_art_path if _valid else "",
			"guide_art_contract": GUIDE_ART_PATHS.duplicate(true),
			"font": _font_path(_identity),
			"button_atlas": _button_atlas_path(_continue_button),
		},
		"focus_order": [^"ContinueButton"],
		"tree": {
			"root_type": "Control",
			"node_paths": NODE_PATHS.duplicate(true),
		},
	}


func _on_continue_pressed() -> void:
	_handle_continue()


func _handle_continue() -> void:
	if not _valid or _continue_button.disabled:
		return
	if _reward_phase:
		checkpoint_requested.emit(
			JourneyFlowSystem.make_checkpoint(
				JourneyFlowSystem.CHECKPOINT_GUIDE_REWARD_COMPLETED,
				{"method_id": _method_definition.method_id}
			)
		)
	else:
		checkpoint_requested.emit(
			JourneyFlowSystem.make_checkpoint(
				JourneyFlowSystem.CHECKPOINT_GUIDE_ENCOUNTER_COMPLETED,
				{"guide_id": _guide_id}
			)
		)


func _ensure_repository() -> void:
	if _repository != null:
		return
	var repository := ContentRepository.new()
	if repository.load_all():
		_repository = repository
		_repository_errors.clear()
	else:
		_repository_errors = repository.get_errors()


func _resolve_projection() -> void:
	_method_definition = null
	_valid = false
	_guide_art_path = ""
	if (
		_repository == null
		or _phase_id not in [
			JourneyFlowSystem.PHASE_GUIDE_ENCOUNTER,
			JourneyFlowSystem.PHASE_GUIDE_REWARD,
		]
		or _method_ids.size() != 1
		or not GUIDE_ART_PATHS.has(_guide_id)
		or not ENCOUNTER_COPY.has(_guide_id)
	):
		return
	var bundle := JourneyFlowSystem.route_bundle_for_guide(_guide_id)
	if (
		bundle.is_empty()
		or _as_string_name(bundle.get("route_id", &"")) != _route_id
		or _as_string_name(bundle.get("method_id", &"")) != _method_ids[0]
	):
		return
	_method_definition = _repository.get_method_definition(_method_ids[0])
	if _method_definition == null or _method_definition.guide_id != _guide_id:
		_method_definition = null
		return
	var paths: Dictionary = GUIDE_ART_PATHS[_guide_id]
	_guide_art_path = String(paths["method" if _reward_phase else "neutral"])
	_valid = not _guide_art_path.is_empty()


func _render_projection() -> void:
	var route_points := (
		RouteInkPresenter.origin_to_guide_points(_route_id, ROUTE_MAP_SIZE)
		if _valid
		else PackedVector2Array()
	)
	_route_ink.points = route_points
	_route_ink.visible = route_points.size() > 1
	_guide_art.visible = _valid
	_guide_art.texture = load(_guide_art_path) as Texture2D if _valid else null
	_identity.text = (
		"%s · %s" % [_method_definition.guide_name, _profession()]
		if _valid
		else ""
	)
	_encounter_copy.text = _copy_text() if _valid else ""
	_method_card.visible = _valid and _reward_phase
	_continue_button.visible = _valid
	_continue_button.disabled = not _valid
	_continue_button.focus_mode = (
		Control.FOCUS_ALL if _valid else Control.FOCUS_NONE
	)
	_continue_button.text = "前往缺刻关" if _reward_phase else "查看方法"
	if _focus_pending:
		_focus_pending = false
		call_deferred("_grab_initial_focus")


func _copy_text() -> String:
	if not _valid:
		return ""
	if not _reward_phase:
		return String(ENCOUNTER_COPY[_guide_id])
	return "%s将“%s”交给你。" % [
		_method_definition.guide_name,
		_method_definition.title,
	]


func _profession() -> String:
	return String(JourneyMapView.guide_chrome_for(_guide_id).get("profession", ""))


func _action() -> String:
	return String(JourneyMapView.guide_chrome_for(_guide_id).get("action", ""))


func _grab_initial_focus() -> void:
	if _valid and is_visible_in_tree():
		_continue_button.grab_focus()


func _rect_relative_to_root(control: Control) -> Rect2:
	var root_rect := get_global_rect()
	var control_rect := control.get_global_rect()
	return Rect2(control_rect.position - root_rect.position, control_rect.size)


static func _texture_path(texture_rect: TextureRect) -> String:
	return texture_rect.texture.resource_path if texture_rect.texture != null else ""


static func _font_path(label: Label) -> String:
	var font := label.get_theme_font("font")
	return font.resource_path if font != null else ""


static func _button_atlas_path(button: Button) -> String:
	var stylebox := button.get_theme_stylebox("normal") as StyleBoxTexture
	if stylebox == null:
		return ""
	var atlas_texture := stylebox.texture as AtlasTexture
	if atlas_texture == null or atlas_texture.atlas == null:
		return ""
	return atlas_texture.atlas.resource_path


static func _read_id_array(value: Variant) -> Array[StringName]:
	var result: Array[StringName] = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for item in value:
		var item_id := _as_string_name(item)
		if item_id != &"":
			result.append(item_id)
	return result


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
