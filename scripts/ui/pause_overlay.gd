class_name PauseOverlay
extends Control

signal lifecycle_command_requested(command_id: StringName)

const ICON_ATLAS_PATH := "res://assets/ui/pause_audio_icons.png"
const PANEL_ATLAS_PATH := "res://assets/ui/ui_panel_kit.png"
const FONT_PATH := "res://assets/fonts/NotoSansSC-Regular.ttf"

const ICON_REGIONS := {
	"continue": Rect2(215, 12, 84, 99),
	"restart": Rect2(353, 6, 96, 109),
	"return_title": Rect2(59, 140, 103, 102),
	"mute": Rect2(209, 142, 93, 102),
	"unmute": Rect2(352, 143, 106, 98),
}
const PANEL_REGIONS := {
	"panel_surface": Rect2(368, 179, 314, 319),
	"button_surface": Rect2(20, 276, 325, 145),
	"focus_frame": Rect2(709, 188, 296, 300),
}

@onready var _veil: ColorRect = $Veil
@onready var _modal: Control = $PauseModal
@onready var _modal_surface: NinePatchRect = $PauseModal/ModalSurface
@onready var _normal_content: Control = $PauseModal/NormalContent
@onready var _continue_button: Button = $PauseModal/NormalContent/ContinueButton
@onready var _restart_button: Button = $PauseModal/NormalContent/RestartButton
@onready var _return_title_button: Button = (
	$PauseModal/NormalContent/ReturnTitleButton
)
@onready var _confirmation_content: Control = $PauseModal/ConfirmationContent
@onready var _confirmation_region: Control = (
	$PauseModal/ConfirmationContent/ConfirmationRegion
)
@onready var _warning_label: Label = (
	$PauseModal/ConfirmationContent/ConfirmationRegion/WarningLabel
)
@onready var _cancel_button: Button = (
	$PauseModal/ConfirmationContent/ConfirmationRegion/CancelButton
)
@onready var _confirm_button: Button = (
	$PauseModal/ConfirmationContent/ConfirmationRegion/ConfirmRestartButton
)
@onready var _mute_button: Button = $PauseModal/MuteButton
@onready var _mute_label: Label = $PauseModal/MuteLabel

var _paused := false
var _confirmation_open := false
var _muted := false
var _prior_focus_owner: Control = null
var _mute_texture: AtlasTexture = null
var _unmute_texture: AtlasTexture = null


func _ready() -> void:
	_continue_button.pressed.connect(_on_continue_pressed)
	_restart_button.pressed.connect(_on_restart_pressed)
	_return_title_button.pressed.connect(_on_return_title_pressed)
	_cancel_button.pressed.connect(_on_cancel_pressed)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	_mute_button.pressed.connect(_on_mute_pressed)
	_prepare_mute_textures()
	_render_projection()


func apply_snapshot(snapshot: Dictionary) -> void:
	var next_paused := bool(snapshot.get("paused", false))
	var next_confirmation := bool(
		snapshot.get("restart_confirmation_open", false)
	) and next_paused
	var entering_pause := next_paused and not _paused
	var leaving_pause := not next_paused and _paused
	var confirmation_changed := (
		next_paused
		and _paused
		and next_confirmation != _confirmation_open
	)
	if entering_pause:
		_capture_prior_focus()
	_paused = next_paused
	_confirmation_open = next_confirmation
	_muted = bool(snapshot.get("muted", false))
	_render_projection()
	if entering_pause:
		_defer_focus(_cancel_button if _confirmation_open else _continue_button)
	elif confirmation_changed:
		_defer_focus(_cancel_button if _confirmation_open else _restart_button)
	elif leaving_pause:
		_defer_restore_focus()


func simulate_continue() -> void:
	_handle_command(InputIntentRouter.COMMAND_CONTINUE)


func simulate_restart_request() -> void:
	_handle_command(InputIntentRouter.COMMAND_REQUEST_RESTART)


func simulate_cancel_confirmation() -> void:
	_handle_command(InputIntentRouter.COMMAND_CANCEL_RESTART)


func simulate_confirm_restart() -> void:
	_handle_command(InputIntentRouter.COMMAND_CONFIRM_RESTART)


func simulate_return_title() -> void:
	_handle_command(InputIntentRouter.COMMAND_RETURN_TITLE)


func simulate_toggle_mute() -> void:
	_handle_command(InputIntentRouter.COMMAND_TOGGLE_MUTE)


func get_projection_snapshot() -> Dictionary:
	return {
		"content": {
			"continue": _continue_button.text,
			"restart": _restart_button.text,
			"return_title": _return_title_button.text,
			"warning": _warning_label.text,
			"cancel": _cancel_button.text,
			"confirm_restart": _confirm_button.text,
			"mute": _mute_label.text,
		},
		"state": {
			"paused": _paused,
			"restart_confirmation_open": _confirmation_open,
			"muted": _muted,
			"visible": visible,
			"normal_visible": _normal_content.visible,
			"confirmation_visible": _confirmation_content.visible,
			"veil_mouse_filter": _veil.mouse_filter,
			"root_mouse_filter": mouse_filter,
			"prior_focus_path": _focus_path(_prior_focus_owner),
			"focused_path": _focus_path(get_viewport().gui_get_focus_owner()),
			"normal_focus_modes": {
				"continue": _continue_button.focus_mode,
				"restart": _restart_button.focus_mode,
				"return_title": _return_title_button.focus_mode,
			},
			"confirmation_focus_modes": {
				"cancel": _cancel_button.focus_mode,
				"confirm_restart": _confirm_button.focus_mode,
			},
			"mute_focus_mode": _mute_button.focus_mode,
		},
		"layout": {
			"canvas": Rect2(Vector2.ZERO, size),
			"veil": _rect_relative_to_root(_veil),
			"modal": _rect_relative_to_root(_modal),
			"continue": _rect_relative_to_root(_continue_button),
			"restart": _rect_relative_to_root(_restart_button),
			"return_title": _rect_relative_to_root(_return_title_button),
			"confirmation_region": _rect_relative_to_root(_confirmation_region),
			"warning": _rect_relative_to_root(_warning_label),
			"cancel": _rect_relative_to_root(_cancel_button),
			"confirm_restart": _rect_relative_to_root(_confirm_button),
			"mute_button": _rect_relative_to_root(_mute_button),
			"mute_label": _rect_relative_to_root(_mute_label),
		},
		"resource_paths": {
			"icon_atlas": _icon_atlas_path(_continue_button),
			"panel_atlas": _panel_atlas_path(),
			"font": _font_path(_warning_label),
		},
		"atlas_regions": {
			"icons": ICON_REGIONS.duplicate(true),
			"panels": PANEL_REGIONS.duplicate(true),
		},
		"focus_order": (
			[
				^"PauseModal/ConfirmationContent/ConfirmationRegion/CancelButton",
				^"PauseModal/ConfirmationContent/ConfirmationRegion/ConfirmRestartButton",
				^"PauseModal/MuteButton",
			]
			if _confirmation_open
			else [
				^"PauseModal/NormalContent/ContinueButton",
				^"PauseModal/NormalContent/RestartButton",
				^"PauseModal/NormalContent/ReturnTitleButton",
				^"PauseModal/MuteButton",
			]
		),
		"tree": {
			"veil": ^"Veil",
			"modal": ^"PauseModal",
			"modal_surface": ^"PauseModal/ModalSurface",
			"normal": ^"PauseModal/NormalContent",
			"confirmation": ^"PauseModal/ConfirmationContent",
			"mute_button": ^"PauseModal/MuteButton",
		},
	}


func _render_projection() -> void:
	visible = _paused
	_normal_content.visible = _paused and not _confirmation_open
	_confirmation_content.visible = _paused and _confirmation_open
	_set_focus_mode(_continue_button, _normal_content.visible)
	_set_focus_mode(_restart_button, _normal_content.visible)
	_set_focus_mode(_return_title_button, _normal_content.visible)
	_set_focus_mode(_cancel_button, _confirmation_content.visible)
	_set_focus_mode(_confirm_button, _confirmation_content.visible)
	_set_focus_mode(_mute_button, _paused)
	_update_mute_projection()
	_update_focus_graph()


func _handle_command(command_id: StringName) -> void:
	var allowed := false
	if command_id in [
		InputIntentRouter.COMMAND_CONTINUE,
		InputIntentRouter.COMMAND_REQUEST_RESTART,
		InputIntentRouter.COMMAND_RETURN_TITLE,
	]:
		allowed = _paused and not _confirmation_open
	elif command_id in [
		InputIntentRouter.COMMAND_CANCEL_RESTART,
		InputIntentRouter.COMMAND_CONFIRM_RESTART,
	]:
		allowed = _paused and _confirmation_open
	elif command_id == InputIntentRouter.COMMAND_TOGGLE_MUTE:
		allowed = _paused
	if allowed:
		lifecycle_command_requested.emit(command_id)


func _on_continue_pressed() -> void:
	_handle_command(InputIntentRouter.COMMAND_CONTINUE)


func _on_restart_pressed() -> void:
	_handle_command(InputIntentRouter.COMMAND_REQUEST_RESTART)


func _on_return_title_pressed() -> void:
	_handle_command(InputIntentRouter.COMMAND_RETURN_TITLE)


func _on_cancel_pressed() -> void:
	_handle_command(InputIntentRouter.COMMAND_CANCEL_RESTART)


func _on_confirm_pressed() -> void:
	_handle_command(InputIntentRouter.COMMAND_CONFIRM_RESTART)


func _on_mute_pressed() -> void:
	_handle_command(InputIntentRouter.COMMAND_TOGGLE_MUTE)


func _capture_prior_focus() -> void:
	var owner := get_viewport().gui_get_focus_owner()
	_prior_focus_owner = owner if owner is Control and not is_ancestor_of(owner) else null


func _defer_focus(control: Control) -> void:
	call_deferred("_focus_control", control)


func _focus_control(control: Control) -> void:
	if (
		is_instance_valid(control)
		and control.is_inside_tree()
		and control.is_visible_in_tree()
		and control.focus_mode != Control.FOCUS_NONE
	):
		control.grab_focus()


func _defer_restore_focus() -> void:
	call_deferred("_restore_prior_focus")


func _restore_prior_focus() -> void:
	_focus_control(_prior_focus_owner)
	_prior_focus_owner = null


func _set_focus_mode(control: Control, enabled: bool) -> void:
	control.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	if not enabled:
		control.release_focus()


func _update_focus_graph() -> void:
	if _confirmation_open:
		_cancel_button.focus_next = _confirm_button.get_path()
		_cancel_button.focus_previous = _mute_button.get_path()
		_confirm_button.focus_next = _mute_button.get_path()
		_confirm_button.focus_previous = _cancel_button.get_path()
		_mute_button.focus_next = _cancel_button.get_path()
		_mute_button.focus_previous = _confirm_button.get_path()
	else:
		_continue_button.focus_next = _restart_button.get_path()
		_continue_button.focus_previous = _mute_button.get_path()
		_restart_button.focus_next = _return_title_button.get_path()
		_restart_button.focus_previous = _continue_button.get_path()
		_return_title_button.focus_next = _mute_button.get_path()
		_return_title_button.focus_previous = _restart_button.get_path()
		_mute_button.focus_next = _continue_button.get_path()
		_mute_button.focus_previous = _return_title_button.get_path()


func _prepare_mute_textures() -> void:
	if not _mute_button.icon is AtlasTexture:
		return
	var current := _mute_button.icon as AtlasTexture
	_mute_texture = current
	_unmute_texture = AtlasTexture.new()
	_unmute_texture.atlas = current.atlas
	_unmute_texture.region = ICON_REGIONS["unmute"]


func _update_mute_projection() -> void:
	_mute_button.icon = _unmute_texture if _muted else _mute_texture
	_mute_button.tooltip_text = "开启声音" if _muted else "静音"
	_mute_button.accessibility_name = _mute_button.tooltip_text
	_mute_label.text = "已静音" if _muted else "有声"


func _rect_relative_to_root(control: Control) -> Rect2:
	var local_position := Vector2.ZERO
	var current: Control = control
	while current != self:
		local_position += current.position
		current = current.get_parent() as Control
		if current == null:
			return Rect2()
	return Rect2(local_position, control.size)


func _panel_atlas_path() -> String:
	if not _modal_surface.texture is AtlasTexture:
		return ""
	var atlas_texture := _modal_surface.texture as AtlasTexture
	return atlas_texture.atlas.resource_path if atlas_texture.atlas != null else ""


static func _icon_atlas_path(button: Button) -> String:
	if not button.icon is AtlasTexture:
		return ""
	var atlas_texture := button.icon as AtlasTexture
	return atlas_texture.atlas.resource_path if atlas_texture.atlas != null else ""


static func _font_path(label: Label) -> String:
	var font := label.get_theme_font("font")
	return font.resource_path if font != null else ""


static func _focus_path(control: Control) -> NodePath:
	if not is_instance_valid(control) or not control.is_inside_tree():
		return NodePath()
	return control.get_path()
