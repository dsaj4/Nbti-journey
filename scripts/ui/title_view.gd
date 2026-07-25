class_name TitleView
extends Control

signal ui_intent_requested(event: Dictionary)

const CANVAS_SIZE := Vector2(1280, 720)
const BACKGROUND_PATH := "res://assets/backgrounds/journey_map_first_segment.png"
const FONT_PATH := "res://assets/fonts/NotoSansSC-Regular.ttf"
const ATLAS_PATH := "res://assets/ui/ui_panel_kit.png"
const NODE_PATHS := {
	"landscape": ^"Landscape",
	"title_group": ^"TitleGroup",
	"title": ^"TitleGroup/TitleLabel",
	"slogan": ^"TitleGroup/SloganLabel",
	"start": ^"StartButton",
	"version": ^"VersionLabel",
}

@onready var _landscape: TextureRect = $Landscape
@onready var _title_group: Control = $TitleGroup
@onready var _title_label: Label = $TitleGroup/TitleLabel
@onready var _slogan_label: Label = $TitleGroup/SloganLabel
@onready var _start_button: Button = $StartButton
@onready var _version_label: Label = $VersionLabel

var _phase_id: StringName = &""
var _active := false
var _initial_focus_pending := false


func _ready() -> void:
	_start_button.pressed.connect(_on_start_pressed)
	_render_projection()


func apply_snapshot(snapshot: Dictionary) -> void:
	var was_active := _active
	_phase_id = _as_string_name(snapshot.get("phase_id", &""))
	_active = _phase_id == JourneyFlowSystem.PHASE_TITLE
	_initial_focus_pending = _active and not was_active
	if is_node_ready():
		_render_projection()


func simulate_start() -> void:
	_handle_start()


func get_content_layout_snapshot() -> Dictionary:
	return {
		"content": {
			"title": _title_label.text,
			"slogan": _slogan_label.text,
			"start_command": _start_button.text,
			"version": _version_label.text,
		},
		"state": {
			"phase_id": _phase_id,
			"active": _active,
			"start_disabled": _start_button.disabled,
			"start_focus_mode": _start_button.focus_mode,
		},
		"layout": {
			"canvas": Rect2(Vector2.ZERO, CANVAS_SIZE),
			"landscape": _rect_relative_to_root(_landscape),
			"title_group": _rect_relative_to_root(_title_group),
			"title": _rect_relative_to_root(_title_label),
			"slogan": _rect_relative_to_root(_slogan_label),
			"start": _rect_relative_to_root(_start_button),
			"version": _rect_relative_to_root(_version_label),
		},
		"resource_paths": {
			"background": _texture_path(_landscape),
			"font": _font_path(_title_label),
			"button_atlas": _button_atlas_path(_start_button),
		},
		"focus_order": [^"StartButton"],
		"tree": {
			"root_type": "Control",
			"node_paths": NODE_PATHS.duplicate(true),
		},
	}


func _on_start_pressed() -> void:
	_handle_start()


func _handle_start() -> void:
	if not _active or _start_button.disabled:
		return
	ui_intent_requested.emit(
		JourneyFlowSystem.make_ui_intent(
			JourneyFlowSystem.INTENT_START_JOURNEY
		)
	)


func _render_projection() -> void:
	_start_button.disabled = not _active
	_start_button.focus_mode = Control.FOCUS_ALL if _active else Control.FOCUS_NONE
	if _initial_focus_pending:
		_initial_focus_pending = false
		call_deferred("_grab_initial_focus")


func _grab_initial_focus() -> void:
	if _active and is_visible_in_tree():
		_start_button.grab_focus()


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


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
