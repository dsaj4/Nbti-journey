extends GdUnitTestSuite

const OVERLAY_SCENE := preload("res://scenes/ui/route_feedback_overlay.tscn")
const STAMP_PATH := "res://assets/ui/decision_stamp.png"
const FONT_PATH := "res://assets/fonts/NotoSansSC-Regular.ttf"


func test_overlay_has_full_canvas_fixed_tree_and_final_resources() -> void:
	var overlay := _make_overlay()
	var projection := overlay.get_projection_snapshot()
	assert_bool(projection["layout"]["canvas"] == Rect2(0, 0, 1280, 720)).is_true()
	assert_bool(projection["layout"]["surface"] == Rect2(240, 180, 800, 360)).is_true()
	assert_bool(projection["layout"]["stamp"] == Rect2(592, 202, 96, 96)).is_true()
	assert_bool(projection["layout"]["sentence"] == Rect2(310, 326, 660, 112)).is_true()
	assert_str(projection["resource_paths"]["decision_stamp"]).is_equal(STAMP_PATH)
	assert_str(projection["resource_paths"]["font"]).is_equal(FONT_PATH)
	assert_bool(projection["state"]["visible"]).is_false()
	assert_bool(overlay.visible).is_false()
	for path_value in projection["tree"].values():
		assert_object(overlay.get_node(NodePath(path_value))).is_not_null()
	assert_object(overlay.get_node("RouteLine") as Line2D).is_not_null()
	assert_object(overlay.get_node("DecisionStamp") as TextureRect).is_not_null()
	assert_object(overlay.get_node("FeedbackSentence") as Label).is_not_null()


func test_all_nine_combinations_use_exact_neutral_repository_sentence() -> void:
	var scene := _authored_scene()
	for initial_action in ChoiceCommitControl.ACTION_IDS:
		for final_action in ChoiceCommitControl.ACTION_IDS:
			var overlay := _make_overlay()
			overlay.apply_snapshot(_snapshot(initial_action, final_action))
			var projection := overlay.get_projection_snapshot()
			var expected := ""
			if initial_action == final_action:
				expected = "看过这一视角后，你仍选择“%s”。" % (
					scene.action_labels[final_action]
				)
			else:
				expected = "看过这一视角后，你从“%s”调整为“%s”。" % [
					scene.action_labels[initial_action],
					scene.action_labels[final_action],
				]
			assert_bool(projection["state"]["visible"]).is_true()
			assert_str(projection["content"]["sentence"]).is_equal(expected)
			assert_str(projection["content"]["initial_label"]).is_equal(
				scene.action_labels[initial_action]
			)
			assert_str(projection["content"]["final_label"]).is_equal(
				scene.action_labels[final_action]
			)


func test_route_lines_are_keyed_by_final_action_and_fit_canvas() -> void:
	var point_sets: Array[PackedVector2Array] = []
	for final_action in ChoiceCommitControl.ACTION_IDS:
		var overlay := _make_overlay()
		overlay.apply_snapshot(_snapshot(&"obey_stop", final_action))
		var projection := overlay.get_projection_snapshot()
		var points: PackedVector2Array = projection["route_points"]
		var bounds: Rect2 = projection["layout"]["route_line_bounds"]
		assert_int(points.size()).is_greater_equal(4)
		assert_bool(Rect2(0, 0, 1280, 720).encloses(bounds)).is_true()
		point_sets.append(points)
	assert_bool(point_sets[0] == point_sets[1]).is_false()
	assert_bool(point_sets[1] == point_sets[2]).is_false()


func test_feedback_motion_draws_partial_route_without_completing_gameplay() -> void:
	var overlay := _make_overlay()
	var snapshot := _snapshot(&"obey_stop", &"cross_carefully")
	var presentation_events: Array[StringName] = []
	var gameplay_events: Array[Dictionary] = []
	overlay.presentation_motion_completed.connect(
		func(kind: StringName) -> void:
			presentation_events.append(kind)
	)
	overlay.route_outcome_intent_requested.connect(
		func(event: Dictionary) -> void:
			gameplay_events.append(event.duplicate(true))
	)
	overlay.apply_snapshot(snapshot)
	var before := overlay.get_projection_snapshot()
	assert_bool(before["state"]["motion"]["active"]).is_true()
	assert_int(before["visible_route_points"].size()).is_equal(0)

	overlay.simulate_advance_motion(0.4)
	var moving := overlay.get_projection_snapshot()
	var motion: Dictionary = moving["state"]["motion"]
	assert_float(motion["stamp_opacity"]).is_between(0.0, 1.0)
	assert_float(motion["line_progress"]).is_between(0.0, 1.0)
	assert_int(moving["visible_route_points"].size()).is_greater_equal(2)
	assert_bool(moving["visible_route_points"] != moving["route_points"]).is_true()
	assert_bool(moving["layout"] == before["layout"]).is_true()
	var elapsed := float(motion["elapsed"])
	overlay.apply_snapshot(snapshot.duplicate(true))
	assert_float(
		overlay.get_projection_snapshot()["state"]["motion"]["elapsed"]
	).is_equal_approx(elapsed, 0.0001)

	overlay.simulate_advance_motion(1.0)
	var settled := overlay.get_projection_snapshot()
	assert_bool(settled["visible_route_points"] == settled["route_points"]).is_true()
	assert_bool(settled["layout"] == before["layout"]).is_true()
	assert_bool(presentation_events == [&"route_feedback_reveal"]).is_true()
	assert_int(gameplay_events.size()).is_equal(0)
	overlay.simulate_advance_motion(1.0)
	assert_bool(presentation_events == [&"route_feedback_reveal"]).is_true()


func test_partial_mismatch_and_later_phase_hide_without_stale_copy() -> void:
	var overlay := _make_overlay()
	overlay.apply_snapshot(_snapshot(&"obey_stop", &"cross_carefully"))
	assert_bool(overlay.get_projection_snapshot()["state"]["visible"]).is_true()
	var invalid_snapshots: Array[Dictionary] = [
		{"phase_id": JourneyFlowSystem.PHASE_ROUTE_OUTCOME},
		_snapshot(&"", &"cross_carefully"),
		_snapshot(&"obey_stop", &"not_authored"),
		{
			"phase_id": JourneyFlowSystem.PHASE_ROUTE_OUTCOME,
			"initial_action": &"obey_stop",
			"final_action": &"cross_carefully",
			"route_mark_key": &"route_mark.obey_stop",
		},
		{
			"phase_id": JourneyFlowSystem.PHASE_TRAVEL_NOTE,
			"initial_action": &"obey_stop",
			"final_action": &"cross_carefully",
			"route_mark_key": &"route_mark.cross_carefully",
		},
	]
	for invalid in invalid_snapshots:
		overlay.apply_snapshot(invalid)
		var projection := overlay.get_projection_snapshot()
		assert_bool(projection["state"]["visible"]).is_false()
		assert_str(projection["content"]["sentence"]).is_equal("")
		assert_int(projection["route_points"].size()).is_equal(0)


func test_completion_is_one_shot_and_visibility_remains_snapshot_driven() -> void:
	var overlay := _make_overlay()
	var snapshot := _snapshot(&"defer_judgment", &"defer_judgment")
	overlay.apply_snapshot(snapshot)
	var events: Array[Dictionary] = []
	overlay.route_outcome_intent_requested.connect(
		func(event: Dictionary) -> void:
			events.append(event.duplicate(true))
	)

	overlay.simulate_complete()
	overlay.simulate_complete()
	var blocker := overlay.get_node("InputBlocker") as Button
	blocker.emit_signal("pressed")
	overlay.apply_snapshot(snapshot)
	var after_request := overlay.get_projection_snapshot()

	assert_bool(events == [RouteOutcomeSystem.make_complete_route_outcome()]).is_true()
	assert_bool(after_request["state"]["visible"]).is_true()
	assert_bool(after_request["state"]["completion_requested"]).is_true()
	assert_bool(overlay.visible).is_true()
	assert_bool(blocker.disabled).is_true()
	overlay.apply_snapshot({"phase_id": JourneyFlowSystem.PHASE_TRAVEL_NOTE})
	assert_bool(overlay.visible).is_false()
	overlay.apply_snapshot(snapshot)
	overlay.simulate_complete()
	assert_int(events.size()).is_equal(2)


func test_longest_sentence_fits_fixed_label_and_overlay_blocks_input() -> void:
	var overlay := _make_overlay()
	overlay.apply_snapshot(_snapshot(&"cross_carefully", &"defer_judgment"))
	var label := overlay.get_node("FeedbackSentence") as Label
	var blocker := overlay.get_node("InputBlocker") as Button
	var font := label.get_theme_font("font")
	assert_int(label.get_theme_font_size("font_size")).is_greater_equal(20)
	assert_int(font.get_spacing(TextServer.SPACING_GLYPH)).is_equal(0)
	assert_int(label.autowrap_mode).is_equal(TextServer.AUTOWRAP_WORD_SMART)
	assert_bool(label.clip_text).is_true()
	assert_int(label.get_line_count()).is_less_equal(label.get_visible_line_count())
	assert_float(label.get_minimum_size().x).is_less_equal(label.size.x)
	assert_float(label.get_minimum_size().y).is_less_equal(label.size.y)
	assert_bool(blocker.get_rect() == Rect2(0, 0, 1280, 720)).is_true()
	assert_int(overlay.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)


func test_sources_have_no_authored_labels_authority_or_auto_hide_semantics() -> void:
	var source := FileAccess.get_file_as_string(
		"res://scripts/ui/route_feedback_overlay.gd"
	) + FileAccess.get_file_as_string(
		"res://scenes/ui/route_feedback_overlay.tscn"
	)
	var scene := _authored_scene()
	for action_id in ChoiceCommitControl.ACTION_IDS:
		assert_bool(source.contains(scene.action_labels[action_id])).is_false()
	for prohibited in [
		"GameWorld",
		"ECS",
		"C_Journey",
		"queue.items",
		"checkpoint",
		"main.tscn",
		"Timer",
		"ScrollContainer",
	]:
		assert_bool(source.contains(prohibited)).is_false()


func _make_overlay() -> RouteFeedbackOverlay:
	var overlay := auto_free(OVERLAY_SCENE.instantiate()) as RouteFeedbackOverlay
	add_child(overlay)
	return overlay


func _snapshot(
	initial_action: StringName,
	final_action: StringName
) -> Dictionary:
	return {
		"phase_id": JourneyFlowSystem.PHASE_ROUTE_OUTCOME,
		"initial_action": initial_action,
		"final_action": final_action,
		"route_mark_key": RouteOutcomeSystem.route_mark_for_final_action(
			final_action
		),
	}


func _authored_scene() -> SceneRequirement:
	var repository := ContentRepository.new()
	assert_bool(repository.load_all()).override_failure_message(
		"\n".join(repository.get_errors())
	).is_true()
	var scene := repository.get_scene_requirement(&"scar_gate")
	assert_object(scene).is_not_null()
	return scene
