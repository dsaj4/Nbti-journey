extends GdUnitTestSuite

const EVIDENCE_SCENE := preload("res://scenes/ui/evidence_reveal_layer.tscn")
const EXPECTED_PATHS := {
	&"wenxi": [
		"res://assets/props/scar_gate_stele.png",
		"res://assets/props/scar_gate_recarving.png",
	],
	&"yanhen": [
		"res://assets/props/scar_gate_ledger.png",
		"res://assets/props/scar_gate_footprints.png",
	],
}


func test_both_methods_project_exact_pairs_to_real_texture_nodes() -> void:
	for method_id in [&"wenxi", &"yanhen"]:
		var layer := _make_layer()
		layer.apply_snapshot(_revealed_snapshot(method_id))
		var projection := layer.get_projection_snapshot()
		var paths: Array = EXPECTED_PATHS[method_id]
		var primary := layer.get_node("PrimaryEvidence") as TextureRect
		var secondary := layer.get_node("SecondaryEvidence") as TextureRect

		assert_bool(projection["state"]["visible"]).is_true()
		assert_bool(projection["state"]["lens_keys_match"]).is_true()
		assert_bool(layer.visible).is_true()
		assert_str(String(projection["content"]["method_id"])).is_equal(
			String(method_id)
		)
		assert_str(projection["resource_paths"]["primary"]).is_equal(paths[0])
		assert_str(projection["resource_paths"]["secondary"]).is_equal(paths[1])
		assert_object(primary.texture).is_not_null()
		assert_object(secondary.texture).is_not_null()
		assert_str(primary.texture.resource_path).is_equal(paths[0])
		assert_str(secondary.texture.resource_path).is_equal(paths[1])


func test_methods_share_identical_fixed_geometry_and_tree() -> void:
	var wenxi := _make_layer()
	var yanhen := _make_layer()
	wenxi.apply_snapshot(_revealed_snapshot(&"wenxi"))
	yanhen.apply_snapshot(_revealed_snapshot(&"yanhen"))
	var wenxi_projection := wenxi.get_projection_snapshot()
	var yanhen_projection := yanhen.get_projection_snapshot()
	var layout: Dictionary = wenxi_projection["layout"]

	assert_bool(wenxi_projection["layout"] == yanhen_projection["layout"]).is_true()
	assert_bool(wenxi_projection["tree"] == yanhen_projection["tree"]).is_true()
	assert_bool(layout["root"] == Rect2(0, 0, 420, 260)).is_true()
	assert_bool(layout["primary"] == Rect2(0, 20, 200, 220)).is_true()
	assert_bool(layout["secondary"] == Rect2(220, 20, 200, 220)).is_true()
	assert_bool(layout["combined_bounds"] == Rect2(0, 20, 420, 220)).is_true()
	assert_bool(wenxi.size == Vector2(420, 260)).is_true()
	assert_bool(wenxi.custom_minimum_size == Vector2(420, 260)).is_true()
	assert_int(wenxi.get_child_count()).is_equal(2)

	var tree: Dictionary = wenxi_projection["tree"]
	var paths: Dictionary = tree["node_paths"]
	var types: Dictionary = tree["node_types"]
	assert_str(tree["root_type"]).is_equal("Control")
	assert_int(tree["child_count"]).is_equal(2)
	for key in paths:
		var path: NodePath = paths[key]
		var node := wenxi.get_node(path)
		assert_str(node.get_class()).is_equal(types[String(path)])


func test_pair_reveal_motion_is_staggered_one_shot_and_layout_stable() -> void:
	var layer := _make_layer()
	var completed: Array[StringName] = []
	layer.presentation_motion_completed.connect(
		func(kind: StringName) -> void:
			completed.append(kind)
	)
	var snapshot := _revealed_snapshot(&"yanhen")
	layer.apply_snapshot(snapshot)
	var before := layer.get_projection_snapshot()
	assert_bool(before["state"]["motion"]["active"]).is_true()

	layer.simulate_advance_motion(0.2)
	var moving := layer.get_projection_snapshot()
	var motion: Dictionary = moving["state"]["motion"]
	assert_float(motion["primary_opacity"]).is_greater(
		float(motion["secondary_opacity"])
	)
	assert_float(motion["primary_opacity"]).is_between(0.0, 1.0)
	assert_float(motion["secondary_opacity"]).is_between(0.0, 1.0)
	assert_bool(moving["layout"] == before["layout"]).is_true()
	var elapsed := float(motion["elapsed"])
	layer.apply_snapshot(snapshot.duplicate(true))
	assert_float(
		layer.get_projection_snapshot()["state"]["motion"]["elapsed"]
	).is_equal_approx(elapsed, 0.0001)

	layer.simulate_advance_motion(1.0)
	var settled := layer.get_projection_snapshot()
	assert_float(settled["state"]["motion"]["primary_opacity"]).is_equal(1.0)
	assert_float(settled["state"]["motion"]["secondary_opacity"]).is_equal(1.0)
	assert_bool(settled["layout"] == before["layout"]).is_true()
	assert_bool(completed == [&"evidence_pair_reveal"]).is_true()
	layer.simulate_advance_motion(1.0)
	assert_bool(completed == [&"evidence_pair_reveal"]).is_true()


func test_apply_snapshot_stays_hidden_until_revealed_and_ignores_unknown_fields() -> void:
	var layer := _make_layer()
	var snapshot := _revealed_snapshot(&"wenxi")
	snapshot["lens_revealed"] = false
	snapshot["unknown_field"] = {"ignored": [1, 2, 3]}
	layer.apply_snapshot(snapshot)
	var hidden := layer.get_projection_snapshot()

	assert_bool(hidden["state"]["method_valid"]).is_true()
	assert_bool(hidden["state"]["lens_keys_match"]).is_true()
	assert_bool(hidden["state"]["visible"]).is_false()
	assert_bool(hidden["state"]["textures_cleared"]).is_true()
	assert_bool(layer.visible).is_false()
	assert_str(hidden["resource_paths"]["primary"]).is_equal("")

	snapshot["lens_revealed"] = true
	layer.apply_snapshot(snapshot)
	var revealed := layer.get_projection_snapshot()
	assert_bool(revealed["state"]["visible"]).is_true()
	assert_str(revealed["resource_paths"]["primary"]).is_equal(
		EXPECTED_PATHS[&"wenxi"][0]
	)


func test_invalid_partial_and_mismatched_snapshots_clear_both_slots() -> void:
	var valid := _revealed_snapshot(&"yanhen")
	var cases: Array[Dictionary] = []
	var no_method := valid.duplicate(true)
	no_method["method_ids"] = []
	cases.append(no_method)
	var multiple_methods := valid.duplicate(true)
	multiple_methods["method_ids"] = [&"wenxi", &"yanhen"]
	cases.append(multiple_methods)
	var malformed_methods := valid.duplicate(true)
	malformed_methods["method_ids"] = "yanhen"
	cases.append(malformed_methods)
	var partial_keys := valid.duplicate(true)
	partial_keys["lens_question_key"] = &""
	cases.append(partial_keys)
	var wrong_reason := valid.duplicate(true)
	wrong_reason["lens_reason_key"] = _authored_copy(&"wenxi").reason_key
	cases.append(wrong_reason)
	var wrong_observation := valid.duplicate(true)
	wrong_observation["lens_observation_key"] = _authored_copy(&"wenxi").observation_key
	cases.append(wrong_observation)
	var wrong_question := valid.duplicate(true)
	wrong_question["lens_question_key"] = _authored_copy(&"wenxi").question_key
	cases.append(wrong_question)
	var unknown_method := valid.duplicate(true)
	unknown_method["method_ids"] = [&"unknown_method"]
	cases.append(unknown_method)

	for snapshot in cases:
		var layer := _make_layer()
		layer.apply_snapshot(snapshot)
		var projection := layer.get_projection_snapshot()
		var primary := layer.get_node("PrimaryEvidence") as TextureRect
		var secondary := layer.get_node("SecondaryEvidence") as TextureRect
		assert_bool(projection["state"]["visible"]).is_false()
		assert_bool(projection["state"]["textures_cleared"]).is_true()
		assert_bool(layer.visible).is_false()
		assert_object(primary.texture).is_null()
		assert_object(secondary.texture).is_null()
		assert_str(projection["resource_paths"]["primary"]).is_equal("")
		assert_str(projection["resource_paths"]["secondary"]).is_equal("")


func test_combined_bounds_and_texture_modes_preserve_pair_geometry() -> void:
	var layer := _make_layer()
	layer.apply_snapshot(_revealed_snapshot(&"wenxi"))
	var projection := layer.get_projection_snapshot()
	var combined: Rect2 = projection["layout"]["combined_bounds"]
	var primary := layer.get_node("PrimaryEvidence") as TextureRect
	var secondary := layer.get_node("SecondaryEvidence") as TextureRect

	assert_float(combined.size.x).is_less_equal(420.0)
	assert_float(combined.size.y).is_less_equal(260.0)
	assert_bool(combined == primary.get_rect().merge(secondary.get_rect())).is_true()
	for slot in [primary, secondary]:
		assert_int(slot.expand_mode).is_equal(1)
		assert_int(slot.stretch_mode).is_equal(
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		)
		assert_int(slot.texture.get_width()).is_equal(512)
		assert_int(slot.texture.get_height()).is_equal(512)


func test_ui_sources_have_only_final_projection_resources_and_no_authored_copy() -> void:
	var script_source := FileAccess.get_file_as_string(
		"res://scripts/ui/evidence_reveal_layer.gd"
	)
	var scene_source := FileAccess.get_file_as_string(
		"res://scenes/ui/evidence_reveal_layer.tscn"
	)
	var combined := script_source + "\n" + scene_source
	var repository := _repository()
	for copy in repository.get_method_scene_copies():
		for authored_text in [copy.reason, copy.observation, copy.question]:
			assert_bool(combined.contains(authored_text)).is_false()

	for forbidden in [
		"GameWorld",
		"ECS",
		"queue",
		"checkpoint",
		"main.tscn",
		"e2e",
		"ScrollContainer",
		"references/",
		".godotmaker/",
		"asset-generation",
	]:
		assert_bool(combined.contains(forbidden)).is_false()
	assert_int(scene_source.count("type=\"TextureRect\"")).is_equal(2)
	assert_bool(scene_source.contains("type=\"Label\"")).is_false()
	assert_bool(scene_source.contains("text =")).is_false()
	for paths in EXPECTED_PATHS.values():
		for path in paths:
			assert_bool(script_source.contains(path)).is_true()
			assert_bool(ResourceLoader.exists(path)).is_true()


func _make_layer() -> EvidenceRevealLayer:
	var layer := auto_free(EVIDENCE_SCENE.instantiate()) as EvidenceRevealLayer
	add_child(layer)
	return layer


func _revealed_snapshot(method_id: StringName) -> Dictionary:
	var copy := _authored_copy(method_id)
	return {
		"method_ids": [method_id],
		"lens_reason_key": copy.reason_key,
		"lens_observation_key": copy.observation_key,
		"lens_question_key": copy.question_key,
		"lens_revealed": true,
	}


func _authored_copy(method_id: StringName) -> MethodSceneCopy:
	var copy := _repository().find_method_scene_copy(method_id, &"scar_gate")
	assert_object(copy).is_not_null()
	return copy


func _repository() -> ContentRepository:
	var repository := ContentRepository.new()
	assert_bool(repository.load_all()).override_failure_message(
		"\n".join(repository.get_errors())
	).is_true()
	return repository
