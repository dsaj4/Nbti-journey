class_name AudioDirector
extends Node

signal audio_state_changed(snapshot: Dictionary)
signal cue_played(cue_id: StringName, edge_key: StringName)

const MASTER_BUS := &"Master"
const PAUSE_DUCK_DB := -12.0
const SAMPLE_RATE := 16000
const AMBIENT_DURATION_SECONDS := 8.0
const AMBIENT_VOLUME_DB := -28.0
const CUE_VOLUME_DB := -14.0

const CUE_NODE_SELECT := &"node_select"
const CUE_ROUTE_INK := &"route_ink"
const CUE_METHOD_REVEAL := &"method_reveal"
const CUE_EVIDENCE_REVEAL := &"evidence_reveal"
const CUE_DECISION_STAMP := &"decision_stamp"
const CUE_NOTE_REVEAL := &"note_reveal"

const CUE_IDS := [
	CUE_NODE_SELECT,
	CUE_ROUTE_INK,
	CUE_METHOD_REVEAL,
	CUE_EVIDENCE_REVEAL,
	CUE_DECISION_STAMP,
	CUE_NOTE_REVEAL,
]
const CUE_DURATIONS := {
	CUE_NODE_SELECT: 0.24,
	CUE_ROUTE_INK: 0.68,
	CUE_METHOD_REVEAL: 0.56,
	CUE_EVIDENCE_REVEAL: 0.46,
	CUE_DECISION_STAMP: 0.30,
	CUE_NOTE_REVEAL: 0.74,
}

var _game_world: GameWorld = null
var _master_bus_index := -1
var _base_volume_db := 0.0
var _initial_volume_db := 0.0
var _initial_muted := false
var _muted := false
var _paused := false
var _bus_state_captured := false

var _ambient_player: AudioStreamPlayer = null
var _cue_players: Dictionary = {}
var _stream_metadata: Dictionary = {}
var _streams_ready := false
var _unlocked := false
var _ambient_requested := false
var _session_id := -1
var _last_snapshot: Dictionary = {}
var _played_edges: Dictionary = {}
var _cue_play_counts: Dictionary = {}
var _session_cue_counts: Dictionary = {}
var _cue_history: Array[Dictionary] = []


func _ready() -> void:
	_capture_bus_state()
	_ensure_audio_runtime()


func _exit_tree() -> void:
	_stop_ambient()
	_restore_initial_bus_state()


func setup(game_world: GameWorld) -> void:
	_game_world = game_world
	_capture_bus_state()
	_ensure_audio_runtime()
	if _game_world != null:
		apply_snapshot(_game_world.get_session_snapshot())


func apply_snapshot(snapshot: Dictionary) -> void:
	_ensure_audio_runtime()
	var entity_id := int(snapshot.get("entity_id", -1))
	if _session_id != entity_id:
		_begin_session(entity_id)

	_muted = bool(snapshot.get("muted", false))
	_paused = bool(snapshot.get("paused", false))
	_apply_bus_policy()
	if bool(snapshot.get("user_gesture_received", false)):
		_unlocked = true

	var phase_id := _as_string_name(snapshot.get("phase_id", &""))
	if phase_id == JourneyFlowSystem.PHASE_TITLE:
		_stop_ambient()
		_last_snapshot = snapshot.duplicate(true)
		return
	if _unlocked:
		_start_ambient()
		_apply_semantic_edges(snapshot)
	_last_snapshot = snapshot.duplicate(true)


func set_muted(muted: bool) -> Dictionary:
	_muted = muted
	var audio := _get_audio_state()
	if audio != null:
		audio.muted = muted
	_apply_bus_policy()
	var snapshot := get_state_snapshot()
	audio_state_changed.emit(snapshot.duplicate(true))
	return snapshot


func toggle_mute() -> Dictionary:
	var audio := _get_audio_state()
	var current_muted := audio.muted if audio != null else _muted
	return set_muted(not current_muted)


func set_paused(paused: bool) -> Dictionary:
	_paused = paused
	_apply_bus_policy()
	var snapshot := get_state_snapshot()
	audio_state_changed.emit(snapshot.duplicate(true))
	return snapshot


func simulate_apply_snapshot(snapshot: Dictionary) -> Dictionary:
	apply_snapshot(snapshot)
	return get_state_snapshot()


func simulate_set_muted(muted: bool) -> Dictionary:
	return set_muted(muted)


func simulate_toggle_mute() -> Dictionary:
	return toggle_mute()


func simulate_pause(paused: bool) -> Dictionary:
	return set_paused(paused)


func get_state_snapshot() -> Dictionary:
	var audio := _get_audio_state()
	return {
		"muted": audio.muted if audio != null else _muted,
		"paused": _paused,
		"ducked": _paused,
		"unlocked": _unlocked,
		"ambient_requested": _ambient_requested,
		"session_id": _session_id,
		"stream_kind": &"procedural_pcm",
		"procedural_stream_count": _stream_metadata.size(),
		"stream_metadata": _stream_metadata.duplicate(true),
		"cue_ids": CUE_IDS.duplicate(),
		"cue_play_counts": _cue_play_counts.duplicate(true),
		"session_cue_counts": _session_cue_counts.duplicate(true),
		"cue_history": _cue_history.duplicate(true),
		"played_edge_keys": _played_edges.keys().duplicate(),
		"master_bus_index": _master_bus_index,
		"base_volume_db": _base_volume_db,
		"pause_duck_db": PAUSE_DUCK_DB,
		"bus_muted": (
			AudioServer.is_bus_mute(_master_bus_index)
			if _master_bus_index >= 0
			else false
		),
		"bus_volume_db": (
			AudioServer.get_bus_volume_db(_master_bus_index)
			if _master_bus_index >= 0
			else 0.0
		),
	}


func _begin_session(entity_id: int) -> void:
	_session_id = entity_id
	_last_snapshot.clear()
	_played_edges.clear()
	_session_cue_counts = _empty_cue_counts()


func _apply_semantic_edges(snapshot: Dictionary) -> void:
	var phase_id := _as_string_name(snapshot.get("phase_id", &""))
	var previous_phase := _as_string_name(_last_snapshot.get("phase_id", &""))
	var route_id := _as_string_name(snapshot.get("route_id", &""))
	var previous_route := _as_string_name(_last_snapshot.get("route_id", &""))
	if (
		phase_id == JourneyFlowSystem.PHASE_GUIDE_ENCOUNTER
		and route_id != &""
		and (previous_phase != phase_id or previous_route == &"")
	):
		_play_cue_once(&"route_committed", CUE_NODE_SELECT)

	var method_ids: Array = snapshot.get("method_ids", [])
	var previous_method_ids: Array = _last_snapshot.get("method_ids", [])
	if (
		phase_id == JourneyFlowSystem.PHASE_GUIDE_REWARD
		and not method_ids.is_empty()
		and (previous_phase != phase_id or previous_method_ids.is_empty())
	):
		_play_cue_once(&"method_acquired", CUE_METHOD_REVEAL)

	if (
		phase_id == JourneyFlowSystem.PHASE_ROUTE_TRAVEL
		and previous_phase != phase_id
	):
		_play_cue_once(&"route_travel_entered", CUE_ROUTE_INK)

	if (
		bool(snapshot.get("lens_revealed", false))
		and not bool(_last_snapshot.get("lens_revealed", false))
	):
		_play_cue_once(&"evidence_revealed", CUE_EVIDENCE_REVEAL)

	var initial_action := _as_string_name(snapshot.get("initial_action", &""))
	var previous_initial := _as_string_name(
		_last_snapshot.get("initial_action", &"")
	)
	if initial_action != &"" and previous_initial == &"":
		_play_cue_once(&"initial_judgment_committed", CUE_DECISION_STAMP)

	var final_action := _as_string_name(snapshot.get("final_action", &""))
	var previous_final := _as_string_name(_last_snapshot.get("final_action", &""))
	if final_action != &"" and previous_final == &"":
		_play_cue_once(&"final_judgment_committed", CUE_DECISION_STAMP)

	if (
		phase_id == JourneyFlowSystem.PHASE_TRAVEL_NOTE
		and previous_phase != phase_id
	):
		_play_cue_once(&"travel_note_entered", CUE_NOTE_REVEAL)


func _play_cue_once(edge_key: StringName, cue_id: StringName) -> void:
	if not _unlocked or _played_edges.has(edge_key):
		return
	_played_edges[edge_key] = true
	_cue_play_counts[cue_id] = int(_cue_play_counts.get(cue_id, 0)) + 1
	_session_cue_counts[cue_id] = int(_session_cue_counts.get(cue_id, 0)) + 1
	_cue_history.append({"cue_id": cue_id, "edge_key": edge_key})
	var player := _cue_players.get(cue_id) as AudioStreamPlayer
	if player != null:
		player.play()
	cue_played.emit(cue_id, edge_key)


func _ensure_audio_runtime() -> void:
	if _streams_ready:
		return
	_cue_play_counts = _empty_cue_counts()
	_session_cue_counts = _empty_cue_counts()

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "ProceduralAmbient"
	_ambient_player.bus = MASTER_BUS
	_ambient_player.volume_db = AMBIENT_VOLUME_DB
	var ambient_stream := _build_stream(
		&"ambient", AMBIENT_DURATION_SECONDS, true
	)
	_ambient_player.stream = ambient_stream
	add_child(_ambient_player)
	_stream_metadata[&"ambient"] = _metadata_for_stream(
		ambient_stream, AMBIENT_DURATION_SECONDS, true
	)

	for cue_id in CUE_IDS:
		var duration := float(CUE_DURATIONS[cue_id])
		var stream := _build_stream(cue_id, duration, false)
		var player := AudioStreamPlayer.new()
		player.name = "Cue_%s" % String(cue_id)
		player.bus = MASTER_BUS
		player.volume_db = CUE_VOLUME_DB
		player.stream = stream
		add_child(player)
		_cue_players[cue_id] = player
		_stream_metadata[cue_id] = _metadata_for_stream(
			stream, duration, false
		)
	_streams_ready = true


func _build_stream(
	stream_id: StringName,
	duration_seconds: float,
	looped: bool
) -> AudioStreamWAV:
	var frame_count := maxi(1, int(round(duration_seconds * SAMPLE_RATE)))
	var pcm := PackedByteArray()
	pcm.resize(frame_count * 2)
	for frame in frame_count:
		var time_seconds := float(frame) / float(SAMPLE_RATE)
		var normalized := float(frame) / float(maxi(1, frame_count - 1))
		var sample := clampf(
			_sample_value(stream_id, time_seconds, normalized), -0.95, 0.95
		)
		pcm.encode_s16(frame * 2, int(round(sample * 32767.0)))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = pcm
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = frame_count
	return stream


static func _sample_value(
	stream_id: StringName,
	time_seconds: float,
	normalized: float
) -> float:
	if stream_id == &"ambient":
		var drift := 0.62 + 0.22 * sin(TAU * 0.125 * time_seconds)
		var wind := sin(TAU * 377.0 * time_seconds) * sin(
			TAU * 0.25 * time_seconds
		)
		return (
			0.055 * drift * sin(TAU * 55.0 * time_seconds)
			+ 0.028 * sin(TAU * 82.5 * time_seconds)
			+ 0.012 * wind
		)

	var envelope := sin(PI * normalized)
	envelope *= envelope
	match stream_id:
		CUE_NODE_SELECT:
			return envelope * (
				0.23 * sin(TAU * 178.0 * time_seconds)
				+ 0.08 * sin(TAU * 356.0 * time_seconds)
			)
		CUE_ROUTE_INK:
			var brush := sin(TAU * (92.0 + 138.0 * normalized) * time_seconds)
			return envelope * (
				0.11 * brush
				+ 0.045 * sin(TAU * 613.0 * time_seconds)
			)
		CUE_METHOD_REVEAL:
			return envelope * (
				0.13 * sin(TAU * (248.0 + 132.0 * normalized) * time_seconds)
				+ 0.07 * sin(TAU * 496.0 * time_seconds)
			)
		CUE_EVIDENCE_REVEAL:
			return envelope * (
				0.10 * sin(TAU * 326.0 * time_seconds)
				+ 0.09 * sin(TAU * 521.0 * time_seconds)
			)
		CUE_DECISION_STAMP:
			var impact := 1.0 - normalized
			return impact * impact * (
				0.24 * sin(TAU * 112.0 * time_seconds)
				+ 0.08 * sin(TAU * 907.0 * time_seconds)
			)
		CUE_NOTE_REVEAL:
			return envelope * (
				0.075 * sin(TAU * 220.0 * time_seconds)
				+ 0.06 * sin(TAU * 330.0 * time_seconds)
				+ 0.045 * sin(TAU * 440.0 * time_seconds)
			)
	return 0.0


static func _metadata_for_stream(
	stream: AudioStreamWAV,
	duration_seconds: float,
	looped: bool
) -> Dictionary:
	return {
		"class": stream.get_class(),
		"mix_rate": stream.mix_rate,
		"duration_seconds": duration_seconds,
		"looped": looped,
		"byte_count": stream.data.size(),
		"fingerprint": _fingerprint(stream.data),
	}


static func _fingerprint(data: PackedByteArray) -> int:
	var value := 17
	var stride := maxi(1, data.size() / 257)
	for index in range(0, data.size(), stride):
		value = int((value * 31 + int(data[index])) & 0x7fffffff)
	return value


static func _empty_cue_counts() -> Dictionary:
	var counts := {}
	for cue_id in CUE_IDS:
		counts[cue_id] = 0
	return counts


func _start_ambient() -> void:
	if _ambient_requested:
		return
	_ambient_requested = true
	if _ambient_player != null:
		_ambient_player.play()


func _stop_ambient() -> void:
	_ambient_requested = false
	if _ambient_player != null:
		_ambient_player.stop()


func _capture_bus_state() -> void:
	if _bus_state_captured:
		return
	_master_bus_index = AudioServer.get_bus_index(MASTER_BUS)
	if _master_bus_index < 0:
		return
	_initial_muted = AudioServer.is_bus_mute(_master_bus_index)
	_initial_volume_db = AudioServer.get_bus_volume_db(_master_bus_index)
	_base_volume_db = _initial_volume_db
	_bus_state_captured = true


func _apply_bus_policy() -> void:
	_capture_bus_state()
	if _master_bus_index < 0:
		return
	AudioServer.set_bus_mute(_master_bus_index, _muted)
	AudioServer.set_bus_volume_db(
		_master_bus_index,
		_base_volume_db + (PAUSE_DUCK_DB if _paused else 0.0)
	)


func _restore_initial_bus_state() -> void:
	if not _bus_state_captured or _master_bus_index < 0:
		return
	AudioServer.set_bus_mute(_master_bus_index, _initial_muted)
	AudioServer.set_bus_volume_db(_master_bus_index, _initial_volume_db)


func _get_audio_state() -> C_AudioState:
	if _game_world == null or _game_world.get_session() == null:
		return null
	return _game_world.get_session().get_component(C_AudioState) as C_AudioState


static func _as_string_name(value: Variant) -> StringName:
	if typeof(value) not in [TYPE_STRING, TYPE_STRING_NAME]:
		return &""
	return StringName(value)
