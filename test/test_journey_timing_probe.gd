extends GdUnitTestSuite


func test_title_is_idle_and_prologue_starts_without_visible_deadline() -> void:
	var probe := _probe()
	var idle := probe.simulate_apply_snapshot(
		_snapshot(10, JourneyFlowSystem.PHASE_TITLE),
		1000
	)
	assert_bool(idle["started"]).is_false()
	assert_bool(idle["finished"]).is_false()
	assert_int(idle["budget_target_ms"]).is_equal(240000)
	assert_bool(idle["within_budget"]).is_false()

	var started := probe.simulate_apply_snapshot(
		_snapshot(10, JourneyFlowSystem.PHASE_PROLOGUE_1),
		2500
	)
	assert_bool(started["started"]).is_true()
	assert_bool(started["finished"]).is_false()
	assert_int(started["started_at_ms"]).is_equal(2500)
	assert_int(started["active_elapsed_ms"]).is_equal(0)
	assert_bool(started["last_record"].is_empty()).is_true()


func test_pause_time_is_excluded_from_active_reading_budget() -> void:
	var probe := _probe()
	probe.apply_snapshot(
		_snapshot(20, JourneyFlowSystem.PHASE_PROLOGUE_1),
		1000
	)
	probe.apply_snapshot(_snapshot(20, JourneyFlowSystem.PHASE_MAP), 11000)
	probe.apply_snapshot(
		_snapshot(20, JourneyFlowSystem.PHASE_MAP, {"paused": true}),
		21000
	)
	probe.apply_snapshot(
		_snapshot(20, JourneyFlowSystem.PHASE_MAP, {"paused": true}),
		51000
	)
	probe.apply_snapshot(
		_snapshot(20, JourneyFlowSystem.PHASE_MAP, {"paused": false}),
		61000
	)
	var finished := probe.apply_snapshot(
		_snapshot(20, JourneyFlowSystem.PHASE_TRAVEL_NOTE),
		91000
	)
	assert_bool(finished["finished"]).is_true()
	assert_int(finished["wall_elapsed_ms"]).is_equal(90000)
	assert_int(finished["active_elapsed_ms"]).is_equal(50000)
	assert_int(finished["paused_elapsed_ms"]).is_equal(40000)
	assert_bool(finished["within_budget"]).is_true()


func test_completion_emits_once_and_records_are_deeply_defensive() -> void:
	var probe := _probe()
	var records: Array[Dictionary] = []
	probe.journey_timing_recorded.connect(
		func(record: Dictionary) -> void:
			records.append(record.duplicate(true))
	)
	probe.simulate_apply_snapshot(
		_snapshot(30, JourneyFlowSystem.PHASE_PROLOGUE_1),
		0
	)
	probe.simulate_apply_snapshot(
		_snapshot(30, JourneyFlowSystem.PHASE_TRAVEL_NOTE),
		60000
	)
	probe.simulate_apply_snapshot(
		_snapshot(30, JourneyFlowSystem.PHASE_TRAVEL_NOTE),
		90000
	)
	assert_int(records.size()).is_equal(1)
	assert_int(records[0]["active_elapsed_ms"]).is_equal(60000)

	var record := probe.get_last_record()
	record["active_elapsed_ms"] = 999999
	var state := probe.get_state_snapshot()
	state["last_record"]["wall_elapsed_ms"] = 0
	assert_int(probe.get_last_record()["active_elapsed_ms"]).is_equal(60000)
	assert_int(probe.get_state_snapshot()["last_record"]["wall_elapsed_ms"]).is_equal(
		60000
	)


func test_same_entity_title_clears_finished_run_and_starts_fresh() -> void:
	var probe := _probe()
	probe.apply_snapshot(
		_snapshot(35, JourneyFlowSystem.PHASE_PROLOGUE_1),
		1000
	)
	probe.apply_snapshot(
		_snapshot(35, JourneyFlowSystem.PHASE_MAP, {"paused": true}),
		4000
	)
	probe.apply_snapshot(
		_snapshot(35, JourneyFlowSystem.PHASE_TRAVEL_NOTE),
		7000
	)

	var reset := probe.apply_snapshot(
		_snapshot(35, JourneyFlowSystem.PHASE_TITLE),
		9000
	)
	assert_bool(reset["started"]).is_false()
	assert_bool(reset["finished"]).is_false()
	assert_int(reset["started_at_ms"]).is_equal(0)
	assert_int(reset["finished_at_ms"]).is_equal(0)
	assert_int(reset["wall_elapsed_ms"]).is_equal(0)
	assert_int(reset["active_elapsed_ms"]).is_equal(0)
	assert_int(reset["paused_elapsed_ms"]).is_equal(0)
	assert_bool(reset["paused"]).is_false()
	assert_str(String(reset["last_phase_id"])).is_equal(
		String(JourneyFlowSystem.PHASE_TITLE)
	)
	assert_bool(reset["last_record"].is_empty()).is_true()
	assert_bool(probe.get_last_record().is_empty()).is_true()

	var restarted := probe.simulate_apply_snapshot(
		_snapshot(35, JourneyFlowSystem.PHASE_PROLOGUE_1),
		12000
	)
	assert_bool(restarted["started"]).is_true()
	assert_bool(restarted["finished"]).is_false()
	assert_int(restarted["started_at_ms"]).is_equal(12000)
	assert_int(restarted["finished_at_ms"]).is_equal(0)
	assert_int(restarted["wall_elapsed_ms"]).is_equal(0)
	assert_int(restarted["active_elapsed_ms"]).is_equal(0)
	assert_int(restarted["paused_elapsed_ms"]).is_equal(0)
	assert_bool(restarted["last_record"].is_empty()).is_true()


func test_same_entity_restarted_run_emits_one_record_per_completion() -> void:
	var probe := _probe()
	var records: Array[Dictionary] = []
	probe.journey_timing_recorded.connect(
		func(record: Dictionary) -> void:
			records.append(record.duplicate(true))
	)

	probe.simulate_apply_snapshot(
		_snapshot(36, JourneyFlowSystem.PHASE_PROLOGUE_1),
		1000
	)
	probe.simulate_apply_snapshot(
		_snapshot(36, JourneyFlowSystem.PHASE_TRAVEL_NOTE),
		5000
	)
	probe.simulate_apply_snapshot(
		_snapshot(36, JourneyFlowSystem.PHASE_TRAVEL_NOTE),
		6000
	)
	assert_int(records.size()).is_equal(1)

	var reset := probe.simulate_apply_snapshot(
		_snapshot(36, JourneyFlowSystem.PHASE_TITLE),
		7000
	)
	assert_bool(reset["last_record"].is_empty()).is_true()
	probe.simulate_apply_snapshot(
		_snapshot(36, JourneyFlowSystem.PHASE_PROLOGUE_1),
		10000
	)
	probe.simulate_apply_snapshot(
		_snapshot(36, JourneyFlowSystem.PHASE_TRAVEL_NOTE),
		16000
	)
	probe.simulate_apply_snapshot(
		_snapshot(36, JourneyFlowSystem.PHASE_TRAVEL_NOTE),
		17000
	)

	assert_int(records.size()).is_equal(2)
	assert_int(records[0]["started_at_ms"]).is_equal(1000)
	assert_int(records[0]["finished_at_ms"]).is_equal(5000)
	assert_int(records[0]["active_elapsed_ms"]).is_equal(4000)
	assert_int(records[1]["started_at_ms"]).is_equal(10000)
	assert_int(records[1]["finished_at_ms"]).is_equal(16000)
	assert_int(records[1]["active_elapsed_ms"]).is_equal(6000)
	assert_int(probe.get_last_record()["started_at_ms"]).is_equal(10000)


func test_budget_is_strict_and_over_budget_never_blocks_completion() -> void:
	var probe := _probe()
	probe.simulate_apply_snapshot(
		_snapshot(40, JourneyFlowSystem.PHASE_PROLOGUE_1),
		0
	)
	var under := probe.simulate_apply_snapshot(
		_snapshot(40, JourneyFlowSystem.PHASE_TRAVEL_NOTE),
		239999
	)
	assert_bool(under["finished"]).is_true()
	assert_bool(under["within_budget"]).is_true()

	probe.simulate_apply_snapshot(
		_snapshot(41, JourneyFlowSystem.PHASE_PROLOGUE_1),
		300000
	)
	var exact_limit := probe.simulate_apply_snapshot(
		_snapshot(41, JourneyFlowSystem.PHASE_TRAVEL_NOTE),
		540000
	)
	assert_bool(exact_limit["finished"]).is_true()
	assert_bool(exact_limit["within_budget"]).is_false()
	assert_int(exact_limit["active_elapsed_ms"]).is_equal(240000)
	assert_int(probe.get_last_record()["entity_id"]).is_equal(41)


func test_new_entity_resets_record_and_can_start_a_fresh_run() -> void:
	var probe := _probe()
	probe.simulate_apply_snapshot(
		_snapshot(50, JourneyFlowSystem.PHASE_PROLOGUE_1),
		100
	)
	probe.simulate_apply_snapshot(
		_snapshot(50, JourneyFlowSystem.PHASE_TRAVEL_NOTE),
		1100
	)
	var reset := probe.simulate_apply_snapshot(
		_snapshot(51, JourneyFlowSystem.PHASE_TITLE),
		1200
	)
	assert_int(reset["entity_id"]).is_equal(51)
	assert_bool(reset["started"]).is_false()
	assert_bool(reset["finished"]).is_false()
	assert_bool(reset["last_record"].is_empty()).is_true()
	var restarted := probe.simulate_apply_snapshot(
		_snapshot(51, JourneyFlowSystem.PHASE_PROLOGUE_1),
		1300
	)
	assert_bool(restarted["started"]).is_true()
	assert_int(restarted["started_at_ms"]).is_equal(1300)


func test_non_monotonic_injected_time_never_creates_negative_duration() -> void:
	var probe := _probe()
	probe.simulate_apply_snapshot(
		_snapshot(60, JourneyFlowSystem.PHASE_PROLOGUE_1),
		100
	)
	probe.simulate_apply_snapshot(
		_snapshot(60, JourneyFlowSystem.PHASE_MAP),
		50
	)
	var finished := probe.simulate_apply_snapshot(
		_snapshot(60, JourneyFlowSystem.PHASE_TRAVEL_NOTE),
		200
	)
	assert_int(finished["wall_elapsed_ms"]).is_equal(100)
	assert_int(finished["active_elapsed_ms"]).is_equal(100)
	assert_int(finished["paused_elapsed_ms"]).is_equal(0)


func _probe() -> JourneyTimingProbe:
	var probe := auto_free(JourneyTimingProbe.new()) as JourneyTimingProbe
	add_child(probe)
	return probe


func _snapshot(
	entity_id: int,
	phase_id: StringName,
	overrides: Dictionary = {}
) -> Dictionary:
	var snapshot := {
		"entity_id": entity_id,
		"phase_id": phase_id,
		"paused": false,
	}
	snapshot.merge(overrides, true)
	return snapshot
