extends GdUnitTestSuite

const VIEW_SCENE := preload("res://scenes/views/title_view.tscn")


func test_title_projects_fixed_layout_copy_and_final_resources() -> void:
	var view := _make_view()
	view.apply_snapshot({"phase_id": &"title", "unknown": true})
	var projection := view.get_content_layout_snapshot()

	assert_str(projection["content"]["title"]).is_equal("NBTI Journey")
	assert_str(projection["content"]["slogan"]).is_equal("寻幽探迹，思维奇旅")
	assert_str(projection["content"]["start_command"]).is_equal("启程")
	assert_str(projection["content"]["version"]).is_equal("v0.1.0")
	assert_bool(projection["state"]["active"]).is_true()
	assert_bool(projection["state"]["start_disabled"]).is_false()
	assert_bool(projection["layout"]["canvas"] == Rect2(0, 0, 1280, 720)).is_true()
	assert_bool(projection["layout"]["title_group"] == Rect2(72, 94, 520, 150)).is_true()
	assert_bool(projection["layout"]["start"] == Rect2(72, 548, 240, 56)).is_true()
	assert_str(projection["resource_paths"]["background"]).is_equal(
		"res://assets/backgrounds/journey_map_first_segment.png"
	)
	assert_str(projection["resource_paths"]["font"]).is_equal(
		"res://assets/fonts/NotoSansSC-Regular.ttf"
	)
	assert_str(projection["resource_paths"]["button_atlas"]).is_equal(
		"res://assets/ui/ui_panel_kit.png"
	)
	assert_int(view.find_children("*", "ScrollContainer", true, false).size()).is_equal(0)


func test_start_real_and_simulated_paths_emit_exact_factory_only_when_active() -> void:
	var view := _make_view()
	var events: Array[Dictionary] = []
	view.ui_intent_requested.connect(
		func(event: Dictionary) -> void:
			events.append(event.duplicate(true))
	)
	view.apply_snapshot({"phase_id": &"title"})
	var before := view.get_content_layout_snapshot()
	view.simulate_start()
	view.get_node("StartButton").emit_signal("pressed")

	var expected := JourneyFlowSystem.make_ui_intent(
		JourneyFlowSystem.INTENT_START_JOURNEY
	)
	assert_bool(events == [expected, expected]).is_true()
	assert_bool(view.get_content_layout_snapshot() == before).is_true()

	view.apply_snapshot({"phase_id": &"prologue_1"})
	view.simulate_start()
	view.get_node("StartButton").emit_signal("pressed")
	assert_int(events.size()).is_equal(2)
	assert_bool(view.get_content_layout_snapshot()["state"]["start_disabled"]).is_true()

	var source := FileAccess.get_file_as_string("res://scripts/ui/title_view.gd")
	for forbidden in ["GameWorld", "ECS", "C_Journey", "queue.items", "checkpoint"]:
		assert_bool(source.contains(forbidden)).is_false()


func _make_view() -> TitleView:
	var view := auto_free(VIEW_SCENE.instantiate()) as TitleView
	add_child(view)
	view.visible = true
	return view
