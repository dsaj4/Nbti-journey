extends GdUnitTestSuite

const VIEW_SCENE := preload("res://scenes/views/prologue_view.tscn")


func test_two_prologue_phases_share_fixed_layout_and_exact_confirmed_beats() -> void:
	var view := _make_view()
	var body := view.get_node("NarrativeBody") as Label
	view.apply_snapshot({"phase_id": &"prologue_1"})
	var first := view.get_content_layout_snapshot()
	var first_line_count := body.get_line_count()
	var first_visible_line_count := body.get_visible_line_count()
	view.apply_snapshot({"phase_id": &"prologue_2"})
	var second := view.get_content_layout_snapshot()
	var second_line_count := body.get_line_count()
	var second_visible_line_count := body.get_visible_line_count()

	assert_str(first["content"]["body"]).is_equal("归灯古道仍在雾后。")
	assert_str(first["content"]["continue_command"]).is_equal("继续")
	assert_int(first["state"]["beat_index"]).is_equal(1)
	assert_str(second["content"]["body"]).is_equal(
		"去看看前人为何止步，再决定你要给下一位旅人留下怎样的路标。"
	)
	assert_str(second["content"]["continue_command"]).is_equal("查看旅图")
	assert_int(second["state"]["beat_index"]).is_equal(2)
	assert_bool(first["layout"] == second["layout"]).is_true()
	assert_bool(first["tree"] == second["tree"]).is_true()
	assert_bool(first["layout"]["note"] == Rect2(280, 72, 720, 430)).is_true()
	assert_bool(first["layout"]["body"] == Rect2(350, 128, 260, 270)).is_true()
	assert_bool(
		first["layout"]["body"].intersects(Rect2(620, 72, 40, 430))
	).override_failure_message("Narrative body must stay clear of the paper seam").is_false()
	assert_int(body.get_theme_font_size("font_size")).is_greater_equal(24)
	assert_bool(body.clip_text).is_false()
	assert_int(first_line_count).override_failure_message(
		"First beat lines: %d visible: %d" % [
			first_line_count,
			first_visible_line_count,
		]
	).is_less_equal(first_visible_line_count)
	assert_int(second_line_count).override_failure_message(
		"Second beat lines: %d visible: %d" % [
			second_line_count,
			second_visible_line_count,
		]
	).is_less_equal(second_visible_line_count)
	assert_bool(
		first["layout"]["continue"] == Rect2(530, 566, 220, 52)
	).override_failure_message(str(first["layout"]["continue"])).is_true()
	assert_bool(first["layout"]["marks"] == Rect2(604, 522, 72, 12)).is_true()
	assert_str(first["resource_paths"]["note_frame"]).is_equal(
		"res://assets/ui/travel_note_frame.png"
	)
	var command := view.get_node("ContinueButton") as Button
	for color_name in [
		&"font_color",
		&"font_focus_color",
		&"font_hover_color",
		&"font_pressed_color",
	]:
		var state_color := command.get_theme_color(color_name)
		assert_float(state_color.r).is_less(0.12)
		assert_float(state_color.g).is_less(0.2)
		assert_float(state_color.a).is_equal(1.0)
	assert_int(view.find_children("*", "ScrollContainer", true, false).size()).is_equal(0)


func test_each_beat_continue_emits_one_exact_advance_and_no_third_beat() -> void:
	var view := _make_view()
	var events: Array[Dictionary] = []
	view.ui_intent_requested.connect(
		func(event: Dictionary) -> void:
			events.append(event.duplicate(true))
	)
	var expected := JourneyFlowSystem.make_ui_intent(
		JourneyFlowSystem.INTENT_ADVANCE_PROLOGUE
	)

	view.apply_snapshot({"phase_id": &"prologue_1"})
	view.simulate_continue()
	view.apply_snapshot({"phase_id": &"prologue_2"})
	view.get_node("ContinueButton").emit_signal("pressed")
	assert_bool(events == [expected, expected]).is_true()

	view.apply_snapshot({"phase_id": &"map", "unexpected": [1, 2]})
	view.simulate_continue()
	assert_int(events.size()).is_equal(2)
	var invalid := view.get_content_layout_snapshot()
	assert_bool(invalid["state"]["active"]).is_false()
	assert_int(invalid["state"]["beat_index"]).is_equal(0)
	assert_str(invalid["content"]["body"]).is_equal("")

	var sources := (
		FileAccess.get_file_as_string("res://scripts/ui/prologue_view.gd")
		+ FileAccess.get_file_as_string("res://scenes/views/prologue_view.tscn")
	)
	for forbidden in ["GameWorld", "ECS", "C_Journey", "queue.items", "ScrollContainer"]:
		assert_bool(sources.contains(forbidden)).is_false()


func test_progress_marks_remain_present_visible_and_geometry_stable_on_both_beats() -> void:
	var view := _make_view()
	var marks := view.get_node("ProgressMarks") as Control
	var mark_one := view.get_node("ProgressMarks/MarkOne") as TextureRect
	var mark_two := view.get_node("ProgressMarks/MarkTwo") as TextureRect

	view.apply_snapshot({"phase_id": &"prologue_1"})
	var first := view.get_content_layout_snapshot()
	view.apply_snapshot({"phase_id": &"prologue_2"})
	var second := view.get_content_layout_snapshot()

	assert_int(marks.get_child_count()).is_equal(2)
	assert_int(first["progress_marks"]["count"]).is_equal(2)
	assert_int(second["progress_marks"]["count"]).is_equal(2)
	assert_bool(first["progress_marks"]["mark_one_visible"]).is_true()
	assert_bool(first["progress_marks"]["mark_two_visible"]).is_true()
	assert_bool(second["progress_marks"]["mark_one_visible"]).is_true()
	assert_bool(second["progress_marks"]["mark_two_visible"]).is_true()
	assert_bool(first["layout"]["marks"] == Rect2(604, 522, 72, 12)).is_true()
	assert_bool(first["layout"]["mark_one"] == Rect2(604, 522, 32, 12)).is_true()
	assert_bool(first["layout"]["mark_two"] == Rect2(644, 522, 32, 12)).is_true()
	assert_bool(first["layout"] == second["layout"]).is_true()
	for mark in [mark_one, mark_two]:
		var atlas_texture := mark.texture as AtlasTexture
		assert_that(atlas_texture).is_not_null()
		assert_bool(atlas_texture.region == Rect2(675, 702, 330, 18)).is_true()


func test_progress_mark_states_use_opaque_shape_encoding_on_each_beat() -> void:
	var view := _make_view()
	var mark_one := view.get_node("ProgressMarks/MarkOne") as TextureRect
	var mark_two := view.get_node("ProgressMarks/MarkTwo") as TextureRect

	view.apply_snapshot({"phase_id": &"prologue_1"})
	var first := view.get_content_layout_snapshot()["progress_marks"] as Dictionary
	view.apply_snapshot({"phase_id": &"prologue_2"})
	var second := view.get_content_layout_snapshot()["progress_marks"] as Dictionary

	assert_bool(first["states"] == [&"current", &"upcoming"]).is_true()
	assert_bool(
		first["shape_encodings"] == [&"outline_with_center_bar", &"outline_only"]
	).is_true()
	assert_bool(second["states"] == [&"completed", &"current"]).is_true()
	assert_bool(
		second["shape_encodings"] == [&"solid_fill", &"outline_with_center_bar"]
	).is_true()
	assert_int(first["outline_width"]).is_equal(2)
	assert_bool(first["current_bar"] == Rect2(6, 4, 20, 4)).is_true()
	assert_float(mark_one.modulate.a).is_equal(1.0)
	assert_float(mark_two.modulate.a).is_equal(1.0)


func _make_view() -> PrologueView:
	var view := auto_free(VIEW_SCENE.instantiate()) as PrologueView
	add_child(view)
	view.visible = true
	return view
