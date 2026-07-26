class_name RouteInkPresenter
extends RefCounted

const AZEN_ROUTE_ID := &"azen_route"
const LIQING_ROUTE_ID := &"liqing_route"

const COMMON_ORIGIN := Vector2(0.43, 0.92)
const AZEN_GUIDE := Vector2(0.49, 0.31)
const LIQING_GUIDE := Vector2(0.20, 0.76)
const SHARED_MERGE := Vector2(0.66, 0.60)
const SCAR_GATE := Vector2(0.82, 0.42)

const _POST_MERGE_BEND := Vector2(0.73, 0.53)
const _DISTANCE_EPSILON := 0.00001

var _route_line: Line2D = null


func _init(route_line: Line2D = null) -> void:
	_route_line = route_line


func apply_snapshot(snapshot: Dictionary, map_size: Vector2) -> PackedVector2Array:
	var route_id := StringName(snapshot.get("route_id", &""))
	var progress := float(snapshot.get("normalized_progress", 0.0))
	return apply_progress(route_id, progress, map_size)


func apply_progress(
	route_id: StringName,
	progress: float,
	map_size: Vector2
) -> PackedVector2Array:
	var visible_points := simulate_visible_points(route_id, progress, map_size)
	if _route_line == null or not is_instance_valid(_route_line):
		return visible_points
	_route_line.points = visible_points
	_route_line.visible = visible_points.size() > 1
	return visible_points


static func simulate_visible_points(
	route_id: StringName,
	progress: float,
	map_size: Vector2
) -> PackedVector2Array:
	if map_size.x <= 0.0 or map_size.y <= 0.0:
		return PackedVector2Array()

	var full_route := _scaled_route_points(route_id, map_size)
	if full_route.is_empty():
		return full_route

	var clamped_progress := clampf(progress, 0.0, 1.0)
	if clamped_progress <= 0.0:
		return PackedVector2Array([full_route[0]])
	if clamped_progress >= 1.0:
		return full_route

	var total_length := _polyline_length(full_route)
	if total_length <= _DISTANCE_EPSILON:
		return PackedVector2Array([full_route[0]])

	var remaining_distance := total_length * clamped_progress
	var visible := PackedVector2Array([full_route[0]])
	for index in range(1, full_route.size()):
		var segment_start := full_route[index - 1]
		var segment_end := full_route[index]
		var segment_length := segment_start.distance_to(segment_end)
		if segment_length <= _DISTANCE_EPSILON:
			continue
		if remaining_distance >= segment_length:
			visible.append(segment_end)
			remaining_distance -= segment_length
			if remaining_distance <= _DISTANCE_EPSILON:
				break
			continue
		visible.append(
			segment_start.lerp(segment_end, remaining_distance / segment_length)
		)
		break
	return visible


static func origin_to_guide_points(
	route_id: StringName,
	map_size: Vector2
) -> PackedVector2Array:
	if map_size.x <= 0.0 or map_size.y <= 0.0:
		return PackedVector2Array()

	var guide_point: Vector2
	match route_id:
		AZEN_ROUTE_ID:
			guide_point = AZEN_GUIDE
		LIQING_ROUTE_ID:
			guide_point = LIQING_GUIDE
		_:
			return PackedVector2Array()

	var selected_points := PackedVector2Array()
	for point in _normalized_route_points(route_id):
		selected_points.append(Vector2(point.x * map_size.x, point.y * map_size.y))
		if point.is_equal_approx(guide_point):
			return selected_points
	return PackedVector2Array()


static func _scaled_route_points(
	route_id: StringName,
	map_size: Vector2
) -> PackedVector2Array:
	var normalized_points := _normalized_route_points(route_id)
	var scaled_points := PackedVector2Array()
	for point in normalized_points:
		scaled_points.append(Vector2(point.x * map_size.x, point.y * map_size.y))
	return scaled_points


static func _normalized_route_points(route_id: StringName) -> PackedVector2Array:
	match route_id:
		AZEN_ROUTE_ID:
			return PackedVector2Array([
				COMMON_ORIGIN,
				Vector2(0.45, 0.78),
				Vector2(0.47, 0.56),
				AZEN_GUIDE,
				Vector2(0.55, 0.40),
				Vector2(0.61, 0.51),
				SHARED_MERGE,
				_POST_MERGE_BEND,
				SCAR_GATE,
			])
		LIQING_ROUTE_ID:
			return PackedVector2Array([
				COMMON_ORIGIN,
				Vector2(0.35, 0.86),
				Vector2(0.27, 0.80),
				LIQING_GUIDE,
				Vector2(0.30, 0.70),
				Vector2(0.43, 0.69),
				Vector2(0.55, 0.65),
				SHARED_MERGE,
				_POST_MERGE_BEND,
				SCAR_GATE,
			])
	return PackedVector2Array()


static func _polyline_length(points: PackedVector2Array) -> float:
	var total := 0.0
	for index in range(1, points.size()):
		total += points[index - 1].distance_to(points[index])
	return total
