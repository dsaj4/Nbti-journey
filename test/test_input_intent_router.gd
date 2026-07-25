extends GdUnitTestSuite


func after_test() -> void:
	if ECS.world != null:
		ECS.set("world", null)


func test_input_contract_covers_tab_arrows_accept_and_cancel() -> void:
	var contract := InputIntentRouter.get_input_contract_snapshot()
	assert_array(contract.keys()).contains_exactly_in_any_order([
		&"ui_focus_next",
		&"ui_left",
		&"ui_right",
		&"ui_up",
		&"ui_down",
		&"ui_accept",
		&"ui_cancel",
	])
	assert_array(contract[&"ui_focus_next"]["keycodes"]).contains_exactly([
		KEY_TAB,
	])
	assert_array(contract[&"ui_left"]["keycodes"]).contains_exactly([KEY_LEFT])
	assert_array(contract[&"ui_right"]["keycodes"]).contains_exactly([KEY_RIGHT])
	assert_array(contract[&"ui_up"]["keycodes"]).contains_exactly([KEY_UP])
	assert_array(contract[&"ui_down"]["keycodes"]).contains_exactly([KEY_DOWN])
	assert_array(contract[&"ui_accept"]["keycodes"]).contains_exactly([
		KEY_ENTER,
		KEY_SPACE,
	])
	assert_array(contract[&"ui_cancel"]["keycodes"]).contains_exactly([
		KEY_ESCAPE,
	])
	for action in contract.values():
		assert_bool(action["available"]).is_true()


func test_direct_cancel_event_opens_pause_closes_confirmation_then_continues() -> void:
	var fixture := _fixture()
	var router := fixture["router"] as InputIntentRouter
	var world := fixture["world"] as GameWorld
	var cancel_event := InputEventAction.new()
	cancel_event.action = &"ui_cancel"
	cancel_event.pressed = true

	assert_bool(router.route_input_event(cancel_event)).is_true()
	_assert_pause(world, true, false)
	var request := router.simulate_lifecycle_command(
		InputIntentRouter.COMMAND_REQUEST_RESTART
	)
	assert_bool(request["routed"]).is_true()
	_assert_pause(world, true, true)
	assert_bool(router.route_input_event(cancel_event)).is_true()
	_assert_pause(world, true, false)
	assert_bool(router.route_input_event(cancel_event)).is_true()
	_assert_pause(world, false, false)

	var unrelated_event := InputEventAction.new()
	unrelated_event.action = &"ui_accept"
	unrelated_event.pressed = true
	assert_bool(router.route_input_event(unrelated_event)).is_false()


func test_paused_router_rejects_gameplay_without_queue_or_state_mutation() -> void:
	var fixture := _fixture()
	var router := fixture["router"] as InputIntentRouter
	var world := fixture["world"] as GameWorld
	var rejected_events: Array[Dictionary] = []
	router.event_rejected.connect(
		func(event: Dictionary, reason: StringName) -> void:
			rejected_events.append({"event": event, "reason": reason})
	)
	router.simulate_escape()
	var before := world.get_session_snapshot()
	var rejected := router.route_event(
		JourneyFlowSystem.make_ui_intent(JourneyFlowSystem.INTENT_START_JOURNEY)
	)
	var after := world.get_session_snapshot()

	assert_bool(rejected["routed"]).is_false()
	assert_str(String(rejected["reason"])).is_equal("paused")
	assert_int(rejected_events.size()).is_equal(1)
	assert_bool(before == after).is_true()
	assert_int(after["queued_intents"].size()).is_equal(0)
	assert_bool(after["user_gesture_received"]).is_false()

	router.simulate_escape()
	var accepted := router.route_event(
		JourneyFlowSystem.make_ui_intent(JourneyFlowSystem.INTENT_START_JOURNEY)
	)
	assert_bool(accepted["routed"]).is_true()
	assert_str(String(world.get_session_snapshot()["phase_id"])).is_equal(
		"prologue_1"
	)


func test_restart_request_never_resets_until_confirmed() -> void:
	var fixture := _fixture()
	var router := fixture["router"] as InputIntentRouter
	var world := fixture["world"] as GameWorld
	_route_to_committed_map(router, &"azen")
	var committed := world.get_session_snapshot()

	var request := router.simulate_lifecycle_command(
		InputIntentRouter.COMMAND_REQUEST_RESTART
	)
	var requested := world.get_session_snapshot()
	assert_bool(request["routed"]).is_true()
	assert_str(String(requested["phase_id"])).is_equal("guide_encounter")
	assert_str(String(requested["guide_id"])).is_equal("azen")
	assert_bool(requested["paused"]).is_true()
	assert_bool(requested["restart_confirmation_open"]).is_true()
	assert_str(String(committed["route_id"])).is_equal(String(requested["route_id"]))

	var confirm := router.simulate_lifecycle_command(
		InputIntentRouter.COMMAND_CONFIRM_RESTART
	)
	var reset := world.get_session_snapshot()
	assert_bool(confirm["routed"]).is_true()
	assert_str(String(reset["phase_id"])).is_equal("prologue_1")
	assert_str(String(reset["guide_id"])).is_equal("")
	assert_str(String(reset["route_id"])).is_equal("")
	assert_int(reset["method_ids"].size()).is_equal(0)
	assert_bool(reset["paused"]).is_false()
	assert_bool(reset["restart_confirmation_open"]).is_false()
	assert_bool(reset["user_gesture_received"]).is_true()


func test_lifecycle_mute_remains_operable_while_paused() -> void:
	var fixture := _fixture()
	var router := fixture["router"] as InputIntentRouter
	var world := fixture["world"] as GameWorld
	router.simulate_escape()
	var muted := router.simulate_lifecycle_command(
		InputIntentRouter.COMMAND_TOGGLE_MUTE
	)
	assert_bool(muted["routed"]).is_true()
	assert_bool(world.get_session_snapshot()["muted"]).is_true()
	assert_bool(world.get_session_snapshot()["paused"]).is_true()
	router.simulate_lifecycle_command(InputIntentRouter.COMMAND_TOGGLE_MUTE)
	assert_bool(world.get_session_snapshot()["muted"]).is_false()


func _fixture() -> Dictionary:
	var world := auto_free(GameWorld.new()) as GameWorld
	add_child(world)
	world.set_process(false)
	var audio := auto_free(AudioDirector.new()) as AudioDirector
	add_child(audio)
	audio.setup(world)
	var router := auto_free(InputIntentRouter.new()) as InputIntentRouter
	add_child(router)
	router.setup(world, audio)
	return {"world": world, "audio": audio, "router": router}


func _route_to_committed_map(
	router: InputIntentRouter,
	guide_id: StringName
) -> void:
	router.route_event(
		JourneyFlowSystem.make_ui_intent(JourneyFlowSystem.INTENT_START_JOURNEY)
	)
	router.route_event(
		JourneyFlowSystem.make_ui_intent(JourneyFlowSystem.INTENT_ADVANCE_PROLOGUE)
	)
	router.route_event(
		JourneyFlowSystem.make_ui_intent(JourneyFlowSystem.INTENT_ADVANCE_PROLOGUE)
	)
	router.route_event(
		JourneyFlowSystem.make_ui_intent(
			JourneyFlowSystem.INTENT_COMMIT_ROUTE,
			JourneyFlowSystem.route_bundle_for_guide(guide_id)
		)
	)


func _assert_pause(
	world: GameWorld,
	paused: bool,
	confirmation_open: bool
) -> void:
	var snapshot := world.get_session_snapshot()
	assert_bool(snapshot["paused"]).is_equal(paused)
	assert_bool(snapshot["restart_confirmation_open"]).is_equal(
		confirmation_open
	)
