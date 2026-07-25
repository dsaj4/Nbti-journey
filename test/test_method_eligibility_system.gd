extends GdUnitTestSuite


func test_simulate_eligibility_wenxi_independently_opens_scar_gate() -> void:
	var repository := _load_repository()
	var held_method_ids: Array[StringName] = [&"wenxi"]
	var snapshot := MethodEligibilitySystem.simulate_eligibility(
		held_method_ids,
		repository.get_scene_requirement(&"scar_gate"),
		repository.get_method_definitions(),
		repository.get_method_scene_copies()
	)

	assert_str(String(snapshot.scene_id)).is_equal("scar_gate")
	assert_int(snapshot.eligible_method_ids.size()).is_equal(1)
	assert_str(String(snapshot.eligible_method_ids[0])).is_equal("wenxi")
	assert_str(String(snapshot.reason_copy_keys[&"wenxi"])).is_equal(
		"method_scene.scar_gate.wenxi.reason"
	)


func test_simulate_eligibility_yanhen_independently_opens_scar_gate() -> void:
	var repository := _load_repository()
	var held_method_ids: Array[StringName] = [&"yanhen"]
	var snapshot := MethodEligibilitySystem.simulate_eligibility(
		held_method_ids,
		repository.get_scene_requirement(&"scar_gate"),
		repository.get_method_definitions(),
		repository.get_method_scene_copies()
	)

	assert_int(snapshot.eligible_method_ids.size()).is_equal(1)
	assert_str(String(snapshot.eligible_method_ids[0])).is_equal("yanhen")
	assert_str(String(snapshot.reason_copy_keys[&"yanhen"])).is_equal(
		"method_scene.scar_gate.yanhen.reason"
	)


func test_simulate_eligibility_rejects_related_but_insufficient_hengtu() -> void:
	var repository := _load_repository()
	var hengtu := _method(
		&"hengtu",
		[&"compare_action_cost", &"identify_cost_bearer"]
	)
	var methods: Array[MethodDefinition] = [hengtu]
	var held_method_ids: Array[StringName] = [&"hengtu"]
	var snapshot := MethodEligibilitySystem.simulate_eligibility(
		held_method_ids,
		repository.get_scene_requirement(&"scar_gate"),
		methods
	)

	assert_int(snapshot.eligible_method_ids.size()).is_equal(0)
	assert_int(snapshot.reason_copy_keys.size()).is_equal(0)


func test_simulate_eligibility_rejects_empty_inventory() -> void:
	var repository := _load_repository()
	var held_method_ids: Array[StringName] = []
	var snapshot := MethodEligibilitySystem.simulate_eligibility(
		held_method_ids,
		repository.get_scene_requirement(&"scar_gate"),
		repository.get_method_definitions(),
		repository.get_method_scene_copies()
	)

	assert_int(snapshot.eligible_method_ids.size()).is_equal(0)
	assert_int(snapshot.reason_copy_keys.size()).is_equal(0)


func test_simulate_eligibility_never_unions_two_insufficient_cards() -> void:
	var repository := _load_repository()
	var assumption_only := _method(&"assumption_only", [&"inspect_assumption"])
	var scope_only := _method(&"scope_only", [&"test_scope_condition"])
	var methods: Array[MethodDefinition] = [assumption_only, scope_only]
	var held_method_ids: Array[StringName] = [&"assumption_only", &"scope_only"]
	var snapshot := MethodEligibilitySystem.simulate_eligibility(
		held_method_ids,
		repository.get_scene_requirement(&"scar_gate"),
		methods
	)

	assert_int(snapshot.eligible_method_ids.size()).is_equal(0)
	assert_int(snapshot.reason_copy_keys.size()).is_equal(0)


func test_simulate_eligibility_does_not_treat_presentation_copy_as_permission() -> void:
	var repository := _load_repository()
	var hengtu := _method(
		&"hengtu",
		[&"compare_action_cost", &"identify_cost_bearer"]
	)
	var authored_copy := MethodSceneCopy.new()
	authored_copy.copy_key = &"method_scene.scar_gate.hengtu"
	authored_copy.method_id = &"hengtu"
	authored_copy.scene_id = &"scar_gate"
	authored_copy.reason_key = &"method_scene.scar_gate.hengtu.reason"
	var methods: Array[MethodDefinition] = [hengtu]
	var copies: Array[MethodSceneCopy] = [authored_copy]
	var held_method_ids: Array[StringName] = [&"hengtu"]
	var snapshot := MethodEligibilitySystem.simulate_eligibility(
		held_method_ids,
		repository.get_scene_requirement(&"scar_gate"),
		methods,
		copies
	)

	assert_int(snapshot.eligible_method_ids.size()).is_equal(0)
	assert_bool(snapshot.reason_copy_keys.has(&"hengtu")).is_false()


func _load_repository() -> ContentRepository:
	var repository := ContentRepository.new()
	assert_bool(repository.load_all()).override_failure_message(
		"\n".join(repository.get_errors())
	).is_true()
	return repository


func _method(method_id: StringName, capabilities: Array) -> MethodDefinition:
	var result := MethodDefinition.new()
	result.method_id = method_id
	for capability in capabilities:
		result.capabilities.append(StringName(capability))
	return result
