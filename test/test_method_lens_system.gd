extends GdUnitTestSuite


func after_test() -> void:
	if ECS.world != null:
		ECS.set("world", null)


func test_make_helpers_emit_stable_exact_intent_contracts() -> void:
	var payload := {"nested": [1, 2]}
	var generic := MethodLensSystem.make_lens_intent(&"future_lens", payload)
	payload["nested"].append(3)

	assert_bool(generic == {
		"kind": &"lens_intent",
		"type": &"future_lens",
		"payload": {"nested": [1, 2]},
	}).is_true()
	assert_bool(MethodLensSystem.make_activate_method(&"wenxi") == {
		"kind": &"lens_intent",
		"type": &"activate_method",
		"payload": {"method_id": &"wenxi"},
	}).is_true()
	assert_bool(MethodLensSystem.make_reveal_perspective() == {
		"kind": &"lens_intent",
		"type": &"reveal_perspective",
		"payload": {},
	}).is_true()


func test_simulate_activate_wenxi_sets_exact_repository_keys_without_reveal() -> void:
	var copy := _authored_copy(&"wenxi")
	var transition := MethodLensSystem.simulate_activate_method(
		_lens_state(&"wenxi", copy),
		&"wenxi",
		copy
	)
	var state: Dictionary = transition["state"]

	assert_bool(transition["result"]["accepted"]).is_true()
	assert_str(String(state["reason_key"])).is_equal(
		"method_scene.scar_gate.wenxi.reason"
	)
	assert_str(String(state["observation_key"])).is_equal(
		"method_scene.scar_gate.wenxi.observation"
	)
	assert_str(String(state["question_key"])).is_equal(
		"method_scene.scar_gate.wenxi.question"
	)
	assert_bool(state["revealed"]).is_false()
	assert_int(transition["handoff_events"].size()).is_equal(0)


func test_simulate_activate_and_reveal_yanhen_emits_ordered_handoff() -> void:
	var copy := _authored_copy(&"yanhen")
	var activated := MethodLensSystem.simulate_activate_method(
		_lens_state(&"yanhen", copy),
		&"yanhen",
		copy
	)
	var revealed := MethodLensSystem.simulate_reveal_perspective(
		activated["state"],
		copy
	)
	var state: Dictionary = revealed["state"]
	var handoff: Array = revealed["handoff_events"]

	assert_bool(revealed["result"]["accepted"]).is_true()
	assert_str(String(state["reason_key"])).is_equal(
		"method_scene.scar_gate.yanhen.reason"
	)
	assert_str(String(state["observation_key"])).is_equal(
		"method_scene.scar_gate.yanhen.observation"
	)
	assert_str(String(state["question_key"])).is_equal(
		"method_scene.scar_gate.yanhen.question"
	)
	assert_bool(state["revealed"]).is_true()
	assert_int(handoff.size()).is_equal(2)
	assert_bool(handoff[0] == JudgmentSystem.make_use_method(&"yanhen")).is_true()
	assert_bool(handoff[1] == JourneyFlowSystem.make_checkpoint(
		JourneyFlowSystem.CHECKPOINT_METHOD_LENS_COMPLETED,
		{
			"scene_id": JourneyFlowSystem.SCENE_SCAR_GATE,
			"method_id": &"yanhen",
		}
	)).is_true()


func test_simulate_event_rejects_invalid_events_phase_and_scene_without_mutation() -> void:
	var copy := _authored_copy(&"wenxi")
	var valid := _lens_state(&"wenxi", copy)
	var wrong_phase := valid.duplicate(true)
	wrong_phase["phase_id"] = JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL
	var wrong_scene := valid.duplicate(true)
	wrong_scene["scene_id"] = &"other_scene"
	var cases: Array[Dictionary] = [
		{
			"state": valid,
			"event": {},
			"code": &"invalid_event",
		},
		{
			"state": valid,
			"event": {
				"kind": MethodLensSystem.EVENT_KIND_LENS_INTENT,
				"type": MethodLensSystem.INTENT_ACTIVATE_METHOD,
				"payload": "not_a_dictionary",
			},
			"code": &"invalid_event",
		},
		{
			"state": valid,
			"event": {
				"kind": &"foreign_kind",
				"type": MethodLensSystem.INTENT_ACTIVATE_METHOD,
				"payload": {"method_id": &"wenxi"},
			},
			"code": &"unknown_event_kind",
		},
		{
			"state": valid,
			"event": MethodLensSystem.make_lens_intent(&"unknown_lens"),
			"code": &"unknown_lens_intent",
		},
		{
			"state": wrong_phase,
			"event": MethodLensSystem.make_activate_method(&"wenxi"),
			"code": &"wrong_phase",
		},
		{
			"state": wrong_scene,
			"event": MethodLensSystem.make_activate_method(&"wenxi"),
			"code": &"wrong_scene",
		},
		{
			"state": valid,
			"event": MethodLensSystem.make_lens_intent(
				MethodLensSystem.INTENT_ACTIVATE_METHOD
			),
			"code": &"invalid_payload",
		},
		{
			"state": valid,
			"event": MethodLensSystem.make_activate_method(&""),
			"code": &"invalid_payload",
		},
		{
			"state": valid,
			"event": MethodLensSystem.make_lens_intent(
				MethodLensSystem.INTENT_ACTIVATE_METHOD,
				{"method_id": &"wenxi", "extra": true}
			),
			"code": &"invalid_payload",
		},
		{
			"state": valid,
			"event": MethodLensSystem.make_lens_intent(
				MethodLensSystem.INTENT_REVEAL_PERSPECTIVE,
				{"method_id": &"wenxi"}
			),
			"code": &"invalid_payload",
		},
	]

	for case in cases:
		var before: Dictionary = case["state"].duplicate(true)
		var transition := MethodLensSystem.simulate_event(
			case["state"],
			case["event"],
			copy
		)
		assert_bool(transition["result"]["accepted"]).is_false()
		assert_str(String(transition["result"]["code"])).is_equal(
			String(case["code"])
		)
		assert_bool(transition["state"] == before).is_true()
		assert_int(transition["handoff_events"].size()).is_equal(0)


func test_activation_rejects_unheld_ineligible_mismatch_and_missing_copy() -> void:
	var copy := _authored_copy(&"wenxi")
	var valid := _lens_state(&"wenxi", copy)
	var unheld := valid.duplicate(true)
	unheld["method_ids"] = []
	var multiple_held := valid.duplicate(true)
	multiple_held["method_ids"] = [&"wenxi", &"yanhen"]
	var ineligible := valid.duplicate(true)
	ineligible["eligible_method_ids"] = []
	var eligibility_scene_mismatch := valid.duplicate(true)
	eligibility_scene_mismatch["eligibility_scene_id"] = &"other_scene"
	var missing_reason := valid.duplicate(true)
	missing_reason["reason_copy_keys"] = {}
	var reason_mismatch := valid.duplicate(true)
	reason_mismatch["reason_copy_keys"] = {
		&"wenxi": &"method_scene.scar_gate.yanhen.reason",
	}
	var cases: Array[Dictionary] = [
		{
			"state": unheld,
			"copy": copy,
			"code": &"method_not_held",
		},
		{
			"state": multiple_held,
			"copy": copy,
			"code": &"method_not_held",
		},
		{
			"state": ineligible,
			"copy": copy,
			"code": &"method_not_eligible",
		},
		{
			"state": eligibility_scene_mismatch,
			"copy": copy,
			"code": &"eligibility_scene_mismatch",
		},
		{
			"state": missing_reason,
			"copy": copy,
			"code": &"missing_eligibility_reason",
		},
		{
			"state": reason_mismatch,
			"copy": copy,
			"code": &"reason_key_mismatch",
		},
		{
			"state": valid,
			"copy": null,
			"code": &"missing_authored_copy",
		},
		{
			"state": valid,
			"copy": _authored_copy(&"yanhen"),
			"code": &"missing_authored_copy",
		},
	]

	for case in cases:
		var before: Dictionary = case["state"].duplicate(true)
		var transition := MethodLensSystem.simulate_activate_method(
			case["state"],
			&"wenxi",
			case["copy"]
		)
		assert_str(String(transition["result"]["code"])).is_equal(
			String(case["code"])
		)
		assert_bool(transition["state"] == before).is_true()
		assert_int(transition["handoff_events"].size()).is_equal(0)


func test_duplicate_activation_and_reveal_are_idempotent() -> void:
	var copy := _authored_copy(&"wenxi")
	var initial := _lens_state(&"wenxi", copy)
	var reveal_before_activation := MethodLensSystem.simulate_reveal_perspective(
		initial,
		copy
	)
	var activated := MethodLensSystem.simulate_activate_method(
		initial,
		&"wenxi",
		copy
	)
	var duplicate_activation := MethodLensSystem.simulate_activate_method(
		activated["state"],
		&"wenxi",
		copy
	)
	var revealed := MethodLensSystem.simulate_reveal_perspective(
		activated["state"],
		copy
	)
	var duplicate_reveal := MethodLensSystem.simulate_reveal_perspective(
		revealed["state"],
		copy
	)

	assert_str(String(reveal_before_activation["result"]["code"])).is_equal(
		"not_activated"
	)
	assert_bool(reveal_before_activation["state"] == initial).is_true()
	assert_str(String(duplicate_activation["result"]["code"])).is_equal(
		"already_activated"
	)
	assert_bool(duplicate_activation["state"] == activated["state"]).is_true()
	assert_int(duplicate_activation["handoff_events"].size()).is_equal(0)
	assert_str(String(duplicate_reveal["result"]["code"])).is_equal(
		"already_revealed"
	)
	assert_bool(duplicate_reveal["state"] == revealed["state"]).is_true()
	assert_int(duplicate_reveal["handoff_events"].size()).is_equal(0)


func test_runtime_consumes_only_lens_events_and_never_mutates_judgment() -> void:
	var fixture := _lens_fixture(&"wenxi")
	var world := fixture["world"] as World
	var system := fixture["system"] as MethodLensSystem
	var session := fixture["session"] as JourneySession
	var queue := session.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	var judgment := session.get_component(C_JudgmentRecord) as C_JudgmentRecord
	judgment.scene_id = JourneyFlowSystem.SCENE_SCAR_GATE
	judgment.initial_action = &"obey_stop"
	var flow_event := JourneyFlowSystem.make_ui_intent(
		&"future_flow",
		{"nested": [1, 2]}
	)
	var other_event := {
		"kind": &"other_specialist",
		"type": &"observe",
		"payload": {"nested": {"kept": true}},
	}
	queue.items.append(flow_event)
	queue.items.append(MethodLensSystem.make_activate_method(&"wenxi"))
	queue.items.append(other_event)
	queue.items.append(MethodLensSystem.make_reveal_perspective())
	queue.items.append(MethodLensSystem.make_lens_intent(&"unknown_lens"))

	world.process(0.0, MethodLensSystem.LOGIC_GROUP)
	var results := system.get_last_results()
	var lens := session.get_component(C_LensPresentationState) as C_LensPresentationState

	assert_int(system.get_repository_errors().size()).is_equal(0)
	assert_int(results.size()).is_equal(3)
	assert_bool(results[0]["accepted"]).is_true()
	assert_bool(results[1]["accepted"]).is_true()
	assert_str(String(results[2]["code"])).is_equal("unknown_lens_intent")
	assert_bool(lens.revealed).is_true()
	assert_str(String(judgment.method_id)).is_equal("")
	assert_str(String(judgment.initial_action)).is_equal("obey_stop")
	assert_int(queue.items.size()).is_equal(4)
	assert_bool(queue.items[0] == flow_event).is_true()
	assert_bool(queue.items[1] == other_event).is_true()
	assert_bool(queue.items[2] == JudgmentSystem.make_use_method(&"wenxi")).is_true()
	assert_bool(queue.items[3] == JourneyFlowSystem.make_checkpoint(
		JourneyFlowSystem.CHECKPOINT_METHOD_LENS_COMPLETED,
		{
			"scene_id": JourneyFlowSystem.SCENE_SCAR_GATE,
			"method_id": &"wenxi",
		}
	)).is_true()

	flow_event["payload"]["nested"].append(3)
	other_event["payload"]["nested"]["kept"] = false
	assert_int(queue.items[0]["payload"]["nested"].size()).is_equal(2)
	assert_bool(queue.items[1]["payload"]["nested"]["kept"]).is_true()
	var retained := queue.items.duplicate(true)
	world.process(0.0, MethodLensSystem.LOGIC_GROUP)
	assert_int(system.get_last_results().size()).is_equal(0)
	assert_bool(queue.items == retained).is_true()


func test_game_world_schedule_and_generic_lens_helpers_use_the_real_dag() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	var systems: Array = game_world.get_world().systems_by_group[GameWorld.LOGIC_GROUP]
	var judgment_deps := game_world.get_judgment_system().deps()
	var lens_deps := game_world.get_method_lens_system().deps()

	assert_int(systems.size()).is_equal(6)
	assert_int(game_world.get_logic_system_count()).is_equal(6)
	assert_bool(systems[0] == game_world.get_flow_system()).is_true()
	assert_bool(systems[1] == game_world.get_judgment_system()).is_true()
	assert_bool(systems[2] == game_world.get_method_lens_system()).is_true()
	assert_bool(systems[3] == game_world.get_route_outcome_system()).is_true()
	assert_bool(systems[4] == game_world.get_route_ink_system()).is_true()
	assert_bool(systems[5] == game_world.get_travel_note_system()).is_true()
	assert_bool(
		judgment_deps[System.Runs.After].has(JourneyFlowSystem)
	).is_true()
	assert_bool(lens_deps[System.Runs.After].has(JudgmentSystem)).is_true()

	var enqueued := game_world.enqueue_lens_intent(&"unknown_enqueued_lens")
	assert_bool(enqueued == MethodLensSystem.make_lens_intent(
		&"unknown_enqueued_lens"
	)).is_true()
	var enqueued_results := game_world.process_logic()
	assert_int(enqueued_results.size()).is_equal(1)
	assert_str(String(enqueued_results[0]["code"])).is_equal(
		"unknown_lens_intent"
	)
	var simulated := game_world.simulate_lens_intent(&"unknown_simulated_lens")
	assert_str(String(simulated["code"])).is_equal("unknown_lens_intent")
	assert_int(game_world.process_logic().size()).is_equal(0)


func test_reveal_waits_one_normal_logic_step_before_flow_and_judgment_handoff() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	_advance_game_world_to_method_lens(game_world, &"azen")

	var activation := game_world.simulate_activate_method(&"wenxi")
	var after_activation := game_world.get_session_snapshot()
	var reveal := game_world.simulate_reveal_perspective()
	var after_reveal: Dictionary = reveal["checkpoint_pending_snapshot"]

	assert_bool(activation["accepted"]).is_true()
	assert_str(String(after_activation["phase_id"])).is_equal("method_lens")
	assert_bool(after_activation["lens_revealed"]).is_false()
	assert_str(String(after_activation["lens_reason_key"])).is_equal(
		"method_scene.scar_gate.wenxi.reason"
	)
	assert_bool(reveal["accepted"]).is_true()
	assert_int(reveal["results"].size()).is_equal(1)
	assert_str(String(after_reveal["phase_id"])).is_equal("method_lens")
	assert_bool(after_reveal["lens_revealed"]).is_true()
	assert_str(String(after_reveal["used_method_id"])).is_equal("")
	assert_int(after_reveal["queued_intents"].size()).is_equal(2)
	assert_bool(
		after_reveal["queued_intents"][0]
		== JudgmentSystem.make_use_method(&"wenxi")
	).is_true()
	assert_bool(
		after_reveal["queued_intents"][1]
		== JourneyFlowSystem.make_checkpoint(
			JourneyFlowSystem.CHECKPOINT_METHOD_LENS_COMPLETED,
			{
				"scene_id": JourneyFlowSystem.SCENE_SCAR_GATE,
				"method_id": &"wenxi",
			}
		)
	).is_true()

	var next_step_results := game_world.process_logic()
	var after_handoff := game_world.get_session_snapshot()
	assert_int(next_step_results.size()).is_equal(2)
	assert_str(String(next_step_results[0]["event_type"])).is_equal(
		"method_lens_completed"
	)
	assert_str(String(next_step_results[1]["event_type"])).is_equal("use_method")
	assert_str(String(after_handoff["phase_id"])).is_equal("scar_gate_final")
	assert_str(String(after_handoff["used_method_id"])).is_equal("wenxi")
	assert_str(String(after_handoff["initial_action"])).is_equal("obey_stop")
	assert_bool(after_handoff["lens_revealed"]).is_true()
	assert_int(after_handoff["queued_intents"].size()).is_equal(0)


func test_game_world_method_lens_completed_helper_runs_wenxi_production_path() -> void:
	_assert_method_lens_completed_helper(&"azen", &"wenxi")


func test_game_world_method_lens_completed_helper_runs_yanhen_production_path() -> void:
	_assert_method_lens_completed_helper(&"liqing", &"yanhen")


func test_game_world_complete_route_keeps_wenxi_lens_and_method_snapshot() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	var simulation := game_world.simulate_complete_route(&"azen")
	_assert_full_route_snapshot(simulation, &"wenxi")


func test_game_world_full_route_keeps_yanhen_lens_and_method_snapshot() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	var simulation := game_world.simulate_full_route(&"liqing")
	_assert_full_route_snapshot(simulation, &"yanhen")


func test_method_lens_source_has_no_judgment_component_or_authored_prose() -> void:
	var source := FileAccess.get_file_as_string(
		"res://scripts/systems/method_lens_system.gd"
	)
	assert_bool(source.contains("C_JudgmentRecord")).is_false()
	assert_bool(source.contains("phase.phase_id =")).is_false()

	var repository := _load_repository()
	for copy in repository.get_method_scene_copies():
		for prose in [copy.reason, copy.observation, copy.question]:
			assert_bool(source.contains(prose)).is_false()


func _lens_state(
	method_id: StringName,
	copy: MethodSceneCopy
) -> Dictionary:
	var held_method_ids: Array[StringName] = [method_id]
	var eligible_method_ids: Array[StringName] = [method_id]
	var reason_copy_keys: Dictionary = {}
	reason_copy_keys[method_id] = copy.reason_key
	return MethodLensSystem.create_simulation_state(
		JourneyFlowSystem.PHASE_METHOD_LENS,
		JourneyFlowSystem.SCENE_SCAR_GATE,
		held_method_ids,
		JourneyFlowSystem.SCENE_SCAR_GATE,
		eligible_method_ids,
		reason_copy_keys
	)


func _lens_fixture(method_id: StringName) -> Dictionary:
	var world := auto_free(World.new()) as World
	world.name = "MethodLensTestWorld"
	world.entity_nodes_root = NodePath(".")
	world.system_nodes_root = NodePath(".")
	add_child(world)
	ECS.set("world", world)

	var system := MethodLensSystem.new()
	system.name = "MethodLensSystem"
	system.group = MethodLensSystem.LOGIC_GROUP
	world.add_system(system, true)
	world.finalize_system_setup()

	var session := JourneySession.new()
	session.name = "JourneySession"
	session.id = "method_lens_test_session"
	world.add_entity(session)
	var phase := session.get_component(C_JourneyPhase) as C_JourneyPhase
	var scene := session.get_component(C_SceneProgress) as C_SceneProgress
	var inventory := session.get_component(C_MethodInventory) as C_MethodInventory
	var eligibility := session.get_component(C_EligibilityState) as C_EligibilityState
	var copy := _authored_copy(method_id)
	phase.phase_id = JourneyFlowSystem.PHASE_METHOD_LENS
	scene.scene_id = JourneyFlowSystem.SCENE_SCAR_GATE
	inventory.method_ids.append(method_id)
	eligibility.scene_id = JourneyFlowSystem.SCENE_SCAR_GATE
	eligibility.eligible_method_ids.append(method_id)
	eligibility.reason_copy_keys[method_id] = copy.reason_key
	return {
		"world": world,
		"system": system,
		"session": session,
	}


func _advance_game_world_to_method_lens(
	game_world: GameWorld,
	guide_id: StringName
) -> void:
	var results: Array[Dictionary] = [
		game_world.simulate_start_journey(),
		game_world.simulate_advance_prologue(),
		game_world.simulate_advance_prologue(),
		game_world.simulate_commit_route(guide_id),
		game_world.simulate_guide_encounter_completed(),
		game_world.simulate_guide_reward_completed(),
		game_world.simulate_route_travel_completed(),
	]
	for result in results:
		assert_bool(result["accepted"]).is_true()
	var judgment := game_world.simulate_initial_judgment(&"obey_stop")
	assert_bool(judgment["accepted"]).is_true()
	assert_str(String(game_world.get_session_snapshot()["phase_id"])).is_equal(
		"method_lens"
	)


func _assert_method_lens_completed_helper(
	guide_id: StringName,
	method_id: StringName
) -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	_advance_game_world_to_method_lens(game_world, guide_id)
	var simulation := game_world.simulate_method_lens_completed()
	var pending: Dictionary = simulation["checkpoint_pending_snapshot"]
	var snapshot: Dictionary = simulation["snapshot"]

	assert_bool(simulation["accepted"]).is_true()
	assert_bool(simulation["activation_result"]["accepted"]).is_true()
	assert_bool(simulation["reveal_result"]["accepted"]).is_true()
	assert_int(simulation["next_step_results"].size()).is_equal(2)
	assert_str(String(pending["phase_id"])).is_equal("method_lens")
	assert_int(pending["queued_intents"].size()).is_equal(2)
	assert_str(String(snapshot["phase_id"])).is_equal("scar_gate_final")
	assert_str(String(snapshot["used_method_id"])).is_equal(String(method_id))
	assert_bool(snapshot["lens_revealed"]).is_true()
	_assert_exact_lens_keys(snapshot, method_id)


func _assert_full_route_snapshot(
	simulation: Dictionary,
	method_id: StringName
) -> void:
	var snapshot: Dictionary = simulation["snapshot"]
	assert_bool(simulation["accepted"]).is_true()
	assert_str(String(snapshot["phase_id"])).is_equal("travel_note")
	assert_str(String(snapshot["used_method_id"])).is_equal(String(method_id))
	assert_bool(snapshot["lens_revealed"]).is_true()
	_assert_exact_lens_keys(snapshot, method_id)


func _assert_exact_lens_keys(
	snapshot: Dictionary,
	method_id: StringName
) -> void:
	var prefix := "method_scene.scar_gate.%s" % method_id
	assert_str(String(snapshot["lens_reason_key"])).is_equal(
		"%s.reason" % prefix
	)
	assert_str(String(snapshot["lens_observation_key"])).is_equal(
		"%s.observation" % prefix
	)
	assert_str(String(snapshot["lens_question_key"])).is_equal(
		"%s.question" % prefix
	)


func _authored_copy(method_id: StringName) -> MethodSceneCopy:
	var copy := _load_repository().find_method_scene_copy(
		method_id,
		JourneyFlowSystem.SCENE_SCAR_GATE
	)
	assert_object(copy).is_not_null()
	return copy


func _load_repository() -> ContentRepository:
	var repository := ContentRepository.new()
	assert_bool(repository.load_all()).override_failure_message(
		"\n".join(repository.get_errors())
	).is_true()
	return repository
