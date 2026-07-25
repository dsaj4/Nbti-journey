class_name SceneRequirement
extends RefCounted

var scene_id: StringName = &""
var acceptable_requirements: Array[Array] = []

var title_key: StringName = &""
var title: String = ""
var common_fact_key: StringName = &""
var common_fact: String = ""
var conflict_key: StringName = &""
var conflict: String = ""
var action_labels: Dictionary = {}
