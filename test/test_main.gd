extends GdUnitTestSuite

const MAIN_SCENE := preload("res://scenes/main.tscn")


class E2EEnabledJourneyMain:
	extends JourneyMain

	func _is_e2e_touch_injection_enabled() -> bool:
		return true


class E2EDisabledJourneyMain:
	extends JourneyMain

	func _is_e2e_touch_injection_enabled() -> bool:
		return false


class ScreenTouchInputCapture:
	extends Node

	var events: Array[InputEventScreenTouch] = []

	func _input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			events.append(event)


func after_test() -> void:
	if ECS.world != null:
		ECS.set("world", null)


func test_main_authors_six_stable_views_and_projects_exactly_one() -> void:
	var main := _make_main()
	var projection := main.get_projection_snapshot()
	var paths: Dictionary = projection["view_paths"]

	assert_bool(projection["layout"]["canvas"] == Rect2(0, 0, 1280, 720)).is_true()
	assert_bool(projection["layout"]["views_root"] == Rect2(0, 0, 1280, 720)).is_true()
	assert_int(paths.size()).is_equal(6)
	assert_str(String(projection["state"]["active_view_id"])).is_equal("title")
	assert_int(projection["state"]["visible_view_count"]).is_equal(1)
	assert_array(projection["state"]["visible_views"]).contains_exactly([&"title"])
	for view_id in paths:
		var node := main.get_node(paths[view_id])
		assert_bool(node is Control).is_true()
		assert_bool(node.visible).is_equal(StringName(view_id) == &"title")
	assert_int(main.get_game_world().get_logic_system_count()).is_equal(6)
	assert_bool(projection["layout"]["overlays_root"] == Rect2(0, 0, 1280, 720)).is_true()
	assert_bool(projection["layout"]["persistent_tools"] == Rect2(1008, 0, 224, 48)).is_true()
	assert_bool(projection["layout"]["pause_tool"] == Rect2(1060, 0, 48, 48)).is_true()
	assert_bool(projection["layout"]["mute_tool"] == Rect2(1172, 0, 48, 48)).is_true()
	assert_float(projection["layout"]["mute_tool"].end.x).is_less_equal(1232.0)
	assert_bool(projection["layout"]["pause_tool"].intersects(
		projection["layout"]["mute_tool"]
	)).is_false()
	assert_bool(projection["state"]["persistent_tools_visible"]).is_true()
	assert_int(projection["state"]["modal_overlay_count"]).is_equal(0)
	assert_str(projection["persistent_tools"]["pause_label"]).is_equal("暂停")
	assert_str(projection["persistent_tools"]["mute_label"]).is_equal("有声")
	var pause_tool := main.get_node(
		"SafeCanvas/Overlays/PersistentTools/PauseButton"
	) as Button
	var mute_tool := main.get_node(
		"SafeCanvas/Overlays/PersistentTools/MuteButton"
	) as Button
	for tool in [pause_tool, mute_tool]:
		assert_bool(tool.size == Vector2(48, 48)).is_true()
		assert_int(tool.focus_mode).is_equal(Control.FOCUS_ALL)
		assert_str(tool.tooltip_text).is_not_empty()
		assert_str(tool.accessibility_name).is_not_empty()
		assert_bool(tool.icon is AtlasTexture).is_true()
	assert_int(
		main.get_node("SafeCanvas/Views").find_children(
			"*", "ScrollContainer", true, false
		).size()
	).is_equal(0)


func test_main_keep_aspect_policy_centers_canvas_in_required_viewports() -> void:
	var main := _make_main()
	var policy: Dictionary = main.get_projection_snapshot()["canvas_policy"]
	assert_bool(policy["authored_size"] == Vector2(1280, 720)).is_true()
	assert_str(policy["content_scale_mode"]).is_equal("canvas_items")
	assert_str(policy["content_scale_aspect"]).is_equal("keep")
	assert_bool(policy["matte_color"] == JourneyMain.MATTE_COLOR).is_true()
	assert_bool(policy["rect_1440x900"] == Rect2(0, 45, 1440, 810)).is_true()
	assert_bool(policy["rect_1024x768"] == Rect2(0, 96, 1024, 576)).is_true()
	assert_bool(
		JourneyMain.content_rect_for_viewport(Vector2(1280, 720))
		== Rect2(0, 0, 1280, 720)
	).is_true()


func test_persistent_audio_tool_projects_audible_state_and_unmute_region() -> void:
	var main := _make_main()
	var projection := main.get_projection_snapshot()
	var mute_tool := main.get_node(
		"SafeCanvas/Overlays/PersistentTools/MuteButton"
	) as Button
	var icon := mute_tool.icon as AtlasTexture

	assert_bool(projection["snapshot"]["muted"]).is_false()
	assert_str(projection["persistent_tools"]["mute_label"]).is_equal("有声")
	assert_str(projection["persistent_tools"]["mute_tooltip"]).is_equal("静音")
	assert_str(mute_tool.accessibility_name).is_equal("静音")
	assert_str(icon.atlas.resource_path).is_equal(
		"res://assets/ui/pause_audio_icons.png"
	)
	assert_bool(icon.region == Rect2(352, 143, 106, 98)).is_true()
	assert_bool(
		icon.region == JourneyMain.ICON_REGIONS["unmute"]
	).is_true()


func test_simulate_toggle_mute_projects_muted_state_and_mute_region() -> void:
	var main := _make_main()
	var toggled := main.simulate_toggle_mute()
	var projection := main.get_projection_snapshot()
	var mute_tool := main.get_node(
		"SafeCanvas/Overlays/PersistentTools/MuteButton"
	) as Button
	var icon := mute_tool.icon as AtlasTexture

	assert_bool(toggled["snapshot"]["muted"]).is_true()
	assert_bool(projection["snapshot"]["muted"]).is_true()
	assert_str(projection["persistent_tools"]["mute_label"]).is_equal("已静音")
	assert_str(projection["persistent_tools"]["mute_tooltip"]).is_equal("开启声音")
	assert_str(mute_tool.accessibility_name).is_equal("开启声音")
	assert_str(icon.atlas.resource_path).is_equal(
		"res://assets/ui/pause_audio_icons.png"
	)
	assert_bool(icon.region == Rect2(209, 142, 93, 102)).is_true()
	assert_bool(icon.region == JourneyMain.ICON_REGIONS["mute"]).is_true()


func test_simulate_screen_touch_forwards_exact_events_through_viewport_chain() -> void:
	var main := _make_main(E2EEnabledJourneyMain)
	var capture := ScreenTouchInputCapture.new()
	main.add_child(capture)
	var start_button := main.get_node(
		"SafeCanvas/Views/TitleView/StartButton"
	) as Button
	var gui_events: Array[InputEventScreenTouch] = []
	start_button.gui_input.connect(
		func(event: InputEvent) -> void:
			if event is InputEventScreenTouch:
				gui_events.append(event)
	)
	var touch_position := start_button.get_global_rect().get_center()

	assert_bool(main.simulate_screen_touch(
		touch_position.x, touch_position.y, true, 3
	)).is_true()
	assert_bool(main.simulate_screen_touch(
		touch_position.x, touch_position.y, false, 3
	)).is_true()
	await get_tree().process_frame

	assert_int(capture.events.size()).is_equal(2)
	assert_int(gui_events.size()).is_equal(2)
	for event_index in capture.events.size():
		var event := capture.events[event_index]
		assert_bool(event is InputEventScreenTouch).is_true()
		assert_bool(event.position == touch_position).is_true()
		assert_int(event.index).is_equal(3)
		assert_bool(event.pressed).is_equal(event_index == 0)
		assert_int(event.window_id).is_equal(main.get_window().get_window_id())
	assert_str(String(
		main.get_projection_snapshot()["snapshot"]["phase_id"]
	)).is_equal("prologue_1")


func test_simulate_screen_touch_rejects_production_use_without_dispatch() -> void:
	var main := _make_main(E2EDisabledJourneyMain)
	var capture := ScreenTouchInputCapture.new()
	main.add_child(capture)
	var start_button := main.get_node(
		"SafeCanvas/Views/TitleView/StartButton"
	) as Button
	var touch_position := start_button.get_global_rect().get_center()
	var gui_event_count := 0
	start_button.gui_input.connect(
		func(event: InputEvent) -> void:
			if event is InputEventScreenTouch:
				gui_event_count += 1
	)

	assert_bool(main.simulate_screen_touch(
		touch_position.x, touch_position.y, true
	)).is_false()
	assert_bool(main.simulate_screen_touch(
		touch_position.x, touch_position.y, false
	)).is_false()
	await get_tree().process_frame

	assert_int(capture.events.size()).is_equal(0)
	assert_int(gui_event_count).is_equal(0)
	assert_str(String(
		main.get_projection_snapshot()["snapshot"]["phase_id"]
	)).is_equal("title")


func test_simulate_screen_touch_rejects_invalid_numeric_input() -> void:
	var main := _make_main(E2EEnabledJourneyMain)
	var capture := ScreenTouchInputCapture.new()
	main.add_child(capture)

	assert_bool(main.simulate_screen_touch(NAN, 10.0, true)).is_false()
	assert_bool(main.simulate_screen_touch(10.0, INF, true)).is_false()
	assert_bool(main.simulate_screen_touch(10.0, 20.0, true, -1)).is_false()
	await get_tree().process_frame

	assert_int(capture.events.size()).is_equal(0)


func test_both_routes_use_real_view_commands_and_auto_enter_judgment() -> void:
	for guide_id in [&"azen", &"liqing"]:
		var main := _make_main()
		var forwarded: Array[Dictionary] = []
		main.event_forwarded.connect(
			func(event: Dictionary, _results: Array[Dictionary]) -> void:
				forwarded.append(event.duplicate(true))
		)
		var bundle := JourneyFlowSystem.route_bundle_for_guide(guide_id)

		main.simulate_start()
		_assert_phase_and_view(main, &"prologue_1", &"prologue")
		assert_bool(
			main.get_game_world().get_session_snapshot()["user_gesture_received"]
		).is_true()
		main.simulate_advance_prologue()
		_assert_phase_and_view(main, &"prologue_2", &"prologue")
		main.simulate_advance_prologue()
		_assert_phase_and_view(main, &"map", &"map")

		main.simulate_preselect_guide(guide_id)
		var before_commit := main.get_projection_snapshot()
		assert_str(String(before_commit["snapshot"]["guide_id"])).is_equal("")
		assert_int(before_commit["snapshot"]["method_ids"].size()).is_equal(0)
		assert_str(String(
			before_commit["views"]["map"]["state"]["preselected_guide_id"]
		)).is_equal(String(guide_id))
		main.simulate_confirm_route()
		_assert_phase_and_view(main, &"guide_encounter", &"guide")
		var committed := main.get_projection_snapshot()["snapshot"] as Dictionary
		assert_str(String(committed["guide_id"])).is_equal(String(bundle["guide_id"]))
		assert_str(String(committed["route_id"])).is_equal(String(bundle["route_id"]))
		assert_array(committed["method_ids"]).contains_exactly([bundle["method_id"]])

		main.simulate_continue_guide()
		_assert_phase_and_view(main, &"guide_reward", &"guide")
		var reward_card: Dictionary = main.get_projection_snapshot()["views"]["guide"]["content"]["method_card"]
		assert_bool(reward_card["state"]["reward_valid"]).is_true()
		assert_str(String(reward_card["content"]["method_id"])).is_equal(
			String(bundle["method_id"])
		)
		main.simulate_continue_guide()
		_assert_phase_and_view(main, &"route_travel", &"map")

		var route_frame := main.simulate_route_frame(
			main.get_game_world().get_route_ink_system().route_duration_seconds
		)
		assert_str(String(route_frame["snapshot"]["phase_id"])).is_equal("route_travel")
		assert_bool(route_frame["snapshot"]["route_ink_complete"]).is_true()
		assert_int(route_frame["snapshot"]["queued_intents"].size()).is_equal(1)
		assert_int(route_frame["views"]["map"]["route_points"].size()).is_greater(1)
		_assert_phase_and_view(main, &"route_travel", &"map")

		main.simulate_logic_step()
		_assert_phase_and_view(main, &"scar_gate_initial", &"judgment")
		var initial := main.get_projection_snapshot()["snapshot"] as Dictionary
		assert_str(String(initial["scene_id"])).is_equal("scar_gate")
		assert_array(initial["eligible_method_ids"]).contains_exactly([
			bundle["method_id"]
		])
		assert_int(forwarded.size()).is_equal(6)


func test_main_relays_existing_judgment_lens_outcome_and_note_commands() -> void:
	var main := _make_main()
	_advance_to_initial(main, &"azen")

	main.simulate_preselect_judgment(&"obey_stop")
	assert_str(String(
		main.get_game_world().get_session_snapshot()["pending_action"]
	)).is_equal("obey_stop")
	main.simulate_commit_judgment()
	assert_str(String(
		main.get_game_world().get_session_snapshot()["phase_id"]
	)).is_equal("scar_gate_initial")
	main.simulate_logic_step()
	_assert_phase_and_view(main, &"method_lens", &"judgment")

	main.simulate_activate_method()
	assert_str(String(
		main.get_game_world().get_session_snapshot()["lens_reason_key"]
	)).is_not_empty()
	main.simulate_reveal_perspective()
	assert_bool(
		main.get_game_world().get_session_snapshot()["lens_revealed"]
	).is_true()
	main.simulate_logic_step()
	_assert_phase_and_view(main, &"scar_gate_final", &"judgment")

	main.simulate_preselect_judgment(&"cross_carefully")
	main.simulate_commit_judgment()
	main.simulate_logic_step()
	_assert_phase_and_view(main, &"route_outcome", &"judgment")
	assert_str(String(
		main.get_game_world().get_session_snapshot()["final_action"]
	)).is_equal("cross_carefully")
	main.simulate_complete_route_feedback()
	main.simulate_logic_step()
	_assert_phase_and_view(main, &"travel_note", &"travel_note")
	assert_bool(
		main.get_game_world().get_session_snapshot()["travel_note_fields"].is_empty()
	).is_false()
	main.simulate_restart()
	var restart_request := main.get_projection_snapshot()
	assert_str(String(restart_request["snapshot"]["phase_id"])).is_equal(
		"travel_note"
	)
	assert_bool(restart_request["snapshot"]["paused"]).is_true()
	assert_bool(
		restart_request["snapshot"]["restart_confirmation_open"]
	).is_true()
	assert_int(restart_request["state"]["visible_view_count"]).is_equal(1)
	assert_int(restart_request["state"]["modal_overlay_count"]).is_equal(1)
	main.simulate_cancel_restart()
	assert_bool(
		main.get_projection_snapshot()["snapshot"]["restart_confirmation_open"]
	).is_false()
	main.simulate_continue()
	main.simulate_return_title()
	_assert_phase_and_view(main, &"title", &"title")


func test_pause_isolates_underlying_commands_and_preserves_both_routes() -> void:
	for guide_id in [&"azen", &"liqing"]:
		var main := _make_main()
		main.simulate_start()
		main.simulate_advance_prologue()
		main.simulate_advance_prologue()
		main.simulate_preselect_guide(guide_id)
		main.simulate_confirm_route()
		var before := main.get_projection_snapshot()["snapshot"] as Dictionary
		var rejected: Array[Dictionary] = []
		main.event_rejected.connect(
			func(event: Dictionary, reason: StringName) -> void:
				rejected.append({"event": event, "reason": reason})
		)

		main.simulate_pause()
		var paused := main.get_projection_snapshot()
		assert_bool(paused["snapshot"]["paused"]).is_true()
		assert_str(String(paused["snapshot"]["phase_id"])).is_equal(
			"guide_encounter"
		)
		assert_int(paused["state"]["visible_view_count"]).is_equal(1)
		assert_int(paused["state"]["modal_overlay_count"]).is_equal(1)
		assert_bool(paused["state"]["persistent_tools_visible"]).is_false()
		main.simulate_continue_guide()
		var blocked := main.get_projection_snapshot()["snapshot"] as Dictionary
		assert_str(String(blocked["phase_id"])).is_equal("guide_encounter")
		assert_int(rejected.size()).is_equal(1)
		assert_str(String(rejected[0]["reason"])).is_equal("paused")
		assert_str(String(blocked["guide_id"])).is_equal(String(before["guide_id"]))
		assert_str(String(blocked["route_id"])).is_equal(String(before["route_id"]))
		assert_bool(blocked["method_ids"] == before["method_ids"]).is_true()

		main.simulate_escape()
		var resumed := main.get_projection_snapshot()["snapshot"] as Dictionary
		assert_bool(resumed["paused"]).is_false()
		assert_str(String(resumed["phase_id"])).is_equal("guide_encounter")
		assert_str(String(resumed["route_id"])).is_equal(String(before["route_id"]))


func test_pause_restart_confirmation_cancel_confirm_and_return_title_reset() -> void:
	var main := _make_main()
	main.simulate_start()
	main.simulate_advance_prologue()
	main.simulate_advance_prologue()
	main.simulate_preselect_guide(&"liqing")
	main.simulate_confirm_route()
	main.simulate_pause()
	main.simulate_restart_request()
	var request := main.get_projection_snapshot()["snapshot"] as Dictionary
	assert_str(String(request["phase_id"])).is_equal("guide_encounter")
	assert_str(String(request["guide_id"])).is_equal("liqing")
	assert_bool(request["restart_confirmation_open"]).is_true()

	main.simulate_cancel_restart()
	var canceled := main.get_projection_snapshot()["snapshot"] as Dictionary
	assert_bool(canceled["paused"]).is_true()
	assert_bool(canceled["restart_confirmation_open"]).is_false()
	assert_str(String(canceled["guide_id"])).is_equal("liqing")
	main.simulate_restart_request()
	main.simulate_confirm_restart()
	var restarted := main.get_projection_snapshot()["snapshot"] as Dictionary
	assert_str(String(restarted["phase_id"])).is_equal("prologue_1")
	assert_str(String(restarted["guide_id"])).is_equal("")
	assert_str(String(restarted["route_id"])).is_equal("")
	assert_int(restarted["method_ids"].size()).is_equal(0)
	assert_bool(restarted["paused"]).is_false()

	main.simulate_pause()
	main.simulate_return_title()
	var title := main.get_projection_snapshot()["snapshot"] as Dictionary
	assert_str(String(title["phase_id"])).is_equal("title")
	assert_bool(title["paused"]).is_false()
	assert_bool(title["muted"]).is_false()


func test_persistent_and_modal_mute_share_audio_director_handler() -> void:
	var main := _make_main()
	main.simulate_toggle_mute()
	var persistent := main.get_projection_snapshot()
	assert_bool(persistent["snapshot"]["muted"]).is_true()
	assert_bool(persistent["audio"]["bus_muted"]).is_true()
	assert_str(persistent["persistent_tools"]["mute_label"]).is_equal("已静音")

	main.simulate_pause()
	var paused := main.get_projection_snapshot()
	assert_bool(paused["audio"]["ducked"]).is_true()
	assert_bool(paused["pause_overlay"]["state"]["muted"]).is_true()
	main.simulate_toggle_mute()
	var unmuted := main.get_projection_snapshot()
	assert_bool(unmuted["snapshot"]["muted"]).is_false()
	assert_bool(unmuted["audio"]["bus_muted"]).is_false()
	assert_bool(unmuted["audio"]["ducked"]).is_true()
	assert_str(unmuted["pause_overlay"]["content"]["mute"]).is_equal("有声")
	main.simulate_continue()
	assert_bool(main.get_projection_snapshot()["audio"]["ducked"]).is_false()


func test_main_unlocks_audio_and_starts_timing_only_after_journey_start() -> void:
	var main := _make_main()
	var initial := main.get_projection_snapshot()
	assert_bool(initial["audio"]["unlocked"]).is_false()
	assert_bool(initial["audio"]["ambient_requested"]).is_false()
	assert_bool(initial["timing"]["started"]).is_false()
	assert_bool(main.get_timing_probe() is JourneyTimingProbe).is_true()
	var timing_node: Node = main.get_timing_probe()
	assert_bool(timing_node is Control).is_false()

	main.simulate_toggle_mute()
	assert_bool(main.get_projection_snapshot()["audio"]["unlocked"]).is_false()
	main.simulate_toggle_mute()
	var started := main.simulate_start()
	assert_bool(started["snapshot"]["user_gesture_received"]).is_true()
	assert_bool(started["audio"]["unlocked"]).is_true()
	assert_bool(started["audio"]["ambient_requested"]).is_true()
	assert_bool(started["timing"]["started"]).is_true()
	assert_bool(started["timing"]["finished"]).is_false()


func test_real_main_path_emits_six_cue_classes_and_one_timing_record() -> void:
	var main := _make_main()
	_advance_to_initial(main, &"azen")
	main.simulate_preselect_judgment(&"obey_stop")
	main.simulate_commit_judgment()
	main.simulate_logic_step()
	main.simulate_activate_method()
	main.simulate_reveal_perspective()
	main.simulate_logic_step()
	main.simulate_preselect_judgment(&"cross_carefully")
	main.simulate_commit_judgment()
	main.simulate_logic_step()
	main.simulate_complete_route_feedback()
	main.simulate_logic_step()

	var completed := main.get_projection_snapshot()
	assert_str(String(completed["snapshot"]["phase_id"])).is_equal("travel_note")
	assert_int(completed["audio"]["cue_history"].size()).is_equal(7)
	var counts: Dictionary = completed["audio"]["session_cue_counts"]
	for cue_id in AudioDirector.CUE_IDS:
		assert_int(counts[cue_id]).is_greater(0)
	assert_int(counts[AudioDirector.CUE_DECISION_STAMP]).is_equal(2)
	assert_bool(completed["timing"]["finished"]).is_true()
	assert_bool(completed["timing"]["last_record"].is_empty()).is_false()
	assert_bool(completed["timing"]["within_budget"]).is_true()

	main.simulate_return_title()
	var title := main.get_projection_snapshot()
	assert_bool(title["audio"]["unlocked"]).is_true()
	assert_bool(title["audio"]["ambient_requested"]).is_false()


func test_main_source_uses_public_world_interfaces_without_component_access() -> void:
	var source := FileAccess.get_file_as_string("res://scripts/ui/main.gd")
	var scene_source := FileAccess.get_file_as_string("res://scenes/main.tscn")
	for forbidden in [
		"C_Journey", "C_Route", "C_Method", "queue.items", "Input.is_action",
		"enqueue_ui_intent", "enqueue_checkpoint", "enqueue_judgment_intent",
		"enqueue_lens_intent", "enqueue_route_outcome_intent",
	]:
		assert_bool(source.contains(forbidden)).is_false()
	for scene_path in [
		"title_view.tscn", "prologue_view.tscn", "journey_map_view.tscn",
		"guide_encounter_view.tscn", "judgment_view.tscn", "travel_note_view.tscn",
	]:
		assert_bool(scene_source.contains(scene_path)).is_true()
	assert_bool(scene_source.contains("pause_overlay.tscn")).is_true()
	assert_bool(scene_source.find("[node name=\"Overlays\"") > scene_source.find(
		"[node name=\"Views\""
	)).is_true()


func _make_main(script_override: Script = null) -> JourneyMain:
	var instance := MAIN_SCENE.instantiate()
	if script_override != null:
		instance.set_script(script_override)
	var main := auto_free(instance) as JourneyMain
	add_child(main)
	main.set_process(false)
	main.get_game_world().set_process(false)
	main.project_current_snapshot()
	return main


func _advance_to_initial(main: JourneyMain, guide_id: StringName) -> void:
	main.simulate_start()
	main.simulate_advance_prologue()
	main.simulate_advance_prologue()
	main.simulate_preselect_guide(guide_id)
	main.simulate_confirm_route()
	main.simulate_continue_guide()
	main.simulate_continue_guide()
	main.simulate_route_frame(
		main.get_game_world().get_route_ink_system().route_duration_seconds
	)
	main.simulate_logic_step()
	_assert_phase_and_view(main, &"scar_gate_initial", &"judgment")


func _assert_phase_and_view(
	main: JourneyMain,
	expected_phase: StringName,
	expected_view: StringName
) -> void:
	var projection := main.get_projection_snapshot()
	assert_str(String(projection["snapshot"]["phase_id"])).is_equal(
		String(expected_phase)
	)
	assert_str(String(projection["state"]["active_view_id"])).is_equal(
		String(expected_view)
	)
	assert_int(projection["state"]["visible_view_count"]).is_equal(1)
	assert_array(projection["state"]["visible_views"]).contains_exactly([
		expected_view
	])
