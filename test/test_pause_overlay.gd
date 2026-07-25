extends GdUnitTestSuite

const OVERLAY_SCENE := preload("res://scenes/ui/pause_overlay.tscn")


func test_fixed_modal_layout_blocks_pointer_and_uses_named_regions() -> void:
	var overlay := _make_overlay()
	overlay.apply_snapshot({"paused": true, "muted": false})
	var projection := overlay.get_projection_snapshot()
	var layout: Dictionary = projection["layout"]

	assert_bool(layout["canvas"] == Rect2(0, 0, 1280, 720)).is_true()
	assert_bool(layout["veil"] == Rect2(0, 0, 1280, 720)).is_true()
	assert_bool(layout["modal"] == Rect2(360, 210, 560, 300)).is_true()
	assert_bool(layout["continue"] == Rect2(460, 230, 360, 52)).is_true()
	assert_bool(layout["restart"] == Rect2(460, 294, 360, 52)).is_true()
	assert_bool(layout["return_title"] == Rect2(460, 358, 360, 52)).is_true()
	assert_bool(
		layout["confirmation_region"] == Rect2(400, 238, 480, 180)
	).is_true()
	assert_bool(layout["mute_button"] == Rect2(460, 442, 48, 48)).is_true()
	assert_int(projection["state"]["root_mouse_filter"]).is_equal(
		Control.MOUSE_FILTER_STOP
	)
	assert_int(projection["state"]["veil_mouse_filter"]).is_equal(
		Control.MOUSE_FILTER_STOP
	)
	assert_str(projection["resource_paths"]["icon_atlas"]).is_equal(
		"res://assets/ui/pause_audio_icons.png"
	)
	assert_str(projection["resource_paths"]["panel_atlas"]).is_equal(
		"res://assets/ui/ui_panel_kit.png"
	)
	assert_str(projection["resource_paths"]["font"]).is_equal(
		"res://assets/fonts/NotoSansSC-Regular.ttf"
	)
	assert_bool(projection["atlas_regions"]["icons"] == PauseOverlay.ICON_REGIONS).is_true()
	assert_bool(projection["atlas_regions"]["panels"] == PauseOverlay.PANEL_REGIONS).is_true()
	assert_int(overlay.find_children("*", "ScrollContainer", true, false).size()).is_equal(0)
	assert_int(overlay.find_children("*", "NinePatchRect", true, false).size()).is_equal(1)
	for path_value in projection["tree"].values():
		assert_object(overlay.get_node(NodePath(path_value))).is_not_null()


func test_projection_switches_focus_graph_and_repeated_snapshot_preserves_focus() -> void:
	var overlay := _make_overlay()
	var continue_button := overlay.get_node(
		"PauseModal/NormalContent/ContinueButton"
	) as Button
	var mute_button := overlay.get_node("PauseModal/MuteButton") as Button
	var cancel_button := overlay.get_node(
		"PauseModal/ConfirmationContent/ConfirmationRegion/CancelButton"
	) as Button
	overlay.apply_snapshot({"paused": true, "restart_confirmation_open": false})
	await get_tree().process_frame
	assert_bool(continue_button.has_focus()).is_true()
	var normal := overlay.get_projection_snapshot()
	assert_bool(normal["state"]["normal_visible"]).is_true()
	assert_bool(normal["state"]["confirmation_visible"]).is_false()
	for mode in normal["state"]["confirmation_focus_modes"].values():
		assert_int(mode).is_equal(Control.FOCUS_NONE)

	overlay.apply_snapshot({"paused": true, "restart_confirmation_open": true})
	await get_tree().process_frame
	assert_bool(cancel_button.has_focus()).is_true()
	var confirmation := overlay.get_projection_snapshot()
	assert_bool(confirmation["state"]["normal_visible"]).is_false()
	assert_bool(confirmation["state"]["confirmation_visible"]).is_true()
	for mode in confirmation["state"]["normal_focus_modes"].values():
		assert_int(mode).is_equal(Control.FOCUS_NONE)

	mute_button.grab_focus()
	overlay.apply_snapshot({"paused": true, "restart_confirmation_open": true})
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(mute_button.has_focus()).is_true()


func test_simulate_and_real_buttons_emit_commands_without_local_mutation() -> void:
	var overlay := _make_overlay()
	var commands: Array[StringName] = []
	overlay.lifecycle_command_requested.connect(
		func(command_id: StringName) -> void:
			commands.append(command_id)
	)
	overlay.apply_snapshot({"paused": true, "restart_confirmation_open": false})
	overlay.simulate_continue()
	overlay.simulate_restart_request()
	overlay.simulate_return_title()
	overlay.simulate_toggle_mute()
	(overlay.get_node(
		"PauseModal/NormalContent/RestartButton"
	) as Button).emit_signal("pressed")
	assert_array(commands).contains_exactly([
		InputIntentRouter.COMMAND_CONTINUE,
		InputIntentRouter.COMMAND_REQUEST_RESTART,
		InputIntentRouter.COMMAND_RETURN_TITLE,
		InputIntentRouter.COMMAND_TOGGLE_MUTE,
		InputIntentRouter.COMMAND_REQUEST_RESTART,
	])
	assert_bool(
		overlay.get_projection_snapshot()["state"]["restart_confirmation_open"]
	).is_false()

	commands.clear()
	overlay.apply_snapshot({"paused": true, "restart_confirmation_open": true})
	overlay.simulate_cancel_confirmation()
	overlay.simulate_confirm_restart()
	(overlay.get_node(
		"PauseModal/ConfirmationContent/ConfirmationRegion/CancelButton"
	) as Button).emit_signal("pressed")
	assert_array(commands).contains_exactly([
		InputIntentRouter.COMMAND_CANCEL_RESTART,
		InputIntentRouter.COMMAND_CONFIRM_RESTART,
		InputIntentRouter.COMMAND_CANCEL_RESTART,
	])


func test_continue_restores_exact_valid_prior_focus_owner() -> void:
	var prior := auto_free(Button.new()) as Button
	prior.name = "PriorCommand"
	prior.focus_mode = Control.FOCUS_ALL
	prior.size = Vector2(120, 52)
	add_child(prior)
	var overlay := _make_overlay()
	prior.grab_focus()
	assert_bool(prior.has_focus()).is_true()
	overlay.apply_snapshot({"paused": true})
	await get_tree().process_frame
	assert_bool(prior.has_focus()).is_false()
	overlay.apply_snapshot({"paused": false})
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(prior.has_focus()).is_true()


func test_hidden_overlay_controls_are_not_focusable_and_mute_copy_is_distinct() -> void:
	var overlay := _make_overlay()
	overlay.apply_snapshot({"paused": false, "muted": false})
	var hidden := overlay.get_projection_snapshot()
	assert_bool(hidden["state"]["visible"]).is_false()
	for mode in hidden["state"]["normal_focus_modes"].values():
		assert_int(mode).is_equal(Control.FOCUS_NONE)
	for mode in hidden["state"]["confirmation_focus_modes"].values():
		assert_int(mode).is_equal(Control.FOCUS_NONE)
	assert_int(hidden["state"]["mute_focus_mode"]).is_equal(Control.FOCUS_NONE)

	overlay.apply_snapshot({"paused": true, "muted": true})
	var muted := overlay.get_projection_snapshot()
	assert_str(muted["content"]["mute"]).is_equal("已静音")
	var mute := overlay.get_node("PauseModal/MuteButton") as Button
	assert_str(mute.tooltip_text).is_equal("开启声音")
	assert_str(mute.accessibility_name).is_equal("开启声音")
	assert_bool(mute.icon is AtlasTexture).is_true()
	assert_bool((mute.icon as AtlasTexture).region == PauseOverlay.ICON_REGIONS["unmute"]).is_true()
	overlay.apply_snapshot({"paused": true, "muted": false})
	assert_str(overlay.get_projection_snapshot()["content"]["mute"]).is_equal("有声")
	assert_str(mute.tooltip_text).is_equal("静音")


func test_sources_keep_projection_boundary_and_never_bind_whole_atlas() -> void:
	var script_source := FileAccess.get_file_as_string(
		"res://scripts/ui/pause_overlay.gd"
	)
	var scene_source := FileAccess.get_file_as_string(
		"res://scenes/ui/pause_overlay.tscn"
	)
	for forbidden in [
		"GameWorld", "ECS", "C_Journey", "queue.items", "score", "diagnosis",
		"correctness", "combat", ".godotmaker/", "references/", "e2e/",
	]:
		assert_bool((script_source + scene_source).contains(forbidden)).is_false()
	assert_bool(scene_source.contains("sub_resource type=\"AtlasTexture\"")).is_true()
	assert_bool(scene_source.contains("texture = ExtResource(\"2_panel_atlas\")")).is_false()
	assert_bool(scene_source.contains("texture = ExtResource(\"3_icon_atlas\")")).is_false()


func _make_overlay() -> PauseOverlay:
	var overlay := auto_free(OVERLAY_SCENE.instantiate()) as PauseOverlay
	add_child(overlay)
	return overlay
