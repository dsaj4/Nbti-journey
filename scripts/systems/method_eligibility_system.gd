class_name MethodEligibilitySystem
extends System


static func simulate_eligibility(
	held_method_ids: Array[StringName],
	scene_requirement: SceneRequirement,
	method_definitions: Array[MethodDefinition],
	method_scene_copies: Array[MethodSceneCopy] = []
) -> EligibilitySnapshot:
	var snapshot := EligibilitySnapshot.new()
	if scene_requirement == null:
		return snapshot
	snapshot.scene_id = scene_requirement.scene_id

	var definitions_by_id: Dictionary = {}
	for definition in method_definitions:
		if definition != null:
			definitions_by_id[definition.method_id] = definition

	var copies_by_method: Dictionary = {}
	for copy in method_scene_copies:
		if copy != null and copy.scene_id == scene_requirement.scene_id:
			copies_by_method[copy.method_id] = copy

	var evaluated_method_ids: Dictionary = {}
	for method_id in held_method_ids:
		if evaluated_method_ids.has(method_id):
			continue
		evaluated_method_ids[method_id] = true
		if not definitions_by_id.has(method_id):
			continue
		var definition := definitions_by_id[method_id] as MethodDefinition
		if not _method_covers_scene(definition, scene_requirement):
			continue
		snapshot.eligible_method_ids.append(method_id)
		if copies_by_method.has(method_id):
			var copy := copies_by_method[method_id] as MethodSceneCopy
			if copy.reason_key != &"":
				snapshot.reason_copy_keys[method_id] = copy.reason_key
	return snapshot


static func _method_covers_scene(
	definition: MethodDefinition,
	scene_requirement: SceneRequirement
) -> bool:
	for acceptable_requirement in scene_requirement.acceptable_requirements:
		if _method_covers_requirement(definition, acceptable_requirement):
			return true
	return false


static func _method_covers_requirement(
	definition: MethodDefinition,
	required_capabilities: Array
) -> bool:
	for required_capability in required_capabilities:
		if not definition.capabilities.has(StringName(required_capability)):
			return false
	return not required_capabilities.is_empty()
