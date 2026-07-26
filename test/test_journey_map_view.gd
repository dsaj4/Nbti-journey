extends GdUnitTestSuite

const VIEW_SCENE := preload("res://scenes/views/journey_map_view.tscn")
const EMBLEMS := {
	&"wenxi": "res://assets/cards/wenxi_emblem.png",
	&"yanhen": "res://assets/cards/yanhen_emblem.png",
}


func test_map_selection_shows_both_informed_guides_in_fixed_regions() -> void:
	var view := _make_view()
	view.apply_snapshot(_map_snapshot())
	var projection := view.get_content_layout_snapshot()
	var repository := _repository()
	var guides: Dictionary = projection["content"]["guides"]

	for guide_id in [&"azen", &"liqing"]:
		var bundle := JourneyFlowSystem.route_bundle_for_guide(guide_id)
		var definition := repository.get_method_definition(bundle["method_id"])
		var chrome := JourneyMapView.guide_chrome_for(guide_id)
		assert_str(guides[guide_id]["guide"]).is_equal(definition.guide_name)
		assert_str(guides[guide_id]["profession"]).is_equal(chrome["profession"])
		assert_str(guides[guide_id]["method"]).is_equal(definition.title)
		assert_str(guides[guide_id]["action"]).is_equal(chrome["action"])
		assert_bool(projection["content"]["%s_choice" % guide_id].contains(
			definition.title
		)).is_true()

	assert_bool(projection["state"]["selection_active"]).is_true()
	assert_bool(projection["state"]["confirm_disabled"]).is_true()
	assert_bool(projection["state"]["gate_open"]).is_false()
	assert_bool(projection["layout"]["canvas"] == Rect2(0, 0, 1280, 720)).is_true()
	assert_bool(projection["layout"]["map_region"] == Rect2(0, 0, 1280, 504)).is_true()
	assert_bool(projection["layout"]["information_band"] == Rect2(0, 504, 1280, 216)).is_true()
	assert_bool(
		projection["layout"]["confirm"] == Rect2(996, 598, 220, 52)
	).override_failure_message(str(projection["layout"]["confirm"])).is_true()
	assert_str(projection["resource_paths"]["map_atlas"]).is_equal(
		"res://assets/ui/map_ui_atlas.png"
	)
	for button_path in [
		"InformationBand/AzenChoiceButton",
		"InformationBand/LiqingChoiceButton",
	]:
		var button := view.get_node(button_path) as Button
		for color_name in [
			&"font_color",
			&"font_focus_color",
			&"font_hover_color",
			&"font_pressed_color",
		]:
			var state_color := button.get_theme_color(color_name)
			assert_float(state_color.r).is_less(0.12)
			assert_float(state_color.g).is_less(0.2)
			assert_float(state_color.a).is_equal(1.0)
	for label_path in [
		"MapRegion/AzenNode/NameLabel",
		"MapRegion/LiqingNode/NameLabel",
		"MapRegion/ScarGateNode/NameLabel",
	]:
		var node_label := view.get_node(label_path) as Label
		assert_int(node_label.get_theme_constant("outline_size")).is_equal(4)
		assert_float(
			node_label.get_theme_color("font_outline_color").a
		).is_greater_equal(0.98)
	assert_int(view.find_children("*", "ScrollContainer", true, false).size()).is_equal(0)


func test_local_preselection_never_commits_and_repeated_snapshot_preserves_it() -> void:
	var view := _make_view()
	var events: Array[Dictionary] = []
	view.ui_intent_requested.connect(
		func(event: Dictionary) -> void:
			events.append(event.duplicate(true))
	)
	var snapshot := _map_snapshot()
	view.apply_snapshot(snapshot)
	view.simulate_preselect_guide(&"liqing")
	var preselected := view.get_content_layout_snapshot()

	assert_int(events.size()).is_equal(0)
	assert_str(String(preselected["state"]["preselected_guide_id"])).is_equal("liqing")
	assert_str(String(preselected["state"]["guide_id"])).is_equal("")
	assert_str(String(preselected["state"]["route_id"])).is_equal("")
	assert_int(preselected["state"]["method_ids"].size()).is_equal(0)
	assert_bool(preselected["state"]["confirm_disabled"]).is_false()

	view.apply_snapshot(snapshot.duplicate(true))
	assert_str(String(
		view.get_content_layout_snapshot()["state"]["preselected_guide_id"]
	)).is_equal("liqing")
	view.simulate_confirm_route()
	var expected := JourneyFlowSystem.make_ui_intent(
		JourneyFlowSystem.INTENT_COMMIT_ROUTE,
		JourneyFlowSystem.route_bundle_for_guide(&"liqing")
	)
	assert_bool(events == [expected]).is_true()
	assert_str(String(
		view.get_content_layout_snapshot()["state"]["guide_id"]
	)).is_equal("")


func test_route_travel_projects_one_line_exact_held_method_and_same_geometry() -> void:
	var projections: Array[Dictionary] = []
	for guide_id in [&"azen", &"liqing"]:
		var view := _make_view()
		var bundle := JourneyFlowSystem.route_bundle_for_guide(guide_id)
		var snapshot := _map_snapshot()
		snapshot.merge({
			"phase_id": &"route_travel",
			"guide_id": bundle["guide_id"],
			"route_id": bundle["route_id"],
			"method_ids": [bundle["method_id"]],
			"route_ink_progress": 0.65,
			"route_ink_complete": false,
		}, true)
		view.apply_snapshot(snapshot)
		var projection := view.get_content_layout_snapshot()
		projections.append(projection)

		assert_bool(projection["state"]["selection_active"]).is_false()
		assert_bool(projection["state"]["held_method_visible"]).is_true()
		assert_bool(projection["state"]["gate_open"]).is_true()
		assert_str(projection["resource_paths"]["held_emblem"]).is_equal(
			EMBLEMS[bundle["method_id"]]
		)
		assert_int(projection["route_points"].size()).is_greater(1)
		assert_int(view.find_children("*", "Line2D", true, false).size()).is_equal(1)
		assert_bool(view.get_node("MapRegion/AzenNode").visible).is_true()
		assert_bool(view.get_node("MapRegion/LiqingNode").visible).is_true()

	var first_layout: Dictionary = projections[0]["layout"].duplicate(true)
	var second_layout: Dictionary = projections[1]["layout"].duplicate(true)
	var first_marker: Rect2 = first_layout["current_marker"]
	var second_marker: Rect2 = second_layout["current_marker"]
	first_layout.erase("current_marker")
	second_layout.erase("current_marker")
	assert_bool(first_layout == second_layout).is_true()
	assert_bool(first_marker.size == Vector2(29, 29)).is_true()
	assert_bool(second_marker.size == Vector2(29, 29)).is_true()
	assert_bool(first_marker.position != second_marker.position).is_true()
	assert_bool(projections[0]["tree"] == projections[1]["tree"]).is_true()

	var invalid_view := _make_view()
	var invalid := _map_snapshot()
	invalid.merge({
		"phase_id": &"route_travel",
		"guide_id": &"azen",
		"route_id": &"azen_route",
		"method_ids": [&"wenxi", &"yanhen"],
		"route_ink_progress": 0.5,
	}, true)
	invalid_view.apply_snapshot(invalid)
	var invalid_projection := invalid_view.get_content_layout_snapshot()
	assert_bool(invalid_projection["state"]["held_method_visible"]).is_false()
	assert_bool(invalid_projection["state"]["gate_open"]).is_false()


func test_node_breathing_has_exact_extrema_half_second_samples_and_wraps() -> void:
	var view := _make_view()
	view.apply_snapshot(_map_snapshot())
	var motion: Dictionary = view.get_content_layout_snapshot()["state"]["motion"]
	assert_float(motion["opacity"]).is_equal_approx(0.8, 0.0001)

	view.simulate_advance_motion(0.6)
	motion = view.get_content_layout_snapshot()["state"]["motion"]
	assert_float(motion["opacity"]).is_equal_approx(1.0, 0.0001)

	view.simulate_advance_motion(1.2)
	motion = view.get_content_layout_snapshot()["state"]["motion"]
	assert_float(motion["opacity"]).is_equal_approx(0.6, 0.0001)

	view.simulate_advance_motion(0.6)
	motion = view.get_content_layout_snapshot()["state"]["motion"]
	assert_float(motion["elapsed"]).is_equal_approx(0.0, 0.0001)
	assert_float(motion["opacity"]).is_equal_approx(0.8, 0.0001)

	view.simulate_advance_motion(0.5)
	motion = view.get_content_layout_snapshot()["state"]["motion"]
	assert_float(motion["opacity"]).is_equal_approx(0.9932, 0.0001)
	view.simulate_advance_motion(0.5)
	motion = view.get_content_layout_snapshot()["state"]["motion"]
	assert_float(motion["opacity"]).is_equal_approx(0.9, 0.0001)
	view.simulate_advance_motion(0.5)
	motion = view.get_content_layout_snapshot()["state"]["motion"]
	assert_float(motion["opacity"]).is_equal_approx(0.6586, 0.0001)


func test_node_breathing_preserves_layout_targets_and_inactive_guides() -> void:
	var view := _make_view()
	var snapshot := _map_snapshot()
	view.apply_snapshot(snapshot)
	var before := view.get_content_layout_snapshot()
	view.simulate_advance_motion(0.6)
	var moving := view.get_content_layout_snapshot()
	var motion: Dictionary = moving["state"]["motion"]
	assert_bool(motion["active"]).is_true()
	assert_float(motion["opacity"]).is_between(0.6, 1.0)
	assert_bool(motion["targets"] == ["azen_node", "liqing_node"]).is_true()
	assert_bool(moving["layout"] == before["layout"]).is_true()

	var elapsed := float(motion["elapsed"])
	view.apply_snapshot(snapshot.duplicate(true))
	assert_float(
		view.get_content_layout_snapshot()["state"]["motion"]["elapsed"]
	).is_equal_approx(elapsed, 0.0001)

	var inactive := _map_snapshot()
	inactive["phase_id"] = &"scar_gate_initial"
	view.apply_snapshot(inactive)
	var settled := view.get_content_layout_snapshot()
	assert_bool(settled["state"]["motion"]["active"]).is_false()
	assert_bool(settled["state"]["motion"]["targets"].is_empty()).is_true()
	assert_float(settled["state"]["motion"]["opacity"]).is_equal_approx(1.0, 0.0001)
	assert_float((view.get_node("MapRegion/AzenNode/Icon") as TextureRect).self_modulate.a).is_equal(1.0)
	assert_float((view.get_node("MapRegion/LiqingNode/Icon") as TextureRect).self_modulate.a).is_equal(1.0)
	assert_bool(settled["layout"] == before["layout"]).is_true()


func test_map_sources_use_projection_boundaries_and_named_atlas_regions() -> void:
	var script_source := FileAccess.get_file_as_string(
		"res://scripts/ui/journey_map_view.gd"
	)
	var scene_source := FileAccess.get_file_as_string(
		"res://scenes/views/journey_map_view.tscn"
	)
	for forbidden in [
		"GameWorld", "ECS", "C_Journey", "queue.items", "checkpoint",
		"ScrollContainer", ".godotmaker/", "references/",
	]:
		assert_bool((script_source + scene_source).contains(forbidden)).is_false()
	for region_name in [
		"guide_azen", "guide_liqing", "gate_locked", "gate_open",
		"current_marker", "button_surface", "focus_frame", "selected_frame",
	]:
		assert_bool(scene_source.contains("AtlasTexture_%s" % region_name)).is_true()
	assert_bool(scene_source.contains("texture = ExtResource(\"4_map_atlas\")")).is_false()


func _make_view() -> JourneyMapView:
	var view := auto_free(VIEW_SCENE.instantiate()) as JourneyMapView
	add_child(view)
	view.visible = true
	return view


func _map_snapshot() -> Dictionary:
	return {
		"entity_id": "journey_session",
		"phase_id": &"map",
		"guide_id": &"",
		"route_id": &"",
		"method_ids": [],
		"route_ink_progress": 0.0,
		"route_ink_complete": false,
	}


func _repository() -> ContentRepository:
	var repository := ContentRepository.new()
	assert_bool(repository.load_all()).override_failure_message(
		"\n".join(repository.get_errors())
	).is_true()
	return repository
