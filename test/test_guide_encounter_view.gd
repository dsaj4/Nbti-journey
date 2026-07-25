extends GdUnitTestSuite

const VIEW_SCENE := preload("res://scenes/views/guide_encounter_view.tscn")
const GUIDE_ART := {
	&"azen": {
		"neutral": "res://assets/characters/azen_neutral.png",
		"method": "res://assets/characters/azen_method.png",
	},
	&"liqing": {
		"neutral": "res://assets/characters/liqing_neutral.png",
		"method": "res://assets/characters/liqing_method.png",
	},
}


func test_both_routes_share_geometry_and_project_exact_guide_reward_card() -> void:
	var reward_projections: Array[Dictionary] = []
	for guide_id in [&"azen", &"liqing"]:
		var view := _make_view()
		var bundle := JourneyFlowSystem.route_bundle_for_guide(guide_id)
		var definition := _repository().get_method_definition(bundle["method_id"])
		var chrome := JourneyMapView.guide_chrome_for(guide_id)
		view.apply_snapshot(_snapshot(guide_id, &"guide_encounter"))
		var encounter := view.get_content_layout_snapshot()

		assert_bool(encounter["state"]["valid"]).is_true()
		assert_bool(encounter["state"]["reward_phase"]).is_false()
		assert_bool(encounter["state"]["method_card_visible"]).is_false()
		assert_str(encounter["content"]["guide"]).is_equal(definition.guide_name)
		assert_str(encounter["content"]["profession"]).is_equal(chrome["profession"])
		assert_str(encounter["content"]["method"]).is_equal(definition.title)
		assert_str(encounter["content"]["action"]).is_equal(chrome["action"])
		assert_str(encounter["resource_paths"]["guide_art"]).is_equal(
			GUIDE_ART[guide_id]["neutral"]
		)
		assert_bool(encounter["layout"]["guide_art"] == Rect2(170, 158, 300, 324)).is_true()
		assert_bool(encounter["layout"]["method_card"] == Rect2(850, 150, 260, 360)).is_true()

		view.apply_snapshot(_snapshot(guide_id, &"guide_reward"))
		var reward := view.get_content_layout_snapshot()
		reward_projections.append(reward)
		var card: Dictionary = reward["content"]["method_card"]
		assert_bool(reward["state"]["reward_phase"]).is_true()
		assert_bool(reward["state"]["method_card_visible"]).is_true()
		assert_str(reward["resource_paths"]["guide_art"]).is_equal(
			GUIDE_ART[guide_id]["method"]
		)
		assert_str(reward["content"]["continue_command"]).is_equal("前往缺刻关")
		assert_bool(card["state"]["reward_valid"]).is_true()
		assert_bool(card["state"]["eligibility_valid"]).is_false()
		assert_str(card["content"]["title"]).is_equal(definition.title)
		assert_str(card["content"]["reveal_text"]).is_equal("已获得")

	assert_bool(reward_projections[0]["layout"] == reward_projections[1]["layout"]).is_true()
	assert_bool(reward_projections[0]["tree"] == reward_projections[1]["tree"]).is_true()


func test_encounter_copy_and_focused_command_keep_readable_contrast() -> void:
	var view := _make_view()
	view.apply_snapshot(_snapshot(&"azen", &"guide_encounter"))
	var surface := view.get_node("EncounterCopySurface") as ColorRect
	var copy := view.get_node("EncounterCopy") as Label
	var command := view.get_node("ContinueButton") as Button

	assert_bool(surface.get_rect() == Rect2(64, 472, 552, 178)).is_true()
	assert_bool(surface.get_rect().encloses(copy.get_rect())).is_true()
	assert_float(surface.color.a).is_greater_equal(0.899)
	assert_int(surface.get_index()).is_less(copy.get_index())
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


func test_two_continue_commands_emit_exact_authoritative_checkpoints() -> void:
	var view := _make_view()
	var events: Array[Dictionary] = []
	view.checkpoint_requested.connect(
		func(event: Dictionary) -> void:
			events.append(event.duplicate(true))
	)
	view.apply_snapshot(_snapshot(&"azen", &"guide_encounter"))
	var before := view.get_content_layout_snapshot()
	view.simulate_continue()
	assert_bool(view.get_content_layout_snapshot() == before).is_true()
	view.apply_snapshot(_snapshot(&"azen", &"guide_reward"))
	view.get_node("ContinueButton").emit_signal("pressed")

	assert_bool(events == [
		JourneyFlowSystem.make_checkpoint(
			JourneyFlowSystem.CHECKPOINT_GUIDE_ENCOUNTER_COMPLETED,
			{"guide_id": &"azen"}
		),
		JourneyFlowSystem.make_checkpoint(
			JourneyFlowSystem.CHECKPOINT_GUIDE_REWARD_COMPLETED,
			{"method_id": &"wenxi"}
		),
	]).is_true()


func test_invalid_pairing_hides_all_commands_and_sources_are_projection_only() -> void:
	var view := _make_view()
	var invalid := _snapshot(&"azen", &"guide_reward")
	invalid["route_id"] = &"liqing_route"
	invalid["method_ids"] = [&"wenxi", &"yanhen"]
	view.apply_snapshot(invalid)
	var projection := view.get_content_layout_snapshot()

	assert_bool(projection["state"]["valid"]).is_false()
	assert_bool(projection["state"]["guide_visible"]).is_false()
	assert_bool(projection["state"]["method_card_visible"]).is_false()
	assert_bool(projection["state"]["continue_disabled"]).is_true()
	var events: Array[Dictionary] = []
	view.checkpoint_requested.connect(
		func(event: Dictionary) -> void:
			events.append(event)
	)
	view.simulate_continue()
	assert_int(events.size()).is_equal(0)
	assert_int(view.find_children("*", "ScrollContainer", true, false).size()).is_equal(0)

	var sources := (
		FileAccess.get_file_as_string("res://scripts/ui/guide_encounter_view.gd")
		+ FileAccess.get_file_as_string("res://scenes/views/guide_encounter_view.tscn")
	)
	for forbidden in [
		"GameWorld", "ECS", "C_Journey", "queue.items", "ScrollContainer",
		"score", "diagnosis", "rarity", "damage", ".godotmaker/", "references/",
	]:
		assert_bool(sources.contains(forbidden)).is_false()


func _make_view() -> GuideEncounterView:
	var view := auto_free(VIEW_SCENE.instantiate()) as GuideEncounterView
	add_child(view)
	view.visible = true
	return view


func _snapshot(guide_id: StringName, phase_id: StringName) -> Dictionary:
	var bundle := JourneyFlowSystem.route_bundle_for_guide(guide_id)
	return {
		"phase_id": phase_id,
		"guide_id": bundle["guide_id"],
		"route_id": bundle["route_id"],
		"method_ids": [bundle["method_id"]],
		"eligibility_scene_id": &"",
		"eligible_method_ids": [],
		"reason_copy_keys": {},
	}


func _repository() -> ContentRepository:
	var repository := ContentRepository.new()
	assert_bool(repository.load_all()).override_failure_message(
		"\n".join(repository.get_errors())
	).is_true()
	return repository
