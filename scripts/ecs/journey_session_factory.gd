class_name JourneySessionFactory
extends RefCounted

const SESSION_NAME := &"JourneySession"
const SESSION_ID := "journey_session"


func create_session(world: World) -> JourneySession:
	return create_or_replace_session(world)


func replace_session(world: World) -> JourneySession:
	return create_or_replace_session(world)


func create_or_replace_session(world: World) -> JourneySession:
	if world == null:
		push_error("JourneySessionFactory requires a World")
		return null

	_remove_existing_sessions(world)
	var session := JourneySession.new()
	session.name = SESSION_NAME
	session.id = SESSION_ID
	world.add_entity(session)
	return session


func get_session(world: World) -> JourneySession:
	if world == null:
		return null
	for entity in world.entities:
		if entity is JourneySession:
			return entity as JourneySession
	return null


func count_sessions(world: World) -> int:
	if world == null:
		return 0
	var count := 0
	for entity in world.entities:
		if entity is JourneySession:
			count += 1
	return count


func _remove_existing_sessions(world: World) -> void:
	for entity in world.entities.duplicate():
		if not entity is JourneySession and entity.id != SESSION_ID:
			continue
		entity.name = "RetiredJourneySession_%d" % entity.get_instance_id()
		world.remove_entity(entity)
