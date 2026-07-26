extends GdUnitTestSuite

const MAP_SIZES := [
	Vector2(1280.0, 504.0),
	Vector2(1440.0, 630.0),
	Vector2(1024.0, 403.2),
]
const ROUTE_IDS := [
	RouteInkSystem.AZEN_ROUTE_ID,
	RouteInkSystem.LIQING_ROUTE_ID,
]
const EPSILON := 0.001


func after_test() -> void:
	if ECS.world != null:
		ECS.set("world", null)


func test_simulate_route_progress_covers_zero_mid_one_and_clamps() -> void:
	for route_id in ROUTE_IDS:
		var at_zero := RouteInkSystem.simulate_route_progress(route_id, 0.0, 0.0)
		var at_mid := RouteInkSystem.simulate_route_progress(route_id, 0.0, 0.6)
		var at_one := RouteInkSystem.simulate_route_progress(route_id, 0.75, 0.3)
		var below_zero := RouteInkSystem.simulate_route_progress(
			route_id,
			-2.0,
			-1.0
		)
		var above_one := RouteInkSystem.simulate_route_progress(
			route_id,
			2.0,
			0.0
		)

		assert_float(at_zero["normalized_progress"]).is_equal_approx(0.0, EPSILON)
		assert_bool(at_zero["complete"]).is_false()
		assert_float(at_mid["normalized_progress"]).is_equal_approx(0.5, EPSILON)
		assert_bool(at_mid["complete"]).is_false()
		assert_float(at_one["normalized_progress"]).is_equal_approx(1.0, EPSILON)
		assert_bool(at_one["complete"]).is_true()
		assert_float(below_zero["normalized_progress"]).is_equal_approx(
			0.0,
			EPSILON
		)
		assert_float(above_one["normalized_progress"]).is_equal_approx(
			1.0,
			EPSILON
		)

	var unknown := RouteInkSystem.simulate_route_progress(&"unknown_route", 0.5, 1.0)
	assert_str(String(unknown["route_id"])).is_equal("")
	assert_float(unknown["normalized_progress"]).is_equal_approx(0.0, EPSILON)
	assert_bool(unknown["complete"]).is_false()


func test_runtime_progresses_only_during_route_travel_and_is_monotonic() -> void:
	var fixture := _route_fixture(RouteInkSystem.AZEN_ROUTE_ID)
	var world := fixture["world"] as World
	var system := fixture["system"] as RouteInkSystem
	var phase := fixture["phase"] as C_JourneyPhase
	var ink := fixture["ink"] as C_RouteInkProgress
	system.route_duration_seconds = 1.0

	phase.phase_id = JourneyFlowSystem.PHASE_MAP
	world.process(0.4, RouteInkSystem.LOGIC_GROUP)
	assert_float(ink.normalized_progress).is_equal_approx(0.0, EPSILON)
	assert_str(String(ink.route_id)).is_equal("")

	phase.phase_id = JourneyFlowSystem.PHASE_ROUTE_TRAVEL
	world.process(0.4, RouteInkSystem.LOGIC_GROUP)
	assert_float(ink.normalized_progress).is_equal_approx(0.4, EPSILON)
	assert_str(String(ink.route_id)).is_equal("azen_route")

	world.process(-2.0, RouteInkSystem.LOGIC_GROUP)
	assert_float(ink.normalized_progress).is_equal_approx(0.4, EPSILON)
	world.process(0.2, RouteInkSystem.LOGIC_GROUP)
	assert_float(ink.normalized_progress).is_equal_approx(0.6, EPSILON)

	phase.phase_id = JourneyFlowSystem.PHASE_MAP
	world.process(10.0, RouteInkSystem.LOGIC_GROUP)
	assert_float(ink.normalized_progress).is_equal_approx(0.6, EPSILON)
	assert_bool(ink.complete).is_false()


func test_runtime_emits_completion_once_and_fresh_session_resets_progress() -> void:
	var fixture := _route_fixture(RouteInkSystem.LIQING_ROUTE_ID)
	var world := fixture["world"] as World
	var system := fixture["system"] as RouteInkSystem
	var phase := fixture["phase"] as C_JourneyPhase
	var ink := fixture["ink"] as C_RouteInkProgress
	var completed_routes: Array[StringName] = []
	system.route_duration_seconds = 1.0
	system.route_completed.connect(
		func(route_id: StringName) -> void:
			completed_routes.append(route_id)
	)

	phase.phase_id = JourneyFlowSystem.PHASE_ROUTE_TRAVEL
	world.process(0.4, RouteInkSystem.LOGIC_GROUP)
	world.process(0.6, RouteInkSystem.LOGIC_GROUP)
	for _index in 6:
		world.process(1.0, RouteInkSystem.LOGIC_GROUP)

	assert_float(ink.normalized_progress).is_equal_approx(1.0, EPSILON)
	assert_bool(ink.complete).is_true()
	assert_int(completed_routes.size()).is_equal(1)
	assert_str(String(completed_routes[0])).is_equal("liqing_route")

	var replacement := JourneySessionFactory.new().replace_session(world)
	var reset_ink := replacement.get_component(C_RouteInkProgress) as C_RouteInkProgress
	assert_str(String(reset_ink.route_id)).is_equal("")
	assert_float(reset_ink.normalized_progress).is_equal_approx(0.0, EPSILON)
	assert_bool(reset_ink.complete).is_false()
	assert_int(completed_routes.size()).is_equal(1)


func test_real_game_world_routes_emit_one_checkpoint_then_enter_scar_gate() -> void:
	for guide_id in [&"azen", &"liqing"]:
		var game_world := auto_free(GameWorld.new()) as GameWorld
		add_child(game_world)
		game_world.set_process(false)
		var bundle := JourneyFlowSystem.route_bundle_for_guide(guide_id)
		var setup_results: Array[Dictionary] = [
			game_world.simulate_start_journey(),
			game_world.simulate_advance_prologue(),
			game_world.simulate_advance_prologue(),
			game_world.simulate_commit_route(guide_id),
			game_world.simulate_guide_encounter_completed(),
			game_world.simulate_guide_reward_completed(),
		]
		for result in setup_results:
			assert_bool(result["accepted"]).is_true()

		var completion := game_world.simulate_route_travel_completed()
		var pending: Dictionary = completion["checkpoint_pending_snapshot"]
		var settled: Dictionary = completion["snapshot"]
		assert_bool(completion["accepted"]).is_true()
		assert_str(String(pending["phase_id"])).is_equal("route_travel")
		assert_bool(pending["route_ink_complete"]).is_true()
		assert_int(pending["queued_intents"].size()).is_equal(1)
		assert_bool(pending["queued_intents"][0] == JourneyFlowSystem.make_checkpoint(
			JourneyFlowSystem.CHECKPOINT_ROUTE_TRAVEL_COMPLETED,
			{
				"route_id": bundle["route_id"],
				"scene_id": JourneyFlowSystem.SCENE_SCAR_GATE,
			}
		)).is_true()
		assert_str(String(settled["phase_id"])).is_equal("scar_gate_initial")
		assert_str(String(settled["scene_id"])).is_equal("scar_gate")
		assert_int(settled["queued_intents"].size()).is_equal(0)
		game_world.process_logic(10.0)
		assert_int(game_world.get_session_snapshot()["queued_intents"].size()).is_equal(0)


func test_real_dag_places_route_ink_between_outcome_and_travel_note() -> void:
	var game_world := auto_free(GameWorld.new()) as GameWorld
	add_child(game_world)
	game_world.set_process(false)
	var systems: Array = game_world.get_world().systems_by_group[GameWorld.LOGIC_GROUP]
	var route_ink := game_world.get_route_ink_system()

	assert_int(systems.size()).is_equal(6)
	assert_bool(systems[4] == route_ink).is_true()
	assert_bool(systems[5] == game_world.get_travel_note_system()).is_true()
	assert_bool(route_ink.deps()[System.Runs.After].has(RouteOutcomeSystem)).is_true()
	assert_bool(route_ink.deps()[System.Runs.Before].has(TravelNoteSystem)).is_true()


func test_simulate_visible_points_uses_even_length_reveal_for_all_map_sizes() -> void:
	for map_size in MAP_SIZES:
		for route_id in ROUTE_IDS:
			var at_zero := RouteInkPresenter.simulate_visible_points(
				route_id,
				0.0,
				map_size
			)
			var partial := RouteInkPresenter.simulate_visible_points(
				route_id,
				0.37,
				map_size
			)
			var full := RouteInkPresenter.simulate_visible_points(
				route_id,
				1.0,
				map_size
			)

			assert_int(at_zero.size()).is_equal(1)
			_assert_vector_approx(
				at_zero[0],
				_scale(RouteInkPresenter.COMMON_ORIGIN, map_size)
			)
			assert_float(_polyline_length(partial)).is_equal_approx(
				_polyline_length(full) * 0.37,
				0.01
			)
			_assert_vector_approx(
				full[full.size() - 1],
				_scale(RouteInkPresenter.SCAR_GATE, map_size)
			)
			_assert_contains_point(
				full,
				_scale(RouteInkPresenter.SHARED_MERGE, map_size)
			)
			var guide := (
				RouteInkPresenter.AZEN_GUIDE
				if route_id == RouteInkSystem.AZEN_ROUTE_ID
				else RouteInkPresenter.LIQING_GUIDE
			)
			_assert_contains_point(full, _scale(guide, map_size))
			_assert_within_map(full, map_size)


func test_route_geometry_shares_origin_merge_and_gate_exactly() -> void:
	for map_size in MAP_SIZES:
		var azen := RouteInkPresenter.simulate_visible_points(
			RouteInkSystem.AZEN_ROUTE_ID,
			1.0,
			map_size
		)
		var liqing := RouteInkPresenter.simulate_visible_points(
			RouteInkSystem.LIQING_ROUTE_ID,
			1.0,
			map_size
		)
		_assert_vector_approx(azen[0], liqing[0])
		_assert_vector_approx(azen[azen.size() - 1], liqing[liqing.size() - 1])

		var merge := _scale(RouteInkPresenter.SHARED_MERGE, map_size)
		var azen_merge_index := _find_point(azen, merge)
		var liqing_merge_index := _find_point(liqing, merge)
		assert_bool(azen_merge_index >= 0).is_true()
		assert_bool(liqing_merge_index >= 0).is_true()
		assert_int(azen.size() - azen_merge_index).is_equal(
			liqing.size() - liqing_merge_index
		)
		for offset in range(azen.size() - azen_merge_index):
			_assert_vector_approx(
				azen[azen_merge_index + offset],
				liqing[liqing_merge_index + offset]
			)


func test_origin_to_guide_points_are_exact_canonical_route_prefixes() -> void:
	for map_size in MAP_SIZES:
		for route_id in ROUTE_IDS:
			var full_route := RouteInkPresenter.simulate_visible_points(
				route_id,
				1.0,
				map_size
			)
			var segment := RouteInkPresenter.origin_to_guide_points(
				route_id,
				map_size
			)
			var guide := (
				RouteInkPresenter.AZEN_GUIDE
				if route_id == RouteInkPresenter.AZEN_ROUTE_ID
				else RouteInkPresenter.LIQING_GUIDE
			)
			var guide_index := _find_point(full_route, _scale(guide, map_size))

			assert_bool(guide_index > 0).is_true()
			assert_int(segment.size()).is_equal(guide_index + 1)
			for index in segment.size():
				_assert_vector_approx(segment[index], full_route[index])


func test_origin_to_guide_points_clear_for_unknown_routes_and_invalid_bounds() -> void:
	for invalid_size in [Vector2.ZERO, Vector2(-1.0, 504.0), Vector2(1280.0, -1.0)]:
		assert_int(RouteInkPresenter.origin_to_guide_points(
			RouteInkPresenter.AZEN_ROUTE_ID,
			invalid_size
		).size()).is_equal(0)
	assert_int(RouteInkPresenter.origin_to_guide_points(
		&"unknown_route",
		MAP_SIZES[0]
	).size()).is_equal(0)


func test_visible_points_clamp_unknown_routes_and_presenter_reuses_one_line() -> void:
	var map_size := MAP_SIZES[0] as Vector2
	var below_zero := RouteInkPresenter.simulate_visible_points(
		RouteInkSystem.AZEN_ROUTE_ID,
		-4.0,
		map_size
	)
	var above_one := RouteInkPresenter.simulate_visible_points(
		RouteInkSystem.AZEN_ROUTE_ID,
		4.0,
		map_size
	)
	var at_one := RouteInkPresenter.simulate_visible_points(
		RouteInkSystem.AZEN_ROUTE_ID,
		1.0,
		map_size
	)
	assert_int(below_zero.size()).is_equal(1)
	assert_int(above_one.size()).is_equal(at_one.size())
	assert_int(
		RouteInkPresenter.simulate_visible_points(&"unknown_route", 0.5, map_size).size()
	).is_equal(0)
	assert_int(
		RouteInkPresenter.simulate_visible_points(
			RouteInkSystem.AZEN_ROUTE_ID,
			0.5,
			Vector2.ZERO
		).size()
	).is_equal(0)

	var parent := auto_free(Node2D.new()) as Node2D
	parent.name = "RouteLayer"
	add_child(parent)
	var line := Line2D.new()
	line.name = "RouteInk"
	line.width = 7.0
	line.default_color = Color(0.55, 0.12, 0.08, 0.9)
	parent.add_child(line)
	var presenter := RouteInkPresenter.new(line)
	var line_id := line.get_instance_id()
	var child_count := parent.get_child_count()
	var original_color := line.default_color

	for restart_index in 10:
		var route_id := ROUTE_IDS[restart_index % ROUTE_IDS.size()] as StringName
		var applied := presenter.apply_progress(route_id, 1.0, map_size)
		assert_int(applied.size()).is_greater(1)
		assert_bool(line.visible).is_true()
		presenter.apply_snapshot(
			{"route_id": &"", "normalized_progress": 0.0},
			map_size
		)
		assert_int(line.points.size()).is_equal(0)
		assert_bool(line.visible).is_false()
		assert_int(line.get_instance_id()).is_equal(line_id)
		assert_int(parent.get_child_count()).is_equal(child_count)

	assert_float(line.width).is_equal_approx(7.0, EPSILON)
	assert_bool(line.default_color.is_equal_approx(original_color)).is_true()


func _route_fixture(route_id: StringName) -> Dictionary:
	var world := auto_free(World.new()) as World
	world.name = "RouteInkTestWorld"
	world.entity_nodes_root = NodePath(".")
	world.system_nodes_root = NodePath(".")
	add_child(world)
	ECS.set("world", world)

	var system := RouteInkSystem.new()
	system.name = "RouteInkSystem"
	system.group = RouteInkSystem.LOGIC_GROUP
	world.add_system(system, true)
	world.finalize_system_setup()

	var session := JourneySession.new()
	session.name = "JourneySession"
	session.id = "route_ink_test_session"
	world.add_entity(session)
	var route := session.get_component(C_RouteChoice) as C_RouteChoice
	route.route_id = route_id
	return {
		"world": world,
		"system": system,
		"session": session,
		"phase": session.get_component(C_JourneyPhase),
		"ink": session.get_component(C_RouteInkProgress),
	}


func _scale(point: Vector2, map_size: Vector2) -> Vector2:
	return Vector2(point.x * map_size.x, point.y * map_size.y)


func _polyline_length(points: PackedVector2Array) -> float:
	var total := 0.0
	for index in range(1, points.size()):
		total += points[index - 1].distance_to(points[index])
	return total


func _find_point(points: PackedVector2Array, expected: Vector2) -> int:
	for index in points.size():
		if points[index].is_equal_approx(expected):
			return index
	return -1


func _assert_contains_point(
	points: PackedVector2Array,
	expected: Vector2
) -> void:
	assert_bool(_find_point(points, expected) >= 0).is_true()


func _assert_within_map(points: PackedVector2Array, map_size: Vector2) -> void:
	for point in points:
		assert_bool(point.x >= 0.0 and point.x <= map_size.x).is_true()
		assert_bool(point.y >= 0.0 and point.y <= map_size.y).is_true()


func _assert_vector_approx(actual: Vector2, expected: Vector2) -> void:
	assert_float(actual.x).is_equal_approx(expected.x, EPSILON)
	assert_float(actual.y).is_equal_approx(expected.y, EPSILON)
