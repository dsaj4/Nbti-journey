extends GdUnitTestSuite

const CARD_SCENE := preload("res://scenes/ui/method_card_control.tscn")
const FRAME_PATH := "res://assets/ui/method_card_frame.png"
const FONT_PATH := "res://assets/fonts/NotoSansSC-Regular.ttf"
const ATLAS_PATH := "res://assets/ui/ui_panel_kit.png"
const EMBLEM_PATHS := {
	&"wenxi": "res://assets/cards/wenxi_emblem.png",
	&"yanhen": "res://assets/cards/yanhen_emblem.png",
}


func test_both_methods_project_exact_repository_content_and_final_assets() -> void:
	for method_id in [&"wenxi", &"yanhen"]:
		var control := _make_control()
		control.apply_snapshot(_valid_snapshot(method_id))
		var projection := control.get_projection_snapshot()
		var definition := _repository().get_method_definition(method_id)
		var content: Dictionary = projection["content"]
		var state: Dictionary = projection["state"]
		var resources: Dictionary = projection["resource_paths"]

		assert_str(String(content["method_id"])).is_equal(String(method_id))
		assert_str(content["title"]).is_equal(definition.title)
		assert_str(content["prompt"]).is_equal(definition.prompt)
		assert_str(content["blind_spot"]).is_equal(definition.blind_spot)
		assert_str(content["reason"]).is_equal("")
		assert_bool(state["valid"]).is_true()
		assert_bool(state["activation_disabled"]).is_false()
		assert_bool(state["reveal_visible"]).is_false()
		assert_str(resources["frame"]).is_equal(FRAME_PATH)
		assert_str(resources["emblem"]).is_equal(EMBLEM_PATHS[method_id])
		assert_str(resources["font"]).is_equal(FONT_PATH)

		var frame := control.get_node("CardFrame") as TextureRect
		var emblem := control.get_node("Emblem") as TextureRect
		assert_str(frame.texture.resource_path).is_equal(FRAME_PATH)
		assert_str(emblem.texture.resource_path).is_equal(EMBLEM_PATHS[method_id])


func test_both_methods_share_one_fixed_tree_geometry_and_focus_contract() -> void:
	var wenxi := _make_control()
	var yanhen := _make_control()
	wenxi.apply_snapshot(_valid_snapshot(&"wenxi"))
	yanhen.apply_snapshot(_valid_snapshot(&"yanhen"))
	var wenxi_projection := wenxi.get_projection_snapshot()
	var yanhen_projection := yanhen.get_projection_snapshot()
	var layout: Dictionary = wenxi_projection["layout"]

	assert_bool(wenxi_projection["layout"] == yanhen_projection["layout"]).is_true()
	assert_bool(wenxi_projection["tree"] == yanhen_projection["tree"]).is_true()
	assert_bool(
		wenxi_projection["focus_order"] == yanhen_projection["focus_order"]
	).is_true()
	assert_bool(layout["root"] == Rect2(0, 0, 260, 360)).is_true()
	assert_bool(layout["frame"] == Rect2(0, 0, 260, 360)).is_true()
	assert_bool(layout["activate"] == Rect2(0, 0, 260, 360)).is_true()
	assert_bool(layout["emblem"] == Rect2(86, 24, 88, 88)).is_true()
	assert_bool(layout["reveal"] == Rect2(20, 292, 220, 52)).is_true()
	assert_bool(wenxi.size == Vector2(260, 360)).is_true()
	assert_bool(wenxi.custom_minimum_size == Vector2(260, 360)).is_true()

	var tree: Dictionary = wenxi_projection["tree"]
	assert_str(tree["root_type"]).is_equal("Control")
	var paths: Dictionary = tree["node_paths"]
	var types: Dictionary = tree["node_types"]
	for key in paths:
		var path: NodePath = paths[key]
		var node := wenxi.get_node(path)
		assert_str(node.get_class()).is_equal(types[String(path)])


func test_authored_card_copy_fits_above_fixed_command_for_both_methods() -> void:
	for method_id in [&"wenxi", &"yanhen"]:
		var control := _make_control()
		control.apply_snapshot(_valid_snapshot(method_id, true))
		await get_tree().process_frame
		var prompt := control.get_node("PromptLabel") as Label
		var blind_spot := control.get_node("BlindSpotLabel") as Label
		var command := control.get_node("RevealButton") as Button

		assert_bool(prompt.get_rect() == Rect2(16, 150, 228, 60)).is_true()
		assert_bool(blind_spot.get_rect() == Rect2(16, 210, 228, 80)).is_true()
		assert_bool(prompt.get_rect().intersects(blind_spot.get_rect())).is_false()
		assert_bool(blind_spot.get_rect().intersects(command.get_rect())).is_false()
		for label in [prompt, blind_spot]:
			assert_bool(label.clip_text).is_true()
			assert_int(label.get_theme_font_size("font_size")).is_greater_equal(18)
			assert_int(label.get_line_count()).override_failure_message(
				"%s %s has %d lines but only %d visible"
				% [
					method_id,
					label.name,
					label.get_line_count(),
					label.get_visible_line_count(),
				]
			).is_less_equal(label.get_visible_line_count())


func test_card_unfold_motion_is_deterministic_one_shot_and_layout_stable() -> void:
	var control := _make_control()
	var completed: Array[StringName] = []
	control.presentation_motion_completed.connect(
		func(kind: StringName) -> void:
			completed.append(kind)
	)
	var snapshot := _valid_snapshot(&"wenxi")
	control.apply_snapshot(snapshot)
	var before := control.get_projection_snapshot()
	assert_bool(before["state"]["motion"]["active"]).is_true()
	assert_float(before["state"]["motion"]["progress"]).is_equal(0.0)

	control.simulate_advance_motion(0.24)
	var moving := control.get_projection_snapshot()
	assert_float(moving["state"]["motion"]["progress"]).is_equal_approx(
		0.5,
		0.001
	)
	assert_bool(moving["layout"] == before["layout"]).is_true()
	var elapsed := float(moving["state"]["motion"]["elapsed"])
	control.apply_snapshot(snapshot.duplicate(true))
	assert_float(
		control.get_projection_snapshot()["state"]["motion"]["elapsed"]
	).is_equal_approx(elapsed, 0.0001)

	control.simulate_advance_motion(1.0)
	var settled := control.get_projection_snapshot()
	assert_bool(settled["state"]["motion"]["active"]).is_false()
	assert_float(settled["state"]["motion"]["progress"]).is_equal(1.0)
	assert_bool(settled["layout"] == before["layout"]).is_true()
	assert_bool(completed == [&"method_card_unfold"]).is_true()
	control.simulate_advance_motion(1.0)
	assert_bool(completed == [&"method_card_unfold"]).is_true()


func test_repeated_valid_snapshot_preserves_external_focus() -> void:
	var control := _make_control()
	var snapshot := _valid_snapshot(&"wenxi", true)
	control.apply_snapshot(snapshot)
	await get_tree().process_frame
	await get_tree().process_frame

	var outside: Button = auto_free(Button.new()) as Button
	outside.focus_mode = Control.FOCUS_ALL
	add_child(outside)
	outside.grab_focus()
	await get_tree().process_frame
	assert_object(get_viewport().gui_get_focus_owner()).is_same(outside)

	control.apply_snapshot(snapshot.duplicate(true))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_object(get_viewport().gui_get_focus_owner()).is_same(outside)


func test_simulate_and_whole_card_press_emit_exact_activation_without_mutation() -> void:
	var control := _make_control()
	control.apply_snapshot(_valid_snapshot(&"wenxi"))
	var before := control.get_projection_snapshot()
	var events: Array[Dictionary] = []
	control.lens_intent_requested.connect(
		func(event: Dictionary) -> void:
			events.append(event.duplicate(true))
	)

	control.simulate_activate()
	var activation_button := control.get_node("ActivationButton") as Button
	activation_button.emit_signal("pressed")

	var expected := MethodLensSystem.make_activate_method(&"wenxi")
	assert_int(events.size()).is_equal(2)
	assert_bool(events[0] == expected).is_true()
	assert_bool(events[1] == expected).is_true()
	assert_bool(expected == {
		"kind": &"lens_intent",
		"type": &"activate_method",
		"payload": {"method_id": &"wenxi"},
	}).is_true()
	assert_bool(control.get_projection_snapshot() == before).is_true()


func test_matching_lens_keys_expose_reason_and_reveal_uses_real_handler() -> void:
	for method_id in [&"wenxi", &"yanhen"]:
		var control := _make_control()
		control.apply_snapshot(_valid_snapshot(method_id, true))
		var before := control.get_projection_snapshot()
		var copy := _authored_copy(method_id)
		var content: Dictionary = before["content"]
		var state: Dictionary = before["state"]
		var events: Array[Dictionary] = []
		control.lens_intent_requested.connect(
			func(event: Dictionary) -> void:
				events.append(event.duplicate(true))
		)

		assert_str(content["reason"]).is_equal(copy.reason)
		assert_str(content["reveal_text"]).is_equal("展开视角")
		assert_bool(state["activated"]).is_true()
		assert_bool(state["activation_disabled"]).is_true()
		assert_bool(state["reveal_visible"]).is_true()
		assert_bool(state["reveal_disabled"]).is_false()

		control.simulate_reveal()
		var reveal_button := control.get_node("RevealButton") as Button
		reveal_button.emit_signal("pressed")

		var expected := MethodLensSystem.make_reveal_perspective()
		assert_int(events.size()).is_equal(2)
		assert_bool(events[0] == expected).is_true()
		assert_bool(events[1] == expected).is_true()
		assert_bool(expected == {
			"kind": &"lens_intent",
			"type": &"reveal_perspective",
			"payload": {},
		}).is_true()
		assert_bool(control.get_projection_snapshot() == before).is_true()


func test_revealed_and_final_snapshots_disable_duplicate_intents() -> void:
	var control := _make_control()
	var events: Array[Dictionary] = []
	control.lens_intent_requested.connect(
		func(event: Dictionary) -> void:
			events.append(event.duplicate(true))
	)
	var revealed := _valid_snapshot(&"yanhen", true, true)
	control.apply_snapshot(revealed)
	var projection := control.get_projection_snapshot()

	assert_bool(projection["state"]["activated"]).is_true()
	assert_bool(projection["state"]["revealed"]).is_true()
	assert_bool(projection["state"]["activation_disabled"]).is_true()
	assert_bool(projection["state"]["reveal_visible"]).is_true()
	assert_bool(projection["state"]["reveal_disabled"]).is_true()
	control.simulate_activate()
	control.simulate_reveal()
	assert_int(events.size()).is_equal(0)

	revealed["phase_id"] = &"scar_gate_final"
	control.apply_snapshot(revealed)
	projection = control.get_projection_snapshot()
	assert_bool(projection["state"]["valid"]).is_true()
	assert_bool(projection["state"]["card_visible"]).is_true()
	assert_bool(projection["state"]["activation_disabled"]).is_true()
	assert_bool(projection["state"]["reveal_disabled"]).is_true()


func test_guide_reward_projects_exact_held_method_without_eligibility() -> void:
	var projections: Array[Dictionary] = []
	for guide_id in [&"azen", &"liqing"]:
		var bundle := JourneyFlowSystem.route_bundle_for_guide(guide_id)
		var method_id: StringName = bundle["method_id"]
		var control := _make_control()
		var events: Array[Dictionary] = []
		control.lens_intent_requested.connect(
			func(event: Dictionary) -> void:
				events.append(event.duplicate(true))
		)
		control.apply_snapshot(_reward_snapshot(guide_id))
		var projection := control.get_projection_snapshot()
		var state: Dictionary = projection["state"]
		var content: Dictionary = projection["content"]
		var definition := _repository().get_method_definition(method_id)

		assert_bool(state["valid"]).is_true()
		assert_bool(state["reward_mode"]).is_true()
		assert_bool(state["reward_valid"]).is_true()
		assert_bool(state["eligibility_valid"]).is_false()
		assert_bool(state["activation_visible"]).is_false()
		assert_bool(state["activation_disabled"]).is_true()
		assert_bool(state["reveal_visible"]).is_true()
		assert_bool(state["reveal_disabled"]).is_true()
		assert_str(String(content["method_id"])).is_equal(String(method_id))
		assert_str(content["title"]).is_equal(definition.title)
		assert_str(content["prompt"]).is_equal(definition.prompt)
		assert_str(content["blind_spot"]).is_equal(definition.blind_spot)
		assert_str(content["reason"]).is_equal("")
		assert_str(content["reveal_text"]).is_equal("已获得")
		assert_bool(control.get_node("ActivationButton").visible).is_false()
		assert_bool(control.get_node("RevealButton").visible).is_true()
		assert_int(control.get_node("RevealButton").focus_mode).is_equal(
			Control.FOCUS_NONE
		)
		control.simulate_activate()
		control.simulate_reveal()
		control.get_node("ActivationButton").emit_signal("pressed")
		control.get_node("RevealButton").emit_signal("pressed")
		assert_int(events.size()).is_equal(0)
		projections.append(projection)

	assert_bool(projections[0]["layout"] == projections[1]["layout"]).is_true()
	assert_bool(projections[0]["tree"] == projections[1]["tree"]).is_true()


func test_guide_reward_rejects_route_inventory_mismatch_and_multiple_cards() -> void:
	var valid := _reward_snapshot(&"azen")
	var cases: Array[Dictionary] = []
	for mutation in [
		{"guide_id": &"liqing"},
		{"route_id": &"liqing_route"},
		{"method_ids": [&"yanhen"]},
		{"method_ids": [&"wenxi", &"yanhen"]},
		{"method_ids": []},
		{"phase_id": &"guide_encounter"},
	]:
		var invalid := valid.duplicate(true)
		invalid.merge(mutation, true)
		cases.append(invalid)

	for snapshot in cases:
		var control := _make_control()
		control.apply_snapshot(snapshot)
		var projection := control.get_projection_snapshot()
		assert_bool(projection["state"]["reward_valid"]).is_false()
		assert_bool(projection["state"]["valid"]).is_false()
		assert_bool(projection["state"]["card_visible"]).is_false()
		assert_str(projection["content"]["title"]).is_equal("")


func test_invalid_snapshots_never_project_or_emit_a_card() -> void:
	var valid := _valid_snapshot(&"wenxi")
	var cases: Array[Dictionary] = []
	var no_method := valid.duplicate(true)
	no_method["method_ids"] = []
	cases.append(no_method)
	var multiple_methods := valid.duplicate(true)
	multiple_methods["method_ids"] = [&"wenxi", &"yanhen"]
	cases.append(multiple_methods)
	var wrong_scene := valid.duplicate(true)
	wrong_scene["eligibility_scene_id"] = &"other_scene"
	cases.append(wrong_scene)
	var independently_ineligible := valid.duplicate(true)
	independently_ineligible["eligible_method_ids"] = [&"yanhen"]
	cases.append(independently_ineligible)
	var missing_reason := valid.duplicate(true)
	missing_reason["reason_copy_keys"] = {}
	cases.append(missing_reason)
	var mismatched_reason := valid.duplicate(true)
	mismatched_reason["reason_copy_keys"] = {
		&"wenxi": &"method_scene.scar_gate.yanhen.reason",
	}
	cases.append(mismatched_reason)
	var wrong_phase := valid.duplicate(true)
	wrong_phase["phase_id"] = &"scar_gate_initial"
	cases.append(wrong_phase)
	var malformed_arrays := valid.duplicate(true)
	malformed_arrays["method_ids"] = "wenxi"
	malformed_arrays["eligible_method_ids"] = "wenxi"
	cases.append(malformed_arrays)

	for snapshot in cases:
		var control := _make_control()
		var events: Array[Dictionary] = []
		control.lens_intent_requested.connect(
			func(event: Dictionary) -> void:
				events.append(event.duplicate(true))
		)
		snapshot["unknown_field"] = {"ignored": true}
		control.apply_snapshot(snapshot)
		var projection := control.get_projection_snapshot()
		assert_bool(projection["state"]["valid"]).is_false()
		assert_bool(projection["state"]["card_visible"]).is_false()
		assert_bool(projection["state"]["activation_disabled"]).is_true()
		assert_str(projection["content"]["title"]).is_equal("")
		assert_str(projection["content"]["reason"]).is_equal("")
		control.simulate_activate()
		control.simulate_reveal()
		assert_int(events.size()).is_equal(0)


func test_partial_or_mismatched_lens_keys_disable_both_commands() -> void:
	var control := _make_control()
	var snapshot := _valid_snapshot(&"wenxi")
	snapshot["lens_reason_key"] = _authored_copy(&"wenxi").reason_key
	control.apply_snapshot(snapshot)
	var projection := control.get_projection_snapshot()

	assert_bool(projection["state"]["valid"]).is_true()
	assert_bool(projection["state"]["has_lens_state"]).is_true()
	assert_bool(projection["state"]["lens_keys_match"]).is_false()
	assert_bool(projection["state"]["activation_disabled"]).is_true()
	assert_bool(projection["state"]["reveal_visible"]).is_false()
	assert_str(projection["content"]["reason"]).is_equal("")


func test_named_atlas_font_focus_and_no_scroll_contract_are_real() -> void:
	var control := _make_control()
	control.apply_snapshot(_valid_snapshot(&"wenxi", true))
	var activation := control.get_node("ActivationButton") as Button
	var reveal := control.get_node("RevealButton") as Button
	var title := control.get_node("TitleLabel") as Label

	assert_int(activation.focus_mode).is_equal(Control.FOCUS_NONE)
	assert_int(reveal.focus_mode).is_equal(Control.FOCUS_ALL)
	assert_str(String(activation.focus_next)).is_equal("../RevealButton")
	assert_str(String(reveal.focus_next)).is_equal("../ActivationButton")
	assert_str(title.get_theme_font("font").resource_path).is_equal(FONT_PATH)
	assert_int(title.get_theme_font_size("font_size")).is_equal(28)
	assert_int(control.find_children("*", "ScrollContainer", true, false).size()).is_equal(0)

	_assert_stylebox_atlas(reveal, &"normal", Rect2(20, 276, 325, 145))
	_assert_stylebox_atlas(reveal, &"focus", Rect2(709, 188, 296, 300))
	_assert_stylebox_atlas(reveal, &"disabled", Rect2(333, 614, 319, 202))
	_assert_stylebox_atlas(activation, &"focus", Rect2(709, 188, 296, 300))
	var projection := control.get_projection_snapshot()
	assert_str(projection["atlas_regions"]["normal"]).is_equal("button_surface")
	assert_str(projection["atlas_regions"]["focus"]).is_equal("focus_frame")
	assert_str(projection["atlas_regions"]["disabled"]).is_equal("disabled_surface")
	assert_str(projection["resource_paths"]["button_atlas"]).is_equal(ATLAS_PATH)


func test_ui_sources_keep_repository_copy_and_runtime_boundaries() -> void:
	var script_source := FileAccess.get_file_as_string(
		"res://scripts/ui/method_card_control.gd"
	)
	var scene_source := FileAccess.get_file_as_string(
		"res://scenes/ui/method_card_control.tscn"
	)
	var combined := script_source + "\n" + scene_source
	var repository := _repository()
	for definition in repository.get_method_definitions():
		for authored_text in [
			definition.title,
			definition.prompt,
			definition.blind_spot,
		]:
			assert_bool(combined.contains(authored_text)).is_false()
	for copy in repository.get_method_scene_copies():
		for authored_text in [copy.reason, copy.observation, copy.question]:
			assert_bool(combined.contains(authored_text)).is_false()

	for forbidden in [
		"GameWorld",
		"ECS",
		"C_Journey",
		"queue.items",
		"checkpoint",
		"main.tscn",
		"ScrollContainer",
		".godotmaker/",
		"references/",
	]:
		assert_bool(combined.contains(forbidden)).is_false()
	assert_bool(scene_source.contains("atlas = ExtResource(\"4_atlas\")")).is_true()
	assert_bool(scene_source.contains("texture = ExtResource(\"4_atlas\")")).is_false()


func _make_control() -> MethodCardControl:
	var control := auto_free(CARD_SCENE.instantiate()) as MethodCardControl
	add_child(control)
	return control


func _valid_snapshot(
	method_id: StringName,
	activated: bool = false,
	revealed: bool = false
) -> Dictionary:
	var copy := _authored_copy(method_id)
	var reason_copy_keys: Dictionary = {}
	reason_copy_keys[method_id] = copy.reason_key
	return {
		"phase_id": &"method_lens",
		"method_ids": [method_id],
		"eligibility_scene_id": &"scar_gate",
		"eligible_method_ids": [method_id],
		"reason_copy_keys": reason_copy_keys,
		"lens_reason_key": copy.reason_key if activated else &"",
		"lens_observation_key": copy.observation_key if activated else &"",
		"lens_question_key": copy.question_key if activated else &"",
		"lens_revealed": revealed,
	}


func _reward_snapshot(guide_id: StringName) -> Dictionary:
	var bundle := JourneyFlowSystem.route_bundle_for_guide(guide_id)
	return {
		"phase_id": &"guide_reward",
		"guide_id": bundle.get("guide_id", &""),
		"route_id": bundle.get("route_id", &""),
		"method_ids": [bundle.get("method_id", &"")],
		"eligibility_scene_id": &"",
		"eligible_method_ids": [],
		"reason_copy_keys": {},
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


func _assert_stylebox_atlas(
	button: Button,
	style_name: StringName,
	expected_region: Rect2
) -> void:
	var stylebox := button.get_theme_stylebox(style_name) as StyleBoxTexture
	assert_object(stylebox).is_not_null()
	var atlas_texture := stylebox.texture as AtlasTexture
	assert_object(atlas_texture).is_not_null()
	assert_object(atlas_texture.atlas).is_not_null()
	assert_str(atlas_texture.atlas.resource_path).is_equal(ATLAS_PATH)
	assert_bool(atlas_texture.region == expected_region).is_true()
