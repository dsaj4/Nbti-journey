extends GdUnitTestSuite


func after_test() -> void:
	if ECS.world != null:
		ECS.set("world", null)


func test_pure_materialization_uses_exact_repository_content_for_both_routes() -> void:
	var repository := _repository()
	var combinations: Array[Array] = [
		[&"obey_stop", &"obey_stop"],
		[&"obey_stop", &"cross_carefully"],
		[&"defer_judgment", &"obey_stop"],
	]
	for guide_id in [&"azen", &"liqing"]:
		for combination in combinations:
			var state := _complete_state(
				repository,
				guide_id,
				combination[0],
				combination[1]
			)
			var materialized := TravelNoteSystem.simulate_materialize(
				state,
				repository
			)
			var expected := _expected_fields(state, repository)
			assert_bool(materialized["fields"] == expected).is_true()


func test_decision_summary_and_safety_statement_are_exact_and_neutral() -> void:
	var repository := _repository()
	var scene := repository.get_scene_requirement(&"scar_gate")
	var keep_state := _complete_state(
		repository,
		&"azen",
		&"cross_carefully",
		&"cross_carefully"
	)
	var changed_state := _complete_state(
		repository,
		&"liqing",
		&"obey_stop",
		&"defer_judgment"
	)
	var keep_fields: Dictionary = TravelNoteSystem.simulate_materialize(
		keep_state,
		repository
	)["fields"]
	var changed_fields: Dictionary = TravelNoteSystem.simulate_materialize(
		changed_state,
		repository
	)["fields"]
	assert_str(keep_fields["decision_summary"]).is_equal(
		"看过这一视角后，你仍选择“%s”。" % (
			scene.action_labels[&"cross_carefully"]
		)
	)
	assert_str(changed_fields["decision_summary"]).is_equal(
		"看过这一视角后，你从“%s”调整为“%s”。" % [
			scene.action_labels[&"obey_stop"],
			scene.action_labels[&"defer_judgment"],
		]
	)
	assert_str(changed_fields["safety_statement"]).is_equal(
		"本结果只描述本次虚构旅途，不是诊断、评价或现实建议。"
	)


func test_unchosen_guide_resolves_by_authoritative_id_with_extra_method() -> void:
	var repository := _repository_with_unrelated_method()
	var state := _complete_state(
		repository,
		&"azen",
		&"obey_stop",
		&"cross_carefully"
	)
	var fields: Dictionary = TravelNoteSystem.simulate_materialize(
		state,
		repository
	)["fields"]
	var expected_unchosen := _guide_name(repository, &"liqing")
	assert_str(String(fields["unchosen_guide_id"])).is_equal("liqing")
	assert_str(fields["unchosen_guide"]).is_equal(expected_unchosen)
	assert_str(fields["unchosen_guide"]).is_not_equal("旁行者")


func test_materialization_is_deterministic_idempotent_and_defensive() -> void:
	var repository := _repository()
	var state := _complete_state(
		repository,
		&"azen",
		&"obey_stop",
		&"defer_judgment"
	)
	state["fields"] = {"stale": {"nested": true}}
	var original := state.duplicate(true)
	var first := TravelNoteSystem.simulate_materialize(state, repository)
	var second := TravelNoteSystem.simulate_materialize(first, repository)
	assert_bool(state == original).is_true()
	assert_bool(first == second).is_true()
	first["fields"]["location"] = "changed"
	var fresh := TravelNoteSystem.simulate_materialize(state, repository)
	assert_str(fresh["fields"]["location"]).is_equal(
		repository.get_scene_requirement(&"scar_gate").title
	)


func test_partial_mismatched_and_outside_phase_states_clear_stale_fields() -> void:
	var repository := _repository()
	var valid := _complete_state(
		repository,
		&"azen",
		&"obey_stop",
		&"cross_carefully"
	)
	var invalid_states: Array[Dictionary] = []
	invalid_states.append(_changed(valid, "phase_id", &"route_outcome"))
	invalid_states.append(_changed(valid, "guide_id", &"liqing"))
	invalid_states.append(_changed(valid, "route_id", &""))
	invalid_states.append(_changed(valid, "unchosen_guide_id", &"azen"))
	invalid_states.append(_changed(valid, "method_ids", []))
	invalid_states.append(_changed(valid, "method_ids", [&"wenxi", &"yanhen"]))
	invalid_states.append(_changed(valid, "used_method_id", &"yanhen"))
	invalid_states.append(_changed(valid, "eligibility_scene_id", &"other"))
	invalid_states.append(_changed(valid, "eligible_method_ids", [&"yanhen"]))
	invalid_states.append(_changed(valid, "reason_copy_keys", {
		&"wenxi": &"wrong.reason",
	}))
	invalid_states.append(_changed(valid, "judgment_scene_id", &"other"))
	invalid_states.append(_changed(valid, "initial_action", &"not_authored"))
	invalid_states.append(_changed(valid, "final_action", &"not_authored"))
	invalid_states.append(_changed(valid, "route_outcome_action", &"obey_stop"))
	invalid_states.append(_changed(valid, "route_mark_key", &"route_mark.obey_stop"))
	for invalid in invalid_states:
		invalid["fields"] = {"stale": true}
		var result := TravelNoteSystem.simulate_materialize(invalid, repository)
		assert_int(result["fields"].size()).is_equal(0)


func test_real_system_materializes_without_consuming_foreign_queue_entries() -> void:
	var fixture := _system_fixture()
	var world := fixture["world"] as World
	var system := fixture["system"] as TravelNoteSystem
	var session := fixture["session"] as JourneySession
	var repository := _repository()
	var state := _complete_state(
		repository,
		&"liqing",
		&"defer_judgment",
		&"cross_carefully"
	)
	_apply_state_to_session(session, state)
	var queue := session.get_component(C_JourneyIntentQueue) as C_JourneyIntentQueue
	var foreign := JudgmentSystem.make_preselect_action(&"obey_stop")
	queue.items.append(foreign)

	world.process(0.0, TravelNoteSystem.LOGIC_GROUP)

	var note := session.get_component(C_TravelNoteSnapshot) as C_TravelNoteSnapshot
	assert_bool(note.fields == _expected_fields(state, repository)).is_true()
	assert_bool(queue.items == [foreign]).is_true()
	var defensive := system.get_last_fields()
	defensive["location"] = "changed"
	assert_str(system.get_last_fields()["location"]).is_equal(
		repository.get_scene_requirement(&"scar_gate").title
	)
	var phase := session.get_component(C_JourneyPhase) as C_JourneyPhase
	phase.phase_id = JourneyFlowSystem.PHASE_TITLE
	world.process(0.0, TravelNoteSystem.LOGIC_GROUP)
	assert_int(note.fields.size()).is_equal(0)


func test_game_world_materializes_immediately_and_returns_defensive_fields() -> void:
	var repository := _repository()
	for combination in [
		[&"azen", &"obey_stop", &"obey_stop"],
		[&"azen", &"defer_judgment", &"cross_carefully"],
		[&"liqing", &"cross_carefully", &"cross_carefully"],
		[&"liqing", &"obey_stop", &"defer_judgment"],
	]:
		var game_world := auto_free(GameWorld.new()) as GameWorld
		add_child(game_world)
		var simulation := game_world.simulate_complete_route(
			combination[0],
			combination[1],
			combination[2]
		)
		var snapshot: Dictionary = simulation["snapshot"]
		var expected_state := _complete_state(
			repository,
			combination[0],
			combination[1],
			combination[2]
		)
		assert_bool(simulation["accepted"]).is_true()
		assert_str(String(snapshot["phase_id"])).is_equal("travel_note")
		assert_bool(
			snapshot["travel_note_fields"]
			== _expected_fields(expected_state, repository)
		).is_true()
		var fields := game_world.get_travel_note_fields()
		fields["location"] = "changed"
		snapshot["travel_note_fields"]["guide"] = "changed"
		var fresh: Dictionary = game_world.get_session_snapshot()[
			"travel_note_fields"
		]
		assert_str(fresh["location"]).is_equal(
			repository.get_scene_requirement(&"scar_gate").title
		)
		assert_str(fresh["guide"]).is_equal(
			_expected_fields(expected_state, repository)["guide"]
		)


func test_reset_clears_note_and_real_dag_orders_system_last() -> void:
	for restart in [true, false]:
		var game_world := auto_free(GameWorld.new()) as GameWorld
		add_child(game_world)
		assert_bool(
			game_world.simulate_complete_route(&"azen")["accepted"]
		).is_true()
		assert_bool(game_world.get_travel_note_fields().is_empty()).is_false()
		var reset_result := (
			game_world.simulate_restart()
			if restart
			else game_world.simulate_return_title()
		)
		assert_bool(reset_result["accepted"]).is_true()
		assert_int(game_world.get_travel_note_fields().size()).is_equal(0)
		assert_str(String(game_world.get_session_snapshot()["phase_id"])).is_equal(
			"prologue_1" if restart else "title"
		)
		var systems: Array = game_world.get_world().systems_by_group[
			GameWorld.LOGIC_GROUP
		]
		assert_int(systems.size()).is_equal(6)
		assert_bool(systems.back() == game_world.get_travel_note_system()).is_true()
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


func test_source_has_pure_ownership_and_no_hardcoded_guide_map() -> void:
	var source := FileAccess.get_file_as_string(
		"res://scripts/systems/travel_note_system.gd"
	)
	for prohibited in [
		"C_JourneyIntentQueue",
		"queue.items",
		"GameWorld",
		"ROUTE_BUNDLES",
		"&\"azen\"",
		"&\"liqing\"",
		"random",
		"score",
		"correctness",
		"personality",
		"win",
		"loss",
	]:
		assert_bool(source.contains(prohibited)).is_false()
	assert_bool(source.contains("note.fields =")).is_true()


func _complete_state(
	repository: ContentRepository,
	guide_id: StringName,
	initial_action: StringName,
	final_action: StringName
) -> Dictionary:
	var bundle := JourneyFlowSystem.route_bundle_for_guide(guide_id)
	var method_id := StringName(bundle["method_id"])
	var copy := repository.find_method_scene_copy(
		method_id,
		JourneyFlowSystem.SCENE_SCAR_GATE
	)
	return TravelNoteSystem.create_simulation_state({
		"phase_id": JourneyFlowSystem.PHASE_TRAVEL_NOTE,
		"guide_id": guide_id,
		"route_id": bundle["route_id"],
		"unchosen_guide_id": bundle["unchosen_guide_id"],
		"method_ids": [method_id],
		"eligibility_scene_id": JourneyFlowSystem.SCENE_SCAR_GATE,
		"eligible_method_ids": [method_id],
		"reason_copy_keys": {method_id: copy.reason_key},
		"judgment_scene_id": JourneyFlowSystem.SCENE_SCAR_GATE,
		"initial_action": initial_action,
		"used_method_id": method_id,
		"final_action": final_action,
		"route_outcome_action": final_action,
		"route_mark_key": RouteOutcomeSystem.route_mark_for_final_action(
			final_action
		),
	})


func _expected_fields(
	state: Dictionary,
	repository: ContentRepository
) -> Dictionary:
	var scene := repository.get_scene_requirement(&"scar_gate")
	var method_id := StringName(state["used_method_id"])
	var method := repository.get_method_definition(method_id)
	var copy := repository.find_method_scene_copy(method_id, &"scar_gate")
	var initial_id := StringName(state["initial_action"])
	var final_id := StringName(state["final_action"])
	var initial_label: String = scene.action_labels[initial_id]
	var final_label: String = scene.action_labels[final_id]
	var summary := (
		"看过这一视角后，你仍选择“%s”。" % final_label
		if initial_id == final_id
		else "看过这一视角后，你从“%s”调整为“%s”。" % [
			initial_label,
			final_label,
		]
	)
	return {
		"scene_id": &"scar_gate",
		"location": scene.title,
		"guide_id": state["guide_id"],
		"guide": method.guide_name,
		"route_id": state["route_id"],
		"method_id": method_id,
		"method": method.title,
		"match_reason": copy.reason,
		"initial_action_id": initial_id,
		"initial_action": initial_label,
		"observation": copy.observation,
		"final_action_id": final_id,
		"final_action": final_label,
		"decision_summary": summary,
		"unchosen_guide_id": state["unchosen_guide_id"],
		"unchosen_guide": _guide_name(
			repository,
			StringName(state["unchosen_guide_id"])
		),
		"route_mark_key": state["route_mark_key"],
		"safety_statement": "本结果只描述本次虚构旅途，不是诊断、评价或现实建议。",
	}


func _repository() -> ContentRepository:
	var repository := ContentRepository.new()
	assert_bool(repository.load_all()).override_failure_message(
		"\n".join(repository.get_errors())
	).is_true()
	return repository


func _repository_with_unrelated_method() -> ContentRepository:
	var methods_document: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(ContentRepository.METHODS_PATH)
	)
	methods_document["methods"].append({
		"method_id": "pangzheng",
		"title_key": "method.pangzheng.title",
		"title": "旁证",
		"guide_id": "far_guide",
		"guide_name_key": "guide.far_guide.name",
		"guide_name": "旁行者",
		"prompt_key": "method.pangzheng.prompt",
		"prompt": "测试提示",
		"blind_spot_key": "method.pangzheng.blind_spot",
		"blind_spot": "测试边界",
		"capabilities": ["compare_action_cost", "identify_cost_bearer"],
	})
	var repository := ContentRepository.new()
	assert_bool(repository.simulate_load_from_json(
		JSON.stringify(methods_document),
		FileAccess.get_file_as_string(ContentRepository.SCENES_PATH),
		FileAccess.get_file_as_string(ContentRepository.METHOD_SCENE_COPY_PATH)
	)).override_failure_message("\n".join(repository.get_errors())).is_true()
	return repository


func _guide_name(repository: ContentRepository, guide_id: StringName) -> String:
	for method in repository.get_method_definitions():
		if method.guide_id == guide_id:
			return method.guide_name
	return ""


func _changed(source: Dictionary, key: String, value: Variant) -> Dictionary:
	var result := source.duplicate(true)
	result[key] = value
	return result


func _system_fixture() -> Dictionary:
	var world := auto_free(World.new()) as World
	world.name = "TravelNoteTestWorld"
	world.entity_nodes_root = NodePath(".")
	world.system_nodes_root = NodePath(".")
	add_child(world)
	ECS.set("world", world)
	var system := TravelNoteSystem.new()
	system.name = "TravelNoteSystem"
	system.group = TravelNoteSystem.LOGIC_GROUP
	world.add_system(system, true)
	world.finalize_system_setup()
	var session := JourneySession.new()
	session.name = "JourneySession"
	session.id = "travel_note_test_session"
	world.add_entity(session)
	return {
		"world": world,
		"system": system,
		"session": session,
	}


func _apply_state_to_session(session: JourneySession, state: Dictionary) -> void:
	var phase := session.get_component(C_JourneyPhase) as C_JourneyPhase
	var route := session.get_component(C_RouteChoice) as C_RouteChoice
	var inventory := session.get_component(C_MethodInventory) as C_MethodInventory
	var eligibility := session.get_component(C_EligibilityState) as C_EligibilityState
	var judgment := session.get_component(C_JudgmentRecord) as C_JudgmentRecord
	var outcome := session.get_component(C_RouteOutcome) as C_RouteOutcome
	var note := session.get_component(C_TravelNoteSnapshot) as C_TravelNoteSnapshot
	phase.phase_id = state["phase_id"]
	route.guide_id = state["guide_id"]
	route.route_id = state["route_id"]
	route.unchosen_guide_id = state["unchosen_guide_id"]
	inventory.method_ids.assign(state["method_ids"])
	eligibility.scene_id = state["eligibility_scene_id"]
	eligibility.eligible_method_ids.assign(state["eligible_method_ids"])
	eligibility.reason_copy_keys = state["reason_copy_keys"].duplicate(true)
	judgment.scene_id = state["judgment_scene_id"]
	judgment.initial_action = state["initial_action"]
	judgment.method_id = state["used_method_id"]
	judgment.final_action = state["final_action"]
	outcome.final_action = state["route_outcome_action"]
	outcome.route_mark_key = state["route_mark_key"]
	note.fields = {"stale": true}
