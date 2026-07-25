extends GdUnitTestSuite

const VIEW_SCENE := preload("res://scenes/views/travel_note_view.tscn")
const BACKGROUND_PATH := "res://assets/backgrounds/journey_map_first_segment.png"
const FRAME_PATH := "res://assets/ui/travel_note_frame.png"
const MOTIF_PATH := "res://assets/ui/travel_note_route_motif.png"
const STAMP_PATH := "res://assets/ui/decision_stamp.png"
const ATLAS_PATH := "res://assets/ui/ui_panel_kit.png"
const FONT_PATH := "res://assets/fonts/NotoSansSC-Regular.ttf"


func test_view_has_one_fixed_page_tree_and_final_resource_bindings() -> void:
	var view := _make_view()
	var projection := view.get_content_layout_snapshot()
	var layout: Dictionary = projection["layout"]
	assert_bool(layout["canvas"] == Rect2(0, 0, 1280, 720)).is_true()
	assert_bool(layout["landscape"] == Rect2(0, 0, 1280, 720)).is_true()
	assert_bool(layout["note_frame"] == Rect2(80, 45, 1120, 630)).is_true()
	assert_bool(layout["header"] == Rect2(238, 72, 892, 58)).is_true()
	assert_bool(layout["decision_stamp"] == Rect2(150, 63, 72, 72)).is_true()
	assert_bool(layout["left_column"] == Rect2(118, 148, 480, 370)).is_true()
	assert_bool(layout["right_column"] == Rect2(638, 148, 480, 370)).is_true()
	assert_bool(layout["route_motif"] == Rect2(118, 522, 300, 140)).is_true()
	assert_bool(
		layout["safety_statement"] == Rect2(418, 538, 700, 36)
	).is_true()
	assert_bool(layout["commands"] == Rect2(688, 606, 430, 52)).is_true()
	assert_bool(
		layout["restart_button"] == Rect2(688, 606, 200, 52)
	).is_true()
	assert_bool(
		layout["return_title_button"] == Rect2(918, 606, 200, 52)
	).is_true()
	assert_bool(projection["resource_paths"] == {
		"landscape": BACKGROUND_PATH,
		"note_frame": FRAME_PATH,
		"route_motif": MOTIF_PATH,
		"decision_stamp": STAMP_PATH,
		"font": FONT_PATH,
		"button_atlas": ATLAS_PATH,
	}).is_true()
	assert_bool(projection["atlas_regions"] == {
		"normal": "button_surface",
		"focus": "focus_frame",
		"disabled": "disabled_surface",
	}).is_true()
	for path_value in projection["tree"].values():
		assert_object(view.get_node(NodePath(path_value))).is_not_null()
	assert_bool(view is Control).is_true()
	assert_int(view.find_children("*", "ScrollContainer", true, false).size()).is_equal(0)
	assert_bool(projection["state"]["visible"]).is_false()


func test_both_routes_project_exact_fields_with_identical_geometry() -> void:
	var layouts: Array[Dictionary] = []
	var trees: Array[Dictionary] = []
	var resources: Array[Dictionary] = []
	for guide_id in [&"azen", &"liqing"]:
		var view := _make_view()
		var fields := _fields(
			guide_id,
			&"obey_stop",
			&"defer_judgment"
		)
		view.apply_snapshot({
			"travel_note_fields": fields,
			"unknown": "ignored",
		})
		var projection := view.get_content_layout_snapshot()
		assert_bool(projection["state"]["valid"]).is_true()
		assert_bool(projection["state"]["visible"]).is_true()
		assert_bool(projection["content"]["fields"] == fields).is_true()
		for field_name in [
			"location",
			"guide",
			"method",
			"match_reason",
			"initial_action",
			"observation",
			"final_action",
			"decision_summary",
			"unchosen_guide",
			"safety_statement",
		]:
			assert_str(projection["content"][field_name]).is_equal(
				fields[field_name]
			)
		assert_str(projection["content"]["header"]).is_equal("缺刻关旅途留笺")
		assert_str(projection["content"]["restart_command"]).is_equal("重新启程")
		assert_str(projection["content"]["return_title_command"]).is_equal("返回标题")
		layouts.append(projection["layout"].duplicate(true))
		trees.append(projection["tree"].duplicate(true))
		resources.append(projection["resource_paths"].duplicate(true))
	assert_bool(layouts[0] == layouts[1]).is_true()
	assert_bool(trees[0] == trees[1]).is_true()
	assert_bool(resources[0] == resources[1]).is_true()


func test_simulation_and_real_buttons_emit_exact_flow_intents_without_mutation() -> void:
	var view := _make_view()
	view.apply_snapshot({
		"travel_note_fields": _fields(
			&"azen",
			&"obey_stop",
			&"cross_carefully"
		),
	})
	var before: Dictionary = view.get_projection_snapshot()["content"]["fields"]
	var events: Array[Dictionary] = []
	view.ui_intent_requested.connect(
		func(event: Dictionary) -> void:
			events.append(event.duplicate(true))
	)
	view.simulate_restart()
	view.simulate_return_title()
	(view.get_node("Commands/RestartButton") as Button).emit_signal("pressed")
	(view.get_node("Commands/ReturnTitleButton") as Button).emit_signal("pressed")
	assert_bool(events == [
		JourneyFlowSystem.make_ui_intent(
			JourneyFlowSystem.INTENT_RESTART_JOURNEY
		),
		JourneyFlowSystem.make_ui_intent(
			JourneyFlowSystem.INTENT_RETURN_TITLE
		),
		JourneyFlowSystem.make_ui_intent(
			JourneyFlowSystem.INTENT_RESTART_JOURNEY
		),
		JourneyFlowSystem.make_ui_intent(
			JourneyFlowSystem.INTENT_RETURN_TITLE
		),
	]).is_true()
	assert_bool(view.get_projection_snapshot()["content"]["fields"] == before).is_true()


func test_invalid_snapshots_clear_stale_copy_disable_commands_and_ignore_unknowns() -> void:
	var view := _make_view()
	var fields := _fields(&"liqing", &"defer_judgment", &"obey_stop")
	var with_unknown := fields.duplicate(true)
	with_unknown["not_a_field"] = "ignored"
	view.apply_snapshot({"travel_note_fields": with_unknown})
	assert_bool(view.get_projection_snapshot()["content"]["fields"] == fields).is_true()
	var invalid_values: Array[Variant] = [
		{},
		[],
		_changed(fields, "route_mark_key", &""),
		_changed(fields, "match_reason", ""),
	]
	for invalid in invalid_values:
		view.apply_snapshot({"travel_note_fields": invalid})
		var projection := view.get_content_layout_snapshot()
		assert_bool(projection["state"]["valid"]).is_false()
		assert_bool(projection["state"]["visible"]).is_false()
		assert_bool(projection["state"]["restart_disabled"]).is_true()
		assert_bool(projection["state"]["return_title_disabled"]).is_true()
		assert_int(projection["state"]["restart_focus_mode"]).is_equal(
			Control.FOCUS_NONE
		)
		assert_int(projection["state"]["return_title_focus_mode"]).is_equal(
			Control.FOCUS_NONE
		)
		assert_int(projection["content"]["fields"].size()).is_equal(0)
		for field_name in [
			"location",
			"guide",
			"method",
			"match_reason",
			"initial_action",
			"observation",
			"final_action",
			"decision_summary",
			"unchosen_guide",
			"safety_statement",
		]:
			assert_str(projection["content"][field_name]).is_equal("")
		view.simulate_restart()
		view.simulate_return_title()


func test_repeated_valid_snapshot_preserves_current_command_focus() -> void:
	var view := _make_view()
	var snapshot := {
		"travel_note_fields": _fields(
			&"azen",
			&"obey_stop",
			&"cross_carefully"
		),
	}
	var restart := view.get_node("Commands/RestartButton") as Button
	var return_title := view.get_node("Commands/ReturnTitleButton") as Button
	view.apply_snapshot(snapshot)
	await get_tree().process_frame
	assert_bool(restart.has_focus()).is_true()
	return_title.grab_focus()
	assert_bool(return_title.has_focus()).is_true()
	view.apply_snapshot(snapshot)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(return_title.has_focus()).is_true()
	assert_bool(restart.has_focus()).is_false()
	view.apply_snapshot({"travel_note_fields": {}})
	assert_bool(return_title.has_focus()).is_false()
	view.apply_snapshot(snapshot)
	await get_tree().process_frame
	assert_bool(restart.has_focus()).is_true()


func test_field_reveal_motion_is_staggered_one_shot_and_layout_stable() -> void:
	var view := _make_view()
	var completed: Array[StringName] = []
	view.presentation_motion_completed.connect(
		func(kind: StringName) -> void:
			completed.append(kind)
	)
	var snapshot := {
		"travel_note_fields": _fields(
			&"liqing",
			&"cross_carefully",
			&"defer_judgment"
		),
	}
	view.apply_snapshot(snapshot)
	var before := view.get_content_layout_snapshot()
	assert_bool(before["state"]["motion"]["active"]).is_true()

	view.simulate_advance_motion(0.3)
	var moving := view.get_content_layout_snapshot()
	var motion: Dictionary = moving["state"]["motion"]
	assert_float(motion["header_opacity"]).is_greater(
		float(motion["left_fields_opacity"])
	)
	assert_float(motion["left_fields_opacity"]).is_greater(
		float(motion["right_fields_opacity"])
	)
	assert_float(motion["right_fields_opacity"]).is_greater(
		float(motion["footer_opacity"])
	)
	assert_float((view.get_node("Commands") as Control).self_modulate.a).is_equal(1.0)
	assert_bool(moving["layout"] == before["layout"]).is_true()
	var elapsed := float(motion["elapsed"])
	view.apply_snapshot(snapshot.duplicate(true))
	assert_float(
		view.get_content_layout_snapshot()["state"]["motion"]["elapsed"]
	).is_equal_approx(elapsed, 0.0001)

	view.simulate_advance_motion(1.0)
	var settled := view.get_content_layout_snapshot()
	assert_float(settled["state"]["motion"]["footer_opacity"]).is_equal(1.0)
	assert_bool(settled["layout"] == before["layout"]).is_true()
	assert_bool(completed == [&"travel_note_reveal"]).is_true()
	view.simulate_advance_motion(1.0)
	assert_bool(completed == [&"travel_note_reveal"]).is_true()


func test_longest_copy_fits_fixed_labels_and_regions_do_not_overlap() -> void:
	var repository := _repository()
	var longest_method_id := &""
	var longest_copy_length := -1
	for method in repository.get_method_definitions():
		var copy := repository.find_method_scene_copy(method.method_id, &"scar_gate")
		var copy_length := copy.reason.length() + copy.observation.length()
		if copy_length > longest_copy_length:
			longest_copy_length = copy_length
			longest_method_id = method.method_id
	var guide_id := repository.get_method_definition(longest_method_id).guide_id
	var view := _make_view()
	view.apply_snapshot({
		"travel_note_fields": _fields(
			guide_id,
			&"cross_carefully",
			&"defer_judgment"
		),
	})
	await get_tree().process_frame
	for path in [
		"LeftEvidenceColumn/MatchReasonValue",
		"RightJudgmentColumn/ObservationValue",
		"RightJudgmentColumn/DecisionSummaryValue",
		"SafetyStatement",
	]:
		var label := view.get_node(path) as Label
		var font := label.get_theme_font("font")
		assert_int(label.get_theme_font_size("font_size")).is_greater_equal(18)
		assert_int(font.get_spacing(TextServer.SPACING_GLYPH)).is_equal(0)
		assert_int(label.autowrap_mode).is_equal(TextServer.AUTOWRAP_WORD_SMART)
		assert_bool(label.clip_text).is_false()
		assert_int(label.get_line_count()).is_less_equal(
			label.get_visible_line_count()
		)
		assert_float(label.get_minimum_size().y).is_less_equal(label.size.y)
	for path in [
		"LeftEvidenceColumn/LocationCaption",
		"LeftEvidenceColumn/LocationValue",
		"LeftEvidenceColumn/GuideCaption",
		"LeftEvidenceColumn/GuideValue",
		"LeftEvidenceColumn/MethodCaption",
		"LeftEvidenceColumn/MethodValue",
		"LeftEvidenceColumn/MatchReasonCaption",
		"LeftEvidenceColumn/MatchReasonValue",
		"LeftEvidenceColumn/UnchosenGuideCaption",
		"LeftEvidenceColumn/UnchosenGuideValue",
	]:
		var field_label := view.get_node(path) as Label
		assert_float(field_label.get_global_rect().position.x).is_greater_equal(162.0)
		assert_float(field_label.get_global_rect().end.x).is_less_equal(598.0)
		assert_int(field_label.get_theme_font_size("font_size")).is_greater_equal(18)
	var unchosen_caption := view.get_node(
		"LeftEvidenceColumn/UnchosenGuideCaption"
	) as Label
	var caption_width := unchosen_caption.get_theme_font("font").get_string_size(
		unchosen_caption.text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		unchosen_caption.get_theme_font_size("font_size")
	).x
	assert_float(caption_width).is_less_equal(unchosen_caption.size.x)
	var layout: Dictionary = view.get_content_layout_snapshot()["layout"]
	var note: Rect2 = layout["note_frame"]
	for key in [
		"header",
		"decision_stamp",
		"left_column",
		"right_column",
		"route_motif",
		"safety_statement",
		"commands",
	]:
		assert_bool(note.encloses(layout[key])).is_true()
	var fixed_regions: Array[Rect2] = [
		layout["left_column"],
		layout["right_column"],
		layout["route_motif"],
		layout["safety_statement"],
		layout["commands"],
	]
	for first_index in fixed_regions.size():
		for second_index in range(first_index + 1, fixed_regions.size()):
			assert_bool(fixed_regions[first_index].intersects(
				fixed_regions[second_index]
			)).is_false()


func test_buttons_use_named_atlas_regions_and_stable_focus_order() -> void:
	var view := _make_view()
	view.apply_snapshot({
		"travel_note_fields": _fields(&"azen", &"obey_stop", &"obey_stop"),
	})
	var projection := view.get_content_layout_snapshot()
	assert_bool(projection["focus_order"] == [
		^"Commands/RestartButton",
		^"Commands/ReturnTitleButton",
	]).is_true()
	for path in projection["focus_order"]:
		var button := view.get_node(path) as Button
		assert_bool(button.disabled).is_false()
		assert_int(button.focus_mode).is_equal(Control.FOCUS_ALL)
		var normal := button.get_theme_stylebox("normal") as StyleBoxTexture
		var focus := button.get_theme_stylebox("focus") as StyleBoxTexture
		assert_bool(normal.texture is AtlasTexture).is_true()
		assert_bool(focus.texture is AtlasTexture).is_true()
		assert_bool((normal.texture as AtlasTexture).region == Rect2(
			20, 276, 325, 145
		)).is_true()
		assert_bool((focus.texture as AtlasTexture).region == Rect2(
			709, 188, 296, 300
		)).is_true()


func test_sources_keep_projection_boundary_and_do_not_duplicate_authored_copy() -> void:
	var source := FileAccess.get_file_as_string(
		"res://scripts/ui/travel_note_view.gd"
	) + FileAccess.get_file_as_string(
		"res://scenes/views/travel_note_view.tscn"
	)
	var repository := _repository()
	var scene := repository.get_scene_requirement(&"scar_gate")
	for method in repository.get_method_definitions():
		assert_bool(source.contains(method.title)).is_false()
		assert_bool(source.contains(method.guide_name)).is_false()
		assert_bool(source.contains(method.prompt)).is_false()
		assert_bool(source.contains(method.blind_spot)).is_false()
		var copy := repository.find_method_scene_copy(method.method_id, &"scar_gate")
		assert_bool(source.contains(copy.reason)).is_false()
		assert_bool(source.contains(copy.observation)).is_false()
		assert_bool(source.contains(copy.question)).is_false()
	for action_label in scene.action_labels.values():
		assert_bool(source.contains(String(action_label))).is_false()
	for prohibited in [
		"GameWorld",
		"ECS",
		"C_Journey",
		"queue.items",
		"checkpoint",
		"main.tscn",
		"ScrollContainer",
		"Pagination",
		".godotmaker/",
		"references/",
		"assets/processed/",
		"Timer",
		"score",
		"correctness",
		"personality",
	]:
		assert_bool(source.contains(prohibited)).is_false()
	assert_bool(source.contains(
		"本结果只描述本次虚构旅途，不是诊断、评价或现实建议。"
	)).is_false()


func _make_view() -> TravelNoteView:
	var view := auto_free(VIEW_SCENE.instantiate()) as TravelNoteView
	add_child(view)
	return view


func _fields(
	guide_id: StringName,
	initial_action: StringName,
	final_action: StringName
) -> Dictionary:
	var repository := _repository()
	var bundle := JourneyFlowSystem.route_bundle_for_guide(guide_id)
	var method_id := StringName(bundle["method_id"])
	var copy := repository.find_method_scene_copy(method_id, &"scar_gate")
	var state := TravelNoteSystem.create_simulation_state({
		"phase_id": JourneyFlowSystem.PHASE_TRAVEL_NOTE,
		"guide_id": guide_id,
		"route_id": bundle["route_id"],
		"unchosen_guide_id": bundle["unchosen_guide_id"],
		"method_ids": [method_id],
		"eligibility_scene_id": &"scar_gate",
		"eligible_method_ids": [method_id],
		"reason_copy_keys": {method_id: copy.reason_key},
		"judgment_scene_id": &"scar_gate",
		"initial_action": initial_action,
		"used_method_id": method_id,
		"final_action": final_action,
		"route_outcome_action": final_action,
		"route_mark_key": RouteOutcomeSystem.route_mark_for_final_action(
			final_action
		),
	})
	return TravelNoteSystem.simulate_materialize(state, repository)["fields"]


func _repository() -> ContentRepository:
	var repository := ContentRepository.new()
	assert_bool(repository.load_all()).override_failure_message(
		"\n".join(repository.get_errors())
	).is_true()
	return repository


func _changed(source: Dictionary, key: String, value: Variant) -> Dictionary:
	var result := source.duplicate(true)
	result[key] = value
	return result
