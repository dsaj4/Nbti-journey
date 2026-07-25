extends GdUnitTestSuite


func after_test() -> void:
	if ECS.world != null:
		ECS.set("world", null)


func test_exact_factories_and_final_action_route_marks_are_stable() -> void:
	assert_bool(RouteOutcomeSystem.make_complete_route_outcome() == {
		"kind": &"route_outcome_intent",
		"type": &"complete_route_outcome",
		"payload": {},
	}).is_true()
	assert_bool(RouteOutcomeSystem.ROUTE_MARK_KEYS == {
		&"obey_stop": &"route_mark.obey_stop",
		&"cross_carefully": &"route_mark.cross_carefully",
		&"defer_judgment": &"route_mark.defer_judgment",
	}).is_true()
	for final_action in RouteOutcomeSystem.ROUTE_MARK_KEYS:
		assert_str(String(
			RouteOutcomeSystem.route_mark_for_final_action(final_action)
		)).is_equal(String(RouteOutcomeSystem.ROUTE_MARK_KEYS[final_action]))
	assert_str(String(
		RouteOutcomeSystem.route_mark_for_final_action(&"not_authored")
	)).is_equal("")


func test_materialization_is_deterministic_idempotent_and_route_phase_only() -> void:
	for final_action in RouteOutcomeSystem.ROUTE_MARK_KEYS:
		var state := RouteOutcomeSystem.create_simulation_state(
			JourneyFlowSystem.PHASE_ROUTE_OUTCOME,
			final_action,
			&"stale",
			&"stale.mark"
		)
		var first := RouteOutcomeSystem.simulate_materialize(state)
		var second := RouteOutcomeSystem.simulate_materialize(first)
		assert_str(String(first["outcome_final_action"])).is_equal(
			String(final_action)
		)
		assert_str(String(first["route_mark_key"])).is_equal(
			String(RouteOutcomeSystem.ROUTE_MARK_KEYS[final_action])
		)
		assert_bool(second == first).is_true()

	var outside_phase := RouteOutcomeSystem.create_simulation_state(
		JourneyFlowSystem.PHASE_SCAR_GATE_FINAL,
		&"obey_stop",
		&"stale",
		&"stale.mark"
	)
	assert_bool(
		RouteOutcomeSystem.simulate_materialize(outside_phase) == outside_phase
	).is_true()


func test_invalid_final_action_cannot_leave_stale_route_outcome() -> void:
	var state := RouteOutcomeSystem.create_simulation_state(
		JourneyFlowSystem.PHASE_ROUTE_OUTCOME,
		&"not_authored",
		&"obey_stop",
		&"route_mark.obey_stop"
	)
	var materialized := RouteOutcomeSystem.simulate_materialize(state)
	assert_str(String(materialized["outcome_final_action"])).is_equal("")
	assert_str(String(materialized["route_mark_key"])).is_equal("")


func test_completion_requires_materialized_outcome_and_is_one_shot() -> void:
	var unready := RouteOutcomeSystem.create_simulation_state(
		JourneyFlowSystem.PHASE_ROUTE_OUTCOME,
		&"cross_carefully"
	)
	var rejected := RouteOutcomeSystem.simulate_complete_route_outcome(unready)
	assert_str(String(rejected["result"]["code"])).is_equal(
		"outcome_not_ready"
	)
	assert_bool(rejected["checkpoint"].is_empty()).is_true()

	var ready := RouteOutcomeSystem.simulate_materialize(unready)
	var accepted := RouteOutcomeSystem.simulate_complete_route_outcome(ready)
	assert_bool(accepted["result"]["accepted"]).is_true()
	assert_bool(accepted["checkpoint"] == JourneyFlowSystem.make_checkpoint(
		JourneyFlowSystem.CHECKPOINT_ROUTE_OUTCOME_COMPLETED,
		{"scene_id": JourneyFlowSystem.SCENE_SCAR_GATE}
	)).is_true()
	var duplicate := RouteOutcomeSystem.simulate_complete_route_outcome(
		accepted["state"]
	)
	assert_str(String(duplicate["result"]["code"])).is_equal(
		"completion_already_requested"
	)
	assert_bool(duplicate["checkpoint"].is_empty()).is_true()


func test_runtime_materializes_all_normal_final_actions() -> void:
	for final_action in RouteOutcomeSystem.ROUTE_MARK_KEYS:
		var fixture := _route_fixture()
		var world := fixture["world"] as World
		var session := fixture["session"] as JourneySession
		var judgment := session.get_component(C_JudgmentRecord) as C_JudgmentRecord
		var outcome := session.get_component(C_RouteOutcome) as C_RouteOutcome
		judgment.final_action = final_action

		world.process(0.0, RouteOutcomeSystem.LOGIC_GROUP)

		assert_str(String(outcome.final_action)).is_equal(String(final_action))
		assert_str(String(outcome.route_mark_key)).is_equal(
			String(RouteOutcomeSystem.ROUTE_MARK_KEYS[final_action])
		)


func test_runtime_consumes_only_owned_events_and_preserves_foreign_order() -> void:
	var fixture := _route_fixture()
	var world := fixture["world"] as World
	var system := fixture["system"] as RouteOutcomeSystem
	var session := fixture["session"] as JourneySession
	var judgment := session.get_component(C_JudgmentRecord) as C_JudgmentRecord
	var queue := session.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	judgment.final_action = &"defer_judgment"
	var first_foreign := JudgmentSystem.make_preselect_action(&"obey_stop")
	var second_foreign := MethodLensSystem.make_reveal_perspective()
	queue.items.append(first_foreign)
	queue.items.append(RouteOutcomeSystem.make_route_outcome_intent(&"unknown"))
	queue.items.append(RouteOutcomeSystem.make_complete_route_outcome())
	queue.items.append(RouteOutcomeSystem.make_complete_route_outcome())
	queue.items.append(second_foreign)

	world.process(0.0, RouteOutcomeSystem.LOGIC_GROUP)

	var results := system.get_last_results()
	assert_int(results.size()).is_equal(3)
	assert_str(String(results[0]["code"])).is_equal("unknown_outcome_intent")
	assert_bool(results[1]["accepted"]).is_true()
	assert_str(String(results[2]["code"])).is_equal(
		"completion_already_requested"
	)
	assert_bool(queue.items == [
		first_foreign,
		second_foreign,
		JourneyFlowSystem.make_checkpoint(
			JourneyFlowSystem.CHECKPOINT_ROUTE_OUTCOME_COMPLETED,
			{"scene_id": JourneyFlowSystem.SCENE_SCAR_GATE}
		),
	]).is_true()


func test_game_world_final_and_outcome_checkpoints_wait_one_logic_step() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	_advance_game_world_to_final(game_world, &"azen")

	var final_commit := game_world.simulate_final_judgment(&"cross_carefully")
	var final_pending: Dictionary = final_commit["checkpoint_pending_snapshot"]
	var outcome_ready: Dictionary = final_commit["snapshot"]
	assert_bool(final_commit["accepted"]).is_true()
	assert_str(String(final_pending["phase_id"])).is_equal("scar_gate_final")
	assert_str(String(final_pending["final_action"])).is_equal("cross_carefully")
	assert_str(String(final_pending["route_mark_key"])).is_equal("")
	assert_int(final_pending["queued_intents"].size()).is_equal(1)
	assert_str(String(final_pending["queued_intents"][0]["type"])).is_equal(
		"final_judgment_committed"
	)
	assert_str(String(outcome_ready["phase_id"])).is_equal("route_outcome")
	assert_str(String(outcome_ready["route_outcome_action"])).is_equal(
		"cross_carefully"
	)
	assert_str(String(outcome_ready["route_mark_key"])).is_equal(
		"route_mark.cross_carefully"
	)

	var completion := game_world.simulate_route_outcome_completed()
	var completion_pending: Dictionary = completion["checkpoint_pending_snapshot"]
	assert_bool(completion["accepted"]).is_true()
	assert_str(String(completion_pending["phase_id"])).is_equal("route_outcome")
	assert_str(String(completion_pending["route_mark_key"])).is_equal(
		"route_mark.cross_carefully"
	)
	assert_int(completion_pending["queued_intents"].size()).is_equal(1)
	assert_str(String(completion_pending["queued_intents"][0]["type"])).is_equal(
		"route_outcome_completed"
	)
	assert_str(String(completion["snapshot"]["phase_id"])).is_equal("travel_note")


func test_game_world_real_dag_completes_both_guides_for_every_final_action() -> void:
	for guide_id in [&"azen", &"liqing"]:
		for final_action in RouteOutcomeSystem.ROUTE_MARK_KEYS:
			var game_world := auto_free(GameWorld.new()) as GameWorld
			add_child(game_world)
			var simulation := game_world.simulate_complete_route(
				guide_id,
				&"obey_stop",
				final_action
			)
			var snapshot: Dictionary = simulation["snapshot"]
			assert_bool(simulation["accepted"]).is_true()
			assert_str(String(snapshot["phase_id"])).is_equal("travel_note")
			assert_str(String(snapshot["initial_action"])).is_equal("obey_stop")
			assert_str(String(snapshot["final_action"])).is_equal(
				String(final_action)
			)
			assert_str(String(snapshot["route_outcome_action"])).is_equal(
				String(final_action)
			)
			assert_str(String(snapshot["route_mark_key"])).is_equal(
				String(RouteOutcomeSystem.ROUTE_MARK_KEYS[final_action])
			)


func test_game_world_registers_route_outcome_then_route_ink_before_note() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	var systems: Array = game_world.get_world().systems_by_group[GameWorld.LOGIC_GROUP]
	assert_int(game_world.get_logic_system_count()).is_equal(6)
	assert_bool(systems == [
		game_world.get_flow_system(),
		game_world.get_judgment_system(),
		game_world.get_method_lens_system(),
		game_world.get_route_outcome_system(),
		game_world.get_route_ink_system(),
		game_world.get_travel_note_system(),
	]).is_true()
	assert_bool(
		game_world.get_route_outcome_system().deps()[System.Runs.After].has(
			MethodLensSystem
		)
	).is_true()
	assert_bool(
		game_world.get_route_ink_system().deps()[System.Runs.After].has(
			RouteOutcomeSystem
		)
	).is_true()
	assert_bool(
		game_world.get_route_ink_system().deps()[System.Runs.Before].has(
			TravelNoteSystem
		)
	).is_true()
	assert_bool(
		game_world.get_travel_note_system().deps()[System.Runs.After].has(
			RouteOutcomeSystem
		)
	).is_true()


func test_system_dependency_and_source_keep_routing_input_pure() -> void:
	var system := auto_free(RouteOutcomeSystem.new()) as RouteOutcomeSystem
	assert_bool(
		system.deps()[System.Runs.After].has(MethodLensSystem)
	).is_true()
	var source := FileAccess.get_file_as_string(
		"res://scripts/systems/route_outcome_system.gd"
	)
	for prohibited in [
		"initial_action",
		"method_id",
		"change_type",
		"score",
		"correctness",
		"diagnosis",
	]:
		assert_bool(source.contains(prohibited)).is_false()


func _route_fixture() -> Dictionary:
	var world := auto_free(World.new()) as World
	world.name = "RouteOutcomeTestWorld"
	world.entity_nodes_root = NodePath(".")
	world.system_nodes_root = NodePath(".")
	add_child(world)
	ECS.set("world", world)
	var system := RouteOutcomeSystem.new()
	system.name = "RouteOutcomeSystem"
	system.group = RouteOutcomeSystem.LOGIC_GROUP
	world.add_system(system, true)
	world.finalize_system_setup()
	var session := JourneySession.new()
	session.name = "JourneySession"
	session.id = "route_outcome_test_session"
	world.add_entity(session)
	var phase := session.get_component(C_JourneyPhase) as C_JourneyPhase
	phase.phase_id = JourneyFlowSystem.PHASE_ROUTE_OUTCOME
	return {
		"world": world,
		"system": system,
		"session": session,
	}


func _advance_game_world_to_final(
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
		game_world.simulate_initial_judgment_committed(&"obey_stop"),
		game_world.simulate_method_lens_completed(),
	]
	for result in results:
		assert_bool(result["accepted"]).is_true()
	assert_str(String(game_world.get_session_snapshot()["phase_id"])).is_equal(
		"scar_gate_final"
	)
