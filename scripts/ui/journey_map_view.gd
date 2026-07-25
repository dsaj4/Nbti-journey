class_name JourneyMapView
extends Control

signal ui_intent_requested(event: Dictionary)

const CANVAS_SIZE := Vector2(1280, 720)
const MAP_SIZE := Vector2(1280, 504)
const BACKGROUND_PATH := "res://assets/backgrounds/journey_map_first_segment.png"
const MAP_ATLAS_PATH := "res://assets/ui/map_ui_atlas.png"
const UI_ATLAS_PATH := "res://assets/ui/ui_panel_kit.png"
const FONT_PATH := "res://assets/fonts/NotoSansSC-Regular.ttf"
const BREATH_CYCLE_SECONDS := 2.4
const BREATH_MIN_OPACITY := 0.82
const GUIDE_PROFESSIONS := {
	&"azen": "残图修补师",
	&"liqing": "岩层拓印师",
}
const GUIDE_ACTIONS := {
	&"azen": "先标出缺失部分。",
	&"liqing": "记录可再次核对的纹路。",
}
const EMBLEM_PATHS := {
	&"wenxi": "res://assets/cards/wenxi_emblem.png",
	&"yanhen": "res://assets/cards/yanhen_emblem.png",
}
const NODE_PATHS := {
	"landscape": ^"Landscape",
	"map_region": ^"MapRegion",
	"route_ink": ^"MapRegion/RouteInk",
	"current_marker": ^"MapRegion/CurrentMarker",
	"azen_node": ^"MapRegion/AzenNode",
	"liqing_node": ^"MapRegion/LiqingNode",
	"gate_node": ^"MapRegion/ScarGateNode",
	"information_band": ^"InformationBand",
	"azen_choice": ^"InformationBand/AzenChoiceButton",
	"liqing_choice": ^"InformationBand/LiqingChoiceButton",
	"held_method": ^"InformationBand/HeldMethodSlot",
	"confirm": ^"InformationBand/ConfirmButton",
}

@onready var _landscape: TextureRect = $Landscape
@onready var _map_region: Control = $MapRegion
@onready var _route_ink: Line2D = $MapRegion/RouteInk
@onready var _current_marker: TextureRect = $MapRegion/CurrentMarker
@onready var _azen_node: Control = $MapRegion/AzenNode
@onready var _azen_icon: TextureRect = $MapRegion/AzenNode/Icon
@onready var _azen_label: Label = $MapRegion/AzenNode/NameLabel
@onready var _liqing_node: Control = $MapRegion/LiqingNode
@onready var _liqing_icon: TextureRect = $MapRegion/LiqingNode/Icon
@onready var _liqing_label: Label = $MapRegion/LiqingNode/NameLabel
@onready var _gate_node: Control = $MapRegion/ScarGateNode
@onready var _gate_locked: TextureRect = $MapRegion/ScarGateNode/LockedIcon
@onready var _gate_open: TextureRect = $MapRegion/ScarGateNode/OpenIcon
@onready var _information_band: Control = $InformationBand
@onready var _azen_choice: Button = $InformationBand/AzenChoiceButton
@onready var _liqing_choice: Button = $InformationBand/LiqingChoiceButton
@onready var _held_method_slot: Control = $InformationBand/HeldMethodSlot
@onready var _held_emblem: TextureRect = $InformationBand/HeldMethodSlot/Emblem
@onready var _held_title: Label = $InformationBand/HeldMethodSlot/TitleLabel
@onready var _travel_status: Label = $InformationBand/TravelStatusLabel
@onready var _confirm_button: Button = $InformationBand/ConfirmButton

var _repository: ContentRepository = null
var _repository_errors: Array[String] = []
var _route_presenter: RouteInkPresenter = null
var _phase_id: StringName = &""
var _entity_id := ""
var _guide_id: StringName = &""
var _route_id: StringName = &""
var _method_ids: Array[StringName] = []
var _route_progress := 0.0
var _route_complete := false
var _preselected_guide_id: StringName = &""
var _active := false
var _selection_active := false
var _focus_pending := false
var _guide_content: Dictionary = {}
var _motion_identity := ""
var _motion_elapsed := 0.0
var _motion_opacity := 1.0


func _ready() -> void:
	_azen_choice.pressed.connect(_on_azen_pressed)
	_liqing_choice.pressed.connect(_on_liqing_pressed)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	_route_presenter = RouteInkPresenter.new(_route_ink)
	_ensure_repository()
	_resolve_content()
	_render_projection()
	set_process(_active)


func _process(delta: float) -> void:
	_advance_motion(delta)


func apply_snapshot(snapshot: Dictionary) -> void:
	var previous_phase := _phase_id
	var previous_entity_id := _entity_id
	_phase_id = _as_string_name(snapshot.get("phase_id", &""))
	_entity_id = str(snapshot.get("entity_id", ""))
	_guide_id = _as_string_name(snapshot.get("guide_id", &""))
	_route_id = _as_string_name(snapshot.get("route_id", &""))
	_method_ids = _read_id_array(snapshot.get("method_ids", []))
	_route_progress = clampf(float(snapshot.get("route_ink_progress", 0.0)), 0.0, 1.0)
	_route_complete = bool(snapshot.get("route_ink_complete", false))
	_active = _phase_id in [
		JourneyFlowSystem.PHASE_MAP,
		JourneyFlowSystem.PHASE_ROUTE_TRAVEL,
	]
	_selection_active = (
		_phase_id == JourneyFlowSystem.PHASE_MAP
		and _guide_id == &""
		and _route_id == &""
	)
	var next_motion_identity := "%s|%s|%s" % [
		_entity_id,
		_phase_id,
		_route_id,
	]
	if next_motion_identity != _motion_identity:
		_motion_elapsed = 0.0
	_motion_identity = next_motion_identity
	if previous_entity_id != _entity_id or previous_phase != _phase_id:
		_preselected_guide_id = &""
	_focus_pending = _selection_active and (
		previous_phase != _phase_id or previous_entity_id != _entity_id
	)
	_ensure_repository()
	_resolve_content()
	if is_node_ready():
		_render_projection()
		set_process(_active)


func simulate_preselect_guide(guide_id: StringName) -> void:
	_handle_preselect(guide_id)


func simulate_confirm_route() -> void:
	_handle_confirm()


func simulate_advance_motion(delta: float) -> void:
	_advance_motion(delta)


func get_content_layout_snapshot() -> Dictionary:
	var visible_points := PackedVector2Array()
	if _route_ink != null:
		visible_points = _route_ink.points.duplicate()
	return {
		"content": {
			"guides": _guide_content.duplicate(true),
			"azen_choice": _azen_choice.text,
			"liqing_choice": _liqing_choice.text,
			"gate": "缺刻关",
			"held_method": _held_title.text,
			"travel_status": _travel_status.text,
			"confirm_command": _confirm_button.text,
		},
		"state": {
			"phase_id": _phase_id,
			"active": _active,
			"selection_active": _selection_active,
			"preselected_guide_id": _preselected_guide_id,
			"guide_id": _guide_id,
			"route_id": _route_id,
			"method_ids": _method_ids.duplicate(),
			"route_progress": _route_progress,
			"route_complete": _route_complete,
			"confirm_disabled": _confirm_button.disabled,
			"held_method_visible": _held_method_slot.visible,
			"gate_open": _gate_open.visible,
			"repository_ready": _repository != null,
			"repository_errors": _repository_errors.duplicate(),
			"motion": {
				"active": _active,
				"elapsed": _motion_elapsed,
				"cycle_seconds": BREATH_CYCLE_SECONDS,
				"opacity": _motion_opacity,
				"targets": (
					["azen_node", "liqing_node"]
					if _selection_active
					else (["current_marker"] if _current_marker.visible else [])
				),
			},
		},
		"layout": {
			"canvas": Rect2(Vector2.ZERO, CANVAS_SIZE),
			"landscape": _rect_relative_to_root(_landscape),
			"map_region": _rect_relative_to_root(_map_region),
			"azen_node": _rect_relative_to_root(_azen_node),
			"liqing_node": _rect_relative_to_root(_liqing_node),
			"gate_node": _rect_relative_to_root(_gate_node),
			"current_marker": _rect_relative_to_root(_current_marker),
			"information_band": _rect_relative_to_root(_information_band),
			"azen_choice": _rect_relative_to_root(_azen_choice),
			"liqing_choice": _rect_relative_to_root(_liqing_choice),
			"held_method": _rect_relative_to_root(_held_method_slot),
			"confirm": _rect_relative_to_root(_confirm_button),
		},
		"route_points": visible_points,
		"resource_paths": {
			"background": _texture_path(_landscape),
			"map_atlas": _atlas_path($MapRegion/AzenNode/Icon),
			"ui_atlas": _button_atlas_path(_confirm_button),
			"font": _font_path(_azen_label),
			"held_emblem": _texture_path(_held_emblem),
		},
		"focus_order": [
			^"InformationBand/AzenChoiceButton",
			^"InformationBand/LiqingChoiceButton",
			^"InformationBand/ConfirmButton",
		],
		"tree": {
			"root_type": "Control",
			"node_paths": NODE_PATHS.duplicate(true),
		},
	}


static func guide_chrome_for(guide_id: StringName) -> Dictionary:
	if not GUIDE_PROFESSIONS.has(guide_id) or not GUIDE_ACTIONS.has(guide_id):
		return {}
	return {
		"profession": GUIDE_PROFESSIONS[guide_id],
		"action": GUIDE_ACTIONS[guide_id],
	}


func _on_azen_pressed() -> void:
	_handle_preselect(&"azen")


func _on_liqing_pressed() -> void:
	_handle_preselect(&"liqing")


func _on_confirm_pressed() -> void:
	_handle_confirm()


func _handle_preselect(guide_id: StringName) -> void:
	if not _selection_active or not _guide_content.has(guide_id):
		return
	_preselected_guide_id = guide_id
	_render_projection()


func _handle_confirm() -> void:
	if not _selection_active or _confirm_button.disabled:
		return
	var bundle := JourneyFlowSystem.route_bundle_for_guide(_preselected_guide_id)
	if bundle.is_empty():
		return
	ui_intent_requested.emit(
		JourneyFlowSystem.make_ui_intent(
			JourneyFlowSystem.INTENT_COMMIT_ROUTE,
			bundle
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


func _resolve_content() -> void:
	_guide_content.clear()
	if _repository == null:
		return
	for definition in _repository.get_method_definitions():
		var chrome := guide_chrome_for(definition.guide_id)
		var bundle := JourneyFlowSystem.route_bundle_for_guide(definition.guide_id)
		if chrome.is_empty() or bundle.is_empty():
			continue
		if _as_string_name(bundle.get("method_id", &"")) != definition.method_id:
			continue
		_guide_content[definition.guide_id] = {
			"guide_id": definition.guide_id,
			"guide": definition.guide_name,
			"profession": chrome["profession"],
			"method_id": definition.method_id,
			"method": definition.title,
			"action": chrome["action"],
			"route_id": bundle["route_id"],
		}


func _render_projection() -> void:
	_azen_label.text = _guide_name(&"azen")
	_liqing_label.text = _guide_name(&"liqing")
	_azen_choice.text = _choice_text(&"azen")
	_liqing_choice.text = _choice_text(&"liqing")
	for choice in [_azen_choice, _liqing_choice]:
		choice.visible = _selection_active
		choice.disabled = not _selection_active
		choice.focus_mode = (
			Control.FOCUS_ALL if _selection_active else Control.FOCUS_NONE
		)
	_azen_choice.set_pressed_no_signal(_preselected_guide_id == &"azen")
	_liqing_choice.set_pressed_no_signal(_preselected_guide_id == &"liqing")
	_confirm_button.visible = _selection_active
	_confirm_button.disabled = (
		not _selection_active or _preselected_guide_id == &""
	)
	_confirm_button.focus_mode = (
		Control.FOCUS_ALL if not _confirm_button.disabled else Control.FOCUS_NONE
	)

	var held_definition := _held_definition()
	var traveling := _phase_id == JourneyFlowSystem.PHASE_ROUTE_TRAVEL
	_held_method_slot.visible = traveling and held_definition != null
	_travel_status.visible = traveling
	_held_title.text = held_definition.title if held_definition != null else ""
	_held_emblem.texture = (
		load(String(EMBLEM_PATHS.get(held_definition.method_id, ""))) as Texture2D
		if held_definition != null
		else null
	)
	_travel_status.text = "前往缺刻关" if traveling else ""
	var gate_open := traveling and held_definition != null
	_gate_locked.visible = not gate_open
	_gate_open.visible = gate_open

	var points := _route_presenter.apply_progress(
		_route_id if traveling else &"",
		_route_progress if traveling else 0.0,
		MAP_SIZE
	)
	_current_marker.visible = traveling and not points.is_empty()
	if _current_marker.visible:
		_current_marker.position = points[points.size() - 1] - Vector2(14.5, 14.5)
	_apply_motion_projection()
	if _focus_pending:
		_focus_pending = false
		call_deferred("_grab_initial_focus")


func _advance_motion(delta: float) -> void:
	if not _active or delta <= 0.0:
		return
	_motion_elapsed = fposmod(_motion_elapsed + delta, BREATH_CYCLE_SECONDS)
	_apply_motion_projection()


func _apply_motion_projection() -> void:
	var wave := (sin((_motion_elapsed / BREATH_CYCLE_SECONDS) * TAU) + 1.0) * 0.5
	_motion_opacity = lerpf(BREATH_MIN_OPACITY, 1.0, wave) if _active else 1.0
	_azen_icon.self_modulate = Color(1, 1, 1, _motion_opacity if _selection_active else 1.0)
	_liqing_icon.self_modulate = Color(1, 1, 1, _motion_opacity if _selection_active else 1.0)
	_current_marker.self_modulate = Color(
		1,
		1,
		1,
		_motion_opacity if _current_marker.visible else 1.0
	)


func _grab_initial_focus() -> void:
	if _selection_active and is_visible_in_tree():
		_azen_choice.grab_focus()


func _guide_name(guide_id: StringName) -> String:
	var content: Dictionary = _guide_content.get(guide_id, {})
	return String(content.get("guide", ""))


func _choice_text(guide_id: StringName) -> String:
	var content: Dictionary = _guide_content.get(guide_id, {})
	if content.is_empty():
		return ""
	return "%s\n%s · %s\n%s" % [
		content["guide"],
		content["profession"],
		content["method"],
		content["action"],
	]


func _held_definition() -> MethodDefinition:
	if _repository == null or _method_ids.size() != 1:
		return null
	var definition := _repository.get_method_definition(_method_ids[0])
	if definition == null or definition.guide_id != _guide_id:
		return null
	var bundle := JourneyFlowSystem.route_bundle_for_guide(_guide_id)
	if (
		bundle.is_empty()
		or _as_string_name(bundle.get("route_id", &"")) != _route_id
		or _as_string_name(bundle.get("method_id", &"")) != definition.method_id
	):
		return null
	return definition


func _rect_relative_to_root(control: Control) -> Rect2:
	var root_rect := get_global_rect()
	var control_rect := control.get_global_rect()
	return Rect2(control_rect.position - root_rect.position, control_rect.size)


static func _texture_path(texture_rect: TextureRect) -> String:
	return texture_rect.texture.resource_path if texture_rect.texture != null else ""


static func _atlas_path(texture_rect: TextureRect) -> String:
	var atlas_texture := texture_rect.texture as AtlasTexture
	if atlas_texture == null or atlas_texture.atlas == null:
		return ""
	return atlas_texture.atlas.resource_path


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
