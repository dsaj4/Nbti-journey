class_name RouteInkSystem
extends System

signal route_completed(route_id: StringName)

const LOGIC_GROUP := "logic"
const DEFAULT_ROUTE_DURATION_SECONDS := 1.2
const AZEN_ROUTE_ID := &"azen_route"
const LIQING_ROUTE_ID := &"liqing_route"
const SUPPORTED_ROUTE_IDS := [AZEN_ROUTE_ID, LIQING_ROUTE_ID]

@export var route_duration_seconds: float = DEFAULT_ROUTE_DURATION_SECONDS


func deps() -> Dictionary[int, Array]:
	return {
		Runs.After: [RouteOutcomeSystem],
		Runs.Before: [TravelNoteSystem],
	}


func query() -> QueryBuilder:
	return q.with_all([
		C_JourneyPhase,
		C_RouteChoice,
		C_RouteInkProgress,
	])


func process(entities: Array[Entity], _components: Array, delta: float) -> void:
	for entity in entities:
		var phase := entity.get_component(C_JourneyPhase) as C_JourneyPhase
		if phase.phase_id != JourneyFlowSystem.PHASE_ROUTE_TRAVEL:
			continue

		var route := entity.get_component(C_RouteChoice) as C_RouteChoice
		var ink := entity.get_component(C_RouteInkProgress) as C_RouteInkProgress
		if not _is_supported_route(route.route_id):
			continue
		if ink.route_id != &"" and ink.route_id != route.route_id:
			continue
		if ink.complete:
			continue

		var simulation := simulate_route_progress(
			route.route_id,
			ink.normalized_progress,
			delta,
			route_duration_seconds
		)
		ink.route_id = simulation["route_id"]
		ink.normalized_progress = maxf(
			clampf(ink.normalized_progress, 0.0, 1.0),
			float(simulation["normalized_progress"])
		)
		if bool(simulation["complete"]):
			ink.complete = true
			route_completed.emit(ink.route_id)


static func simulate_route_progress(
	route_id: StringName,
	normalized_progress: float,
	delta: float,
	duration_seconds: float = DEFAULT_ROUTE_DURATION_SECONDS
) -> Dictionary:
	if not _is_supported_route(route_id):
		return {
			"route_id": &"",
			"normalized_progress": 0.0,
			"complete": false,
		}

	var current_progress := clampf(normalized_progress, 0.0, 1.0)
	var safe_duration := maxf(duration_seconds, 0.000001)
	var next_progress := clampf(
		current_progress + maxf(delta, 0.0) / safe_duration,
		0.0,
		1.0
	)
	return {
		"route_id": route_id,
		"normalized_progress": next_progress,
		"complete": next_progress >= 1.0,
	}


static func _is_supported_route(route_id: StringName) -> bool:
	return route_id in SUPPORTED_ROUTE_IDS
