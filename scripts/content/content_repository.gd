class_name ContentRepository
extends RefCounted

const METHODS_PATH := "res://data/methods.json"
const SCENES_PATH := "res://data/scenes.json"
const METHOD_SCENE_COPY_PATH := "res://data/method_scene_copy.json"

const KNOWN_CAPABILITIES := {
	"inspect_assumption": true,
	"test_scope_condition": true,
	"verify_trace": true,
	"cross_check_sources": true,
	"compare_action_cost": true,
	"identify_cost_bearer": true,
}

var _methods: Dictionary = {}
var _scenes: Dictionary = {}
var _copies: Dictionary = {}
var _copy_keys_by_pair: Dictionary = {}
var _errors: Array[String] = []


func load_all() -> bool:
	_clear_state()
	var texts: Dictionary = {}
	for path in [METHODS_PATH, SCENES_PATH, METHOD_SCENE_COPY_PATH]:
		if not FileAccess.file_exists(path):
			_errors.append("%s: file does not exist" % path)
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			_errors.append("%s: could not open file (error %d)" % [path, FileAccess.get_open_error()])
			continue
		texts[path] = file.get_as_text()
	if not _errors.is_empty():
		return false
	return _load_from_json_texts(
		String(texts[METHODS_PATH]),
		String(texts[SCENES_PATH]),
		String(texts[METHOD_SCENE_COPY_PATH])
	)


func simulate_load_from_json(
	methods_json: String,
	scenes_json: String,
	method_scene_copy_json: String
) -> bool:
	return _load_from_json_texts(methods_json, scenes_json, method_scene_copy_json)


func get_errors() -> Array[String]:
	var result: Array[String] = []
	result.append_array(_errors)
	return result


func get_method_definition(method_id: StringName) -> MethodDefinition:
	if not _methods.has(method_id):
		return null
	return _clone_method(_methods[method_id] as MethodDefinition)


func get_scene_requirement(scene_id: StringName) -> SceneRequirement:
	if not _scenes.has(scene_id):
		return null
	return _clone_scene(_scenes[scene_id] as SceneRequirement)


func get_method_scene_copy(copy_key: StringName) -> MethodSceneCopy:
	if not _copies.has(copy_key):
		return null
	return _clone_copy(_copies[copy_key] as MethodSceneCopy)


func find_method_scene_copy(method_id: StringName, scene_id: StringName) -> MethodSceneCopy:
	var pair := _pair_key(method_id, scene_id)
	if not _copy_keys_by_pair.has(pair):
		return null
	return get_method_scene_copy(_copy_keys_by_pair[pair])


func get_method_definitions() -> Array[MethodDefinition]:
	var result: Array[MethodDefinition] = []
	var ids: Array[StringName] = []
	for method_id in _methods.keys():
		ids.append(method_id)
	ids.sort()
	for method_id in ids:
		result.append(_clone_method(_methods[method_id] as MethodDefinition))
	return result


func get_method_scene_copies() -> Array[MethodSceneCopy]:
	var result: Array[MethodSceneCopy] = []
	var keys: Array[StringName] = []
	for copy_key in _copies.keys():
		keys.append(copy_key)
	keys.sort()
	for copy_key in keys:
		result.append(_clone_copy(_copies[copy_key] as MethodSceneCopy))
	return result


func _load_from_json_texts(
	methods_json: String,
	scenes_json: String,
	method_scene_copy_json: String
) -> bool:
	_clear_state()
	var methods_document: Variant = _parse_json_document(methods_json, METHODS_PATH)
	var scenes_document: Variant = _parse_json_document(scenes_json, SCENES_PATH)
	var copy_document: Variant = _parse_json_document(
		method_scene_copy_json,
		METHOD_SCENE_COPY_PATH
	)

	var methods: Dictionary = {}
	var scenes: Dictionary = {}
	var copies: Dictionary = {}
	_parse_methods(methods_document, methods)
	_parse_scenes(scenes_document, scenes)
	_parse_method_scene_copies(copy_document, copies)
	var copy_keys_by_pair := _validate_references_and_copy_coverage(methods, scenes, copies)

	if not _errors.is_empty():
		return false
	_methods = methods
	_scenes = scenes
	_copies = copies
	_copy_keys_by_pair = copy_keys_by_pair
	return true


func _parse_json_document(json_text: String, source_path: String) -> Variant:
	var parser := JSON.new()
	var parse_result := parser.parse(json_text)
	if parse_result != OK:
		_errors.append(
			"%s:%d: invalid JSON: %s"
			% [source_path, parser.get_error_line(), parser.get_error_message()]
		)
		return null
	return parser.data


func _parse_methods(document: Variant, target: Dictionary) -> void:
	var entries := _get_entries(document, "methods", METHODS_PATH)
	for index in entries.size():
		var location := "%s.methods[%d]" % [METHODS_PATH, index]
		if typeof(entries[index]) != TYPE_DICTIONARY:
			_errors.append("%s must be an object" % location)
			continue
		var entry: Dictionary = entries[index]
		var errors_before := _errors.size()
		var method_id := _read_stable_id(entry, "method_id", location)
		if method_id != &"" and target.has(method_id):
			_errors.append("%s.method_id duplicates '%s'" % [location, method_id])
			continue

		var definition := MethodDefinition.new()
		definition.method_id = method_id
		definition.title_key = _read_stable_key(entry, "title_key", location)
		definition.title = _read_nonempty_text(entry, "title", location)
		definition.guide_id = _read_stable_id(entry, "guide_id", location)
		definition.guide_name_key = _read_stable_key(entry, "guide_name_key", location)
		definition.guide_name = _read_nonempty_text(entry, "guide_name", location)
		definition.prompt_key = _read_stable_key(entry, "prompt_key", location)
		definition.prompt = _read_nonempty_text(entry, "prompt", location)
		definition.blind_spot_key = _read_stable_key(entry, "blind_spot_key", location)
		definition.blind_spot = _read_nonempty_text(entry, "blind_spot", location)
		definition.capabilities = _read_capabilities(entry, "capabilities", location)
		if _errors.size() == errors_before:
			target[method_id] = definition


func _parse_scenes(document: Variant, target: Dictionary) -> void:
	var entries := _get_entries(document, "scenes", SCENES_PATH)
	for index in entries.size():
		var location := "%s.scenes[%d]" % [SCENES_PATH, index]
		if typeof(entries[index]) != TYPE_DICTIONARY:
			_errors.append("%s must be an object" % location)
			continue
		var entry: Dictionary = entries[index]
		var errors_before := _errors.size()
		var scene_id := _read_stable_id(entry, "scene_id", location)
		if scene_id != &"" and target.has(scene_id):
			_errors.append("%s.scene_id duplicates '%s'" % [location, scene_id])
			continue

		var requirement := SceneRequirement.new()
		requirement.scene_id = scene_id
		requirement.title_key = _read_stable_key(entry, "title_key", location)
		requirement.title = _read_nonempty_text(entry, "title", location)
		requirement.common_fact_key = _read_stable_key(entry, "common_fact_key", location)
		requirement.common_fact = _read_nonempty_text(entry, "common_fact", location)
		requirement.conflict_key = _read_stable_key(entry, "conflict_key", location)
		requirement.conflict = _read_nonempty_text(entry, "conflict", location)
		requirement.action_labels = _read_action_labels(entry, "action_labels", location)
		requirement.acceptable_requirements = _read_acceptable_requirements(
			entry,
			"acceptable_requirements",
			location
		)
		if _errors.size() == errors_before:
			target[scene_id] = requirement


func _parse_method_scene_copies(document: Variant, target: Dictionary) -> void:
	var entries := _get_entries(document, "method_scene_copy", METHOD_SCENE_COPY_PATH)
	for index in entries.size():
		var location := "%s.method_scene_copy[%d]" % [METHOD_SCENE_COPY_PATH, index]
		if typeof(entries[index]) != TYPE_DICTIONARY:
			_errors.append("%s must be an object" % location)
			continue
		var entry: Dictionary = entries[index]
		var errors_before := _errors.size()
		var copy_key := _read_stable_key(entry, "copy_key", location)
		if copy_key != &"" and target.has(copy_key):
			_errors.append("%s.copy_key duplicates '%s'" % [location, copy_key])
			continue

		var copy := MethodSceneCopy.new()
		copy.copy_key = copy_key
		copy.method_id = _read_stable_id(entry, "method_id", location)
		copy.scene_id = _read_stable_id(entry, "scene_id", location)
		copy.reason_key = _read_stable_key(entry, "reason_key", location)
		copy.reason = _read_nonempty_text(entry, "reason", location)
		copy.observation_key = _read_stable_key(entry, "observation_key", location)
		copy.observation = _read_nonempty_text(entry, "observation", location)
		copy.question_key = _read_stable_key(entry, "question_key", location)
		copy.question = _read_nonempty_text(entry, "question", location)
		if _errors.size() == errors_before:
			target[copy_key] = copy


func _validate_references_and_copy_coverage(
	methods: Dictionary,
	scenes: Dictionary,
	copies: Dictionary
) -> Dictionary:
	var copy_keys_by_pair: Dictionary = {}
	var authored_keys: Dictionary = {}
	for copy_value in copies.values():
		var copy := copy_value as MethodSceneCopy
		if not methods.has(copy.method_id):
			_errors.append(
				"%s: copy '%s' references unknown method_id '%s'"
				% [METHOD_SCENE_COPY_PATH, copy.copy_key, copy.method_id]
			)
		if not scenes.has(copy.scene_id):
			_errors.append(
				"%s: copy '%s' references unknown scene_id '%s'"
				% [METHOD_SCENE_COPY_PATH, copy.copy_key, copy.scene_id]
			)
		var pair := _pair_key(copy.method_id, copy.scene_id)
		if copy_keys_by_pair.has(pair):
			_errors.append(
				"%s: duplicate method-scene presentation for method '%s' and scene '%s'"
				% [METHOD_SCENE_COPY_PATH, copy.method_id, copy.scene_id]
			)
		else:
			copy_keys_by_pair[pair] = copy.copy_key

		for authored_key in [copy.reason_key, copy.observation_key, copy.question_key]:
			if authored_keys.has(authored_key):
				_errors.append(
					"%s: authored copy key '%s' is duplicated"
					% [METHOD_SCENE_COPY_PATH, authored_key]
				)
			else:
				authored_keys[authored_key] = copy.copy_key

	for method_value in methods.values():
		var method := method_value as MethodDefinition
		for scene_value in scenes.values():
			var scene := scene_value as SceneRequirement
			if _method_covers_scene(method, scene):
				var pair := _pair_key(method.method_id, scene.scene_id)
				if not copy_keys_by_pair.has(pair):
					_errors.append(
						"%s: missing presentation copy for eligible method '%s' and scene '%s'"
						% [METHOD_SCENE_COPY_PATH, method.method_id, scene.scene_id]
					)
	return copy_keys_by_pair


func _get_entries(document: Variant, field_name: String, source_path: String) -> Array:
	if typeof(document) != TYPE_DICTIONARY:
		_errors.append("%s: root must be an object" % source_path)
		return []
	var root: Dictionary = document
	var schema_version: Variant = root.get("schema_version")
	if (
		typeof(schema_version) not in [TYPE_INT, TYPE_FLOAT]
		or int(schema_version) != 1
	):
		_errors.append("%s.schema_version must equal 1" % source_path)
	var entries: Variant = root.get(field_name)
	if typeof(entries) != TYPE_ARRAY:
		_errors.append("%s.%s must be an array" % [source_path, field_name])
		return []
	if entries.is_empty():
		_errors.append("%s.%s must not be empty" % [source_path, field_name])
	return entries


func _read_nonempty_text(entry: Dictionary, field_name: String, location: String) -> String:
	var value: Variant = entry.get(field_name)
	if typeof(value) != TYPE_STRING or String(value).strip_edges().is_empty():
		_errors.append("%s.%s must be a non-empty string" % [location, field_name])
		return ""
	return String(value)


func _read_stable_id(entry: Dictionary, field_name: String, location: String) -> StringName:
	var value := _read_nonempty_text(entry, field_name, location)
	if value.is_empty():
		return &""
	if not _is_stable_id(value):
		_errors.append(
			"%s.%s must match [a-z][a-z0-9_]*, got '%s'"
			% [location, field_name, value]
		)
		return &""
	return StringName(value)


func _read_stable_key(entry: Dictionary, field_name: String, location: String) -> StringName:
	var value := _read_nonempty_text(entry, field_name, location)
	if value.is_empty():
		return &""
	if not _is_stable_key(value):
		_errors.append(
			"%s.%s must be a dot-separated stable key, got '%s'"
			% [location, field_name, value]
		)
		return &""
	return StringName(value)


func _read_capabilities(
	entry: Dictionary,
	field_name: String,
	location: String
) -> Array[StringName]:
	var result: Array[StringName] = []
	var values: Variant = entry.get(field_name)
	if typeof(values) != TYPE_ARRAY or values.is_empty():
		_errors.append("%s.%s must be a non-empty array" % [location, field_name])
		return result
	var seen: Dictionary = {}
	for index in values.size():
		var value: Variant = values[index]
		var item_location := "%s.%s[%d]" % [location, field_name, index]
		if typeof(value) != TYPE_STRING or not _is_stable_id(String(value)):
			_errors.append("%s must be a stable capability id" % item_location)
			continue
		var capability := StringName(value)
		if not KNOWN_CAPABILITIES.has(String(capability)):
			_errors.append("%s contains unknown capability '%s'" % [item_location, capability])
			continue
		if seen.has(capability):
			_errors.append("%s duplicates capability '%s'" % [item_location, capability])
			continue
		seen[capability] = true
		result.append(capability)
	return result


func _read_acceptable_requirements(
	entry: Dictionary,
	field_name: String,
	location: String
) -> Array[Array]:
	var result: Array[Array] = []
	var values: Variant = entry.get(field_name)
	if typeof(values) != TYPE_ARRAY or values.is_empty():
		_errors.append("%s.%s must be a non-empty OR-list" % [location, field_name])
		return result
	for index in values.size():
		var requirement_location := "%s.%s[%d]" % [location, field_name, index]
		var wrapper := {"capabilities": values[index]}
		var requirement := _read_capabilities(wrapper, "capabilities", requirement_location)
		if not requirement.is_empty():
			result.append(requirement)
	return result


func _read_action_labels(
	entry: Dictionary,
	field_name: String,
	location: String
) -> Dictionary:
	var result: Dictionary = {}
	var values: Variant = entry.get(field_name)
	if typeof(values) != TYPE_DICTIONARY or values.is_empty():
		_errors.append("%s.%s must be a non-empty object" % [location, field_name])
		return result
	for action_id_value in values.keys():
		var action_id := String(action_id_value)
		var label: Variant = values[action_id_value]
		if not _is_stable_id(action_id):
			_errors.append(
				"%s.%s action id '%s' must match [a-z][a-z0-9_]*"
				% [location, field_name, action_id]
			)
			continue
		if typeof(label) != TYPE_STRING or String(label).strip_edges().is_empty():
			_errors.append(
				"%s.%s.%s must be a non-empty string" % [location, field_name, action_id]
			)
			continue
		result[StringName(action_id)] = String(label)
	return result


func _method_covers_scene(method: MethodDefinition, scene: SceneRequirement) -> bool:
	for requirement in scene.acceptable_requirements:
		var covers_requirement := true
		for capability in requirement:
			if not method.capabilities.has(StringName(capability)):
				covers_requirement = false
				break
		if covers_requirement:
			return true
	return false


func _is_stable_id(value: String) -> bool:
	if value.is_empty():
		return false
	for index in value.length():
		var code := value.unicode_at(index)
		var is_lowercase_letter := code >= 97 and code <= 122
		var is_digit := code >= 48 and code <= 57
		if index == 0 and not is_lowercase_letter:
			return false
		if not is_lowercase_letter and not is_digit and code != 95:
			return false
	return true


func _is_stable_key(value: String) -> bool:
	var segments := value.split(".", true)
	if segments.is_empty():
		return false
	for segment in segments:
		if not _is_stable_id(segment):
			return false
	return true


func _pair_key(method_id: StringName, scene_id: StringName) -> String:
	return "%s::%s" % [method_id, scene_id]


func _clear_state() -> void:
	_methods.clear()
	_scenes.clear()
	_copies.clear()
	_copy_keys_by_pair.clear()
	_errors.clear()


func _clone_method(source: MethodDefinition) -> MethodDefinition:
	var result := MethodDefinition.new()
	result.method_id = source.method_id
	result.capabilities.append_array(source.capabilities)
	result.title_key = source.title_key
	result.title = source.title
	result.guide_id = source.guide_id
	result.guide_name_key = source.guide_name_key
	result.guide_name = source.guide_name
	result.prompt_key = source.prompt_key
	result.prompt = source.prompt
	result.blind_spot_key = source.blind_spot_key
	result.blind_spot = source.blind_spot
	return result


func _clone_scene(source: SceneRequirement) -> SceneRequirement:
	var result := SceneRequirement.new()
	result.scene_id = source.scene_id
	for requirement in source.acceptable_requirements:
		var requirement_copy: Array[StringName] = []
		for capability in requirement:
			requirement_copy.append(StringName(capability))
		result.acceptable_requirements.append(requirement_copy)
	result.title_key = source.title_key
	result.title = source.title
	result.common_fact_key = source.common_fact_key
	result.common_fact = source.common_fact
	result.conflict_key = source.conflict_key
	result.conflict = source.conflict
	result.action_labels = source.action_labels.duplicate(true)
	return result


func _clone_copy(source: MethodSceneCopy) -> MethodSceneCopy:
	var result := MethodSceneCopy.new()
	result.copy_key = source.copy_key
	result.method_id = source.method_id
	result.scene_id = source.scene_id
	result.reason_key = source.reason_key
	result.reason = source.reason
	result.observation_key = source.observation_key
	result.observation = source.observation
	result.question_key = source.question_key
	result.question = source.question
	return result
