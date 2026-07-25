extends GdUnitTestSuite


func after_test() -> void:
	if ECS.world != null:
		ECS.set("world", null)


func test_all_three_authored_actions_preselect_and_commit_deterministically() -> void:
	var action_labels := _load_action_labels()
	var action_ids := _valid_action_ids(action_labels)
	assert_int(action_ids.size()).is_equal(3)
	assert_bool(action_ids.has(&"obey_stop")).is_true()
	assert_bool(action_ids.has(&"cross_carefully")).is_true()
	assert_bool(action_ids.has(&"defer_judgment")).is_true()

	for action_id in action_ids:
		var preselected := JudgmentSystem.simulate_preselect_action(
			_judgment_state(),
			action_id,
			action_labels
		)
		var committed := JudgmentSystem.simulate_commit_initial_action(
			preselected["state"],
			action_labels
		)
		var state: Dictionary = committed["state"]
		var checkpoint: Dictionary = committed["checkpoint"]

		assert_bool(preselected["result"]["accepted"]).is_true()
		assert_str(String(preselected["state"]["pending_action"])).is_equal(
			String(action_id)
		)
		assert_bool(committed["result"]["accepted"]).is_true()
		assert_str(String(state["record_scene_id"])).is_equal("scar_gate")
		assert_str(String(state["initial_action"])).is_equal(String(action_id))
		assert_str(String(state["pending_action"])).is_equal("")
		assert_str(String(checkpoint["kind"])).is_equal("checkpoint")
		assert_str(String(checkpoint["type"])).is_equal(
			"initial_judgment_committed"
		)
		assert_str(String(checkpoint["payload"]["scene_id"])).is_equal(
			"scar_gate"
		)


func test_commit_without_selection_fails_without_checkpoint() -> void:
	var transition := JudgmentSystem.simulate_commit_initial_action(
		_judgment_state(),
		_load_action_labels()
	)

	assert_bool(transition["result"]["accepted"]).is_false()
	assert_str(String(transition["result"]["code"])).is_equal(
		"no_action_selected"
	)
	assert_str(String(transition["state"]["initial_action"])).is_equal("")
	assert_bool(transition["checkpoint"].is_empty()).is_true()


func test_invalid_action_cannot_be_preselected_or_committed() -> void:
	var action_labels := _load_action_labels()
	var invalid_preselection := JudgmentSystem.simulate_preselect_action(
		_judgment_state(),
		&"not_authored",
		action_labels
	)
	var invalid_pending_state := _judgment_state()
	invalid_pending_state["pending_action"] = &"not_authored"
	var invalid_commit := JudgmentSystem.simulate_commit_initial_action(
		invalid_pending_state,
		action_labels
	)

	assert_str(String(invalid_preselection["result"]["code"])).is_equal(
		"invalid_action"
	)
	assert_str(String(invalid_preselection["state"]["pending_action"])).is_equal("")
	assert_str(String(invalid_commit["result"]["code"])).is_equal("invalid_action")
	assert_str(String(invalid_commit["state"]["initial_action"])).is_equal("")
	assert_bool(invalid_commit["checkpoint"].is_empty()).is_true()


func test_reselection_replaces_pending_action_before_commit() -> void:
	var action_labels := _load_action_labels()
	var first := JudgmentSystem.simulate_preselect_action(
		_judgment_state(),
		&"obey_stop",
		action_labels
	)
	var second := JudgmentSystem.simulate_preselect_action(
		first["state"],
		&"cross_carefully",
		action_labels
	)

	assert_bool(first["result"]["accepted"]).is_true()
	assert_bool(second["result"]["accepted"]).is_true()
	assert_str(String(second["state"]["pending_action"])).is_equal(
		"cross_carefully"
	)
	assert_str(String(second["state"]["initial_action"])).is_equal("")


func test_duplicate_commit_and_post_commit_preselection_are_immutable() -> void:
	var action_labels := _load_action_labels()
	var preselected := JudgmentSystem.simulate_preselect_action(
		_judgment_state(),
		&"defer_judgment",
		action_labels
	)
	var committed := JudgmentSystem.simulate_commit_initial_action(
		preselected["state"],
		action_labels
	)
	var overwrite := JudgmentSystem.simulate_preselect_action(
		committed["state"],
		&"obey_stop",
		action_labels
	)
	var duplicate := JudgmentSystem.simulate_commit_initial_action(
		committed["state"],
		action_labels
	)

	assert_str(String(overwrite["result"]["code"])).is_equal(
		"initial_action_already_committed"
	)
	assert_str(String(duplicate["result"]["code"])).is_equal(
		"initial_action_already_committed"
	)
	assert_str(String(overwrite["state"]["initial_action"])).is_equal(
		"defer_judgment"
	)
	assert_str(String(duplicate["state"]["initial_action"])).is_equal(
		"defer_judgment"
	)
	assert_bool(overwrite["checkpoint"].is_empty()).is_true()
	assert_bool(duplicate["checkpoint"].is_empty()).is_true()


func test_all_nine_final_judgment_combinations_commit_deterministically() -> void:
	var action_labels := _load_action_labels()
	var action_ids := _valid_action_ids(action_labels)
	assert_bool(JudgmentSystem.make_commit_final_action() == {
		"kind": &"judgment_intent",
		"type": &"commit_final_action",
		"payload": {},
	}).is_true()

	for initial_action in action_ids:
		for final_action in action_ids:
			var preselected := JudgmentSystem.simulate_preselect_action(
				_final_judgment_state(initial_action),
				final_action,
				action_labels
			)
			var committed := JudgmentSystem.simulate_commit_final_action(
				preselected["state"],
				action_labels
			)
			var state: Dictionary = committed["state"]

			assert_bool(preselected["result"]["accepted"]).is_true()
			assert_bool(committed["result"]["accepted"]).is_true()
			assert_str(String(state["initial_action"])).is_equal(
				String(initial_action)
			)
			assert_str(String(state["final_action"])).is_equal(
				String(final_action)
			)
			assert_str(String(state["pending_action"])).is_equal("")
			assert_str(String(state["method_id"])).is_equal("wenxi")
			assert_bool(committed["checkpoint"] == (
				JourneyFlowSystem.make_checkpoint(
					JourneyFlowSystem.CHECKPOINT_FINAL_JUDGMENT_COMMITTED,
					{"scene_id": JourneyFlowSystem.SCENE_SCAR_GATE}
				)
			)).is_true()


func test_final_judgment_requires_complete_context_and_freezes_after_commit() -> void:
	var action_labels := _load_action_labels()
	var invalid_states: Array[Dictionary] = []
	var missing_initial := _final_judgment_state(&"obey_stop")
	missing_initial["initial_action"] = &""
	invalid_states.append(missing_initial)
	var invalid_initial := _final_judgment_state(&"obey_stop")
	invalid_initial["initial_action"] = &"not_authored"
	invalid_states.append(invalid_initial)
	var missing_method := _final_judgment_state(&"obey_stop")
	missing_method["method_id"] = &""
	invalid_states.append(missing_method)
	var wrong_record_scene := _final_judgment_state(&"obey_stop")
	wrong_record_scene["record_scene_id"] = &"other_scene"
	invalid_states.append(wrong_record_scene)

	for state in invalid_states:
		var rejected := JudgmentSystem.simulate_preselect_action(
			state,
			&"cross_carefully",
			action_labels
		)
		assert_str(String(rejected["result"]["code"])).is_equal(
			"invalid_session_state"
		)
		assert_bool(rejected["state"] == state).is_true()

	var selected := JudgmentSystem.simulate_preselect_action(
		_final_judgment_state(&"obey_stop"),
		&"defer_judgment",
		action_labels
	)
	var committed := JudgmentSystem.simulate_commit_final_action(
		selected["state"],
		action_labels
	)
	var reselected := JudgmentSystem.simulate_preselect_action(
		committed["state"],
		&"cross_carefully",
		action_labels
	)
	var duplicate := JudgmentSystem.simulate_commit_final_action(
		committed["state"],
		action_labels
	)
	for rejected in [reselected, duplicate]:
		assert_str(String(rejected["result"]["code"])).is_equal(
			"final_action_already_committed"
		)
		assert_str(String(rejected["state"]["final_action"])).is_equal(
			"defer_judgment"
		)
		assert_bool(rejected["checkpoint"].is_empty()).is_true()


func test_runtime_final_commit_preserves_foreign_order_and_phase() -> void:
	var fixture := _judgment_fixture()
	var world := fixture["world"] as World
	var system := fixture["system"] as JudgmentSystem
	var session := fixture["session"] as JourneySession
	var phase := session.get_component(C_JourneyPhase) as C_JourneyPhase
	var judgment := session.get_component(C_JudgmentRecord) as C_JudgmentRecord
	var queue := session.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	phase.phase_id = JourneyFlowSystem.PHASE_SCAR_GATE_FINAL
	judgment.scene_id = JourneyFlowSystem.SCENE_SCAR_GATE
	judgment.initial_action = &"obey_stop"
	judgment.method_id = &"wenxi"
	var foreign := MethodLensSystem.make_reveal_perspective()
	queue.items.append(foreign)
	queue.items.append(JudgmentSystem.make_preselect_action(&"cross_carefully"))
	queue.items.append(JudgmentSystem.make_commit_final_action())

	world.process(0.0, JudgmentSystem.LOGIC_GROUP)

	assert_int(system.get_last_results().size()).is_equal(2)
	assert_str(String(phase.phase_id)).is_equal("scar_gate_final")
	assert_str(String(judgment.initial_action)).is_equal("obey_stop")
	assert_str(String(judgment.final_action)).is_equal("cross_carefully")
	assert_str(String(judgment.pending_action)).is_equal("")
	assert_bool(queue.items == [
		foreign,
		JourneyFlowSystem.make_checkpoint(
			JourneyFlowSystem.CHECKPOINT_FINAL_JUDGMENT_COMMITTED,
			{"scene_id": JourneyFlowSystem.SCENE_SCAR_GATE}
		),
	]).is_true()


func test_make_and_simulate_use_method_commit_only_the_method_field() -> void:
	var event := JudgmentSystem.make_use_method(&"wenxi")
	assert_bool(event == {
		"kind": &"judgment_intent",
		"type": &"use_method",
		"payload": {"method_id": &"wenxi"},
	}).is_true()

	var before := _method_use_state(&"wenxi")
	var transition := JudgmentSystem.simulate_use_method(before, &"wenxi")
	var state: Dictionary = transition["state"]

	assert_bool(transition["result"]["accepted"]).is_true()
	assert_str(String(transition["result"]["method_id"])).is_equal("wenxi")
	assert_str(String(state["method_id"])).is_equal("wenxi")
	assert_str(String(state["initial_action"])).is_equal("obey_stop")
	assert_str(String(state["pending_action"])).is_equal("")
	assert_str(String(state["record_scene_id"])).is_equal("scar_gate")
	assert_bool(transition["checkpoint"].is_empty()).is_true()
	assert_str(String(before["method_id"])).is_equal("")


func test_use_method_rejects_invalid_states_without_mutation() -> void:
	var valid := _method_use_state(&"wenxi")
	var no_initial := valid.duplicate(true)
	no_initial["initial_action"] = &""
	var wrong_record_scene := valid.duplicate(true)
	wrong_record_scene["record_scene_id"] = &"other_scene"
	var no_held_method := valid.duplicate(true)
	no_held_method["method_ids"] = []
	var multiple_held_methods := valid.duplicate(true)
	multiple_held_methods["method_ids"] = [&"wenxi", &"yanhen"]
	var mismatched_held_method := valid.duplicate(true)
	mismatched_held_method["method_ids"] = [&"yanhen"]
	var eligibility_scene_mismatch := valid.duplicate(true)
	eligibility_scene_mismatch["eligibility_scene_id"] = &"other_scene"
	var ineligible := valid.duplicate(true)
	ineligible["eligible_method_ids"] = []
	var duplicate := valid.duplicate(true)
	duplicate["method_id"] = &"wenxi"
	var wrong_phase := valid.duplicate(true)
	wrong_phase["phase_id"] = JourneyFlowSystem.PHASE_METHOD_LENS
	var wrong_scene := valid.duplicate(true)
	wrong_scene["scene_id"] = &"other_scene"

	var cases: Array[Dictionary] = [
		{
			"state": valid,
			"event": JudgmentSystem.make_judgment_intent(
				JudgmentSystem.INTENT_USE_METHOD
			),
			"code": &"invalid_payload",
		},
		{
			"state": valid,
			"event": JudgmentSystem.make_judgment_intent(
				JudgmentSystem.INTENT_USE_METHOD,
				{"method_id": &"wenxi", "extra": true}
			),
			"code": &"invalid_payload",
		},
		{
			"state": valid,
			"event": JudgmentSystem.make_use_method(&""),
			"code": &"invalid_payload",
		},
		{
			"state": wrong_phase,
			"event": JudgmentSystem.make_use_method(&"wenxi"),
			"code": &"wrong_phase",
		},
		{
			"state": wrong_scene,
			"event": JudgmentSystem.make_use_method(&"wenxi"),
			"code": &"wrong_scene",
		},
		{
			"state": no_initial,
			"event": JudgmentSystem.make_use_method(&"wenxi"),
			"code": &"invalid_session_state",
		},
		{
			"state": wrong_record_scene,
			"event": JudgmentSystem.make_use_method(&"wenxi"),
			"code": &"invalid_session_state",
		},
		{
			"state": no_held_method,
			"event": JudgmentSystem.make_use_method(&"wenxi"),
			"code": &"method_not_held",
		},
		{
			"state": multiple_held_methods,
			"event": JudgmentSystem.make_use_method(&"wenxi"),
			"code": &"method_not_held",
		},
		{
			"state": mismatched_held_method,
			"event": JudgmentSystem.make_use_method(&"wenxi"),
			"code": &"method_not_held",
		},
		{
			"state": eligibility_scene_mismatch,
			"event": JudgmentSystem.make_use_method(&"wenxi"),
			"code": &"eligibility_scene_mismatch",
		},
		{
			"state": ineligible,
			"event": JudgmentSystem.make_use_method(&"wenxi"),
			"code": &"method_not_eligible",
		},
		{
			"state": duplicate,
			"event": JudgmentSystem.make_use_method(&"wenxi"),
			"code": &"method_already_used",
		},
	]

	for case in cases:
		var state_before: Dictionary = case["state"].duplicate(true)
		var transition := JudgmentSystem.simulate_event(
			case["state"],
			case["event"],
			{}
		)
		assert_bool(transition["result"]["accepted"]).is_false()
		assert_str(String(transition["result"]["code"])).is_equal(
			String(case["code"])
		)
		assert_bool(transition["state"] == state_before).is_true()
		assert_bool(transition["checkpoint"].is_empty()).is_true()


func test_runtime_use_method_consumes_only_judgment_intent_and_preserves_actions() -> void:
	var fixture := _judgment_fixture()
	var world := fixture["world"] as World
	var system := fixture["system"] as JudgmentSystem
	var session := fixture["session"] as JourneySession
	_configure_runtime_method_use(session, &"wenxi")
	var queue := session.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	var foreign_event := MethodLensSystem.make_reveal_perspective()
	queue.items.append(foreign_event)
	queue.items.append(JudgmentSystem.make_use_method(&"wenxi"))

	world.process(0.0, JudgmentSystem.LOGIC_GROUP)
	var judgment := session.get_component(C_JudgmentRecord) as C_JudgmentRecord
	var results := system.get_last_results()

	assert_int(results.size()).is_equal(1)
	assert_bool(results[0]["accepted"]).is_true()
	assert_str(String(results[0]["event_type"])).is_equal("use_method")
	assert_str(String(judgment.method_id)).is_equal("wenxi")
	assert_str(String(judgment.initial_action)).is_equal("obey_stop")
	assert_str(String(judgment.final_action)).is_equal("defer_judgment")
	assert_bool(queue.items == [foreign_event]).is_true()


func test_preselection_rejects_wrong_phase_and_wrong_scene() -> void:
	var action_labels := _load_action_labels()
	var wrong_phase := JudgmentSystem.simulate_preselect_action(
		_judgment_state(JourneyFlowSystem.PHASE_MAP),
		&"obey_stop",
		action_labels
	)
	var wrong_scene := JudgmentSystem.simulate_preselect_action(
		_judgment_state(JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL, &"other_scene"),
		&"obey_stop",
		action_labels
	)

	assert_str(String(wrong_phase["result"]["code"])).is_equal("wrong_phase")
	assert_str(String(wrong_scene["result"]["code"])).is_equal("wrong_scene")
	assert_str(String(wrong_phase["state"]["pending_action"])).is_equal("")
	assert_str(String(wrong_scene["state"]["pending_action"])).is_equal("")


func test_real_world_processing_matches_pure_reducer_and_never_writes_phase() -> void:
	var action_labels := _load_action_labels()
	var pure_preselection := JudgmentSystem.simulate_preselect_action(
		_judgment_state(),
		&"cross_carefully",
		action_labels
	)
	var pure_commit := JudgmentSystem.simulate_commit_initial_action(
		pure_preselection["state"],
		action_labels
	)
	var fixture := _judgment_fixture()
	var world := fixture["world"] as World
	var system := fixture["system"] as JudgmentSystem
	var session := fixture["session"] as JourneySession
	var queue := session.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	queue.items.append(JudgmentSystem.make_preselect_action(&"cross_carefully"))
	queue.items.append(JudgmentSystem.make_commit_initial_action())

	world.process(0.0, JudgmentSystem.LOGIC_GROUP)
	var phase := session.get_component(C_JourneyPhase) as C_JourneyPhase
	var judgment := session.get_component(C_JudgmentRecord) as C_JudgmentRecord
	var results := system.get_last_results()

	assert_int(results.size()).is_equal(2)
	assert_str(String(results[0]["code"])).is_equal(
		String(pure_preselection["result"]["code"])
	)
	assert_str(String(results[1]["code"])).is_equal(
		String(pure_commit["result"]["code"])
	)
	assert_str(String(phase.phase_id)).is_equal("scar_gate_initial")
	assert_str(String(judgment.scene_id)).is_equal("scar_gate")
	assert_str(String(judgment.pending_action)).is_equal("")
	assert_str(String(judgment.initial_action)).is_equal("cross_carefully")
	assert_int(queue.items.size()).is_equal(1)
	assert_str(String(queue.items[0]["type"])).is_equal(
		"initial_judgment_committed"
	)


func test_checkpoint_handoff_advances_only_on_next_normal_logic_step() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	_advance_game_world_to_initial(game_world)
	game_world.enqueue_judgment_intent(
		JudgmentSystem.INTENT_PRESELECT_ACTION,
		{"action_id": &"obey_stop"}
	)
	game_world.enqueue_judgment_intent(JudgmentSystem.INTENT_COMMIT_INITIAL_ACTION)

	var first_results := game_world.process_logic()
	var after_commit := game_world.get_session_snapshot()
	var second_results := game_world.process_logic()
	var after_checkpoint := game_world.get_session_snapshot()

	assert_int(first_results.size()).is_equal(2)
	assert_str(String(first_results[0]["event_type"])).is_equal("preselect_action")
	assert_str(String(first_results[1]["event_type"])).is_equal(
		"commit_initial_action"
	)
	assert_str(String(after_commit["phase_id"])).is_equal("scar_gate_initial")
	assert_str(String(after_commit["initial_action"])).is_equal("obey_stop")
	assert_int(after_commit["queued_intents"].size()).is_equal(1)
	assert_str(String(after_commit["queued_intents"][0]["type"])).is_equal(
		"initial_judgment_committed"
	)
	assert_int(second_results.size()).is_equal(1)
	assert_str(String(second_results[0]["event_type"])).is_equal(
		"initial_judgment_committed"
	)
	assert_str(String(after_checkpoint["phase_id"])).is_equal("method_lens")
	assert_int(after_checkpoint["queued_intents"].size()).is_equal(0)


func test_game_world_initial_judgment_helper_uses_both_real_systems() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	_advance_game_world_to_initial(game_world)
	var systems: Array = game_world.get_world().systems_by_group[GameWorld.LOGIC_GROUP]
	var simulation := game_world.simulate_initial_judgment(&"defer_judgment")
	var pending_snapshot: Dictionary = simulation["checkpoint_pending_snapshot"]
	var snapshot: Dictionary = simulation["snapshot"]

	assert_int(systems.size()).is_equal(6)
	assert_bool(systems[0] == game_world.get_flow_system()).is_true()
	assert_bool(systems[1] == game_world.get_judgment_system()).is_true()
	assert_bool(systems[2] == game_world.get_method_lens_system()).is_true()
	assert_bool(systems[3] == game_world.get_route_outcome_system()).is_true()
	assert_bool(systems[4] == game_world.get_route_ink_system()).is_true()
	assert_bool(systems[5] == game_world.get_travel_note_system()).is_true()
	assert_bool(simulation["accepted"]).is_true()
	assert_int(simulation["results"].size()).is_equal(3)
	assert_str(String(pending_snapshot["phase_id"])).is_equal("scar_gate_initial")
	assert_int(pending_snapshot["queued_intents"].size()).is_equal(1)
	assert_str(String(snapshot["phase_id"])).is_equal("method_lens")
	assert_str(String(snapshot["judgment_scene_id"])).is_equal("scar_gate")
	assert_str(String(snapshot["initial_action"])).is_equal("defer_judgment")


func test_unknown_judgment_type_is_consumed_once_and_foreign_order_is_preserved() -> void:
	var fixture := _judgment_fixture()
	var world := fixture["world"] as World
	var system := fixture["system"] as JudgmentSystem
	var session := fixture["session"] as JourneySession
	var queue := session.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	var flow_event := {
		"kind": JourneyFlowSystem.EVENT_KIND_UI_INTENT,
		"type": &"future_flow_intent",
		"payload": {"steps": [1, 2]},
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
	queue.items.append(flow_event)
	queue.items.append(JudgmentSystem.make_judgment_intent(&"unknown_judgment"))
	queue.items.append(lens_event)
	queue.items.append(other_event)
	var expected: Array[Dictionary] = [
		flow_event.duplicate(true),
		lens_event.duplicate(true),
		other_event.duplicate(true),
	]

	world.process(0.0, JudgmentSystem.LOGIC_GROUP)
	var first_results := system.get_last_results()
	assert_int(first_results.size()).is_equal(1)
	assert_str(String(first_results[0]["code"])).is_equal(
		"unknown_judgment_intent"
	)
	assert_bool(queue.items == expected).is_true()

	flow_event["payload"]["steps"].append(3)
	lens_event["payload"]["method_id"] = &"changed"
	other_event["payload"]["nested"]["kept"] = false
	assert_int(queue.items[0]["payload"]["steps"].size()).is_equal(2)
	assert_str(String(queue.items[1]["payload"]["method_id"])).is_equal("wenxi")
	assert_bool(queue.items[2]["payload"]["nested"]["kept"]).is_true()

	world.process(0.0, JudgmentSystem.LOGIC_GROUP)
	assert_int(system.get_last_results().size()).is_equal(0)
	assert_bool(queue.items == expected).is_true()


func _judgment_state(
	phase_id: StringName = JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL,
	scene_id: StringName = JourneyFlowSystem.SCENE_SCAR_GATE
) -> Dictionary:
	return JudgmentSystem.create_simulation_state(phase_id, scene_id)


func _method_use_state(method_id: StringName) -> Dictionary:
	var held_method_ids: Array[StringName] = [method_id]
	var eligible_method_ids: Array[StringName] = [method_id]
	return JudgmentSystem.create_simulation_state(
		JourneyFlowSystem.PHASE_SCAR_GATE_FINAL,
		JourneyFlowSystem.SCENE_SCAR_GATE,
		JourneyFlowSystem.SCENE_SCAR_GATE,
		&"",
		&"obey_stop",
		&"",
		held_method_ids,
		JourneyFlowSystem.SCENE_SCAR_GATE,
		eligible_method_ids
	)


func _final_judgment_state(
	initial_action: StringName,
	pending_action: StringName = &"",
	final_action: StringName = &""
) -> Dictionary:
	var held_method_ids: Array[StringName] = [&"wenxi"]
	var eligible_method_ids: Array[StringName] = [&"wenxi"]
	return JudgmentSystem.create_simulation_state(
		JourneyFlowSystem.PHASE_SCAR_GATE_FINAL,
		JourneyFlowSystem.SCENE_SCAR_GATE,
		JourneyFlowSystem.SCENE_SCAR_GATE,
		pending_action,
		initial_action,
		&"wenxi",
		held_method_ids,
		JourneyFlowSystem.SCENE_SCAR_GATE,
		eligible_method_ids,
		final_action
	)


func _configure_runtime_method_use(
	session: JourneySession,
	method_id: StringName
) -> void:
	var phase := session.get_component(C_JourneyPhase) as C_JourneyPhase
	var scene := session.get_component(C_SceneProgress) as C_SceneProgress
	var judgment := session.get_component(C_JudgmentRecord) as C_JudgmentRecord
	var inventory := session.get_component(C_MethodInventory) as C_MethodInventory
	var eligibility := session.get_component(C_EligibilityState) as C_EligibilityState
	phase.phase_id = JourneyFlowSystem.PHASE_SCAR_GATE_FINAL
	scene.scene_id = JourneyFlowSystem.SCENE_SCAR_GATE
	judgment.scene_id = JourneyFlowSystem.SCENE_SCAR_GATE
	judgment.initial_action = &"obey_stop"
	judgment.final_action = &"defer_judgment"
	inventory.method_ids.clear()
	inventory.method_ids.append(method_id)
	eligibility.scene_id = JourneyFlowSystem.SCENE_SCAR_GATE
	eligibility.eligible_method_ids.clear()
	eligibility.eligible_method_ids.append(method_id)


func _load_action_labels() -> Dictionary:
	var repository := ContentRepository.new()
	assert_bool(repository.load_all()).override_failure_message(
		"\n".join(repository.get_errors())
	).is_true()
	var scene := repository.get_scene_requirement(JourneyFlowSystem.SCENE_SCAR_GATE)
	assert_object(scene).is_not_null()
	return scene.action_labels.duplicate(true)


func _valid_action_ids(action_labels: Dictionary) -> Array[StringName]:
	var result: Array[StringName] = []
	for action_id in action_labels.keys():
		result.append(StringName(action_id))
	result.sort()
	return result


func _judgment_fixture() -> Dictionary:
	var world := auto_free(World.new()) as World
	world.name = "JudgmentTestWorld"
	world.entity_nodes_root = NodePath(".")
	world.system_nodes_root = NodePath(".")
	add_child(world)
	ECS.set("world", world)

	var system := JudgmentSystem.new()
	system.name = "JudgmentSystem"
	system.group = JudgmentSystem.LOGIC_GROUP
	world.add_system(system, true)
	world.finalize_system_setup()

	var session := JourneySession.new()
	session.name = "JourneySession"
	session.id = "judgment_test_session"
	world.add_entity(session)
	var phase := session.get_component(C_JourneyPhase) as C_JourneyPhase
	var scene := session.get_component(C_SceneProgress) as C_SceneProgress
	phase.phase_id = JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL
	scene.scene_id = JourneyFlowSystem.SCENE_SCAR_GATE
	return {
		"world": world,
		"system": system,
		"session": session,
	}


func _advance_game_world_to_initial(game_world: GameWorld) -> void:
	var results: Array[Dictionary] = [
		game_world.simulate_start_journey(),
		game_world.simulate_advance_prologue(),
		game_world.simulate_advance_prologue(),
		game_world.simulate_commit_route(&"azen"),
		game_world.simulate_guide_encounter_completed(),
		game_world.simulate_guide_reward_completed(),
		game_world.simulate_route_travel_completed(),
	]
	for result in results:
		assert_bool(result["accepted"]).is_true()
	assert_str(String(game_world.get_session_snapshot()["phase_id"])).is_equal(
		"scar_gate_initial"
	)
