class_name InputIntentRouter
extends Node

signal event_routed(event: Dictionary, outcome: Dictionary)
signal event_rejected(event: Dictionary, reason: StringName)

const COMMAND_TOGGLE_PAUSE := &"toggle_pause"
const COMMAND_CONTINUE := &"continue"
const COMMAND_REQUEST_RESTART := &"request_restart"
const COMMAND_CANCEL_RESTART := &"cancel_restart"
const COMMAND_CONFIRM_RESTART := &"confirm_restart"
const COMMAND_RETURN_TITLE := &"return_title"
const COMMAND_TOGGLE_MUTE := &"toggle_mute"

const EVENT_KIND_AUDIO_COMMAND := &"audio_command"

const INPUT_CONTRACT := {
	&"ui_focus_next": [KEY_TAB],
	&"ui_left": [KEY_LEFT],
	&"ui_right": [KEY_RIGHT],
	&"ui_up": [KEY_UP],
	&"ui_down": [KEY_DOWN],
	&"ui_accept": [KEY_ENTER, KEY_SPACE],
	&"ui_cancel": [KEY_ESCAPE],
}

var _game_world: GameWorld = null
var _audio_director: AudioDirector = null


func setup(game_world: GameWorld, audio_director: AudioDirector) -> void:
	_game_world = game_world
	_audio_director = audio_director


func route_event(event: Dictionary) -> Dictionary:
	if _game_world == null:
		return _reject(event, &"not_configured")
	if not event.has("kind") or not event.has("type"):
		return _reject(event, &"invalid_event")
	var payload_value: Variant = event.get("payload", {})
	if typeof(payload_value) != TYPE_DICTIONARY:
		return _reject(event, &"invalid_payload")

	var event_copy := event.duplicate(true)
	var event_kind := _as_string_name(event_copy.get("kind", &""))
	var event_type := _as_string_name(event_copy.get("type", &""))
	var payload: Dictionary = payload_value.duplicate(true)
	if _is_paused() and not _is_lifecycle_event(event_kind, event_type):
		return _reject(event_copy, &"paused")

	var accepted_kind := true
	match event_kind:
		JourneyFlowSystem.EVENT_KIND_UI_INTENT:
			_game_world.enqueue_ui_intent(event_type, payload)
		JourneyFlowSystem.EVENT_KIND_CHECKPOINT:
			_game_world.enqueue_checkpoint(event_type, payload)
		JudgmentSystem.EVENT_KIND_JUDGMENT_INTENT:
			_game_world.enqueue_judgment_intent(event_type, payload)
		MethodLensSystem.EVENT_KIND_LENS_INTENT:
			_game_world.enqueue_lens_intent(event_type, payload)
		RouteOutcomeSystem.EVENT_KIND_ROUTE_OUTCOME_INTENT:
			_game_world.enqueue_route_outcome_intent(event_type, payload)
		_:
			accepted_kind = false
	if not accepted_kind:
		return _reject(event_copy, &"unknown_event_kind")

	var outcome := {
		"routed": true,
		"reason": &"routed",
		"event": event_copy,
		"results": _game_world.process_logic(0.0),
		"snapshot": _game_world.get_session_snapshot(),
	}
	event_routed.emit(event_copy, outcome.duplicate(true))
	return outcome


func route_lifecycle_command(command_id: StringName) -> Dictionary:
	if command_id == COMMAND_TOGGLE_MUTE:
		return _route_mute_command()
	var intent_id := _intent_for_command(command_id)
	if intent_id == &"":
		return _reject(
			{"kind": JourneyFlowSystem.EVENT_KIND_UI_INTENT, "type": command_id},
			&"unknown_lifecycle_command"
		)
	return route_event(JourneyFlowSystem.make_ui_intent(intent_id))


func route_input_event(event: InputEvent) -> bool:
	if event == null or not event.is_action_pressed(&"ui_cancel"):
		return false
	if event is InputEventKey and (event as InputEventKey).echo:
		return false
	_handle_escape()
	return true


func simulate_escape() -> Dictionary:
	return _handle_escape()


func simulate_lifecycle_command(command_id: StringName) -> Dictionary:
	return route_lifecycle_command(command_id)


func get_projection_snapshot() -> Dictionary:
	return {
		"configured": _game_world != null and _audio_director != null,
		"paused": _is_paused(),
		"restart_confirmation_open": _is_confirmation_open(),
		"input_contract": get_input_contract_snapshot(),
		"lifecycle_commands": [
			COMMAND_TOGGLE_PAUSE,
			COMMAND_CONTINUE,
			COMMAND_REQUEST_RESTART,
			COMMAND_CANCEL_RESTART,
			COMMAND_CONFIRM_RESTART,
			COMMAND_RETURN_TITLE,
			COMMAND_TOGGLE_MUTE,
		],
	}


static func get_input_contract_snapshot() -> Dictionary:
	var result: Dictionary = {}
	for action_id in INPUT_CONTRACT:
		result[action_id] = {
			"keycodes": INPUT_CONTRACT[action_id].duplicate(),
			"available": InputMap.has_action(action_id),
		}
	return result


func _unhandled_input(event: InputEvent) -> void:
	if route_input_event(event):
		get_viewport().set_input_as_handled()


func _handle_escape() -> Dictionary:
	if _is_confirmation_open():
		return route_lifecycle_command(COMMAND_CANCEL_RESTART)
	if _is_paused():
		return route_lifecycle_command(COMMAND_CONTINUE)
	return route_lifecycle_command(COMMAND_TOGGLE_PAUSE)


func _route_mute_command() -> Dictionary:
	var event := {
		"kind": EVENT_KIND_AUDIO_COMMAND,
		"type": COMMAND_TOGGLE_MUTE,
		"payload": {},
	}
	if _audio_director == null:
		return _reject(event, &"not_configured")
	_audio_director.toggle_mute()
	var outcome := {
		"routed": true,
		"reason": &"routed",
		"event": event.duplicate(true),
		"results": [],
		"snapshot": (
			_game_world.get_session_snapshot()
			if _game_world != null
			else {}
		),
	}
	event_routed.emit(event.duplicate(true), outcome.duplicate(true))
	return outcome


func _reject(event: Dictionary, reason: StringName) -> Dictionary:
	var event_copy := event.duplicate(true)
	event_rejected.emit(event_copy, reason)
	return {
		"routed": false,
		"reason": reason,
		"event": event_copy,
		"results": [],
		"snapshot": (
			_game_world.get_session_snapshot()
			if _game_world != null
			else {}
		),
	}


func _is_paused() -> bool:
	if _game_world == null:
		return false
	return bool(_game_world.get_session_snapshot().get("paused", false))


func _is_confirmation_open() -> bool:
	if _game_world == null:
		return false
	return bool(
		_game_world.get_session_snapshot().get(
			"restart_confirmation_open",
			false
		)
	)


static func _is_lifecycle_event(
	event_kind: StringName,
	event_type: StringName
) -> bool:
	return (
		event_kind == JourneyFlowSystem.EVENT_KIND_UI_INTENT
		and event_type in JourneyFlowSystem.LIFECYCLE_INTENTS
	)


static func _intent_for_command(command_id: StringName) -> StringName:
	match command_id:
		COMMAND_TOGGLE_PAUSE:
			return JourneyFlowSystem.INTENT_TOGGLE_PAUSE
		COMMAND_CONTINUE:
			return JourneyFlowSystem.INTENT_CONTINUE_JOURNEY
		COMMAND_REQUEST_RESTART:
			return JourneyFlowSystem.INTENT_RESTART_JOURNEY
		COMMAND_CANCEL_RESTART:
			return JourneyFlowSystem.INTENT_CANCEL_RESTART
		COMMAND_CONFIRM_RESTART:
			return JourneyFlowSystem.INTENT_CONFIRM_RESTART
		COMMAND_RETURN_TITLE:
			return JourneyFlowSystem.INTENT_RETURN_TITLE
	return &""


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
