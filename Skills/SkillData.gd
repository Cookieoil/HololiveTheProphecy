class_name SkillData
extends Resource
## Defines one skill slot (Skill 1 or Skill 2) on a unit
## Holds arrays of effects for unmerged and merged resolution

enum MergedMode {
	AND_MERGED_FIRST,	# Merged effects, then base effects
	AND_BASE_FIRST, 	# Base effects first, then merged effects (for "that target" follow-ups)
	OR,					# Only merged effect
}

## Stable id from skills.json (e.g. "striker_1", "buff_ult"). Unlike skill_name
## it never changes when a skill is renamed, so telemetry can key on it.
@export var skill_id: String = ""
@export var skill_name: String = ""
@export var description: String = ""
@export var merged_description: String = ""
@export var merged_mode: MergedMode = MergedMode.AND_MERGED_FIRST
@export var base_effects: Array[SkillEffect] = []
@export var merged_effects: Array[SkillEffect] = []

## For enemy skills: merged_effects trigger when dice value >= this.
## Leave at 0 for ally skills (uses card merge state instead).
@export var condition_threshold: int = 0

## A camera move from Core/Stage/CameraChoreography.gd, for a skill that deserves its own
## shot. Empty - the shipped default - lets the choreography infer one from the skill's own
## effects, which is what nearly every skill wants.
@export var camera_preset: String = ""

var base_categories: PackedStringArray = []
var merged_categories: PackedStringArray = []

# Ensure each instance owns its own arrays
# (no shared-default-array bug).
func _init() -> void:
	base_effects = []
	merged_effects = []
	

## The effects that fire for this skill in the given merge state, in resolution order.
## The turn loop, the keyword glossary and the damage preview all read this one order,
## so a tooltip can never explain a combo in an order the game does not run.
func get_active_effects(is_merged: bool) -> Array[SkillEffect]:
	var out: Array[SkillEffect] = []
	if not is_merged:
		out.append_array(base_effects)
		return out
	match merged_mode:
		MergedMode.OR:
			out.append_array(merged_effects)
		MergedMode.AND_BASE_FIRST:
			out.append_array(base_effects)
			out.append_array(merged_effects)
		_:
			out.append_array(merged_effects)
			out.append_array(base_effects)
	return out

## Helper: Returns the active categories based on current merge status.
## Handles whether 'or' replaces base categories or if 'and' combines them.
func get_active_categories(is_merged: bool) -> PackedStringArray:
	if not is_merged:
		return base_categories
	
	# If the skill completely replaces the base effect on merge (Mode: OR)
	if merged_mode == MergedMode.OR:
		return merged_categories
	
	# If it's additive (AND_MERGED_FIRST or AND_BASE_FIRST), combine them without duplicates
	var combined: PackedStringArray = base_categories.duplicate()
	for cat in merged_categories:
		if not cat in combined:
			combined.append(cat)
	return combined
