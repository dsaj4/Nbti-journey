extends GdUnitTestSuite


func after_test() -> void:
	if ECS.world != null:
		ECS.set("world", null)


func test_procedural_runtime_builds_one_loop_and_six_distinct_cues() -> void:
	var fixture := _fixture()
	var director := fixture["director"] as AudioDirector
	var state := director.get_state_snapshot()
	assert_str(String(state["stream_kind"])).is_equal("procedural_pcm")
	assert_int(state["procedural_stream_count"]).is_equal(7)
	assert_int(state["cue_ids"].size()).is_equal(6)
	assert_bool(state["unlocked"]).is_false()
	assert_bool(state["ambient_requested"]).is_false()

	var metadata: Dictionary = state["stream_metadata"]
	assert_bool(metadata[&"ambient"]["looped"]).is_true()
	assert_float(metadata[&"ambient"]["duration_seconds"]).is_equal_approx(
		AudioDirector.AMBIENT_DURATION_SECONDS,
		0.001
	)
	var fingerprints := {}
	for stream_id in metadata:
		assert_str(metadata[stream_id]["class"]).is_equal("AudioStreamWAV")
		assert_int(metadata[stream_id]["mix_rate"]).is_equal(
			AudioDirector.SAMPLE_RATE
		)
		assert_int(metadata[stream_id]["byte_count"]).is_greater(0)
		fingerprints[metadata[stream_id]["fingerprint"]] = true
	assert_int(fingerprints.size()).is_equal(7)


func test_gesture_gate_and_semantic_edges_play_each_expected_cue_once() -> void:
	var fixture := _fixture()
	var director := fixture["director"] as AudioDirector
	var played: Array[Dictionary] = []
	director.cue_played.connect(
		func(cue_id: StringName, edge_key: StringName) -> void:
			played.append({"cue_id": cue_id, "edge_key": edge_key})
	)

	var start := _snapshot(
		101,
		JourneyFlowSystem.PHASE_PROLOGUE_1,
		{"user_gesture_received": true}
	)
	var started := director.simulate_apply_snapshot(start)
	assert_bool(started["unlocked"]).is_true()
	assert_bool(started["ambient_requested"]).is_true()
	director.simulate_apply_snapshot(start)

	var guide := _snapshot(
		101,
		JourneyFlowSystem.PHASE_GUIDE_ENCOUNTER,
		{"user_gesture_received": true, "route_id": &"azen_route"}
	)
	director.simulate_apply_snapshot(guide)
	director.simulate_apply_snapshot(guide)
	director.simulate_apply_snapshot(_snapshot(
		101,
		JourneyFlowSystem.PHASE_GUIDE_REWARD,
		{
			"user_gesture_received": true,
			"route_id": &"azen_route",
			"method_ids": [&"wenxi"],
		}
	))
	director.simulate_apply_snapshot(_snapshot(
		101,
		JourneyFlowSystem.PHASE_ROUTE_TRAVEL,
		{"user_gesture_received": true, "route_id": &"azen_route"}
	))
	director.simulate_apply_snapshot(_snapshot(
		101,
		JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL,
		{"user_gesture_received": true}
	))
	director.simulate_apply_snapshot(_snapshot(
		101,
		JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL,
		{"user_gesture_received": true, "initial_action": &"obey_stop"}
	))
	director.simulate_apply_snapshot(_snapshot(
		101,
		JourneyFlowSystem.PHASE_METHOD_LENS,
		{"user_gesture_received": true, "initial_action": &"obey_stop"}
	))
	director.simulate_apply_snapshot(_snapshot(
		101,
		JourneyFlowSystem.PHASE_METHOD_LENS,
		{
			"user_gesture_received": true,
			"initial_action": &"obey_stop",
			"lens_revealed": true,
		}
	))
	director.simulate_apply_snapshot(_snapshot(
		101,
		JourneyFlowSystem.PHASE_ROUTE_OUTCOME,
		{
			"user_gesture_received": true,
			"initial_action": &"obey_stop",
			"final_action": &"cross_carefully",
			"lens_revealed": true,
		}
	))
	var completed := director.simulate_apply_snapshot(_snapshot(
		101,
		JourneyFlowSystem.PHASE_TRAVEL_NOTE,
		{
			"user_gesture_received": true,
			"initial_action": &"obey_stop",
			"final_action": &"cross_carefully",
			"lens_revealed": true,
		}
	))
	director.simulate_apply_snapshot(_snapshot(
		101,
		JourneyFlowSystem.PHASE_TRAVEL_NOTE,
		{
			"user_gesture_received": true,
			"initial_action": &"obey_stop",
			"final_action": &"cross_carefully",
			"lens_revealed": true,
		}
	))

	assert_int(played.size()).is_equal(7)
	var counts: Dictionary = completed["session_cue_counts"]
	assert_int(counts[AudioDirector.CUE_NODE_SELECT]).is_equal(1)
	assert_int(counts[AudioDirector.CUE_ROUTE_INK]).is_equal(1)
	assert_int(counts[AudioDirector.CUE_METHOD_REVEAL]).is_equal(1)
	assert_int(counts[AudioDirector.CUE_EVIDENCE_REVEAL]).is_equal(1)
	assert_int(counts[AudioDirector.CUE_DECISION_STAMP]).is_equal(2)
	assert_int(counts[AudioDirector.CUE_NOTE_REVEAL]).is_equal(1)
	assert_int(completed["played_edge_keys"].size()).is_equal(7)


func test_snapshots_cannot_play_or_start_audio_before_accepted_start() -> void:
	var fixture := _fixture()
	var director := fixture["director"] as AudioDirector
	var blocked := director.simulate_apply_snapshot(_snapshot(
		200,
		JourneyFlowSystem.PHASE_GUIDE_ENCOUNTER,
		{"route_id": &"liqing_route"}
	))
	assert_bool(blocked["unlocked"]).is_false()
	assert_bool(blocked["ambient_requested"]).is_false()
	assert_int(blocked["cue_history"].size()).is_equal(0)

	director.simulate_toggle_mute()
	assert_bool(director.get_state_snapshot()["unlocked"]).is_false()
	director.simulate_toggle_mute()
	var started := director.simulate_apply_snapshot(_snapshot(
		200,
		JourneyFlowSystem.PHASE_PROLOGUE_1,
		{"user_gesture_received": true}
	))
	assert_bool(started["unlocked"]).is_true()
	assert_bool(started["ambient_requested"]).is_true()
	assert_int(started["cue_history"].size()).is_equal(0)


func test_new_session_resets_edges_but_keeps_page_unlock() -> void:
	var fixture := _fixture()
	var director := fixture["director"] as AudioDirector
	director.simulate_apply_snapshot(_snapshot(
		1,
		JourneyFlowSystem.PHASE_PROLOGUE_1,
		{"user_gesture_received": true}
	))
	director.simulate_apply_snapshot(_snapshot(
		1,
		JourneyFlowSystem.PHASE_GUIDE_ENCOUNTER,
		{"user_gesture_received": true, "route_id": &"azen_route"}
	))
	var title := director.simulate_apply_snapshot(_snapshot(
		2,
		JourneyFlowSystem.PHASE_TITLE
	))
	assert_bool(title["unlocked"]).is_true()
	assert_bool(title["ambient_requested"]).is_false()
	assert_int(title["played_edge_keys"].size()).is_equal(0)
	assert_int(title["session_cue_counts"][AudioDirector.CUE_NODE_SELECT]).is_equal(0)

	var restarted := director.simulate_apply_snapshot(_snapshot(
		2,
		JourneyFlowSystem.PHASE_PROLOGUE_1
	))
	assert_bool(restarted["ambient_requested"]).is_true()
	var second_route := director.simulate_apply_snapshot(_snapshot(
		2,
		JourneyFlowSystem.PHASE_GUIDE_ENCOUNTER,
		{"route_id": &"liqing_route"}
	))
	assert_int(
		second_route["cue_play_counts"][AudioDirector.CUE_NODE_SELECT]
	).is_equal(2)
	assert_int(
		second_route["session_cue_counts"][AudioDirector.CUE_NODE_SELECT]
	).is_equal(1)


func test_set_and_toggle_mute_update_component_and_master_bus_immediately() -> void:
	var fixture := _fixture()
	var world := fixture["world"] as GameWorld
	var director := fixture["director"] as AudioDirector
	var changes: Array[Dictionary] = []
	director.audio_state_changed.connect(
		func(snapshot: Dictionary) -> void:
			changes.append(snapshot.duplicate(true))
	)

	var muted := director.simulate_set_muted(true)
	assert_bool(muted["muted"]).is_true()
	assert_bool(muted["bus_muted"]).is_true()
	assert_bool(world.get_session_snapshot()["muted"]).is_true()
	var unmuted := director.simulate_toggle_mute()
	assert_bool(unmuted["muted"]).is_false()
	assert_bool(unmuted["bus_muted"]).is_false()
	assert_bool(world.get_session_snapshot()["muted"]).is_false()
	assert_int(changes.size()).is_equal(2)


func test_pause_ducks_and_restores_volume_according_to_muted_state() -> void:
	var fixture := _fixture()
	var director := fixture["director"] as AudioDirector
	var initial := director.get_state_snapshot()
	var paused := director.simulate_pause(true)
	assert_bool(paused["paused"]).is_true()
	assert_bool(paused["ducked"]).is_true()
	assert_float(paused["bus_volume_db"]).is_equal_approx(
		float(initial["base_volume_db"]) + AudioDirector.PAUSE_DUCK_DB,
		0.001
	)

	director.simulate_set_muted(true)
	var muted_pause := director.get_state_snapshot()
	assert_bool(muted_pause["bus_muted"]).is_true()
	assert_float(muted_pause["bus_volume_db"]).is_equal_approx(
		float(initial["base_volume_db"]) + AudioDirector.PAUSE_DUCK_DB,
		0.001
	)
	var resumed := director.simulate_pause(false)
	assert_bool(resumed["bus_muted"]).is_true()
	assert_float(resumed["bus_volume_db"]).is_equal_approx(
		float(initial["base_volume_db"]),
		0.001
	)
	director.simulate_set_muted(false)


func test_fresh_world_session_snapshot_clears_mute_and_bus_policy() -> void:
	var fixture := _fixture()
	var world := fixture["world"] as GameWorld
	var director := fixture["director"] as AudioDirector
	director.set_muted(true)
	director.set_paused(true)
	var returned := world.simulate_return_title()
	assert_bool(returned["accepted"]).is_true()
	director.apply_snapshot(world.get_session_snapshot())
	var reset := director.get_state_snapshot()
	assert_bool(reset["muted"]).is_false()
	assert_bool(reset["paused"]).is_false()
	assert_bool(reset["bus_muted"]).is_false()
	assert_float(reset["bus_volume_db"]).is_equal_approx(
		float(reset["base_volume_db"]),
		0.001
	)


func test_state_snapshot_is_deeply_defensive() -> void:
	var fixture := _fixture()
	var director := fixture["director"] as AudioDirector
	director.simulate_apply_snapshot(_snapshot(
		8,
		JourneyFlowSystem.PHASE_PROLOGUE_1,
		{"user_gesture_received": true}
	))
	var first := director.get_state_snapshot()
	first["muted"] = true
	first["cue_play_counts"][AudioDirector.CUE_NOTE_REVEAL] = 999
	first["stream_metadata"][&"ambient"]["byte_count"] = 0
	var second := director.get_state_snapshot()
	assert_bool(second["muted"]).is_false()
	assert_int(second["cue_play_counts"][AudioDirector.CUE_NOTE_REVEAL]).is_equal(0)
	assert_int(second["stream_metadata"][&"ambient"]["byte_count"]).is_greater(0)


func _fixture() -> Dictionary:
	var world := auto_free(GameWorld.new()) as GameWorld
	add_child(world)
	world.set_process(false)
	var director := auto_free(AudioDirector.new()) as AudioDirector
	add_child(director)
	director.setup(world)
	return {"world": world, "director": director}


func _snapshot(
	entity_id: int,
	phase_id: StringName,
	overrides: Dictionary = {}
) -> Dictionary:
	var snapshot := {
		"entity_id": entity_id,
		"phase_id": phase_id,
		"muted": false,
		"paused": false,
		"user_gesture_received": false,
		"route_id": &"",
		"method_ids": [],
		"lens_revealed": false,
		"initial_action": &"",
		"final_action": &"",
	}
	snapshot.merge(overrides, true)
	return snapshot
