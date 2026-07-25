class_name PrologueView
extends Control

signal ui_intent_requested(event: Dictionary)

const CANVAS_SIZE := Vector2(1280, 720)
const BACKGROUND_PATH := "res://assets/backgrounds/journey_map_first_segment.png"
const FRAME_PATH := "res://assets/ui/travel_note_frame.png"
const FONT_PATH := "res://assets/fonts/NotoSansSC-Regular.ttf"
const ATLAS_PATH := "res://assets/ui/ui_panel_kit.png"
const FIRST_BEAT := "归灯古道仍在雾后。"
const SECOND_BEAT := "去看看前人为何止步，再决定你要给下一位旅人留下怎样的路标。"
const NODE_PATHS := {
	"landscape": ^"Landscape",
	"veil": ^"Veil",
	"note": ^"NoteFrame",
	"body": ^"NarrativeBody",
	"marks": ^"ProgressMarks",
	"continue": ^"ContinueButton",
}

@onready var _landscape: TextureRect = $Landscape
@onready var _veil: ColorRect = $Veil
@onready var _note_frame: TextureRect = $NoteFrame
@onready var _body: Label = $NarrativeBody
@onready var _marks: Control = $ProgressMarks
@onready var _mark_one: TextureRect = $ProgressMarks/MarkOne
@onready var _mark_two: TextureRect = $ProgressMarks/MarkTwo
@onready var _continue_button: Button = $ContinueButton

var _phase_id: StringName = &""
var _beat_index := 0
var _active := false
var _focus_pending := false


func _ready() -> void:
	_continue_button.pressed.connect(_on_continue_pressed)
	_render_projection()


func apply_snapshot(snapshot: Dictionary) -> void:
	var previous_phase := _phase_id
	_phase_id = _as_string_name(snapshot.get("phase_id", &""))
	_active = _phase_id in [
		JourneyFlowSystem.PHASE_PROLOGUE_1,
		JourneyFlowSystem.PHASE_PROLOGUE_2,
	]
	_beat_index = 1 if _phase_id == JourneyFlowSystem.PHASE_PROLOGUE_1 else (
		2 if _phase_id == JourneyFlowSystem.PHASE_PROLOGUE_2 else 0
	)
	_focus_pending = _active and previous_phase != _phase_id
	if is_node_ready():
		_render_projection()


func simulate_continue() -> void:
	_handle_continue()


func get_content_layout_snapshot() -> Dictionary:
	return {
		"content": {
			"body": _body.text,
			"continue_command": _continue_button.text,
		},
		"state": {
			"phase_id": _phase_id,
			"active": _active,
			"beat_index": _beat_index,
			"continue_disabled": _continue_button.disabled,
			"continue_focus_mode": _continue_button.focus_mode,
		},
		"layout": {
			"canvas": Rect2(Vector2.ZERO, CANVAS_SIZE),
			"landscape": _rect_relative_to_root(_landscape),
			"veil": _rect_relative_to_root(_veil),
			"note": _rect_relative_to_root(_note_frame),
			"body": _rect_relative_to_root(_body),
			"marks": _rect_relative_to_root(_marks),
			"mark_one": _rect_relative_to_root(_mark_one),
			"mark_two": _rect_relative_to_root(_mark_two),
			"continue": _rect_relative_to_root(_continue_button),
		},
		"resource_paths": {
			"background": _texture_path(_landscape),
			"note_frame": _texture_path(_note_frame),
			"font": _font_path(_body),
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
	if not _active or _continue_button.disabled:
		return
	ui_intent_requested.emit(
		JourneyFlowSystem.make_ui_intent(
			JourneyFlowSystem.INTENT_ADVANCE_PROLOGUE
		)
	)


func _render_projection() -> void:
	_body.text = FIRST_BEAT if _beat_index == 1 else (
		SECOND_BEAT if _beat_index == 2 else ""
	)
	_continue_button.text = "继续" if _beat_index == 1 else "查看旅图"
	_continue_button.disabled = not _active
	_continue_button.focus_mode = (
		Control.FOCUS_ALL if _active else Control.FOCUS_NONE
	)
	_mark_one.modulate = Color.WHITE if _beat_index == 1 else Color(1, 1, 1, 0.45)
	_mark_two.modulate = Color.WHITE if _beat_index == 2 else Color(1, 1, 1, 0.45)
	if _focus_pending:
		_focus_pending = false
		call_deferred("_grab_initial_focus")


func _grab_initial_focus() -> void:
	if _active and is_visible_in_tree():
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


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
