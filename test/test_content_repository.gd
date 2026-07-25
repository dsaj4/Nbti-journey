extends GdUnitTestSuite


func test_load_all_exposes_frozen_utf8_content_by_stable_keys() -> void:
	var repository := ContentRepository.new()
	assert_bool(repository.load_all()).override_failure_message(
		"\n".join(repository.get_errors())
	).is_true()

	var wenxi := repository.get_method_definition(&"wenxi")
	var scar_gate := repository.get_scene_requirement(&"scar_gate")
	var copy := repository.get_method_scene_copy(&"method_scene.scar_gate.wenxi")
	var pair_copy := repository.find_method_scene_copy(&"wenxi", &"scar_gate")

	assert_object(wenxi).is_not_null()
	assert_str(wenxi.title).is_equal("问隙")
	assert_array(wenxi.capabilities).contains([
		&"inspect_assumption",
		&"test_scope_condition",
	])
	assert_object(scar_gate).is_not_null()
	assert_str(scar_gate.common_fact).is_equal(
		"石碑残留警示，中段文字缺失；旧路簿记有一次失踪，但记录年份与碑体补刻痕并不完全一致。"
	)
	assert_str(String(scar_gate.action_labels[&"obey_stop"])).is_equal("遵从止步")
	assert_object(copy).is_not_null()
	assert_str(copy.reason).is_equal(
		"问隙可以处理缺刻关，因为它能检查这条残缺警示依赖的前提，以及警示是否仍适用于现在。"
	)
	assert_object(pair_copy).is_not_null()
	assert_str(String(pair_copy.copy_key)).is_equal("method_scene.scar_gate.wenxi")
	assert_int(repository.get_method_definitions().size()).is_equal(2)
	assert_int(repository.get_method_scene_copies().size()).is_equal(2)
	assert_int(repository.get_errors().size()).is_equal(0)


func test_repository_getters_return_defensive_deep_copies() -> void:
	var repository := _load_repository()
	var method := repository.get_method_definition(&"wenxi")
	var scene := repository.get_scene_requirement(&"scar_gate")
	var copy := repository.get_method_scene_copy(&"method_scene.scar_gate.wenxi")

	method.title = "changed"
	method.capabilities.clear()
	var first_requirement: Array = scene.acceptable_requirements[0]
	first_requirement.clear()
	scene.action_labels[&"obey_stop"] = "changed"
	copy.reason = "changed"

	var fresh_method := repository.get_method_definition(&"wenxi")
	var fresh_scene := repository.get_scene_requirement(&"scar_gate")
	var fresh_copy := repository.get_method_scene_copy(&"method_scene.scar_gate.wenxi")
	assert_str(fresh_method.title).is_equal("问隙")
	assert_int(fresh_method.capabilities.size()).is_equal(2)
	assert_int(fresh_scene.acceptable_requirements[0].size()).is_equal(2)
	assert_str(String(fresh_scene.action_labels[&"obey_stop"])).is_equal("遵从止步")
	assert_str(fresh_copy.reason).is_not_equal("changed")


func test_simulate_load_accepts_the_same_valid_contracts_as_file_loading() -> void:
	var repository := ContentRepository.new()
	var documents := _production_documents()
	assert_bool(repository.simulate_load_from_json(
		documents[0],
		documents[1],
		documents[2]
	)).override_failure_message("\n".join(repository.get_errors())).is_true()
	assert_str(repository.get_method_definition(&"yanhen").title).is_equal("验痕")


func test_simulate_load_rejects_duplicate_and_malformed_ids_transactionally() -> void:
	var documents := _production_documents()
	var methods_document: Dictionary = JSON.parse_string(documents[0])
	var method_entries: Array = methods_document["methods"]
	var duplicate: Dictionary = method_entries[0].duplicate(true)
	var malformed: Dictionary = method_entries[0].duplicate(true)
	malformed["method_id"] = "Wen Xi"
	method_entries.append(duplicate)
	method_entries.append(malformed)

	var repository := ContentRepository.new()
	assert_bool(repository.simulate_load_from_json(
		JSON.stringify(methods_document),
		documents[1],
		documents[2]
	)).is_false()
	var errors := "\n".join(repository.get_errors())
	assert_str(errors).contains("duplicates 'wenxi'")
	assert_str(errors).contains("must match [a-z][a-z0-9_]*, got 'Wen Xi'")
	assert_int(repository.get_method_definitions().size()).is_equal(0)


func test_simulate_load_rejects_unknown_references_and_incomplete_copy_keys() -> void:
	var documents := _production_documents()
	var copy_document: Dictionary = JSON.parse_string(documents[2])
	var copy_entries: Array = copy_document["method_scene_copy"]
	var unknown_reference: Dictionary = copy_entries[0]
	var incomplete_copy: Dictionary = copy_entries[1]
	unknown_reference["method_id"] = "missing_method"
	incomplete_copy.erase("question_key")

	var repository := ContentRepository.new()
	assert_bool(repository.simulate_load_from_json(
		documents[0],
		documents[1],
		JSON.stringify(copy_document)
	)).is_false()
	var errors := "\n".join(repository.get_errors())
	assert_str(errors).contains("references unknown method_id 'missing_method'")
	assert_str(errors).contains("question_key must be a non-empty string")


func test_simulate_load_requires_copy_for_each_capability_derived_match() -> void:
	var documents := _production_documents()
	var copy_document: Dictionary = JSON.parse_string(documents[2])
	copy_document["method_scene_copy"] = []

	var repository := ContentRepository.new()
	assert_bool(repository.simulate_load_from_json(
		documents[0],
		documents[1],
		JSON.stringify(copy_document)
	)).is_false()
	var errors := "\n".join(repository.get_errors())
	assert_str(errors).contains(
		"missing presentation copy for eligible method 'wenxi' and scene 'scar_gate'"
	)
	assert_str(errors).contains(
		"missing presentation copy for eligible method 'yanhen' and scene 'scar_gate'"
	)


func _load_repository() -> ContentRepository:
	var repository := ContentRepository.new()
	assert_bool(repository.load_all()).override_failure_message(
		"\n".join(repository.get_errors())
	).is_true()
	return repository


func _production_documents() -> Array[String]:
	return [
		FileAccess.get_file_as_string(ContentRepository.METHODS_PATH),
		FileAccess.get_file_as_string(ContentRepository.SCENES_PATH),
		FileAccess.get_file_as_string(ContentRepository.METHOD_SCENE_COPY_PATH),
	]
