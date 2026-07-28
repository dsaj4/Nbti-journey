extends GdUnitTestSuite

const VIEW_SCENE := preload("res://scenes/views/judgment_view.tscn")
const EVIDENCE_PATHS := {
	&"wenxi": [
		"res://assets/props/scar_gate_stele.png",
		"res://assets/props/scar_gate_recarving.png",
	],
	&"yanhen": [
		"res://assets/props/scar_gate_ledger.png",
		"res://assets/props/scar_gate_footprints.png",
	],
}


func test_view_loads_exact_authored_content_in_required_order() -> void:
	var view := _make_view()
	var snapshot := view.get_content_layout_snapshot()
	var content: Dictionary = snapshot["content"]
	var scene := _authored_scene()
	var expected_labels: Array[String] = []
	for action_id in ChoiceCommitControl.ACTION_IDS:
		expected_labels.append(String(scene.action_labels[action_id]))

	assert_bool(content["loaded"]).is_true()
	assert_int(content["errors"].size()).is_equal(0)
	assert_str(String(content["scene_id"])).is_equal(String(scene.scene_id))
	assert_str(content["stage_label"]).is_equal("初次判断")
	assert_str(content["title"]).is_equal(scene.title)
	assert_str(content["common_fact"]).is_equal(scene.common_fact)
	assert_str(content["conflict"]).is_equal(scene.conflict)
	assert_bool(content["action_ids"] == ChoiceCommitControl.ACTION_IDS).is_true()
	assert_bool(content["action_labels"] == expected_labels).is_true()


func test_view_exposes_exact_layer_order_and_fixed_layout_snapshot() -> void:
	var view := _make_view()
	var snapshot := view.get_content_layout_snapshot()
	var content: Dictionary = snapshot["content"]
	var layout: Dictionary = snapshot["layout"]

	assert_bool(content["background_layers"] == [
		"res://assets/backgrounds/scar_gate_far.png",
		"res://assets/backgrounds/scar_gate_mid.png",
		"res://assets/backgrounds/scar_gate_foreground.png",
	]).is_true()
	assert_bool(content["atmosphere_layers"] == [
		"res://assets/backgrounds/scar_gate_far.png",
		"res://assets/backgrounds/scar_gate_mid.png",
	]).is_true()
	assert_bool(layout["canvas"] == Rect2(0, 0, 1280, 720)).is_true()
	assert_bool(layout["scenic_region"] == Rect2(0, 0, 704, 720)).is_true()
	assert_bool(layout["scenic_atmosphere"] == Rect2(0, 0, 704, 720)).is_true()
	assert_bool(layout["information_region"] == Rect2(704, 0, 576, 720)).is_true()
	assert_bool(
		layout["stage_label"] == Rect2(742, 16, 120, 27)
	).override_failure_message(
		"actual StageLabel rect: %s" % layout["stage_label"]
	).is_true()
	assert_bool(layout["heading"] == Rect2(752, 48, 480, 54)).is_true()
	assert_bool(layout["fact_conflict"] == Rect2(742, 120, 500, 180)).is_true()
	assert_bool(layout["choice_group"] == Rect2(742, 366, 500, 188)).is_true()
	assert_bool(layout["choice_rows"] == [
		Rect2(742, 366, 500, 52),
		Rect2(742, 434, 500, 52),
		Rect2(742, 502, 500, 52),
	]).is_true()
	assert_bool(layout["commit"] == Rect2(882, 574, 220, 52)).is_true()
	assert_bool(layout["initial_strip"] == Rect2(742, 312, 500, 42)).is_true()
	assert_bool(layout["reason_band"] == Rect2(742, 366, 500, 92)).is_true()
	assert_bool(
		layout["observation_question_band"] == Rect2(742, 470, 500, 208)
	).is_true()
	assert_bool(layout["method_card"] == Rect2(436, 336, 260, 360)).is_true()
	assert_bool(layout["evidence_layer"] == Rect2(8, 420, 420, 260)).is_true()
	var initial_state: Dictionary = snapshot["state"]
	assert_bool(initial_state["choice_visible"]).is_true()
	assert_bool(initial_state["initial_strip_visible"]).is_false()
	assert_bool(initial_state["reason_visible"]).is_false()
	assert_bool(initial_state["observation_question_visible"]).is_false()
	assert_bool(initial_state["method_card_visible"]).is_false()
	assert_bool(initial_state["evidence_visible"]).is_false()

	var stage_rect: Rect2 = layout["stage_label"]
	var reserved_tools := Rect2(1168, 0, 112, 56)
	assert_bool(stage_rect.intersects(layout["heading"])).is_false()
	assert_bool(stage_rect.intersects(layout["fact_conflict"])).is_false()
	assert_bool(stage_rect.intersects(reserved_tools)).is_false()
	view.apply_snapshot(_snapshot(&"defer_judgment"))
	assert_bool(
		view.get_content_layout_snapshot()["layout"]["stage_label"] == stage_rect
	).is_true()

	var stage_label := view.get_node("InformationRegion/StageLabel") as Label
	assert_int(stage_label.get_theme_font_size("font_size")).is_greater_equal(18)
	assert_str(stage_label.get_theme_font("font").resource_path).is_equal(
		"res://assets/fonts/NotoSansSC-Regular.ttf"
	)
	assert_int(
		stage_label.get_theme_font("font").get_spacing(TextServer.SPACING_GLYPH)
	).is_equal(0)


func test_scenic_motion_is_bounded_and_parent_hook_advances_child_reveals() -> void:
	var view := _make_view()
	var before := view.get_content_layout_snapshot()
	var atmosphere := view.get_node("ScenicAtmosphere") as Control
	assert_bool(atmosphere.clip_contents).is_true()
	assert_int(atmosphere.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)

	var initial_motion: Dictionary = before["state"]["presentation_motion"]
	assert_float(initial_motion["atmosphere_cycle"]).is_equal_approx(7.2, 0.0001)
	assert_float(initial_motion["fog_offset"]).is_equal_approx(0.0, 0.001)
	assert_float(initial_motion["light_offset"]).is_equal_approx(0.0, 0.001)
	assert_float(initial_motion["fog_opacity"]).is_equal_approx(0.10, 0.0001)
	assert_float(initial_motion["light_opacity"]).is_equal_approx(0.03, 0.0001)

	view.simulate_advance_presentation(1.8)
	var moving := view.get_content_layout_snapshot()
	var motion: Dictionary = moving["state"]["presentation_motion"]
	assert_bool(motion["atmosphere_active"]).is_true()
	assert_float(motion["fog_offset"]).is_equal_approx(42.0, 0.001)
	assert_float(motion["light_offset"]).is_equal_approx(-26.0, 0.001)
	assert_float(motion["fog_opacity"]).is_equal_approx(0.07, 0.0001)
	assert_float(motion["light_opacity"]).is_equal_approx(0.055, 0.0001)
	assert_bool(moving["layout"] == before["layout"]).is_true()

	view.simulate_advance_presentation(1.8)
	var inverse_light := view.get_content_layout_snapshot()
	var inverse_motion: Dictionary = inverse_light["state"]["presentation_motion"]
	assert_float(inverse_motion["fog_offset"]).is_equal_approx(0.0, 0.001)
	assert_float(inverse_motion["light_offset"]).is_equal_approx(0.0, 0.001)
	assert_float(inverse_motion["fog_opacity"]).is_equal_approx(0.04, 0.0001)
	assert_float(inverse_motion["light_opacity"]).is_equal_approx(0.08, 0.0001)
	assert_bool(inverse_light["layout"] == before["layout"]).is_true()

	view.simulate_advance_presentation(1.8)
	var opposite := view.get_content_layout_snapshot()
	var opposite_motion: Dictionary = opposite["state"]["presentation_motion"]
	assert_float(opposite_motion["fog_offset"]).is_equal_approx(-42.0, 0.001)
	assert_float(opposite_motion["light_offset"]).is_equal_approx(26.0, 0.001)
	assert_float(opposite_motion["fog_opacity"]).is_equal_approx(0.07, 0.0001)
	assert_float(opposite_motion["light_opacity"]).is_equal_approx(0.055, 0.0001)
	assert_bool(opposite["layout"] == before["layout"]).is_true()

	view.apply_snapshot(_lens_snapshot(&"wenxi", true, true))
	var reveal_before: Dictionary = (
		view.get_content_layout_snapshot()["state"]["presentation_motion"]
	)
	view.simulate_advance_presentation(0.2)
	var reveal_after: Dictionary = (
		view.get_content_layout_snapshot()["state"]["presentation_motion"]
	)
	assert_float(reveal_after["method_card"]["progress"]).is_greater(
		float(reveal_before["method_card"]["progress"])
	)
	assert_float(reveal_after["evidence"]["progress"]).is_greater(
		float(reveal_before["evidence"]["progress"])
	)
	assert_bool(
		view.get_content_layout_snapshot()["layout"] == before["layout"]
	).is_true()


func test_atmosphere_has_exact_half_second_samples_and_inactive_reset() -> void:
	var view := _make_view()
	var baseline_layout: Dictionary = (
		view.get_content_layout_snapshot()["layout"].duplicate(true)
	)
	var expected_samples: Array[Dictionary] = [
		{"fog": 0.0, "light": 0.0, "fog_alpha": 0.10, "light_alpha": 0.03},
		{"fog": 17.7500, "light": -10.9881, "fog_alpha": 0.097189, "light_alpha": 0.032342},
		{"fog": 32.1739, "light": -19.9172, "fog_alpha": 0.089284, "light_alpha": 0.038930},
		{"fog": 40.5689, "light": -25.1141, "fog_alpha": 0.077765, "light_alpha": 0.048530},
	]
	var actual_samples: Array[Dictionary] = []

	for index in expected_samples.size():
		var projection := view.get_content_layout_snapshot()
		var motion: Dictionary = projection["state"]["presentation_motion"]
		var expected: Dictionary = expected_samples[index]
		actual_samples.append(motion.duplicate(true))
		assert_float(motion["fog_offset"]).is_equal_approx(expected["fog"], 0.001)
		assert_float(motion["light_offset"]).is_equal_approx(expected["light"], 0.001)
		assert_float(motion["fog_opacity"]).is_equal_approx(
			expected["fog_alpha"], 0.0001
		)
		assert_float(motion["light_opacity"]).is_equal_approx(
			expected["light_alpha"], 0.0001
		)
		assert_bool(projection["layout"] == baseline_layout).is_true()
		if index < expected_samples.size() - 1:
			view.simulate_advance_presentation(0.5)

	for index in range(1, actual_samples.size()):
		var previous: Dictionary = actual_samples[index - 1]
		var current: Dictionary = actual_samples[index]
		assert_float(absf(
			float(current["fog_offset"]) - float(previous["fog_offset"])
		)).is_greater(8.3)
		assert_float(absf(
			float(current["light_offset"]) - float(previous["light_offset"])
		)).is_greater(5.1)
		assert_float(absf(
			float(current["fog_opacity"]) - float(previous["fog_opacity"])
		)).is_greater(0.0027)
		assert_float(absf(
			float(current["light_opacity"]) - float(previous["light_opacity"])
		)).is_greater(0.0022)

	var inactive_snapshot := _snapshot()
	inactive_snapshot["phase_id"] = &"map"
	view.apply_snapshot(inactive_snapshot)
	var reset_projection := view.get_content_layout_snapshot()
	var reset_motion: Dictionary = reset_projection["state"]["presentation_motion"]
	var fog := view.get_node("ScenicAtmosphere/FogDrift") as TextureRect
	var light := view.get_node("ScenicAtmosphere/LightDrift") as TextureRect

	assert_bool(reset_motion["atmosphere_active"]).is_false()
	assert_float(reset_motion["atmosphere_elapsed"]).is_equal(0.0)
	assert_float(reset_motion["fog_offset"]).is_equal(0.0)
	assert_float(reset_motion["light_offset"]).is_equal(0.0)
	assert_float(reset_motion["fog_opacity"]).is_equal(0.0)
	assert_float(reset_motion["light_opacity"]).is_equal(0.0)
	assert_bool(fog.position == JudgmentView.FOG_BASE_POSITION).is_true()
	assert_bool(light.position == JudgmentView.LIGHT_BASE_POSITION).is_true()
	assert_float(fog.self_modulate.a).is_equal(0.0)
	assert_float(light.self_modulate.a).is_equal(0.0)
	assert_bool(view.is_processing()).is_false()
	assert_bool(reset_projection["layout"] == baseline_layout).is_true()

	view.simulate_advance_presentation(0.5)
	var inactive_motion: Dictionary = (
		view.get_content_layout_snapshot()["state"]["presentation_motion"]
	)
	assert_float(inactive_motion["atmosphere_elapsed"]).is_equal(0.0)
	assert_float(inactive_motion["fog_opacity"]).is_equal(0.0)
	assert_float(inactive_motion["light_opacity"]).is_equal(0.0)
	assert_bool(
		view.get_content_layout_snapshot()["layout"] == baseline_layout
	).is_true()


func test_view_relays_child_real_intents_without_queue_or_ecs_access() -> void:
	var view := _make_view()
	var events: Array[Dictionary] = []
	view.judgment_intent_requested.connect(
		func(event: Dictionary) -> void:
			events.append(event.duplicate(true))
	)

	view.simulate_preselect(&"defer_judgment")
	view.apply_snapshot(_snapshot(&"defer_judgment"))
	view.simulate_commit()

	assert_int(events.size()).is_equal(2)
	assert_bool(
		events[0] == JudgmentSystem.make_preselect_action(&"defer_judgment")
	).is_true()
	assert_bool(events[1] == JudgmentSystem.make_commit_initial_action()).is_true()


func test_view_applies_pending_and_committed_snapshot_projection() -> void:
	var view := _make_view()
	view.apply_snapshot({
		"phase_id": &"scar_gate_initial",
		"pending_action": &"obey_stop",
		"initial_action": &"",
		"ignored_field": &"must_not_be_read",
	})
	var pending_state: Dictionary = view.get_content_layout_snapshot()["state"]

	assert_str(String(pending_state["phase_id"])).is_equal("scar_gate_initial")
	assert_str(String(pending_state["pending_action"])).is_equal("obey_stop")
	assert_str(String(pending_state["choice"]["selected_action"])).is_equal(
		"obey_stop"
	)
	assert_bool(pending_state["choice"]["commit_disabled"]).is_false()

	view.apply_snapshot(_snapshot(&"defer_judgment", &"cross_carefully"))
	var committed_state: Dictionary = view.get_content_layout_snapshot()["state"]
	assert_str(String(committed_state["choice"]["selected_action"])).is_equal(
		"cross_carefully"
	)
	assert_bool(committed_state["choice"]["locked"]).is_true()
	assert_bool(
		committed_state["choice"]["choice_disabled"] == [true, true, true]
	).is_true()
	assert_bool(committed_state["choice"]["commit_disabled"]).is_true()


func test_both_method_ready_paths_share_layout_and_retain_initial_evidence() -> void:
	var baseline_layout: Dictionary = {}
	var baseline_tree: Dictionary = {}
	var baseline_node_types: Dictionary = {}
	var scene := _authored_scene()
	for method_id in [&"wenxi", &"yanhen"]:
		var view := _make_view()
		view.apply_snapshot(_lens_snapshot(method_id))
		var projection := view.get_content_layout_snapshot()
		var content: Dictionary = projection["content"]
		var state: Dictionary = projection["state"]

		assert_str(content["stage_label"]).is_equal("方法视角")
		assert_str(content["common_fact"]).is_equal(scene.common_fact)
		assert_str(content["conflict"]).is_equal(scene.conflict)
		assert_str(content["initial_action_text"]).is_equal(
			"初次选择：%s" % scene.action_labels[&"cross_carefully"]
		)
		assert_str(String(content["method_card"]["content"]["method_id"])).is_equal(
			String(method_id)
		)
		assert_str(content["reason"]).is_equal("")
		assert_str(content["observation"]).is_equal("")
		assert_str(content["question"]).is_equal("")
		assert_bool(state["choice_visible"]).is_false()
		assert_bool(state["choice_interactive"]).is_false()
		assert_bool(state["choice"]["choice_disabled"] == [true, true, true]).is_true()
		assert_bool(state["choice"]["commit_disabled"]).is_true()
		assert_bool(state["initial_strip_visible"]).is_true()
		assert_bool(state["method_card_visible"]).is_true()
		assert_bool(state["reason_visible"]).is_false()
		assert_bool(state["observation_question_visible"]).is_false()
		assert_bool(state["evidence_visible"]).is_false()

		var choice := view.get_node("InformationRegion/ChoiceCommitControl") as Control
		assert_bool(choice.visible).is_false()
		var buttons: Array[Button] = [
			view.get_node(
				"InformationRegion/ChoiceCommitControl/ChoiceGroup/ObeyStopButton"
			) as Button,
			view.get_node(
				"InformationRegion/ChoiceCommitControl/ChoiceGroup/CrossCarefullyButton"
			) as Button,
			view.get_node(
				"InformationRegion/ChoiceCommitControl/ChoiceGroup/DeferJudgmentButton"
			) as Button,
			view.get_node(
				"InformationRegion/ChoiceCommitControl/CommitButton"
			) as Button,
		]
		for button in buttons:
			assert_bool(button.disabled).is_true()
			assert_int(button.focus_mode).is_equal(Control.FOCUS_NONE)

		var node_types: Dictionary = {}
		for path_value in projection["tree"].values():
			var path := NodePath(path_value)
			node_types[String(path)] = view.get_node(path).get_class()

		if baseline_layout.is_empty():
			baseline_layout = projection["layout"].duplicate(true)
			baseline_tree = projection["tree"].duplicate(true)
			baseline_node_types = node_types
		else:
			assert_bool(projection["layout"] == baseline_layout).is_true()
			assert_bool(projection["tree"] == baseline_tree).is_true()
			assert_bool(node_types == baseline_node_types).is_true()


func test_view_relays_real_method_activation_and_reveal_without_local_mutation() -> void:
	var view := _make_view()
	var events: Array[Dictionary] = []
	view.lens_intent_requested.connect(
		func(event: Dictionary) -> void:
			events.append(event.duplicate(true))
	)
	view.apply_snapshot(_lens_snapshot(&"wenxi"))
	var before_activation := view.get_content_layout_snapshot()

	view.simulate_activate_method()
	var activation_button := view.get_node(
		"MethodCardControl/ActivationButton"
	) as Button
	activation_button.emit_signal("pressed")

	var activation_event := MethodLensSystem.make_activate_method(&"wenxi")
	assert_int(events.size()).is_equal(2)
	assert_bool(events[0] == activation_event).is_true()
	assert_bool(events[1] == activation_event).is_true()
	assert_bool(view.get_content_layout_snapshot() == before_activation).is_true()

	view.apply_snapshot(_lens_snapshot(&"wenxi", true))
	var before_reveal := view.get_content_layout_snapshot()
	view.simulate_reveal_perspective()
	var reveal_button := view.get_node("MethodCardControl/RevealButton") as Button
	reveal_button.emit_signal("pressed")

	var reveal_event := MethodLensSystem.make_reveal_perspective()
	assert_int(events.size()).is_equal(4)
	assert_bool(events[2] == reveal_event).is_true()
	assert_bool(events[3] == reveal_event).is_true()
	assert_bool(view.get_content_layout_snapshot() == before_reveal).is_true()


func test_activated_and_revealed_states_project_exact_copy_and_evidence() -> void:
	for method_id in [&"wenxi", &"yanhen"]:
		var view := _make_view()
		var copy := _authored_copy(method_id)
		view.apply_snapshot(_lens_snapshot(method_id, true))
		var activated := view.get_content_layout_snapshot()

		assert_str(activated["content"]["reason"]).is_equal(copy.reason)
		assert_str(activated["content"]["observation"]).is_equal("")
		assert_str(activated["content"]["question"]).is_equal("")
		assert_bool(activated["state"]["reason_visible"]).is_true()
		assert_bool(activated["state"]["observation_question_visible"]).is_false()
		assert_bool(activated["state"]["evidence_visible"]).is_false()

		view.apply_snapshot(_lens_snapshot(method_id, true, true))
		var revealed := view.get_content_layout_snapshot()
		var evidence_paths: Array = EVIDENCE_PATHS[method_id]
		assert_str(revealed["content"]["reason"]).is_equal(copy.reason)
		assert_str(revealed["content"]["observation"]).is_equal(copy.observation)
		assert_str(revealed["content"]["question"]).is_equal(copy.question)
		assert_bool(revealed["state"]["reason_visible"]).is_true()
		assert_bool(revealed["state"]["observation_question_visible"]).is_true()
		assert_bool(revealed["state"]["evidence_visible"]).is_true()
		assert_bool(revealed["state"]["choice_visible"]).is_false()
		assert_str(revealed["content"]["evidence"]["resource_paths"]["primary"]).is_equal(
			evidence_paths[0]
		)
		assert_str(revealed["content"]["evidence"]["resource_paths"]["secondary"]).is_equal(
			evidence_paths[1]
		)
		var primary := view.get_node(
			"EvidenceRevealLayer/PrimaryEvidence"
		) as TextureRect
		var secondary := view.get_node(
			"EvidenceRevealLayer/SecondaryEvidence"
		) as TextureRect
		assert_str(primary.texture.resource_path).is_equal(evidence_paths[0])
		assert_str(secondary.texture.resource_path).is_equal(evidence_paths[1])

		var final_snapshot := _lens_snapshot(method_id, true, true)
		final_snapshot["phase_id"] = &"scar_gate_final"
		view.apply_snapshot(final_snapshot)
		var final_projection := view.get_content_layout_snapshot()
		assert_str(final_projection["content"]["stage_label"]).is_equal("再次判断")
		assert_str(final_projection["content"]["reason"]).is_equal("")
		assert_str(final_projection["content"]["observation"]).is_equal(
			copy.observation
		)
		assert_str(final_projection["content"]["question"]).is_equal(copy.question)
		assert_bool(final_projection["state"]["choice_visible"]).is_true()
		assert_bool(final_projection["state"]["method_card_visible"]).is_false()
		assert_bool(final_projection["state"]["reason_visible"]).is_false()
		assert_bool(final_projection["state"]["evidence_visible"]).is_false()


func test_partial_mismatched_and_ineligible_states_clear_stale_lens_content() -> void:
	var view := _make_view()
	view.apply_snapshot(_lens_snapshot(&"wenxi", true, true))
	assert_bool(view.get_content_layout_snapshot()["state"]["evidence_visible"]).is_true()

	var partial := _lens_snapshot(&"wenxi", true, true)
	partial["lens_question_key"] = &""
	var mismatched := _lens_snapshot(&"wenxi", true, true)
	mismatched["lens_observation_key"] = _authored_copy(&"yanhen").observation_key
	var ineligible := _lens_snapshot(&"yanhen", true, true)
	ineligible["eligible_method_ids"] = []
	var missing_reason := _lens_snapshot(&"yanhen", true, true)
	missing_reason["reason_copy_keys"] = {}
	var multiple_held := _lens_snapshot(&"wenxi", true, true)
	multiple_held["method_ids"] = [&"wenxi", &"yanhen"]

	for invalid_snapshot in [
		partial,
		mismatched,
		ineligible,
		missing_reason,
		multiple_held,
	]:
		view.apply_snapshot(invalid_snapshot)
		var projection := view.get_content_layout_snapshot()
		assert_str(projection["content"]["reason"]).is_equal("")
		assert_str(projection["content"]["observation"]).is_equal("")
		assert_str(projection["content"]["question"]).is_equal("")
		assert_bool(projection["state"]["reason_visible"]).is_false()
		assert_bool(projection["state"]["observation_question_visible"]).is_false()
		assert_bool(projection["state"]["evidence_visible"]).is_false()
		assert_str(
			view.get_node("InformationRegion/MatchReasonBand/ReasonLabel").text
		).is_equal("")
		assert_str(
			view.get_node(
				"InformationRegion/ObservationQuestionBand/ObservationLabel"
			).text
		).is_equal("")
		var primary := view.get_node(
			"EvidenceRevealLayer/PrimaryEvidence"
		) as TextureRect
		var secondary := view.get_node(
			"EvidenceRevealLayer/SecondaryEvidence"
		) as TextureRect
		assert_object(primary.texture).is_null()
		assert_object(secondary.texture).is_null()


func test_authored_facts_fit_inside_unchanged_fact_panel() -> void:
	var view := _make_view()
	view.apply_snapshot(_snapshot())
	await get_tree().process_frame
	var panel := view.get_node("InformationRegion/FactBlock") as Control
	var common := view.get_node("InformationRegion/FactBlock/CommonFact") as Label
	var conflict := view.get_node("InformationRegion/FactBlock/Conflict") as Label

	assert_bool(panel.get_rect() == Rect2(38, 120, 500, 180)).is_true()
	assert_bool(common.get_rect() == Rect2(14, 16, 472, 72)).is_true()
	assert_bool(conflict.get_rect() == Rect2(14, 90, 472, 76)).is_true()
	assert_bool(common.get_rect().intersects(conflict.get_rect())).is_false()
	for label in [common, conflict]:
		assert_bool(label.clip_text).is_true()
		assert_int(label.get_theme_font_size("font_size")).is_equal(20)
		assert_bool(Rect2(Vector2.ZERO, panel.size).encloses(label.get_rect())).is_true()
		assert_int(label.get_line_count()).override_failure_message(
			"%s has %d lines but only %d visible"
			% [label.name, label.get_line_count(), label.get_visible_line_count()]
		).is_less_equal(label.get_visible_line_count())


func test_authored_lens_copy_fits_fixed_label_bounds_for_both_methods() -> void:
	var contracts: Array[Dictionary] = [
		{
			"path": ^"InformationRegion/InitialEvidenceStrip/InitialActionLabel",
			"rect": Rect2(16, 0, 468, 42),
			"font_size": 18,
			"wrap": false,
		},
		{
			"path": ^"InformationRegion/MatchReasonBand/ReasonLabel",
			"rect": Rect2(18, 6, 464, 80),
			"font_size": 20,
			"wrap": true,
		},
		{
			"path": ^"InformationRegion/ObservationQuestionBand/ObservationLabel",
			"rect": Rect2(12, 18, 476, 100),
			"font_size": 20,
			"wrap": true,
		},
		{
			"path": ^"InformationRegion/ObservationQuestionBand/QuestionLabel",
			"rect": Rect2(12, 118, 476, 76),
			"font_size": 20,
			"wrap": true,
		},
	]
	for method_id in [&"wenxi", &"yanhen"]:
		var view := _make_view()
		view.apply_snapshot(_lens_snapshot(method_id, true, true))
		var observation := view.get_node(
			"InformationRegion/ObservationQuestionBand/ObservationLabel"
		) as Label
		var question := view.get_node(
			"InformationRegion/ObservationQuestionBand/QuestionLabel"
		) as Label
		assert_bool(observation.get_rect().intersects(question.get_rect())).is_false()

		for contract in contracts:
			var label := view.get_node(contract["path"]) as Label
			var expected_rect: Rect2 = contract["rect"]
			var parent := label.get_parent() as Control
			var font := label.get_theme_font("font")
			var minimum := label.get_combined_minimum_size()
			assert_bool(label.get_rect() == expected_rect).is_true()
			assert_bool(
				Rect2(Vector2.ZERO, parent.size).encloses(label.get_rect())
			).is_true()
			assert_bool(label.clip_text).is_true()
			assert_int(label.get_theme_font_size("font_size")).is_greater_equal(
				int(contract["font_size"])
			)
			assert_str(font.resource_path).is_equal(
				"res://assets/fonts/NotoSansSC-Regular.ttf"
			)
			assert_int(font.get_spacing(TextServer.SPACING_GLYPH)).is_equal(0)
			assert_float(minimum.x).is_less_equal(label.size.x)
			assert_float(minimum.y).is_less_equal(label.size.y)
			if bool(contract["wrap"]):
				assert_int(label.autowrap_mode).is_equal(
					TextServer.AUTOWRAP_WORD_SMART
				)
				assert_int(label.get_line_count()).override_failure_message(
					"%s %s has %d lines but only %d visible"
					% [
						method_id,
						contract["path"],
						label.get_line_count(),
						label.get_visible_line_count(),
					]
				).is_less_equal(label.get_visible_line_count())
			else:
				assert_int(label.autowrap_mode).is_equal(TextServer.AUTOWRAP_OFF)
				var text_width := font.get_string_size(
					label.text,
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					label.get_theme_font_size("font_size")
				).x
				assert_float(text_width).is_less_equal(label.size.x)


func test_authored_text_blocks_keep_panel_edge_safety_insets() -> void:
	# Measured NinePatch border art: the inner border line sits ~16-17px
	# inside the panel rect edge. The spacing-inclusive block is the engine's
	# laid-out paragraph height and overestimates glyph ink by the trailing
	# line spacing, so 18px keeps every real ink edge >= ~4px clear of the
	# border art.
	# Pre-fix geometry failed this (old QuestionLabel bottom clearance 10px,
	# old Conflict bottom clearance 8px) — this locks the regression.
	const MIN_BLOCK_EDGE_CLEARANCE := 18.0
	var label_paths: Array[NodePath] = [
		^"InformationRegion/FactBlock/CommonFact",
		^"InformationRegion/FactBlock/Conflict",
		^"InformationRegion/ObservationQuestionBand/ObservationLabel",
		^"InformationRegion/ObservationQuestionBand/QuestionLabel",
	]
	for method_id in [&"wenxi", &"yanhen"]:
		var view := _make_view()
		view.apply_snapshot(_lens_snapshot(method_id, true, true))
		await get_tree().process_frame
		for label_path in label_paths:
			var label := view.get_node(label_path) as Label
			var panel := label.get_parent() as Control
			var font := label.get_theme_font("font")
			var font_size := label.get_theme_font_size("font_size")
			var line_height := (
				font.get_height(font_size)
				+ label.get_theme_constant("line_spacing")
			)
			var line_count := label.get_line_count()
			var block := line_count * line_height
			assert_float(block).override_failure_message(
				"%s %s block %.1f (%d lines) exceeds label height %.1f"
				% [method_id, label.name, block, line_count, label.size.y]
			).is_less_equal(label.size.y)
			assert_int(label.vertical_alignment).is_equal(
				VERTICAL_ALIGNMENT_CENTER
			)
			var top_clear := label.position.y + (label.size.y - block) / 2.0
			var bottom_clear := (
				panel.size.y - (label.position.y + (label.size.y + block) / 2.0)
			)
			assert_float(top_clear).override_failure_message(
				(
					"%s %s top_clear %.1f < %.1f (%d lines x %.1fpx)"
					% [
						method_id,
						label.name,
						top_clear,
						MIN_BLOCK_EDGE_CLEARANCE,
						line_count,
						line_height,
					]
				)
			).is_greater_equal(MIN_BLOCK_EDGE_CLEARANCE)
			assert_float(bottom_clear).override_failure_message(
				(
					"%s %s bottom_clear %.1f < %.1f (%d lines x %.1fpx)"
					% [
						method_id,
						label.name,
						bottom_clear,
						MIN_BLOCK_EDGE_CLEARANCE,
						line_count,
						line_height,
					]
				)
			).is_greater_equal(MIN_BLOCK_EDGE_CLEARANCE)


func test_final_choice_all_nine_combinations_share_nonoverlapping_layout() -> void:
	var baseline_layout: Dictionary = {}
	var baseline_tree: Dictionary = {}
	var scene := _authored_scene()
	for method_id in [&"wenxi", &"yanhen"]:
		var copy := _authored_copy(method_id)
		for initial_action in ChoiceCommitControl.ACTION_IDS:
			for pending_action in ChoiceCommitControl.ACTION_IDS:
				var view := _make_view()
				view.apply_snapshot(_final_snapshot(
					method_id,
					initial_action,
					pending_action
				))
				var projection := view.get_content_layout_snapshot()
				var content: Dictionary = projection["content"]
				var state: Dictionary = projection["state"]
				var layout: Dictionary = projection["layout"]

				assert_str(content["stage_label"]).is_equal("再次判断")
				assert_str(content["common_fact"]).is_equal(scene.common_fact)
				assert_str(content["conflict"]).is_equal(scene.conflict)
				assert_str(content["initial_action_text"]).is_equal(
					"初次选择：%s" % scene.action_labels[initial_action]
				)
				assert_str(content["observation"]).is_equal(copy.observation)
				assert_str(content["question"]).is_equal(copy.question)
				assert_str(content["reason"]).is_equal("")
				assert_bool(state["choice_visible"]).is_true()
				assert_bool(state["choice_interactive"]).is_true()
				assert_str(String(state["choice"]["selected_action"])).is_equal(
					String(pending_action)
				)
				assert_bool(state["initial_strip_visible"]).is_true()
				assert_bool(state["observation_question_visible"]).is_true()
				assert_bool(state["method_card_visible"]).is_false()
				assert_bool(state["reason_visible"]).is_false()
				assert_bool(state["evidence_visible"]).is_false()
				assert_bool(layout["fact_conflict"] == Rect2(742, 120, 500, 180)).is_true()
				assert_bool(layout["initial_strip"] == Rect2(742, 312, 500, 42)).is_true()
				assert_bool(layout["observation_question_band"] == Rect2(
					102, 470, 500, 208
				)).is_true()
				assert_bool(layout["choice_group"] == Rect2(742, 366, 500, 188)).is_true()
				assert_bool(layout["commit"] == Rect2(882, 574, 220, 52)).is_true()
				var final_regions: Array[Rect2] = [
					layout["fact_conflict"],
					layout["initial_strip"],
					layout["observation_question_band"],
					layout["choice_group"],
				]
				for first_index in final_regions.size():
					for second_index in range(first_index + 1, final_regions.size()):
						assert_bool(final_regions[first_index].intersects(
							final_regions[second_index]
						)).is_false()
				assert_bool(layout["observation_question_band"].intersects(
					Rect2(1168, 0, 112, 56)
				)).is_false()

				if baseline_layout.is_empty():
					baseline_layout = layout.duplicate(true)
					baseline_tree = projection["tree"].duplicate(true)
				else:
					assert_bool(layout == baseline_layout).is_true()
					assert_bool(projection["tree"] == baseline_tree).is_true()

				view.apply_snapshot(_final_snapshot(
					method_id,
					initial_action,
					&"",
					pending_action
				))
				var committed := view.get_content_layout_snapshot()
				assert_bool(committed["layout"] == baseline_layout).is_true()
				assert_bool(committed["state"]["choice_visible"]).is_true()
				assert_bool(committed["state"]["choice_interactive"]).is_false()
				assert_bool(committed["state"]["choice"]["locked"]).is_true()
				assert_str(committed["content"]["final_action_text"]).is_equal(
					scene.action_labels[pending_action]
				)


func test_final_choice_relays_exact_intents_and_suppresses_lens_commands() -> void:
	var view := _make_view()
	var judgment_events: Array[Dictionary] = []
	var lens_events: Array[Dictionary] = []
	view.judgment_intent_requested.connect(
		func(event: Dictionary) -> void:
			judgment_events.append(event.duplicate(true))
	)
	view.lens_intent_requested.connect(
		func(event: Dictionary) -> void:
			lens_events.append(event.duplicate(true))
	)
	view.apply_snapshot(_final_snapshot(&"wenxi", &"obey_stop"))
	var before := view.get_content_layout_snapshot()
	view.simulate_preselect(&"cross_carefully")
	var obey_button := view.get_node(
		"InformationRegion/ChoiceCommitControl/ChoiceGroup/ObeyStopButton"
	) as Button
	obey_button.emit_signal("pressed")
	view.simulate_activate_method()
	view.simulate_reveal_perspective()

	assert_bool(judgment_events == [
		JudgmentSystem.make_preselect_action(&"cross_carefully"),
		JudgmentSystem.make_preselect_action(&"obey_stop"),
	]).is_true()
	assert_int(lens_events.size()).is_equal(0)
	assert_bool(view.get_content_layout_snapshot() == before).is_true()

	view.apply_snapshot(_final_snapshot(
		&"wenxi",
		&"obey_stop",
		&"defer_judgment"
	))
	view.simulate_commit()
	var commit_button := view.get_node(
		"InformationRegion/ChoiceCommitControl/CommitButton"
	) as Button
	commit_button.emit_signal("pressed")
	assert_bool(judgment_events.slice(2) == [
		JudgmentSystem.make_commit_final_action(),
		JudgmentSystem.make_commit_final_action(),
	]).is_true()


func test_route_feedback_relays_once_and_keeps_final_context_projected() -> void:
	var scene := _authored_scene()
	for combination in [
		[&"obey_stop", &"obey_stop"],
		[&"cross_carefully", &"defer_judgment"],
	]:
		var view := _make_view()
		var initial_action: StringName = combination[0]
		var final_action: StringName = combination[1]
		var snapshot := _route_outcome_snapshot(
			&"yanhen",
			initial_action,
			final_action
		)
		view.apply_snapshot(snapshot)
		var projection := view.get_content_layout_snapshot()
		var copy := _authored_copy(&"yanhen")
		var expected_sentence := ""
		if initial_action == final_action:
			expected_sentence = "看过这一视角后，你仍选择“%s”。" % (
				scene.action_labels[final_action]
			)
		else:
			expected_sentence = "看过这一视角后，你从“%s”调整为“%s”。" % [
				scene.action_labels[initial_action],
				scene.action_labels[final_action],
			]

		assert_str(projection["content"]["common_fact"]).is_equal(scene.common_fact)
		assert_str(projection["content"]["initial_action_text"]).is_equal(
			"初次选择：%s" % scene.action_labels[initial_action]
		)
		assert_str(projection["content"]["final_action_text"]).is_equal(
			scene.action_labels[final_action]
		)
		assert_str(projection["content"]["observation"]).is_equal(copy.observation)
		assert_str(projection["content"]["question"]).is_equal(copy.question)
		assert_str(projection["content"]["route_feedback"]["sentence"]).is_equal(
			expected_sentence
		)
		assert_bool(projection["state"]["choice_visible"]).is_false()
		assert_bool(projection["state"]["method_card_visible"]).is_false()
		assert_bool(projection["state"]["evidence_visible"]).is_false()
		assert_bool(projection["state"]["route_feedback_visible"]).is_true()
		assert_bool(projection["layout"]["route_feedback"] == Rect2(
			0, 0, 1280, 720
		)).is_true()

		var events: Array[Dictionary] = []
		view.route_outcome_intent_requested.connect(
			func(event: Dictionary) -> void:
				events.append(event.duplicate(true))
		)
		view.simulate_complete_route_feedback()
		view.simulate_complete_route_feedback()
		var blocker := view.get_node(
			"RouteFeedbackOverlay/InputBlocker"
		) as Button
		blocker.emit_signal("pressed")
		view.apply_snapshot(snapshot)
		assert_bool(events == [
			RouteOutcomeSystem.make_complete_route_outcome()
		]).is_true()
		assert_bool(
			view.get_content_layout_snapshot()["state"]["route_feedback_visible"]
		).is_true()


func test_invalid_final_lens_or_route_mark_clears_stale_projection() -> void:
	var view := _make_view()
	view.apply_snapshot(_final_snapshot(
		&"wenxi",
		&"cross_carefully",
		&"obey_stop"
	))
	assert_bool(
		view.get_content_layout_snapshot()["state"]["observation_question_visible"]
	).is_true()
	var invalid_final := _final_snapshot(
		&"wenxi",
		&"cross_carefully",
		&"obey_stop"
	)
	invalid_final["lens_question_key"] = _authored_copy(&"yanhen").question_key
	view.apply_snapshot(invalid_final)
	var cleared := view.get_content_layout_snapshot()
	assert_str(cleared["content"]["observation"]).is_equal("")
	assert_str(cleared["content"]["question"]).is_equal("")
	assert_bool(cleared["state"]["observation_question_visible"]).is_false()

	view.apply_snapshot(_route_outcome_snapshot(
		&"wenxi",
		&"obey_stop",
		&"cross_carefully"
	))
	assert_bool(
		view.get_content_layout_snapshot()["state"]["route_feedback_visible"]
	).is_true()
	var wrong_mark := _route_outcome_snapshot(
		&"wenxi",
		&"obey_stop",
		&"cross_carefully"
	)
	wrong_mark["route_mark_key"] = &"route_mark.obey_stop"
	view.apply_snapshot(wrong_mark)
	var hidden := view.get_content_layout_snapshot()
	assert_bool(hidden["state"]["route_feedback_visible"]).is_false()
	assert_str(hidden["content"]["route_feedback"]["sentence"]).is_equal("")


func test_sources_do_not_duplicate_authored_copy_or_cross_ui_boundary() -> void:
	var scene := _authored_scene()
	var source_text := ""
	for path in [
		"res://scripts/ui/choice_commit_control.gd",
		"res://scenes/ui/choice_commit_control.tscn",
		"res://scripts/ui/method_card_control.gd",
		"res://scenes/ui/method_card_control.tscn",
		"res://scripts/ui/evidence_reveal_layer.gd",
		"res://scenes/ui/evidence_reveal_layer.tscn",
		"res://scripts/ui/judgment_view.gd",
		"res://scenes/views/judgment_view.tscn",
		"res://scripts/ui/route_feedback_overlay.gd",
		"res://scenes/ui/route_feedback_overlay.tscn",
	]:
		source_text += FileAccess.get_file_as_string(path)

	var authored_copy: Array[String] = [
		scene.title,
		scene.common_fact,
		scene.conflict,
	]
	for action_id in ChoiceCommitControl.ACTION_IDS:
		authored_copy.append(String(scene.action_labels[action_id]))
	for text in authored_copy:
		assert_bool(source_text.contains(text)).is_false()

	var repository := ContentRepository.new()
	assert_bool(repository.load_all()).override_failure_message(
		"\n".join(repository.get_errors())
	).is_true()
	for definition in repository.get_method_definitions():
		for authored_text in [
			definition.title,
			definition.prompt,
			definition.blind_spot,
		]:
			assert_bool(source_text.contains(authored_text)).is_false()
	for copy in repository.get_method_scene_copies():
		for authored_text in [copy.reason, copy.observation, copy.question]:
			assert_bool(source_text.contains(authored_text)).is_false()

	for prohibited in [
		"GameWorld",
		"ECS",
		"C_Journey",
		"queue.items",
		"checkpoint",
		"main.tscn",
		"ScrollContainer",
		"e2e",
		"references/",
		".godotmaker/",
		"asset-generation",
	]:
		assert_bool(source_text.contains(prohibited)).is_false()
	assert_int(_count_scroll_containers(_make_view())).is_equal(0)


func _make_view() -> JudgmentView:
	var view := auto_free(VIEW_SCENE.instantiate()) as JudgmentView
	add_child(view)
	return view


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
	initial_action: StringName = &""
) -> Dictionary:
	return {
		"phase_id": &"scar_gate_initial",
		"pending_action": pending_action,
		"initial_action": initial_action,
	}


func _lens_snapshot(
	method_id: StringName,
	activated: bool = false,
	revealed: bool = false
) -> Dictionary:
	var copy := _authored_copy(method_id)
	var reason_copy_keys: Dictionary = {}
	reason_copy_keys[method_id] = copy.reason_key
	return {
		"phase_id": &"method_lens",
		"pending_action": &"",
		"initial_action": &"cross_carefully",
		"method_ids": [method_id],
		"eligibility_scene_id": &"scar_gate",
		"eligible_method_ids": [method_id],
		"reason_copy_keys": reason_copy_keys,
		"lens_reason_key": copy.reason_key if activated else &"",
		"lens_observation_key": copy.observation_key if activated else &"",
		"lens_question_key": copy.question_key if activated else &"",
		"lens_revealed": revealed,
	}


func _final_snapshot(
	method_id: StringName,
	initial_action: StringName,
	pending_action: StringName = &"",
	final_action: StringName = &""
) -> Dictionary:
	var snapshot := _lens_snapshot(method_id, true, true)
	snapshot["phase_id"] = JourneyFlowSystem.PHASE_SCAR_GATE_FINAL
	snapshot["initial_action"] = initial_action
	snapshot["pending_action"] = pending_action
	snapshot["final_action"] = final_action
	return snapshot


func _route_outcome_snapshot(
	method_id: StringName,
	initial_action: StringName,
	final_action: StringName
) -> Dictionary:
	var snapshot := _final_snapshot(
		method_id,
		initial_action,
		&"",
		final_action
	)
	snapshot["phase_id"] = JourneyFlowSystem.PHASE_ROUTE_OUTCOME
	snapshot["route_mark_key"] = RouteOutcomeSystem.route_mark_for_final_action(
		final_action
	)
	return snapshot


func _authored_copy(method_id: StringName) -> MethodSceneCopy:
	var repository := ContentRepository.new()
	assert_bool(repository.load_all()).override_failure_message(
		"\n".join(repository.get_errors())
	).is_true()
	var copy := repository.find_method_scene_copy(method_id, &"scar_gate")
	assert_object(copy).is_not_null()
	return copy


func _count_scroll_containers(root: Node) -> int:
	var count := 1 if root is ScrollContainer else 0
	for child in root.get_children():
		count += _count_scroll_containers(child)
	return count
