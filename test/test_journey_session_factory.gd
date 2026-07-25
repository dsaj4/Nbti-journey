extends GdUnitTestSuite


func after_test() -> void:
	if ECS.world != null:
		ECS.set("world", null)


func test_factory_creates_one_stable_named_session_with_default_components() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	var session := game_world.get_session()
	var phase := session.get_component(C_JourneyPhase) as C_JourneyPhase
	var route := session.get_component(C_RouteChoice) as C_RouteChoice
	var inventory := session.get_component(C_MethodInventory) as C_MethodInventory
	var scene := session.get_component(C_SceneProgress) as C_SceneProgress
	var pause := session.get_component(C_PauseState) as C_PauseState
	var audio := session.get_component(C_AudioState) as C_AudioState

	assert_str(String(session.name)).is_equal("JourneySession")
	assert_str(session.id).is_equal("journey_session")
	assert_int(game_world.get_session_count()).is_equal(1)
	assert_str(String(phase.phase_id)).is_equal("title")
	assert_int(phase.entered_at_ms).is_equal(0)
	assert_str(String(route.guide_id)).is_equal("")
	assert_str(String(route.route_id)).is_equal("")
	assert_int(inventory.method_ids.size()).is_equal(0)
	assert_str(String(scene.scene_id)).is_equal("")
	assert_bool(scene.completed).is_false()
	assert_bool(pause.paused).is_false()
	assert_bool(pause.restart_confirmation_open).is_false()
	assert_bool(audio.muted).is_false()
	assert_bool(audio.user_gesture_received).is_false()


func test_replace_session_uses_fresh_arrays_and_dictionaries() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	var factory := JourneySessionFactory.new()
	var first := game_world.get_session()
	var first_queue := first.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	var first_inventory := first.get_component(C_MethodInventory) as C_MethodInventory
	var first_eligibility := first.get_component(C_EligibilityState) as C_EligibilityState
	var first_note := first.get_component(C_TravelNoteSnapshot) as C_TravelNoteSnapshot
	var first_pause := first.get_component(C_PauseState) as C_PauseState
	var first_audio := first.get_component(C_AudioState) as C_AudioState
	first_queue.items.append({"stale": true})
	first_inventory.method_ids.append(&"wenxi")
	first_eligibility.eligible_method_ids.append(&"wenxi")
	first_eligibility.reason_copy_keys[&"wenxi"] = &"stale.reason"
	first_note.fields["stale"] = true
	first_pause.paused = true
	first_pause.restart_confirmation_open = true
	first_audio.muted = true

	var old_queue_items := first_queue.items
	var old_method_ids := first_inventory.method_ids
	var old_eligible_ids := first_eligibility.eligible_method_ids
	var old_reason_keys := first_eligibility.reason_copy_keys
	var old_note_fields := first_note.fields
	var replacement := factory.replace_session(game_world.get_world())
	old_queue_items.append({"after_replace": true})
	old_method_ids.append(&"yanhen")
	old_eligible_ids.append(&"yanhen")
	old_reason_keys[&"yanhen"] = &"after.reason"
	old_note_fields["after_replace"] = true

	var queue := replacement.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	var inventory := replacement.get_component(C_MethodInventory) as C_MethodInventory
	var eligibility := replacement.get_component(C_EligibilityState) as C_EligibilityState
	var note := replacement.get_component(C_TravelNoteSnapshot) as C_TravelNoteSnapshot
	var pause := replacement.get_component(C_PauseState) as C_PauseState
	var audio := replacement.get_component(C_AudioState) as C_AudioState
	assert_int(queue.items.size()).is_equal(0)
	assert_int(inventory.method_ids.size()).is_equal(0)
	assert_int(eligibility.eligible_method_ids.size()).is_equal(0)
	assert_int(eligibility.reason_copy_keys.size()).is_equal(0)
	assert_int(note.fields.size()).is_equal(0)
	assert_bool(pause.paused).is_false()
	assert_bool(pause.restart_confirmation_open).is_false()
	assert_bool(audio.muted).is_false()
	assert_int(factory.count_sessions(game_world.get_world())).is_equal(1)
	assert_str(String(replacement.name)).is_equal("JourneySession")
	assert_str(replacement.id).is_equal("journey_session")


func test_repeated_replace_keeps_exactly_one_stable_session() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	var factory := JourneySessionFactory.new()

	for _index in 6:
		var session := factory.replace_session(game_world.get_world())
		assert_int(factory.count_sessions(game_world.get_world())).is_equal(1)
		assert_int(game_world.get_world().entities.size()).is_equal(1)
		assert_str(String(session.name)).is_equal("JourneySession")
		assert_str(session.id).is_equal("journey_session")


func test_game_world_restarts_without_duplicating_systems_or_committed_state() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	var flow_system := game_world.get_flow_system()
	var judgment_system := game_world.get_judgment_system()
	var method_lens_system := game_world.get_method_lens_system()
	var route_outcome_system := game_world.get_route_outcome_system()
	var route_ink_system := game_world.get_route_ink_system()
	var travel_note_system := game_world.get_travel_note_system()
	assert_bool(game_world.simulate_start_journey()["accepted"]).is_true()
	assert_bool(game_world.simulate_advance_prologue()["accepted"]).is_true()
	assert_bool(game_world.simulate_advance_prologue()["accepted"]).is_true()
	assert_bool(game_world.simulate_commit_route(&"azen")["accepted"]).is_true()

	for _index in 4:
		var judgment := (
			game_world.get_session().get_component(C_JudgmentRecord)
			as C_JudgmentRecord
		)
		judgment.scene_id = JourneyFlowSystem.SCENE_SCAR_GATE
		judgment.pending_action = &"cross_carefully"
		judgment.initial_action = &"obey_stop"
		judgment.method_id = &"wenxi"
		judgment.final_action = &"defer_judgment"
		var restart_request := game_world.simulate_restart_request()
		assert_bool(restart_request["accepted"]).is_true()
		assert_bool(game_world.get_session_snapshot()["paused"]).is_true()
		assert_bool(
			game_world.get_session_snapshot()["restart_confirmation_open"]
		).is_true()
		var restart_result := game_world.simulate_confirm_restart()
		var snapshot := game_world.get_session_snapshot()
		assert_bool(restart_result["accepted"]).is_true()
		assert_str(String(snapshot["phase_id"])).is_equal("prologue_1")
		assert_str(String(snapshot["guide_id"])).is_equal("")
		assert_str(String(snapshot["route_id"])).is_equal("")
		assert_int(snapshot["method_ids"].size()).is_equal(0)
		assert_str(String(snapshot["scene_id"])).is_equal("")
		assert_str(String(snapshot["judgment_scene_id"])).is_equal("")
		assert_str(String(snapshot["pending_action"])).is_equal("")
		assert_str(String(snapshot["initial_action"])).is_equal("")
		assert_str(String(snapshot["used_method_id"])).is_equal("")
		assert_str(String(snapshot["final_action"])).is_equal("")
		assert_bool(snapshot["paused"]).is_false()
		assert_bool(snapshot["restart_confirmation_open"]).is_false()
		assert_bool(snapshot["muted"]).is_false()
		assert_int(snapshot["reason_copy_keys"].size()).is_equal(0)
		assert_int(snapshot["travel_note_fields"].size()).is_equal(0)
		assert_int(game_world.get_session_count()).is_equal(1)
		assert_int(game_world.get_logic_system_count()).is_equal(6)
		assert_bool(game_world.get_flow_system() == flow_system).is_true()
		assert_bool(game_world.get_judgment_system() == judgment_system).is_true()
		assert_bool(
			game_world.get_method_lens_system() == method_lens_system
		).is_true()
		assert_bool(
			game_world.get_route_outcome_system() == route_outcome_system
		).is_true()
		assert_bool(game_world.get_route_ink_system() == route_ink_system).is_true()
		assert_bool(
			game_world.get_travel_note_system() == travel_note_system
		).is_true()

	var return_result := game_world.simulate_return_title()
	assert_bool(return_result["accepted"]).is_true()
	assert_str(String(game_world.get_session_snapshot()["phase_id"])).is_equal("title")
	assert_int(game_world.get_session_count()).is_equal(1)
	assert_int(game_world.get_logic_system_count()).is_equal(6)
