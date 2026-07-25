extends GdUnitTestSuite


func after_test() -> void:
	if ECS.world != null:
		ECS.set("world", null)


func test_simulate_azen_route_follows_every_legal_phase_to_travel_note() -> void:
	var simulation := JourneyFlowSystem.simulate_complete_route(
		&"azen",
		_eligibility_context(&"wenxi")
	)
	var state: Dictionary = simulation["state"]
	var results: Array = simulation["results"]
	var phase_path := JourneyFlowSystem.get_phase_path()

	assert_bool(simulation["accepted"]).is_true()
	assert_int(results.size()).is_equal(phase_path.size() - 1)
	for index in results.size():
		assert_bool(results[index]["accepted"]).is_true()
		assert_str(String(results[index]["from_phase"])).is_equal(
			String(phase_path[index])
		)
		assert_str(String(results[index]["to_phase"])).is_equal(
			String(phase_path[index + 1])
		)
	assert_str(String(state["phase_id"])).is_equal("travel_note")
	assert_str(String(state["scene_id"])).is_equal("scar_gate")
	assert_int(state["method_ids"].size()).is_equal(1)
	assert_str(String(state["method_ids"][0])).is_equal("wenxi")
	assert_bool(state["scene_completed"]).is_true()


func test_simulate_liqing_route_reaches_same_scene_with_yanhen_only() -> void:
	var simulation := JourneyFlowSystem.simulate_full_route(
		&"liqing",
		_eligibility_context(&"yanhen")
	)
	var state: Dictionary = simulation["state"]

	assert_bool(simulation["accepted"]).is_true()
	assert_str(String(state["phase_id"])).is_equal("travel_note")
	assert_str(String(state["scene_id"])).is_equal("scar_gate")
	assert_str(String(state["guide_id"])).is_equal("liqing")
	assert_str(String(state["unchosen_guide_id"])).is_equal("azen")
	assert_int(state["method_ids"].size()).is_equal(1)
	assert_str(String(state["method_ids"][0])).is_equal("yanhen")


func test_illegal_skip_and_unknown_events_are_deterministic_no_ops() -> void:
	var state := JourneyFlowSystem.create_simulation_state()
	var illegal := JourneyFlowSystem.simulate_checkpoint(
		state,
		JourneyFlowSystem.CHECKPOINT_INITIAL_JUDGMENT_COMMITTED,
		{"scene_id": JourneyFlowSystem.SCENE_SCAR_GATE}
	)
	var unknown_intent := JourneyFlowSystem.simulate_intent(state, &"not_an_intent")
	var unknown_checkpoint := JourneyFlowSystem.simulate_checkpoint(
		state,
		&"not_a_checkpoint"
	)

	assert_bool(illegal["result"]["accepted"]).is_false()
	assert_str(String(illegal["result"]["code"])).is_equal("illegal_transition")
	assert_str(String(illegal["state"]["phase_id"])).is_equal("title")
	assert_str(String(unknown_intent["result"]["code"])).is_equal("unknown_intent")
	assert_str(String(unknown_checkpoint["result"]["code"])).is_equal(
		"unknown_checkpoint"
	)
	assert_str(String(unknown_checkpoint["state"]["phase_id"])).is_equal("title")


func test_start_journey_sets_audio_gesture_only_when_accepted() -> void:
	var title_state := JourneyFlowSystem.create_simulation_state()
	title_state["muted"] = true
	var accepted := JourneyFlowSystem.simulate_intent(
		title_state,
		JourneyFlowSystem.INTENT_START_JOURNEY
	)
	var wrong_phase_state: Dictionary = accepted["state"].duplicate(true)
	wrong_phase_state["user_gesture_received"] = false
	var rejected_phase := JourneyFlowSystem.simulate_intent(
		wrong_phase_state,
		JourneyFlowSystem.INTENT_START_JOURNEY
	)
	var rejected_payload := JourneyFlowSystem.simulate_event(
		title_state,
		JourneyFlowSystem.make_ui_intent(
			JourneyFlowSystem.INTENT_START_JOURNEY,
			{"unexpected": true}
		)
	)

	assert_bool(accepted["result"]["accepted"]).is_true()
	assert_bool(accepted["state"]["user_gesture_received"]).is_true()
	assert_bool(accepted["state"]["muted"]).is_true()
	assert_bool(rejected_phase["result"]["accepted"]).is_false()
	assert_bool(rejected_phase["state"]["user_gesture_received"]).is_false()
	assert_bool(rejected_payload["result"]["accepted"]).is_false()
	assert_bool(rejected_payload["state"]["user_gesture_received"]).is_false()


func test_runtime_start_sets_gesture_without_changing_muted() -> void:
	var fixture := _flow_fixture()
	var world := fixture["world"] as World
	var session := fixture["session"] as JourneySession
	var queue := session.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	var audio := session.get_component(C_AudioState) as C_AudioState
	audio.muted = true
	queue.items.append(
		JourneyFlowSystem.make_ui_intent(
			JourneyFlowSystem.INTENT_START_JOURNEY
		)
	)

	world.process(0.0, JourneyFlowSystem.LOGIC_GROUP)

	assert_bool(audio.user_gesture_received).is_true()
	assert_bool(audio.muted).is_true()


func test_pause_lifecycle_is_phase_stable_and_blocks_gameplay_intents() -> void:
	var state := JourneyFlowSystem.create_simulation_state()
	var paused := JourneyFlowSystem.simulate_intent(
		state,
		JourneyFlowSystem.INTENT_TOGGLE_PAUSE
	)
	assert_bool(paused["result"]["accepted"]).is_true()
	assert_bool(paused["state"]["paused"]).is_true()
	assert_str(String(paused["state"]["phase_id"])).is_equal("title")

	var blocked := JourneyFlowSystem.simulate_intent(
		paused["state"],
		JourneyFlowSystem.INTENT_START_JOURNEY
	)
	assert_bool(blocked["result"]["accepted"]).is_false()
	assert_str(String(blocked["result"]["code"])).is_equal("paused")
	assert_bool(blocked["state"] == paused["state"]).is_true()

	var continued := JourneyFlowSystem.simulate_intent(
		paused["state"],
		JourneyFlowSystem.INTENT_CONTINUE_JOURNEY
	)
	assert_bool(continued["result"]["accepted"]).is_true()
	assert_bool(continued["state"]["paused"]).is_false()
	assert_str(String(continued["state"]["phase_id"])).is_equal("title")


func test_restart_requires_request_then_confirmation_and_cancel_is_safe() -> void:
	var state := _state_at_map()
	var request := JourneyFlowSystem.simulate_intent(
		state,
		JourneyFlowSystem.INTENT_RESTART_JOURNEY
	)
	assert_bool(request["result"]["accepted"]).is_true()
	assert_bool(request["state"]["paused"]).is_true()
	assert_bool(request["state"]["restart_confirmation_open"]).is_true()
	assert_bool(request["state"]["reset_pending"]).is_false()
	assert_str(String(request["state"]["phase_id"])).is_equal("map")

	var cancel := JourneyFlowSystem.simulate_intent(
		request["state"],
		JourneyFlowSystem.INTENT_CANCEL_RESTART
	)
	assert_bool(cancel["result"]["accepted"]).is_true()
	assert_bool(cancel["state"]["paused"]).is_true()
	assert_bool(cancel["state"]["restart_confirmation_open"]).is_false()
	assert_str(String(cancel["state"]["guide_id"])).is_equal(
		String(state["guide_id"])
	)

	var request_again := JourneyFlowSystem.simulate_intent(
		cancel["state"],
		JourneyFlowSystem.INTENT_RESTART_JOURNEY
	)
	var confirm := JourneyFlowSystem.simulate_intent(
		request_again["state"],
		JourneyFlowSystem.INTENT_CONFIRM_RESTART
	)
	assert_bool(confirm["result"]["accepted"]).is_true()
	assert_str(String(confirm["result"]["reset_target"])).is_equal("prologue_1")
	assert_bool(confirm["state"]["reset_pending"]).is_true()


func test_runtime_pause_and_confirmation_write_only_pause_component() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	game_world.set_process(false)
	assert_bool(game_world.simulate_toggle_pause()["accepted"]).is_true()
	var paused := game_world.get_session_snapshot()
	assert_bool(paused["paused"]).is_true()
	assert_bool(paused["restart_confirmation_open"]).is_false()
	assert_str(String(paused["phase_id"])).is_equal("title")
	assert_bool(game_world.simulate_restart_request()["accepted"]).is_true()
	var requested := game_world.get_session_snapshot()
	assert_bool(requested["paused"]).is_true()
	assert_bool(requested["restart_confirmation_open"]).is_true()
	assert_bool(game_world.simulate_cancel_restart()["accepted"]).is_true()
	assert_bool(
		game_world.get_session_snapshot()["restart_confirmation_open"]
	).is_false()
	assert_bool(game_world.simulate_continue_journey()["accepted"]).is_true()
	assert_bool(game_world.get_session_snapshot()["paused"]).is_false()


func test_route_commit_rejects_mismatch_and_cannot_be_overwritten() -> void:
	var map_state := _state_at_map()
	var mismatched := JourneyFlowSystem.simulate_intent(
		map_state,
		JourneyFlowSystem.INTENT_COMMIT_ROUTE,
		{
			"guide_id": &"azen",
			"route_id": &"liqing_route",
			"method_id": &"wenxi",
		}
	)
	var committed := JourneyFlowSystem.simulate_intent(
		map_state,
		JourneyFlowSystem.INTENT_COMMIT_ROUTE,
		JourneyFlowSystem.route_bundle_for_guide(&"azen")
	)
	var repeated := JourneyFlowSystem.simulate_intent(
		committed["state"],
		JourneyFlowSystem.INTENT_COMMIT_ROUTE,
		JourneyFlowSystem.route_bundle_for_guide(&"liqing")
	)
	var state: Dictionary = repeated["state"]

	assert_str(String(mismatched["result"]["code"])).is_equal("invalid_route_bundle")
	assert_str(String(mismatched["state"]["guide_id"])).is_equal("")
	assert_bool(committed["result"]["accepted"]).is_true()
	assert_str(String(repeated["result"]["code"])).is_equal(
		"route_already_committed"
	)
	assert_str(String(state["guide_id"])).is_equal("azen")
	assert_str(String(state["route_id"])).is_equal("azen_route")
	assert_int(state["method_ids"].size()).is_equal(1)
	assert_str(String(state["method_ids"][0])).is_equal("wenxi")


func test_duplicate_completion_checkpoint_is_rejected_without_advancing() -> void:
	var committed := JourneyFlowSystem.simulate_intent(
		_state_at_map(),
		JourneyFlowSystem.INTENT_COMMIT_ROUTE,
		JourneyFlowSystem.route_bundle_for_guide(&"azen")
	)
	var first := JourneyFlowSystem.simulate_checkpoint(
		committed["state"],
		JourneyFlowSystem.CHECKPOINT_GUIDE_ENCOUNTER_COMPLETED,
		{"guide_id": &"azen"}
	)
	var duplicate := JourneyFlowSystem.simulate_checkpoint(
		first["state"],
		JourneyFlowSystem.CHECKPOINT_GUIDE_ENCOUNTER_COMPLETED,
		{"guide_id": &"azen"}
	)

	assert_bool(first["result"]["accepted"]).is_true()
	assert_str(String(first["state"]["phase_id"])).is_equal("guide_reward")
	assert_bool(duplicate["result"]["accepted"]).is_false()
	assert_str(String(duplicate["result"]["code"])).is_equal("duplicate_checkpoint")
	assert_str(String(duplicate["state"]["phase_id"])).is_equal("guide_reward")


func test_scar_gate_entry_requires_evaluated_eligible_single_method() -> void:
	var state := _state_at_route_travel(&"azen")
	var payload := {
		"route_id": &"azen_route",
		"scene_id": JourneyFlowSystem.SCENE_SCAR_GATE,
	}
	var not_evaluated := JourneyFlowSystem.simulate_checkpoint(
		state,
		JourneyFlowSystem.CHECKPOINT_ROUTE_TRAVEL_COMPLETED,
		payload
	)
	var ineligible := JourneyFlowSystem.simulate_checkpoint(
		state,
		JourneyFlowSystem.CHECKPOINT_ROUTE_TRAVEL_COMPLETED,
		payload,
		{
			"evaluated": true,
			"scene_id": JourneyFlowSystem.SCENE_SCAR_GATE,
			"eligible_method_ids": [],
			"reason_copy_keys": {},
		}
	)
	var eligible := JourneyFlowSystem.simulate_checkpoint(
		state,
		JourneyFlowSystem.CHECKPOINT_ROUTE_TRAVEL_COMPLETED,
		payload,
		_eligibility_context(&"wenxi")
	)

	assert_str(String(not_evaluated["result"]["code"])).is_equal(
		"eligibility_not_evaluated"
	)
	assert_str(String(ineligible["result"]["code"])).is_equal("method_not_eligible")
	assert_bool(eligible["result"]["accepted"]).is_true()
	assert_str(String(eligible["state"]["phase_id"])).is_equal("scar_gate_initial")
	assert_str(String(eligible["state"]["eligibility_scene_id"])).is_equal("scar_gate")
	assert_array(eligible["state"]["eligible_method_ids"]).contains([&"wenxi"])


func test_game_world_processes_each_queued_event_at_most_once() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	game_world.enqueue_ui_intent(&"not_an_intent")

	var first_results := game_world.process_logic()
	var second_results := game_world.process_logic()
	var snapshot := game_world.get_session_snapshot()

	assert_int(first_results.size()).is_equal(1)
	assert_str(String(first_results[0]["code"])).is_equal("unknown_intent")
	assert_int(second_results.size()).is_equal(0)
	assert_int(snapshot["queued_intents"].size()).is_equal(0)
	assert_str(String(snapshot["phase_id"])).is_equal("title")


func test_flow_runtime_consumes_only_owned_kinds_and_retains_foreign_order() -> void:
	var fixture := _flow_fixture()
	var world := fixture["world"] as World
	var system := fixture["system"] as JourneyFlowSystem
	var session := fixture["session"] as JourneySession
	var queue := session.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	var judgment_event := {
		"kind": &"judgment_intent",
		"type": &"preselect_action",
		"payload": {"action_id": &"obey_stop", "nested": [1, 2]},
	}
	var lens_event := {
		"kind": &"lens_intent",
		"type": &"reveal_method",
		"payload": {"method_id": &"wenxi"},
	}
	var other_event := {
		"kind": &"other_specialist",
		"type": &"observe",
		"payload": {"nested": {"kept": true}},
	}
	queue.items.append(judgment_event)
	queue.items.append(JourneyFlowSystem.make_ui_intent(&"unknown_flow_intent"))
	queue.items.append(lens_event)
	queue.items.append(JourneyFlowSystem.make_checkpoint(&"unknown_checkpoint"))
	queue.items.append(other_event)
	var expected: Array[Dictionary] = [
		judgment_event.duplicate(true),
		lens_event.duplicate(true),
		other_event.duplicate(true),
	]

	world.process(0.0, JourneyFlowSystem.LOGIC_GROUP)
	var first_results := system.get_last_results()
	assert_int(first_results.size()).is_equal(2)
	assert_str(String(first_results[0]["code"])).is_equal("unknown_intent")
	assert_str(String(first_results[1]["code"])).is_equal("unknown_checkpoint")
	assert_bool(queue.items == expected).is_true()

	judgment_event["payload"]["nested"].append(3)
	lens_event["payload"]["method_id"] = &"changed"
	other_event["payload"]["nested"]["kept"] = false
	assert_int(queue.items[0]["payload"]["nested"].size()).is_equal(2)
	assert_str(String(queue.items[1]["payload"]["method_id"])).is_equal("wenxi")
	assert_bool(queue.items[2]["payload"]["nested"]["kept"]).is_true()

	world.process(0.0, JourneyFlowSystem.LOGIC_GROUP)
	assert_int(system.get_last_results().size()).is_equal(0)
	assert_bool(queue.items == expected).is_true()


func test_game_world_full_route_uses_real_logic_group_and_m01_eligibility() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	var simulation := game_world.simulate_complete_route(&"azen")
	var snapshot: Dictionary = simulation["snapshot"]

	assert_bool(simulation["accepted"]).is_true()
	assert_str(String(snapshot["phase_id"])).is_equal("travel_note")
	assert_str(String(snapshot["scene_id"])).is_equal("scar_gate")
	assert_array(snapshot["method_ids"]).contains([&"wenxi"])
	assert_array(snapshot["eligible_method_ids"]).contains([&"wenxi"])
	assert_str(String(snapshot["reason_copy_keys"][&"wenxi"])).is_equal(
		"method_scene.scar_gate.wenxi.reason"
	)
	assert_int(game_world.get_session_count()).is_equal(1)
	assert_int(game_world.get_logic_system_count()).is_equal(6)
	var systems: Array = game_world.get_world().systems_by_group[GameWorld.LOGIC_GROUP]
	assert_bool(systems == [
		game_world.get_flow_system(),
		game_world.get_judgment_system(),
		game_world.get_method_lens_system(),
		game_world.get_route_outcome_system(),
		game_world.get_route_ink_system(),
		game_world.get_travel_note_system(),
	]).is_true()


func _state_at_map() -> Dictionary:
	var state := JourneyFlowSystem.create_simulation_state()
	for intent_id in [
		JourneyFlowSystem.INTENT_START_JOURNEY,
		JourneyFlowSystem.INTENT_ADVANCE_PROLOGUE,
		JourneyFlowSystem.INTENT_ADVANCE_PROLOGUE,
	]:
		var transition := JourneyFlowSystem.simulate_intent(state, intent_id)
		assert_bool(transition["result"]["accepted"]).is_true()
		state = transition["state"]
	return state


func _state_at_route_travel(guide_id: StringName) -> Dictionary:
	var bundle := JourneyFlowSystem.route_bundle_for_guide(guide_id)
	var committed := JourneyFlowSystem.simulate_intent(
		_state_at_map(),
		JourneyFlowSystem.INTENT_COMMIT_ROUTE,
		bundle
	)
	var encounter := JourneyFlowSystem.simulate_checkpoint(
		committed["state"],
		JourneyFlowSystem.CHECKPOINT_GUIDE_ENCOUNTER_COMPLETED,
		{"guide_id": bundle["guide_id"]}
	)
	var reward := JourneyFlowSystem.simulate_checkpoint(
		encounter["state"],
		JourneyFlowSystem.CHECKPOINT_GUIDE_REWARD_COMPLETED,
		{"method_id": bundle["method_id"]}
	)
	assert_bool(reward["result"]["accepted"]).is_true()
	return reward["state"]


func _eligibility_context(method_id: StringName) -> Dictionary:
	var repository := ContentRepository.new()
	assert_bool(repository.load_all()).override_failure_message(
		"\n".join(repository.get_errors())
	).is_true()
	var held_method_ids: Array[StringName] = [method_id]
	var snapshot := MethodEligibilitySystem.simulate_eligibility(
		held_method_ids,
		repository.get_scene_requirement(JourneyFlowSystem.SCENE_SCAR_GATE),
		repository.get_method_definitions(),
		repository.get_method_scene_copies()
	)
	return {
		"evaluated": true,
		"scene_id": snapshot.scene_id,
		"eligible_method_ids": snapshot.eligible_method_ids.duplicate(),
		"reason_copy_keys": snapshot.reason_copy_keys.duplicate(true),
	}


func _flow_fixture() -> Dictionary:
	var world := auto_free(World.new()) as World
	world.name = "JourneyFlowTestWorld"
	world.entity_nodes_root = NodePath(".")
	world.system_nodes_root = NodePath(".")
	add_child(world)
	ECS.set("world", world)

	var system := JourneyFlowSystem.new()
	system.name = "JourneyFlowSystem"
	system.group = JourneyFlowSystem.LOGIC_GROUP
	world.add_system(system, true)
	world.finalize_system_setup()

	var session := JourneySession.new()
	session.name = "JourneySession"
	session.id = "journey_flow_test_session"
	world.add_entity(session)
	return {
		"world": world,
		"system": system,
		"session": session,
	}
