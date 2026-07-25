extends GdUnitTestSuite

const CHOICE_SCENE := preload("res://scenes/ui/choice_commit_control.tscn")
const ATLAS_PATH := "res://assets/ui/ui_panel_kit.png"


func test_initial_projection_uses_authored_order_and_exact_fixed_bounds() -> void:
	var control := _make_control()
	var snapshot := control.get_projection_snapshot()
	var content: Dictionary = snapshot["content"]
	var state: Dictionary = snapshot["state"]
	var layout: Dictionary = snapshot["layout"]

	assert_bool(content["action_ids"] == ChoiceCommitControl.ACTION_IDS).is_true()
	assert_int(content["action_labels"].size()).is_equal(3)
	assert_bool(state["commit_disabled"]).is_true()
	assert_bool(state["locked"]).is_false()
	assert_bool(layout["choice_group"] == Rect2(0, 0, 500, 188)).is_true()
	assert_int(layout["choice_rows"].size()).is_equal(3)
	for row_rect in layout["choice_rows"]:
		assert_bool(row_rect.size == Vector2(500, 52)).is_true()
		assert_float(row_rect.size.y).is_greater_equal(44.0)
	assert_bool(layout["commit"] == Rect2(140, 208, 220, 52)).is_true()
	assert_float(layout["commit"].size.y).is_greater_equal(44.0)


func test_simulation_and_button_press_emit_real_preselect_intents() -> void:
	var control := _make_control()
	var events: Array[Dictionary] = []
	control.judgment_intent_requested.connect(
		func(event: Dictionary) -> void:
			events.append(event.duplicate(true))
	)

	control.simulate_preselect(&"cross_carefully")
	var obey_button := control.get_node("ChoiceGroup/ObeyStopButton") as Button
	obey_button.emit_signal("pressed")

	assert_int(events.size()).is_equal(2)
	assert_bool(
		events[0] == JudgmentSystem.make_preselect_action(&"cross_carefully")
	).is_true()
	assert_bool(
		events[1] == JudgmentSystem.make_preselect_action(&"obey_stop")
	).is_true()
	assert_str(String(control.get_projection_snapshot()["state"]["selected_action"])).is_equal("")


func test_pending_snapshots_drive_stable_reselection_and_commit_enablement() -> void:
	var control := _make_control()
	var initial_layout: Dictionary = (
		control.get_projection_snapshot()["layout"].duplicate(true)
	)

	control.apply_snapshot(_snapshot(&"obey_stop"))
	var first := control.get_projection_snapshot()
	control.apply_snapshot(_snapshot(&"defer_judgment"))
	var second := control.get_projection_snapshot()

	assert_str(String(first["state"]["selected_action"])).is_equal("obey_stop")
	assert_bool(first["state"]["commit_disabled"]).is_false()
	assert_bool(first["state"]["selected_frames_visible"] == [true, false, false]).is_true()
	assert_str(String(second["state"]["selected_action"])).is_equal("defer_judgment")
	assert_bool(second["state"]["commit_disabled"]).is_false()
	assert_bool(second["state"]["selected_frames_visible"] == [false, false, true]).is_true()
	assert_bool(second["layout"] == initial_layout).is_true()


func test_simulation_and_button_press_share_commit_handler_and_disabled_guard() -> void:
	var control := _make_control()
	var events: Array[Dictionary] = []
	control.judgment_intent_requested.connect(
		func(event: Dictionary) -> void:
			events.append(event.duplicate(true))
	)

	control.simulate_commit()
	assert_int(events.size()).is_equal(0)

	control.apply_snapshot(_snapshot(&"cross_carefully"))
	control.simulate_commit()
	var commit_button := control.get_node("CommitButton") as Button
	commit_button.emit_signal("pressed")

	assert_int(events.size()).is_equal(2)
	var expected := JudgmentSystem.make_commit_initial_action()
	assert_bool(events[0] == expected).is_true()
	assert_bool(events[1] == expected).is_true()


func test_committed_snapshot_locks_every_button_and_preserves_selection() -> void:
	var control := _make_control()
	var events: Array[Dictionary] = []
	control.judgment_intent_requested.connect(
		func(event: Dictionary) -> void:
			events.append(event.duplicate(true))
	)
	control.apply_snapshot(
		_snapshot(&"obey_stop", &"cross_carefully")
	)
	var projection := control.get_projection_snapshot()

	assert_str(String(projection["state"]["selected_action"])).is_equal(
		"cross_carefully"
	)
	assert_bool(projection["state"]["locked"]).is_true()
	assert_bool(projection["state"]["choice_disabled"] == [true, true, true]).is_true()
	assert_bool(projection["state"]["selected_frames_visible"] == [false, true, false]).is_true()
	assert_bool(projection["state"]["commit_disabled"]).is_true()

	control.simulate_preselect(&"defer_judgment")
	control.simulate_commit()
	assert_int(events.size()).is_equal(0)


func test_final_phase_reuses_tree_and_emits_final_commit_factory() -> void:
	var control := _make_control()
	var initial_layout: Dictionary = (
		control.get_projection_snapshot()["layout"].duplicate(true)
	)
	var child_contract: Array[String] = []
	for child in control.get_children():
		child_contract.append("%s:%s" % [child.name, child.get_class()])
	var events: Array[Dictionary] = []
	control.judgment_intent_requested.connect(
		func(event: Dictionary) -> void:
			events.append(event.duplicate(true))
	)
	control.apply_snapshot(_snapshot(
		&"cross_carefully",
		&"obey_stop",
		JourneyFlowSystem.PHASE_SCAR_GATE_FINAL
	))
	var projection := control.get_projection_snapshot()

	assert_bool(projection["layout"] == initial_layout).is_true()
	assert_str(String(projection["state"]["initial_action"])).is_equal("obey_stop")
	assert_str(String(projection["state"]["selected_action"])).is_equal(
		"cross_carefully"
	)
	assert_bool(projection["state"]["locked"]).is_false()
	assert_bool(projection["state"]["commit_disabled"]).is_false()
	control.simulate_preselect(&"defer_judgment")
	control.simulate_commit()
	assert_bool(events == [
		JudgmentSystem.make_preselect_action(&"defer_judgment"),
		JudgmentSystem.make_commit_final_action(),
	]).is_true()
	var after_contract: Array[String] = []
	for child in control.get_children():
		after_contract.append("%s:%s" % [child.name, child.get_class()])
	assert_bool(after_contract == child_contract).is_true()


func test_final_pending_is_reselectable_and_final_action_is_only_lock() -> void:
	var control := _make_control()
	control.apply_snapshot(_snapshot(
		&"obey_stop",
		&"cross_carefully",
		JourneyFlowSystem.PHASE_SCAR_GATE_FINAL
	))
	var first := control.get_projection_snapshot()
	control.apply_snapshot(_snapshot(
		&"defer_judgment",
		&"cross_carefully",
		JourneyFlowSystem.PHASE_SCAR_GATE_FINAL
	))
	var reselected := control.get_projection_snapshot()
	control.apply_snapshot(_snapshot(
		&"obey_stop",
		&"cross_carefully",
		JourneyFlowSystem.PHASE_SCAR_GATE_FINAL,
		&"defer_judgment"
	))
	var committed := control.get_projection_snapshot()

	assert_str(String(first["state"]["selected_action"])).is_equal("obey_stop")
	assert_str(String(reselected["state"]["selected_action"])).is_equal(
		"defer_judgment"
	)
	assert_bool(reselected["state"]["locked"]).is_false()
	assert_str(String(committed["state"]["selected_action"])).is_equal(
		"defer_judgment"
	)
	assert_bool(committed["state"]["locked"]).is_true()
	assert_bool(committed["state"]["choice_disabled"] == [true, true, true]).is_true()
	assert_bool(committed["state"]["commit_disabled"]).is_true()


func test_focus_order_and_named_atlas_bindings_are_deterministic() -> void:
	var control := _make_control()
	var obey := control.get_node("ChoiceGroup/ObeyStopButton") as Button
	var cross := control.get_node("ChoiceGroup/CrossCarefullyButton") as Button
	var defer := control.get_node("ChoiceGroup/DeferJudgmentButton") as Button
	var commit := control.get_node("CommitButton") as Button
	for button in [obey, cross, defer, commit]:
		assert_int(button.focus_mode).is_equal(Control.FOCUS_ALL)

	assert_str(String(obey.focus_next)).is_equal("../CrossCarefullyButton")
	assert_str(String(cross.focus_next)).is_equal("../DeferJudgmentButton")
	assert_str(String(defer.focus_next)).is_equal("../../CommitButton")
	assert_str(String(commit.focus_next)).is_equal("ChoiceGroup/ObeyStopButton")
	assert_str(String(obey.focus_previous)).is_equal("../../CommitButton")
	assert_str(String(commit.focus_previous)).is_equal("ChoiceGroup/DeferJudgmentButton")

	_assert_stylebox_atlas(obey, "normal", Rect2(20, 276, 325, 145))
	_assert_stylebox_atlas(obey, "focus", Rect2(709, 188, 296, 300))
	_assert_stylebox_atlas(obey, "disabled", Rect2(333, 614, 319, 202))
	var selected_frame := obey.get_node("SelectedFrame") as NinePatchRect
	_assert_atlas_texture(selected_frame.texture, Rect2(39, 542, 259, 301))

	var bindings: Dictionary = control.get_projection_snapshot()["atlas_regions"]
	assert_str(bindings["normal"]).is_equal("button_surface")
	assert_str(bindings["focus"]).is_equal("focus_frame")
	assert_str(bindings["selected"]).is_equal("selected_frame")
	assert_str(bindings["disabled"]).is_equal("disabled_surface")


func _make_control() -> ChoiceCommitControl:
	var control := auto_free(CHOICE_SCENE.instantiate()) as ChoiceCommitControl
	add_child(control)
	var scene := _authored_scene()
	control.configure_action_labels(scene.action_labels)
	control.apply_snapshot(_snapshot())
	return control


func _authored_scene() -> SceneRequirement:
	var repository := ContentRepository.new()
	assert_bool(repository.load_all()).override_failure_message(
		"\n".join(repository.get_errors())
	).is_true()
	var scene := repository.get_scene_requirement(&"scar_gate")
	assert_object(scene).is_not_null()
	return scene


func _snapshot(
	pending_action: StringName = &"",
	initial_action: StringName = &"",
	phase_id: StringName = JourneyFlowSystem.PHASE_SCAR_GATE_INITIAL,
	final_action: StringName = &""
) -> Dictionary:
	return {
		"phase_id": phase_id,
		"pending_action": pending_action,
		"initial_action": initial_action,
		"final_action": final_action,
	}


func _assert_stylebox_atlas(
	button: Button,
	style_name: StringName,
	expected_region: Rect2
) -> void:
	var stylebox := button.get_theme_stylebox(style_name) as StyleBoxTexture
	assert_object(stylebox).is_not_null()
	_assert_atlas_texture(stylebox.texture, expected_region)


func _assert_atlas_texture(texture: Texture2D, expected_region: Rect2) -> void:
	var atlas_texture := texture as AtlasTexture
	assert_object(atlas_texture).is_not_null()
	assert_object(atlas_texture.atlas).is_not_null()
	assert_str(atlas_texture.atlas.resource_path).is_equal(ATLAS_PATH)
	assert_bool(atlas_texture.region == expected_region).is_true()
