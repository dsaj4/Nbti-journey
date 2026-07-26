class_name JourneyMain
extends Control

signal event_forwarded(event: Dictionary, results: Array[Dictionary])
signal event_rejected(event: Dictionary, reason: StringName)

const CANVAS_SIZE := Vector2(1280, 720)
const MATTE_COLOR := Color(0.141176, 0.298039, 0.317647, 1.0)
const ICON_REGIONS := {
	"pause": Rect2(70, 13, 77, 98),
	"mute": Rect2(209, 142, 93, 102),
	"unmute": Rect2(352, 143, 106, 98),
}
const VIEW_PATHS := {
	"title": ^"SafeCanvas/Views/TitleView",
	"prologue": ^"SafeCanvas/Views/PrologueView",
	"map": ^"SafeCanvas/Views/JourneyMapView",
	"guide": ^"SafeCanvas/Views/GuideEncounterView",
	"judgment": ^"SafeCanvas/Views/JudgmentView",
	"travel_note": ^"SafeCanvas/Views/TravelNoteView",
}

@onready var _game_world: GameWorld = $GameWorld
@onready var _input_router: InputIntentRouter = $InputIntentRouter
@onready var _audio_director: AudioDirector = $Audio
@onready var _timing_probe: JourneyTimingProbe = $JourneyTimingProbe
@onready var _views_root: Control = $SafeCanvas/Views
@onready var _title_view: TitleView = $SafeCanvas/Views/TitleView
@onready var _prologue_view: PrologueView = $SafeCanvas/Views/PrologueView
@onready var _map_view: JourneyMapView = $SafeCanvas/Views/JourneyMapView
@onready var _guide_view: GuideEncounterView = (
	$SafeCanvas/Views/GuideEncounterView
)
@onready var _judgment_view: JudgmentView = $SafeCanvas/Views/JudgmentView
@onready var _travel_note_view: TravelNoteView = $SafeCanvas/Views/TravelNoteView
@onready var _overlays_root: Control = $SafeCanvas/Overlays
@onready var _persistent_tools: Control = $SafeCanvas/Overlays/PersistentTools
@onready var _pause_tool_button: Button = (
	$SafeCanvas/Overlays/PersistentTools/PauseButton
)
@onready var _mute_tool_button: Button = (
	$SafeCanvas/Overlays/PersistentTools/MuteButton
)
@onready var _mute_tool_label: Label = (
	$SafeCanvas/Overlays/PersistentTools/MuteLabel
)
@onready var _pause_overlay: PauseOverlay = $SafeCanvas/Overlays/PauseOverlay

var _last_snapshot: Dictionary = {}
var _last_forward_results: Array[Dictionary] = []
var _active_view_id: StringName = &""
var _mute_texture: AtlasTexture = null
var _unmute_texture: AtlasTexture = null


func _enter_tree() -> void:
	if get_tree() == null or get_parent() != get_tree().root:
		return
	var window := get_window()
	window.content_scale_size = Vector2i(CANVAS_SIZE)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	RenderingServer.set_default_clear_color(MATTE_COLOR)


func _ready() -> void:
	_audio_director.setup(_game_world)
	_input_router.setup(_game_world, _audio_director)
	_input_router.event_routed.connect(_on_router_event_routed)
	_input_router.event_rejected.connect(_on_router_event_rejected)
	_title_view.ui_intent_requested.connect(_on_typed_event_requested)
	_prologue_view.ui_intent_requested.connect(_on_typed_event_requested)
	_map_view.ui_intent_requested.connect(_on_typed_event_requested)
	_guide_view.checkpoint_requested.connect(_on_typed_event_requested)
	_judgment_view.judgment_intent_requested.connect(_on_typed_event_requested)
	_judgment_view.lens_intent_requested.connect(_on_typed_event_requested)
	_judgment_view.route_outcome_intent_requested.connect(
		_on_typed_event_requested
	)
	_travel_note_view.ui_intent_requested.connect(_on_typed_event_requested)
	_pause_overlay.lifecycle_command_requested.connect(
		_on_lifecycle_command_requested
	)
	_pause_tool_button.pressed.connect(_on_pause_tool_pressed)
	_mute_tool_button.pressed.connect(_on_mute_tool_pressed)
	_prepare_tool_textures()
	project_current_snapshot()


func _process(_delta: float) -> void:
	project_current_snapshot()


func apply_snapshot(snapshot: Dictionary) -> void:
	_last_snapshot = snapshot.duplicate(true)
	_active_view_id = _view_id_for_phase(
		_as_string_name(snapshot.get("phase_id", &""))
	)
	for view_id in VIEW_PATHS:
		var view := get_node(VIEW_PATHS[view_id]) as Control
		view.visible = StringName(view_id) == _active_view_id

	_title_view.apply_snapshot(_last_snapshot)
	_prologue_view.apply_snapshot(_last_snapshot)
	_map_view.apply_snapshot(_last_snapshot)
	_guide_view.apply_snapshot(_last_snapshot)
	_judgment_view.apply_snapshot(_last_snapshot)
	_travel_note_view.apply_snapshot(_last_snapshot)
	_audio_director.apply_snapshot(_last_snapshot)
	_timing_probe.apply_snapshot(_last_snapshot)
	_pause_overlay.apply_snapshot(_last_snapshot)
	_render_persistent_tools()


func project_current_snapshot() -> Dictionary:
	if _game_world == null or not _game_world.is_node_ready():
		return {}
	apply_snapshot(_game_world.get_session_snapshot())
	return _last_snapshot.duplicate(true)


func simulate_start() -> Dictionary:
	_title_view.simulate_start()
	return get_projection_snapshot()


func simulate_screen_touch(
	x: float,
	y: float,
	pressed: bool,
	index: int = 0
) -> bool:
	if not _is_e2e_touch_injection_enabled():
		return false
	if not is_finite(x) or not is_finite(y) or index < 0:
		return false
	if not is_inside_tree():
		return false
	var viewport := get_viewport()
	if viewport == null:
		return false
	var event := InputEventScreenTouch.new()
	event.window_id = get_window().get_window_id()
	event.position = Vector2(x, y)
	event.pressed = pressed
	event.index = index
	viewport.push_input(event, true)
	return true


func simulate_advance_prologue() -> Dictionary:
	_prologue_view.simulate_continue()
	return get_projection_snapshot()


func simulate_preselect_guide(guide_id: StringName) -> Dictionary:
	_map_view.simulate_preselect_guide(guide_id)
	return get_projection_snapshot()


func simulate_confirm_route() -> Dictionary:
	_map_view.simulate_confirm_route()
	return get_projection_snapshot()


func simulate_continue_guide() -> Dictionary:
	_guide_view.simulate_continue()
	return get_projection_snapshot()


func simulate_route_frame(delta: float) -> Dictionary:
	_last_forward_results = _game_world.process_logic(delta)
	project_current_snapshot()
	return get_projection_snapshot()


func simulate_route_to_scar_gate() -> Dictionary:
	var result := _game_world.simulate_route_travel_completed()
	project_current_snapshot()
	return {
		"result": result.duplicate(true),
		"projection": get_projection_snapshot(),
	}


func simulate_preselect_judgment(action_id: StringName) -> Dictionary:
	_judgment_view.simulate_preselect(action_id)
	return get_projection_snapshot()


func simulate_commit_judgment() -> Dictionary:
	_judgment_view.simulate_commit()
	return get_projection_snapshot()


func simulate_activate_method() -> Dictionary:
	_judgment_view.simulate_activate_method()
	return get_projection_snapshot()


func simulate_reveal_perspective() -> Dictionary:
	_judgment_view.simulate_reveal_perspective()
	return get_projection_snapshot()


func simulate_complete_route_feedback() -> Dictionary:
	_judgment_view.simulate_complete_route_feedback()
	return get_projection_snapshot()


func simulate_pause() -> Dictionary:
	_on_pause_tool_pressed()
	return get_projection_snapshot()


func simulate_continue() -> Dictionary:
	_pause_overlay.simulate_continue()
	return get_projection_snapshot()


func simulate_escape() -> Dictionary:
	_input_router.simulate_escape()
	return get_projection_snapshot()


func simulate_restart_request() -> Dictionary:
	if bool(_last_snapshot.get("paused", false)):
		_pause_overlay.simulate_restart_request()
	elif _active_view_id == &"travel_note":
		_travel_note_view.simulate_restart()
	else:
		_route_lifecycle_command(InputIntentRouter.COMMAND_REQUEST_RESTART)
	return get_projection_snapshot()


func simulate_restart() -> Dictionary:
	return simulate_restart_request()


func simulate_cancel_restart() -> Dictionary:
	_pause_overlay.simulate_cancel_confirmation()
	return get_projection_snapshot()


func simulate_confirm_restart() -> Dictionary:
	_pause_overlay.simulate_confirm_restart()
	return get_projection_snapshot()


func simulate_toggle_mute() -> Dictionary:
	if bool(_last_snapshot.get("paused", false)):
		_pause_overlay.simulate_toggle_mute()
	else:
		_on_mute_tool_pressed()
	return get_projection_snapshot()


func simulate_return_title() -> Dictionary:
	if bool(_last_snapshot.get("paused", false)):
		_pause_overlay.simulate_return_title()
	else:
		_travel_note_view.simulate_return_title()
	return get_projection_snapshot()


func simulate_logic_step(delta: float = 0.0) -> Dictionary:
	_last_forward_results = _game_world.process_logic(delta)
	project_current_snapshot()
	return get_projection_snapshot()


func get_projection_snapshot() -> Dictionary:
	var visible_views: Array[StringName] = []
	for view_id in VIEW_PATHS:
		var view := get_node(VIEW_PATHS[view_id]) as Control
		if view.visible:
			visible_views.append(StringName(view_id))
	return {
		"snapshot": _last_snapshot.duplicate(true),
		"state": {
			"active_view_id": _active_view_id,
			"visible_views": visible_views,
			"visible_view_count": visible_views.size(),
			"paused": bool(_last_snapshot.get("paused", false)),
			"restart_confirmation_open": bool(
				_last_snapshot.get("restart_confirmation_open", false)
			),
			"persistent_tools_visible": _persistent_tools.visible,
			"modal_overlay_count": 1 if _pause_overlay.visible else 0,
		},
		"layout": {
			"canvas": Rect2(Vector2.ZERO, CANVAS_SIZE),
			"views_root": _rect_relative_to_root(_views_root),
			"overlays_root": _rect_relative_to_root(_overlays_root),
			"persistent_tools": _rect_relative_to_root(_persistent_tools),
			"pause_tool": _rect_relative_to_root(_pause_tool_button),
			"mute_tool": _rect_relative_to_root(_mute_tool_button),
		},
		"canvas_policy": {
			"authored_size": CANVAS_SIZE,
			"content_scale_mode": "canvas_items",
			"content_scale_aspect": "keep",
			"matte_color": MATTE_COLOR,
			"rect_1440x900": content_rect_for_viewport(Vector2(1440, 900)),
			"rect_1024x768": content_rect_for_viewport(Vector2(1024, 768)),
		},
		"view_paths": VIEW_PATHS.duplicate(true),
		"views": {
			"title": _title_view.get_content_layout_snapshot(),
			"prologue": _prologue_view.get_content_layout_snapshot(),
			"map": _map_view.get_content_layout_snapshot(),
			"guide": _guide_view.get_content_layout_snapshot(),
			"judgment": _judgment_view.get_content_layout_snapshot(),
			"travel_note": _travel_note_view.get_content_layout_snapshot(),
		},
		"pause_overlay": _pause_overlay.get_projection_snapshot(),
		"input_router": _input_router.get_projection_snapshot(),
		"audio": _audio_director.get_state_snapshot(),
		"timing": _timing_probe.get_state_snapshot(),
		"persistent_tools": {
			"pause_label": ($SafeCanvas/Overlays/PersistentTools/PauseLabel as Label).text,
			"mute_label": _mute_tool_label.text,
			"pause_tooltip": _pause_tool_button.tooltip_text,
			"mute_tooltip": _mute_tool_button.tooltip_text,
			"pause_focus_mode": _pause_tool_button.focus_mode,
			"mute_focus_mode": _mute_tool_button.focus_mode,
			"icon_regions": ICON_REGIONS.duplicate(true),
		},
		"last_forward_results": _last_forward_results.duplicate(true),
	}


func get_game_world() -> GameWorld:
	return _game_world


func get_input_router() -> InputIntentRouter:
	return _input_router


func get_audio_director() -> AudioDirector:
	return _audio_director


func get_timing_probe() -> JourneyTimingProbe:
	return _timing_probe


func _on_typed_event_requested(event: Dictionary) -> void:
	_forward_typed_event(event)


func _forward_typed_event(event: Dictionary) -> void:
	_input_router.route_event(event)


func _on_lifecycle_command_requested(command_id: StringName) -> void:
	_route_lifecycle_command(command_id)


func _route_lifecycle_command(command_id: StringName) -> void:
	_input_router.route_lifecycle_command(command_id)


func _on_pause_tool_pressed() -> void:
	_route_lifecycle_command(InputIntentRouter.COMMAND_TOGGLE_PAUSE)


func _on_mute_tool_pressed() -> void:
	_route_lifecycle_command(InputIntentRouter.COMMAND_TOGGLE_MUTE)


func _on_router_event_routed(event: Dictionary, outcome: Dictionary) -> void:
	_last_forward_results.clear()
	for result in outcome.get("results", []):
		if typeof(result) == TYPE_DICTIONARY:
			_last_forward_results.append(result.duplicate(true))
	project_current_snapshot()
	event_forwarded.emit(
		event.duplicate(true),
		_last_forward_results.duplicate(true)
	)


func _on_router_event_rejected(event: Dictionary, reason: StringName) -> void:
	event_rejected.emit(event.duplicate(true), reason)


func _render_persistent_tools() -> void:
	var tools_visible := not bool(_last_snapshot.get("paused", false))
	_persistent_tools.visible = tools_visible
	_pause_tool_button.focus_mode = (
		Control.FOCUS_ALL if tools_visible else Control.FOCUS_NONE
	)
	_mute_tool_button.focus_mode = (
		Control.FOCUS_ALL if tools_visible else Control.FOCUS_NONE
	)
	if not tools_visible:
		_pause_tool_button.release_focus()
		_mute_tool_button.release_focus()
	var muted := bool(_last_snapshot.get("muted", false))
	_mute_tool_button.icon = _unmute_texture if muted else _mute_texture
	_mute_tool_button.tooltip_text = "开启声音" if muted else "静音"
	_mute_tool_button.accessibility_name = _mute_tool_button.tooltip_text
	_mute_tool_label.text = "已静音" if muted else "有声"


func _prepare_tool_textures() -> void:
	if not _mute_tool_button.icon is AtlasTexture:
		return
	_mute_texture = _mute_tool_button.icon as AtlasTexture
	_unmute_texture = AtlasTexture.new()
	_unmute_texture.atlas = _mute_texture.atlas
	_unmute_texture.region = ICON_REGIONS["unmute"]


func _is_e2e_touch_injection_enabled() -> bool:
	return OS.get_cmdline_user_args().has("--e2e")


static func _view_id_for_phase(phase_id: StringName) -> StringName:
	match phase_id:
		JourneyFlowSystem.PHASE_TITLE:
			return &"title"
		JourneyFlowSystem.PHASE_PROLOGUE_1, JourneyFlowSystem.PHASE_PROLOGUE_2:
			return &"prologue"
		JourneyFlowSystem.PHASE_MAP, JourneyFlowSystem.PHASE_ROUTE_TRAVEL:
			return &"map"
		JourneyFlowSystem.PHASE_GUIDE_ENCOUNTER, JourneyFlowSystem.PHASE_GUIDE_REWARD:
			return &"guide"
		JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL, JourneyFlowSystem.PHASE_METHOD_LENS, JourneyFlowSystem.PHASE_SCAR_GATE_FINAL, JourneyFlowSystem.PHASE_ROUTE_OUTCOME:
			return &"judgment"
		JourneyFlowSystem.PHASE_TRAVEL_NOTE:
			return &"travel_note"
	return &""


static func content_rect_for_viewport(viewport_size: Vector2) -> Rect2:
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return Rect2()
	var scale_factor := minf(
		viewport_size.x / CANVAS_SIZE.x,
		viewport_size.y / CANVAS_SIZE.y
	)
	var content_size := CANVAS_SIZE * scale_factor
	return Rect2((viewport_size - content_size) * 0.5, content_size)


func _rect_relative_to_root(control: Control) -> Rect2:
	var root_rect := get_global_rect()
	var control_rect := control.get_global_rect()
	return Rect2(control_rect.position - root_rect.position, control_rect.size)


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
